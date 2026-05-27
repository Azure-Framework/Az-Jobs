if not AzJobs.IsEnabled('amazon') then return end
local Config = AzJobs.GetModuleConfig('amazon')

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
    local maxStops = math.min(Config.Route.maxStops or 7, #pool)
    local count = math.random(minStops, maxStops)
    for i = 1, count do
        local idx = math.random(1, #pool)
        picked[#picked + 1] = {
            coords = pool[idx],
            recipient = Config.RecipientNames[math.random(1, #Config.RecipientNames)],
            item = Config.PackageItems[math.random(1, #Config.PackageItems)],
            note = Config.DeliveryNotes and Config.DeliveryNotes[math.random(1, #Config.DeliveryNotes)] or nil,
            action = Config.StopActions and Config.StopActions[math.random(1, #Config.StopActions)] or 'deliver'
        }
        table.remove(pool, idx)
    end
    return picked
end

RegisterNetEvent('az_amazon:requestStart', function()
    local src = source
    local okRun, err = xpcall(function()
        local ok = AzJobs.Server.EnsureJob(src, Config.JobName, Config)
        if not ok then
            TriggerClientEvent('az_amazon:notify', src, { type = 'error', title = 'Amazon', description = 'You are not assigned to package delivery.' })
            return
        end
        if Active[src] then
            TriggerClientEvent('az_amazon:notify', src, { type = 'warning', title = 'Amazon', description = 'You already have an active route.' })
            return
        end

        AzJobs.Server.GetMoney(src, Config.FrameworkResource, function(okMoney, cash)
            if not okMoney or cash < (Config.Vehicle.deposit or 300) then
                TriggerClientEvent('az_amazon:notify', src, {
                    type = 'error',
                    title = 'Amazon',
                    description = ('You need $%d cash for the van deposit.'):format(Config.Vehicle.deposit or 300)
                })
                return
            end

            local taken = AzJobs.Server.DeductMoney(src, Config.Vehicle.deposit or 300, Config.FrameworkResource)
            if not taken then
                TriggerClientEvent('az_amazon:notify', src, { type = 'error', title = 'Amazon', description = 'Could not take the vehicle deposit.' })
                return
            end

            local route = pickRoute()
            local routeId = ('azn_%s_%s'):format(src, os.time())
            Active[src] = {
                id = routeId,
                route = route,
                stopIndex = 1,
                completed = 0
            }

            TriggerClientEvent('az_amazon:startApproved', src, routeId, route)
        end)
    end, debug.traceback)

    if not okRun then
        print(('[Az-Jobs] requestStart error in amazon: %s'):format(err))
        TriggerClientEvent('az_amazon:notify', src, { type = 'error', title = 'Amazon', description = 'Start failed. Check server console or enable Az-Jobs debug.' })
    end
end)

RegisterNetEvent('az_amazon:completeStop', function(routeId, stopIndex)
    local src = source
    local state = Active[src]
    if not state or state.id ~= routeId then return end
    if stopIndex ~= state.stopIndex then return end

    local ped = GetPlayerPed(src)
    if ped == 0 then return end
    local coords = GetEntityCoords(ped)
    local stop = state.route[stopIndex]
    if #(coords - stop.coords) > 10.0 then return end

    state.completed = state.completed + 1
    state.stopIndex = state.stopIndex + 1
    AzJobs.Server.AddMoney(src, Config.Route.payPerStop or 145, Config.FrameworkResource)

    if state.stopIndex > #state.route then
        TriggerClientEvent('az_amazon:routeComplete', src)
        return
    end

    TriggerClientEvent('az_amazon:advanceStop', src, state.stopIndex)
end)

RegisterNetEvent('az_amazon:finishShift', function(routeId)
    local src = source
    local state = Active[src]
    if not state or state.id ~= routeId then return end
    if state.completed < #state.route then return end

    AzJobs.Server.AddMoney(src, (Config.Vehicle.deposit or 300) + (Config.Route.completeBonus or 250), Config.FrameworkResource)
    TriggerClientEvent('az_amazon:notify', src, {
        type = 'success',
        title = 'Amazon',
        description = ('Route complete. Deposit returned and bonus paid.')
    })
    Active[src] = nil
end)

RegisterNetEvent('az_amazon:cancelShift', function()
    local src = source
    if not Active[src] then return end
    Active[src] = nil
    TriggerClientEvent('az_amazon:forceCleanup', src)
    TriggerClientEvent('az_amazon:notify', src, { type = 'inform', title = 'Amazon', description = 'Route cancelled. Deposit was not returned.' })
end)

AddEventHandler('playerDropped', function()
    local src = source
    if Active[src] then
        Active[src] = nil
        TriggerClientEvent('az_amazon:forceCleanup', src)
    end
end)
