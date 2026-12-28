fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rpr_kiosk'
description 'Røde Pølse RP: kiosk-skærm til vRP-butikken "Supermarked" (N45). Samme varer og priser som vRP.'
author 'Claude for Røde Pølse RP'
version '1.0.0'

dependencies { 'vrp' }
server_scripts { '@vrp/lib/utils.lua', 'boot.lua' }
client_script 'client.lua'
ui_page 'html/index.html'
files { 'html/index.html', 'html/logo.png' }
