if not AzJobs.IsEnabled('taxi') then return end
local Config = AzJobs.GetModuleConfig('taxi')

local Active = {}

local function pick(tbl)
    return tbl[math.random(1, #tbl)]
end

RegisterNetEvent('az_taxi:requestStart', function()
    local src = source
    local okRun, err = xpcall(function()
        local ok = AzJobs.Server.EnsureJob(src, Config.JobName, Config)
        if not ok then
            TriggerClientEvent('az_taxi:notify', src, { type = 'error', title = 'Taxi', description = 'You are not assigned to taxi duty.' })
            return
        end
        if Active[src] then
            TriggerClientEvent('az_taxi:notify', src, { type = 'warning', title = 'Taxi', description = 'You already have an active taxi shift.' })
            return
        end

        Active[src] = {
            shiftId = ('tx_%s_%s'):format(src, os.time()),
            fare = nil,
            completed = 0
        }

        TriggerClientEvent('az_taxi:startApproved', src, Active[src].shiftId)
    end, debug.traceback)

    if not okRun then
        print(('[Az-Jobs] requestStart error in taxi: %s'):format(err))
        TriggerClientEvent('az_taxi:notify', src, { type = 'error', title = 'Taxi', description = 'Start failed. Check server console or enable Az-Jobs debug.' })
    end
end)

RegisterNetEvent('az_taxi:requestFare', function(shiftId)
    local src = source
    local state = Active[src]
    if not state or state.shiftId ~= shiftId then return end
    if state.fare then
        TriggerClientEvent('az_taxi:notify', src, { type = 'warning', title = 'Taxi', description = 'You already have an active fare.' })
        return
    end

    local pickup = pick(Config.Pickups)
    local dropoff = pick(Config.Dropoffs)
    local fareId = ('fare_%s_%s_%s'):format(src, os.time(), math.random(1000, 9999))
    state.fare = {
        id = fareId,
        pickup = pickup,
        dropoff = dropoff,
        stage = 'pickup'
    }

    TriggerClientEvent('az_taxi:newFare', src, state.fare)
end)

RegisterNetEvent('az_taxi:passengerBoarded', function(shiftId, fareId)
    local src = source
    local state = Active[src]
    if not state or state.shiftId ~= shiftId or not state.fare or state.fare.id ~= fareId then return end
    if state.fare.stage ~= 'pickup' then return end
    state.fare.stage = 'dropoff'
    TriggerClientEvent('az_taxi:beginDropoff', src, state.fare)
end)

RegisterNetEvent('az_taxi:completeFare', function(shiftId, fareId, distance)
    local src = source
    local state = Active[src]
    if not state or state.shiftId ~= shiftId or not state.fare or state.fare.id ~= fareId then return end
    if state.fare.stage ~= 'dropoff' then return end

    distance = math.max(0, math.floor(tonumber(distance) or 0))
    local payout = math.floor((Config.Fares.basePay or 220) + (distance * (Config.Fares.distanceMultiplier or 6)))
    AzJobs.Server.AddMoney(src, payout, Config.FrameworkResource)
    state.completed = state.completed + 1
    state.fare = nil

    TriggerClientEvent('az_taxi:fareCleared', src)
    TriggerClientEvent('az_taxi:notify', src, {
        type = 'success',
        title = 'Taxi',
        description = ('Fare completed. You earned $%d'):format(payout)
    })
end)

RegisterNetEvent('az_taxi:endShift', function(shiftId)
    local src = source
    local state = Active[src]
    if not state or state.shiftId ~= shiftId then return end
    Active[src] = nil
    TriggerClientEvent('az_taxi:forceCleanup', src)
end)

AddEventHandler('playerDropped', function()
    local src = source
    if Active[src] then
        Active[src] = nil
        TriggerClientEvent('az_taxi:forceCleanup', src)
    end
end)
