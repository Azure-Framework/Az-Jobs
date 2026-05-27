AzJobs.Defaults.miner = AzJobs.Defaults.miner or {}
local Config = AzJobs.Defaults.miner

Config.FrameworkResource = Config.FrameworkResource or 'Az-Framework'

Config.GetPlayerJob = Config.GetPlayerJob or function(source)
    local job = exports[Config.FrameworkResource]:getPlayerJob(source)
    return job and string.lower(job) or 'civ'
end
Config.JobName = 'miner'
Config.DebugJobChecks = true

Config.StartPed = Config.StartPed or {
    model = 's_m_y_construct_01',
    coords = vec4(2947.28, 2746.74, 43.35, 290.0),
    scenario = 'WORLD_HUMAN_CLIPBOARD'
}

Config.StartBlip = Config.StartBlip or {
    coords = vec3(2947.28, 2746.74, 43.35),
    sprite = 618,
    colour = 46,
    scale = 0.82,
    label = 'Quarry Office',
    shortRange = true
}

Config.Vehicle = Config.Vehicle or {
    model = 'rubble',
    spawn = vec4(2941.92, 2742.71, 43.31, 276.0),
    returnPoint = vec3(2941.92, 2742.71, 43.31)
}

Config.QuarrySpots = Config.QuarrySpots or {
    vec3(2954.6, 2785.1, 41.5), vec3(2947.1, 2796.2, 41.3), vec3(2939.2, 2809.6, 41.4),
    vec3(2929.63, 2799.72, 40.95), vec3(2920.88, 2787.28, 40.74), vec3(2915.31, 2775.64, 40.42)
}

Config.ProcessPoint = Config.ProcessPoint or vec3(2965.74, 2755.42, 43.37)
Config.SellPoint = Config.SellPoint or vec3(2974.36, 2748.76, 43.48)

Config.Route = Config.Route or {
    targetRawCount = { min = 9, max = 14 },
    mineCooldownMs = 1600,
    mineTimeMs = 3200,
    processTimeMs = 4500,
    returnBonus = 220,
    drawDistance = 25.0,
    interactDistance = 2.4
}

Config.Minerals = Config.Minerals or {
  { id='stone', label='Stone', min=1, max=3, sellMin=18, sellMax=32 },
  { id='iron', label='Iron Ore', min=1, max=2, sellMin=55, sellMax=95 },
  { id='gold', label='Gold Nugget', min=1, max=1, sellMin=140, sellMax=220 },
}
