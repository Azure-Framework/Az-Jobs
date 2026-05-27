AzJobs.Defaults.pedrob = AzJobs.Defaults.pedrob or {}
local Config = AzJobs.Defaults.pedrob

Config.FrameworkResource = Config.FrameworkResource or 'Az-Framework'
Config.GetPlayerJob = Config.GetPlayerJob or function(source)
    local job = exports[Config.FrameworkResource]:getPlayerJob(source)
    return job and string.lower(job) or 'civ'
end




Config.TowJobName = 'Police'



Config.AICallIntervalMinutes = 10



Config.CallNotifyRadius = 99999 



Config.TowTruckModels = { 'flatbed', 'towtruck' }



Config.AICallAnchors = {
vector3(215.0, -791.0, 30.9), 
vector3(-342.0, -135.0, 39.0),
vector3(193.0, -1389.0, 30.6),
vector3(1200.0, -1300.0, 35.0),
}



Config.CallTimeoutSeconds = 300



Config.NUI_ENABLED = true