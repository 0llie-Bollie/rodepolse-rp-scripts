fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rpr_radio'
description 'Røde Pølse RP: radio oven på pma-voice, med låste politi- og EMS-kanaler'
author 'Claude for Røde Pølse RP'
version '1.0.0'

dependencies { 'vrp', 'pma-voice' }

server_scripts { '@vrp/lib/utils.lua', 'boot.lua' }
client_scripts { 'config.lua', 'client.lua' }

ui_page 'html/index.html'
files { 'config.lua', 'html/index.html', 'html/style.css', 'html/script.js', 'html/logo.png' }
-- vrpside.lua læses af vRP via loadScript (kun på serveren). Efter ændringer skal hele serveren genstartes.
-- Kræver i server.cfg: setr voice_enableRadios 1
