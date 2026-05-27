
AzJobs = AzJobs or {}
AzJobs.Server = AzJobs.Server or {}

local function debugLog(msg)
    local cfg = AzJobs.Config or {}
    if cfg.Debug then
        print(('[Az-Jobs] %s'):format(msg))
    end
end

local function normalizeJob(job)
    local jobType = type(job)
    if jobType == 'boolean' or job == nil then return nil end
    if jobType == 'table' then
        job = job.name or job.job or job.id or job.label
        jobType = type(job)
        if jobType == 'boolean' or job == nil then return nil end
    end
    local s = tostring(job):lower():gsub('^%s+', ''):gsub('%s+$', '')
    if s == '' or s == 'true' or s == 'false' or s == 'nil' then return nil end
    return s
end

local function parseMoneyValue(data)
    if type(data) == 'number' then return math.floor(data) end
    if type(data) ~= 'table' then return 0 end
    if type(data.cash) == 'number' then return math.floor(data.cash) end
    if type(data.money) == 'number' then return math.floor(data.money) end
    if type(data.bank) == 'number' and data.cash == nil and data.money == nil then return math.floor(data.bank) end
    if type(data.wallet) == 'number' then return math.floor(data.wallet) end
    if type(data.accounts) == 'table' then
        if type(data.accounts.cash) == 'number' then return math.floor(data.accounts.cash) end
        if type(data.accounts.money) == 'number' then return math.floor(data.accounts.money) end
    end
    return 0
end

local function extractJobFromData(data)
    if type(data) ~= 'table' then return nil, nil end
    local direct = normalizeJob(data.job or data.jobName or data.name)
    if direct then return direct, data.job or data.jobName or data.name end
    if type(data.job) == 'table' then
        local nested = normalizeJob(data.job)
        if nested then return nested, data.job end
    end
    if type(data.character) == 'table' then
        local nested = normalizeJob(data.character.job)
        if nested then return nested, data.character.job end
    end
    return nil, nil
end

local function tryExport(resource, exportName, ...)
    local args = { ... }
    local ok, result = pcall(function()
        return exports[resource][exportName](table.unpack(args))
    end)
    if ok then return ok, result end
    return pcall(function()
        return exports[resource][exportName](exports[resource], table.unpack(args))
    end)
end

local function tryExportAll(resource, exportName, ...)
    local args = { ... }
    local function pack(...)
        return { n = select('#', ...), ... }
    end

    local ok, a, b, c, d, e = pcall(function()
        return exports[resource][exportName](table.unpack(args))
    end)
    if ok then
        return true, pack(a, b, c, d, e)
    end

    local ok2, a2, b2, c2, d2, e2 = pcall(function()
        return exports[resource][exportName](exports[resource], table.unpack(args))
    end)
    if ok2 then
        return true, pack(a2, b2, c2, d2, e2)
    end

    return false, nil
end

local function getPlayerJob(src, configOrFramework)
    local config = type(configOrFramework) == 'table' and configOrFramework or nil
    local resource = tostring((config and config.FrameworkResource) or configOrFramework or (AzJobs.Config and AzJobs.Config.FrameworkResource) or 'Az-Framework')

    local resolver = config and config.GetPlayerJob
    if type(resolver) == 'function' then
        local ok, result = pcall(resolver, src)
        local normalized = normalizeJob(result)
        if ok and normalized then
            debugLog(('job resolved via Config.GetPlayerJob -> %s'):format(normalized))
            return normalized, result
        end
        if not ok then
            debugLog(('Config.GetPlayerJob failed for %s: %s'):format(src, tostring(result)))
        end
    end

    local ok, result = tryExport(resource, 'getPlayerJob', src)
    local normalized = normalizeJob(result)
    if ok and normalized then
        debugLog(('job resolved via %s:getPlayerJob -> %s'):format(resource, normalized))
        return normalized, result
    end

    debugLog(('job unresolved for %s, defaulting civ'):format(src))
    return 'civ', nil
end

local function ensureJob(src, allowedJobs, configOrFramework)
    local current = getPlayerJob(src, configOrFramework)
    if type(allowedJobs) == 'string' then
        allowedJobs = { allowedJobs }
    end
    allowedJobs = allowedJobs or {}
    for _, job in ipairs(allowedJobs) do
        if normalizeJob(job) == current then
            return true, current
        end
    end
    return false, current
end

local function addMoney(src, amount, frameworkName)
    local resource = tostring(frameworkName or (AzJobs.Config and AzJobs.Config.FrameworkResource) or 'Az-Framework')
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false end

    for _, exportName in ipairs({ 'addMoney', 'AddMoney', 'giveMoney', 'GiveMoney' }) do
        local ok, result = tryExport(resource, exportName, src, amount)
        if ok then
            if result == nil or result == true then
                return true
            end
            if result ~= false then
                return true
            end
        end
    end
    debugLog(('failed to add money %s to %s'):format(amount, src))
    return false
end

local function deductMoney(src, amount, frameworkName)
    local resource = tostring(frameworkName or (AzJobs.Config and AzJobs.Config.FrameworkResource) or 'Az-Framework')
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return true end

    for _, exportName in ipairs({ 'deductMoney', 'removeMoney', 'RemoveMoney', 'DeductMoney', 'takeMoney', 'TakeMoney' }) do
        local ok, result = tryExport(resource, exportName, src, amount)
        if ok then
            if result == nil or result == true then
                return true
            end
            if result ~= false then
                return true
            end
        end
    end
    debugLog(('failed to deduct money %s from %s'):format(amount, src))
    return false
end

local function getMoney(src, frameworkName, cb)
    local resource = tostring(frameworkName or (AzJobs.Config and AzJobs.Config.FrameworkResource) or 'Az-Framework')

    local callbackCalled = false
    local function done(ok, cash, err)
        if callbackCalled then return end
        callbackCalled = true
        cb(ok, math.floor(tonumber(cash) or 0), err)
    end

    for _, exportName in ipairs({ 'GetPlayerMoney', 'getPlayerMoney', 'GetMoney', 'getMoney' }) do
        local ok, result = tryExport(resource, exportName, src, function(err, wallet)
            if err then
                done(false, 0, err)
                return
            end
            done(true, parseMoneyValue(wallet), nil)
        end)
        if ok and callbackCalled then
            return
        end
        if ok and result ~= nil then
            done(true, parseMoneyValue(result), nil)
            return
        end
    end

    for _, exportName in ipairs({ 'GetPlayerCharacter', 'getPlayerCharacter', 'GetPlayerData', 'getPlayerData', 'GetCharacter', 'getCharacter' }) do
        local ok, result = tryExport(resource, exportName, src)
        if ok and type(result) == 'table' then
            if type(result.money) == 'table' then
                done(true, parseMoneyValue(result.money), nil)
                return
            end
            if type(result.wallet) == 'table' then
                done(true, parseMoneyValue(result.wallet), nil)
                return
            end
            done(true, parseMoneyValue(result), nil)
            return
        end
    end

    debugLog(('failed to get money for %s'):format(src))
    done(false, 0, 'no_wallet_export')
end

AzJobs.Server.DebugLog = debugLog
AzJobs.Server.NormalizeJob = normalizeJob
AzJobs.Server.GetPlayerJob = getPlayerJob
AzJobs.Server.EnsureJob = ensureJob
AzJobs.Server.AddMoney = addMoney
AzJobs.Server.DeductMoney = deductMoney
AzJobs.Server.GetMoney = getMoney
