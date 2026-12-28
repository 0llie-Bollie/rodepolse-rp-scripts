fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rpr_staff'
description 'Røde Pølse RP: staff-panel på F9 (Support, Mod, Admin, Ejer)'
author 'Claude for Røde Pølse RP'
version '1.0.0'

dependencies { 'vrp' }

server_scripts { '@vrp/lib/utils.lua', 'boot.lua' }
client_scripts { 'config.lua', 'client.lua' }

ui_page 'html/index.html'
files { 'config.lua', 'html/index.html', 'html/style.css', 'html/script.js', 'html/logo.png' }
-- vrpside.lua læses af vRP via loadScript (kun på serveren). Efter ændringer skal hele serveren genstartes.
