fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'Azure Dev'
description 'Az-Jobs combined resource with per-job module toggles'
version '1.0.0'

ui_page 'web/index.html'

shared_scripts {
    'shared/init.lua',
    'modules/amazon/config.lua',
    'modules/garbage/config.lua',
    'modules/gopostal/config.lua',
    'modules/taxi/config.lua',
    'modules/moneytruck/config.lua',
    'modules/chopshop/config.lua',
    'modules/coffeejob/config.lua',
    'modules/drugtraffic/config.lua',
    'modules/logjob/config.lua',
    'modules/miner/config.lua',
    'modules/pedrob/config.lua',
    'modules/towjob/config.lua',
    'shared/config.lua'
}

client_scripts {
    'shared/jobcore_client.lua',
    'modules/amazon/client.lua',
    'modules/garbage/client.lua',
    'modules/gopostal/client.lua',
    'modules/taxi/client.lua',
    'modules/moneytruck/client.lua',
    'modules/chopshop/client.lua',
    'modules/coffeejob/client.lua',
    'modules/drugtraffic/client.lua',
    'modules/logjob/client.lua',
    'modules/miner/client.lua',
    'modules/pedrob/client.lua',
    'modules/towjob/client.lua'
}

server_scripts {
    'shared/jobcore_server.lua',
    'modules/amazon/server.lua',
    'modules/garbage/server.lua',
    'modules/gopostal/server.lua',
    'modules/taxi/server.lua',
    'modules/moneytruck/server.lua',
    'modules/chopshop/server.lua',
    'modules/coffeejob/server.lua',
    'modules/drugtraffic/server.lua',
    'modules/logjob/server.lua',
    'modules/miner/server.lua',
    'modules/pedrob/server.lua',
    'modules/towjob/server.lua'
}

files {
    'web/index.html'
}
