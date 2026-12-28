-- Kører inde i vRP. Broen mellem sd-phone og vRP: sd-phone kalder exports.vrp:sdp_* og får svar fra vRP.
-- Kun data, vRP allerede har i hukommelsen (ingen database-kald), så svarene kommer med det samme.
-- Spillerens "identifier" i telefonen er vRP's karakter-ID (user.cid), så hver karakter har sin egen telefon.

local function U(src)
    local u = vRP.users_by_source[tonumber(src) or -1]
    if u and u:isReady() and u.cid then return u end
end
local function groupCfg(name) local g = vRP.EXT.Group.cfg.groups[name] return g and g._config end
local function title(name) local c = groupCfg(name) return (c and c.title) or name end

exports('sdp_cid', function(src)
    local u = U(src)
    return u and tostring(u.cid) or nil
end)

exports('sdp_source', function(cid)
    cid = tonumber(cid)
    if not cid then return nil end
    for _, u in pairs(vRP.users) do
        if u.cid == cid and u:isReady() then return u.source end
    end
end)

exports('sdp_name', function(src)
    local u = U(src)
    local i = u and u.identity
    if not i then return nil end
    local n = ((i.firstname or '') .. ' ' .. (i.name or '')):gsub('^%s+', ''):gsub('%s+$', '')
    return n ~= '' and n or nil
end)

exports('sdp_identity', function(src)
    local u = U(src)
    local i = u and u.identity
    if not i then return nil end
    return { firstname = i.firstname or '', lastname = i.name or '', age = i.age, phone = i.phone or '', registration = i.registration or '' }
end)

-- job = vRP-gruppen med gtype "job"; bande = gtype "gang"
exports('sdp_job', function(src)
    local u = U(src)
    return u and u:getGroupByType('job') or nil
end)
exports('sdp_gang', function(src)
    local u = U(src)
    return u and u:getGroupByType('gang') or nil
end)
exports('sdp_hasGroup', function(src, name)
    local u = U(src)
    return u ~= nil and type(name) == 'string' and u:hasGroup(name)
end)
exports('sdp_groupLabel', function(name)
    if type(name) ~= 'string' or not groupCfg(name) then return nil end
    return title(name)
end)
exports('sdp_isJob', function(name)
    local c = type(name) == 'string' and groupCfg(name)
    return c ~= nil and c ~= false and c.gtype == 'job'
end)
-- "chef" i et job: ejer, eller en gruppe der hedder <job>_leder / <job>_chef (fx ballas_leder)
exports('sdp_isBoss', function(src, name)
    local u = U(src)
    if not u or type(name) ~= 'string' then return false end
    if u:hasGroup('superadmin') then return true end
    return u:hasGroup(name .. '_leder') or u:hasGroup(name .. '_chef')
end)
exports('sdp_setJob', function(src, name)
    local u = U(src)
    local c = type(name) == 'string' and groupCfg(name)
    if not u or not c or c.gtype ~= 'job' then return false end
    u:addGroup(name)
    return true
end)
exports('sdp_leaveJob', function(src, name)
    local u = U(src)
    if not u or type(name) ~= 'string' or not u:hasGroup(name) then return false end
    u:removeGroup(name)
    if groupCfg('citizen') then u:addGroup('citizen') end
    return true
end)
exports('sdp_groupSources', function(name)
    local out = {}
    if type(name) ~= 'string' then return out end
    for _, u in pairs(vRP.users) do
        if u:isReady() and u:hasGroup(name) then out[#out + 1] = u.source end
    end
    return out
end)

-- penge: "cash" = kontanter (wallet), "bank" = banken
local function acct(t) return (t == 'bank') and 'bank' or ((t == 'cash' or t == 'money') and 'cash' or nil) end
exports('sdp_money', function(src, t)
    local u, a = U(src), acct(t)
    if not u or not a then return 0 end
    return a == 'bank' and u:getBank() or u:getWallet()
end)
exports('sdp_addMoney', function(src, t, n)
    local u, a = U(src), acct(t)
    n = math.floor(tonumber(n) or 0)
    if not u or not a or n <= 0 then return false end
    if a == 'bank' then u:giveBank(n) else u:giveWallet(n) end
    return true
end)
exports('sdp_removeMoney', function(src, t, n)
    local u, a = U(src), acct(t)
    n = math.floor(tonumber(n) or 0)
    if not u or not a or n <= 0 then return false end
    if a == 'bank' then
        local b = u:getBank()
        if b < n then return false end
        u:setBank(b - n)
        return true
    end
    return u:tryPayment(n) == true
end)

-- ting i F2 (vRP's inventar)
local function known(item) return type(item) == 'string' and item ~= '' and vRP.EXT.Inventory:computeItem(item) ~= nil end
exports('sdp_itemCount', function(src, item)
    local u = U(src)
    if not u or not known(item) then return 0 end
    return u:getItemAmount(item) or 0
end)
exports('sdp_addItem', function(src, item, n)
    local u = U(src)
    n = math.floor(tonumber(n) or 1)
    if not u or not known(item) or n <= 0 then return false end
    return u:tryGiveItem(item, n, false, true) == true
end)
exports('sdp_removeItem', function(src, item, n)
    local u = U(src)
    n = math.floor(tonumber(n) or 1)
    if not u or not known(item) or n <= 0 then return false end
    return u:tryTakeItem(item, n, false, true) == true
end)
exports('sdp_canCarry', function(src, item, n)
    local u = U(src)
    n = math.floor(tonumber(n) or 1)
    if not u or not known(item) then return false end
    return u:tryGiveItem(item, n, true, true) == true
end)
exports('sdp_itemLabel', function(item)
    if not known(item) then return nil end
    local c = vRP.EXT.Inventory:computeItem(item)
    local n = c and c.name
    return type(n) == 'string' and (n:gsub('<[^>]->', '')) or nil
end)

-- livscyklus: sig til sd-phone, når en karakter er klar, skifter job eller logger af
local function loaded(user)
    if not user or not user.source then return end
    SetTimeout(1500, function()
        if not user:isReady() then return end
        TriggerEvent('sd-phone:vrp:loaded', user.source)
        TriggerClientEvent('sd-phone:vrp:job', user.source, user:getGroupByType('job'))
        TriggerClientEvent('sd-phone:client:rehydrate', user.source)
    end)
end

local Ext = class('RprSdPhone', vRP.Extension)
Ext.event = {}
function Ext.event:characterLoad(user) loaded(user) end
function Ext.event:playerSpawn(user, first) if first then loaded(user) end end
function Ext.event:characterUnload(user) TriggerEvent('sd-phone:vrp:unload', user.source) end
function Ext.event:playerLeave(user) TriggerEvent('sd-phone:vrp:unload', user.source) end
function Ext.event:playerJoinGroup(user, name, gtype)
    if gtype == 'job' or gtype == 'gang' then
        TriggerClientEvent('sd-phone:vrp:job', user.source, user:getGroupByType('job'))
        TriggerEvent('sd-phone:vrp:groups', user.source)
    end
end
function Ext.event:playerLeaveGroup(user, name, gtype)
    if gtype == 'job' or gtype == 'gang' then
        TriggerClientEvent('sd-phone:vrp:job', user.source, user:getGroupByType('job'))
        TriggerEvent('sd-phone:vrp:groups', user.source)
    end
end
vRP:registerExtension(Ext)

-- efter en genstart af rpr_sdphone: sig til for alle, der allerede er inde
SetTimeout(3000, function() for _, u in pairs(vRP.users) do if u:isReady() then loaded(u) end end end)
print('[rpr_sdphone] vRP-bro til sd-phone klar')
