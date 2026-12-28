fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rpr_interact'
description 'Røde Pølse RP: /carry og /loot'
author 'Claude for Røde Pølse RP'
version '1.0.0'

dependencies { 'vrp' }

server_scripts { '@vrp/lib/utils.lua', 'boot.lua' }
client_scripts { 'client.lua' }
-- vrpside.lua læses af vRP via loadScript (kun på serveren).