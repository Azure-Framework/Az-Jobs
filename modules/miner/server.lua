if not AzJobs.IsEnabled('miner') then return end
local Config = AzJobs.GetModuleConfig('miner')

local Active = {}
local RawBags = {}
local ProcessedBags = {}

local function totalItems(tbl)
    local total = 0
    for _, v in pairs(tbl or {}) do total = total + (tonumber(v) or 0) end
    return total
end

local function cloneDisplayBag(src)
    local out = {}
    for k, v in pairs(RawBags[src] or {}) do
        out['raw_' .. k] = v
    end
    for k, v in pairs(ProcessedBags[src] or {}) do
        out['processed_' .. k] = v
    end
    return out
end

local function nearAnySpot(src, spots, maxDist)
    local ped = GetPlayerPed(src)
    if ped == 0 then return false end
    local coords = GetEntityCoords(ped)
    for _, spot in ipairs(spots) do
        if #(coords - spot) <= (maxDist or 8.0) then
            return true, coords
        end
    end
    return false, coords
end

RegisterNetEvent('az_miner:requestStart', function()
    local src = source
    local ok = AzJobs.Server.EnsureJob(src, Config.JobName, Config)
    if not ok then
        TriggerClientEvent('az_miner:notify', src, { type='error', title='Quarry', description='You are not assigned to the quarry crew.' })
        return
    end
    if Active[src] then
        TriggerClientEvent('az_miner:notify', src, { type='warning', title='Quarry', description='You already have an active shift.' })
        return
    end

    Active[src] = {
        target = math.random(Config.Route.targetRawCount.min, Config.Route.targetRawCount.max),
        mined = 0,
        processed = false,
        sold = false
    }
    RawBags[src] = {}
    ProcessedBags[src] = {}
    TriggerClientEvent('az_miner:startApproved', src, Active[src].target)
end)

RegisterNetEvent('az_miner:mineRock', function()
    local src = source
    local state = Active[src]
    if not state then return end
    local okJob = AzJobs.Server.EnsureJob(src, Config.JobName, Config)
    if not okJob then return end
    local near = nearAnySpot(src, Config.QuarrySpots, 8.0)
    if not near then return end
    if state.mined >= state.target then
        TriggerClientEvent('az_miner:notify', src, { type='inform', title='Quarry', description='Your ore quota is full. Bring it to the wash table.' })
        return
    end

    local pick = Config.Minerals[math.random(1, #Config.Minerals)]
    local amt = math.random(pick.min, pick.max)
    RawBags[src][pick.id] = (RawBags[src][pick.id] or 0) + amt
    state.mined = math.min(state.target, state.mined + amt)

    TriggerClientEvent('az_miner:bag:update', src, { kind='minerals', items=cloneDisplayBag(src), canSell=false })
    TriggerClientEvent('az_miner:minedUpdate', src, state.mined, state.target)
end)

RegisterNetEvent('az_miner:processOre', function()
    local src = source
    local state = Active[src]
    if not state or state.processed then return end
    local ped = GetPlayerPed(src)
    if ped == 0 then return end
    local coords = GetEntityCoords(ped)
    if #(coords - Config.ProcessPoint) > 8.0 then return end
    if totalItems(RawBags[src]) <= 0 or state.mined < state.target then
        TriggerClientEvent('az_miner:notify', src, { type='error', title='Quarry', description='You need to finish mining before washing ore.' })
        return
    end

    for _, item in ipairs(Config.Minerals) do
        local qty = tonumber((RawBags[src] or {})[item.id] or 0) or 0
        if qty > 0 then
            ProcessedBags[src][item.id] = (ProcessedBags[src][item.id] or 0) + qty
            RawBags[src][item.id] = 0
        end
    end
    state.processed = true
    TriggerClientEvent('az_miner:processedUpdate', src)
    TriggerClientEvent('az_miner:bag:update', src, { kind='minerals', items=cloneDisplayBag(src), canSell=true })
end)

RegisterNetEvent('az_miner:sellOre', function()
    local src = source
    local state = Active[src]
    if not state or state.sold then return end
    local ped = GetPlayerPed(src)
    if ped == 0 then return end
    local coords = GetEntityCoords(ped)
    if #(coords - Config.SellPoint) > 8.0 then return end

    local total = 0
    for _, item in ipairs(Config.Minerals) do
        local qty = tonumber((ProcessedBags[src] or {})[item.id] or 0) or 0
        if qty > 0 then
            total = total + qty * math.random(item.sellMin, item.sellMax)
            ProcessedBags[src][item.id] = 0
        end
    end

    if total <= 0 then
        TriggerClientEvent('az_miner:notify', src, { type='error', title='Quarry', description='You have no processed ore ready to sell.' })
        return
    end

    state.sold = true
    AzJobs.Server.AddMoney(src, total, Config.FrameworkResource)
    TriggerClientEvent('az_miner:soldUpdate', src, total)
    TriggerClientEvent('az_miner:bag:update', src, { kind='minerals', items=cloneDisplayBag(src), canSell=false })
end)

RegisterNetEvent('az_miner:finishShift', function()
    local src = source
    local state = Active[src]
    if not state then return end
    if not state.sold then
        TriggerClientEvent('az_miner:notify', src, { type='error', title='Quarry', description='Sell your processed ore before clocking out.' })
        return
    end
    AzJobs.Server.AddMoney(src, Config.Route.returnBonus or 220, Config.FrameworkResource)
    Active[src] = nil
    RawBags[src] = nil
    ProcessedBags[src] = nil
    TriggerClientEvent('az_miner:forceCleanup', src)
    TriggerClientEvent('az_miner:notify', src, { type='success', title='Quarry', description='Shift complete. Vehicle bonus paid.' })
end)

RegisterNetEvent('az_miner:cancelShift', function()
    local src = source
    Active[src] = nil
    RawBags[src] = nil
    ProcessedBags[src] = nil
    TriggerClientEvent('az_miner:forceCleanup', src)
    TriggerClientEvent('az_miner:notify', src, { type='inform', title='Quarry', description='Shift cancelled.' })
end)

RegisterNetEvent('az_miner:bag:open', function()
    local src = source
    local state = Active[src]
    local canSell = state ~= nil and state.processed == true and state.sold ~= true
    TriggerClientEvent('az_miner:bag:open', src, { kind='minerals', items=cloneDisplayBag(src), canSell=canSell })
end)

RegisterNetEvent('az_miner:bag:sell', function()
    local src = source
    local state = Active[src]
    if not state then return end
    local ped = GetPlayerPed(src)
    if ped == 0 then return end
    local coords = GetEntityCoords(ped)
    if #(coords - Config.SellPoint) > 8.0 then
        TriggerClientEvent('az_miner:notify', src, { type='error', title='Quarry', description='Take the processed ore to the buyer before selling.' })
        return
    end

    local total = 0
    for _, item in ipairs(Config.Minerals) do
        local qty = tonumber((ProcessedBags[src] or {})[item.id] or 0) or 0
        if qty > 0 then
            total = total + qty * math.random(item.sellMin, item.sellMax)
            ProcessedBags[src][item.id] = 0
        end
    end

    if total <= 0 then
        TriggerClientEvent('az_miner:notify', src, { type='error', title='Quarry', description='You have no processed ore ready to sell.' })
        return
    end

    state.sold = true
    AzJobs.Server.AddMoney(src, total, Config.FrameworkResource)
    TriggerClientEvent('az_miner:soldUpdate', src, total)
    TriggerClientEvent('az_miner:bag:update', src, { kind='minerals', items=cloneDisplayBag(src), canSell=false })
end)

AddEventHandler('playerDropped', function()
    local src = source
    Active[src] = nil
    RawBags[src] = nil
    ProcessedBags[src] = nil
end)
