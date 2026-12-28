fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rpr_jobs'
description 'Røde Pølse RP: løn, budjob med løn, regninger, /112 /mekaniker /taxa og hospitalsregning'
author 'Claude for Røde Pølse RP'
version '1.0.0'

dependencies { 'vrp', 'rpr_guide' }

server_scripts { '@vrp/lib/utils.lua', 'boot.lua' }
client_scripts { 'config.lua', 'client.lua' }
ui_page 'html/index.html'
files { 'html/index.html', 'html/logo.png' }
-- vrpside.lua læses af vRP via loadScript (kun på serveren). config.lua læses både af klient og server.
-- Efter ændring i vrpside.lua eller config.lua skal hele serveren genstartes, fordi vRP husker sine moduler.
-- Erstatter det gamle rpr_bud (uden løn). Slå ikke begge til, ellers findes /budjob to gange.
