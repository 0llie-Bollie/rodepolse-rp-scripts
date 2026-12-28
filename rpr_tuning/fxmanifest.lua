fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rpr_tuning'
description 'Røde Pølse RP: tuning-zone ved Los Santos Customs (N37)'
author 'Claude for Røde Pølse RP'
version '1.0.0'

dependencies { 'vrp' }

server_scripts { '@vrp/lib/utils.lua', 'boot.lua' }
client_scripts { 'config.lua', 'client.lua' }
ui_page 'html/index.html'
files { 'config.lua', 'html/index.html', 'html/logo.png' }
-- vrpside.lua læses af vRP via loadScript (kun på serveren).
