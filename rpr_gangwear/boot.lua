-- Indlæser vrpside.lua inde i vRP, ligesom rpr_staff og rpr_dealer. Ingen ændringer i vRP's kode.
local Proxy = module('vrp', 'lib/Proxy')
local api = Proxy.getInterface('vRP')
CreateThread(function()
    api.loadScript(GetCurrentResourceName(), 'vrpside')
end)
