AzJobs.Defaults.drugtraffic = AzJobs.Defaults.drugtraffic or {}
local Config = AzJobs.Defaults.drugtraffic

Config.FrameworkResource = Config.FrameworkResource or 'Az-Framework'

Config.GetPlayerJob = Config.GetPlayerJob or function(source)
    local job = exports[Config.FrameworkResource]:getPlayerJob(source)
    return job and string.lower(job) or 'civ'
end
Config.JobName = Config.JobName or 'drugtraffic'
Config.Debug = Config.Debug == true

Config.StartPed = Config.StartPed or {
    model = 'g_m_y_lost_01',
    coords = vec4(-541.37, 6918.69, 24.29, 224.0),
    scenario = 'WORLD_HUMAN_SMOKING'
}

Config.StartBlip = Config.StartBlip or {
    coords = vec3(-541.37, 6918.69, 24.29),
    sprite = 514,
    colour = 1,
    scale = 0.82,
    label = 'Courier Contact',
    shortRange = true
}

Config.Vehicle = Config.Vehicle or {
    models = { 'speedo', 'rumpo', 'rumpo2' },
    spawn = vec4(-535.71, 6912.21, 24.11, 45.0),
    returnPoint = vec3(-541.29, 6907.86, 24.33)
}

Config.PickupPoint = Config.PickupPoint or vec3(-547.92, 6926.54, 24.07)
Config.Route = Config.Route or {
    dropCount = 3,
    payPerDrop = 600,
    bonus = 800,
    drawDistance = 28.0,
    interactDistance = 2.4
}

Config.DropPositions = Config.DropPositions or {
    vec3(1999.037, 3796.680, 32.181), vec3(1673.664, 4957.297, 42.321), vec3(1902.783, 4924.228, 48.859),
    vec3(-158.699, -1544.339, 35.023), vec3(-274.357, 193.049, 85.557), vec3(16.920, 547.367, 176.132),
    vec3(53.113, 2788.098, 57.878), vec3(-1889.372, 2050.839, 140.986), vec3(-36.951, 6420.585, 31.490),
    vec3(-79.115, 6501.404, 31.491), vec3(1412.62, 3620.38, 35.01), vec3(-1108.67, 4940.23, 218.35)
}
