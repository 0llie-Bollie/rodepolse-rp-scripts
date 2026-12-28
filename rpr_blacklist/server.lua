-- Stopper blacklistede køretøjer, før de bliver lavet (også NPC'ernes og dem, folk prøver at spawne).
local blocked = {}
for _, m in ipairs(Config.Vehicles) do blocked[GetHashKey(m)] = m end

AddEventHandler('entityCreating', function(ent)
    if GetEntityType(ent) ~= 2 then return end
    if blocked[GetEntityModel(ent)] then CancelEvent() end
end)
