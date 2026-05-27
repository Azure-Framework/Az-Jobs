if not AzJobs.IsEnabled('gopostal') then return end
local Config = AzJobs.GetModuleConfig('gopostal')

local Active = {}

local function dbg(msg)
    if Config.Debug then
        print(('[az_gopostal] %s'):format(msg))
    end
end

local function shallowCopy(list)
    local out = {}
    for i = 1, #list do out[i] = list[i] end
    return out
end

local function pickRoute()
    local pool = shallowCopy(Config.Stops)
    local picked = {}
    local minStops = math.min(Config.Route.minStops or 5, #pool)
    local maxStops = math.min(Config.Route.maxStops or 8, #pool)
    local count = math.random(minStops, maxStops)
    for _ = 1, count do
        local idx = math.random(1, #pool)
        picked[#picked + 1] = pool[idx]
        table.remove(pool, idx)
    end
    return picked
end

local function clearShift(src)
    Active[src] = nil
    TriggerClientEvent('az_gopostal:forceCleanup', src)
end

RegisterNetEvent('az_gopostal:requestStart', function()
    local src = source
    local okRun, err = xpcall(function()
        local ok = AzJobs.Server.EnsureJob(src, Config.JobName, Config)
        if not ok then
            TriggerClientEvent('az_gopostal:notify', src, { type = 'error', title = 'GoPostal', description = 'You are not assigned to GoPostal.' })
            return
        end
        if Active[src] then
            TriggerClientEvent('az_gopostal:notify', src, { type = 'warning', title = 'GoPostal', description = 'You already have an active route.' })
            return
        end

        local route = pickRoute()
        local routeId = ('gp_%s_%s'):format(src, os.time())
        Active[src] = {
            id = routeId,
            route = route,
            stopIndex = 1,
            finishedStops = 0
        }

        dbg(('start %s with %s stops'):format(src, #route))
        TriggerClientEvent('az_gopostal:startApproved', src, routeId, route)
    end, debug.traceback)

    if not okRun then
        print(('[Az-Jobs] requestStart error in gopostal: %s'):format(err))
        TriggerClientEvent('az_gopostal:notify', src, { type = 'error', title = 'GoPostal', description = 'Start failed. Check server console or enable Az-Jobs debug.' })
    end
end)

RegisterNetEvent('az_gopostal:completeStop', function(routeId, stopIndex)
    local src = source
    local state = Active[src]
    if not state or state.id ~= routeId then return end
    if stopIndex ~= state.stopIndex then return end

    local ped = GetPlayerPed(src)
    if ped == 0 then return end
    local coords = GetEntityCoords(ped)
    local stop = state.route[stopIndex]
    local stopCoords = stop.coords or stop
    if #(coords - stopCoords) > 10.0 then return end

    state.finishedStops = state.finishedStops + 1
    state.stopIndex = state.stopIndex + 1
    AzJobs.Server.AddMoney(src, Config.Route.payPerStop or 120, Config.FrameworkResource)

    if state.stopIndex > #state.route then
        TriggerClientEvent('az_gopostal:routeComplete', src)
        TriggerClientEvent('az_gopostal:notify', src, {
            type = 'success',
            title = 'GoPostal',
            description = 'All deliveries done. Return the truck to the depot.'
        })
        return
    end

    TriggerClientEvent('az_gopostal:advanceStop', src, state.stopIndex)
end)

RegisterNetEvent('az_gopostal:finishShift', function(routeId)
    local src = source
    local state = Active[src]
    if not state or state.id ~= routeId then return end
    if state.finishedStops < #state.route then return end

    AzJobs.Server.AddMoney(src, Config.Route.completeBonus or 250, Config.FrameworkResource)
    TriggerClientEvent('az_gopostal:notify', src, {
        type = 'success',
        title = 'GoPostal',
        description = ('Route finished. Bonus paid: $%d'):format(Config.Route.completeBonus or 250)
    })

    Active[src] = nil
end)

RegisterNetEvent('az_gopostal:cancelShift', function()
    local src = source
    if not Active[src] then return end
    Active[src] = nil
    TriggerClientEvent('az_gopostal:notify', src, {
        type = 'inform',
        title = 'GoPostal',
        description = 'Route cancelled.'
    })
    TriggerClientEvent('az_gopostal:forceCleanup', src)
end)

AddEventHandler('playerDropped', function()
    clearShift(source)
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for src in pairs(Active) do
        clearShift(src)
    end
end)
