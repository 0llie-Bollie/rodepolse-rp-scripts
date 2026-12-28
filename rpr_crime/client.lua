-- Røde Pølse RP: røverier og narko (klient). Serveren tjekker tid, afstand og betaler.
local R, D = Config.Rob, Config.Drugs
local robbing = nil -- { store, ends }
local busy = false   -- i gang med pluk/pak/salg
local busyUntil, busyText = 0, ''
RegisterNetEvent('rpr_crime:busy', function(s, text) busyUntil, busyText = GetGameTimer() + s * 1000, text end)
local atm = nil      -- hæveautomat: { pos, ends }
local bank = nil     -- bankrøveri: { i, ends }

local function v3(p) return vector3(p[1], p[2], p[3]) end

local function help(msg)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandDisplayHelp(0, false, false, -1)
end

local function bottomText(msg)
    SetTextFont(4) SetTextScale(0.5, 0.5) SetTextColour(255, 255, 255, 230)
    SetTextOutline() SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandDisplayText(0.5, 0.88)
end

local function canAct(ped)
    return not IsEntityDead(ped) and not IsPedInAnyVehicle(ped, true) and not IsPauseMenuActive()
end

-- ===== Røveri =====
-- C01: kassereren rækker hænderne op, og butikkens alarm går
local ALARM = 'JEWEL_STORE_HEIST_ALARMS'
local alarmOn = false

local function stopAlarm()
    if alarmOn then StopAlarm(ALARM, true) alarmOn = false end
end

local function clerkHandsUp(storePos, ms)
    local me = PlayerPedId()
    local best, bestD = nil, 8.0
    for _, ped in ipairs(GetGamePool('CPed')) do
        if ped ~= me and not IsPedAPlayer(ped) and not IsEntityDead(ped) then
            local d = #(GetEntityCoords(ped) - storePos)
            if d < bestD then best, bestD = ped, d end
        end
    end
    if best then
        ClearPedTasks(best)
        TaskHandsUp(best, ms, me, -1, true)
        SetPedKeepTask(best, true)
    end
end

RegisterNetEvent('rpr_crime:robBegin', function(i, duration)
    robbing = { store = i, ends = GetGameTimer() + duration * 1000 }
    local p = v3(Config.Stores[i].pos)
    clerkHandsUp(p, duration * 1000)
    CreateThread(function()
        local t = GetGameTimer() + 3000
        while not PrepareAlarm(ALARM) and GetGameTimer() < t do Wait(100) end
        if robbing then StartAlarm(ALARM, true) alarmOn = true end
    end)
end)
RegisterNetEvent('rpr_crime:robEnd', function() robbing = nil stopAlarm() end)

CreateThread(function()
    while true do
        Wait(1000)
        if alarmOn and not robbing and not bank then stopAlarm() end
    end
end)

CreateThread(function()
    while true do
        local wait = 750
        local ped = PlayerPedId()
        local pos = GetEntityCoords(ped)

        if robbing then
            wait = 0
            local store = Config.Stores[robbing.store]
            local left = math.ceil((robbing.ends - GetGameTimer()) / 1000)
            if IsEntityDead(ped) then
                robbing = nil
            elseif #(pos - v3(store.pos)) > R.Radius then
                robbing = nil
                TriggerServerEvent('rpr_crime:robCancel')
            elseif left <= 0 then
                robbing = nil
                TriggerServerEvent('rpr_crime:robFinish')
            else
                bottomText(('~r~RØVERI~w~  %d sek. tilbage. Bliv i butikken.'):format(left))
            end
        else
            for i, s in ipairs(Config.Stores) do
                local d = #(pos - v3(s.pos))
                if d < 8.0 then
                    wait = 0
                    if d < R.StartDistance and canAct(ped) then
                        local armed = not R.NeedGun or IsPedArmed(ped, 4)
                        if armed then
                            help('~INPUT_CONTEXT~ Røv kassen')
                            if IsControlJustReleased(0, 38) then TriggerServerEvent('rpr_crime:robStart', i) end
                        end
                    end
                    break
                end
            end
        end
        Wait(wait)
    end
end)

-- ===== Hæveautomat (C02) og bank (C03) =====
local A, BK = Config.Atm, Config.Bank
local hacking = false
local failUntil = 0
local atmHashes = {}
for i, m in ipairs(A.Models) do atmHashes[i] = joaat(m) end

local function nearestAtm(pos)
    for _, h in ipairs(atmHashes) do
        local obj = GetClosestObjectOfType(pos.x, pos.y, pos.z, 1.3, h, false, false, false)
        if obj ~= 0 then return GetEntityCoords(obj) end
    end
end

RegisterNetEvent('rpr_crime:atmBegin', function(p, duration)
    atm = { pos = vector3(p[1], p[2], p[3]), ends = GetGameTimer() + duration * 1000 }
    TaskStartScenarioInPlace(PlayerPedId(), 'WORLD_HUMAN_WELDING', 0, true)
end)
RegisterNetEvent('rpr_crime:atmEnd', function() atm = nil ClearPedTasks(PlayerPedId()) end)

RegisterNetEvent('rpr_crime:bankBegin', function(i, duration)
    bank = { i = i, ends = GetGameTimer() + duration * 1000 }
    CreateThread(function()
        local t = GetGameTimer() + 3000
        while not PrepareAlarm(ALARM) and GetGameTimer() < t do Wait(100) end
        if bank then StartAlarm(ALARM, true) alarmOn = true end
    end)
end)
RegisterNetEvent('rpr_crime:bankEnd', function() bank = nil if not robbing then stopAlarm() end end)

-- minispil: tast pilene i rækkefølge
local ARROWS = {
    { c = 172, t = '~INPUT_CELLPHONE_UP~' }, { c = 173, t = '~INPUT_CELLPHONE_DOWN~' },
    { c = 174, t = '~INPUT_CELLPHONE_LEFT~' }, { c = 175, t = '~INPUT_CELLPHONE_RIGHT~' },
}
RegisterNetEvent('rpr_crime:bankHack', function(i, steps, seconds)
    if hacking then return end
    hacking = true
    local code = {}
    for n = 1, steps do code[n] = ARROWS[math.random(#ARROWS)] end
    local at, ok = 1, false
    local ends = GetGameTimer() + seconds * 1000
    while GetGameTimer() < ends do
        Wait(0)
        for _, a in ipairs(ARROWS) do DisableControlAction(0, a.c, true) end
        local s = ''
        for n = at, #code do s = s .. code[n].t .. ' ' end
        help(('Kode til boksen (%d sek.): %s'):format(math.ceil((ends - GetGameTimer()) / 1000), s))
        local pressed = nil
        for _, a in ipairs(ARROWS) do if IsDisabledControlJustPressed(0, a.c) then pressed = a end end
        if pressed then
            if pressed == code[at] then
                at = at + 1
                if at > #code then ok = true break end
            else break end
        end
        if IsEntityDead(PlayerPedId()) then break end
    end
    hacking = false
    if not ok then failUntil = GetGameTimer() + BK.FailWait * 1000 end
    TriggerServerEvent('rpr_crime:bankStart', i, ok)
end)

CreateThread(function()
    while true do
        local wait = 500
        local ped = PlayerPedId()
        local pos = GetEntityCoords(ped)

        if atm then
            wait = 0
            local left = math.ceil((atm.ends - GetGameTimer()) / 1000)
            if IsEntityDead(ped) then atm = nil
            elseif #(pos - atm.pos) > A.Radius then atm = nil ClearPedTasks(ped) TriggerServerEvent('rpr_crime:atmCancel')
            elseif left <= 0 then atm = nil ClearPedTasks(ped) TriggerServerEvent('rpr_crime:atmFinish')
            else bottomText(('~r~HÆVEAUTOMAT~w~  %d sek. tilbage. Bliv ved automaten.'):format(left)) end
        elseif bank then
            wait = 0
            local b = BK.Banks[bank.i]
            local left = math.ceil((bank.ends - GetGameTimer()) / 1000)
            if IsEntityDead(ped) then bank = nil
            elseif #(pos - v3(b.pos)) > BK.Radius then bank = nil TriggerServerEvent('rpr_crime:bankCancel')
            elseif left <= 0 then bank = nil TriggerServerEvent('rpr_crime:bankFinish')
            else bottomText(('~r~BANKRØVERI~w~  %d sek. tilbage. Hold banken.'):format(left)) end
        elseif not robbing and not busy and not hacking and canAct(ped) and IsPedArmed(ped, 7) then
            for i, b in ipairs(BK.Banks) do
                if #(pos - v3(b.pos)) < 1.5 then
                    wait = 0
                    if GetGameTimer() < failUntil then
                        help(('Vent %d sek. før du prøver igen.'):format(math.ceil((failUntil - GetGameTimer()) / 1000)))
                    else
                        help('~INPUT_CONTEXT~ Hack boksen')
                        if IsControlJustReleased(0, 38) then TriggerServerEvent('rpr_crime:bankCheck', i) end
                    end
                    goto done
                end
            end
            do
                local ap = nearestAtm(pos)
                if ap then
                    wait = 0
                    help('~INPUT_CONTEXT~ Brænd hæveautomaten op')
                    if IsControlJustReleased(0, 38) then TriggerServerEvent('rpr_crime:atmStart', { ap.x, ap.y, ap.z }) end
                end
            end
            ::done::
        end
        Wait(wait)
    end
end)

-- ===== Narko =====
local function doAction(seconds, scenario, label, onDone)
    if busy then return end
    busy = true
    local ped = PlayerPedId()
    local start = GetEntityCoords(ped)
    if scenario then TaskStartScenarioInPlace(ped, scenario, 0, true) end
    local ends = GetGameTimer() + seconds * 1000
    local ok = true
    while GetGameTimer() < ends do
        Wait(0)
        bottomText(('%s ... %d'):format(label, math.ceil((ends - GetGameTimer()) / 1000)))
        if IsEntityDead(ped) or #(GetEntityCoords(ped) - start) > 2.0 then ok = false break end
    end
    ClearPedTasks(ped)
    busy = false
    if ok then onDone() end
end

-- købere: lokale NPC'er (kun på din skærm), så de ikke kan skydes væk for andre
local dealerPeds = {} -- nøgle "type:i" -> ped
local TYPES = { { key = 'hash', T = D, model = 'g_m_y_ballaorig_01', pick = 'Pluk hamp' }, { key = 'coke', T = Config.Coke, model = 'g_m_y_mexgoon_01', pick = 'Pluk kokablade' } }

local function spawnDealer(key, modelName, p)
    local model = joaat(modelName)
    RequestModel(model)
    local t = GetGameTimer() + 5000
    while not HasModelLoaded(model) and GetGameTimer() < t do Wait(50) end
    if not HasModelLoaded(model) then return end
    local ped = CreatePed(4, model, p[1], p[2], p[3] - 1.0, 0.0, false, false)
    SetEntityInvincible(ped, true)
    FreezeEntityPosition(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_SMOKING', 0, true)
    SetModelAsNoLongerNeeded(model)
    dealerPeds[key] = ped
end

local function startAction(seconds, scenario, label, ...)
    local args = { ... }
    CreateThread(function()
        doAction(seconds, scenario, label, function() TriggerServerEvent('rpr_crime:drug', table.unpack(args)) end)
    end)
end

CreateThread(function()
    while true do
        local wait = 1000
        local ped = PlayerPedId()
        local pos = GetEntityCoords(ped)

        -- købere spawnes kun tæt på
        for _, ty in ipairs(TYPES) do
            for i, dl in ipairs(ty.T.Dealers) do
                local key = ty.key .. ':' .. i
                local d = #(pos - v3(dl.pos))
                if d < 60.0 and not dealerPeds[key] then spawnDealer(key, ty.model, dl.pos)
                elseif d > 80.0 and dealerPeds[key] then DeleteEntity(dealerPeds[key]) dealerPeds[key] = nil end
            end
        end

        if not busy and canAct(ped) then
            for _, ty in ipairs(TYPES) do
                local T = ty.T
                if #(pos - v3(T.Field.pos)) < T.Field.radius then
                    wait = 0
                    help('~INPUT_CONTEXT~ ' .. ty.pick)
                    if IsControlJustReleased(0, 38) then startAction(T.PickTime, 'WORLD_HUMAN_GARDENER_PLANT', 'Plukker', 'pick', nil, ty.key) end
                    break
                elseif #(pos - v3(T.Process.pos)) < T.Process.radius then
                    wait = 0
                    help(('~INPUT_CONTEXT~ Lav 1 %s (%d %s)'):format(T.BagName, T.LeavesPerBag, T.LeafName))
                    if IsControlJustReleased(0, 38) then startAction(T.ProcessTime, 'PROP_HUMAN_BUM_BIN', 'Arbejder', 'process', nil, ty.key) end
                    break
                end
                local sold = false
                for i, dl in ipairs(T.Dealers) do
                    if #(pos - v3(dl.pos)) < T.DealerRadius then
                        wait = 0
                        help('~INPUT_CONTEXT~ Sælg ' .. T.BagName)
                        if IsControlJustReleased(0, 38) then startAction(T.SellTime, nil, 'Handler', 'sell', i, ty.key) end
                        sold = true
                        break
                    end
                end
                if sold then break end
            end
            -- hvidvask (C23)
            if #(pos - v3(Config.Launder.pos)) < 2.0 then
                wait = 0
                help(('~INPUT_CONTEXT~ Vask sorte penge (du får %d %%)'):format(math.floor(Config.Launder.Rate * 100 + 0.5)))
                if IsControlJustReleased(0, 38) then TriggerServerEvent('rpr_crime:launder') end
            end
        end
        if GetGameTimer() < busyUntil then
            wait = 0
            bottomText(('%s ... %d'):format(busyText, math.ceil((busyUntil - GetGameTimer()) / 1000)))
        end
        Wait(wait)
    end
end)
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, p in pairs(dealerPeds) do if DoesEntityExist(p) then DeleteEntity(p) end end
end)

-- ===== Bander (C20): /bande, /bande optag, /bande smid, /bande forlad =====
local function nearestPlayer(maxDist)
    local pos = GetEntityCoords(PlayerPedId())
    local best, bestD = nil, maxDist
    for _, pid in ipairs(GetActivePlayers()) do
        if pid ~= PlayerId() then
            local d = #(GetEntityCoords(GetPlayerPed(pid)) - pos)
            if d < bestD then best, bestD = pid, d end
        end
    end
    return best and GetPlayerServerId(best) or nil
end

RegisterCommand('bande', function(_, args)
    local a = args[1] or 'info'
    if a == 'optag' or a == 'smid' then
        TriggerServerEvent('rpr_crime:gang', a, nearestPlayer(3.0))
    elseif a == 'forlad' or a == 'info' then
        TriggerServerEvent('rpr_crime:gang', a)
    else
        TriggerEvent('chat:addMessage', { color = { 255, 120, 200 }, args = { 'Bande', 'Brug: /bande, /bande optag, /bande smid eller /bande forlad' } })
    end
end, false)

-- ===== Bandeområder på kortet (C21) =====
local turfBlips = {}
RegisterNetEvent('rpr_crime:turfState', function(st)
    for _, b in pairs(turfBlips) do RemoveBlip(b) end
    turfBlips = {}
    for _, zn in ipairs(Config.Turf.Zones) do
        local owner = st[zn.id]
        -- ingen cirkler eller dødningehoveder på kortet (ejerens ønske); områderne findes stadig
        local _ = owner


    end
end)
CreateThread(function() Wait(3000) TriggerServerEvent('rpr_crime:turfRequest') end)
AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then for _, b in pairs(turfBlips) do RemoveBlip(b) end end
end)

-- hjælp til at rette positioner: viser hvor du står
RegisterCommand('kassepos', function()
    local c = GetEntityCoords(PlayerPedId())
    local s = ('{ %.2f, %.2f, %.2f }'):format(c.x, c.y, c.z)
    TriggerEvent('chat:addMessage', { color = { 255, 120, 200 }, args = { 'Position', s } })
    print('[rpr_crime] position: ' .. s)
end, false)

CreateThread(function()
    Wait(1000)
    TriggerEvent('chat:addSuggestion', '/kassepos', 'Vis din position (til at rette røveri- og narkosteder)')
    TriggerEvent('chat:addSuggestion', '/bande', 'Din bande. Leder: /bande optag eller /bande smid (nærmeste). /bande forlad', {
        { name = 'optag|smid|forlad', help = '' } })
end)
