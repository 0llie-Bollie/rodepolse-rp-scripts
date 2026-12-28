fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rpr_crime'
description 'Røde Pølse RP: butiksrøverier og narko (pluk, pak, sælg)'
author 'Claude for Røde Pølse RP'
version '1.0.0'

dependency 'vrp'

server_scripts { '@vrp/lib/utils.lua', 'boot.lua' }
client_scripts { 'config.lua', 'client.lua' }
-- vrpside.lua læses af vRP via loadScript (kun på serveren). config.lua læses både af klient og server.
-- Efter ændring i vrpside.lua eller config.lua skal hele serveren genstartes, fordi vRP husker sine moduler.
