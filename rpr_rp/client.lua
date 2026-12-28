-- Røde Pølse RP (rpr_rp) klient: kommandoer og AFK-tjek. Serveren bestemmer alt.
local function chat(title, msg) TriggerEvent('chat:addMessage', { color = { 255, 210, 90 }, args = { title, msg } }) end

local function nearestPlayer(maxDist)
    local me = PlayerPedId()
    local pos = GetEntityCoords(me)
    local best, bestD = nil, maxDist
    for _, pid in ipairs(GetActivePlayers()) do
        if pid ~= PlayerId() then
            local d = #(GetEntityCoords(GetPlayerPed(pid)) - pos)
            if d < bestD then best, bestD = pid, d end
        end
    end
    return best and GetPlayerServerId(best) or nil
end

-- N03 efterlysning (politi). ID er karakter-ID'et, som man ser over hovedet med pil ned og i HUD'en.
local function efterlys(_, args)
    local id = tonumber(args[1])
    if not id then chat('Efterlysning', 'Brug: /efterlys ID grund') return end
    table.remove(args, 1)
    TriggerServerEvent('rpr_rp:wanted', 'add', id, table.concat(args, ' '))
end
RegisterCommand('efterlys', efterlys, false)
RegisterCommand('efterlysninger', function() TriggerServerEvent('rpr_rp:wanted', 'list') end, false)
local function fjern(_, args)
    local id = tonumber(args[1])
    if not id then chat('Efterlysning', 'Brug: /fjernefterlysning ID') return end
    TriggerServerEvent('rpr_rp:wanted', 'remove', id)
end
RegisterCommand('fjernefterlysning', fjern, false)

-- N04 ID-kort til den nærmeste
RegisterCommand('visid', function() TriggerServerEvent('rpr_rp:showId', nearestPlayer(3.0)) end, false)
RegisterCommand('idkort', function() ExecuteCommand('visid') end, false)

-- N16 lotto
RegisterCommand('lod', function(_, args) TriggerServerEvent('rpr_rp:lotto', tonumber(args[1]) or 0) end, false)
RegisterCommand('lotto', function() TriggerServerEvent('rpr_rp:lotto', 0) end, false)

-- N22 AFK: står man helt stille (og ikke rører noget) i Config.AfkMinutes, sendes man ud
CreateThread(function()
    local last, still, warned = nil, 0, false
    while true do
        Wait(30000)
        local pos = GetEntityCoords(PlayerPedId())
        local moved = not last or #(pos - last) > 1.0 or IsControlPressed(0, 1) or IsControlPressed(0, 2)
        last = pos
        if moved then
            still, warned = 0, false
        else
            still = still + 30
            local left = Config.AfkMinutes * 60 - still
            if left <= 120 and not warned then
                warned = true
                chat('AFK', 'Du har ikke bevæget dig længe. Bevæg dig, ellers bliver du sendt ud om 2 minutter.')
            end
            if left <= 0 then TriggerServerEvent('rpr_rp:afk') still = 0 end
        end
    end
end)

-- N20 jagt: dyr, du selv har skudt i jagtområdet, kan flås med E
local function help(text)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayHelp(0, false, false, -1)
end
CreateThread(function()
    local H = Config.Hunt
    local zone = vector3(H.Zone.pos[1], H.Zone.pos[2], H.Zone.pos[3])
    local skinning = false
    while true do
        local wait = 1500
        local me = PlayerPedId()
        local pos = GetEntityCoords(me)
        if not skinning and #(pos.xy - zone.xy) < H.Zone.radius and not IsPedInAnyVehicle(me, false) then
            wait = 500
            local best, bestD = nil, 2.5
            for _, ped in ipairs(GetGamePool('CPed')) do
                if ped ~= me and not IsPedHuman(ped) and IsEntityDead(ped) and GetPedSourceOfDeath(ped) == me then
                    local d = #(GetEntityCoords(ped) - pos)
                    if d < bestD then best, bestD = ped, d end
                end
            end
            if best then
                wait = 0
                help('Tryk ~INPUT_CONTEXT~ for at flå dyret')
                if IsControlJustPressed(0, 38) then
                    skinning = true
                    TaskStartScenarioInPlace(me, 'CODE_HUMAN_MEDIC_KNEEL', 0, true)
                    local done = true
                    if GetResourceState('rpr_ui') == 'started' then
                        done = exports.rpr_ui:progress('Flår dyret', H.SkinTime * 1000, { canCancel = true, disableMovement = true })
                    else
                        Wait(H.SkinTime * 1000)
                    end
                    ClearPedTasks(me)
                    if done and DoesEntityExist(best) then
                        SetEntityAsMissionEntity(best, true, true)
                        DeleteEntity(best)
                        TriggerServerEvent('rpr_rp:skin')
                    end
                    skinning = false
                end
            end
        end
        Wait(wait)
    end
end)

-- N32 bevidstløs-skærm: nedtælling, giv op (vRP's mellemrum) og nødsignal til EMS (G)
CreateThread(function()
    local C = Config.Coma
    local since, shown, lastSos, lastUi = nil, false, -999999, 0
    while true do
        local ped = PlayerPedId()
        local hp = GetEntityHealth(ped)
        local inComa = hp > 0 and hp <= C.Threshold and not IsEntityDead(ped)
        if inComa then
            since = since or GetGameTimer()
            local passed = (GetGameTimer() - since) / 1000
            local left = math.max(0, math.floor(C.MaxMinutes * 60 - passed))
            local canGiveUp = passed >= C.MinMinutes * 60
            local sosIn = math.max(0, math.ceil(C.SosCooldown - (GetGameTimer() - lastSos) / 1000))
            if GetGameTimer() - lastUi > 250 then
                lastUi = GetGameTimer()
                SendNUIMessage({ action = 'coma', left = left, giveUp = canGiveUp, sos = sosIn })
            end
            shown = true
            if IsControlJustPressed(0, 47) and sosIn == 0 then -- G
                lastSos = GetGameTimer()
                TriggerServerEvent('rpr_rp:sos')
            end
            Wait(0)
        else
            if shown then SendNUIMessage({ action = 'comaEnd' }) shown = false end
            since = nil
            Wait(500)
        end
    end
end)

-- N40 scoreboard: hold Home nede
local scoreOpen = false
RegisterCommand('+rpr_score', function()
    scoreOpen = true
    TriggerServerEvent('rpr_rp:score')
end, false)
RegisterCommand('-rpr_score', function()
    scoreOpen = false
    SendNUIMessage({ action = 'hide' })
end, false)
RegisterKeyMapping('+rpr_score', 'Scoreboard (hold nede)', 'keyboard', 'HOME')
RegisterNetEvent('rpr_rp:score', function(data)
    if scoreOpen then SendNUIMessage({ action = 'show', data = data }) end
end)

CreateThread(function()
    Wait(1000)
    TriggerEvent('chat:addSuggestion', '/efterlys', 'Politi: efterlys en person', { { name = 'ID', help = 'vRP-ID' }, { name = 'grund', help = '' } })
    TriggerEvent('chat:addSuggestion', '/efterlysninger', 'Politi: se alle efterlysninger')
    TriggerEvent('chat:addSuggestion', '/fjernefterlysning', 'Politi: fjern en efterlysning', { { name = 'ID', help = 'vRP-ID' } })
    TriggerEvent('chat:addSuggestion', '/visid', 'Vis dit ID-kort til den nærmeste')
    TriggerEvent('chat:addSuggestion', '/lod', ('Køb lod i ugens lotto (%d kr. pr. lod)'):format(Config.Lotto.Price), { { name = 'antal', help = '1-' .. Config.Lotto.MaxPerPerson } })
    TriggerEvent('chat:addSuggestion', '/lotto', 'Se puljen og dine lodder')
end)

-- N31 ID-kort som et kort med foto (vises 8 sek.)
local cardShot
RegisterNetEvent('rpr_rp:idcard', function(card)
    if type(card) ~= 'table' then return end
    local photo
    local pl = GetPlayerFromServerId(tonumber(card.owner) or -1)
    if pl ~= -1 then
        if cardShot then UnregisterPedheadshot(cardShot) cardShot = nil end
        local shot = RegisterPedheadshot(GetPlayerPed(pl))
        local t = 0
        while not IsPedheadshotReady(shot) and t < 40 do Wait(50) t = t + 1 end
        if IsPedheadshotReady(shot) and IsPedheadshotValid(shot) then
            local txd = GetPedheadshotTxdString(shot)
            photo = 'https://nui-img/' .. txd .. '/' .. txd
            cardShot = shot
        else
            UnregisterPedheadshot(shot)
        end
    end
    card.owner = nil
    SendNUIMessage({ action = 'idcard', card = card, photo = photo })
    local mine = cardShot
    SetTimeout(8500, function()
        if cardShot and cardShot == mine then UnregisterPedheadshot(cardShot) cardShot = nil end
    end)
end)
-- ===== Våbenhandleren: grøn cirkel, tryk E =====
local gunsPos = nil
RegisterNetEvent('rpr_rp:gunsPos', function(p) if type(p) == 'table' then gunsPos = vector3(p[1], p[2], p[3]) end end)
CreateThread(function()
    while true do
        local wait = 1000
        if gunsPos then
            local ped = PlayerPedId()
            local d = #(GetEntityCoords(ped) - gunsPos)
            if d < 20.0 then
                wait = 0
                DrawMarker(25, gunsPos.x, gunsPos.y, gunsPos.z - 0.97, 0, 0, 0, 0, 0, 0, 1.6, 1.6, 1.0, 40, 200, 80, 170, false, false, 2, false, nil, nil, false)
                if d < 1.6 and not IsPedInAnyVehicle(ped, false) then
                    BeginTextCommandDisplayHelp('STRING')
                    AddTextComponentSubstringPlayerName('Tryk ~INPUT_CONTEXT~ for at handle med våbenhandleren')
                    EndTextCommandDisplayHelp(0, false, false, -1)
                    if IsControlJustReleased(0, 38) then TriggerServerEvent('rpr_rp:gunsOpen') end
                end
            end
        end
        Wait(wait)
    end
end)
-- ===== NPC'er har ingen våben (ejerens ønske) =====
CreateThread(function()
    while true do
        for _, ped in ipairs(GetGamePool('CPed')) do
            if not IsPedAPlayer(ped) and DoesEntityExist(ped) then
                if GetSelectedPedWeapon(ped) ~= GetHashKey('WEAPON_UNARMED') or IsPedArmed(ped, 7) then RemoveAllPedWeapons(ped, true) end
                SetPedDropsWeaponsWhenDead(ped, false)
            end
        end
        Wait(1500)
    end
end)