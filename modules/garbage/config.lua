AzJobs.Defaults.garbage = AzJobs.Defaults.garbage or {}
local Config = AzJobs.Defaults.garbage

Config.FrameworkResource = 'Az-Framework'

Config.GetPlayerJob = Config.GetPlayerJob or function(source)
    local job = exports[Config.FrameworkResource]:getPlayerJob(source)
    return job and string.lower(job) or 'civ'
end
Config.JobName = 'garbage'
Config.Debug = false

Config.StartPed = {
    model = 's_m_y_garbage',
    coords = vec4(-322.25, -1545.87, 31.02, 268.0),
    scenario = 'WORLD_HUMAN_CLIPBOARD'
}

Config.StartBlip = {
    coords = vec3(-322.25, -1545.87, 31.02),
    sprite = 318,
    colour = 2,
    scale = 0.82,
    label = 'Sanitation Yard',
    shortRange = true
}

Config.Vehicle = {
    model = 'trash2',
    spawn = vec4(-328.34, -1524.52, 27.54, 267.0),
    returnPoint = vec3(-328.34, -1524.52, 27.54)
}

Config.Route = {
    minStops = 4,
    maxStops = 6,
    bagsPerStop = 3,
    payPerStop = 180,
    completeBonus = 300,
    drawDistance = 35.0,
    interactDistance = 2.0
}

Config.Stops = {
    vec4(114.4, -1462.87, 29.3, 0.0), vec4(-6.23, -1566.23, 29.2, 0.0), vec4(-620.12, -1640.64, 25.98, 0.0),
    vec4(-1090.15, -1388.76, 5.14, 0.0), vec4(-1297.86, -1291.47, 4.39, 0.0), vec4(-1603.23, -373.81, 44.59, 0.0),
    vec4(-1371.89, 21.31, 53.23, 0.0), vec4(-759.95, -34.35, 37.83, 0.0), vec4(-536.2, -45.61, 42.57, 0.0),
    vec4(283.08, -164.82, 60.06, 0.0), vec4(462.7, -700.16, 27.36, 0.0), vec4(126.94, -1888.03, 24.87, 0.0),
    vec4(-70.94, -1784.12, 28.55, 0.0), vec4(811.35, -1268.91, 25.78, 0.0)
}

Config.BagOffsets = {
    vec3(1.0, 0.5, 0.0),
    vec3(-1.0, 0.2, 0.0),
    vec3(0.4, -1.1, 0.0),
    vec3(-0.6, 1.15, 0.0)
}
