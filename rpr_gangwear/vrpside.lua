-- Røde Pølse RP bandetøj: kører inde i vRP (loadScript).
-- Bandetøjet ligger som fanen "Bande" i tøjmenuen (rpr_clothing). Her gemmes og tjekkes outfittene:
-- medlemmer får deres bandes tøj, lederen (eller ejeren) kan gemme det, han har på, som bandens tøj.
local Config = load(LoadResourceFile('rpr_gangwear', 'config.lua'), '@rpr_gangwear/config.lua', 't', {})()

local function notify(src, msg) vRP.EXT.Base.remote._notify(src, msg) end
local function isOwner(user) return user:hasGroup('superadmin') end

local function kv(key)
    local s = GetResourceKvpString(key)
    if s then local ok, t = pcall(json.decode, s) if ok and type(t) == 'table' then return t end end
end
local function outfitKey(gang, sex) return ('rpr_gangwear:outfit:%s:%s'):format(gang, sex) end

local ORDER = { 'ballas', 'vagos', 'families' }
local function gangsFor(user)
    local list = {}
    for _, g in ipairs(ORDER) do
        local cfg = Config.Gangs[g]
        local member = user:hasGroup(g)
        if cfg and (member or isOwner(user)) then
            list[#list + 1] = { id = g, label = cfg.label, leader = isOwner(user) or (member and user:hasGroup(cfg.leader)),
                m = kv(outfitKey(g, 'm')), f = kv(outfitKey(g, 'f')) }
        end
    end
    return list
end
local function sendMine(user) TriggerClientEvent('rpr_gangwear:mine', user.source, gangsFor(user)) end
local function sendGang(g)
    for _, u in pairs(vRP.users) do
        if u:isReady() and (u:hasGroup(g) or isOwner(u)) then sendMine(u) end
    end
end

-- kun tøjdele fra Config.Parts, kun tal
local ALLOWED = {}
for _, k in ipairs(Config.Parts) do ALLOWED[k] = true end
local function clean(parts)
    if type(parts) ~= 'table' then return end
    local out, n = {}, 0
    for k, v in pairs(parts) do
        if ALLOWED[k] and type(v) == 'table' then
            local a, b, c = math.floor(tonumber(v[1]) or -2), math.floor(tonumber(v[2]) or 0), math.floor(tonumber(v[3]) or 0)
            if a >= -1 and a < 1000 and b >= 0 and b < 100 and c >= 0 and c < 10 then out[k] = { a, b, c } n = n + 1 end
        end
    end
    if n > 0 then return out end
end

local last = {}
RegisterNetEvent('rpr_gangwear:save', function(gang, sex, parts)
    local src = source
    local user = vRP.users_by_source[src]
    if not user or not user:isReady() then return end
    local now = GetGameTimer()
    if last[src] and now - last[src] < 3000 then return end
    last[src] = now
    local cfg = Config.Gangs[gang]
    if not cfg then return end
    if not (isOwner(user) or (user:hasGroup(gang) and user:hasGroup(cfg.leader))) then
        return notify(src, 'Kun bandens leder kan bestemme bandetøjet.')
    end
    sex = sex == 'f' and 'f' or 'm'
    local ok = clean(parts)
    if not ok then return end
    SetResourceKvp(outfitKey(gang, sex), json.encode(ok))
    notify(src, ('Gemt! Det tøj, du har på, er nu %s-tøj for %s.'):format(cfg.label, sex == 'f' and 'kvinder' or 'mænd'))
    TriggerEvent('rpr_log', 'bande', ('#%s gemte bandetøj for %s (%s)'):format(tostring(user.cid or user.id), gang, sex))
    sendGang(gang)
end)
AddEventHandler('playerDropped', function() last[source] = nil end)

local Ext = class('RprGangwear', vRP.Extension)
Ext.event = {}
function Ext.event:playerSpawn(user, first) if first then sendMine(user) end end
function Ext.event:characterLoad(user) SetTimeout(1500, function() if vRP.users[user.id] then sendMine(user) end end) end
function Ext.event:playerJoinGroup(user) sendMine(user) end
function Ext.event:playerLeaveGroup(user) sendMine(user) end
vRP:registerExtension(Ext)
SetTimeout(2000, function() for _, u in pairs(vRP.users) do if u:isReady() then sendMine(u) end end end)
