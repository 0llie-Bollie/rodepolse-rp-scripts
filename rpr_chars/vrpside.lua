-- Kører inde i vRP (indlæst af boot.lua via loadScript). Karaktervælger: 3 pladser, navn, alder og højde.
-- Bruger vRP's egne karakterer (vrp_characters) og identiteter (vrp_character_identities). Højden gemmes som
-- karakterdata "rpr:height". Alt tjekkes her på serveren, klienten sender kun valg.
local Config = load(LoadResourceFile('rpr_chars', 'config.lua'), '@rpr_chars/config.lua', 't', {})()

local function notify(src, msg) vRP.EXT.Base.remote._notify(src, msg) end
-- net-events køres i vRP's async, fordi databasekald (getCharacters, useCharacter) venter på svar
local function net(name, fn)
    RegisterNetEvent(name, function(...)
        local src, args = source, table.pack(...)
        async(function() fn(src, table.unpack(args, 1, args.n)) end)
    end)
end
local lastSwitch = {} -- user_id -> os.time()
local busy = {}       -- user_id -> true mens et skift er i gang

local function heightOf(cid)
    local h = tonumber(vRP:getCData(cid, 'rpr:height'))
    return h
end

-- vRP laver selv en tilfældig karakter første gang man joiner. Den har ingen rpr:height (ikke lavet i vælgeren).
-- Den vises som en tom plads, og "Ny karakter" genbruger den i stedet for at lave en til.
local function isFresh(user, cid) return cid == user.cid and heightOf(cid) == nil end

-- fuldt liv, mad og drikke (ny karakter må ikke starte i koma)
local function heal(user)
    for _, ms in ipairs({ 1500, 4000, 8000 }) do
        SetTimeout(ms, function()
            if not vRP.users_by_source[user.source] then return end
            if user.cdata and user.cdata.state then user.cdata.state.health = 200 end
            vRP.EXT.PlayerState.remote._setHealth(user.source, 200)
            pcall(function() user:setVital('food', 1.0) end)
            pcall(function() user:setVital('water', 1.0) end)
            TriggerClientEvent('rpr_chars:healed', user.source)
        end)
    end
end

local function realCount(user)
    local n = 0
    for _, cid in ipairs(user:getCharacters()) do if not isFresh(user, cid) then n = n + 1 end end
    return n
end

local function charList(user)
    local out = {}
    for _, cid in ipairs(user:getCharacters()) do
      if not isFresh(user, cid) then
        local idt = vRP.EXT.Identity:getIdentity(cid) or {}
        out[#out + 1] = {
            cid = cid,
            firstname = idt.firstname or '?',
            name = idt.name or '',
            age = tonumber(idt.age) or 0,
            height = heightOf(cid),
            phone = idt.phone,
            current = (cid == user.cid),
        }
      end
    end
    table.sort(out, function(a, b) return a.cid < b.cid end)
    return out
end

local function openFor(user, first)
    TriggerClientEvent('rpr_chars:open', user.source, charList(user), Config.Slots, first == true)
end

local function owns(user, cid)
    for _, c in ipairs(user:getCharacters()) do if c == cid then return true end end
    return false
end

-- navne: bogstaver (også æ, ø, å, é, ü, ö, ä), mellemrum, bindestreg og apostrof
local EXTRA = { 'æ', 'ø', 'å', 'Æ', 'Ø', 'Å', 'é', 'É', 'ü', 'Ü', 'ö', 'Ö', 'ä', 'Ä' }
local function cleanName(s)
    s = tostring(s or ''):gsub('^%s+', ''):gsub('%s+$', ''):gsub('%s+', ' ')
    local len = utf8.len(s)
    if not len or len < Config.NameMin or len > Config.NameMax then return nil end
    local rest = s
    for _, ch in ipairs(EXTRA) do rest = rest:gsub(ch, '') end
    rest = rest:gsub("[%a %-']", '')
    if rest ~= '' then return nil end
    -- første bogstav stort (kun ASCII; æøå skrives som spilleren skriver dem)
    return (s:gsub('^%l', string.upper))
end

local function switchTo(user, cid)
    busy[user.id] = true
    local ok, err = user:useCharacter(cid, true) -- true = uden vRP's egen ventetid (vi har vores egen)
    busy[user.id] = nil
    if not ok then return false, err end
    lastSwitch[user.id] = os.time()
    vRP.EXT.Base.remote._triggerRespawn(user.source) -- spawner med den valgte karakters position, tøj og våben
    return true
end

-- vælg en eksisterende karakter
net('rpr_chars:select', function(src, cid)
    local user = vRP.users_by_source[src]
    cid = tonumber(cid)
    if not user or not cid or busy[user.id] then return end
    if not owns(user, cid) then return end
    if cid == user.cid then
        TriggerClientEvent('rpr_chars:close', src, false, user.cid)
        return
    end
    local ok = switchTo(user, cid)
    if ok then
        TriggerClientEvent('rpr_chars:close', src, true, user.cid)
        notify(src, ('Velkommen tilbage, ~g~%s %s~w~.'):format(user.identity.firstname, user.identity.name))
    else
        TriggerClientEvent('rpr_chars:error', src, 'Karakteren kunne ikke indlæses. Prøv igen om lidt.')
    end
end)

-- opret ny karakter
net('rpr_chars:create', function(src, data)
    local user = vRP.users_by_source[src]
    if not user or busy[user.id] or type(data) ~= 'table' then return end
    local first, last = cleanName(data.firstname), cleanName(data.name)
    local age, height = math.floor(tonumber(data.age) or 0), math.floor(tonumber(data.height) or 0)
    local err
    if not first then err = ('Fornavnet skal være %d–%d bogstaver.'):format(Config.NameMin, Config.NameMax)
    elseif not last then err = ('Efternavnet skal være %d–%d bogstaver.'):format(Config.NameMin, Config.NameMax)
    elseif age < Config.MinAge or age > Config.MaxAge then err = ('Alderen skal være %d–%d år.'):format(Config.MinAge, Config.MaxAge)
    elseif height < Config.MinHeight or height > Config.MaxHeight then err = ('Højden skal være %d–%d cm.'):format(Config.MinHeight, Config.MaxHeight)
    elseif realCount(user) >= Config.Slots then err = ('Du har allerede %d karakterer.'):format(Config.Slots) end
    if err then TriggerClientEvent('rpr_chars:error', src, err) return end

    local cid, reused
    if isFresh(user, user.cid) then
        cid, reused = user.cid, true -- genbrug vRP's automatiske karakter (ingen respawn, så ingen sort skærm)
    else
        cid = user:createCharacter()
        if not cid then TriggerClientEvent('rpr_chars:error', src, 'Karakteren kunne ikke oprettes.') return end
        local ok = switchTo(user, cid)
        if not ok then TriggerClientEvent('rpr_chars:error', src, 'Karakteren blev oprettet, men kunne ikke indlæses. Prøv at vælge den.') return end
    end

    -- vRP har lige lavet en tilfældig identitet med registrering og telefonnummer. Skriv navn og alder ind.
    user.identity.firstname, user.identity.name, user.identity.age = first, last, age
    vRP:execute('vRP/update_character_identity', {
        character_id = cid, firstname = first, name = last, age = age,
        registration = user.identity.registration, phone = user.identity.phone,
    })
    vRP:setCData(cid, 'rpr:height', tostring(height))
    vRP:triggerEvent('characterIdentityUpdate', user)
    TriggerClientEvent('rpr_chars:close', src, not reused, user.cid)
    heal(user)
    notify(src, ('Velkommen til byen, ~g~%s %s~w~! Skriv ~y~/tøj~w~ for at klæde dig på.'):format(first, last))
    print(('[rpr_chars] bruger #%d oprettede karakter %d'):format(user.id, cid))
end)

-- slet en karakter (ikke den man spiller som lige nu)
net('rpr_chars:delete', function(src, cid)
    local user = vRP.users_by_source[src]
    cid = tonumber(cid)
    if not user or not cid or busy[user.id] then return end
    if cid == user.cid then TriggerClientEvent('rpr_chars:error', src, 'Du kan ikke slette den karakter, du spiller som lige nu.') return end
    if not owns(user, cid) then return end
    if user:deleteCharacter(cid) then
        print(('[rpr_chars] bruger #%d slettede karakter %d'):format(user.id, cid))
        openFor(user, false)
    else
        TriggerClientEvent('rpr_chars:error', src, 'Karakteren kunne ikke slettes.')
    end
end)

-- åbn vælgeren igen i spillet
local function cmdKarakter(src)
    local user = vRP.users_by_source[src]
    if not user or not user:isReady() then return end
    local left = Config.Cooldown - (os.time() - (lastSwitch[user.id] or 0))
    if left > 0 then notify(src, ('Vent %d sek. før du skifter karakter igen.'):format(left)) return end
    async(function() openFor(user, false) end)
end
RegisterCommand('karakter', cmdKarakter, false)
RegisterCommand('karakterer', cmdKarakter, false)

-- højden til andre scripts (fx /dokumenter): exports kan ikke bruges inde fra vRP, så brug et event
AddEventHandler('rpr_chars:getHeight', function(cid, cb) if type(cb) == 'function' then cb(heightOf(tonumber(cid) or 0)) end end)

local Ext = class('RprChars', vRP.Extension)
Ext.event = {}
function Ext.event:playerSpawn(user, first_spawn)
    if first_spawn then SetTimeout(500, function() async(function() if vRP.users_by_source[user.source] then openFor(user, true) end end) end) end
end
function Ext.event:playerStateLoaded(user)
    local c=user.cdata.state and user.cdata.state.customization or {}
    TriggerClientEvent('rpr_chars:stateReady',user.source,user.cid,c.modelhash or c.model)
end
function Ext.event:playerLeave(user) lastSwitch[user.id], busy[user.id] = nil, nil end
vRP:registerExtension(Ext)
