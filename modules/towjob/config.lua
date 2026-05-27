AzJobs.Defaults.towjob = AzJobs.Defaults.towjob or {}
local Config = AzJobs.Defaults.towjob

Config.FrameworkResource = Config.FrameworkResource or 'Az-Framework'

Config.GetPlayerJob = Config.GetPlayerJob or function(source)
    local job = exports[Config.FrameworkResource]:getPlayerJob(source)
    return job and string.lower(job) or 'civ'
end
Config.JobName = Config.JobName or 'dot'

Config.StartPed = Config.StartPed or {
    model = 's_m_y_xmech_02',
    coords = vec4(409.51, -1623.08, 29.29, 226.0),
    scenario = 'WORLD_HUMAN_CLIPBOARD'
}

Config.StartBlip = Config.StartBlip or {
    coords = vec3(409.51, -1623.08, 29.29),
    sprite = 68,
    colour = 17,
    scale = 0.82,
    label = 'Tow Yard',
    shortRange = true
}

Config.Vehicle = Config.Vehicle or {
    model = 'flatbed',
    spawn = vec4(401.84, -1638.61, 29.29, 228.0),
    returnPoint = vec3(401.84, -1638.61, 29.29)
}

Config.CallAnchors = Config.CallAnchors or {
    vec4(215.0, -791.0, 30.9, 160.0), vec4(-342.0, -135.0, 39.0, 270.0), vec4(193.0, -1389.0, 30.6, 210.0),
    vec4(1200.0, -1300.0, 35.0, 90.0), vec4(814.5, -1069.3, 27.1, 180.0), vec4(-711.25, -909.74, 19.21, 90.0)
}
Config.DisabledModels = Config.DisabledModels or { 'asea', 'primo', 'ingot', 'stanier', 'emperor', 'washington' }
Config.Route = Config.Route or {
    inspectTimeMs = 2800,
    secureTimeMs = 4200,
    pay = 520,
    bonus = 260,
    drawDistance = 35.0,
    interactDistance = 3.0
}
