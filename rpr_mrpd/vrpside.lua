-- Kører på serversiden i vRP. Ingen klientevents eller gemte rettigheder.
exports('rprMrpdAccess', function(src, workshop)
    local user = vRP.users_by_source[tonumber(src)]
    if not user or not user:isReady() then return false end
    return user:hasGroup('superadmin') or user:hasPermission('police.menu')
        or user:hasPermission('emergency.service')
        or (workshop == true and user:hasPermission('repair.service')) or false
end)
