-- Røde Pølse RP (rpr_tattoo): kører inde i vRP (loadScript).
-- Tatoveringer gemmes på karakteren (cdata "rpr:tattoos") som { samling, navn }.
local RES = 'rpr_tattoo'
local env = { vector3 = vector3 }
load(LoadResourceFile(RES, 'config.lua'), '@' .. RES .. '/config.lua', 't', env)()
local Config = env.Config

local function notify(src, msg) vRP.EXT.Base.remote._notify(src, msg) end
local COLL = {}
for _, c in ipairs(Config.Collections) do COLL[c[1]] = true end

local tattoos = {} -- user.id -> liste

local function decode(s)
    if type(s) ~= 'string' or s == '' then return {} end
    local ok, v = pcall(json.decode, s)
    return ok and type(v) == 'table' and v or {}
end
local function save(user) vRP:setCData(user.cid, 'rpr:tattoos', json.encode(tattoos[user.id] or {})) end
local function send(user) TriggerClientEvent('rpr_tattoo:list', user.source, tattoos[user.id] or {}) end

local function nearShop(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    local p = GetEntityCoords(ped)
    for _, s in ipairs(Config.Shops) do
        if #(p - s) < Config.Radius + 4.0 then return true end
    end
    return false
end

local function validName(coll, name)
    return type(coll) == 'string' and COLL[coll] and type(name) == 'string' and #name <= 48 and name:match('^[%w_]+$') ~= nil
end

local last = {}
local function busy(src)
    local now = GetGameTimer()
    if last[src] and now - last[src] < 700 then return true end
    last[src] = now
    return false
end

RegisterNetEvent('rpr_tattoo:buy', function(coll, name)
    local src = source
    local user = vRP.users_by_source[src]
    if not user or not user:isReady() or busy(src) then return end
    if not validName(coll, name) or not nearShop(src) then return end
    local list = tattoos[user.id] or {}
    for _, t in ipairs(list) do if t[1] == coll and t[2] == name then return notify(src, 'Den tatovering har du allerede.') end end
    if #list >= Config.Max then return notify(src, ('Du kan højst have %d tatoveringer.'):format(Config.Max)) end
    if not user:tryFullPayment(Config.Price) then return notify(src, ('Du har ikke %d kr.'):format(Config.Price)) end
    list[#list + 1] = { coll, name }
    tattoos[user.id] = list
    save(user)
    send(user)
    notify(src, ('Ny tatovering! Betalt %d kr.'):format(Config.Price))
end)

RegisterNetEvent('rpr_tattoo:remove', function(coll, name)
    local src = source
    local user = vRP.users_by_source[src]
    if not user or not user:isReady() or busy(src) then return end
    if not validName(coll, name) or not nearShop(src) then return end
    local list = tattoos[user.id] or {}
    for i, t in ipairs(list) do
        if t[1] == coll and t[2] == name then
            if not user:tryFullPayment(Config.RemovePrice) then return notify(src, ('Laserfjernelse koster %d kr.'):format(Config.RemovePrice)) end
            table.remove(list, i)
            save(user)
            send(user)
            return notify(src, ('Tatoveringen er fjernet. Betalt %d kr.'):format(Config.RemovePrice))
        end
    end
end)

RegisterNetEvent('rpr_tattoo:request', function()
    local user = vRP.users_by_source[source]
    if user and user:isReady() then send(user) end
end)
AddEventHandler('playerDropped', function() last[source] = nil end)

local Ext = class('RprTattoo', vRP.Extension)
Ext.event = {}
function Ext.event:characterLoad(user)
    tattoos[user.id] = decode(vRP:getCData(user.cid, 'rpr:tattoos'))
    send(user)
end
function Ext.event:playerSpawn(user) send(user) end
function Ext.event:characterUnload(user) tattoos[user.id] = nil end
function Ext.event:playerLeave(user) tattoos[user.id] = nil end
vRP:registerExtension(Ext)

-- hvis scriptet genstartes, mens folk er inde
async(function()
    for _, u in pairs(vRP.users) do
        if u:isReady() and u.cid then tattoos[u.id] = decode(vRP:getCData(u.cid, 'rpr:tattoos')) send(u) end
    end
end)
