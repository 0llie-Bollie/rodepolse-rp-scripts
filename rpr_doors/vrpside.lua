-- Fælles kontrol af deaktiverede punkter.
local function rodOff(x,y,z)
    if type(x)~='number' then
        if not x then return false end
        x,y,z=x.x or x[1],x.y or x[2],x.z or x[3]
    end
    if not (x and y and z) then return false end
    for _,p in ipairs(GlobalState.rodRemovedPoints or {}) do
        if (x-p.x)^2+(y-p.y)^2+(z-p.z)^2<=100.0 then return true end
    end
    return false
end

-- Kører inde i vRP. Serveren holder styr på, hvilke døre der er låst, og tjekker at det er politiet.
local env = {}
load(LoadResourceFile('rpr_doors', 'config.lua'), '@rpr_doors/config.lua', 't', env)()
local Config = env.Config

local state, byId = {}, {}
for _, d in ipairs(Config.Doors) do state[d.id] = d.locked byId[d.id] = d end

local function notify(src, msg) vRP.EXT.Base.remote._notify(src, msg) end
local function canUse(user) return user:hasGroup('superadmin') or user:hasPermission(Config.Perm) end
local function sendTo(user) TriggerClientEvent('rpr_doors:state', user.source, state, canUse(user)) end

local last = {}
RegisterNetEvent('rpr_doors:toggle', function(id)
    local src = source
    async(function()
        local user = vRP.users_by_source[src]
        if not user or not user:isReady() then return end
        local d = byId[tostring(id)]
        if not d then return end
        local now = GetGameTimer()
        if last[user.id] and now - last[user.id] < 700 then return end
        last[user.id] = now
        if not canUse(user) then notify(src, 'Kun politiet kan låse den dør.') return end
        local p = GetEntityCoords(GetPlayerPed(src))
        local dd = d.doors[1]
        if rodOff(dd[2],dd[3],dd[4]) or #(p - vector3(dd[2], dd[3], dd[4])) > d.dist + 2.5 then return end
        state[d.id] = not state[d.id]
        TriggerClientEvent('rpr_doors:set', -1, d.id, state[d.id])
    end)
end)

local Ext = class('RprDoors', vRP.Extension)
Ext.event = {}
function Ext.event:playerSpawn(user) sendTo(user) end
function Ext.event:playerJoinGroup(user) sendTo(user) end
function Ext.event:playerLeaveGroup(user) sendTo(user) end
function Ext.event:playerLeave(user) last[user.id] = nil end
vRP:registerExtension(Ext)
SetTimeout(2000, function() for _, u in pairs(vRP.users) do if u:isReady() then sendTo(u) end end end)
