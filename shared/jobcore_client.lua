AzJobs = AzJobs or {}
AzJobs.Client = AzJobs.Client or {}

local spawnedPeds = {}
local spawnedVehicles = {}
local spawnedBlips = {}

local function isOxLibStarted()
    return GetResourceState('ox_lib') == 'started'
end

local function oxCall(name, ...)
    if not isOxLibStarted() then return false, nil end
    local args = { ... }
    local exportFn = exports.ox_lib[name]
    if type(exportFn) ~= 'function' then
        return false, nil
    end

    local ok, result = pcall(function()
        return exportFn(exports.ox_lib, table.unpack(args))
    end)
    if ok then return true, result end

    return false, nil
end

local function loadAnimDict(dict)
    if not dict or dict == '' then return false end
    RequestAnimDict(dict)
    local tries = 0
    while not HasAnimDictLoaded(dict) and tries < 300 do
        Wait(10)
        tries = tries + 1
    end
    return HasAnimDictLoaded(dict)
end

local function startProgressAction(ped, data)
    if not ped or ped == 0 then return nil end
    local cleanup = {}

    if data and type(data.anim) == 'table' and data.anim.dict and data.anim.clip then
        if loadAnimDict(data.anim.dict) then
            TaskPlayAnim(
                ped,
                data.anim.dict,
                data.anim.clip,
                data.anim.blendIn or 3.0,
                data.anim.blendOut or 1.0,
                -1,
                data.anim.flag or 49,
                0.0,
                false,
                false,
                false
            )
            cleanup[#cleanup + 1] = function()
                StopAnimTask(ped, data.anim.dict, data.anim.clip, 1.0)
            end
        end
    elseif data and data.scenario and data.scenario ~= '' and not IsPedInAnyVehicle(ped, false) then
        TaskStartScenarioInPlace(ped, data.scenario, 0, true)
        cleanup[#cleanup + 1] = function()
            ClearPedTasks(ped)
        end
    end

    return function()
        for i = #cleanup, 1, -1 do
            pcall(cleanup[i])
        end
    end
end

local function notify(data)
    if type(data) ~= 'table' then
        data = { description = tostring(data or 'Notification') }
    end

    data.title = data.title or 'Notification'
    data.description = data.description or data.title
    local ok = false
    if isOxLibStarted() then
        ok = select(1, oxCall('notify', data))
    end
    if ok then return end
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(tostring(data.description or data.title or 'Notification'))
    EndTextCommandThefeedPostTicker(false, false)
end

local function progress(data)
    data = data or {}
    local ped = PlayerPedId()
    local cleanupAction = startProgressAction(ped, data)

    if isOxLibStarted() then
        local ok, result = oxCall('progressBar', {
            duration = data.duration or 3000,
            label = data.label or 'Working...',
            useWhileDead = false,
            canCancel = data.canCancel ~= false,
            disable = data.disable or { move = true, car = true, combat = true },
            anim = data.anim,
        })
        if cleanupAction then cleanupAction() end
        if ok then
            return result == true
        end
    end

    local freeze = not not ((data.disable or {}).move)
    if freeze then
        FreezeEntityPosition(ped, true)
    end

    local duration = data.duration or 3000
    local start = GetGameTimer()
    while GetGameTimer() - start < duration do
        Wait(0)
        BeginTextCommandPrint('STRING')
        AddTextComponentSubstringPlayerName(tostring(data.label or 'Working...'))
        EndTextCommandPrint(1, true)
        if data.canCancel ~= false and (IsControlJustPressed(0, 177) or IsControlJustPressed(0, 200)) then
            if cleanupAction then cleanupAction() end
            if freeze then FreezeEntityPosition(ped, false) end
            return false
        end
    end

    if cleanupAction then cleanupAction() end
    if freeze then FreezeEntityPosition(ped, false) end
    return true
end

local function skillCheck(difficulty, inputs)
    if isOxLibStarted() then
        local ok, result = oxCall('skillCheck', difficulty or { 'easy' }, inputs or { 'e' })
        if ok then return result == true end
    end
    return progress({ duration = 1500, label = 'Working...', canCancel = true })
end

local function loadModel(model)
    local hash = type(model) == 'number' and model or joaat(model)
    if not IsModelInCdimage(hash) then return false, hash end
    RequestModel(hash)
    local tries = 0
    while not HasModelLoaded(hash) and tries < 300 do
        Wait(10)
        tries = tries + 1
    end
    return HasModelLoaded(hash), hash
end

local function showTutorial(title, steps)
    if isOxLibStarted() then
        local content = ''
        for i = 1, #(steps or {}) do
            content = content .. ('%d. %s\n'):format(i, tostring(steps[i]))
        end
        local ok = select(1, oxCall('alertDialog', {
            header = title or 'Job Tutorial',
            content = content,
            centered = true,
            cancel = false,
            labels = { confirm = 'Got it' }
        }))
        if ok then return end
    end

    notify({ type = 'inform', title = title or 'Job Tutorial', description = table.concat(steps or {}, ' | ') })
end

local function toVec3(coords)
    if not coords then return vec3(0.0, 0.0, 0.0) end
    return vec3((coords.x or 0.0) + 0.0, (coords.y or 0.0) + 0.0, (coords.z or 0.0) + 0.0)
end

local function resolveGroundZ(coords)
    local pos = toVec3(coords)
    local tests = { pos.z + 1.0, pos.z + 5.0, pos.z + 20.0, pos.z + 50.0, pos.z + 100.0 }

    for i = 1, #tests do
        local testZ = tests[i]
        for _ = 1, 10 do
            RequestCollisionAtCoord(pos.x, pos.y, testZ)
            Wait(0)
        end
        local found, groundZ = GetGroundZFor_3dCoord(pos.x, pos.y, testZ, false)
        if found and groundZ then
            return groundZ
        end
    end

    return pos.z
end

local function getSafeSpawnCoords(coords, maxAdjust)
    local pos = toVec3(coords)
    local groundZ = resolveGroundZ(pos)
    local limit = tonumber(maxAdjust) or 35.0

    if groundZ and math.abs(groundZ - pos.z) <= limit then
        return vec3(pos.x, pos.y, groundZ)
    end

    return pos
end

local function spawnPed(model, coords, heading, scenario)
    local ok, hash = loadModel(model)
    if not ok then return nil end

    local safe = getSafeSpawnCoords(coords, 40.0)
    local ped = CreatePed(4, hash, safe.x, safe.y, safe.z, heading or coords.w or 0.0, false, true)
    if not ped or ped == 0 then
        SetModelAsNoLongerNeeded(hash)
        return nil
    end

    SetEntityCoordsNoOffset(ped, safe.x, safe.y, safe.z, false, false, false)
    SetEntityInvincible(ped, true)
    SetEntityHeading(ped, heading or coords.w or 0.0)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedCanRagdoll(ped, false)
    SetPedDiesWhenInjured(ped, false)
    FreezeEntityPosition(ped, true)
    if scenario and scenario ~= '' then
        TaskStartScenarioInPlace(ped, scenario, 0, true)
    end
    spawnedPeds[#spawnedPeds + 1] = ped
    SetModelAsNoLongerNeeded(hash)
    return ped
end

local function spawnVehicle(model, coords, heading, warpPlayer)
    local ok, hash = loadModel(model)
    if not ok then return nil end

    local safe = getSafeSpawnCoords(coords, 60.0)
    local veh = CreateVehicle(hash, safe.x, safe.y, safe.z + 0.05, heading or coords.w or 0.0, true, false)
    if not veh or veh == 0 then
        SetModelAsNoLongerNeeded(hash)
        return nil
    end

    SetVehicleOnGroundProperly(veh)
    SetEntityAsMissionEntity(veh, true, true)
    SetVehicleDirtLevel(veh, 0.0)
    SetVehicleEngineOn(veh, true, true, false)
    spawnedVehicles[#spawnedVehicles + 1] = veh
    if warpPlayer then
        TaskWarpPedIntoVehicle(PlayerPedId(), veh, -1)
    end
    SetModelAsNoLongerNeeded(hash)
    return veh
end

local function deleteEntitySafe(entity)
    if entity and DoesEntityExist(entity) then
        SetEntityAsMissionEntity(entity, true, true)
        DeleteEntity(entity)
    end
end

local function routeBlip(coords, sprite, colour, name)
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, sprite or 1)
    SetBlipColour(blip, colour or 5)
    SetBlipScale(blip, 0.9)
    SetBlipRoute(blip, true)
    SetBlipRouteColour(blip, colour or 5)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(name or 'Job Route')
    EndTextCommandSetBlipName(blip)
    spawnedBlips[#spawnedBlips + 1] = blip
    return blip
end

local function createStaticBlip(coords, sprite, colour, scale, name, shortRange)
    local pos = toVec3(coords)
    local blip = AddBlipForCoord(pos.x, pos.y, pos.z)
    SetBlipSprite(blip, sprite or 280)
    SetBlipColour(blip, colour or 5)
    SetBlipScale(blip, scale or 0.8)
    SetBlipAsShortRange(blip, shortRange ~= false)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(name or 'Job Start')
    EndTextCommandSetBlipName(blip)
    spawnedBlips[#spawnedBlips + 1] = blip
    return blip
end

local function removeBlipSafe(blip)
    if blip and DoesBlipExist(blip) then
        RemoveBlip(blip)
    end
end

local function cleanupAll()
    for _, ped in ipairs(spawnedPeds) do deleteEntitySafe(ped) end
    for _, veh in ipairs(spawnedVehicles) do deleteEntitySafe(veh) end
    for _, blip in ipairs(spawnedBlips) do removeBlipSafe(blip) end
    spawnedPeds = {}
    spawnedVehicles = {}
    spawnedBlips = {}
end

AzJobs.Client.Notify = notify
AzJobs.Client.Progress = progress
AzJobs.Client.SkillCheck = skillCheck
AzJobs.Client.ShowTutorial = showTutorial
AzJobs.Client.SpawnPed = spawnPed
AzJobs.Client.SpawnVehicle = spawnVehicle
AzJobs.Client.DeleteEntitySafe = deleteEntitySafe
AzJobs.Client.RouteBlip = routeBlip
AzJobs.Client.CreateStaticBlip = createStaticBlip
AzJobs.Client.RemoveBlipSafe = removeBlipSafe
AzJobs.Client.GetSafeSpawnCoords = getSafeSpawnCoords
AzJobs.Client.Ready = true

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    cleanupAll()
end)
