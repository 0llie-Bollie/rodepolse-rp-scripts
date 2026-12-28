-- Kører inde i vRP. /carry bærer den nærmeste spiller, /loot tager kontanter og ting fra en, der er
-- bevidstløs eller i håndjern. Alt tjekkes på serveren: afstand, tilstand og plads i inventaret.
local RANGE = 2.5

local function notify(src, msg) vRP.EXT.Base.remote._notify(src, msg) end
local function log(msg) TriggerEvent('rpr_log', 'staff', msg) print('[rpr_interact] ' .. msg) end
local function rpName(u)
    local i = u and u.identity
    if i and i.firstname then return (i.firstname .. ' ' .. (i.name or '')):gsub('%s+$', '') end
    return 'Ukendt'
end
local function posOf(src)
    local ped = GetPlayerPed(src)
    if ped and ped ~= 0 then
        local c = GetEntityCoords(ped)
        if c.x ~= 0 or c.y ~= 0 then return c end
    end
end
local function nearest(user)
    local me = posOf(user.source)
    if not me then return end
    local best, bd
    for _, u in pairs(vRP.users) do
        if u ~= user and u:isReady() then
            local p = posOf(u.source)
            if p then
                local d = #(p - me)
                if d <= RANGE and (not bd or d < bd) then best, bd = u, d end
            end
        end
    end
    return best
end
local function helpless(u)
    local coma = vRP.EXT.Survival and vRP.EXT.Survival.remote.isInComa(u.source)
    local cuffed = vRP.EXT.Police and vRP.EXT.Police.remote.isHandcuffed(u.source)
    return coma or cuffed
end

local rate = {}
local function tooFast(user, ms)
    local now = GetGameTimer()
    if rate[user.id] and now - rate[user.id] < (ms or 1500) then return true end
    rate[user.id] = now
end

-- ===== /carry =====
local carrying, carriedBy = {}, {} -- carrier uid -> target uid, target uid -> carrier uid

local function stopCarry(cuid)
    local tuid = carrying[cuid]
    if not tuid then return end
    carrying[cuid], carriedBy[tuid] = nil, nil
    local c, t = vRP.users[cuid], vRP.users[tuid]
    if c then TriggerClientEvent('rpr_interact:carryStop', c.source) end
    if t then TriggerClientEvent('rpr_interact:carryStop', t.source) end
end

local function cmd_carry(src)
    local user = vRP.users_by_source[src]
    if not user or not user:isReady() then return end
    async(function()
        if tooFast(user) then return end
        if carrying[user.id] then stopCarry(user.id) return end
        if carriedBy[user.id] then
            -- den der bliver båret kan selv hoppe af, hvis de ikke er bevidstløse eller i håndjern
            if helpless(user) then notify(src, 'Du kan ikke komme ned selv.') return end
            stopCarry(carriedBy[user.id]) return
        end
        local target = nearest(user)
        if not target then notify(src, 'Der er ingen tæt nok på.') return end
        if carrying[target.id] or carriedBy[target.id] then notify(src, 'Den person er optaget.') return end
        if not helpless(target) then
            notify(src, 'Spørger ' .. rpName(target) .. '...')
            if not target:request(rpName(user) .. ' vil bære dig. Er det ok?', 15) then notify(src, 'Personen sagde nej.') return end
            if not nearest(user) or #(posOf(user.source) - posOf(target.source)) > RANGE + 1 then return end
        end
        carrying[user.id], carriedBy[target.id] = target.id, user.id
        TriggerClientEvent('rpr_interact:carry', user.source)
        TriggerClientEvent('rpr_interact:carried', target.source, user.source)
        notify(src, 'Du bærer ' .. rpName(target) .. '. Skriv /carry igen for at sætte ned.')
    end)
end
RegisterCommand('carry', cmd_carry, false)
RegisterCommand('baer', cmd_carry, false)
RegisterCommand('bær', cmd_carry, false)

-- ===== /loot =====
local function cmd_loot(src)
    local user = vRP.users_by_source[src]
    if not user or not user:isReady() then return end
    async(function()
        if tooFast(user, 3000) then return end
        if helpless(user) then return end
        local target = nearest(user)
        if not target then notify(src, 'Der er ingen tæt nok på.') return end
        if not helpless(target) then notify(src, 'Du kan kun loote en, der er bevidstløs eller i håndjern.') return end
        vRP.EXT.Base.remote._playAnim(user.source, false, { task = 'PROP_HUMAN_BUM_BIN' }, false)
        Wait(3000)
        vRP.EXT.Base.remote._stopAnim(user.source, false)
        if not nearest(user) or #(posOf(user.source) - posOf(target.source)) > RANGE + 0.5 then notify(src, 'Du gik for langt væk.') return end
        local cash = target:getWallet()
        if cash > 0 and target:tryPayment(cash) then user:giveWallet(cash) end
        local got, left = 0, 0
        for fullid, amount in pairs(target:getInventory()) do
            if amount > 0 then
                local n = amount
                while n > 0 and not user:tryGiveItem(fullid, n, true) do n = n - 1 end
                if n > 0 and target:tryTakeItem(fullid, n, nil, true) then
                    user:tryGiveItem(fullid, n, false, true)
                    got = got + n
                end
                left = left + (amount - n)
            end
        end
        notify(src, ('Du tog %d kr. og %d ting.'):format(cash, got) .. (left > 0 and (' %d ting var der ikke plads til.'):format(left) or ''))
        notify(target.source, 'Nogen har tømt dine lommer.')
        log(('#%d %s lootede #%d %s: %d kr., %d ting'):format(user.id, rpName(user), target.id, rpName(target), cash, got))
    end)
end
RegisterCommand('loot', cmd_loot, false)

local Ext = class('RprInteract', vRP.Extension)
Ext.event = {}
function Ext.event:playerLeave(user)
    rate[user.id] = nil
    if carrying[user.id] then stopCarry(user.id) end
    if carriedBy[user.id] then stopCarry(carriedBy[user.id]) end
end
function Ext.event:playerDeath(user)
    if carrying[user.id] then stopCarry(user.id) end
end
vRP:registerExtension(Ext)