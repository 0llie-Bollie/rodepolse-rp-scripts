-- Viser /me, /do, /hvisk og /raab som 3D-tekst over spillerens hoved, kun inden for rækkevidden.
local active = {} -- [serverId] = { lines = { {text, color, untilTime} } }

local suggestions = {
    { '/me', 'Beskriv hvad din karakter gør (15 m)', 'handling' },
    { '/do', 'Beskriv hvad andre kan se (15 m)', 'beskrivelse' },
    { '/hvisk', 'Hvisk til dem lige ved siden af (3 m)', 'besked' },
    { '/råb', 'Råb, så folk længere væk kan høre det (40 m)', 'besked' },
    { '/ooc', 'Skriv uden for rollespillet (alle)', 'besked' },
    { '/scenetekst', 'Læg et kort RP-spor på stedet (30 min)', 'tekst' },
    { '/fjerntekst', 'Fjern din nærmeste scenetekst', nil },
}
for _, s in ipairs(suggestions) do
    TriggerEvent('chat:addSuggestion', s[1], s[2], s[3] and { { name = s[3], help = '' } } or {})
end

local labels = { me = 'Me', ['do'] = 'Do', hvisk = 'Hvisker', raab = 'Råber' }

local function draw3D(x, y, z, text, c, scale)
    local onScreen, sx, sy = World3dToScreen2d(x, y, z)
    if not onScreen then return end
    SetTextScale(0.0, scale or 0.34)
    SetTextFont(4)
    SetTextProportional(true)
    SetTextColour(c[1], c[2], c[3], 230)
    SetTextOutline()
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(sx, sy)
end

RegisterNetEvent('rpr_rpchat:show', function(src, kind, text)
    local range = Config.Range[kind]
    if not range then return end
    local player = GetPlayerFromServerId(src)
    if player == -1 then return end -- ikke i nærheden / ikke streamet
    local ped = GetPlayerPed(player)
    if #(GetEntityCoords(ped) - GetEntityCoords(PlayerPedId())) > range then return end

    local name = GetPlayerName(player)
    local label
    if kind == 'me' then label = ('* %s *'):format(text)
    elseif kind == 'do' then label = ('* %s (( %s ))'):format(text, name)
    elseif kind == 'hvisk' then label = ('(hvisker) %s'):format(text)
    else label = ('(råber) %s!'):format(text) end
    local color = Config.Colors[kind]

    active[src] = active[src] or { lines = {} }
    table.insert(active[src].lines, { label, color, GetGameTimer() + Config.Duration })
    while #active[src].lines > 3 do table.remove(active[src].lines, 1) end

    TriggerEvent('chat:addMessage', { color = color, args = { ('%s | %s'):format(labels[kind], name), text } })
end)

CreateThread(function()
    while true do
        local wait = 500
        local now = GetGameTimer()
        local myPos = GetEntityCoords(PlayerPedId())
        for src, data in pairs(active) do
            for i = #data.lines, 1, -1 do
                if data.lines[i][3] < now then table.remove(data.lines, i) end
            end
            local player = GetPlayerFromServerId(src)
            if #data.lines == 0 or player == -1 then
                active[src] = nil
            else
                local pos = GetEntityCoords(GetPlayerPed(player))
                if #(pos - myPos) <= 40.0 then
                    wait = 0
                    for i, line in ipairs(data.lines) do
                        draw3D(pos.x, pos.y, pos.z + 1.0 + (#data.lines - i) * 0.12, line[1], line[2])
                    end
                end
            end
        end
        Wait(wait)
    end
end)

-- ===== /scenetekst =====
local scenes = {}

RegisterCommand('scenetekst', function(_, args)
    local text = table.concat(args, ' ')
    if text == '' then
        TriggerEvent('chat:addMessage', { args = { 'Scenetekst', 'Brug: /scenetekst der ligger glasskår på jorden' } })
        return
    end
    local p = GetEntityCoords(PlayerPedId())
    TriggerServerEvent('rpr_rpchat:sceneAdd', text, p.x, p.y, p.z)
end, false)

RegisterCommand('fjerntekst', function()
    local me = GetPlayerServerId(PlayerId())
    local p = GetEntityCoords(PlayerPedId())
    local best, bestD = nil, 10.0
    for id, s in pairs(scenes) do
        local d = #(p - vector3(s.x, s.y, s.z))
        if s.owner == me and d < bestD then best, bestD = id, d end
    end
    if best then TriggerServerEvent('rpr_rpchat:sceneDelete', best)
    else TriggerEvent('chat:addMessage', { args = { 'Scenetekst', 'Ingen af dine tekster inden for 10 m.' } }) end
end, false)

RegisterNetEvent('rpr_rpchat:sceneSync', function(s) scenes[s.id] = s end)
RegisterNetEvent('rpr_rpchat:sceneRemove', function(id) scenes[id] = nil end)

CreateThread(function()
    Wait(2000)
    TriggerServerEvent('rpr_rpchat:sceneRequest')
    while true do
        local wait = 1000
        local p = GetEntityCoords(PlayerPedId())
        for _, s in pairs(scenes) do
            local d = #(p - vector3(s.x, s.y, s.z))
            if d <= Config.Scene.ViewDistance then
                wait = 0
                draw3D(s.x, s.y, s.z + 0.2, s.text, { 255, 255, 255 }, 0.32)
            end
        end
        Wait(wait)
    end
end)
