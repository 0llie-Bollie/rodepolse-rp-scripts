fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rpr_social'
description 'Røde Pølse RP: /id, /visitkort, /haandtryk, /highfive, /terning'
author 'Claude for Røde Pølse RP'
version '1.0.0'

dependency 'vrp'

server_scripts { '@vrp/lib/utils.lua', 'boot.lua' }
client_script 'client.lua'
-- vrpside.lua læses af vRP via loadScript (kun på serveren, sendes ikke til spillerne)
-- Efter ændring i vrpside.lua skal hele serveren genstartes, fordi vRP husker sine moduler.
