AzJobs.Defaults.chopshop = AzJobs.Defaults.chopshop or {}
local Config = AzJobs.Defaults.chopshop

Config.FrameworkResource = Config.FrameworkResource or 'Az-Framework'

Config.GetPlayerJob = Config.GetPlayerJob or function(source)
    local job = exports[Config.FrameworkResource]:getPlayerJob(source)
    return job and string.lower(job) or 'civ'
end
Config.JobName = Config.JobName or 'chopshop'

Config.Ped = Config.Ped or {
    model = 'a_m_m_business_01',
    coords = vec4(-44.0, -1115.0, 26.44, 170.0),
    scenario = 'WORLD_HUMAN_SMOKING'
}

Config.StartBlip = Config.StartBlip or {
    coords = vec3(-44.0, -1115.0, 26.44),
    sprite = 225,
    colour = 1,
    scale = 0.82,
    label = 'Chop Shop Contact',
    shortRange = true
}

Config.DropOff = Config.DropOff or vec3(-34.45, -1091.77, 26.42)
Config.JobLocations = Config.JobLocations or {
    vec4(392.443, -642.247, 28.500, 272.522), vec4(320.858, -1001.901, 29.301, 85.739),
    vec4(-532.155, -889.054, 24.913, 176.646), vec4(-811.747, -1318.079, 5.000, 167.123),
    vec4(1031.91, -764.95, 57.99, 356.0), vec4(-153.56, -1688.91, 33.25, 140.0)
}
Config.VehicleModels = Config.VehicleModels or { 'baller', 'buffalo', 'felon', 'tailgater', 'oracle', 'schafter2' }
Config.Route = Config.Route or {
    vinSearchTimeMs = 2600,
    dismantleTimeMs = 3200,
    partsRequired = 3,
    minPayout = 700,
    maxPayout = 1450,
    drawDistance = 30.0,
    interactDistance = 2.5
}
