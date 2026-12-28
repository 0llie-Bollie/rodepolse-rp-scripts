fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rpr_rp'
description 'Røde Pølse RP: efterlysning, ID-kort, lotteri, AFK-kick, annonceringer og Discord-log (N03, N04, N16, N22, N23, N24)'
author 'Claude for Røde Pølse RP'
version '1.0.0'

dependencies { 'vrp' }
server_scripts { '@vrp/lib/utils.lua', 'boot.lua' }
client_scripts { 'config.lua', 'client.lua' }
ui_page 'html/index.html'
files { 'config.lua', 'html/index.html', 'html/logo.png' }
