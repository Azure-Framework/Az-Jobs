if not AzJobs.IsEnabled('drugtraffic') then return end
local Config = AzJobs.GetModuleConfig('drugtraffic')

local State = {
    active = false,
    route = {},
    stopIndex = 0,
    vehicle = nil,
    ped = nil,
    blip = nil,
    pickedUp = false,
    complete = false
}

local function notify(payload) AzJobs.Client.Notify(payload) end
local function clearBlip() if State.blip then AzJobs.Client.RemoveBlipSafe(State.blip) State.blip = nil end end
local function cleanup(deleteVehicle)
    if deleteVehicle and State.vehicle then AzJobs.Client.DeleteEntitySafe(State.vehicle) end
    clearBlip()
    State.active = false
    State.route = {}
    State.stopIndex = 0
    State.vehicle = nil
    State.pickedUp = false
    State.complete = false
end
local function currentStop() return State.route[State.stopIndex] end
local function randomVehicleModel()
    return Config.Vehicle.models[math.random(1, #Config.Vehicle.models)]
end
local function setBlip()
    clearBlip()
    if State.complete then
        State.blip = AzJobs.Client.RouteBlip(Config.Vehicle.returnPoint, 67, 1, 'Return Courier Van')
    elseif not State.pickedUp then
        State.blip = AzJobs.Client.RouteBlip(Config.PickupPoint, 514, 1, 'Pick Up Package')
    else
        local stop = currentStop()
        if stop then State.blip = AzJobs.Client.RouteBlip(stop, 514, 1, 'Dead Drop') end
    end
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
            name='az_drug_start', icon='fa-solid fa-skull-crossbones', label='Start Dead-Drop Run',
            onSelect=function() TriggerServerEvent('az_drugtraffic:requestStart') end,
            canInteract=function() return not State.active end
        },
        {
            name='az_drug_cancel', icon='fa-solid fa-square-xmark', label='Cancel Dead-Drop Run',
            onSelect=function() TriggerServerEvent('az_drugtraffic:cancelShift') cleanup(true) end,
            canInteract=function() return State.active end
        },
        {
            name='az_drug_help', icon='fa-solid fa-circle-info', label='View Dead-Drop Tutorial',
            onSelect=function()
                AzJobs.Client.ShowTutorial('Dead-Drop Walkthrough', {
                    'Pick up the van and collect the package from the stash point.',
                    'Drive to each drop and place the package on foot.',
                    'Return the van when the run is finished for your bonus.'
                })
            end
        }
    })
end

RegisterNetEvent('az_drugtraffic:notify', function(payload) notify(payload) end)
RegisterNetEvent('az_drugtraffic:startApproved', function(route)
    cleanup(true)
    State.active = true
    State.route = route or {}
    State.stopIndex = 1
    State.vehicle = AzJobs.Client.SpawnVehicle(randomVehicleModel(), Config.Vehicle.spawn, Config.Vehicle.spawn.w, true)
    setBlip()
    AzJobs.Client.ShowTutorial('Dead-Drop Run Started', {
        'First grab the package from the stash point.',
        'Then work the drops one at a time and stay on your GPS.',
        'Return the courier van when the work is done.'
    })
    notify({ type='success', title='Dead Drop', description='Run started. Pick up the package first.' })
end)
RegisterNetEvent('az_drugtraffic:pickupComplete', function()
    State.pickedUp = true
    setBlip()
    notify({ type='success', title='Dead Drop', description='Package secured. Head to your first drop.' })
end)
RegisterNetEvent('az_drugtraffic:advanceStop', function(idx)
    State.stopIndex = idx
    setBlip()
    notify({ type='inform', title='Dead Drop', description='Next drop updated on your GPS.' })
end)
RegisterNetEvent('az_drugtraffic:routeComplete', function()
    State.complete = true
    setBlip()
    notify({ type='success', title='Dead Drop', description='All drops are complete. Return the van.' })
end)
RegisterNetEvent('az_drugtraffic:forceCleanup', function() cleanup(true) end)

CreateThread(function()
    while not (AzJobs and AzJobs.Client and AzJobs.Client.SpawnPed) do Wait(0) end
    ensurePed()
    while true do
        Wait(0)
        if not State.active then goto continue end
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)

        if not State.pickedUp then
            local dist = #(coords - Config.PickupPoint)
            if dist < Config.Route.drawDistance then
                DrawMarker(1, Config.PickupPoint.x, Config.PickupPoint.y, Config.PickupPoint.z - 1.0, 0.0,0.0,0.0,0.0,0.0,0.0,2.0,2.0,0.8,230,57,70,110,false,true,2,false,nil,nil,false)
            end
            if dist < Config.Route.interactDistance and not IsPedInAnyVehicle(ped, false) then
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName('Press ~INPUT_CONTEXT~ to collect the package.')
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) then
                    local done = AzJobs.Client.Progress({ duration = 2600, label = 'Collecting package...', canCancel = true, scenario = 'WORLD_HUMAN_BUM_BIN' })
                    if done then TriggerServerEvent('az_drugtraffic:markPickup') end
                end
            end
        elseif State.complete then
            local dist = #(coords - Config.Vehicle.returnPoint)
            if dist < 15.0 then
                DrawMarker(1, Config.Vehicle.returnPoint.x, Config.Vehicle.returnPoint.y, Config.Vehicle.returnPoint.z - 1.0, 0.0,0.0,0.0,0.0,0.0,0.0,3.0,3.0,1.0,52,152,219,110,false,true,2,false,nil,nil,false)
            end
            if dist < 5.0 and State.vehicle and IsPedInVehicle(ped, State.vehicle, false) and IsControlJustReleased(0, 38) then
                TriggerServerEvent('az_drugtraffic:finishShift')
                cleanup(true)
            end
        else
            local stop = currentStop()
            if stop then
                local dist = #(coords - stop)
                if dist < Config.Route.drawDistance then
                    DrawMarker(2, stop.x, stop.y, stop.z + 0.2, 0.0,0.0,0.0,0.0,180.0,0.0,0.35,0.35,0.35,255,153,0,170,false,true,2,false,nil,nil,false)
                end
                if dist < Config.Route.interactDistance and not IsPedInAnyVehicle(ped, false) then
                    BeginTextCommandDisplayHelp('STRING')
                    AddTextComponentSubstringPlayerName('Press ~INPUT_CONTEXT~ to place the package.')
                    EndTextCommandDisplayHelp(0, false, true, -1)
                    if IsControlJustReleased(0, 38) then
                        local done = AzJobs.Client.Progress({ duration = 2800, label = 'Placing package...', canCancel = true, scenario = 'WORLD_HUMAN_GARDENER_PLANT' })
                        if done then TriggerServerEvent('az_drugtraffic:completeDrop', State.stopIndex) end
                    end
                end
            end
        end
        ::continue::
    end
end)
