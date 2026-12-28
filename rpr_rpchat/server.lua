-- /me, /do, /hvisk, /raab, /ooc og /scenetekst.
-- Serveren renser teksten, har spamværn og sender kun til spillere i samme instans (routing bucket).
-- Afstanden tjekkes hos modtageren, så det virker både med og uden OneSync.
local last = {}

local function allowed(src)
    local now = GetGameTimer()
    if last[src] and now - last[src] < Config.Cooldown then return false end
    last[src] = now
    return true
end

local function bucket(src)
    local ok, b = pcall(GetPlayerRoutingBucket, src)
    return ok and b or 0
end

-- send til alle spillere i samme instans som afsenderen
local function toSameBucket(src, event, ...)
    local b = bucket(src)
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        if bucket(id) == b then TriggerClientEvent(event, id, ...) end
    end
end

local function rp(kind)
    return function(src, args)
        if src == 0 then return end
        local text = RPChat.clean(table.concat(args, ' '), Config.MaxLength)
        if text == '' or not allowed(src) then return end
        toSameBucket(src, 'rpr_rpchat:show', src, kind, text)
    end
end

RegisterCommand('me', rp('me'), false)
RegisterCommand('do', rp('do'), false)
RegisterCommand('hvisk', rp('hvisk'), false)
RegisterCommand('raab', rp('raab'), false)
RegisterCommand('råb', rp('raab'), false)

RegisterCommand('ooc', function(src, args)
    if src == 0 then return end
    local text = RPChat.clean(table.concat(args, ' '), Config.MaxLength)
    if text == '' or not allowed(src) then return end
    TriggerClientEvent('chat:addMessage', -1, {
        color = { 160, 160, 160 },
        args = { ('[OOC] %s'):format(GetPlayerName(src) or '?'), text },
    })
end, false)

-- ===== /scenetekst =====
local scenes, nextId = {}, 1

local function countFor(src)
    local n, total = 0, 0
    for _, s in pairs(scenes) do
        total = total + 1
        if s.owner == src then n = n + 1 end
    end
    return n, total
end

local function notify(src, msg)
    TriggerClientEvent('chat:addMessage', src, { color = { 255, 120, 196 }, args = { 'Scenetekst', msg } })
end

-- klienten sender sin position, fordi serveren ikke kender den uden OneSync
RegisterNetEvent('rpr_rpchat:sceneAdd', function(text, x, y, z)
    local src = source
    if type(x) ~= 'number' or type(y) ~= 'number' or type(z) ~= 'number' then return end
    text = RPChat.clean(text, Config.Scene.MaxLength)
    if text == '' or not allowed(src) then return end
    -- med OneSync: positionen skal passe med spillerens rigtige position
    local ped = GetPlayerPed(src)
    if ped and ped ~= 0 then
        local p = GetEntityCoords(ped)
        if #(vector3(x, y, z) - p) > 5.0 then return end
    end
    local mine, total = countFor(src)
    if mine >= Config.Scene.MaxPerPlayer then
        notify(src, ('Du har allerede %d tekster. Fjern en med /fjerntekst.'):format(mine)) return
    end
    if total >= Config.Scene.MaxTotal then notify(src, 'Der er for mange tekster på serveren lige nu.') return end
    local id = nextId; nextId = nextId + 1
    scenes[id] = { id = id, owner = src, text = text, x = x, y = y, z = z, bucket = bucket(src), expires = os.time() + Config.Scene.Lifetime }
    toSameBucket(src, 'rpr_rpchat:sceneSync', scenes[id])
    notify(src, ('Tekst sat (forsvinder om %d min).'):format(math.floor(Config.Scene.Lifetime / 60)))
end)

local function removeScene(id)
    scenes[id] = nil
    TriggerClientEvent('rpr_rpchat:sceneRemove', -1, id)
end

-- /fjerntekst fjerner din nærmeste egne tekst (klienten finder den nærmeste)
RegisterNetEvent('rpr_rpchat:sceneDelete', function(id)
    local src = source
    local s = scenes[tonumber(id) or -1]
    if s and s.owner == src then removeScene(s.id) notify(src, 'Tekst fjernet.') end
end)

-- nye spillere får de aktive tekster i deres instans
RegisterNetEvent('rpr_rpchat:sceneRequest', function()
    local src = source
    local b = bucket(src)
    for _, s in pairs(scenes) do
        if s.bucket == b then TriggerClientEvent('rpr_rpchat:sceneSync', src, s) end
    end
end)

CreateThread(function()
    while true do
        Wait(30000)
        local now = os.time()
        for id, s in pairs(scenes) do if s.expires <= now then removeScene(id) end end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    last[src] = nil
    for id, s in pairs(scenes) do if s.owner == src then removeScene(id) end end
end)
