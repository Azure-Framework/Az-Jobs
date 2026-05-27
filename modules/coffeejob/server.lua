if not AzJobs.IsEnabled('coffeejob') then return end
local Config = AzJobs.GetModuleConfig('coffeejob')

local Active = {}

local function shallowCopy(list)
    local out = {}
    for i = 1, #list do out[i] = list[i] end
    return out
end

local function pickStops()
    local pool = shallowCopy(Config.Destinations)
    local count = math.random(math.min(Config.Route.minStops, #pool), math.min(Config.Route.maxStops, #pool))
    local route = {}
    for i = 1, count do
        local idx = math.random(1, #pool)
        route[#route + 1] = { coords = pool[idx], drink = Config.Drinks[math.random(1, #Config.Drinks)] }
        table.remove(pool, idx)
    end
    return route
end

RegisterNetEvent('az_coffeejob:requestStart', function()
    local src = source
    local ok = AzJobs.Server.EnsureJob(src, Config.JobName, Config)
    if not ok then
        TriggerClientEvent('az_coffeejob:notify', src, { type='error', title='Bean Machine', description='You are not clocked in as a barista courier.' })
        return
    end
    if Active[src] then
        TriggerClientEvent('az_coffeejob:notify', src, { type='warning', title='Bean Machine', description='You already have an active delivery run.' })
        return
    end

    Active[src] = {
        route = pickStops(),
        stopIndex = 1,
        prepared = false,
        completed = 0
    }
    TriggerClientEvent('az_coffeejob:startApproved', src, Active[src].route)
end)

RegisterNetEvent('az_coffeejob:markPrepared', function()
    local src = source
    local state = Active[src]
    if not state then return end
    state.prepared = true
    TriggerClientEvent('az_coffeejob:prepared', src)
end)

RegisterNetEvent('az_coffeejob:completeStop', function(stopIndex)
    local src = source
    local state = Active[src]
    if not state or not state.prepared then return end
    if stopIndex ~= state.stopIndex then return end
    local stop = state.route[stopIndex]
    if not stop then return end

    local ped = GetPlayerPed(src)
    if ped == 0 then return end
    local coords = GetEntityCoords(ped)
    if #(coords - stop.coords) > 10.0 then return end

    state.completed = state.completed + 1
    state.stopIndex = state.stopIndex + 1
    AzJobs.Server.AddMoney(src, Config.Route.payPerStop or 115, Config.FrameworkResource)

    if state.stopIndex > #state.route then
        TriggerClientEvent('az_coffeejob:routeComplete', src)
    else
        TriggerClientEvent('az_coffeejob:advanceStop', src, state.stopIndex)
    end
end)

RegisterNetEvent('az_coffeejob:finishShift', function()
    local src = source
    local state = Active[src]
    if not state or state.completed < #state.route then return end
    Active[src] = nil
    AzJobs.Server.AddMoney(src, Config.Route.bonus or 180, Config.FrameworkResource)
    TriggerClientEvent('az_coffeejob:notify', src, { type='success', title='Bean Machine', description='Run complete. Delivery bonus paid.' })
    TriggerClientEvent('az_coffeejob:forceCleanup', src)
end)

RegisterNetEvent('az_coffeejob:cancelShift', function()
    local src = source
    Active[src] = nil
    TriggerClientEvent('az_coffeejob:forceCleanup', src)
    TriggerClientEvent('az_coffeejob:notify', src, { type='inform', title='Bean Machine', description='Run cancelled.' })
end)

AddEventHandler('playerDropped', function()
    Active[source] = nil
end)
