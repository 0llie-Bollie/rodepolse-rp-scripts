-- Røde Pølse RP (rpr_garage): kører inde i vRP (loadScript).
-- Parkeringsgarager: hent og parkér alle de biler, man ejer, uanset hvor de er købt.
-- Udtagning og parkering bruger vRP's egen garage-kode (garage.owned og Garage.remote).
local RES = 'rpr_garage'
local env = {}
load(LoadResourceFile(RES, 'config.lua'), '@' .. RES .. '/config.lua', 't', env)()
local Config = env.Config
local lang = vRP.lang

local function notify(src, msg) vRP.EXT.Base.remote._notify(src, msg) end
local function dec(s)
    if type(s) ~= 'string' or s == '' then return nil end
    local ok, v = pcall(json.decode, s)
    return ok and v or nil
end

-- alle garager: dem i config + dem ejeren har sat i spillet (/nygarage)
local extra = {}
local function all()
    local out = {}
    for _, g in ipairs(Config.Garages) do out[#out + 1] = { name = g[1], x = g[2], y = g[3] } end
    for _, g in ipairs(extra) do out[#out + 1] = { name = g.name, x = g.x, y = g.y, z = g.z, extra = true } end
    return out
end
local function sendList(src) TriggerClientEvent('rpr_garage:list', src, all()) end
local function sendAll()
    for _, u in pairs(vRP.users) do if u:isReady() then sendList(u.source) end end
    TriggerEvent('rpr_garage:serverList', all()) -- rpr_tuning: værkstedet ved garagerne
end
AddEventHandler('rpr_garage:wantList', function() TriggerEvent('rpr_garage:serverList', all()) end)

-- alle bilmodeller fra alle vRP-garagetyper (inkl. importbilerne fra bilforhandleren)
local function isDutyCar(code)
    return (vRP.EXT.Garage.rprPoliceFleet or {})[code] ~= nil
end
local function allVehicles()
    local out = {}
    for _, gtype in pairs(vRP.EXT.Garage.cfg.garage_types) do
        for model, v in pairs(gtype) do
            if model ~= '_config' and not out[model] and type(v) == 'table' then out[model] = v end
        end
    end
    return out
end

local function posOf(src)
    local ped = GetPlayerPed(src)
    if ped and ped ~= 0 then return GetEntityCoords(ped) end
end

local function nearIndex(src, i)
    local g = all()[tonumber(i) or -1]
    local p = posOf(src)
    if not g or not p then return nil end
    local dx, dy = p.x - g.x, p.y - g.y
    if dx * dx + dy * dy > (Config.Radius + 4.0) ^ 2 then return nil end -- (kun 2D, da højden findes af klienten)
    return g
end

local menus = {}

local function m_get(menu)
    local user = menu.user
    local smenu = user:openMenu('garage.owned', { type = 'Parkering', vehicles = allVehicles() })
    menu:listen('remove', function() user:closeMenu(smenu) end)
end

local function m_store(menu)
    local user = menu.user
    local G = vRP.EXT.Garage
    local model = G.remote.getNearestOwnedVehicle(user.source, Config.StoreRadius)
    if not model then return notify(user.source, lang.garage.store.too_far()) end
    G.remote._removeOutVehicles(user.source, { [model] = true })
    if G.remote.despawnVehicle(user.source, model) then
        local vehicles = user:getVehicles()
        if vehicles[model] then vehicles[model] = 1 end
        notify(user.source, lang.garage.store.stored())
    end
end

vRP.EXT.GUI:registerMenuBuilder('rpr_garage', function(menu)
    menu.title = '🅿️ ' .. (menu.data.name or 'Parkering')
    menu.css.header_color = 'rgba(40,130,255,0.85)'
    menu:addOption('🚗 Hent bil', m_get, 'Alle dine biler, uanset hvor du har købt dem.')
    menu:addOption('🅿️ Parkér bil', m_store, 'Parkér din bil, der holder tæt på (15 m).')
end)

-- ===== Garageskærmen (NUI) =====
local MODS = { { 11, 'Motor', 4 }, { 12, 'Bremser', 3 }, { 13, 'Gearkasse', 3 }, { 15, 'Affjedring', 4 }, { 16, 'Panser', 5 } }
local function pct(v, max) v = tonumber(v) if not v then return nil end return math.floor(math.max(0, math.min(max, v)) / max * 100) end
local function tuningOf(user, model)
    local vs = user:getVehicleState(model) or {}
    local c = vs.customization or {}
    local mods = c.mods or {}
    local levels, extras = {}, {}
    for _, m in ipairs(MODS) do
        local lv = tonumber(mods[m[1]] or mods[tostring(m[1])]) or -1
        levels[#levels + 1] = { label = m[2], lv = lv + 1, max = m[3] }
    end
    if c.turbo_enabled then extras[#extras + 1] = 'Turbo' end
    if c.xenon_enabled then extras[#extras + 1] = 'Xenon' end
    for _, on in pairs(c.neons or {}) do if on then extras[#extras + 1] = 'Neon' break end end
    if (tonumber(c.window_tint) or 0) > 0 then extras[#extras + 1] = 'Tonede ruder' end
    local cond = vs.condition or {}
    local state = { engine = pct(cond.engine_health, 1000), body = pct(cond.health, 1000), dirt = pct(cond.dirt_level, 15) }
    return levels, extras, state, c.plate_txt
end
local nearOf = {} -- user.id -> garage-index, mens skærmen er åben
local function sendUI(user)
    local all = allVehicles()
    local cars = {}
    for model, st in pairs(user:getVehicles()) do
        if not isDutyCar(model) then
        local v = all[model] or {}
        local levels, extras, state, plate = tuningOf(user, model)
        cars[#cars + 1] = { model = model, name = v[1] or model, price = tonumber(v[2]) or 0, inside = (st == 1),
            levels = levels, extras = extras, state = state, plate = plate, rented = user.cdata.rent_vehicles and user.cdata.rent_vehicles[model] or false }
        end
    end
    table.sort(cars, function(a, b) return a.name < b.name end)
    TriggerClientEvent('rpr_garage:ui', user.source, { cars = cars, fee = Config.ForceFee })
end

local function inVehicle(src)
    local ped = GetPlayerPed(src)
    return ped and ped ~= 0 and GetVehiclePedIsIn(ped, false) ~= 0
end

local function spawnOwned(user, model, forced)
    local G = vRP.EXT.Garage
    local vehicles = user:getVehicles()
    local vs = user:getVehicleState(model)
    local state = { customization = vs.customization, condition = vs.condition, locked = vs.locked }
    vehicles[model] = 0
    G.remote._spawnVehicle(user.source, model, state)
    G.remote._setOutVehicles(user.source, { [model] = forced and { state, vs.position, vs.rotation } or {} })
end

local last = {}
local function slow(user) local n = GetGameTimer() if last[user.id] and n - last[user.id] < 1500 then return true end last[user.id] = n end

RegisterNetEvent('rpr_garage:take', function(model)
    local src = source
    local user = vRP.users_by_source[src]
    if not user or not user:isReady() or type(model) ~= 'string' or slow(user) then return end
    if not nearOf[user.id] or not nearIndex(src, nearOf[user.id]) then return end
    async(function()
        local vehicles = user:getVehicles()
        if isDutyCar(model) then return notify(src, 'Brug politigaragen til tjenestebiler.') end
        local st = vehicles[model]
        if st == nil then return end
        if inVehicle(src) then return notify(src, 'Stig ud af bilen, eller parkér den først.') end
        if st == 1 then
            spawnOwned(user, model, false)
        else
            if not user:tryFullPayment(Config.ForceFee) then return notify(src, ('Det koster %d kr. at hente bilen hjem. Du har ikke penge nok.'):format(Config.ForceFee)) end
            vRP.EXT.Garage.remote._despawnVehicle(src, model)
            spawnOwned(user, model, true)
            notify(src, ('Du betalte %d kr. for at få bilen hentet hjem.'):format(Config.ForceFee))
        end
        TriggerClientEvent('rpr_garage:close', src)
        nearOf[user.id] = nil
    end)
end)

RegisterNetEvent('rpr_garage:store', function()
    local src = source
    local user = vRP.users_by_source[src]
    if not user or not user:isReady() or slow(user) then return end
    if not nearOf[user.id] or not nearIndex(src, nearOf[user.id]) then return end
    async(function()
        m_store({ user = user })
        sendUI(user)
    end)
end)

RegisterNetEvent('rpr_garage:closed', function()
    local user = vRP.users_by_source[source]
    if user then nearOf[user.id] = nil end
end)
RegisterNetEvent('rpr_garage:open', function(i)
    local src = source
    local user = vRP.users_by_source[src]
    if not user or not user:isReady() then return end
    local g = nearIndex(src, i)
    if not g then return end
    async(function()
        nearOf[user.id] = tonumber(i)
        sendUI(user)
    end)
end)

RegisterNetEvent('rpr_garage:leave', function()
    local src = source
    local user = vRP.users_by_source[src]
    if not user or not menus[user.id] then return end
    local m = menus[user.id]
    menus[user.id] = nil
    async(function() user:closeMenu(m) end)
end)

-- ejeren kan selv sætte og fjerne garager i spillet
local function isOwner(src)
    local user = vRP.users_by_source[src]
    return user and user:isReady() and user:hasGroup('superadmin'), user
end

local function cmd_nygarage(src, args) async(function()
    local ok = isOwner(src)
    if not ok then return notify(src, 'Kun ejeren kan sætte garager.') end
    local p = posOf(src)
    if not p then return end
    local name = table.concat(args, ' '):gsub('[%c<>]', ''):sub(1, 40)
    if name == '' then name = 'Parkering' end
    extra[#extra + 1] = { name = name, x = p.x, y = p.y, z = p.z - 1.0 }
    vRP:setSData('rpr:garages_extra', json.encode(extra))
    sendAll()
    notify(src, ('Garage "%s" er sat her. Der er nu %d garager.'):format(name, #all()))
    TriggerEvent('rpr_log', 'staff', ('Ejeren satte en ny garage: %s (%.1f, %.1f)'):format(name, p.x, p.y))
end) end
RegisterCommand('nygarage', cmd_nygarage, false)
RegisterCommand('lav_garager', cmd_nygarage, false)
RegisterCommand('lav_garage', cmd_nygarage, false)

RegisterCommand('fjerngarage', function(src) async(function()
    local ok = isOwner(src)
    if not ok then return notify(src, 'Kun ejeren kan fjerne garager.') end
    local p = posOf(src)
    if not p then return end
    -- fjern den nærmeste inden for 10 m. Står den i config.lua, gemmes den som skjult.
    local best, bd
    for i, g in ipairs(all()) do
        local d = (p.x - g.x) ^ 2 + (p.y - g.y) ^ 2
        if d < 100 and (not bd or d < bd) then best, bd = i, d end
    end
    if not best then return notify(src, 'Ingen garage inden for 10 m.') end
    local g = all()[best]
    if g.extra then
        for i = #extra, 1, -1 do if extra[i].x == g.x and extra[i].y == g.y then table.remove(extra, i) break end end
        vRP:setSData('rpr:garages_extra', json.encode(extra))
    else
        for i = #Config.Garages, 1, -1 do
            local c = Config.Garages[i]
            if c[2] == g.x and c[3] == g.y then table.remove(Config.Garages, i) break end
        end
        local hidden = dec(vRP:getSData('rpr:garages_hidden')) or {}
        hidden[#hidden + 1] = { g.x, g.y }
        vRP:setSData('rpr:garages_hidden', json.encode(hidden))
    end
    sendAll()
    notify(src, ('Garage "%s" er fjernet.'):format(g.name))
    TriggerEvent('rpr_log', 'staff', 'Ejeren fjernede garagen ' .. g.name)
end) end, false)

-- /flytgarage: flyt den nærmeste garage (inden for 60 m) hen hvor ejeren står, fx midt på parkeringspladsen
RegisterCommand('flytgarage', function(src) async(function()
    local ok = isOwner(src)
    if not ok then return notify(src, 'Kun ejeren kan flytte garager.') end
    local p = posOf(src)
    if not p then return end
    local best, bd
    for i, gg in ipairs(all()) do
        local d = (p.x - gg.x) ^ 2 + (p.y - gg.y) ^ 2
        if d < 3600 and (not bd or d < bd) then best, bd = i, d end
    end
    if not best then return notify(src, 'Ingen garage inden for 60 m.') end
    local gg = all()[best]
    if gg.extra then
        for _, e in ipairs(extra) do if e.x == gg.x and e.y == gg.y then e.x, e.y, e.z = p.x, p.y, p.z - 1.0 break end end
    else
        for i = #Config.Garages, 1, -1 do
            local c = Config.Garages[i]
            if c[2] == gg.x and c[3] == gg.y then table.remove(Config.Garages, i) break end
        end
        local hidden = dec(vRP:getSData('rpr:garages_hidden')) or {}
        hidden[#hidden + 1] = { gg.x, gg.y }
        vRP:setSData('rpr:garages_hidden', json.encode(hidden))
        extra[#extra + 1] = { name = gg.name, x = p.x, y = p.y, z = p.z - 1.0 }
    end
    vRP:setSData('rpr:garages_extra', json.encode(extra))
    sendAll()
    notify(src, ('Garage "%s" er flyttet %d m hen til dig.'):format(gg.name, math.floor(math.sqrt(bd) + 0.5)))
    TriggerEvent('rpr_log', 'staff', ('Ejeren flyttede garagen %s til (%.1f, %.1f)'):format(gg.name, p.x, p.y))
end) end, false)

-- indlæs ejerens egne garager og skjulte garager
async(function()
    extra = dec(vRP:getSData('rpr:garages_extra')) or {}
    local hidden = dec(vRP:getSData('rpr:garages_hidden')) or {}
    for _, h in ipairs(hidden) do
        for i = #Config.Garages, 1, -1 do
            local c = Config.Garages[i]
            if c[2] == h[1] and c[3] == h[2] then table.remove(Config.Garages, i) end
        end
    end
    sendAll()
end)

local Ext = class('RprGarage', vRP.Extension)
Ext.event = {}
function Ext.event:playerSpawn(user, first_spawn) if first_spawn then sendList(user.source) end end
function Ext.event:playerLeave(user) menus[user.id], nearOf[user.id], last[user.id] = nil, nil, nil end
vRP:registerExtension(Ext)
