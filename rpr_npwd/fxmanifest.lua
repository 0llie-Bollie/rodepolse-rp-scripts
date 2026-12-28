fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rpr_npwd'
description 'Røde Pølse RP: bro mellem vRP 2 og NPWD-telefonen (navn, nummer, karakterskift)'
author 'Claude for Røde Pølse RP'
version '1.0.0'

dependencies { 'vrp', 'oxmysql' }

server_scripts { '@vrp/lib/utils.lua', 'tables.lua', 'boot.lua' }
files { 'npwd_tables.sql' }
-- tables.lua opretter NPWD's tabeller (CREATE TABLE IF NOT EXISTS), så ingen skal importere SQL i hånden.
-- vrpside.lua læses af vRP via loadScript. Efter ændringer skal hele serveren genstartes.
-- Start rpr_npwd FØR npwd i server.cfg.
