-- Røde Pølse RP radio: kører inde i vRP (loadScript). Låser politi- og EMS-kanaler i pma-voice.
local RES = 'rpr_radio'
local Config = load(LoadResourceFile(RES, 'config.lua'), '@' .. RES .. '/config.lua', 't', {})()

local function allowed(user, ch)
    local lock = Config.Locked[ch]
    if not lock then return true end
    if not user or not user:isReady() then return false end
    if user:hasGroup('superadmin') then return true end
    for _, perm in ipairs(lock.perms) do
        if user:hasPermission(perm) then return true end
    end
    return false
end

-- pma-voice spørger os, hver gang nogen vil ind på en låst kanal
local function registerChecks()
    for ch in pairs(Config.Locked) do
        exports['pma-voice']:addChannelCheck(ch, function(src)
            return allowed(vRP.users_by_source[src], ch)
        end)
    end
    print(('[rpr_radio] %d låste kanaler sat op'):format((function() local n = 0 for _ in pairs(Config.Locked) do n = n + 1 end return n end)()))
end

CreateThread(function()
    while GetResourceState('pma-voice') ~= 'started' do Wait(500) end
    registerChecks()
end)

-- hvis pma-voice genstartes, mister den checks: sæt dem igen
AddEventHandler('onResourceStart', function(res)
    if res == 'pma-voice' then SetTimeout(1000, registerChecks) end
end)

-- klienten spørger, hvilke låste kanaler den må bruge (kun til at vise låse på skærmen)
RegisterNetEvent('rpr_radio:access', function()
    local src = source
    local user = vRP.users_by_source[src]
    local list = {}
    for ch, lock in pairs(Config.Locked) do
        list[#list + 1] = { ch = ch, label = lock.label, ok = allowed(user, ch) }
    end
    table.sort(list, function(a, b) return a.ch < b.ch end)
    TriggerClientEvent('rpr_radio:access', src, list)
end)

-- mister man jobbet, ryger man af en låst kanal
local Ext = class('RprRadio', vRP.Extension)
Ext.event = {}
function Ext.event:playerLeaveGroup(user)
    local src = user.source
    SetTimeout(500, function()
        local ch = Player(src).state.radioChannel
        if ch and ch > 0 and not allowed(vRP.users_by_source[src], ch) then
            exports['pma-voice']:setPlayerRadio(src, 0)
            TriggerClientEvent('rpr_radio:kicked', src, ch)
        end
    end)
end
vRP:registerExtension(Ext)
