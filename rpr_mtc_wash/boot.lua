local Proxy = module('vrp','lib/Proxy')
local api = Proxy.getInterface('vRP')
CreateThread(function() api.loadScript(GetCurrentResourceName(),'vrpside') end)
