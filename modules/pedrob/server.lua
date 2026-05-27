if not AzJobs.IsEnabled('pedrob') then return end
local Config = AzJobs.GetModuleConfig('pedrob')



Config = Config or {}

Config.NotAllowed = Config.NotAllowed or { "Police", "Sheriff", "Trooper" }

local attemptCooldowns = {} 
local payoutCooldowns = {}  

local ATTEMPT_COOLDOWN = 3 
local PAYOUT_COOLDOWN = 2  

local function jobIsNotAllowed(job)
  if not job then return false end
  local j = tostring(job):lower()
  for _, v in ipairs(Config.NotAllowed) do
    if j == tostring(v):lower() then return true end
  end
  return false
end


RegisterNetEvent('aiRob:canRob', function(netId)
  local src = source
  if not src or src <= 0 then return end

  
  local now = os.time()
  attemptCooldowns[src] = attemptCooldowns[src] or 0
  if now - attemptCooldowns[src] < ATTEMPT_COOLDOWN then
    TriggerClientEvent('aiRob:canRobResponse', src, false, "cooldown")
    return
  end
  attemptCooldowns[src] = now

  
  local ok, job = pcall(function()
    if exports['Az-Framework'] and type(exports['Az-Framework'].getPlayerJob) == "function" then
      return exports['Az-Framework']:getPlayerJob(src)
    end
    return nil
  end)

  if not ok then
    print(('[ai-rob] Warning: getPlayerJob pcall failed for player %d'):format(src))
    TriggerClientEvent('aiRob:canRobResponse', src, false, "error")
    return
  end

  if jobIsNotAllowed(job) then
    
    TriggerClientEvent('aiRob:canRobResponse', src, false, "job")
    print(('[ai-rob] Denied rob attempt from player %d (job: %s)'):format(src, tostring(job)))
    return
  end

  
  TriggerClientEvent('aiRob:canRobResponse', src, true, "ok")
  print(('[ai-rob] Allowed rob attempt for player %d (job: %s)'):format(src, tostring(job)))
end)


local function giveCashToPlayer(src, amount)
  if not src or type(src) ~= "number" or src <= 0 then
    return false, "invalid_src"
  end

  amount = tonumber(amount) or 0
  if amount <= 0 then
    return false, "invalid_amount"
  end

  if not exports['Az-Framework'] or type(exports['Az-Framework'].addMoney) ~= "function" then
    return false, "export_missing"
  end

  local ok, err = pcall(function()
    exports['Az-Framework']:addMoney(src, amount)
  end)

  if not ok then
    return false, tostring(err or "unknown_error")
  end

  return true
end

RegisterNetEvent('aiRob:payPlayer')
AddEventHandler('aiRob:payPlayer', function(amount)
  local src = source
  if not src or src <= 0 then return end

  
  local now = os.time()
  payoutCooldowns[src] = payoutCooldowns[src] or 0
  if now - payoutCooldowns[src] < PAYOUT_COOLDOWN then
    print(('[ai-rob] Player %d is requesting payouts too fast'):format(src))
    return
  end
  payoutCooldowns[src] = now

  
  local ok, job = pcall(function()
    if exports['Az-Framework'] and type(exports['Az-Framework'].getPlayerJob) == "function" then
      return exports['Az-Framework']:getPlayerJob(src)
    end
    return nil
  end)

  if not ok then
    print(('[ai-rob] getPlayerJob failed for %d'):format(src))
    return
  end

  if jobIsNotAllowed(job) then
    print(('[ai-rob] Refused to pay player %d because job "%s" is not allowed'):format(src, tostring(job)))
    
    TriggerClientEvent('aiRob:notify', src, "Your job prevents you from receiving robbery payouts.", "error")
    return
  end

  local amt = tonumber(amount) or 0
  if amt <= 0 then return end

  local ok2, err = giveCashToPlayer(src, amt)
  if ok2 then
    print(('[ai-rob] Paid $%d to player %d'):format(amt, src))
  else
    print(('[ai-rob] Failed to pay player %d: %s'):format(src, tostring(err)))
  end
end)
