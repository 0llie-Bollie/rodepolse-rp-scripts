fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rpr_qol'
description 'Røde Pølse RP: manuel reload, hjelm/hat-kontrol og blinklys (synkroniseret)'
author 'Claude for Røde Pølse RP'
version '1.0.0'

shared_script 'config.lua'

client_scripts {
    'client/reload.lua',
    'client/helmet.lua',
    'client/indicators.lua',
    'client/spawn.lua',
}

server_script 'server.lua'
