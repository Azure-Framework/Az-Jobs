AzJobs.Defaults.taxi = AzJobs.Defaults.taxi or {}
local Config = AzJobs.Defaults.taxi

Config.FrameworkResource = 'Az-Framework'

Config.GetPlayerJob = Config.GetPlayerJob or function(source)
    local job = exports[Config.FrameworkResource]:getPlayerJob(source)
    return job and string.lower(job) or 'civ'
end
Config.JobName = 'taxi'
Config.Debug = false

Config.StartPed = {
    model = 's_m_m_gentransport',
    coords = vec4(894.41, -179.44, 74.7, 236.12),
    scenario = 'WORLD_HUMAN_STAND_IMPATIENT'
}

Config.StartBlip = {
    coords = vec3(894.41, -179.44, 74.7),
    sprite = 198,
    colour = 5,
    scale = 0.82,
    label = 'Downtown Cab Co.',
    shortRange = true
}

Config.Vehicle = {
    model = 'taxi',
    spawn = vec4(909.25, -177.33, 74.22, 237.0),
    returnPoint = vec3(909.25, -177.33, 74.22)
}

Config.Fares = {
    basePay = 220,
    distanceMultiplier = 6,
    drawDistance = 30.0,
    interactDistance = 3.0,
    prepTimeMs = 2400,
    pickupModels = {
        'a_m_m_business_01', 'a_f_y_business_01', 'a_m_y_business_02', 'a_f_y_tourist_01',
        'a_m_y_genstreet_01', 'a_f_y_vinewood_04'
    },
    prepChecklist = {
        'check the meter',
        'wipe down the seats',
        'confirm the dispatch tablet',
        'top off the route log'
    }
}

Config.Pickups = {
    vec4(255.14, -375.31, 44.14, 70.0), vec4(-513.11, 23.67, 44.78, 174.0), vec4(-1044.3, -2731.78, 20.17, 241.0),
    vec4(-700.7, -916.15, 19.22, 92.0), vec4(121.19, -300.44, 45.04, 163.0), vec4(1134.35, -983.14, 46.41, 273.0),
    vec4(274.52, -587.81, 43.27, 67.0), vec4(-1203.57, -1309.47, 4.91, 198.0), vec4(351.58, -1106.24, 29.41, 354.0),
    vec4(819.28, -1002.42, 26.24, 182.0), vec4(-1502.61, -678.74, 29.04, 311.0), vec4(-296.48, -885.12, 31.08, 166.0)
}

Config.Dropoffs = {
    vec4(-1315.71, -834.64, 16.96, 129.0), vec4(-598.43, -929.96, 23.86, 272.0), vec4(169.37, -819.27, 31.18, 251.0),
    vec4(819.11, -1048.73, 26.41, 1.0), vec4(1211.34, -621.32, 66.44, 80.0), vec4(-315.83, -1028.71, 30.39, 339.0),
    vec4(-1463.84, -703.64, 26.7, 310.0), vec4(-103.78, 94.31, 71.08, 336.0), vec4(115.63, 564.22, 183.95, 104.0),
    vec4(-741.44, 559.18, 141.65, 200.0), vec4(432.12, -646.34, 28.74, 90.0), vec4(-1816.59, -1193.73, 14.31, 328.0)
}
