fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rpr_sdphone'
description 'Røde Pølse RP: vRP-bro til sd-phone (exports.vrp:sdp_*)'
author 'Claude for Røde Pølse RP'
version '1.0.0'

dependencies { 'vrp' }

server_scripts { '@vrp/lib/utils.lua', 'boot.lua' }
-- vrpside.lua læses af vRP via loadScript (kun på serveren).
