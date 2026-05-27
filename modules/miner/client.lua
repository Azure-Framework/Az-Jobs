if not AzJobs.IsEnabled('miner') then return end
local Config = AzJobs.GetModuleConfig('miner')

local State = {
    active = false,
    stage = 'idle',
    mined = 0,
    target = 0,
    vehicle = nil,
    blip = nil,
    ped = nil,
    uiOpen = false
}

local function notify(payload)
    AzJobs.Client.Notify(payload)
end

local nuiReady, pending = false, nil
RegisterNUICallback('ready', function(_, cb)
    nuiReady = true
    if pending then
        SendNUIMessage(pending)
        pending = nil
    end
    SendNUIMessage({ type='bag:close' })
    cb({ ok = true })
end)

local function nuiSend(msg)
    if nuiReady then SendNUIMessage(msg) else pending = msg end
end

local function uiSet(open)
    State.uiOpen = open
    SetNuiFocus(open, open)
    SetNuiFocusKeepInput(false)
    if not open then
        nuiSend({ type='bag:close' })
    end
end

RegisterNUICallback('close', function(_, cb) uiSet(false) cb({ ok = true }) end)
RegisterNUICallback('sell', function(_, cb) uiSet(false) TriggerServerEvent('az_miner:sellOre') cb({ ok = true }) end)

RegisterCommand('minerals', function()
    TriggerServerEvent('az_miner:bag:open')
end)

local function clearBlip()
    if State.blip then AzJobs.Client.RemoveBlipSafe(State.blip) State.blip = nil end
end

local function cleanup(deleteVehicle)
    if deleteVehicle and State.vehicle then AzJobs.Client.DeleteEntitySafe(State.vehicle) end
    uiSet(false)
    clearBlip()
    State.active = false
    State.stage = 'idle'
    State.mined = 0
    State.target = 0
    State.vehicle = nil
end

local function setStageBlip()
    clearBlip()
    if State.stage == 'mine' then
        State.blip = AzJobs.Client.RouteBlip(Config.QuarrySpots[1], 618, 46, 'Quarry Rock Face')
    elseif State.stage == 'process' then
        State.blip = AzJobs.Client.RouteBlip(Config.ProcessPoint, 478, 46, 'Wash & Sort Ore')
    elseif State.stage == 'sell' then
        State.blip = AzJobs.Client.RouteBlip(Config.SellPoint, 500, 46, 'Sell Processed Ore')
    elseif State.stage == 'return' then
        State.blip = AzJobs.Client.RouteBlip(Config.Vehicle.returnPoint, 67, 46, 'Return Quarry Truck')
    end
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
            name = 'az_miner_start', icon = 'fa-solid fa-hill-rockslide', label = 'Start Quarry Shift',
            onSelect = function() TriggerServerEvent('az_miner:requestStart') end,
            canInteract = function() return not State.active end
        },
        {
            name = 'az_miner_bag', icon = 'fa-solid fa-sack-dollar', label = 'Open Minerals Bag',
            onSelect = function() TriggerServerEvent('az_miner:bag:open') end
        },
        {
            name = 'az_miner_cancel', icon = 'fa-solid fa-square-xmark', label = 'Cancel Quarry Shift',
            onSelect = function() TriggerServerEvent('az_miner:cancelShift') cleanup(true) end,
            canInteract = function() return State.active end
        },
        {
            name = 'az_miner_help', icon = 'fa-solid fa-circle-info', label = 'View Quarry Tutorial',
            onSelect = function()
                AzJobs.Client.ShowTutorial('Quarry Walkthrough', {
                    'Clock in with the foreman and take the quarry truck.',
                    'Mine ore until your truck quota is full.',
                    'Wash and sort the ore at the processing table.',
                    'Sell the processed ore, then return the truck for a bonus.'
                })
            end
        }
    })
end

RegisterNetEvent('az_miner:notify', function(payload)
    if type(payload) == 'table' then notify(payload) else notify({ title='Quarry', description=tostring(payload), type='inform' }) end
end)

RegisterNetEvent('az_miner:startApproved', function(target)
    cleanup(true)
    State.active = true
    State.stage = 'mine'
    State.target = target or 10
    State.vehicle = AzJobs.Client.SpawnVehicle(Config.Vehicle.model, Config.Vehicle.spawn, Config.Vehicle.spawn.w, true)
    setStageBlip()
    AzJobs.Client.ShowTutorial('Quarry Shift Started', {
        ('Mine enough rock to reach your quota: %d total units.'):format(State.target),
        'Use E at a marked rock face to mine.',
        'Open /minerals any time to inspect your bag.'
    })
    notify({ type='success', title='Quarry', description='Shift started. GPS updated to the rock face.' })
end)

RegisterNetEvent('az_miner:minedUpdate', function(mined, target)
    State.mined = mined or State.mined
    State.target = target or State.target
    if State.mined >= State.target then
        State.stage = 'process'
        setStageBlip()
        notify({ type='success', title='Quarry', description='Quota filled. Bring the ore to the wash table.' })
    else
        notify({ type='inform', title='Quarry', description=('Ore loaded: %d / %d'):format(State.mined, State.target) })
    end
end)

RegisterNetEvent('az_miner:processedUpdate', function()
    State.stage = 'sell'
    setStageBlip()
    notify({ type='success', title='Quarry', description='Ore processed. Take it to the buyer.' })
end)

RegisterNetEvent('az_miner:soldUpdate', function(total)
    State.stage = 'return'
    setStageBlip()
    notify({ type='success', title='Quarry', description=('Processed ore sold for $%d. Return the truck for your bonus.'):format(total or 0) })
end)

RegisterNetEvent('az_miner:bag:open', function(payload)
    uiSet(true)
    nuiSend({ type='bag:open', kind=payload.kind or 'minerals', items=payload.items or {}, canSell=payload.canSell == true })
end)

RegisterNetEvent('az_miner:bag:update', function(payload)
    nuiSend({ type='bag:update', kind=payload.kind or 'minerals', items=payload.items or {} })
end)

RegisterNetEvent('az_miner:forceCleanup', function() cleanup(true) end)

CreateThread(function()
    while not (AzJobs and AzJobs.Client and AzJobs.Client.SpawnPed) do Wait(0) end
    ensurePed()
    while true do
        Wait(0)
        if State.uiOpen and (IsControlJustPressed(0, 200) or IsControlJustPressed(0, 177)) then
            uiSet(false)
        end
        if not State.active then goto continue end

        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)

        if State.stage == 'mine' then
            for _, spot in ipairs(Config.QuarrySpots) do
                local dist = #(coords - spot)
                if dist < Config.Route.drawDistance then
                    DrawMarker(2, spot.x, spot.y, spot.z + 0.2, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.32, 0.32, 0.32, 230, 57, 70, 170, false, true, 2, false, nil, nil, false)
                end
                if dist < Config.Route.interactDistance and not IsPedInAnyVehicle(ped, false) then
                    BeginTextCommandDisplayHelp('STRING')
                    AddTextComponentSubstringPlayerName(('Press ~INPUT_CONTEXT~ to mine ore (%d/%d).'):format(State.mined, State.target))
                    EndTextCommandDisplayHelp(0, false, true, -1)
                    if IsControlJustReleased(0, 38) then
                        local done = AzJobs.Client.Progress({ duration = Config.Route.mineTimeMs, label = 'Breaking rock...', canCancel = true, scenario = 'WORLD_HUMAN_HAMMERING', anim = { dict = 'amb@world_human_hammering@male@base', clip = 'base', flag = 49 } })
                        if done then TriggerServerEvent('az_miner:mineRock') end
                    end
                end
            end
        elseif State.stage == 'process' then
            local dist = #(coords - Config.ProcessPoint)
            if dist < Config.Route.drawDistance then
                DrawMarker(1, Config.ProcessPoint.x, Config.ProcessPoint.y, Config.ProcessPoint.z - 1.0, 0.0,0.0,0.0,0.0,0.0,0.0,2.2,2.2,0.9,255,153,0,110,false,true,2,false,nil,nil,false)
            end
            if dist < Config.Route.interactDistance and not IsPedInAnyVehicle(ped, false) then
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName('Press ~INPUT_CONTEXT~ to wash and sort the ore.')
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) then
                    local done = AzJobs.Client.Progress({ duration = Config.Route.processTimeMs, label = 'Processing ore...', canCancel = true, scenario = 'WORLD_HUMAN_HAMMERING', anim = { dict = 'amb@world_human_hammering@male@base', clip = 'base', flag = 49 } })
                    if done then TriggerServerEvent('az_miner:processOre') end
                end
            end
        elseif State.stage == 'sell' then
            local dist = #(coords - Config.SellPoint)
            if dist < Config.Route.drawDistance then
                DrawMarker(1, Config.SellPoint.x, Config.SellPoint.y, Config.SellPoint.z - 1.0, 0.0,0.0,0.0,0.0,0.0,0.0,2.2,2.2,0.9,46,204,113,110,false,true,2,false,nil,nil,false)
            end
            if dist < Config.Route.interactDistance and not IsPedInAnyVehicle(ped, false) then
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName('Press ~INPUT_CONTEXT~ to sell the processed ore.')
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) then
                    local done = AzJobs.Client.Progress({ duration = 3000, label = 'Weighing and selling ore...', canCancel = true, scenario = 'WORLD_HUMAN_CLIPBOARD', anim = { dict = 'missheistdockssetup1clipboard@base', clip = 'base', flag = 49 } })
                    if done then TriggerServerEvent('az_miner:sellOre') end
                end
            end
        elseif State.stage == 'return' then
            local dist = #(coords - Config.Vehicle.returnPoint)
            if dist < 18.0 then
                DrawMarker(1, Config.Vehicle.returnPoint.x, Config.Vehicle.returnPoint.y, Config.Vehicle.returnPoint.z - 1.0, 0.0,0.0,0.0,0.0,0.0,0.0,3.0,3.0,1.0,52,152,219,110,false,true,2,false,nil,nil,false)
            end
            if dist < 5.0 and State.vehicle and IsPedInVehicle(ped, State.vehicle, false) and IsControlJustReleased(0, 38) then
                TriggerServerEvent('az_miner:finishShift')
                cleanup(true)
            end
        end
        ::continue::
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    cleanup(true)
end)
