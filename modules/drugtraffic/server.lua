if not AzJobs.IsEnabled('drugtraffic') then return end
local Config = AzJobs.GetModuleConfig('drugtraffic')

local Active = {}

local function shallowCopy(list)
    local out = {}
    for i = 1, #list do out[i] = list[i] end
    return out
end

local function pickDrops()
    local pool = shallowCopy(Config.DropPositions)
    local route = {}
    local count = math.min(Config.Route.dropCount or 3, #pool)
    for i = 1, count do
        local idx = math.random(1, #pool)
        route[#route + 1] = pool[idx]
        table.remove(pool, idx)
    end
    return route
end

RegisterNetEvent('az_drugtraffic:requestStart', function()
    local src = source
    local ok = AzJobs.Server.EnsureJob(src, Config.JobName, Config)
    if not ok then
        TriggerClientEvent('az_drugtraffic:notify', src, { type='error', title='Dead Drop', description='You are not assigned to courier this route.' })
        return
    end
    if Active[src] then
        TriggerClientEvent('az_drugtraffic:notify', src, { type='warning', title='Dead Drop', description='You already have an active run.' })
        return
    end
    Active[src] = { route = pickDrops(), stopIndex = 1, pickedUp = false, completed = 0 }
    TriggerClientEvent('az_drugtraffic:startApproved', src, Active[src].route)
end)

RegisterNetEvent('az_drugtraffic:markPickup', function()
    local src = source
    local state = Active[src]
    if not state then return end
    state.pickedUp = true
    TriggerClientEvent('az_drugtraffic:pickupComplete', src)
end)

RegisterNetEvent('az_drugtraffic:completeDrop', function(stopIndex)
    local src = source
    local state = Active[src]
    if not state or not state.pickedUp then return end
    if stopIndex ~= state.stopIndex then return end
    local stop = state.route[stopIndex]
    if not stop then return end

    local ped = GetPlayerPed(src)
    if ped == 0 then return end
    local coords = GetEntityCoords(ped)
    if #(coords - stop) > 10.0 then return end

    state.completed = state.completed + 1
    state.stopIndex = state.stopIndex + 1
    AzJobs.Server.AddMoney(src, Config.Route.payPerDrop or 600, Config.FrameworkResource)

    if state.stopIndex > #state.route then
        TriggerClientEvent('az_drugtraffic:routeComplete', src)
    else
        TriggerClientEvent('az_drugtraffic:advanceStop', src, state.stopIndex)
    end
end)

RegisterNetEvent('az_drugtraffic:finishShift', function()
    local src = source
    local state = Active[src]
    if not state or state.completed < #state.route then return end
    Active[src] = nil
    AzJobs.Server.AddMoney(src, Config.Route.bonus or 800, Config.FrameworkResource)
    TriggerClientEvent('az_drugtraffic:notify', src, { type='success', title='Dead Drop', description='Run finished. Bonus paid.' })
    TriggerClientEvent('az_drugtraffic:forceCleanup', src)
end)

RegisterNetEvent('az_drugtraffic:cancelShift', function()
    local src = source
    Active[src] = nil
    TriggerClientEvent('az_drugtraffic:forceCleanup', src)
    TriggerClientEvent('az_drugtraffic:notify', src, { type='inform', title='Dead Drop', description='Run cancelled.' })
end)

AddEventHandler('playerDropped', function() Active[source] = nil end)
