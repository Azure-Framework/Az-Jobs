if not AzJobs.IsEnabled('garbage') then return end
local Config = AzJobs.GetModuleConfig('garbage')

local State = {
    active = false,
    routeId = nil,
    route = {},
    stopIndex = 0,
    vehicle = nil,
    blip = nil,
    ped = nil,
    complete = false,
    bagProps = {},
    collectedBags = 0,
    currentBag = nil
}

local function notify(payload)
    AzJobs.Client.Notify(payload)
end

local function clearBags()
    for _, prop in ipairs(State.bagProps) do
        AzJobs.Client.DeleteEntitySafe(prop)
    end
    State.bagProps = {}
    State.collectedBags = 0
    State.currentBag = nil
end

local function cleanup(deleteVehicle)
    clearBags()
    if deleteVehicle and State.vehicle then
        AzJobs.Client.DeleteEntitySafe(State.vehicle)
    end
    if State.blip then
        AzJobs.Client.RemoveBlipSafe(State.blip)
        State.blip = nil
    end
    State.active = false
    State.routeId = nil
    State.route = {}
    State.stopIndex = 0
    State.vehicle = nil
    State.complete = false
end

local function setRouteBlip()
    if State.blip then
        AzJobs.Client.RemoveBlipSafe(State.blip)
        State.blip = nil
    end

    if State.complete then
        State.blip = AzJobs.Client.RouteBlip(Config.Vehicle.returnPoint, 67, 2, 'Return Garbage Truck')
        return
    end

    local stop = State.route[State.stopIndex]
    if not stop then return end
    State.blip = AzJobs.Client.RouteBlip(vec3(stop.x, stop.y, stop.z), 318, 2, 'Garbage Pickup Stop')
end

local function spawnBagsForStop(stop)
    clearBags()
    local model = 'prop_rub_binbag_sd_01'
    for i = 1, (Config.Route.bagsPerStop or 3) do
        local off = Config.BagOffsets[i] or vec3(0.0, 0.0, 0.0)
        local bag = CreateObject(joaat(model), stop.x + off.x, stop.y + off.y, stop.z + off.z, false, false, false)
        PlaceObjectOnGroundProperly(bag)
        FreezeEntityPosition(bag, true)
        SetEntityAsMissionEntity(bag, true, true)
        State.bagProps[#State.bagProps + 1] = bag
    end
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
            name = 'az_garbage_start',
            icon = 'fa-solid fa-truck-moving',
            label = 'Start Garbage Shift',
            onSelect = function()
                TriggerServerEvent('az_garbage:requestStart')
            end,
            canInteract = function()
                return not State.active
            end
        },
        {
            name = 'az_garbage_cancel',
            icon = 'fa-solid fa-square-xmark',
            label = 'Cancel Garbage Shift',
            onSelect = function()
                TriggerServerEvent('az_garbage:cancelShift')
                cleanup(true)
            end,
            canInteract = function()
                return State.active
            end
        },
        {
            name = 'garbage_tutorial',
            icon = 'fa-solid fa-circle-info',
            label = 'View Job Tutorial',
            onSelect = function()
                AzJobs.Client.ShowTutorial('Garbage Walkthrough', {
                    'Clock in and take the garbage truck.',
                    'Collect every bag at the marked stop, then return the truck for your completion bonus.',
                })
            end
        }
    })
end

RegisterNetEvent('az_garbage:notify', function(payload)
    notify(payload)
end)

RegisterNetEvent('az_garbage:startApproved', function(routeId, route)
    cleanup(true)
    State.active = true
    State.routeId = routeId
    State.route = route or {}
    State.stopIndex = 1
    State.complete = false
    State.vehicle = AzJobs.Client.SpawnVehicle(Config.Vehicle.model, Config.Vehicle.spawn, Config.Vehicle.spawn.w, true)
    setRouteBlip()
    AzJobs.Client.ShowTutorial('Garbage Shift Started', {'Drive the route and step out at each stop.','Collect every bag on the ground before moving to the next location.'})
    notify({ type = 'success', title = 'Garbage', description = 'Shift started. Drive the route and collect each bag pile.' })
end)

RegisterNetEvent('az_garbage:advanceStop', function(nextStop)
    clearBags()
    State.stopIndex = nextStop
    setRouteBlip()
    notify({ type = 'inform', title = 'Garbage', description = 'Next pickup stop marked on your GPS.' })
end)

RegisterNetEvent('az_garbage:routeComplete', function()
    clearBags()
    State.complete = true
    setRouteBlip()
end)

RegisterNetEvent('az_garbage:forceCleanup', function()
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
                DrawMarker(1, Config.Vehicle.returnPoint.x, Config.Vehicle.returnPoint.y, Config.Vehicle.returnPoint.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 3.0, 3.0, 1.0, 46, 204, 113, 120, false, true, 2, false, nil, nil, false)
            end
            if dist < 5.0 and State.vehicle and IsPedInVehicle(ped, State.vehicle, false) and IsControlJustReleased(0, 38) then
                TriggerServerEvent('az_garbage:finishShift', State.routeId)
                cleanup(true)
            end
            goto continue
        end

        local stop = State.route[State.stopIndex]
        if stop then
            local stopVec = vec3(stop.x, stop.y, stop.z)
            local dist = #(coords - stopVec)
            if dist < (Config.Route.drawDistance or 35.0) then
                DrawMarker(1, stop.x, stop.y, stop.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 4.0, 4.0, 1.0, 46, 204, 113, 120, false, true, 2, false, nil, nil, false)
            end

            if dist < 12.0 and State.vehicle and IsPedInVehicle(ped, State.vehicle, false) then
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName('Park up, get out, and collect the trash bags at this stop.')
                EndTextCommandDisplayHelp(0, false, true, -1)
            end

            if dist < 10.0 and #State.bagProps == 0 then
                spawnBagsForStop(stop)
            end

            for i = #State.bagProps, 1, -1 do
                local bag = State.bagProps[i]
                if DoesEntityExist(bag) then
                    local bagCoords = GetEntityCoords(bag)
                    local bagDist = #(coords - bagCoords)
                    if bagDist < 15.0 then
                        DrawMarker(2, bagCoords.x, bagCoords.y, bagCoords.z + 0.25, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.22, 0.22, 0.22, 46, 204, 113, 170, false, true, 2, false, nil, nil, false)
                    end
                    if bagDist < (Config.Route.interactDistance or 2.0) and not IsPedInAnyVehicle(ped, false) then
                        BeginTextCommandDisplayHelp('STRING')
                        AddTextComponentSubstringPlayerName('Press ~INPUT_CONTEXT~ to collect this trash bag.')
                        EndTextCommandDisplayHelp(0, false, true, -1)
                        if IsControlJustReleased(0, 38) then
                            local done = AzJobs.Client.Progress({ duration = 1800, label = 'Collecting trash...', canCancel = true })
                            if done then
                                AzJobs.Client.DeleteEntitySafe(bag)
                                table.remove(State.bagProps, i)
                                State.collectedBags = State.collectedBags + 1
                                if State.collectedBags >= (Config.Route.bagsPerStop or 3) then
                                    TriggerServerEvent('az_garbage:completeStop', State.routeId, State.stopIndex)
                                end
                                break
                            end
                        end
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
