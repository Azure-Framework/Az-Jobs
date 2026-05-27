if not AzJobs.IsEnabled('amazon') then return end
local Config = AzJobs.GetModuleConfig('amazon')

local State = {
    active = false,
    stage = 'idle',
    routeId = nil,
    route = {},
    stopIndex = 0,
    vehicle = nil,
    blip = nil,
    ped = nil,
    complete = false
}

local function notify(payload)
    AzJobs.Client.Notify(payload)
end

local function cleanup(deleteVehicle)
    if deleteVehicle and State.vehicle then
        AzJobs.Client.DeleteEntitySafe(State.vehicle)
    end
    if State.blip then
        AzJobs.Client.RemoveBlipSafe(State.blip)
        State.blip = nil
    end
    State.active = false
    State.stage = 'idle'
    State.routeId = nil
    State.route = {}
    State.stopIndex = 0
    State.vehicle = nil
    State.complete = false
end

local function currentStop()
    return State.route[State.stopIndex]
end

local function setRouteBlip()
    if State.blip then
        AzJobs.Client.RemoveBlipSafe(State.blip)
        State.blip = nil
    end

    if State.complete then
        State.blip = AzJobs.Client.RouteBlip(Config.Vehicle.returnPoint, 67, 5, 'Return Delivery Van')
        return
    end

    if State.stage == 'load' then
        State.blip = AzJobs.Client.RouteBlip(Config.LoadPoint or Config.Vehicle.spawn, 478, 5, 'Load Delivery Van')
        return
    end

    local stop = currentStop()
    if not stop then return end
    State.blip = AzJobs.Client.RouteBlip(stop.coords, 280, 5, 'Amazon Delivery')
end

local function createPed()
    if State.ped and DoesEntityExist(State.ped) then return end
    local ped = AzJobs.Client.SpawnPed(Config.StartPed.model, Config.StartPed.coords, Config.StartPed.coords.w, Config.StartPed.scenario)
    State.ped = ped

    if Config.StartBlip then
        AzJobs.Client.CreateStaticBlip(Config.StartBlip.coords, Config.StartBlip.sprite, Config.StartBlip.colour, Config.StartBlip.scale, Config.StartBlip.label, Config.StartBlip.shortRange)
    end

    exports.ox_target:addLocalEntity(ped, {
        {
            name = 'az_amazon_start',
            icon = 'fa-solid fa-box',
            label = 'Start Amazon Route',
            onSelect = function()
                TriggerServerEvent('az_amazon:requestStart')
            end,
            canInteract = function()
                return not State.active
            end
        },
        {
            name = 'az_amazon_cancel',
            icon = 'fa-solid fa-square-xmark',
            label = 'Cancel Amazon Route',
            onSelect = function()
                TriggerServerEvent('az_amazon:cancelShift')
                cleanup(true)
            end,
            canInteract = function()
                return State.active
            end
        },
        {
            name = 'amazon_tutorial',
            icon = 'fa-solid fa-circle-info',
            label = 'View Job Tutorial',
            onSelect = function()
                AzJobs.Client.ShowTutorial('Amazon Walkthrough', {
                    'Pay the van deposit and spawn your assigned vehicle.',
                    'Load the manifest and secure the parcels before heading out.',
                    'Complete each delivery stop, then return to the depot for the deposit and route bonus.'
                })
            end
        }
    })
end

RegisterNetEvent('az_amazon:notify', function(payload)
    notify(payload)
end)

RegisterNetEvent('az_amazon:startApproved', function(routeId, route)
    cleanup(true)
    State.active = true
    State.stage = 'load'
    State.routeId = routeId
    State.route = route or {}
    State.stopIndex = 1
    State.vehicle = AzJobs.Client.SpawnVehicle(Config.Vehicle.model, Config.Vehicle.spawn, Config.Vehicle.spawn.w, true)
    setRouteBlip()
    AzJobs.Client.ShowTutorial('Amazon Route Started', {
        'Step out at the loading bay and stage your parcels first.',
        'Once loaded, the first delivery will be pushed to GPS.'
    })
    notify({ type = 'success', title = 'Amazon', description = 'Route created. Finish loading the van to begin the first stop.' })
end)

RegisterNetEvent('az_amazon:advanceStop', function(nextStop)
    State.stopIndex = nextStop
    setRouteBlip()
    notify({ type = 'inform', title = 'Amazon', description = 'Next delivery loaded into GPS.' })
end)

RegisterNetEvent('az_amazon:routeComplete', function()
    State.complete = true
    setRouteBlip()
    notify({ type = 'success', title = 'Amazon', description = 'All packages delivered. Return the van to the depot.' })
end)

RegisterNetEvent('az_amazon:forceCleanup', function()
    cleanup(true)
end)

CreateThread(function()
    while not (AzJobs and AzJobs.Client and AzJobs.Client.SpawnPed) do Wait(0) end
    createPed()
    while true do
        Wait(0)
        if not State.active then goto continue end

        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)

        if State.complete then
            local dist = #(coords - Config.Vehicle.returnPoint)
            if dist < 20.0 then
                DrawMarker(1, Config.Vehicle.returnPoint.x, Config.Vehicle.returnPoint.y, Config.Vehicle.returnPoint.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 3.0, 3.0, 1.0, 230, 57, 70, 120, false, true, 2, false, nil, nil, false)
            end
            if dist < 5.0 and State.vehicle and IsPedInVehicle(ped, State.vehicle, false) and IsControlJustReleased(0, 38) then
                TriggerServerEvent('az_amazon:finishShift', State.routeId)
                cleanup(true)
            end
            goto continue
        end

        if State.stage == 'load' then
            local loadPoint = Config.LoadPoint or vec3(Config.Vehicle.spawn.x, Config.Vehicle.spawn.y, Config.Vehicle.spawn.z)
            local dist = #(coords - loadPoint)
            if dist < 18.0 then
                DrawMarker(1, loadPoint.x, loadPoint.y, loadPoint.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 2.4, 2.4, 0.9, 255, 153, 0, 120, false, true, 2, false, nil, nil, false)
            end
            if dist < 2.4 and not IsPedInAnyVehicle(ped, false) then
                local action = Config.LoadActions[math.random(1, #Config.LoadActions)]
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName(('Press ~INPUT_CONTEXT~ to %s.'):format(action))
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) then
                    local done = AzJobs.Client.Progress({ duration = Config.Route.loadTimeMs or 3200, label = 'Loading delivery van...', canCancel = true, scenario = 'WORLD_HUMAN_CLIPBOARD' })
                    if done then
                        State.stage = 'route'
                        setRouteBlip()
                        notify({ type = 'inform', title = 'Amazon', description = 'Van loaded. Head to the first delivery stop.' })
                    end
                end
            end
            goto continue
        end

        local stop = currentStop()
        if stop then
            local dist = #(coords - stop.coords)
            if dist < (Config.Route.drawDistance or 25.0) then
                DrawMarker(2, stop.coords.x, stop.coords.y, stop.coords.z + 0.2, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.38, 0.38, 0.38, 255, 153, 0, 170, false, true, 2, false, nil, nil, false)
            end
            if dist < (Config.Route.interactDistance or 2.0) and not IsPedInAnyVehicle(ped, false) then
                local note = stop.note and (' (%s)'):format(stop.note) or ''
                local action = stop.action or 'deliver'
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName(('Press ~INPUT_CONTEXT~ to %s %s for %s%s.'):format(action, stop.item, stop.recipient, note))
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) then
                    local done = AzJobs.Client.Progress({ duration = 2400, label = ('Completing %s...'):format(stop.item), canCancel = true, scenario = 'WORLD_HUMAN_CLIPBOARD' })
                    if done then
                        TriggerServerEvent('az_amazon:completeStop', State.routeId, State.stopIndex)
                    end
                end
            end
        end

        ::continue::
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    cleanup(true)
end)
