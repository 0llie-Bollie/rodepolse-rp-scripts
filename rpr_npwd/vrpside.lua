-- Kører inde i vRP (indlæst af boot.lua via loadScript).
-- Melder hver karakter ind i NPWD med karakter-id, vRP-telefonnummer og RP-navn.
-- NPWD's config.json peger på vrp_character_identities (character_id / phone), så numre kan slås op,
-- også for spillere der er offline. Ingen konto-id'er, licenser eller rigtige navne sendes til telefonen.

local loaded = {} -- source -> character id

local function npwdRunning() return GetResourceState('npwd') == 'started' end

local function unload(src)
    if loaded[src] and npwdRunning() then pcall(function() exports.npwd:unloadPlayer(src) end) end
    loaded[src] = nil
end

local function loadPhone(user)
    if not user or not user.cid or not user.identity then return end
    if not npwdRunning() then return end
    local src = user.source
    if loaded[src] == user.cid then return end
    if loaded[src] then unload(src) end
    local idt = user.identity
    local ok, err = pcall(function()
        exports.npwd:newPlayer({
            source = src,
            identifier = tostring(user.cid),
            phoneNumber = tostring(idt.phone or ''),
            firstname = tostring(idt.firstname or ''),
            lastname = tostring(idt.name or ''),
        })
    end)
    if ok then loaded[src] = user.cid else print(('[rpr_npwd] kunne ikke indlæse telefon for bruger #%d: %s'):format(user.id, tostring(err))) end
end

local Ext = class('RprNpwd', vRP.Extension)
Ext.event = {}
-- karakteren er indlæst (ved join og ved skift i rpr_chars). Vent lidt, så vRP's identitet er klar.
-- ved join: vent til spilleren er spawnet (playerSpawn), ellers når klienten ikke at høre NPWD's besked
function Ext.event:characterLoad(user)
    if (user.spawns or 0) > 0 then SetTimeout(1500, function() loadPhone(user) end) end
end
function Ext.event:characterUnload(user) unload(user.source) end
function Ext.event:characterIdentityUpdate(user)
    -- nyt navn (fx ny karakter i rpr_chars): meld karakteren ind igen med det nye navn
    if loaded[user.source] == user.cid then unload(user.source) end
    if (user.spawns or 0) > 0 then SetTimeout(500, function() loadPhone(user) end) end
end
function Ext.event:playerSpawn(user, first_spawn) if first_spawn then SetTimeout(1000, function() loadPhone(user) end) end end
function Ext.event:playerLeave(user) unload(user.source) end
vRP:registerExtension(Ext)

-- hvis npwd (gen)startes mens folk er online
AddEventHandler('onResourceStart', function(res)
    if res ~= 'npwd' then return end
    loaded = {}
    SetTimeout(2000, function()
        for _, user in pairs(vRP.users) do if user:isReady() then loadPhone(user) end end
    end)
end)

-- hvis broen selv genstartes
SetTimeout(3000, function()
    for _, user in pairs(vRP.users) do if user:isReady() then loadPhone(user) end end
end)
