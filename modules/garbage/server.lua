if not AzJobs.IsEnabled('garbage') then return end
local Config = AzJobs.GetModuleConfig('garbage')

local Active = {}

local function shallowCopy(list)
    local out = {}
    for i = 1, #list do out[i] = list[i] end
    return out
end

local function pickRoute()
    local pool = shallowCopy(Config.Stops)
    local picked = {}
    local minStops = math.min(Config.Route.minStops or 4, #pool)
    local maxStops = math.min(Config.Route.maxStops or 6, #pool)
    local count = math.random(minStops, maxStops)
    for _ = 1, count do
        local idx = math.random(1, #pool)
        picked[#picked + 1] = pool[idx]
        table.remove(pool, idx)
    end
    return picked
end

RegisterNetEvent('az_garbage:requestStart', function()
    local src = source
    local okRun, err = xpcall(function()
        local ok = AzJobs.Server.EnsureJob(src, Config.JobName, Config)
        if not ok then
            TriggerClientEvent('az_garbage:notify', src, { type = 'error', title = 'Garbage', description = 'You are not assigned to sanitation.' })
            return
        end
        if Active[src] then
            TriggerClientEvent('az_garbage:notify', src, { type = 'warning', title = 'Garbage', description = 'You already have an active sanitation route.' })
            return
        end

        local route = pickRoute()
        local routeId = ('gb_%s_%s'):format(src, os.time())
        Active[src] = {
            id = routeId,
            route = route,
            stopIndex = 1,
            finishedStops = 0
        }

        TriggerClientEvent('az_garbage:startApproved', src, routeId, route)
    end, debug.traceback)

    if not okRun then
        print(('[Az-Jobs] requestStart error in garbage: %s'):format(err))
        TriggerClientEvent('az_garbage:notify', src, { type = 'error', title = 'Garbage', description = 'Start failed. Check server console or enable Az-Jobs debug.' })
    end
end)

RegisterNetEvent('az_garbage:completeStop', function(routeId, stopIndex)
    local src = source
    local state = Active[src]
    if not state or state.id ~= routeId then return end
    if stopIndex ~= state.stopIndex then return end

    local ped = GetPlayerPed(src)
    if ped == 0 then return end
    local coords = GetEntityCoords(ped)
    local stop = state.route[stopIndex]
    local stopVec = vec3(stop.x, stop.y, stop.z)
    if #(coords - stopVec) > 15.0 then return end

    state.finishedStops = state.finishedStops + 1
    state.stopIndex = state.stopIndex + 1
    AzJobs.Server.AddMoney(src, Config.Route.payPerStop or 180, Config.FrameworkResource)

    if state.stopIndex > #state.route then
        TriggerClientEvent('az_garbage:routeComplete', src)
        TriggerClientEvent('az_garbage:notify', src, { type = 'success', title = 'Garbage', description = 'All trash collected. Return the truck to the yard.' })
        return
    end

    TriggerClientEvent('az_garbage:advanceStop', src, state.stopIndex)
end)

RegisterNetEvent('az_garbage:finishShift', function(routeId)
    local src = source
    local state = Active[src]
    if not state or state.id ~= routeId then return end
    if state.finishedStops < #state.route then return end

    AzJobs.Server.AddMoney(src, Config.Route.completeBonus or 300, Config.FrameworkResource)
    TriggerClientEvent('az_garbage:notify', src, {
        type = 'success',
        title = 'Garbage',
        description = ('Shift complete. Bonus paid: $%d'):format(Config.Route.completeBonus or 300)
    })
    Active[src] = nil
end)

RegisterNetEvent('az_garbage:cancelShift', function()
    local src = source
    if not Active[src] then return end
    Active[src] = nil
    TriggerClientEvent('az_garbage:forceCleanup', src)
    TriggerClientEvent('az_garbage:notify', src, { type = 'inform', title = 'Garbage', description = 'Shift cancelled.' })
end)

AddEventHandler('playerDropped', function()
    local src = source
    if Active[src] then
        Active[src] = nil
        TriggerClientEvent('az_garbage:forceCleanup', src)
    end
end)
