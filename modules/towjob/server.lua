if not AzJobs.IsEnabled('towjob') then return end
local Config = AzJobs.GetModuleConfig('towjob')

local Active = {}

local function randomCall()
    return Config.CallAnchors[math.random(1, #Config.CallAnchors)], Config.DisabledModels[math.random(1, #Config.DisabledModels)]
end

RegisterNetEvent('az_towjob:requestStart', function()
    local src = source
    local ok = AzJobs.Server.EnsureJob(src, Config.JobName, Config)
    if not ok then
        TriggerClientEvent('az_towjob:notify', src, { type='error', title='Tow Ops', description='You are not assigned to tow operations.' })
        return
    end
    if Active[src] then
        TriggerClientEvent('az_towjob:notify', src, { type='warning', title='Tow Ops', description='You already have an active call.' })
        return
    end
    local anchor, model = randomCall()
    Active[src] = { anchor = anchor, model = model, inspected = false, secured = false }
    TriggerClientEvent('az_towjob:startApproved', src, anchor, model)
end)

RegisterNetEvent('az_towjob:markInspected', function()
    local src = source
    local state = Active[src]
    if not state or state.inspected then return end
    state.inspected = true
    TriggerClientEvent('az_towjob:inspected', src)
end)

RegisterNetEvent('az_towjob:markSecured', function()
    local src = source
    local state = Active[src]
    if not state or not state.inspected or state.secured then return end
    state.secured = true
    AzJobs.Server.AddMoney(src, Config.Route.pay or 520, Config.FrameworkResource)
    TriggerClientEvent('az_towjob:secured', src)
end)

RegisterNetEvent('az_towjob:finishShift', function()
    local src = source
    local state = Active[src]
    if not state or not state.secured then return end
    Active[src] = nil
    AzJobs.Server.AddMoney(src, Config.Route.bonus or 260, Config.FrameworkResource)
    TriggerClientEvent('az_towjob:notify', src, { type='success', title='Tow Ops', description='Call complete. Return bonus paid.' })
    TriggerClientEvent('az_towjob:forceCleanup', src)
end)

RegisterNetEvent('az_towjob:cancelShift', function()
    local src = source
    Active[src] = nil
    TriggerClientEvent('az_towjob:forceCleanup', src)
    TriggerClientEvent('az_towjob:notify', src, { type='inform', title='Tow Ops', description='Call cancelled.' })
end)

AddEventHandler('playerDropped', function() Active[source] = nil end)
