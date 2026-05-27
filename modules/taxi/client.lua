if not AzJobs.IsEnabled('taxi') then return end
local Config = AzJobs.GetModuleConfig('taxi')

local State = {
    active = false,
    shiftId = nil,
    vehicle = nil,
    blip = nil,
    ped = nil,
    fare = nil,
    passenger = nil,
    pickupOrigin = nil,
    fareDistance = 0.0,
    lastVehicleCoords = nil,
    meterReady = false
}

local function notify(payload)
    AzJobs.Client.Notify(payload)
end

local function clearPassenger()
    if State.passenger then
        AzJobs.Client.DeleteEntitySafe(State.passenger)
        State.passenger = nil
    end
end

local function cleanup(deleteVehicle)
    clearPassenger()
    if deleteVehicle and State.vehicle then
        AzJobs.Client.DeleteEntitySafe(State.vehicle)
    end
    if State.blip then
        AzJobs.Client.RemoveBlipSafe(State.blip)
        State.blip = nil
    end
    State.active = false
    State.shiftId = nil
    State.vehicle = nil
    State.fare = nil
    State.pickupOrigin = nil
    State.fareDistance = 0.0
    State.lastVehicleCoords = nil
    State.meterReady = false
end

local function setFareBlip(coords, label)
    if State.blip then
        AzJobs.Client.RemoveBlipSafe(State.blip)
        State.blip = nil
    end
    State.blip = AzJobs.Client.RouteBlip(vec3(coords.x, coords.y, coords.z), 280, 5, label)
end

local function ensureStartPed()
    if State.ped and DoesEntityExist(State.ped) then return end
    local ped = AzJobs.Client.SpawnPed(Config.StartPed.model, Config.StartPed.coords, Config.StartPed.coords.w, Config.StartPed.scenario)
    State.ped = ped

    if Config.StartBlip then
        AzJobs.Client.CreateStaticBlip(Config.StartBlip.coords, Config.StartBlip.sprite, Config.StartBlip.colour, Config.StartBlip.scale, Config.StartBlip.label, Config.StartBlip.shortRange)
    end

    exports.ox_target:addLocalEntity(ped, {
        {
            name = 'az_taxi_start',
            icon = 'fa-solid fa-taxi',
            label = 'Start Taxi Shift',
            onSelect = function()
                TriggerServerEvent('az_taxi:requestStart')
            end,
            canInteract = function()
                return not State.active
            end
        },
        {
            name = 'az_taxi_request_fare',
            icon = 'fa-solid fa-radio',
            label = 'Request Dispatcher Fare',
            onSelect = function()
                if State.shiftId then
                    TriggerServerEvent('az_taxi:requestFare', State.shiftId)
                end
            end,
            canInteract = function()
                return State.active and State.meterReady and not State.fare
            end
        },
        {
            name = 'az_taxi_end',
            icon = 'fa-solid fa-square-xmark',
            label = 'End Taxi Shift',
            onSelect = function()
                if State.shiftId then
                    TriggerServerEvent('az_taxi:endShift', State.shiftId)
                end
                cleanup(true)
            end,
            canInteract = function()
                return State.active
            end
        },
        {
            name = 'taxi_tutorial',
            icon = 'fa-solid fa-circle-info',
            label = 'View Job Tutorial',
            onSelect = function()
                AzJobs.Client.ShowTutorial('Taxi Walkthrough', {
                    'Start your shift and prep the cab before taking passengers.',
                    'Request a fare from dispatch, pick up the rider, then drive smoothly to the destination.',
                    'Finish the fare and request another or end the shift.'
                })
            end
        }
    })
end

RegisterNetEvent('az_taxi:notify', function(payload)
    notify(payload)
end)

RegisterNetEvent('az_taxi:startApproved', function(shiftId)
    cleanup(true)
    State.active = true
    State.shiftId = shiftId
    State.vehicle = AzJobs.Client.SpawnVehicle(Config.Vehicle.model, Config.Vehicle.spawn, Config.Vehicle.spawn.w, true)
    State.lastVehicleCoords = GetEntityCoords(State.vehicle)
    State.meterReady = false
    setFareBlip(Config.Vehicle.spawn, 'Taxi Prep')
    AzJobs.Client.ShowTutorial('Taxi Shift Started', {
        'Get in the cab and prep the meter before accepting your first dispatch.',
        'Once the meter is live, use the rank manager to pull a fare.'
    })
    notify({ type = 'success', title = 'Taxi', description = 'Shift started. Prep the cab to unlock dispatch jobs.' })
end)

RegisterNetEvent('az_taxi:newFare', function(fare)
    clearPassenger()
    State.fare = fare
    State.pickupOrigin = vec3(fare.pickup.x, fare.pickup.y, fare.pickup.z)
    State.fareDistance = 0.0
    setFareBlip(fare.pickup, 'Taxi Pickup')
    local model = Config.Fares.pickupModels[math.random(1, #Config.Fares.pickupModels)]
    State.passenger = AzJobs.Client.SpawnPed(model, fare.pickup, fare.pickup.w, nil)
    notify({ type = 'inform', title = 'Taxi', description = 'New fare assigned. Pick up the passenger.' })
end)

RegisterNetEvent('az_taxi:beginDropoff', function(fare)
    State.fare = fare
    setFareBlip(fare.dropoff, 'Taxi Dropoff')
    notify({ type = 'inform', title = 'Taxi', description = 'Passenger onboard. Take them to the destination.' })
end)

RegisterNetEvent('az_taxi:fareCleared', function()
    clearPassenger()
    State.fare = nil
    State.pickupOrigin = nil
    State.fareDistance = 0.0
    if State.blip then
        AzJobs.Client.RemoveBlipSafe(State.blip)
        State.blip = nil
    end
end)

RegisterNetEvent('az_taxi:forceCleanup', function()
    cleanup(true)
end)

CreateThread(function()
    while not (AzJobs and AzJobs.Client and AzJobs.Client.SpawnPed) do Wait(0) end
    ensureStartPed()
    while true do
        Wait(0)
        if not State.active then goto continue end

        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)

        if State.vehicle and DoesEntityExist(State.vehicle) and IsPedInVehicle(ped, State.vehicle, false) then
            local vehCoords = GetEntityCoords(State.vehicle)
            if State.lastVehicleCoords then
                State.fareDistance = State.fareDistance + #(vehCoords - State.lastVehicleCoords)
            end
            State.lastVehicleCoords = vehCoords
        end

        if not State.meterReady then
            local prepPoint = vec3(Config.Vehicle.spawn.x, Config.Vehicle.spawn.y, Config.Vehicle.spawn.z)
            local dist = #(coords - prepPoint)
            if dist < 18.0 then
                DrawMarker(1, prepPoint.x, prepPoint.y, prepPoint.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 2.6, 2.6, 0.9, 241, 196, 15, 120, false, true, 2, false, nil, nil, false)
            end
            if dist < (Config.Fares.interactDistance or 3.0) and State.vehicle and IsPedInVehicle(ped, State.vehicle, false) then
                local task = Config.Fares.prepChecklist[math.random(1, #Config.Fares.prepChecklist)]
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName(('Press ~INPUT_CONTEXT~ to %s.'):format(task))
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) then
                    local done = AzJobs.Client.Progress({ duration = Config.Fares.prepTimeMs or 2400, label = 'Preparing taxi for service...', canCancel = false })
                    if done then
                        State.meterReady = true
                        if State.blip then
                            AzJobs.Client.RemoveBlipSafe(State.blip)
                            State.blip = nil
                        end
                        notify({ type = 'inform', title = 'Taxi', description = 'Cab ready. Request a fare from dispatch.' })
                    end
                end
            end
            goto continue
        end

        if not State.fare then
            local depotPoint = vec3(Config.StartPed.coords.x, Config.StartPed.coords.y, Config.StartPed.coords.z)
            local depotDist = #(coords - depotPoint)
            if depotDist < 15.0 then
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName('Use the dispatcher target on the taxi rank manager to get a new fare.')
                EndTextCommandDisplayHelp(0, false, true, -1)
            end
            goto continue
        end

        if State.fare.stage == 'pickup' then
            local pickup = vec3(State.fare.pickup.x, State.fare.pickup.y, State.fare.pickup.z)
            local dist = #(coords - pickup)
            if dist < (Config.Fares.drawDistance or 30.0) then
                DrawMarker(1, pickup.x, pickup.y, pickup.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 2.8, 2.8, 1.0, 241, 196, 15, 120, false, true, 2, false, nil, nil, false)
            end
            if dist < (Config.Fares.interactDistance or 3.0) and State.passenger and State.vehicle and IsPedInVehicle(ped, State.vehicle, false) then
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName('Press ~INPUT_CONTEXT~ to pick up the passenger.')
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) then
                    local done = AzJobs.Client.Progress({ duration = 2000, label = 'Helping passenger into the cab...', canCancel = false })
                    if done then
                        ClearPedTasksImmediately(State.passenger)
                        TaskEnterVehicle(State.passenger, State.vehicle, 10000, 2, 1.0, 1, 0)
                        Wait(2500)
                        TriggerServerEvent('az_taxi:passengerBoarded', State.shiftId, State.fare.id)
                    end
                end
            end
        elseif State.fare.stage == 'dropoff' then
            local drop = vec3(State.fare.dropoff.x, State.fare.dropoff.y, State.fare.dropoff.z)
            local dist = #(coords - drop)
            if dist < (Config.Fares.drawDistance or 30.0) then
                DrawMarker(1, drop.x, drop.y, drop.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 2.8, 2.8, 1.0, 52, 152, 219, 120, false, true, 2, false, nil, nil, false)
            end
            if dist < (Config.Fares.interactDistance or 3.0) and State.vehicle and IsPedInVehicle(ped, State.vehicle, false) then
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName('Press ~INPUT_CONTEXT~ to finish the fare.')
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) then
                    local done = AzJobs.Client.Progress({ duration = 1500, label = 'Completing fare...', canCancel = false })
                    if done then
                        if State.passenger and DoesEntityExist(State.passenger) then
                            TaskLeaveVehicle(State.passenger, State.vehicle, 0)
                            Wait(1500)
                            TaskWanderStandard(State.passenger, 10.0, 10)
                        end
                        TriggerServerEvent('az_taxi:completeFare', State.shiftId, State.fare.id, math.floor(State.fareDistance / 100.0))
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
