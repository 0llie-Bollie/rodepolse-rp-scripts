-- /id, /visitkort, /haandtryk, /highfive og /terning
local RANGE = 3.0 -- meter til "nærmeste spiller"

local function notify(msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, false)
end

local function nearestPlayer(maxDist)
    local me = PlayerPedId()
    local myPos = GetEntityCoords(me)
    local best, bd = nil, maxDist
    for _, p in ipairs(GetActivePlayers()) do
        local ped = GetPlayerPed(p)
        if ped ~= me then
            local d = #(GetEntityCoords(ped) - myPos)
            if d <= bd then best, bd = p, d end
        end
    end
    return best
end

local function distTo(serverId)
    local p = GetPlayerFromServerId(serverId)
    if p == -1 then return math.huge end
    return #(GetEntityCoords(GetPlayerPed(p)) - GetEntityCoords(PlayerPedId()))
end

local function offer(kind, extra)
    local p = nearestPlayer(RANGE)
    if not p then notify('Der er ingen tæt nok på dig.') return end
    TriggerServerEvent('rpr_social:offer', kind, GetPlayerServerId(p), extra)
end

RegisterCommand('id', function() offer('id') end, false)
RegisterCommand('visitkort', function(_, args) offer('card', table.concat(args, ' ')) end, false)
RegisterCommand('haandtryk', function() offer('handshake') end, false)
RegisterCommand('håndtryk', function() offer('handshake') end, false)
RegisterCommand('highfive', function() offer('highfive') end, false)

-- modtageren tjekker selv afstanden (virker også uden OneSync)
RegisterNetEvent('rpr_social:receive', function(kind, from, data)
    if distTo(from) > RANGE + 2.0 then return end
    if kind == 'id' then
        notify(('~p~ID~s~: %s'):format(data.name))
        TriggerEvent('chat:addMessage', { color = { 155, 77, 255 }, args = { 'ID', data.name } })
    elseif kind == 'card' then
        local line = data.company ~= '' and ('%s · %s'):format(data.name, data.company) or data.name
        notify(('~p~Visitkort~s~: %s'):format(line))
        TriggerEvent('chat:addMessage', { color = { 255, 120, 196 }, args = { 'Visitkort', line } })
    end
end)

-- ===== fælles animationer =====
local ANIMS = {
    handshake = { dict = 'mp_ped_interaction', a = 'handshake_guy_a', b = 'handshake_guy_b' },
    highfive  = { dict = 'mp_ped_interaction', a = 'highfive_guy_a', b = 'highfive_guy_b' },
}

RegisterNetEvent('rpr_social:anim', function(kind, role, other)
    local a = ANIMS[kind]
    if not a or (role ~= 'a' and role ~= 'b') then return end
    local p = GetPlayerFromServerId(other)
    if p == -1 then return end
    local me, them = PlayerPedId(), GetPlayerPed(p)
    if #(GetEntityCoords(me) - GetEntityCoords(them)) > RANGE + 0.5 then notify('I gik fra hinanden.') return end
    if IsPedInAnyVehicle(me, true) or IsEntityDead(me) then return end

    RequestAnimDict(a.dict)
    local t = GetGameTimer() + 3000
    while not HasAnimDictLoaded(a.dict) and GetGameTimer() < t do Wait(10) end
    if not HasAnimDictLoaded(a.dict) then return end

    TaskTurnPedToFaceEntity(me, them, 1000)
    Wait(900)
    -- afbryd, hvis den anden er gået væk imens
    if #(GetEntityCoords(me) - GetEntityCoords(them)) > RANGE + 0.5 then ClearPedTasks(me) return end
    TaskPlayAnim(me, a.dict, a[role], 8.0, -8.0, -1, 0, 0, false, false, false)
    RemoveAnimDict(a.dict)

    -- stop animationen, hvis spillerne bevæger sig fra hinanden undervejs
    local stopAt = GetGameTimer() + 4000
    while GetGameTimer() < stopAt and IsEntityPlayingAnim(me, a.dict, a[role], 3) do
        if #(GetEntityCoords(me) - GetEntityCoords(them)) > RANGE + 1.0 then ClearPedTasks(me) break end
        Wait(100)
    end
end)

-- ===== /terning =====
local dice = {} -- [serverId] = { result, until }

RegisterNetEvent('rpr_social:dice', function(from, result)
    if distTo(from) > 10.0 then return end
    result = math.floor(tonumber(result) or 0)
    if result < 1 or result > 6 then return end
    dice[from] = { result, GetGameTimer() + 5000 }
    local p = GetPlayerFromServerId(from)
    TriggerEvent('chat:addMessage', { color = { 255, 210, 90 }, args = { ('Terning | %s'):format(GetPlayerName(p)), ('slog %d'):format(result) } })
end)

local function draw3D(x, y, z, text)
    local onScreen, sx, sy = World3dToScreen2d(x, y, z)
    if not onScreen then return end
    SetTextScale(0.0, 0.4); SetTextFont(4); SetTextProportional(true)
    SetTextColour(255, 210, 90, 240); SetTextOutline(); SetTextCentre(true)
    BeginTextCommandDisplayText('STRING'); AddTextComponentSubstringPlayerName(text); EndTextCommandDisplayText(sx, sy)
end

CreateThread(function()
    while true do
        local wait = 500
        local now = GetGameTimer()
        for from, d in pairs(dice) do
            local p = GetPlayerFromServerId(from)
            if d[2] < now or p == -1 then dice[from] = nil
            else
                wait = 0
                local pos = GetEntityCoords(GetPlayerPed(p))
                draw3D(pos.x, pos.y, pos.z + 1.15, ('Terning: %d'):format(d[1]))
            end
        end
        Wait(wait)
    end
end)

CreateThread(function()
    Wait(1000)
    TriggerEvent('chat:addSuggestion', '/id', 'Vis dit RP-navn til den nærmeste spiller')
    TriggerEvent('chat:addSuggestion', '/visitkort', 'Giv dit visitkort til den nærmeste', { { name = 'firma', help = 'valgfrit, fx Pølsevognen' } })
    TriggerEvent('chat:addSuggestion', '/håndtryk', 'Giv hånd (den anden skal sige ja med F5)')
    TriggerEvent('chat:addSuggestion', '/highfive', 'Highfive (den anden skal sige ja med F5)')
    TriggerEvent('chat:addSuggestion', '/terning', 'Slå med en terning (1–6)')
end)


-- ===== ID over hovedet: hold pil ned (kan ændres i FiveM: Indstillinger -> Tastebindinger -> FiveM) =====
local ids, showIds = {}, false
local ID_DIST = 25.0 -- meter
RegisterNetEvent('rpr_social:ids', function(map)
    ids = {}
    for k, v in pairs(map or {}) do ids[tonumber(k)] = v end
end)
CreateThread(function() Wait(3000) TriggerServerEvent('rpr_social:idsRequest') end)

RegisterCommand('+rpr_ids', function() showIds = true end, false)
RegisterCommand('-rpr_ids', function() showIds = false end, false)
RegisterKeyMapping('+rpr_ids', 'Vis spiller-ID over hovedet (hold)', 'keyboard', 'DOWN')

local function draw3d(x, y, z, text)
    local onScreen, sx, sy = World3dToScreen2d(x, y, z)
    if not onScreen then return end
    SetTextScale(0.0, 0.45)
    SetTextFont(4)
    SetTextCentre(true)
    SetTextOutline()
    SetTextColour(255, 255, 255, 235)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(sx, sy)
end

CreateThread(function()
    while true do
        if showIds then
            local me = PlayerPedId()
            local mc = GetEntityCoords(me)
            for _, p in ipairs(GetActivePlayers()) do
                local ped = GetPlayerPed(p)
                local c = GetEntityCoords(ped)
                if #(c - mc) <= ID_DIST and (ped == me or HasEntityClearLosToEntity(me, ped, 17)) then
                    local id = ids[GetPlayerServerId(p)]
                    local talking = NetworkIsPlayerTalking(p)
                    draw3d(c.x, c.y, c.z + 1.05, (talking and '~b~' or '~w~') .. 'ID ' .. tostring(id or '?'))
                end
            end
            Wait(0)
        else
            Wait(150)
        end
    end
end)