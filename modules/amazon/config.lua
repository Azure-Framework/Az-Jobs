AzJobs.Defaults.amazon = AzJobs.Defaults.amazon or {}
local Config = AzJobs.Defaults.amazon

Config.FrameworkResource = 'Az-Framework'

Config.GetPlayerJob = Config.GetPlayerJob or function(source)
    local job = exports[Config.FrameworkResource]:getPlayerJob(source)
    return job and string.lower(job) or 'civ'
end
Config.JobName = 'amazon'
Config.Debug = false

Config.StartPed = {
    model = 's_m_m_ups_01',
    coords = vec4(-421.88, -2787.01, 5.0, 316.0),
    scenario = 'WORLD_HUMAN_CLIPBOARD'
}

Config.StartBlip = {
    coords = vec3(-421.88, -2787.01, 5.0),
    sprite = 478,
    colour = 5,
    scale = 0.82,
    label = 'Amazon Dispatch',
    shortRange = true
}

Config.Vehicle = {
    model = 'boxville4',
    spawn = vec4(-430.86, -2792.24, 5.0, 45.0),
    returnPoint = vec3(-430.86, -2792.24, 5.0),
    deposit = 300
}

Config.LoadPoint = vec3(-426.63, -2789.45, 5.0)

Config.Route = {
    minStops = 4,
    maxStops = 7,
    payPerStop = 145,
    completeBonus = 250,
    drawDistance = 25.0,
    interactDistance = 2.0,
    loadTimeMs = 3200
}

Config.PackageItems = {
    'Laptop', 'Coffee Machine', 'Air Fryer', 'Headphones', 'Keyboard', 'Monitor', 'Phone Charger', 'Pet Food',
    'Desk Lamp', 'Printer Ink', 'Gaming Mouse', 'Baby Formula', 'Cookware Set', 'Cat Tower'
}

Config.RecipientNames = {
    'Olivia Wilson', 'Ethan Garcia', 'Sophia Martinez', 'Noah Robinson', 'Emma Davis', 'Liam White',
    'Mason Hall', 'Ava Thompson', 'James Rivera', 'Charlotte Lewis'
}

Config.LoadActions = {
    'scan the route manifest',
    'stack the high-priority parcels',
    'secure the fragile packages',
    'confirm the handheld scanner inventory'
}

Config.DeliveryNotes = {
    'signature required',
    'leave at front desk',
    'fragile handling',
    'photo confirmation needed',
    'deliver to side entrance',
    'call customer on arrival'
}

Config.StopActions = {
    'drop off',
    'hand over',
    'confirm delivery for',
    'complete the handoff for'
}

Config.Stops = {
    vec3(-601.41, -28.52, 43.67), vec3(-733.55, -23.58, 37.28), vec3(-974.58, -158.92, 37.8),
    vec3(-1087.35, -483.31, 36.63), vec3(-1237.2, -558.67, 28.04), vec3(-1348.31, -759.09, 22.3),
    vec3(-1229.68, -1220.18, 7.09), vec3(-1040.71, -1590.24, 4.99), vec3(-770.22, -1318.65, 5.15),
    vec3(-548.95, -854.2, 28.82), vec3(-297.68, -829.64, 32.42), vec3(123.07, -1087.24, 29.2),
    vec3(251.63, -1003.57, 29.26), vec3(402.91, -799.43, 29.29), vec3(287.91, -1094.76, 29.42),
    vec3(-153.78, -838.12, 30.14), vec3(-26.8, -588.54, 38.16), vec3(26.11, -1346.84, 29.5)
}
