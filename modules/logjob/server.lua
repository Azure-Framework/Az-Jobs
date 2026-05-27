if not AzJobs.IsEnabled('logjob') then return end
local Config = AzJobs.GetModuleConfig('logjob')

local Active = {}

RegisterNetEvent('az_logjob:requestStart', function()
    local src = source
    local ok = AzJobs.Server.EnsureJob(src, Config.JobName, Config)
    if not ok then
        TriggerClientEvent('az_logjob:notify', src, { type='error', title='Lumber Haul', description='You are not assigned to the hauler crew.' })
        return
    end
    if Active[src] then
        TriggerClientEvent('az_logjob:notify', src, { type='warning', title='Lumber Haul', description='You already have an active haul.' })
        return
    end
    local dest = Config.Destinations[math.random(1, #Config.Destinations)]
    Active[src] = { loaded = false, delivered = false, destination = dest }
    TriggerClientEvent('az_logjob:startApproved', src, dest)
end)

RegisterNetEvent('az_logjob:markLoaded', function()
    local src = source
    local state = Active[src]
    if not state or state.loaded then return end
    state.loaded = true
    TriggerClientEvent('az_logjob:loaded', src)
end)

RegisterNetEvent('az_logjob:deliverLoad', function()
    local src = source
    local state = Active[src]
    if not state or not state.loaded or state.delivered then return end
    local ped = GetPlayerPed(src)
    if ped == 0 then return end
    local coords = GetEntityCoords(ped)
    if #(coords - state.destination.coords) > 12.0 then return end
    state.delivered = true
    AzJobs.Server.AddMoney(src, Config.Route.pay or 850, Config.FrameworkResource)
    TriggerClientEvent('az_logjob:delivered', src)
end)

RegisterNetEvent('az_logjob:finishShift', function()
    local src = source
    local state = Active[src]
    if not state or not state.delivered then return end
    Active[src] = nil
    AzJobs.Server.AddMoney(src, Config.Route.bonus or 300, Config.FrameworkResource)
    TriggerClientEvent('az_logjob:notify', src, { type='success', title='Lumber Haul', description='Haul complete. Return bonus paid.' })
    TriggerClientEvent('az_logjob:forceCleanup', src)
end)

RegisterNetEvent('az_logjob:cancelShift', function()
    local src = source
    Active[src] = nil
    TriggerClientEvent('az_logjob:forceCleanup', src)
    TriggerClientEvent('az_logjob:notify', src, { type='inform', title='Lumber Haul', description='Haul cancelled.' })
end)

AddEventHandler('playerDropped', function() Active[source] = nil end)
