-- Videresender blinklys til alle spillere. Med grænser, så ingen kan spamme.
local lastSent = {}

RegisterNetEvent('rpr_qol:indicator', function(netId, s)
    local src = source
    if type(netId) ~= 'number' or type(s) ~= 'number' then return end
    if s < 0 or s > 3 or s % 1 ~= 0 then return end

    local now = GetGameTimer()
    if lastSent[src] and now - lastSent[src] < 150 then return end
    lastSent[src] = now

    TriggerClientEvent('rpr_qol:indicator', -1, netId, s)
end)

AddEventHandler('playerDropped', function()
    lastSent[source] = nil
end)
