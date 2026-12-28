fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rpr_estate'
description 'Røde Pølse RP: skærme til boliger (N33) og firmaer (N34) oven på vRP-menuerne'
author 'Claude for Røde Pølse RP'
version '1.0.0'

dependencies { 'vrp' }

server_scripts { '@vrp/lib/utils.lua', 'boot.lua' }
client_script 'client.lua'
ui_page 'html/index.html'
files { 'html/index.html', 'html/logo.png' }
-- vrpside.lua læses af vRP via loadScript (kun på serveren).
