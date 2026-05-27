if not AzJobs.IsEnabled('towjob') then return end
local Config = AzJobs.GetModuleConfig('towjob')

local State = {
    active = false,
    inspected = false,
    secured = false,
    truck = nil,
    disabledVehicle = nil,
    ped = nil,
    blip = nil,
    anchor = nil
}

local function notify(payload) AzJobs.Client.Notify(payload) end
local function clearBlip() if State.blip then AzJobs.Client.RemoveBlipSafe(State.blip) State.blip = nil end end
local function cleanup(deleteVehicles)
    if deleteVehicles and State.truck then AzJobs.Client.DeleteEntitySafe(State.truck) end
    if deleteVehicles and State.disabledVehicle then AzJobs.Client.DeleteEntitySafe(State.disabledVehicle) end
    clearBlip()
    State.active = false
    State.inspected = false
    State.secured = false
    State.truck = nil
    State.disabledVehicle = nil
    State.anchor = nil
end
local function setBlip()
    clearBlip()
    if not State.secured and State.anchor then
        State.blip = AzJobs.Client.RouteBlip(vec3(State.anchor.x, State.anchor.y, State.anchor.z), 68, 17, 'Disabled Vehicle')
    else
        State.blip = AzJobs.Client.RouteBlip(Config.Vehicle.returnPoint, 67, 17, 'Return Flatbed')
    end
end
local function spawnDisabledVehicle(model, loc)
    local veh = AzJobs.Client.SpawnVehicle(model, loc, loc.w, false)
    SetVehicleEngineHealth(veh, 150.0)
    SetVehicleDoorsLocked(veh, 1)
    SetVehicleUndriveable(veh, true)
    SetVehicleLights(veh, 2)
    SetVehicleEngineOn(veh, false, true, true)
    return veh
end
local function ensurePed()
    if not (AzJobs and AzJobs.Client and AzJobs.Client.SpawnPed) then return end
    if State.ped and DoesEntityExist(State.ped) then return end
    State.ped = AzJobs.Client.SpawnPed(Config.StartPed.model, Config.StartPed.coords, Config.StartPed.coords.w, Config.StartPed.scenario)
    if Config.StartBlip then
        AzJobs.Client.CreateStaticBlip(Config.StartBlip.coords, Config.StartBlip.sprite, Config.StartBlip.colour, Config.StartBlip.scale, Config.StartBlip.label, Config.StartBlip.shortRange)
    end
    exports.ox_target:addLocalEntity(State.ped, {
        {
            name='az_tow_start', icon='fa-solid fa-truck-pickup', label='Start Tow Call',
            onSelect=function() TriggerServerEvent('az_towjob:requestStart') end,
            canInteract=function() return not State.active end
        },
        {
            name='az_tow_cancel', icon='fa-solid fa-square-xmark', label='Cancel Tow Call',
            onSelect=function() TriggerServerEvent('az_towjob:cancelShift') cleanup(true) end,
            canInteract=function() return State.active end
        },
        {
            name='az_tow_help', icon='fa-solid fa-circle-info', label='View Tow Tutorial',
            onSelect=function()
                AzJobs.Client.ShowTutorial('Tow Walkthrough', {
                    'Take the flatbed and respond to the disabled vehicle call.',
                    'Inspect the breakdown first, then secure the vehicle for tow.',
                    'Return to the yard to finish the call and collect the bonus.'
                })
            end
        }
    })
end

RegisterNetEvent('az_towjob:notify', function(payload) notify(payload) end)
RegisterNetEvent('az_towjob:startApproved', function(anchor, model)
    cleanup(true)
    State.active = true
    State.anchor = anchor
    State.truck = AzJobs.Client.SpawnVehicle(Config.Vehicle.model, Config.Vehicle.spawn, Config.Vehicle.spawn.w, true)
    State.disabledVehicle = spawnDisabledVehicle(model, anchor)
    setBlip()
    AzJobs.Client.ShowTutorial('Tow Call Started', {
        'Drive the flatbed to the disabled vehicle.',
        'Inspect the issue before securing the vehicle.',
        'Once it is secured, head back to the yard.'
    })
    notify({ type='success', title='Tow Ops', description='Tow call assigned. GPS updated.' })
end)
RegisterNetEvent('az_towjob:inspected', function()
    State.inspected = true
    notify({ type='success', title='Tow Ops', description='Breakdown documented. Secure the vehicle for transport.' })
end)
RegisterNetEvent('az_towjob:secured', function()
    State.secured = true
    if State.disabledVehicle then AzJobs.Client.DeleteEntitySafe(State.disabledVehicle) State.disabledVehicle = nil end
    setBlip()
    notify({ type='success', title='Tow Ops', description='Vehicle secured. Return to the yard.' })
end)
RegisterNetEvent('az_towjob:forceCleanup', function() cleanup(true) end)

CreateThread(function()
    while not (AzJobs and AzJobs.Client and AzJobs.Client.SpawnPed) do Wait(0) end
    ensurePed()
    while true do
        Wait(0)
        if not State.active then goto continue end
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)

        if not State.inspected and State.disabledVehicle and DoesEntityExist(State.disabledVehicle) then
            local vcoords = GetEntityCoords(State.disabledVehicle)
            local dist = #(coords - vcoords)
            if dist < Config.Route.drawDistance then
                DrawMarker(1, vcoords.x, vcoords.y, vcoords.z + 1.0, 0.0,0.0,0.0,0.0,0.0,0.0,2.3,2.3,0.9,230,57,70,110,false,true,2,false,nil,nil,false)
            end
            if dist < Config.Route.interactDistance and not IsPedInAnyVehicle(ped, false) then
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName('Press ~INPUT_CONTEXT~ to inspect the disabled vehicle.')
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) then
                    local done = AzJobs.Client.Progress({ duration = Config.Route.inspectTimeMs, label = 'Inspecting breakdown...', canCancel = true, scenario = 'WORLD_HUMAN_CLIPBOARD' })
                    if done then TriggerServerEvent('az_towjob:markInspected') end
                end
            end
        elseif not State.secured and State.disabledVehicle and DoesEntityExist(State.disabledVehicle) then
            local vcoords = GetEntityCoords(State.disabledVehicle)
            local dist = #(coords - vcoords)
            if dist < Config.Route.drawDistance then
                DrawMarker(1, vcoords.x, vcoords.y, vcoords.z + 1.0, 0.0,0.0,0.0,0.0,0.0,0.0,2.3,2.3,0.9,255,153,0,110,false,true,2,false,nil,nil,false)
            end
            if dist < Config.Route.interactDistance and not IsPedInAnyVehicle(ped, false) then
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName('Press ~INPUT_CONTEXT~ to secure the vehicle for tow.')
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) then
                    local done = AzJobs.Client.Progress({ duration = Config.Route.secureTimeMs, label = 'Securing vehicle...', canCancel = true, scenario = 'WORLD_HUMAN_WELDING' })
                    if done then TriggerServerEvent('az_towjob:markSecured') end
                end
            end
        else
            local dist = #(coords - Config.Vehicle.returnPoint)
            if dist < 18.0 then
                DrawMarker(1, Config.Vehicle.returnPoint.x, Config.Vehicle.returnPoint.y, Config.Vehicle.returnPoint.z - 1.0, 0.0,0.0,0.0,0.0,0.0,0.0,3.2,3.2,1.0,52,152,219,110,false,true,2,false,nil,nil,false)
            end
            if dist < 5.0 and State.truck and IsPedInVehicle(ped, State.truck, false) and IsControlJustReleased(0, 38) then
                TriggerServerEvent('az_towjob:finishShift')
                cleanup(true)
            end
        end
        ::continue::
    end
end)
