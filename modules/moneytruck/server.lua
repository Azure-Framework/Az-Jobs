if not AzJobs.IsEnabled('moneytruck') then return end
local Config = AzJobs.GetModuleConfig('moneytruck')

local Active = {}

RegisterNetEvent('az_moneytruck:requestStart', function()
    local src = source
    local okRun, err = xpcall(function()
        local ok = AzJobs.Server.EnsureJob(src, Config.JobName, Config)
        if not ok then
            TriggerClientEvent('az_moneytruck:notify', src, { type = 'error', title = 'Money Truck', description = 'You are not assigned to money transport.' })
            TriggerClientEvent('az_moneytruck:startDenied', src)
            return
        end
        if Active[src] then
            TriggerClientEvent('az_moneytruck:notify', src, { type = 'warning', title = 'Money Truck', description = 'You already have an active run.' })
            return
        end

        Active[src] = {
            active = true,
            stopIndex = 1
        }
        TriggerClientEvent('az_moneytruck:startOk', src)
    end, debug.traceback)

    if not okRun then
        print(('[Az-Jobs] requestStart error in moneytruck: %s'):format(err))
        TriggerClientEvent('az_moneytruck:notify', src, { type = 'error', title = 'Money Truck', description = 'Start failed. Check server console or enable Az-Jobs debug.' })
        TriggerClientEvent('az_moneytruck:startDenied', src)
    end
end)

RegisterNetEvent('az_moneytruck:pos', function(x, y, z)
    local src = source
    if not Active[src] then return end
    TriggerClientEvent('az_moneytruck:blip', -1, src, x, y, z)
end)

RegisterNetEvent('az_moneytruck:stopComplete', function(stopIndex)
    local src = source
    local state = Active[src]
    if not state then return end
    if stopIndex ~= state.stopIndex then return end

    local ped = GetPlayerPed(src)
    if ped == 0 then return end
    local coords = GetEntityCoords(ped)
    local stop = Config.Banks[stopIndex]
    if not stop or #(coords - stop) > 12.0 then return end

    AzJobs.Server.AddMoney(src, Config.Route.payPerStop or 450, Config.FrameworkResource)
    state.stopIndex = state.stopIndex + 1
end)

RegisterNetEvent('az_moneytruck:finish', function()
    local src = source
    if not Active[src] then return end
    AzJobs.Server.AddMoney(src, Config.Route.completeBonus or 650, Config.FrameworkResource)
    Active[src] = nil
    TriggerClientEvent('az_moneytruck:blipRemove', -1, src)
end)

RegisterNetEvent('az_moneytruck:cancel', function()
    local src = source
    if not Active[src] then return end
    Active[src] = nil
    TriggerClientEvent('az_moneytruck:blipRemove', -1, src)
    TriggerClientEvent('az_moneytruck:forceCleanup', src)
end)

AddEventHandler('playerDropped', function()
    local src = source
    if Active[src] then
        Active[src] = nil
        TriggerClientEvent('az_moneytruck:blipRemove', -1, src)
    end
end)
