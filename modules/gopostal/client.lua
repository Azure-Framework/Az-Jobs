if not AzJobs.IsEnabled('gopostal') then return end
local Config = AzJobs.GetModuleConfig('gopostal')

local State = {
    active = false,
    stage = 'idle',
    routeId = nil,
    route = {},
    stopIndex = 0,
    vehicle = nil,
    blip = nil,
    ped = nil,
    complete = false,
    stopMeta = {}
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
    State.stopMeta = {}
end

local function setRouteBlip()
    if State.blip then
        AzJobs.Client.RemoveBlipSafe(State.blip)
        State.blip = nil
    end

    if State.complete then
        State.blip = AzJobs.Client.RouteBlip(Config.Vehicle.returnPoint, 67, 3, 'Return Postal Truck')
        return
    end

    if State.stage == 'sort' then
        State.blip = AzJobs.Client.RouteBlip(Config.SortPoint or Config.StartPed.coords, 478, 3, 'Sort Mail Trays')
        return
    end

    local stop = State.route[State.stopIndex]
    if not stop then return end
    local stopCoords = stop.coords or stop
    State.blip = AzJobs.Client.RouteBlip(stopCoords, 280, 3, 'GoPostal Delivery')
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
            name = 'az_gopostal_start',
            icon = 'fa-solid fa-truck-fast',
            label = 'Start GoPostal Route',
            onSelect = function()
                TriggerServerEvent('az_gopostal:requestStart')
            end,
            canInteract = function()
                return not State.active
            end
        },
        {
            name = 'az_gopostal_cancel',
            icon = 'fa-solid fa-square-xmark',
            label = 'Cancel GoPostal Route',
            onSelect = function()
                TriggerServerEvent('az_gopostal:cancelShift')
                cleanup(true)
            end,
            canInteract = function()
                return State.active
            end
        },
        {
            name = 'gopostal_tutorial',
            icon = 'fa-solid fa-circle-info',
            label = 'View Job Tutorial',
            onSelect = function()
                AzJobs.Client.ShowTutorial('GoPostal Walkthrough', {
                    'Clock in and collect your assigned van.',
                    'Sort the trays before leaving the depot.',
                    'Deliver the run in sequence, then return the truck to close out the shift.'
                })
            end
        }
    })
end

RegisterNetEvent('az_gopostal:notify', function(payload)
    notify(payload)
end)

RegisterNetEvent('az_gopostal:startApproved', function(routeId, route)
    cleanup(true)
    State.active = true
    State.stage = 'sort'
    State.routeId = routeId
    State.route = route or {}
    State.stopIndex = 1
    State.complete = false
    State.vehicle = AzJobs.Client.SpawnVehicle(Config.Vehicle.model, Config.Vehicle.spawn, Config.Vehicle.spawn.w, true)
    State.stopMeta = {}
    for i = 1, #State.route do
        State.stopMeta[i] = Config.MailTypes[((i - 1) % #Config.MailTypes) + 1]
    end
    setRouteBlip()
    AzJobs.Client.ShowTutorial('GoPostal Route Started', {
        'Step to the depot table and sort the trays before departure.',
        'The first address will load after the van is staged.'
    })
    notify({ type = 'success', title = 'GoPostal', description = 'Route started. Sort the addressed trays to begin.' })
end)

RegisterNetEvent('az_gopostal:advanceStop', function(nextStop)
    State.stopIndex = nextStop
    setRouteBlip()
    notify({ type = 'inform', title = 'GoPostal', description = 'Next stop marked on your GPS.' })
end)

RegisterNetEvent('az_gopostal:routeComplete', function()
    State.complete = true
    setRouteBlip()
end)

RegisterNetEvent('az_gopostal:forceCleanup', function()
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
            if State.vehicle and DoesEntityExist(State.vehicle) then
                local dist = #(coords - Config.Vehicle.returnPoint)
                if dist < 20.0 then
                    DrawMarker(1, Config.Vehicle.returnPoint.x, Config.Vehicle.returnPoint.y, Config.Vehicle.returnPoint.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 3.0, 3.0, 1.0, 230, 57, 70, 120, false, true, 2, false, nil, nil, false)
                end
                if dist < 5.0 and IsPedInVehicle(ped, State.vehicle, false) then
                    BeginTextCommandDisplayHelp('STRING')
                    AddTextComponentSubstringPlayerName('Press ~INPUT_CONTEXT~ to finish your route and return the truck.')
                    EndTextCommandDisplayHelp(0, false, true, -1)
                    if IsControlJustReleased(0, 38) then
                        TriggerServerEvent('az_gopostal:finishShift', State.routeId)
                        cleanup(true)
                    end
                end
            end
            goto continue
        end

        if State.stage == 'sort' then
            local sortPoint = Config.SortPoint or vec3(Config.StartPed.coords.x, Config.StartPed.coords.y, Config.StartPed.coords.z)
            local dist = #(coords - sortPoint)
            if dist < 18.0 then
                DrawMarker(1, sortPoint.x, sortPoint.y, sortPoint.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 2.4, 2.4, 0.9, 46, 204, 113, 120, false, true, 2, false, nil, nil, false)
            end
            if dist < 2.2 and not IsPedInAnyVehicle(ped, false) then
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName('Press ~INPUT_CONTEXT~ to sort the addressed trays and route slips.')
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) then
                    local done = AzJobs.Client.Progress({
                        duration = Config.Route.sortTimeMs or 2800,
                        label = 'Sorting delivery trays...',
                        canCancel = true,
                        scenario = 'WORLD_HUMAN_CLIPBOARD'
                    })
                    if done then
                        State.stage = 'route'
                        setRouteBlip()
                        notify({ type = 'inform', title = 'GoPostal', description = 'Trays sorted. First address sent to GPS.' })
                    end
                end
            end
            goto continue
        end

        local stop = State.route[State.stopIndex]
        if stop then
            local stopCoords = stop.coords or stop
            local dist = #(coords - stopCoords)
            if dist < (Config.Route.drawDistance or 25.0) then
                DrawMarker(2, stopCoords.x, stopCoords.y, stopCoords.z + 0.2, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.35, 0.35, 0.35, 230, 57, 70, 170, false, true, 2, false, nil, nil, false)
            end
            if dist < (Config.Route.interactDistance or 2.0) and not IsPedInAnyVehicle(ped, false) then
                local mailType = State.stopMeta[State.stopIndex] or 'mail'
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName(('Press ~INPUT_CONTEXT~ to deliver the %s.'):format(mailType))
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) then
                    local done = AzJobs.Client.Progress({
                        duration = 2500,
                        label = ('Delivering %s...'):format(mailType),
                        canCancel = true,
                        scenario = 'WORLD_HUMAN_CLIPBOARD'
                    })
                    if done then
                        TriggerServerEvent('az_gopostal:completeStop', State.routeId, State.stopIndex)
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
