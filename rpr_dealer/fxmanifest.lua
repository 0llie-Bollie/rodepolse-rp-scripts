fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rpr_dealer'
description 'Røde Pølse RP: importbiler sælges kun af en bilforhandler (vRP-job "cardealer"). Katalog-skærm ved salgsdisken (N26).'
author 'Claude for Røde Pølse RP'
version '1.1.0'

dependencies { 'vrp', 'rpr_motors' }
server_scripts { '@vrp/lib/utils.lua', 'boot.lua' }
client_script 'client.lua'
ui_page 'html/index.html'
files { 'config.lua', 'html/index.html', 'html/logo.png' }
