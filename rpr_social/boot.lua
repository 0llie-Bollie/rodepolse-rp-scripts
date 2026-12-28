-- Indlæser vrpside.lua inde i vRP, så vi kan læse RP-navne og bruge vRP's ja/nej-forespørgsler (F5/F6).
-- Samme fremgangsmåde som rpr_motors. Ingen ændringer i vRP's filer.
local Proxy = module('vrp', 'lib/Proxy')
local api = Proxy.getInterface('vRP')
CreateThread(function()
    api.loadScript(GetCurrentResourceName(), 'vrpside')
end)

-- /terning kræver ikke vRP
local last = {}
local function bucket(src)
    local ok, b = pcall(GetPlayerRoutingBucket, src)
    return ok and b or 0
end

RegisterCommand('terning', function(src)
    if src == 0 then return end
    local now = GetGameTimer()
    if last[src] and now - last[src] < 3000 then return end
    last[src] = now
    local result = math.random(1, 6)
    local b = bucket(src)
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        if bucket(id) == b then TriggerClientEvent('rpr_social:dice', id, src, result) end
    end
end, false)

AddEventHandler('playerDropped', function() last[source] = nil end)
