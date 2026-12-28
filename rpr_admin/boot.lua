-- Indlæser vrpside.lua inde i vRP (samme fremgangsmåde som rpr_motors og rpr_social).
local Proxy = module('vrp', 'lib/Proxy')
local api = Proxy.getInterface('vRP')
CreateThread(function()
    api.loadScript(GetCurrentResourceName(), 'vrpside')
end)
