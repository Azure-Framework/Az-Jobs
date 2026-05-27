if not AzJobs.IsEnabled('logjob') then return end
local Config = AzJobs.GetModuleConfig('logjob')




local Config = {
    truckModels = {
        "hauler", "hauler2", "phantom", "phantom3", "pounder",
        "packer", "benson", "mule", "mule2", "biff"
    },
    topSpeedMph = 90.0,
    fallbackTractorMass = 8000.0,
    fallbackTrailerMass = 25000.0,
    noTrailerMassPenalty = 5000.0,
    minTorqueMul = 0.18,
    maxTorqueMul = 1.0,
    realismFactor = 0.6,
    updateWait = 0,
}

local function mphToMs(mph) return mph * 0.44704 end
local TruckModelHashes = {}


for _, name in ipairs(Config.truckModels) do
    TruckModelHashes[GetHashKey(name)] = true
end

local function isTruckModel(vehicle)
    if not vehicle or vehicle == 0 then return false end
    local model = GetEntityModel(vehicle)
    return TruckModelHashes[model] == true
end

local function safeGetHandlingFloat(vehicle, field)
    local ok, val = pcall(function()
        return GetVehicleHandlingFloat(vehicle, "CHandlingData", field)
    end)
    if ok and val and val ~= 0.0 then
        return val
    end
    return nil
end

local function clamp(v, a, b) if v < a then return a end if v > b then return b end return v end

Citizen.CreateThread(function()
    local activeVehicle = nil
    local wasActive = false

    while true do
        Wait(Config.updateWait)

        local ped = PlayerPedId()
        if IsPedInAnyVehicle(ped, false) then
            local veh = GetVehiclePedIsIn(ped, false)
            local driverSeat = GetPedInVehicleSeat(veh, -1)
            if driverSeat == ped and isTruckModel(veh) then
                activeVehicle = veh
                wasActive = true

                
                local trailer = GetVehicleTrailerVehicle(veh) or 0
                local hasTrailer = trailer ~= 0

                local tractorMass = safeGetHandlingFloat(veh, "fMass") or Config.fallbackTractorMass
                local trailerMass = 0
                if hasTrailer then
                    trailerMass = safeGetHandlingFloat(trailer, "fMass") or Config.fallbackTrailerMass
                else
                    trailerMass = Config.noTrailerMassPenalty
                end

                local totalMass = tractorMass + trailerMass
                local baseMass = Config.fallbackTractorMass
                local rawMul = (baseMass / totalMass) * 1.0
                rawMul = rawMul * Config.realismFactor
                local torqueMul = clamp(rawMul, Config.minTorqueMul, Config.maxTorqueMul)

                
                SetVehicleCheatPowerIncrease(veh, torqueMul)
                SetVehicleMaxSpeed(veh, mphToMs(Config.topSpeedMph))

            else
                if wasActive and activeVehicle and activeVehicle ~= 0 then
                    SetVehicleCheatPowerIncrease(activeVehicle, 1.0)
                    SetVehicleMaxSpeed(activeVehicle, 0.0)
                end
                activeVehicle = nil
                wasActive = false
            end
        else
            if wasActive and activeVehicle and activeVehicle ~= 0 then
                SetVehicleCheatPowerIncrease(activeVehicle, 1.0)
                SetVehicleMaxSpeed(activeVehicle, 0.0)
            end
            activeVehicle = nil
            wasActive = false
            Wait(200)
        end
    end
end)
