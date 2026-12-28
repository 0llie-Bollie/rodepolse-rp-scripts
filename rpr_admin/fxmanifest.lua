fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rpr_admin'
description 'Røde Pølse RP: spillere og "Mig selv" direkte i vRP Admin-menuen'
author 'Claude for Røde Pølse RP'
version '1.0.0'

dependency 'vrp'
server_scripts { '@vrp/lib/utils.lua', 'boot.lua' }
-- vrpside.lua læses af vRP via loadScript. Kræver fuld servergenstart efter ændring.
