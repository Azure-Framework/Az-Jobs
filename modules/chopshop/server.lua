if not AzJobs.IsEnabled('chopshop') then return end
local Config = AzJobs.GetModuleConfig('chopshop')

local Active = {}

RegisterNetEvent('az_chopshop:requestStart', function()
    local src = source
    local ok = AzJobs.Server.EnsureJob(src, Config.JobName, Config)
    if not ok then
        TriggerClientEvent('az_chopshop:notify', src, { type='error', title='Chop Shop', description='You are not assigned to the dismantle crew.' })
        return
    end
    if Active[src] then
        TriggerClientEvent('az_chopshop:notify', src, { type='warning', title='Chop Shop', description='You already have an active contract.' })
        return
    end
    local spawn = Config.JobLocations[math.random(1, #Config.JobLocations)]
    local model = Config.VehicleModels[math.random(1, #Config.VehicleModels)]
    Active[src] = { model = model, location = spawn, vinFound = false, dismantled = 0 }
    TriggerClientEvent('az_chopshop:startApproved', src, model, spawn)
end)

RegisterNetEvent('az_chopshop:markVinFound', function()
    local src = source
    local state = Active[src]
    if not state or state.vinFound then return end
    state.vinFound = true
    TriggerClientEvent('az_chopshop:vinFound', src)
end)

RegisterNetEvent('az_chopshop:removePart', function()
    local src = source
    local state = Active[src]
    if not state or not state.vinFound then return end
    state.dismantled = state.dismantled + 1
    if state.dismantled >= (Config.Route.partsRequired or 3) then
        local payout = math.random(Config.Route.minPayout or 700, Config.Route.maxPayout or 1450)
        AzJobs.Server.AddMoney(src, payout, Config.FrameworkResource)
        Active[src] = nil
        TriggerClientEvent('az_chopshop:jobComplete', src, payout)
    else
        TriggerClientEvent('az_chopshop:partRemoved', src, state.dismantled, Config.Route.partsRequired or 3)
    end
end)

RegisterNetEvent('az_chopshop:cancelShift', function()
    local src = source
    Active[src] = nil
    TriggerClientEvent('az_chopshop:forceCleanup', src)
    TriggerClientEvent('az_chopshop:notify', src, { type='inform', title='Chop Shop', description='Contract cancelled.' })
end)

AddEventHandler('playerDropped', function() Active[source] = nil end)
