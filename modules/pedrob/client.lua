if not AzJobs.IsEnabled('pedrob') then return end
local Config = AzJobs.GetModuleConfig('pedrob')


local Rob = {}
Rob.range = 10.0           
Rob.cooldown = 5          
Rob.lastAttempt = 0

local pendingRequests = {}      
local pendingLastNetId = nil    
local PENDING_TIMEOUT = 5000    

local function rotToDirection(rot)
  local z = math.rad(rot.z)
  local x = math.rad(rot.x)
  local num = math.abs(math.cos(x))
  return vector3(-math.sin(z) * num, math.cos(z) * num, math.sin(x))
end

local function raycastFromCamera(maxDist)
  local cam = GetGameplayCamCoord()
  local rot = GetGameplayCamRot(2)
  local dir = rotToDirection(rot)
  local dest = cam + (dir * maxDist)
  local handle = StartShapeTestRay(cam.x, cam.y, cam.z, dest.x, dest.y, dest.z, 10, PlayerPedId(), 7)
  local _, hit, endCoords, surfaceNormal, entityHit = GetShapeTestResult(handle)
  if hit == 1 and DoesEntityExist(entityHit) then
    return entityHit, endCoords
  end
  return nil, nil
end

local function isValidTarget(entity)
  if not DoesEntityExist(entity) then return false end
  if not IsEntityAPed(entity) then return false end
  if IsPedAPlayer(entity) then return false end
  if IsPedDeadOrDying(entity, true) then return false end
  if IsPedInAnyVehicle(entity, true) then return false end
  local model = GetEntityModel(entity)
  
  return true
end


local function notify(msg, ntype)
  AzJobs.Client.Notify({
    title = 'Street Robbery',
    description = tostring(msg or 'Notification'),
    type = ntype or 'inform'
  })
end

local function attemptRob(target)
  local now = GetGameTimer() / 1000
  if (now - Rob.lastAttempt) < Rob.cooldown then
    notify("You're robbing too fast.", "warning")
    return
  end
  Rob.lastAttempt = now

  local playerPed = PlayerPedId()

  
  
  local roll = math.random(1,100)
  local outcome = "surrender"
  if roll <= 50 then outcome = "surrender"
  elseif roll <= 75 then outcome = "flee" else outcome = "fight" end

  
  local netId = NetworkGetNetworkIdFromEntity(target)
  NetworkRequestControlOfEntity(target)
  local gotControl = NetworkHasControlOfEntity(target)
  
  if outcome == "surrender" then
    
    ClearPedTasksImmediately(target)
    TaskHandsUp(target, 10000, PlayerPedId(), -1, true) 
    
    Citizen.SetTimeout(1500, function()
      if not DoesEntityExist(target) then return end
      ClearPedTasks(target)
      
      TaskCower(target, 5000)
      
      local amount = math.random(20, 200) 
      TriggerServerEvent('aiRob:payPlayer', amount)
      notify(("The ped surrenders and gives you $%d"):format(amount), "success")
    end)

  elseif outcome == "flee" then
    ClearPedTasksImmediately(target)
    local playerCoords = GetEntityCoords(playerPed)
    TaskSmartFleePed(target, playerPed, 100.0, -1, false, false)
    notify("The ped panics and runs away!", "inform")

  else 
    ClearPedTasksImmediately(target)
    SetPedCombatAttributes(target, 46, true) 
    TaskCombatPed(target, playerPed, 0, 16)
    notify("The ped fights back! Be ready.", "warning")
  end

  
  if outcome == "surrender" then
    SetPedAsCop(target, false)
    SetPedCanBeTargetted(target, false)
    SetPedRelationshipGroupHash(target, GetHashKey("CIVMALE")) 
  else
    SetPedCanBeTargetted(target, true)
  end
end


RegisterNetEvent('aiRob:canRobResponse')
AddEventHandler('aiRob:canRobResponse', function(allowed, reason, echoedNetId)
  
  if not allowed then
    if reason == "job" then
      notify("Your job prevents you from robbing civilians.", "error")
    elseif reason == "cooldown" then
      notify("Please wait before attempting another robbery.", "warning")
    else
      notify("You cannot rob right now.", "error")
    end
    
    if echoedNetId and pendingRequests[echoedNetId] then pendingRequests[echoedNetId] = nil end
    pendingLastNetId = nil
    return
  end

  
  local netId = echoedNetId or pendingLastNetId
  pendingLastNetId = nil
  if not netId then
    
    notify("No target available.", "error")
    return
  end

  local entity = NetworkGetEntityFromNetworkId(netId)
  
  pendingRequests[netId] = nil

  if not entity or not DoesEntityExist(entity) then
    notify("Target is no longer valid.", "error")
    return
  end

  if not isValidTarget(entity) then
    notify("Target is no longer a valid target.", "error")
    return
  end

  
  attemptRob(entity)
end)


RegisterNetEvent('aiRob:notify')
AddEventHandler('aiRob:notify', function(msg, ntype)
  notify(msg, ntype)
end)


Citizen.CreateThread(function()
    while not (AzJobs and AzJobs.Client and AzJobs.Client.SpawnPed) do Wait(0) end
  while true do
    Citizen.Wait(1000)
    local now = GetGameTimer()
    for netId, ts in pairs(pendingRequests) do
      if (now - ts) > PENDING_TIMEOUT then
        pendingRequests[netId] = nil
        if pendingLastNetId == netId then pendingLastNetId = nil end
      end
    end
  end
end)


Citizen.CreateThread(function()
  while true do
    Citizen.Wait(0)
    if IsControlJustReleased(0, 38) then 
      local playerPed = PlayerPedId()
      local weapon = GetSelectedPedWeapon(playerPed)
      local isUnarmed = (weapon == GetHashKey("WEAPON_UNARMED"))
      local freeAiming = IsPlayerFreeAiming(PlayerId())
      local target = nil

      
      if freeAiming then
        target = raycastFromCamera(Rob.range)
      else
        
        target = raycastFromCamera(3.0)
      end

      if target and isValidTarget(target) then
        
        if isUnarmed and not freeAiming then
          notify("You must be holding a firearm to intimidate someone.", "error")
        else
          
          local netId = NetworkGetNetworkIdFromEntity(target)
          if netId == 0 then
            notify("Unable to network target.", "error")
          else
            
            pendingRequests[netId] = GetGameTimer()
            pendingLastNetId = netId
            
            TriggerServerEvent('aiRob:canRob', netId)
            
          end
        end
      end
    end
  end
end)


Citizen.CreateThread(function()
  while true do
    Citizen.Wait(5000)
    
  end
end)
