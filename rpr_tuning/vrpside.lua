-- Røde Pølse RP (rpr_tuning): kører inde i vRP (loadScript). Regner prisen ud og tager betalingen.
-- Selve delene sættes på af klienten; vRP gemmer dem af sig selv på ejede biler (garage-state).
local RES = 'rpr_tuning'
local env = { vector3 = vector3 }
load(LoadResourceFile(RES, 'config.lua'), '@' .. RES .. '/config.lua', 't', env)()
local Config = env.Config

local function notify(src, msg) vRP.EXT.Base.remote._notify(src, msg) end

-- parkeringsgaragerne fra rpr_garage (kun x og y)
local Garages = {}
do
    local src_ = Config.AtGarages and LoadResourceFile('rpr_garage', 'config.lua')
    if src_ then
        local env = {}
        local f = load(src_, '@rpr_garage/config.lua', 't', env)
        if f and pcall(f) and env.Config and env.Config.Garages then
            for _, gg in ipairs(env.Config.Garages) do Garages[#Garages + 1] = { x = gg[2], y = gg[3] } end
        end
    end
end
AddEventHandler('rpr_garage:serverList', function(list)
    if not Config.AtGarages or type(list) ~= 'table' then return end
    Garages = {}
    for _, gg in ipairs(list) do Garages[#Garages + 1] = { x = gg.x, y = gg.y } end
end)
SetTimeout(5000, function() TriggerEvent('rpr_garage:wantList') end)
local function nearGarage(p, extra)
    for _, gg in ipairs(Garages) do
        local dx, dy = p.x - gg.x, p.y - gg.y
        if dx * dx + dy * dy < (Config.GarageRadius + (extra or 0)) ^ 2 then return true end
    end
    return false
end

local function nearShop(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    local p = GetEntityCoords(ped)
    for _, s in ipairs(Config.Shops) do if #(p - s) < Config.Radius + 6.0 then return true end end
    return nearGarage(p, 6.0)
end

local PAINT, TINT, NEON = {}, {}, {}
for _, p in ipairs(Config.Paints) do PAINT[p[1]] = true end
for _, t in ipairs(Config.Tints) do TINT[t[1]] = true end
for _, n in ipairs(Config.Neons) do NEON[n[1]] = true end

-- cart = kun det der er ændret: { engine = 2, turbo = true, paint1 = 27, paint2 = 0, tint = 1, neon = 3 }
local function priceOf(cart)
    local total = 0
    for _, l in ipairs(Config.Levels) do
        local v = cart[l.key]
        if v ~= nil then
            v = tonumber(v)
            if not v or v < -1 or v >= #l.prices or v % 1 ~= 0 then return nil end
            if v >= 0 then total = total + l.prices[v + 1] end
        end
    end
    for _, t in ipairs(Config.Toggles) do
        local v = cart[t.key]
        if v ~= nil then
            if type(v) ~= 'boolean' then return nil end
            if v then total = total + t.price end
        end
    end
    for _, k in ipairs({ 'paint1', 'paint2' }) do
        if cart[k] ~= nil then
            if not PAINT[tonumber(cart[k]) or -99] then return nil end
            total = total + Config.PaintPrice
        end
    end
    if cart.tint ~= nil then
        if not TINT[tonumber(cart.tint) or -99] then return nil end
        total = total + Config.TintPrice
    end
    if cart.neon ~= nil then
        if not NEON[tonumber(cart.neon) or -99] then return nil end
        if tonumber(cart.neon) >= 0 then total = total + Config.NeonPrice end
    end
    return total
end

local last = {}
RegisterNetEvent('rpr_tuning:pay', function(cart)
    local src = source
    local user = vRP.users_by_source[src]
    if not user or not user:isReady() or type(cart) ~= 'table' then return end
    local now = GetGameTimer()
    if last[src] and now - last[src] < 1500 then return end
    last[src] = now
    if not nearShop(src) then return TriggerClientEvent('rpr_tuning:result', src, false) end
    local price = priceOf(cart)
    if not price then return TriggerClientEvent('rpr_tuning:result', src, false) end
    if price > 0 and not user:tryFullPayment(price) then
        notify(src, ('Det koster %d kr. Du har ikke penge nok.'):format(price))
        return TriggerClientEvent('rpr_tuning:result', src, false)
    end
    notify(src, price > 0 and ('Bilen er tunet. Betalt %d kr.'):format(price) or 'Ændringerne er gemt.')
    TriggerClientEvent('rpr_tuning:result', src, true)
end)
RegisterNetEvent('rpr_tuning:repair', function()
    local src = source
    local user = vRP.users_by_source[src]
    if not user or not user:isReady() then return end
    local now = GetGameTimer()
    if last[src] and now - last[src] < 1500 then return end
    last[src] = now
    if not nearShop(src) then return end
    if GetVehiclePedIsIn(GetPlayerPed(src), false) == 0 then notify(src, 'Sid i bilen for at få den repareret.') return end
    if not user:tryFullPayment(Config.RepairPrice) then notify(src, ('Reparation koster %d kr. Du har ikke penge nok.'):format(Config.RepairPrice)) return end
    TriggerClientEvent('rpr_tuning:repaired', src)
    notify(src, ('Bilen er repareret og vasket. Betalt %d kr.'):format(Config.RepairPrice))
end)
AddEventHandler('playerDropped', function() last[source] = nil end)
