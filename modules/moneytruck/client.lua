if not AzJobs.IsEnabled('moneytruck') then return end
local Config = AzJobs.GetModuleConfig('moneytruck')

local State = {
  active = false,
  stage = 'idle',
  idx = 1,
  routeBlip = nil,
  truck = nil,
  otherBlips = {},
  ped = nil
}

local function notify(payload)
    AzJobs.Client.Notify(payload)
end

local function help(msg)
  BeginTextCommandDisplayHelp('STRING')
  AddTextComponentSubstringPlayerName(tostring(msg))
  EndTextCommandDisplayHelp(0, false, true, -1)
end

local function cleanup(deleteVehicle)
  if deleteVehicle and State.truck then
      AzJobs.Client.DeleteEntitySafe(State.truck)
  end
  if State.routeBlip then
      RemoveBlip(State.routeBlip)
      State.routeBlip = nil
  end
  State.active = false
  State.stage = 'idle'
  State.idx = 1
  State.truck = nil
end

local function ensurePed()
    if not (AzJobs and AzJobs.Client and AzJobs.Client.SpawnPed) then return end
    if State.ped and DoesEntityExist(State.ped) then return end
    State.ped = AzJobs.Client.SpawnPed(Config.StartPed.model, Config.StartPed.coords, Config.StartPed.coords.w, Config.StartPed.scenario)

    if Config.StartBlip then
        AzJobs.Client.CreateStaticBlip(Config.StartBlip.coords, Config.StartBlip.sprite, Config.StartBlip.colour, Config.StartBlip.scale, Config.StartBlip.label, Config.StartBlip.shortRange)
    end

    exports.ox_target:addLocalEntity(State.ped, {
        {
            name = 'az_moneytruck_start',
            icon = 'fa-solid fa-building-columns',
            label = 'Start Money Truck Run',
            onSelect = function()
                TriggerServerEvent('az_moneytruck:requestStart')
            end,
            canInteract = function()
                return not State.active
            end
        },
        {
            name = 'az_moneytruck_cancel',
            icon = 'fa-solid fa-square-xmark',
            label = 'Cancel Money Truck Run',
            onSelect = function()
                TriggerServerEvent('az_moneytruck:cancel')
                cleanup(true)
            end,
            canInteract = function()
                return State.active
            end
        },
        {
            name = 'moneytruck_tutorial',
            icon = 'fa-solid fa-circle-info',
            label = 'View Job Tutorial',
            onSelect = function()
                AzJobs.Client.ShowTutorial('Money Truck Walkthrough', {
                    'Spawn the armored truck and receive the route packet.',
                    'Secure the cargo cages before rolling out.',
                    'Complete each bank transfer, then return the truck for the final payout.'
                })
            end
        }
    })
end

local function setRoute(pos, label)
  if State.routeBlip then RemoveBlip(State.routeBlip) end
  State.routeBlip = AddBlipForCoord(pos.x, pos.y, pos.z)
  SetBlipSprite(State.routeBlip, 500)
  SetBlipColour(State.routeBlip, 1)
  SetBlipScale(State.routeBlip, 0.85)
  SetBlipRoute(State.routeBlip, true)
  BeginTextCommandSetBlipName('STRING')
  AddTextComponentString(label or 'Money Stop')
  EndTextCommandSetBlipName(State.routeBlip)
end

RegisterNetEvent('az_moneytruck:notify', function(payload)
    if type(payload) == 'string' then
        notify({ title='Money Truck', description=payload })
    else
        notify(payload)
    end
end)

RegisterNetEvent('az_moneytruck:blip', function(owner, x,y,z)
  if owner == GetPlayerServerId(PlayerId()) then return end
  local b = State.otherBlips[owner]
  if not b then
    b = AddBlipForCoord(x,y,z)
    SetBlipSprite(b, 67)
    SetBlipColour(b, 1)
    SetBlipScale(b, 0.9)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString('Money Truck')
    EndTextCommandSetBlipName(b)
    State.otherBlips[owner] = b
  else
    SetBlipCoords(b, x,y,z)
  end
end)

RegisterNetEvent('az_moneytruck:blipRemove', function(owner)
  local b = State.otherBlips[owner]
  if b then RemoveBlip(b) end
  State.otherBlips[owner] = nil
end)

RegisterNetEvent('az_moneytruck:startDenied', function()
    cleanup(false)
end)

RegisterNetEvent('az_moneytruck:startOk', function()
  cleanup(true)
  State.truck = AzJobs.Client.SpawnVehicle(Config.Vehicle.model, Config.Vehicle.spawn, Config.Vehicle.spawn.w, true)
  State.active = true
  State.stage = 'brief'
  State.idx = 1
  setRoute(Config.BriefPoint or Config.Vehicle.spawn, 'Secure Cargo')
  AzJobs.Client.ShowTutorial('Money Truck Run Started', {
    'Step out and secure the cargo cages before rolling.',
    'Once the transfer packet is confirmed, the first bank will be marked on GPS.'
  })
  notify({ type='success', title='Money Truck', description='Run started. Secure the truck before leaving the depot.' })

  CreateThread(function()
    while not (AzJobs and AzJobs.Client and AzJobs.Client.SpawnPed) do Wait(0) end
    while State.active and State.truck and DoesEntityExist(State.truck) do
      local c = GetEntityCoords(State.truck)
      TriggerServerEvent('az_moneytruck:pos', c.x,c.y,c.z)
      Wait(1000)
    end
  end)
end)

RegisterNetEvent('az_moneytruck:forceCleanup', function()
    cleanup(true)
end)

CreateThread(function()
  ensurePed()
  while true do
    Wait(0)
    if not State.active then goto cont end

    if not DoesEntityExist(State.truck) then
      cleanup(false)
      TriggerServerEvent('az_moneytruck:cancel')
      goto cont
    end

    local playerPed = PlayerPedId()
    local p = GetEntityCoords(playerPed)

    if State.stage == 'brief' then
      local pos = Config.BriefPoint or vec3(Config.Vehicle.spawn.x, Config.Vehicle.spawn.y, Config.Vehicle.spawn.z)
      local dist = #(p - pos)
      if dist < (Config.Route.drawDistance or 30.0) then
        DrawMarker(2, pos.x, pos.y, pos.z + 0.2, 0,0,0, 0,180,0, 0.55,0.55,0.55, 230,57,70,170, false,true,2,false,nil,nil,false)
      end
      if dist < (Config.Route.interactDistance or 3.0) and not IsPedInAnyVehicle(playerPed, false) then
        help('Press ~INPUT_CONTEXT~ to secure the cages and confirm the transfer packet')
        if IsControlJustPressed(0, 38) then
          local done = AzJobs.Client.Progress({ duration = Config.Route.briefTimeMs or 3400, label = 'Securing armored truck...', canCancel = false, scenario = 'WORLD_HUMAN_CLIPBOARD' })
          if done then
            State.stage = 'route'
            setRoute(Config.Banks[State.idx], 'Money Stop')
            notify({ type='inform', title='Money Truck', description='Truck secured. First bank marked on GPS.' })
          end
        end
      end
      goto cont
    end

    local pos = Config.Banks[State.idx]
    local dist = #(p - pos)

    if dist < (Config.Route.drawDistance or 30.0) then
      DrawMarker(2, pos.x,pos.y,pos.z+0.2, 0,0,0, 0,180,0, 0.55,0.55,0.55, 230,57,70,170, false,true,2,false,nil,nil,false)
    end
    if dist < (Config.Route.interactDistance or 3.0) and IsPedInVehicle(playerPed, State.truck, false) then
      local action = Config.Route.stopActions[((State.idx - 1) % #Config.Route.stopActions) + 1]
      help(('Press ~INPUT_CONTEXT~ to %s'):format(action))
      if IsControlJustPressed(0, 38) then
        local done = AzJobs.Client.Progress({ duration = Config.Route.actionTimeMs or 3000, label = 'Transferring cash...', canCancel = false })
        if done then
          TriggerServerEvent('az_moneytruck:stopComplete', State.idx)
          State.idx = State.idx + 1
          if State.idx > #Config.Banks then
            notify({ type='success', title='Money Truck', description='Run complete.' })
            TriggerServerEvent('az_moneytruck:finish')
            cleanup(true)
          else
            setRoute(Config.Banks[State.idx], 'Money Stop')
            notify({ type='inform', title='Money Truck', description='Next bank marked on GPS.' })
          end
        end
      end
    end
    ::cont::
  end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    cleanup(true)
end)
