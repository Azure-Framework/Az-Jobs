if not AzJobs.IsEnabled('chopshop') then return end
local Config = AzJobs.GetModuleConfig('chopshop')

local State = {
    active = false,
    stage = 'idle',
    targetModel = nil,
    targetVehicle = nil,
    ped = nil,
    blip = nil,
    dismantled = 0
}

local function notify(payload) AzJobs.Client.Notify(payload) end
local function clearBlip() if State.blip then AzJobs.Client.RemoveBlipSafe(State.blip) State.blip = nil end end
local function cleanup(deleteVehicle)
    if deleteVehicle and State.targetVehicle then AzJobs.Client.DeleteEntitySafe(State.targetVehicle) end
    clearBlip()
    State.active = false
    State.stage = 'idle'
    State.targetModel = nil
    State.targetVehicle = nil
    State.dismantled = 0
end
local function setBlip(coords, label)
    clearBlip()
    local pos = coords.coords or coords
    State.blip = AzJobs.Client.RouteBlip(pos, 225, 1, label)
end

local function spawnTargetVehicle(model, loc)
    local veh = AzJobs.Client.SpawnVehicle(model, loc, loc.w, false)
    SetVehicleDoorsLocked(veh, 1)
    SetVehicleAlarm(veh, true)
    return veh
end

local function ensurePed()
    if not (AzJobs and AzJobs.Client and AzJobs.Client.SpawnPed) then return end
    if State.ped and DoesEntityExist(State.ped) then return end
    State.ped = AzJobs.Client.SpawnPed(Config.Ped.model, Config.Ped.coords, Config.Ped.coords.w, Config.Ped.scenario)
    if Config.StartBlip then
        AzJobs.Client.CreateStaticBlip(Config.StartBlip.coords, Config.StartBlip.sprite, Config.StartBlip.colour, Config.StartBlip.scale, Config.StartBlip.label, Config.StartBlip.shortRange)
    end
    exports.ox_target:addLocalEntity(State.ped, {
        {
            name='az_chop_start', icon='fa-solid fa-screwdriver-wrench', label='Start Chop Contract',
            onSelect=function() TriggerServerEvent('az_chopshop:requestStart') end,
            canInteract=function() return not State.active end
        },
        {
            name='az_chop_cancel', icon='fa-solid fa-square-xmark', label='Cancel Chop Contract',
            onSelect=function() TriggerServerEvent('az_chopshop:cancelShift') cleanup(true) end,
            canInteract=function() return State.active end
        },
        {
            name='az_chop_help', icon='fa-solid fa-circle-info', label='View Chop Tutorial',
            onSelect=function()
                AzJobs.Client.ShowTutorial('Chop Shop Walkthrough', {
                    'Track down the target car and get inside it.',
                    'Search the vehicle for the VIN file before dismantling.',
                    'Bring it to the yard and remove the required parts for payout.'
                })
            end
        }
    })
end

RegisterNetEvent('az_chopshop:notify', function(payload) notify(payload) end)
RegisterNetEvent('az_chopshop:startApproved', function(model, loc)
    cleanup(true)
    State.active = true
    State.stage = 'steal'
    State.targetModel = model
    State.targetVehicle = spawnTargetVehicle(model, loc)
    setBlip(vec3(loc.x, loc.y, loc.z), 'Target Vehicle')
    AzJobs.Client.ShowTutorial('Chop Contract Started', {
        ('Target vehicle: %s.'):format(model),
        'Steal it and bring it to the chop yard.',
        'Search the VIN file first, then strip the car for parts.'
    })
    notify({ type='success', title='Chop Shop', description=('Target locked in: %s. GPS updated.'):format(model) })
end)
RegisterNetEvent('az_chopshop:vinFound', function()
    State.stage = 'dismantle'
    notify({ type='success', title='Chop Shop', description='VIN file found. Start stripping parts.' })
end)
RegisterNetEvent('az_chopshop:partRemoved', function(done, total)
    State.dismantled = done or 0
    notify({ type='inform', title='Chop Shop', description=('Part removed: %d / %d'):format(done or 0, total or 0) })
end)
RegisterNetEvent('az_chopshop:jobComplete', function(payout)
    notify({ type='success', title='Chop Shop', description=('Contract complete. You were paid $%d.'):format(payout or 0) })
    cleanup(true)
end)
RegisterNetEvent('az_chopshop:forceCleanup', function() cleanup(true) end)

CreateThread(function()
    while not (AzJobs and AzJobs.Client and AzJobs.Client.SpawnPed) do Wait(0) end
    ensurePed()
    while true do
        Wait(0)
        if not State.active then goto continue end
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)

        if State.stage == 'steal' then
            if State.targetVehicle and DoesEntityExist(State.targetVehicle) then
                local vcoords = GetEntityCoords(State.targetVehicle)
                local dist = #(coords - vcoords)
                if dist < Config.Route.drawDistance then
                    DrawMarker(1, vcoords.x, vcoords.y, vcoords.z + 1.2, 0.0,0.0,0.0,0.0,0.0,0.0,1.6,1.6,0.8,230,57,70,110,false,true,2,false,nil,nil,false)
                end
                if IsPedInVehicle(ped, State.targetVehicle, false) then
                    State.stage = 'search'
                    setBlip(Config.DropOff, 'Chop Yard')
                    notify({ type='inform', title='Chop Shop', description='Vehicle secured. Bring it to the yard and search the VIN file.' })
                end
            end
        elseif State.stage == 'search' then
            local dist = #(coords - Config.DropOff)
            if dist < Config.Route.drawDistance then
                DrawMarker(1, Config.DropOff.x, Config.DropOff.y, Config.DropOff.z - 1.0, 0.0,0.0,0.0,0.0,0.0,0.0,4.0,4.0,1.0,255,153,0,110,false,true,2,false,nil,nil,false)
            end
            if dist < Config.Route.interactDistance and State.targetVehicle and not IsPedInAnyVehicle(ped, false) then
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName('Press ~INPUT_CONTEXT~ to search the VIN paperwork.')
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) then
                    local ok = AzJobs.Client.SkillCheck({'easy', 'easy', 'medium'}, {'e', 'q', 'r'})
                    if ok then
                        local done = AzJobs.Client.Progress({ duration = Config.Route.vinSearchTimeMs, label = 'Searching paperwork...', canCancel = true, scenario = 'WORLD_HUMAN_CLIPBOARD' })
                        if done then TriggerServerEvent('az_chopshop:markVinFound') end
                    else
                        notify({ type='error', title='Chop Shop', description='You fumbled the VIN search. Try again.' })
                    end
                end
            end
        elseif State.stage == 'dismantle' then
            local dist = #(coords - Config.DropOff)
            if dist < Config.Route.drawDistance then
                DrawMarker(1, Config.DropOff.x, Config.DropOff.y, Config.DropOff.z - 1.0, 0.0,0.0,0.0,0.0,0.0,0.0,4.0,4.0,1.0,46,204,113,110,false,true,2,false,nil,nil,false)
            end
            if dist < Config.Route.interactDistance and not IsPedInAnyVehicle(ped, false) then
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName('Press ~INPUT_CONTEXT~ to strip a vehicle part.')
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) then
                    local ok = AzJobs.Client.SkillCheck({'easy', 'medium'}, {'e', 'q'})
                    if ok then
                        local done = AzJobs.Client.Progress({ duration = Config.Route.dismantleTimeMs, label = 'Removing parts...', canCancel = true, scenario = 'WORLD_HUMAN_WELDING' })
                        if done then TriggerServerEvent('az_chopshop:removePart') end
                    else
                        notify({ type='error', title='Chop Shop', description='You slipped and lost time. Try again.' })
                    end
                end
            end
        end
        ::continue::
    end
end)
