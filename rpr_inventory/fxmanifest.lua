fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rpr_inventory'
description 'Røde Pølse RP: inventar på F2 (30 kg) med jorden ved siden af'
author 'Claude for Røde Pølse RP'
version '1.0.0'

dependencies { 'vrp' }

server_scripts { '@vrp/lib/utils.lua', 'boot.lua' }
client_scripts { 'config.lua', 'client.lua' }

ui_page 'html/index.html'
files { 'config.lua', 'html/index.html', 'html/style.css', 'html/app.js', 'html/img/*.webp' }
-- vrpside.lua læses af vRP via loadScript (kun på serveren). Efter ændringer skal hele serveren genstartes.
