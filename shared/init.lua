
AzJobs = AzJobs or {}
AzJobs.Defaults = AzJobs.Defaults or {}
AzJobs.Config = AzJobs.Config or {}
AzJobs.Client = AzJobs.Client or {}

local function deepCopy(tbl)
    if type(tbl) ~= 'table' then return tbl end
    local out = {}
    for k, v in pairs(tbl) do
        out[k] = deepCopy(v)
    end
    return out
end

local function deepMerge(base, override)
    local out = deepCopy(base or {})
    if type(override) ~= 'table' then return out end
    for k, v in pairs(override) do
        if type(v) == 'table' and type(out[k]) == 'table' then
            out[k] = deepMerge(out[k], v)
        else
            out[k] = deepCopy(v)
        end
    end
    return out
end

AzJobs.DeepCopy = deepCopy
AzJobs.DeepMerge = deepMerge
AzJobs._cache = AzJobs._cache or {}

function AzJobs.GetModuleConfig(name)
    if AzJobs._cache[name] then return AzJobs._cache[name] end
    local defaults = AzJobs.Defaults[name] or {}
    local overrides = ((AzJobs.Config or {}).Modules or {})[name] or {}
    local merged = deepMerge(defaults, overrides)
    AzJobs._cache[name] = merged
    return merged
end

function AzJobs.IsEnabled(name)
    local cfg = AzJobs.GetModuleConfig(name)
    if cfg.enabled == nil then return true end
    return cfg.enabled == true
end
