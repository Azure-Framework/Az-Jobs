if not AzJobs.IsEnabled('logjob') then return end
local Config = AzJobs.GetModuleConfig('logjob')

local State = {
    active = false,
    loaded = false,
    delivered = false,
    destination = nil,
    truck = nil,
    trailer = nil,
    ped = nil,
    blip = nil
}

local function notify(payload) AzJobs.Client.Notify(payload) end
local function clearBlip() if State.blip then AzJobs.Client.RemoveBlipSafe(State.blip) State.blip = nil end end
local function cleanup(deleteVehicles)
    if deleteVehicles and State.truck then AzJobs.Client.DeleteEntitySafe(State.truck) end
    if deleteVehicles and State.trailer then AzJobs.Client.DeleteEntitySafe(State.trailer) end
    clearBlip()
    State.active = false
    State.loaded = false
    State.delivered = false
    State.destination = nil
    State.truck = nil
    State.trailer = nil
end
local function randomTrailerModel() return Config.TrailerModels[math.random(1, #Config.TrailerModels)] end
local function setBlip()
    clearBlip()
    if not State.loaded then
        State.blip = AzJobs.Client.RouteBlip(Config.LoadPoint, 479, 25, 'Load Logs')
    elseif not State.delivered and State.destination then
        State.blip = AzJobs.Client.RouteBlip(State.destination.coords, 478, 25, State.destination.label or 'Lumber Delivery')
    else
        State.blip = AzJobs.Client.RouteBlip(Config.ReturnPoint, 67, 25, 'Return Rig')
    end
end

local function spawnTrailer(model, coords)
    local hash = joaat(model)
    RequestModel(hash)
    while not HasModelLoaded(hash) do Wait(10) end
    local trailer = CreateVehicle(hash, coords.x, coords.y, coords.z, coords.w or 0.0, true, false)
    SetEntityAsMissionEntity(trailer, true, true)
    SetVehicleOnGroundProperly(trailer)
    AttachVehicleToTrailer(State.truck, trailer, 10.0)
    SetModelAsNoLongerNeeded(hash)
    return trailer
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
            name='az_log_start', icon='fa-solid fa-truck-ramp-box', label='Start Lumber Haul',
            onSelect=function() TriggerServerEvent('az_logjob:requestStart') end,
            canInteract=function() return not State.active end
        },
        {
            name='az_log_cancel', icon='fa-solid fa-square-xmark', label='Cancel Lumber Haul',
            onSelect=function() TriggerServerEvent('az_logjob:cancelShift') cleanup(true) end,
            canInteract=function() return State.active end
        },
        {
            name='az_log_help', icon='fa-solid fa-circle-info', label='View Lumber Tutorial',
            onSelect=function()
                AzJobs.Client.ShowTutorial('Lumber Walkthrough', {
                    'Clock in and pull the rig out of the depot.',
                    'Load the trailer at the mill yard.',
                    'Drive the load to the customer, unload it, then return the rig.'
                })
            end
        }
    })
end

RegisterNetEvent('az_logjob:notify', function(payload) notify(payload) end)
RegisterNetEvent('az_logjob:startApproved', function(dest)
    cleanup(true)
    State.active = true
    State.destination = dest
    State.truck = AzJobs.Client.SpawnVehicle(Config.TruckModel, Config.DepotLocation, Config.DepotLocation.w, true)
    State.trailer = spawnTrailer(randomTrailerModel(), Config.TrailerSpawn)
    setBlip()
    AzJobs.Client.ShowTutorial('Lumber Haul Started', {
        'Take the rig to the mill loading point.',
        'Secure the logs before heading to the customer.',
        'Unload on site, then bring the rig back for a return bonus.'
    })
    notify({ type='success', title='Lumber Haul', description='Rig ready. Head to the loading yard.' })
end)
RegisterNetEvent('az_logjob:loaded', function()
    State.loaded = true
    setBlip()
    notify({ type='success', title='Lumber Haul', description='Trailer loaded. Deliver the timber to the customer.' })
end)
RegisterNetEvent('az_logjob:delivered', function()
    State.delivered = true
    setBlip()
    notify({ type='success', title='Lumber Haul', description='Load delivered. Return the rig to the mill.' })
end)
RegisterNetEvent('az_logjob:forceCleanup', function() cleanup(true) end)

CreateThread(function()
    while not (AzJobs and AzJobs.Client and AzJobs.Client.SpawnPed) do Wait(0) end
    ensurePed()
    while true do
        Wait(0)
        if not State.active then goto continue end
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)

        if not State.loaded then
            local dist = #(coords - Config.LoadPoint)
            if dist < Config.Route.drawDistance then
                DrawMarker(1, Config.LoadPoint.x, Config.LoadPoint.y, Config.LoadPoint.z - 1.0, 0.0,0.0,0.0,0.0,0.0,0.0,4.0,4.0,1.0,230,57,70,110,false,true,2,false,nil,nil,false)
            end
            if dist < Config.Route.interactDistance and not IsPedInAnyVehicle(ped, false) then
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName('Press ~INPUT_CONTEXT~ to secure the log load.')
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) then
                    local done = AzJobs.Client.Progress({ duration = Config.Route.loadTimeMs, label = 'Securing lumber...', canCancel = true, scenario = 'WORLD_HUMAN_HAMMERING' })
                    if done then TriggerServerEvent('az_logjob:markLoaded') end
                end
            end
        elseif not State.delivered and State.destination then
            local d = State.destination.coords
            local dist = #(coords - d)
            if dist < Config.Route.drawDistance then
                DrawMarker(1, d.x, d.y, d.z - 1.0, 0.0,0.0,0.0,0.0,0.0,0.0,4.0,4.0,1.0,255,153,0,110,false,true,2,false,nil,nil,false)
            end
            if dist < Config.Route.interactDistance and not IsPedInAnyVehicle(ped, false) then
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName('Press ~INPUT_CONTEXT~ to unload the timber shipment.')
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) then
                    local done = AzJobs.Client.Progress({ duration = Config.Route.unloadTimeMs, label = 'Unloading timber...', canCancel = true, scenario = 'WORLD_HUMAN_HAMMERING' })
                    if done then TriggerServerEvent('az_logjob:deliverLoad') end
                end
            end
        else
            local dist = #(coords - Config.ReturnPoint)
            if dist < 18.0 then
                DrawMarker(1, Config.ReturnPoint.x, Config.ReturnPoint.y, Config.ReturnPoint.z - 1.0, 0.0,0.0,0.0,0.0,0.0,0.0,4.0,4.0,1.0,52,152,219,110,false,true,2,false,nil,nil,false)
            end
            if dist < 6.0 and State.truck and IsPedInVehicle(ped, State.truck, false) and IsControlJustReleased(0, 38) then
                TriggerServerEvent('az_logjob:finishShift')
                cleanup(true)
            end
        end
        ::continue::
    end
end)
