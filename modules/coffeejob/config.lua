AzJobs.Defaults.coffeejob = AzJobs.Defaults.coffeejob or {}
local Config = AzJobs.Defaults.coffeejob

Config.FrameworkResource = Config.FrameworkResource or 'Az-Framework'

Config.GetPlayerJob = Config.GetPlayerJob or function(source)
    local job = exports[Config.FrameworkResource]:getPlayerJob(source)
    return job and string.lower(job) or 'civ'
end
Config.JobName = Config.JobName or 'coffeejob'
Config.Debug = Config.Debug == true

Config.StartPed = Config.StartPed or {
    model = 'a_f_y_business_04',
    coords = vec4(280.16, -971.54, 28.43, 182.0),
    scenario = 'WORLD_HUMAN_STAND_IMPATIENT'
}

Config.StartBlip = Config.StartBlip or {
    coords = vec3(280.16, -971.54, 28.43),
    sprite = 93,
    colour = 24,
    scale = 0.82,
    label = 'Coffee Courier',
    shortRange = true
}

Config.Vehicle = Config.Vehicle or {
    model = 'faggio',
    spawn = vec4(287.06, -977.55, 28.39, 176.0),
    returnPoint = vec3(287.06, -977.55, 28.39)
}

Config.PickupPoint = Config.PickupPoint or vec3(280.06, -972.85, 29.42)
Config.Route = Config.Route or {
    minStops = 3,
    maxStops = 5,
    payPerStop = 115,
    bonus = 180,
    prepTimeMs = 3200,
    drawDistance = 25.0,
    interactDistance = 2.1
}

Config.Drinks = Config.Drinks or {
    'Iced Latte', 'Cold Brew', 'Caramel Frappé', 'Mocha', 'Matcha', 'Americano', 'Dirty Chai', 'Vanilla Nitro'
}

Config.Destinations = Config.Destinations or {
    vec3(285.79, -937.67, 29.36), vec3(262.74, -831.44, 29.41), vec3(338.80, -774.22, 29.15),
    vec3(238.04, -696.99, 36.67), vec3(222.32, -595.75, 43.87), vec3(167.67, -568.62, 43.88),
    vec3(-100.02, -557.41, 40.32), vec3(-318.58, -609.36, 33.56), vec3(-468.70, -679.15, 32.71),
    vec3(-206.64, -1342.11, 34.89), vec3(20.80, -1505.53, 31.85), vec3(-33.11, -1847.42, 26.19),
    vec3(115.82, -1041.83, 29.28), vec3(-707.56, -914.55, 19.21)
}
