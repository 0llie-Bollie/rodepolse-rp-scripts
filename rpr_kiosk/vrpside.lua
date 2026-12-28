-- Røde Pølse RP (rpr_kiosk): kiosk-skærm til ALLE vRP-butikker. Man trykker E ved kassen.
-- vRP's egen liste-menu er slået fra (dens område fjernes ved spawn). Varer og priser kommer fra vRP cfg/shops.lua.
-- Betaling: kontanter først, ellers banken.
local MAX_PER_ITEM = 100000 -- ingen reel grænse; vægten i F2 bestemmer, hvor meget man kan bære
local NEAR = 4.0
local SKIP = { ['TCG'] = true } -- kræver en udvidelse, vi ikke har

local function notify(src, msg, kind)
    if GetResourceState('rpr_ui') == 'started' then TriggerClientEvent('rpr_ui:notify', src, msg, kind or 'info')
    else vRP.EXT.Base.remote._notify(src, msg) end
end

local function cfg() return vRP.EXT.Shop.cfg end

local TITLES = { ['melee weapons'] = 'Våbenbutik · Nærkamp', handguns = 'Våbenbutik · Pistoler', gear = 'Våbenbutik · Udstyr' }
local function titleOf(g) return TITLES[g] or ((g:match('%d$') or g:match('range')) and 'Ammu-Nation' or g) end

-- butik nr. k, hvis spilleren står ved den og må bruge den
local function shopAt(user, k)
    k = tonumber(k)
    local s = k and cfg().shops[k]
    if not s then return end
    local gtype, x, y, z = s[1], s[2], s[3], s[4]
    local group = cfg().shop_types[gtype]
    if not group or SKIP[gtype] then return end
    local perms = group._config and group._config.permissions
    if perms and not user:hasPermissions(perms) then return end
    local ped = GetPlayerPed(user.source)
    local c = ped ~= 0 and GetEntityCoords(ped) or nil
    if c and not (c.x == 0 and c.y == 0) then
        if math.sqrt((c.x - x) ^ 2 + (c.y - y) ^ 2 + (c.z - z) ^ 2) > NEAR then return end
    end
    return gtype, group
end

-- billeder fra F2-inventaret (rpr_inventory/html/img/<navn>.webp), samme regler som dér
local ICONS = {}
do
    local src = LoadResourceFile('rpr_inventory', 'config.lua')
    if src then
        local env = {}
        local fn = load(src, '@rpr_inventory/config.lua', 't', env)
        if fn and pcall(fn) and env.Config and type(env.Config.Icons) == 'table' then ICONS = env.Config.Icons end
    end
end
local function ammoFor(w)
    w = tostring(w or ''):upper()
    if w:find('SHOTGUN') or w:find('MUSKET') then return 'shotgun_ammo' end
    if w:find('SNIPER') or w:find('MARKSMANRIFLE') or w:find('PRECISION') then return 'snp_ammo' end
    if w:find('SMG') or w:find('PDW') or w:find('MACHINEPISTOL') or w:find('GUSENBERG') then return 'smg_ammo' end
    if w:find('COMBATMG') or w:find('_MG') or w:find('MINIGUN') then return 'mg_ammo' end
    if w:find('PISTOL') or w:find('REVOLVER') or w:find('DOUBLEACTION') then return 'pistol_ammo' end
    return 'rifle_ammo'
end
local function iconOf(id)
    local a, b = tostring(id):match('^([^|]+)|?(.*)$')
    if a == 'wbody' and b ~= '' then return b:lower() end
    if a == 'wammo' and b ~= '' then return ammoFor(b) end
    local ic = ICONS[id] or ICONS[b] or ICONS[a]
    if type(ic) == 'string' and ic:match('^[%w_%-]+$') then return ic end
end

local function itemsOf(group)
    local list = {}
    for fullid, price in pairs(group) do
        if fullid ~= '_config' then
            local citem = vRP.EXT.Inventory:computeItem(fullid)
            if citem then list[#list + 1] = { id = fullid, name = citem.name, desc = citem.description or '', price = price, weight = citem.weight or 0, img = iconOf(fullid) } end
        end
    end
    table.sort(list, function(a, b) return a.price < b.price end)
    return list
end

-- kun de butikker spilleren må bruge, sendes til klienten (til "Tryk E")
local function sendShops(user)
    local list = {}
    for k, s in ipairs(cfg().shops) do
        local group = cfg().shop_types[s[1]]
        if group and not SKIP[s[1]] then
            local perms = group._config and group._config.permissions
            if not perms or user:hasPermissions(perms) then list[#list + 1] = { k = k, x = s[2], y = s[3], z = s[4] }
            else
                local need = 'personalet'
                for _, p in ipairs(perms) do if tostring(p):find('emergency') then need = 'ambulancen' elseif tostring(p):find('police') then need = 'politiet' end end
                list[#list + 1] = { k = k, x = s[2], y = s[3], z = s[4], locked = need }
            end
        end
    end
    TriggerClientEvent('rpr_kiosk:shops', user.source, list)
end

local last = {}
local function busy(src, ms)
    local now = GetGameTimer()
    if last[src] and now - last[src] < ms then return true end
    last[src] = now
end

RegisterNetEvent('rpr_kiosk:openAt', function(k)
    local src = source
    local user = vRP.users_by_source[src]
    if not user or not user:isReady() or busy(src, 600) then return end
    local gtype, group = shopAt(user, k)
    if not gtype then return end
    -- butikken vises i F2 (højre side), som i ox_inventory
    TriggerEvent('rpr_inventory:openShop', src, tostring(tonumber(k)), titleOf(gtype), itemsOf(group))
end)

-- andre scripts (fx våbenhandleren i rpr_rp) kan åbne kiosken med deres egne varer:
-- TriggerEvent('rpr_kiosk:openCustom', src, key, titel, { {id, name, desc, price}, ... })
-- Køb sendes tilbage som TriggerEvent('rpr_kiosk:customBuy', key, src, kurv); det script tjekker og tager betaling selv.
local custom = {}
AddEventHandler('rpr_kiosk:openCustom', function(src, key, title, list)
    if type(key) ~= 'string' or type(list) ~= 'table' then return end
    local out = {}
    for _, it in ipairs(list) do
        out[#out + 1] = { id = it.id, name = it.name or it.id, desc = it.desc or '', price = it.price, weight = 0, img = it.img or iconOf(it.id) }
    end
    custom[src] = key
    TriggerEvent('rpr_inventory:openShop', src, 'c:' .. key, title or 'Butik', out)
end)

local lastBuy = {}
local doBuy
RegisterNetEvent('rpr_kiosk:buy', function(cart, k) doBuy(source, cart, k) end)
-- køb fra F2's butik (rpr_inventory)
AddEventHandler('rpr_kiosk:f2buy', function(src, k, cart)
    doBuy(src, cart, k)
    SetTimeout(400, function() TriggerEvent('rpr_inventory:refresh', src) end)
end)
doBuy = function(src, cart, k)
    local user = vRP.users_by_source[src]
    if not user or not user:isReady() or type(cart) ~= 'table' then return end
    local now = GetGameTimer()
    if lastBuy[src] and now - lastBuy[src] < 1000 then return end
    lastBuy[src] = now
    if type(k) == 'string' and k:sub(1, 2) == 'c:' then
        local key = k:sub(3)
        if custom[src] ~= key then return end
        return TriggerEvent('rpr_kiosk:customBuy', key, src, cart)
    end
    async(function()
        local gtype, prices = shopAt(user, k)
        if not gtype then return notify(src, 'Du skal stå ved kassen.', 'error') end
        local total, lines, n = 0, {}, 0
        for id, amount in pairs(cart) do
            n = n + 1
            if n > 200 then return end
            amount = math.floor(tonumber(amount) or 0)
            local price = type(id) == 'string' and id ~= '_config' and prices[id]
            if not price or amount < 1 or amount > MAX_PER_ITEM then return notify(src, 'Ugyldig kurv.', 'error') end
            total = total + price * amount
            lines[#lines + 1] = { id, amount }
        end
        if #lines == 0 then return end
        local w = 0
        for _, l in ipairs(lines) do
            local citem = vRP.EXT.Inventory:computeItem(l[1])
            w = w + (citem and citem.weight or 0) * l[2]
        end
        if user:getInventoryWeight() + w > user:getInventoryMaxWeight() then return notify(src, 'Du har ikke plads til det hele.', 'error') end
        if not user:tryFullPayment(total) then return notify(src, ('Du har ikke %d kr. i kontanter eller i banken.'):format(total), 'error') end
        for _, l in ipairs(lines) do user:tryGiveItem(l[1], l[2], nil, true) end
        notify(src, ('Tak for handlen! Du betalte ~g~%d kr.'):format(total), 'success')
        TriggerClientEvent('rpr_kiosk:done', src)
    end)
end
AddEventHandler('playerDropped', function() last[source] = nil lastBuy[source] = nil custom[source] = nil end)

-- slå vRP's automatiske butiks-menu fra og send butikkerne til klienten
-- vRP's egne tøjbutik-menuer (vRP:skinshop:*) kommer frem oven i rpr_clothing. Fjern dem.
local function dropSkinshops(user)
    local ss = vRP.EXT.SkinShop
    if not (ss and ss.cfg and ss.cfg.skinshops) then return end
    for k in pairs(ss.cfg.skinshops) do user:removeArea('vRP:skinshop:' .. k) end
end

local Ext = class('RprKiosk', vRP.Extension)
Ext.event = {}
function Ext.event:playerSpawn(user, first_spawn)
    if first_spawn then
        -- vRP kører sine events i tilfældig rækkefølge, så fjern også efter vRP har lavet sine områder
        local function drop()
            if not vRP.users_by_source[user.source] then return end
            for k in ipairs(cfg().shops) do user:removeArea('vRP:shop:' .. k) end
            dropSkinshops(user)
        end
        drop()
        SetTimeout(2000, drop)
        SetTimeout(8000, drop)
    end
    sendShops(user)
end
function Ext.event:playerJoinGroup(user) sendShops(user) end
function Ext.event:playerLeaveGroup(user) sendShops(user) end
vRP:registerExtension(Ext)

-- hvis scriptet genstartes, mens folk er inde
CreateThread(function()
    Wait(1000)
    for _, u in pairs(vRP.users) do
        if u:isReady() then
            for k in ipairs(cfg().shops) do u:removeArea('vRP:shop:' .. k) end
            dropSkinshops(u)
            sendShops(u)
        end
    end
end)

print('[rpr_kiosk] alle butikker åbnes med E (kiosk-skærm, kontanter eller bank)')
