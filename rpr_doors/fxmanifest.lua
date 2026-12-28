fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rpr_doors'
description 'Røde Pølse RP: låste døre i politistationen, kun politiet kan åbne'
author 'Claude for Røde Pølse RP'
version '1.0.0'

dependencies { 'vrp' }

server_scripts { '@vrp/lib/utils.lua', 'boot.lua' }
client_scripts { 'config.lua', 'client.lua' }
files { 'config.lua' }
-- vrpside.lua læses af vRP via loadScript (kun på serveren).
