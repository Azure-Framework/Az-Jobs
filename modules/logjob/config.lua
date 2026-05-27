AzJobs.Defaults.logjob = AzJobs.Defaults.logjob or {}
local Config = AzJobs.Defaults.logjob

Config.FrameworkResource = Config.FrameworkResource or 'Az-Framework'

Config.GetPlayerJob = Config.GetPlayerJob or function(source)
    local job = exports[Config.FrameworkResource]:getPlayerJob(source)
    return job and string.lower(job) or 'civ'
end
Config.JobName = Config.JobName or 'logjob'

Config.StartPed = Config.StartPed or {
    model = 's_m_y_dockwork_01',
    coords = vec4(-580.21, 5251.17, 70.47, 345.0),
    scenario = 'WORLD_HUMAN_CLIPBOARD'
}

Config.StartBlip = Config.StartBlip or {
    coords = vec3(-580.21, 5251.17, 70.47),
    sprite = 479,
    colour = 25,
    scale = 0.82,
    label = 'Lumber Depot',
    shortRange = true
}

Config.DepotLocation = Config.DepotLocation or vec4(-580.215, 5251.172, 70.468, 345.043)
Config.TruckModel = Config.TruckModel or 'mule'
Config.TrailerModels = Config.TrailerModels or { 'trailers', 'trailers2', 'trailerlogs' }
Config.TrailerSpawn = Config.TrailerSpawn or vec4(-570.42, 5241.85, 70.06, 339.0)
Config.LoadPoint = Config.LoadPoint or vec3(-563.29, 5310.74, 73.59)
Config.ReturnPoint = Config.ReturnPoint or vec3(-580.215, 5251.172, 70.468)

Config.Destinations = Config.Destinations or {
    { coords = vec3(1850.0, 3700.0, 34.0), label = 'Sandy Shores' },
    { coords = vec3(-561.0, 5336.0, 69.0), label = 'Paleto Bay' },
    { coords = vec3(1700.0, 4700.0, 41.0), label = 'Grapeseed' },
    { coords = vec3(330.0, 250.0, 105.0), label = 'Vinewood' },
    { coords = vec3(1214.0, -1260.0, 35.2), label = 'Cypress Flats' }
}

Config.Route = Config.Route or {
    loadTimeMs = 4500,
    unloadTimeMs = 5000,
    pay = 850,
    bonus = 300,
    drawDistance = 35.0,
    interactDistance = 3.0
}
