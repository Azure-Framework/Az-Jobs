AzJobs.Defaults.gopostal = AzJobs.Defaults.gopostal or {}
local Config = AzJobs.Defaults.gopostal

Config.FrameworkResource = 'Az-Framework'

Config.GetPlayerJob = Config.GetPlayerJob or function(source)
    local job = exports[Config.FrameworkResource]:getPlayerJob(source)
    return job and string.lower(job) or 'civ'
end
Config.JobName = 'gopostal'
Config.Debug = false

Config.StartPed = {
    model = 's_m_m_postal_01',
    coords = vec4(78.72, 111.86, 80.17, 161.29),
    scenario = 'WORLD_HUMAN_CLIPBOARD'
}

Config.StartBlip = {
    coords = vec3(78.72, 111.86, 80.17),
    sprite = 478,
    colour = 3,
    scale = 0.82,
    label = 'GoPostal Depot',
    shortRange = true
}

Config.Vehicle = {
    model = 'boxville2',
    spawn = vec4(61.52, 120.46, 79.14, 160.0),
    returnPoint = vec3(61.52, 120.46, 79.14)
}

Config.SortPoint = vec3(73.85, 118.34, 79.18)

Config.Route = {
    minStops = 5,
    maxStops = 8,
    completeBonus = 250,
    payPerStop = 120,
    interactDistance = 2.0,
    drawDistance = 25.0,
    sortTimeMs = 2800
}

Config.MailTypes = {
    'priority envelopes',
    'certified letters',
    'small parcel bundles',
    'business mail trays',
    'redirection notices'
}

Config.Stops = {
    vec3(222.91, 513.53, 140.77), vec3(84.31, 561.79, 182.73), vec3(-7.99, 467.66, 145.85),
    vec3(-66.42, 490.15, 144.88), vec3(-174.86, 502.58, 137.42), vec3(-230.59, 487.84, 128.77),
    vec3(-311.96, 474.93, 111.82), vec3(-469.33, 329.36, 104.75), vec3(-559.59, 402.64, 101.81),
    vec3(-595.52, 393.06, 101.88), vec3(-615.2, 398.84, 101.63), vec3(-790.68, 354.13, 87.87),
    vec3(-842.82, 466.98, 87.6), vec3(-763.77, 650.64, 145.71), vec3(-553.71, 534.55, 110.6)
}
