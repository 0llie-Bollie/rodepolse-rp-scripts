-- Indlæser vrpside.lua inde i vRP, ligesom de andre rpr-scripts. Ingen ændringer i vRP's kode.
local Proxy = module('vrp', 'lib/Proxy')
local api = Proxy.getInterface('vRP')
CreateThread(function()
    api.loadScript(GetCurrentResourceName(), 'vrpside')
end)
