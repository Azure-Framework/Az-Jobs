if not AzJobs.IsEnabled('coffeejob') then return end
local Config = AzJobs.GetModuleConfig('coffeejob')

local State = {
    active = false,
    route = {},
    stopIndex = 0,
    vehicle = nil,
    ped = nil,
    blip = nil,
    prepared = false,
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
    State.prepared = false
    State.complete = false
end
local function currentStop() return State.route[State.stopIndex] end
local function setBlip()
    clearBlip()
    if State.complete then
        State.blip = AzJobs.Client.RouteBlip(Config.Vehicle.returnPoint, 67, 24, 'Return Coffee Scooter')
    elseif not State.prepared then
        State.blip = AzJobs.Client.RouteBlip(Config.PickupPoint, 280, 24, 'Prepare Coffee Orders')
    else
        local stop = currentStop()
        if stop then State.blip = AzJobs.Client.RouteBlip(stop.coords, 280, 24, 'Coffee Delivery') end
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
            name='az_coffee_start', icon='fa-solid fa-mug-hot', label='Start Coffee Delivery Run',
            onSelect=function() TriggerServerEvent('az_coffeejob:requestStart') end,
            canInteract=function() return not State.active end
        },
        {
            name='az_coffee_cancel', icon='fa-solid fa-square-xmark', label='Cancel Coffee Delivery Run',
            onSelect=function() TriggerServerEvent('az_coffeejob:cancelShift') cleanup(true) end,
            canInteract=function() return State.active end
        },
        {
            name='az_coffee_help', icon='fa-solid fa-circle-info', label='View Coffee Tutorial',
            onSelect=function()
                AzJobs.Client.ShowTutorial('Coffee Walkthrough', {
                    'Clock in at the café and take the courier scooter.',
                    'Prepare the drink tray at the counter before driving out.',
                    'Deliver each order on foot, then return the scooter for your run bonus.'
                })
            end
        }
    })
end

RegisterNetEvent('az_coffeejob:notify', function(payload) notify(payload) end)
RegisterNetEvent('az_coffeejob:startApproved', function(route)
    cleanup(true)
    State.active = true
    State.route = route or {}
    State.stopIndex = 1
    State.vehicle = AzJobs.Client.SpawnVehicle(Config.Vehicle.model, Config.Vehicle.spawn, Config.Vehicle.spawn.w, true)
    setBlip()
    AzJobs.Client.ShowTutorial('Coffee Run Started', {
        'First stop: prepare the drink tray inside the café.',
        'Then deliver each order in sequence.',
        'Use your GPS and stay near your scooter between stops.'
    })
    notify({ type='success', title='Bean Machine', description='Run started. Prepare the order tray first.' })
end)
RegisterNetEvent('az_coffeejob:prepared', function()
    State.prepared = true
    setBlip()
    notify({ type='success', title='Bean Machine', description='Drinks packed. Head to your first customer.' })
end)
RegisterNetEvent('az_coffeejob:advanceStop', function(idx)
    State.stopIndex = idx
    setBlip()
    notify({ type='inform', title='Bean Machine', description='Next drop loaded into GPS.' })
end)
RegisterNetEvent('az_coffeejob:routeComplete', function()
    State.complete = true
    setBlip()
    notify({ type='success', title='Bean Machine', description='All orders delivered. Return the scooter.' })
end)
RegisterNetEvent('az_coffeejob:forceCleanup', function() cleanup(true) end)

CreateThread(function()
    while not (AzJobs and AzJobs.Client and AzJobs.Client.SpawnPed) do Wait(0) end
    ensurePed()
    while true do
        Wait(0)
        if not State.active then goto continue end
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)

        if not State.prepared then
            local dist = #(coords - Config.PickupPoint)
            if dist < Config.Route.drawDistance then
                DrawMarker(1, Config.PickupPoint.x, Config.PickupPoint.y, Config.PickupPoint.z - 1.0, 0.0,0.0,0.0,0.0,0.0,0.0,1.8,1.8,0.8,230,57,70,110,false,true,2,false,nil,nil,false)
            end
            if dist < Config.Route.interactDistance and not IsPedInAnyVehicle(ped, false) then
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName('Press ~INPUT_CONTEXT~ to prepare the drink tray.')
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) then
                    local done = AzJobs.Client.Progress({ duration = Config.Route.prepTimeMs, label = 'Preparing drinks...', canCancel = true, scenario = 'WORLD_HUMAN_CLIPBOARD' })
                    if done then TriggerServerEvent('az_coffeejob:markPrepared') end
                end
            end
        elseif State.complete then
            local dist = #(coords - Config.Vehicle.returnPoint)
            if dist < 16.0 then
                DrawMarker(1, Config.Vehicle.returnPoint.x, Config.Vehicle.returnPoint.y, Config.Vehicle.returnPoint.z - 1.0, 0.0,0.0,0.0,0.0,0.0,0.0,2.8,2.8,1.0,52,152,219,110,false,true,2,false,nil,nil,false)
            end
            if dist < 5.0 and State.vehicle and IsPedInVehicle(ped, State.vehicle, false) and IsControlJustReleased(0, 38) then
                TriggerServerEvent('az_coffeejob:finishShift')
                cleanup(true)
            end
        else
            local stop = currentStop()
            if stop then
                local dist = #(coords - stop.coords)
                if dist < Config.Route.drawDistance then
                    DrawMarker(2, stop.coords.x, stop.coords.y, stop.coords.z + 0.2, 0.0,0.0,0.0,0.0,180.0,0.0,0.35,0.35,0.35,255,153,0,170,false,true,2,false,nil,nil,false)
                end
                if dist < Config.Route.interactDistance and not IsPedInAnyVehicle(ped, false) then
                    BeginTextCommandDisplayHelp('STRING')
                    AddTextComponentSubstringPlayerName(('Press ~INPUT_CONTEXT~ to hand over the %s.'):format(stop.drink or 'coffee'))
                    EndTextCommandDisplayHelp(0, false, true, -1)
                    if IsControlJustReleased(0, 38) then
                        local done = AzJobs.Client.Progress({ duration = 2300, label = ('Delivering %s...'):format(stop.drink or 'coffee'), canCancel = true, scenario = 'WORLD_HUMAN_STAND_MOBILE' })
                        if done then TriggerServerEvent('az_coffeejob:completeStop', State.stopIndex) end
                    end
                end
            end
        end
        ::continue::
    end
end)
