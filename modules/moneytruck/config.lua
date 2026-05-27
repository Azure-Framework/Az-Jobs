AzJobs.Defaults.moneytruck = AzJobs.Defaults.moneytruck or {}
local Config = AzJobs.Defaults.moneytruck

Config.FrameworkResource = 'Az-Framework'

Config.GetPlayerJob = Config.GetPlayerJob or function(source)
    local job = exports[Config.FrameworkResource]:getPlayerJob(source)
    return job and string.lower(job) or 'civ'
end
Config.JobName = 'moneytruck'
Config.Debug = false

Config.StartPed = {
    model = 's_m_m_security_01',
    coords = vec4(252.84, 225.27, 101.88, 160.0),
    scenario = 'WORLD_HUMAN_GUARD_STAND'
}

Config.StartBlip = {
    coords = vec3(252.84, 225.27, 101.88),
    sprite = 500,
    colour = 1,
    scale = 0.82,
    label = 'Gruppe Sechs Dispatch',
    shortRange = true
}

Config.Vehicle = {
    model = 'stockade',
    spawn = vec4(257.88, 218.22, 106.29, 342.0),
    returnPoint = vec3(257.88, 218.22, 106.29)
}

Config.BriefPoint = vec3(253.67, 221.22, 106.29)

Config.Route = {
    payPerStop = 450,
    completeBonus = 650,
    interactDistance = 3.0,
    drawDistance = 30.0,
    actionTimeMs = 3000,
    briefTimeMs = 3400,
    stopActions = {
        'verify the bank transfer log',
        'scan the cash cages',
        'lock the outgoing vault bags',
        'confirm the sealed transfer case'
    }
}

Config.Banks = {
    vector3(150.2, -1040.1, 29.3), vector3(-1212.9, -330.9, 37.8), vector3(-2962.6, 482.9, 15.7),
    vector3(314.2, -278.9, 54.2), vector3(-351.12, -49.81, 49.04), vector3(1175.07, 2706.41, 38.09)
}
