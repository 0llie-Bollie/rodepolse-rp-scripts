-- Kører inde i vRP (indlæst af boot.lua via loadScript). Inventar oven på vRP's eget inventar, i ox_inventory's stil:
-- venstre = dit inventar (fast 30 kg), højre = jorden / handskerum / bagagerum / lager / butik / crafting.
-- Alt tjekkes her på serveren: vægt, antal, afstand og rettigheder. Klienten sender kun ønsker.
local Config = load(LoadResourceFile('rpr_inventory', 'config.lua'), '@rpr_inventory/config.lua', 't', {})()
local INV = vRP.EXT.Inventory

local function notify(src, msg) vRP.EXT.Base.remote._notify(src, msg) end

-- ===== hjælpere =====
local function plain(s)
    s = tostring(s or '')
    s = s:gsub('<br%s*/?>', ' '):gsub('<[^>]->', ''):gsub('&amp;', '&'):gsub('&lt;', '<'):gsub('&gt;', '>'):gsub('&quot;', '"'):gsub('&#39;', "'")
    return (s:gsub('%s+', ' '):gsub('^%s+', ''):gsub('%s+$', ''))
end

local function posOf(src)
    local ped = GetPlayerPed(src)
    if ped and ped ~= 0 then
        local c = GetEntityCoords(ped)
        if c.x ~= 0 or c.y ~= 0 then return c end
    end
    local x, y, z = vRP.EXT.Base.remote.getPosition(src)
    if x then return vector3(x, y, z) end
end

local function isOwner(user) return user:hasGroup('superadmin') end
local function allowedGroup(user, g)
    if isOwner(user) then return true end
    if not g or g == '' then return true end
    if g:find('%.') then return user:hasPermission(g) end
    return user:hasGroup(g)
end

-- usynlig vRP-menu: bruges til vRP's egne "brug"-handlinger (spis, drik, udstyr, åbn æske ...)
local function ghostMenu(user, name, data)
    local m = { user = user, name = name, data = data or {}, title = '', options = {}, css = {}, closed = false }
    function m:addOption(title, action, description, value, index)
        local opt = { title, action, description, value or #self.options + 1 }
        if index then table.insert(self.options, index, opt) else table.insert(self.options, opt) end
    end
    function m:listen() end
    function m:triggerEvent() end
    function m:updateOption() end
    vRP.EXT.GUI:buildMenu(m)
    return m
end

local function describe(fullid, amount)
    local citem = INV:computeItem(fullid)
    if not citem then return nil end
    return { id = fullid, base = fullid:match('^[^|]+'), amount = amount,
        name = plain(citem.name), desc = plain(citem.description), weight = tonumber(citem.weight) or 0 }
end

-- ===== serienumre på våben =====
-- "wbody|WEAPON_X" uden nummer bliver altid til ét "wbody|WEAPON_X|RP123456" pr. våben, uanset hvem der giver det
-- (butik, våbenhandler, F9, vRP's "læg våben væk", beslaglæggelse). vRP's egne våben-funktioner bruger kun del 2,
-- så våbnet virker som før. Tages et nummereret våben i hånden og lægges væk igen, får det samme nummer tilbage.
local equipped = {} -- cid -> { WEAPON_X = { serial, ... } }
local function snKey(sn) return 'rpr_sn:' .. sn end
local function newSerial(user, weapon)
    local sn
    repeat sn = Config.SerialPrefix .. tostring(math.random(100000, 999999)) until not GetResourceKvpString(snKey(sn))
    SetResourceKvp(snKey(sn), json.encode({ w = weapon, cid = user.cid, t = os.time() }))
    return sn
end
local function takeEquipped(user, weapon)
    local e = user.cid and equipped[user.cid] and equipped[user.cid][weapon]
    if e and #e > 0 then return table.remove(e) end
end
local function serialInfo(sn)
    local s = sn and GetResourceKvpString(snKey(sn))
    if s then local ok, t = pcall(json.decode, s) if ok then return t end end
end
exports('rprSerialInfo', serialInfo)

local function plainWeapon(fullid) return type(fullid) == 'string' and fullid:match('^wbody|([^|]+)$') end

local function wrapUser(user)
    user.getInventoryMaxWeight = function() return Config.MaxWeight end
    if user.__rprinv then return end
    user.__rprinv = true
    local give, take, amountOf = user.tryGiveItem, user.tryTakeItem, user.getItemAmount
    user.tryGiveItem = function(self, fullid, n, dry, no_notify)
        local w = plainWeapon(fullid)
        n = math.floor(tonumber(n) or 0)
        if not w or dry or n < 1 or not self.cid then return give(self, fullid, n, dry, no_notify) end
        if not give(self, fullid, n, true, true) then return false end
        for _ = 1, n do
            local sn = takeEquipped(self, w) or newSerial(self, w)
            give(self, 'wbody|' .. w .. '|' .. sn, 1, false, no_notify)
        end
        return true
    end
    -- "tag 1 pistol" uden nummer tager et af dine nummererede
    local function numbered(self, w)
        local list = {}
        for fullid, a in pairs(self:getInventory()) do
            if a > 0 and fullid:match('^wbody|' .. w:gsub('%p', '%%%0') .. '|') then list[#list + 1] = fullid end
        end
        table.sort(list)
        return list
    end
    user.getItemAmount = function(self, fullid)
        local w = plainWeapon(fullid)
        local a = amountOf(self, fullid)
        if w then for _, id in ipairs(numbered(self, w)) do a = a + amountOf(self, id) end end
        return a
    end
    user.tryTakeItem = function(self, fullid, n, dry, no_notify)
        local w = plainWeapon(fullid)
        n = math.floor(tonumber(n) or 0)
        if not w or amountOf(self, fullid) >= n then return take(self, fullid, n, dry, no_notify) end
        if self:getItemAmount(fullid) < n then return false end
        if dry then return true end
        local left = n
        local direct = math.min(left, amountOf(self, fullid))
        if direct > 0 then take(self, fullid, direct, false, no_notify) left = left - direct end
        for _, id in ipairs(numbered(self, w)) do
            if left <= 0 then break end
            local c = math.min(left, amountOf(self, id))
            take(self, id, c, false, no_notify)
            left = left - c
        end
        return true
    end
end
-- gamle våben uden nummer i inventaret får et nummer
local function migrateWeapons(user)
    if not user.cid then return end
    local inv = user:getInventory()
    local todo = {}
    for fullid, a in pairs(inv) do local w = plainWeapon(fullid) if w and a > 0 then todo[#todo + 1] = { fullid, w, a } end end
    for _, t in ipairs(todo) do
        inv[t[1]] = nil
        for _ = 1, t[3] do inv['wbody|' .. t[2] .. '|' .. newSerial(user, t[2])] = 1 end
    end
end
for _, user in pairs(vRP.users) do wrapUser(user) end

-- ===== jorden: bunker =====
local piles, nextPile = {}, 1 -- id -> { pos = vector3, items = { fullid = amount }, t = os.time() }
local PILE_RADIUS, PILE_JOIN = 2.5, 1.5

local function pileWeight(p) return INV:computeItemsWeight(p.items) end
local function pileEmpty(p) return next(p.items) == nil end

local function nearestPile(pos, r)
    local best, bd
    for id, p in pairs(piles) do
        local d = #(p.pos - pos)
        if d <= (r or PILE_RADIUS) and (not bd or d < bd) then best, bd = id, d end
    end
    return best
end

local function broadcastPiles()
    local out = {}
    for id, p in pairs(piles) do out[#out + 1] = { id = id, x = p.pos.x, y = p.pos.y, z = p.pos.z } end
    TriggerClientEvent('rpr_inventory:piles', -1, out)
end

local function groundFor(pos)
    local id = pos and nearestPile(pos)
    local list, w = {}, 0
    if id then
        for fullid, amount in pairs(piles[id].items) do
            local it = describe(fullid, amount)
            if it then list[#list + 1] = it end
        end
        w = pileWeight(piles[id])
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    return { items = list, weight = w, max = Config.GroundMax, title = 'Jorden', kind = 'ground' }
end

-- ===== lagerskabe og arbejdsborde (sat af ejeren, gemt på serveren) =====
local function loadList(key)
    local s = GetResourceKvpString(key)
    if s then local ok, t = pcall(json.decode, s) if ok and type(t) == 'table' then return t end end
    return {}
end
local stashes = loadList('rpr_stashes') -- id -> { label, x, y, z, group, max }
local benches = loadList('rpr_benches') -- id -> { label, x, y, z, group }
local function saveLists() SetResourceKvp('rpr_stashes', json.encode(stashes)) SetResourceKvp('rpr_benches', json.encode(benches)) end

local function sendSpots(user)
    local s, b = {}, {}
    for id, p in pairs(stashes) do s[#s + 1] = { id = id, label = p.label, x = p.x, y = p.y, z = p.z, ok = allowedGroup(user, p.group) } end
    for id, p in pairs(benches) do b[#b + 1] = { id = id, label = p.label, x = p.x, y = p.y, z = p.z, ok = allowedGroup(user, p.group) } end
    TriggerClientEvent('rpr_inventory:spots', user.source, s, b)
end
local function sendSpotsAll() for _, u in pairs(vRP.users) do if u:isReady() then sendSpots(u) end end end

-- ===== hvad står spilleren ved (højre side) =====
local ctx = {} -- user.id -> { kind = 'glove'|'trunk'|'stash'|'shop'|'craft', ... }
local hashModel
local function modelOf(ent)
    if not hashModel then
        hashModel = {}
        for _, gt in pairs(vRP.EXT.Garage.cfg.garage_types or {}) do
            for model in pairs(gt) do if model ~= '_config' then hashModel[GetHashKey(model)] = model end end
        end
    end
    local h = GetEntityModel(ent)
    return hashModel[h] or tostring(h)
end
local function vehOf(net)
    local ent = tonumber(net) and NetworkGetEntityFromNetworkId(tonumber(net))
    if ent and ent ~= 0 and DoesEntityExist(ent) and GetEntityType(ent) == 2 then return ent end
end
local function near(user, p, r)
    local c = posOf(user.source)
    return c and p and #(c - vector3(p.x, p.y, p.z)) <= r
end
local function stillValid(user, c)
    if c.kind == 'stash' then local s = stashes[c.id] return s ~= nil and near(user, s, Config.StashDistance + 2.0) and allowedGroup(user, s.group) end
    if c.kind == 'craft' then local b = benches[c.id] return b ~= nil and near(user, b, 4.0) and allowedGroup(user, b.group) end
    if c.kind == 'shop' then return near(user, c.pos, 6.0) end
    local ent = vehOf(c.net)
    if not ent then return false end
    local ped = GetPlayerPed(user.source)
    if c.kind == 'glove' then return GetVehiclePedIsIn(ped, false) == ent end
    return #(GetEntityCoords(ent) - GetEntityCoords(ped)) <= 7.0
end
local function resolveCtx(user, want)
    ctx[user.id] = nil
    if type(want) ~= 'table' then return end
    if want.kind == 'stash' or want.kind == 'craft' then
        local list = want.kind == 'stash' and stashes or benches
        local p = list[tostring(want.id)]
        if not p then return end
        if not allowedGroup(user, p.group) then notify(user.source, 'Det må du ikke åbne.') return end
        local c = { kind = want.kind, id = tostring(want.id), title = p.label }
        if not stillValid(user, c) then return end
        if c.kind == 'stash' then c.chest = 'rpr_stash:' .. c.id c.max = p.max or Config.StashDefaultMax end
        ctx[user.id] = c
        return
    end
    if want.kind ~= 'glove' and want.kind ~= 'trunk' then return end
    local c = { kind = want.kind, net = tonumber(want.net) }
    local ent = vehOf(c.net)
    if not ent or not stillValid(user, c) then return end
    if c.kind == 'trunk' and GetVehicleDoorLockStatus(ent) >= 2 then notify(user.source, 'Bilen er låst.') return end
    local plate = (GetVehicleNumberPlateText(ent) or ''):gsub('^%s+', ''):gsub('%s+$', '')
    local owner
    if plate:sub(1, 2) == 'P ' then owner = vRP.EXT.Identity:getByRegistration(plate:sub(3)) end
    local model = modelOf(ent)
    local key = owner and (owner .. '_' .. model) or ('plate_' .. plate:gsub('[^%w]', ''))
    if c.kind == 'trunk' then
        c.chest = 'vehtrunk:' .. key -- samme id som vRP's eget bagagerum
        local G = vRP.EXT.Garage.cfg
        c.max = (G.vehicle_chest_weights and G.vehicle_chest_weights[model]) or G.default_vehicle_chest_weight or 50
        c.title = 'Bagagerum'
    else
        c.chest = 'vehglove:' .. key
        c.max = Config.GloveMax
        c.title = 'Handskerum'
    end
    ctx[user.id] = c
end
local function activeCtx(user)
    local c = ctx[user.id]
    if c and not stillValid(user, c) then ctx[user.id] = nil return nil end
    return c
end
-- kør fn(chest) på en kiste og gem bagefter. Er kisten åben i vRP's egen menu, venter vi.
local function withChest(user, id, fn)
    if INV.chests[id] then
        if user.source and user.source > 0 then notify(user.source, 'Det er i brug af en anden lige nu.') end
        return
    end
    local chest = INV:loadChest(id)
    local ok, res = pcall(fn, chest)
    INV:unloadChest(id) -- gemmer i databasen
    if not ok then print('[rpr_inventory] fejl i kiste ' .. id .. ': ' .. tostring(res)) end
    return res
end
local function chestView(c)
    return withChest({ source = -1 }, c.chest, function(chest)
        local list = {}
        for fullid, amount in pairs(chest) do
            local it = amount > 0 and describe(fullid, amount)
            if it then list[#list + 1] = it end
        end
        table.sort(list, function(a, b) return a.name < b.name end)
        return { items = list, weight = INV:computeItemsWeight(chest), max = c.max, title = c.title, kind = c.kind }
    end) or { items = {}, weight = 0, max = c.max, title = c.title .. ' (i brug)', kind = c.kind }
end
local function recipeView(user)
    local list = {}
    for i, r in ipairs(Config.Recipes) do
        local it = describe(r.item, r.amount or 1)
        if it then
            it.id = 'recipe:' .. i
            it.time = r.time
            it.ingredients = {}
            it.can = true
            for gid, n in pairs(r.ingredients or {}) do
                local g = describe(gid, n)
                local have = user:getItemAmount(gid)
                it.ingredients[#it.ingredients + 1] = { id = gid, name = g and g.name or gid, amount = n, have = have }
                if have < n then it.can = false end
            end
            list[#list + 1] = it
        end
    end
    return list
end
local function rightSide(user)
    local c = activeCtx(user)
    if not c then return groundFor(posOf(user.source)) end
    if c.kind == 'shop' then return { items = c.items, weight = 0, max = 0, title = c.title, kind = 'shop' } end
    if c.kind == 'craft' then return { items = recipeView(user), weight = 0, max = 0, title = c.title, kind = 'craft' } end
    return chestView(c)
end

local function sendInventory(user, force)
    migrateWeapons(user)
    local items = {}
    for fullid, amount in pairs(user:getInventory()) do
        if amount > 0 then
            local it = describe(fullid, amount)
            if it then items[#items + 1] = it end
        end
    end
    table.sort(items, function(a, b) return a.name < b.name end)
    TriggerClientEvent('rpr_inventory:data', user.source, {
        items = items, weight = user:getInventoryWeight(), max = user:getInventoryMaxWeight(),
        name = user.identity and (user.identity.firstname .. ' ' .. user.identity.name) or '',
        ground = rightSide(user), force = force == true,
    })
end

-- bunker forsvinder efter et stykke tid
CreateThread(function()
    while true do
        Wait(60000)
        local changed = false
        for id, p in pairs(piles) do
            if pileEmpty(p) or os.time() - p.t > Config.GroundMinutes * 60 then piles[id] = nil changed = true end
        end
        if changed then broadcastPiles() end
    end
end)

-- ===== net-events =====
local function net(name, fn)
    RegisterNetEvent(name, function(...)
        local src, args = source, table.pack(...)
        async(function()
            local user = vRP.users_by_source[src]
            if user and user:isReady() then fn(user, table.unpack(args, 1, args.n)) end
        end)
    end)
end

local rate = {}
local function tooFast(user)
    local now = GetGameTimer()
    if rate[user.id] and now - rate[user.id] < 250 then return true end
    rate[user.id] = now
end

local function cleanAmount(n, have)
    n = math.floor(tonumber(n) or 0)
    if n <= 0 then n = 1 end
    return math.min(n, have)
end

net('rpr_inventory:open', function(user, want)
    if tooFast(user) then return end
    resolveCtx(user, want)
    sendInventory(user)
end)

-- BRUG: vRP's første handling (spis, drik, udstyr, åbn æske). Ammunition lades med antallet fra feltet.
net('rpr_inventory:use', function(user, fullid, amount)
    if tooFast(user) or type(fullid) ~= 'string' then return end
    local have = user:getItemAmount(fullid)
    if have <= 0 then return end
    local citem = INV:computeItem(fullid)
    if not citem then return end
    local args = citem.args or {}
    if args[1] == 'wammo' and not args[3] then
        local n = math.floor(tonumber(amount) or 0)
        if n <= 0 then n = have end
        n = math.min(n, have)
        local weapons = vRP.EXT.PlayerState.remote.getWeapons(user.source) or {}
        if not weapons[args[2]] then
            notify(user.source, 'Tag våbnet i hånden først (BRUG på våbnet).')
        elseif user:tryTakeItem(fullid, n, nil, true) then
            vRP.EXT.PlayerState.remote._giveWeapons(user.source, { [args[2]] = { ammo = n } })
            notify(user.source, ('Ladede %d skud.'):format(n))
        end
    else
        local m = ghostMenu(user, 'inventory.item', { fullid = fullid })
        local o = m.options[1]
        -- husk nummeret, så våbnet får det samme tilbage, når det lægges væk
        if args[1] == 'wbody' and args[3] and user.cid then
            equipped[user.cid] = equipped[user.cid] or {}
            local e = equipped[user.cid][args[2]] or {}
            e[#e + 1] = args[3]
            equipped[user.cid][args[2]] = e
        end
        -- de to sidste valg er vRP's "giv" og "smid": dem har vi egne knapper til
        if o and o[2] and #m.options > 2 then o[2](m, o[4], 0, 1)
        else notify(user.source, 'Den ting kan ikke bruges.') end
    end
    sendInventory(user)
end)

-- GIV: til nærmeste spiller inden for 3 m
net('rpr_inventory:give', function(user, fullid, amount)
    if tooFast(user) or type(fullid) ~= 'string' then return end
    local have = user:getItemAmount(fullid)
    if have <= 0 then return end
    local n = cleanAmount(amount, have)
    local me = posOf(user.source)
    local target, td
    for _, u in pairs(vRP.users) do
        if u ~= user and u:isReady() then
            local p = posOf(u.source)
            if me and p then
                local d = #(p - me)
                if d <= 3.0 and (not td or d < td) then target, td = u, d end
            end
        end
    end
    if not target then notify(user.source, 'Der er ingen spiller tæt nok på.') return end
    if not target:tryGiveItem(fullid, n, true) then notify(user.source, 'Den anden har ikke plads.') return end
    if not user:tryTakeItem(fullid, n, true) then return end
    user:tryTakeItem(fullid, n, nil, true)
    target:tryGiveItem(fullid, n)
    local it = describe(fullid, n)
    notify(user.source, ('Du gav %dx %s.'):format(n, it and it.name or fullid))
    vRP.EXT.Base.remote._playAnim(user.source, true, { { 'mp_common', 'givetake1_a', 1 } }, false)
    vRP.EXT.Base.remote._playAnim(target.source, true, { { 'mp_common', 'givetake2_a', 1 } }, false)
    sendInventory(user)
end)

-- SMID / LÆG I: på jorden, i handskerum, bagagerum eller lager
net('rpr_inventory:drop', function(user, fullid, amount)
    if tooFast(user) or type(fullid) ~= 'string' then return end
    local have = user:getItemAmount(fullid)
    if have <= 0 then return end
    local n = cleanAmount(amount, have)
    local c = activeCtx(user)
    if c and (c.kind == 'shop' or c.kind == 'craft') then return end
    if c then
        local citem = INV:computeItem(fullid)
        if not citem then return end
        withChest(user, c.chest, function(chest)
            local w = INV:computeItemsWeight(chest) + (tonumber(citem.weight) or 0) * n
            if w > c.max then notify(user.source, ('Der er ikke plads i %s (maks. %s kg).'):format(c.title:lower(), c.max)) return end
            if user:tryTakeItem(fullid, n, nil, true) then chest[fullid] = (chest[fullid] or 0) + n end
        end)
        sendInventory(user)
        return
    end
    local pos = posOf(user.source)
    if not pos then return end
    local id = nearestPile(pos, PILE_JOIN)
    local citem = INV:computeItem(fullid)
    if not citem then return end
    local w = (id and pileWeight(piles[id]) or 0) + (tonumber(citem.weight) or 0) * n
    if w > Config.GroundMax then notify(user.source, ('Der er ikke plads på jorden her (maks. %d kg).'):format(Config.GroundMax)) return end
    if not user:tryTakeItem(fullid, n, nil, true) then return end
    if not id then
        id = nextPile nextPile = nextPile + 1
        piles[id] = { pos = vector3(pos.x, pos.y, pos.z - 0.95), items = {}, t = os.time() }
    end
    local p = piles[id]
    p.items[fullid] = (p.items[fullid] or 0) + n
    p.t = os.time()
    vRP.EXT.Base.remote._playAnim(user.source, true, { { 'pickup_object', 'pickup_low', 1 } }, false)
    broadcastPiles()
    sendInventory(user)
end)

-- SAML OP / TAG: fra bunken, handskerum, bagagerum eller lager
net('rpr_inventory:pickup', function(user, fullid, amount)
    if tooFast(user) or type(fullid) ~= 'string' then return end
    local c = activeCtx(user)
    if c and (c.kind == 'shop' or c.kind == 'craft') then return end
    if c then
        withChest(user, c.chest, function(chest)
            local have = chest[fullid] or 0
            if have <= 0 then return end
            local n = cleanAmount(amount, have)
            if not user:tryGiveItem(fullid, n, true) then notify(user.source, 'Du har ikke plads til det (maks. 30 kg).') return end
            user:tryGiveItem(fullid, n)
            chest[fullid] = have - n
            if chest[fullid] <= 0 then chest[fullid] = nil end
        end)
        sendInventory(user)
        return
    end
    local pos = posOf(user.source)
    local id = pos and nearestPile(pos)
    if not id then sendInventory(user) return end
    local p = piles[id]
    local have = p.items[fullid] or 0
    if have <= 0 then sendInventory(user) return end
    local n = cleanAmount(amount, have)
    if not user:tryGiveItem(fullid, n, true) then notify(user.source, 'Du har ikke plads til det (maks. 30 kg).') return end
    user:tryGiveItem(fullid, n)
    p.items[fullid] = have - n
    if p.items[fullid] <= 0 then p.items[fullid] = nil end
    if pileEmpty(p) then piles[id] = nil end
    vRP.EXT.Base.remote._playAnim(user.source, true, { { 'pickup_object', 'pickup_low', 1 } }, false)
    broadcastPiles()
    sendInventory(user)
end)

-- ===== butik i F2 (rpr_kiosk og våbenhandleren åbner den; selve købet klares af dem) =====
-- TriggerEvent('rpr_inventory:openShop', src, key, titel, { { id, name, desc, price, weight }, ... })
AddEventHandler('rpr_inventory:openShop', function(src, key, title, list)
    local user = vRP.users_by_source[tonumber(src) or -1]
    if not user or not user:isReady() or type(key) ~= 'string' or type(list) ~= 'table' then return end
    local items = {}
    for _, it in ipairs(list) do
        if type(it) == 'table' and type(it.id) == 'string' then
            local d = describe(it.id, 1) or { id = it.id, base = it.id:match('^[^|]+'), name = it.id, desc = '', weight = 0 }
            d.name = plain(it.name or d.name) d.desc = plain(it.desc or d.desc)
            d.price = math.floor(tonumber(it.price) or 0) d.amount = 1
            items[#items + 1] = d
        end
    end
    ctx[user.id] = { kind = 'shop', key = key, title = title or 'Butik', items = items, pos = posOf(user.source) }
    async(function() sendInventory(user, true) end)
end)
AddEventHandler('rpr_inventory:refresh', function(src)
    local user = vRP.users_by_source[tonumber(src) or -1]
    if user and user:isReady() then async(function() sendInventory(user) end) end
end)
net('rpr_inventory:buy', function(user, id, amount)
    if tooFast(user) or type(id) ~= 'string' then return end
    local c = activeCtx(user)
    if not c or c.kind ~= 'shop' then return end
    local found
    for _, it in ipairs(c.items) do if it.id == id then found = it end end
    if not found then return end
    local n = math.max(1, math.min(100000, math.floor(tonumber(amount) or 1)))
    TriggerEvent('rpr_kiosk:f2buy', user.source, c.key, { [id] = n })
end)

-- ===== crafting =====
local crafting = {}
net('rpr_inventory:craft', function(user, id, amount)
    if tooFast(user) or type(id) ~= 'string' or crafting[user.id] then return end
    local c = activeCtx(user)
    if not c or c.kind ~= 'craft' then return end
    local r = Config.Recipes[tonumber(id:match('^recipe:(%d+)$') or -1)]
    if not r then return end
    local n = math.max(1, math.min(Config.CraftMaxAtOnce, math.floor(tonumber(amount) or 1)))
    for gid, need in pairs(r.ingredients or {}) do
        if user:getItemAmount(gid) < need * n then notify(user.source, 'Du mangler materialer.') return end
    end
    local citem = INV:computeItem(r.item)
    if not citem then return end
    local free = user:getInventoryMaxWeight() - user:getInventoryWeight()
    local used = 0
    for gid, need in pairs(r.ingredients or {}) do local g = INV:computeItem(gid) used = used + (g and g.weight or 0) * need * n end
    if (citem.weight or 0) * (r.amount or 1) * n > free + used then notify(user.source, 'Du har ikke plads til det.') return end
    for gid, need in pairs(r.ingredients or {}) do user:tryTakeItem(gid, need * n, nil, true) end
    crafting[user.id] = true
    local secs = math.max(1, (r.time or 3) * n)
    vRP.EXT.Base.remote._playAnim(user.source, false, { task = 'PROP_HUMAN_BUM_BIN' }, false)
    notify(user.source, ('Du laver %dx %s (%d sek.) ...'):format(n * (r.amount or 1), plain(citem.name), secs))
    sendInventory(user)
    SetTimeout(secs * 1000, function()
        crafting[user.id] = nil
        vRP.EXT.Base.remote._stopAnim(user.source, false)
        if not vRP.users[user.id] then return end
        user:tryGiveItem(r.item, (r.amount or 1) * n, false, true)
        notify(user.source, ('Færdig: %dx %s.'):format(n * (r.amount or 1), plain(citem.name)))
        async(function() sendInventory(user) end)
    end)
end)

net('rpr_inventory:pilesRequest', function(user) broadcastPiles() sendSpots(user) end)

-- ===== ejer-kommandoer: lagerskabe og arbejdsborde =====
local function ownerCmd(name, fn)
    RegisterCommand(name, function(src, args)
        if src == 0 then return end
        local user = vRP.users_by_source[src]
        if not user or not isOwner(user) then notify(src, 'Kun ejeren kan det.') return end
        fn(user, args)
    end, false)
end
local function cleanId(s) s = tostring(s or ''):lower():gsub('[^%w_%-]', '') return s ~= '' and s:sub(1, 32) or nil end
ownerCmd('lavlager', function(user, args)
    local id, group = cleanId(args[1]), args[2]
    if not id or not group then notify(user.source, 'Brug: /lavlager <id> <gruppe> [kg] [navn]  (gruppe fx police, ems, ballas eller "alle")') return end
    local kg = tonumber(args[3])
    local label = table.concat(args, ' ', kg and 4 or 3)
    if label == '' then label = 'Lager (' .. group .. ')' end
    local p = posOf(user.source)
    if not p then return end
    stashes[id] = { label = label, x = p.x, y = p.y, z = p.z - 0.95, group = group ~= 'alle' and group or nil, max = kg or Config.StashDefaultMax }
    saveLists() sendSpotsAll()
    notify(user.source, ('Lager "%s" lavet her (%s kg).'):format(label, tostring(kg or Config.StashDefaultMax)))
end)
ownerCmd('fjernlager', function(user, args)
    local id = cleanId(args[1])
    if not id or not stashes[id] then notify(user.source, 'Intet lager med det id. Indholdet ligger stadig gemt, hvis du laver det igen.') return end
    stashes[id] = nil saveLists() sendSpotsAll()
    notify(user.source, 'Lageret er fjernet (indholdet er gemt, hvis du laver det igen med samme id).')
end)
ownerCmd('lavcrafting', function(user, args)
    local id, group = cleanId(args[1]), args[2]
    if not id then notify(user.source, 'Brug: /lavcrafting <id> [gruppe] [navn]') return end
    local p = posOf(user.source)
    if not p then return end
    local label = table.concat(args, ' ', 3)
    benches[id] = { label = label ~= '' and label or 'Arbejdsbord', x = p.x, y = p.y, z = p.z - 0.95, group = (group and group ~= 'alle') and group or nil }
    saveLists() sendSpotsAll()
    notify(user.source, 'Arbejdsbord lavet her.')
end)
ownerCmd('fjerncrafting', function(user, args)
    local id = cleanId(args[1])
    if not id or not benches[id] then notify(user.source, 'Intet arbejdsbord med det id.') return end
    benches[id] = nil saveLists() sendSpotsAll()
    notify(user.source, 'Arbejdsbordet er fjernet.')
end)

-- politiet: slå et serienummer op
RegisterCommand('serienr', function(src, args)
    local user = vRP.users_by_source[src]
    if not user or not (isOwner(user) or user:hasPermission(Config.SerialPerm)) then return end
    local sn = tostring(args[1] or ''):upper():gsub('[^%w]', '')
    local info = serialInfo(sn)
    if not info then notify(src, 'Ingen våben med serienummer ' .. sn .. '.') return end
    async(function()
        local idt = vRP.EXT.Identity:getIdentity(info.cid)
        local who = idt and ((idt.firstname or '') .. ' ' .. (idt.name or '')) or ('karakter ' .. tostring(info.cid))
        local w = tostring(info.w or ''):gsub('^WEAPON_', ''):lower()
        notify(src, ('Serienr. %s: %s, registreret på %s (%s).'):format(sn, w, who, os.date('%d/%m/%Y', info.t or 0)))
    end)
end, false)

local Ext = class('RprInventory', vRP.Extension)
Ext.event = {}
function Ext.event:playerJoin(user) wrapUser(user) end
function Ext.event:characterLoad(user) wrapUser(user) end
function Ext.event:playerSpawn(user, first) wrapUser(user) if first then sendSpots(user) end end
function Ext.event:playerJoinGroup(user) sendSpots(user) end
function Ext.event:playerLeaveGroup(user) sendSpots(user) end
function Ext.event:playerLeave(user) rate[user.id] = nil ctx[user.id] = nil crafting[user.id] = nil end
vRP:registerExtension(Ext)
SetTimeout(2000, sendSpotsAll)
