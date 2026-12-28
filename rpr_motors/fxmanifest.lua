fx_version 'cerulean'
game 'gta5'
description 'Rød Pølse RP · Import, garage og bilnøgler'
dependencies { 'vrp', 'rpr_engines' }
server_scripts { '@vrp/lib/utils.lua', 'boot.lua' }
client_scripts { 'keys.lua', 'ambient.lua' }
client_scripts { 'models.lua', 'fuel.lua', 'drive.lua' }
ui_page 'web/index.html'
files { 'web/index.html', 'web/style.css', 'web/app.js' }

files { 'city_config.lua' }
files { 'web/plate04.png','web/plate05.png' }
