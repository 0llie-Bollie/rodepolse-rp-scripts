-- Indlæser vrpside.lua inde i vRP, ligesom rpr_social og rpr_motors. Ingen ændringer i vRP's filer.
local Proxy = module('vrp', 'lib/Proxy')
local api = Proxy.getInterface('vRP')
CreateThread(function()
    api.loadScript(GetCurrentResourceName(), 'vrpside')
end)
