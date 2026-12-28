fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rpr_tattoo'
description 'Røde Pølse RP: tatovør med GTA-tatoveringer, gemt på karakteren'
author 'Claude for Røde Pølse RP'
version '1.0.0'

dependencies { 'vrp' }

server_scripts { '@vrp/lib/utils.lua', 'boot.lua' }
client_scripts { 'config.lua', 'client.lua' }
ui_page 'html/index.html'
files { 'config.lua', 'html/index.html', 'html/logo.png' }
-- vrpside.lua læses af vRP via loadScript (kun på serveren).
