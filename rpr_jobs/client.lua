-- Røde Pølse RP: budjob, regninger og forslag i chatten (klient). Serveren betaler.
local function chat(title, msg) TriggerEvent('chat:addMessage', { color = { 255, 210, 90 }, args = { title, msg } }) end
local function v3(p) return vector3(p[1], p[2], p[3]) end

-- ===== Budjob =====
RegisterCommand('budjob', function()
    if GetResourceState('rpr_guide') ~= 'started' then chat('Budjob', 'Budjobbet kræver rpr_guide.') return end
    if exports.rpr_guide:routeName() == 'Budjobbet' then chat('Budjob', 'Du er allerede i gang. /stoprute stopper.') return end
    TriggerServerEvent('rpr_jobs:budStart', 'bud')
end, false)

RegisterCommand('skraldejob', function()
    if GetResourceState('rpr_guide') ~= 'started' then chat('Skraldejob', 'Skraldejobbet kræver rpr_guide.') return end
    local r = exports.rpr_guide:routeName()
    if r then chat('Skraldejob', ('Du er allerede i gang med %s. /stoprute stopper.'):format(r)) return end
    TriggerServerEvent('rpr_jobs:budStart', 'skrald')
end, false)

-- Alle rutejob: bud og skrald som før, plus bus, mine og skov (N18/N19)
local ROUTES = {
    bud = { cfg = Config.Bud, name = 'Budjobbet', stop = 'Levering: %s', arrive = 'Pakke afleveret i %s.',
        first = function(n) return ('Du har hentet %d pakker. Kør dem ud.'):format(n) end,
        done = 'Alle pakker er leveret. Skriv /budjob for en ny tur.' },
    skrald = { cfg = Config.Skrald, name = Config.Skrald.Name, stop = 'Skraldespand: %s', arrive = 'Spanden er tømt i %s.',
        first = function() return 'Du har hentet skraldebilen. Tøm spandene.' end,
        done = 'Alle spande er tømt. Skriv /skraldejob for en ny tur.' },
}
for kind, J in pairs({ bus = Config.Bus, mine = Config.Mine, skov = Config.Skov, vaerdi = Config.Vaerdi }) do
    ROUTES[kind] = { cfg = J, name = J.Name, stop = J.StopText, arrive = J.ArriveText,
        first = function() return J.FirstText end,
        done = ('Turen er færdig. Skriv /%s for en ny tur.'):format(J.Command) }
    RegisterCommand(J.Command, function()
        if GetResourceState('rpr_guide') ~= 'started' then chat(J.Name, 'Jobbet kræver rpr_guide.') return end
        local r = exports.rpr_guide:routeName()
        if r then chat(J.Name, ('Du er allerede i gang med %s. /stoprute stopper.'):format(r)) return end
        TriggerServerEvent('rpr_jobs:budStart', kind)
    end, false)
end

-- N46: jobbil fra GTA, når man når depotet. Fjernes, når turen er slut eller stoppes.
local JOB_CARS = { bud = 'boxville2', skrald = 'trash', bus = 'bus', mine = 'tiptruck', skov = 'bison', vaerdi = 'stockade' }
local jobCar
local function removeJobCar()
    if jobCar and DoesEntityExist(jobCar) then
        if GetVehiclePedIsIn(PlayerPedId(), false) == jobCar then TaskLeaveVehicle(PlayerPedId(), jobCar, 0) Wait(1500) end
        SetEntityAsMissionEntity(jobCar, true, true)
        DeleteVehicle(jobCar)
    end
    jobCar = nil
end
local function spawnJobCar(kind)
    local model = JOB_CARS[kind]
    if not model then return end
    removeJobCar()
    local hash = GetHashKey(model)
    RequestModel(hash)
    local t = GetGameTimer() + 5000
    while not HasModelLoaded(hash) and GetGameTimer() < t do Wait(50) end
    if not HasModelLoaded(hash) then return end
    local p = GetEntityCoords(PlayerPedId())
    local ok, node, heading = GetClosestVehicleNodeWithHeading(p.x, p.y, p.z, 1, 3.0, 0)
    if not ok or #(node - p) > 40.0 then node, heading = p + vector3(3.0, 0.0, 0.0), GetEntityHeading(PlayerPedId()) end
    jobCar = CreateVehicle(hash, node.x, node.y, node.z + 0.5, heading, true, false)
    SetModelAsNoLongerNeeded(hash)
    SetVehicleOnGroundProperly(jobCar)
    SetVehicleNumberPlateText(jobCar, 'RPRJOB')
    SetVehicleDoorsLocked(jobCar, 1)
    TriggerEvent('chat:addMessage', { color = { 255, 210, 90 }, args = { 'Job', 'Din jobbil holder klar ved depotet.' } })
end

RegisterNetEvent('rpr_jobs:budRoute', function(list, radius, kind)
    local R = ROUTES[kind] or ROUTES.bud
    local J, name = R.cfg, R.name
    local stops = {}
    for i, s in ipairs(list) do
        stops[i] = {
            label = i == 1 and s.label or R.stop:format(s.label),
            text = i == 1 and R.first(#list - 1) or R.arrive:format(s.label),
            pos = v3(s.pos),
        }
    end
    exports.rpr_guide:startRoute({
        name = name, stops = stops, radius = radius,
        onArrive = function(_, index)
            if index == 1 then CreateThread(function() spawnJobCar(kind) end) end
            TriggerServerEvent('rpr_jobs:budArrive', index)
        end,
        onStop = function() TriggerServerEvent('rpr_jobs:budStop') CreateThread(removeJobCar) end,
        onDone = function() chat(name, R.done) CreateThread(function() Wait(10000) removeJobCar() end) end,
    })
    chat(name, ('Kør til %s. Du får %d kr. pr. stop. /stoprute stopper.'):format(J.Depot.label, J.PerDelivery))
end)

RegisterNetEvent('rpr_jobs:budCancel', function()
    local r = exports.rpr_guide:routeName()
    for _, R in pairs(ROUTES) do
        if r == R.name then exports.rpr_guide:stopRoute() return end
    end
end)

-- ===== Regning til nærmeste spiller =====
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

RegisterCommand('regning', function(_, args)
    local amount = tonumber(args[1])
    if not amount then chat('Regning', 'Brug: /regning beløb tekst  (til personen tættest på dig)') return end
    local target = nearestPlayer(3.0)
    if not target then chat('Regning', 'Der er ingen tæt nok på dig.') return end
    table.remove(args, 1)
    TriggerServerEvent('rpr_jobs:invoice', target, math.floor(amount), table.concat(args, ' '))
end, false)

-- ===== Dispatch (C04) =====
local names = { police = 'Politi', emergency = 'Ambulance', repair = 'Mekaniker', taxi = 'Taxa' }
RegisterNetEvent('rpr_jobs:dispatchList', function(list, pick)
    if pick then
        local a = list[pick]
        if not a then chat('Dispatch', ('Der er ingen alarm nr. %d.'):format(pick)) return end
        SetNewWaypoint(a.x + 0.0, a.y + 0.0)
        chat('Dispatch', ('GPS sat på nr. %d: %s'):format(pick, a.msg))
        return
    end
    if #list == 0 then chat('Dispatch', 'Ingen alarmer endnu.') return end
    for i, a in ipairs(list) do
        chat('Dispatch', ('%d. %s [%s] %s'):format(i, a.t, names[a.service] or a.service, a.msg))
    end
    chat('Dispatch', 'Skriv /dispatch nummer for at sætte GPS.')
end)

-- ===== N30 dispatch-skærm (F7) =====
local dpOpen = false
local function dpClose()
    if not dpOpen then return end
    dpOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'dpClose' })
end
RegisterCommand('dispatchskaerm', function()
    if dpOpen then dpClose() else TriggerServerEvent('rpr_jobs:dispatchOpen') end
end, false)
RegisterKeyMapping('dispatchskaerm', 'Job: åbn dispatch', 'keyboard', 'F7')
RegisterNetEvent('rpr_jobs:dispatchOpen', function() TriggerServerEvent('rpr_jobs:dispatchOpen') end)
RegisterNetEvent('rpr_jobs:dispatchData', function(list, open)
    if type(list) ~= 'table' then return end
    if open and not dpOpen then
        dpOpen = true
        SetNuiFocus(true, true)
    end
    if not dpOpen then return end
    local p = GetEntityCoords(PlayerPedId())
    for _, a in ipairs(list) do
        a.dist = math.floor(#(vector2(p.x, p.y) - vector2(a.x + 0.0, a.y + 0.0)))
        local s1 = GetStreetNameAtCoord(a.x + 0.0, a.y + 0.0, 0.0)
        a.street = GetStreetNameFromHashKey(s1)
        a.zone = GetLabelText(GetNameOfZone(a.x + 0.0, a.y + 0.0, 0.0))
    end
    SendNUIMessage({ action = 'dpData', list = list, names = names })
end)
RegisterNUICallback('dpGps', function(d, cb)
    local x, y = tonumber(d and d.x), tonumber(d and d.y)
    if x and y then SetNewWaypoint(x + 0.0, y + 0.0) end
    cb('ok')
end)
RegisterNUICallback('dpRespond', function(d, cb)
    TriggerServerEvent('rpr_jobs:dispatchRespond', tonumber(d and d.id))
    local x, y = tonumber(d and d.x), tonumber(d and d.y)
    if x and y then SetNewWaypoint(x + 0.0, y + 0.0) end
    cb('ok')
end)
RegisterNUICallback('dpClose', function(_, cb) dpClose() cb('ok') end)
AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() and dpOpen then SetNuiFocus(false, false) end end)

-- ===== Hospital (C07), værksted (C08/C09) og taxameter (C10) =====
local busyUntil, busyText = 0, ''

local function help(msg)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandDisplayHelp(0, false, false, -1)
end

local function bottomText(msg, y)
    SetTextFont(4) SetTextScale(0.5, 0.5) SetTextColour(255, 255, 255, 230)
    SetTextOutline() SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandDisplayText(0.5, y or 0.88)
end

RegisterNetEvent('rpr_jobs:busy', function(seconds, text)
    busyUntil, busyText = GetGameTimer() + seconds * 1000, text
end)

-- lokal NPC ved hospitalets skranke (kun på din skærm)
local nurse = nil
local function spawnNurse()
    local model = joaat('s_f_y_scrubs_01')
    RequestModel(model)
    local t = GetGameTimer() + 5000
    while not HasModelLoaded(model) and GetGameTimer() < t do Wait(50) end
    if not HasModelLoaded(model) then return end
    local p = Config.Hospital.pos
    nurse = CreatePed(4, model, p[1], p[2], p[3] - 1.0, Config.Hospital.heading or 0.0, false, false)
    SetEntityInvincible(nurse, true)
    FreezeEntityPosition(nurse, true)
    SetBlockingOfNonTemporaryEvents(nurse, true)
    SetModelAsNoLongerNeeded(model)
end

CreateThread(function()
    local wsBlip = AddBlipForCoord(Config.Workshop.pos[1], Config.Workshop.pos[2], Config.Workshop.pos[3])
    SetBlipSprite(wsBlip, 446) SetBlipColour(wsBlip, 47) SetBlipScale(wsBlip, 0.8) SetBlipAsShortRange(wsBlip, true)
    BeginTextCommandSetBlipName('STRING') AddTextComponentSubstringPlayerName(Config.Workshop.label) EndTextCommandSetBlipName(wsBlip)

    while true do
        local wait = 750
        local ped = PlayerPedId()
        local pos = GetEntityCoords(ped)
        local now = GetGameTimer()

        local hp = v3(Config.Hospital.pos)
        local dh = #(pos - hp)
        if dh < 50.0 and not nurse then spawnNurse() elseif dh > 70.0 and nurse then DeleteEntity(nurse) nurse = nil end

        if now < busyUntil then
            wait = 0
            bottomText(('%s ... %d'):format(busyText, math.ceil((busyUntil - now) / 1000)), 0.82)
        elseif not IsEntityDead(ped) then
            if dh < 2.0 then
                wait = 0
                help(('~INPUT_CONTEXT~ Bliv behandlet (%d kr., kun når ingen ambulance er på arbejde)'):format(Config.Hospital.price))
                if IsControlJustReleased(0, 38) then TriggerServerEvent('rpr_jobs:hospital') end
            else
                local wp = v3(Config.Workshop.pos)
                local dw = #(pos - wp)
                if dw < 30.0 then
                    wait = 0
                    DrawMarker(1, wp.x, wp.y, wp.z - 1.0, 0, 0, 0, 0, 0, 0, Config.Workshop.radius * 2, Config.Workshop.radius * 2, 0.4, 255, 120, 200, 60, false, false, 2, false, nil, nil, false)
                    -- i bilen åbner rpr_tuning-menuen (med reparation); her kun til fods
                    if dw < Config.Workshop.radius and (GetResourceState('rpr_tuning') ~= 'started' or not IsPedInAnyVehicle(ped, false)) then
                        help('~INPUT_CONTEXT~ Reparér bilen (stå ved den)')
                        if IsControlJustReleased(0, 38) then TriggerServerEvent('rpr_jobs:repair') end
                    end
                end
            end
        end
        Wait(wait)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and nurse and DoesEntityExist(nurse) then DeleteEntity(nurse) end
end)

-- taxameter: chaufføren tænder det, prisen vises for chauffør og passagerer
local meter = nil -- { meters, last }
local shown = nil -- { km, price, until }

RegisterCommand('taxameter', function()
    if meter then
        local km = meter.meters / 1000
        local price = math.floor(Config.Taxi.start + km * Config.Taxi.perKm)
        meter = nil
        chat('Taxameter', ('Stoppet: %.1f km = %d kr. Brug /regning %d taxatur'):format(km, price, price))
        return
    end
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 or GetPedInVehicleSeat(veh, -1) ~= ped then chat('Taxameter', 'Du skal sidde bag rattet.') return end
    meter = { meters = 0.0, last = GetEntityCoords(veh) }
    chat('Taxameter', ('Startet: %d kr. + %d kr. pr. km. /taxameter igen stopper.'):format(Config.Taxi.start, Config.Taxi.perKm))
end, false)

RegisterNetEvent('rpr_jobs:taxiShow', function(km, price)
    shown = { km = km, price = price, untilT = GetGameTimer() + 6000 }
end)

CreateThread(function()
    local lastSend = 0
    while true do
        local wait = 500
        if meter then
            wait = 0
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            if veh ~= 0 then
                local c = GetEntityCoords(veh)
                local step = #(c - meter.last)
                if step < 100.0 then meter.meters = meter.meters + step end -- spring over teleport
                meter.last = c
                local km = meter.meters / 1000
                local price = math.floor(Config.Taxi.start + km * Config.Taxi.perKm)
                bottomText(('~y~TAXAMETER~w~  %.1f km  |  %d kr.'):format(km, price), 0.93)
                if GetGameTimer() - lastSend > 5000 then
                    lastSend = GetGameTimer()
                    local list = {}
                    for seat = 0, GetVehicleMaxNumberOfPassengers(veh) - 1 do
                        local p = GetPedInVehicleSeat(veh, seat)
                        if p ~= 0 and IsPedAPlayer(p) then
                            list[#list + 1] = GetPlayerServerId(NetworkGetPlayerIndexFromPed(p))
                        end
                    end
                    if #list > 0 then TriggerServerEvent('rpr_jobs:taxiMeter', list, km, price) end
                end
            end
        elseif shown and GetGameTimer() < shown.untilT then
            wait = 0
            bottomText(('~y~TAXAMETER~w~  %.1f km  |  %d kr.'):format(shown.km, shown.price), 0.93)
        end
        Wait(wait)
    end
end)

-- ===== Fisker (C12) og kørekort (C18) =====
local fishing = false

local function fishOnce()
    if fishing then return end
    fishing = true
    local ped = PlayerPedId()
    local start = GetEntityCoords(ped)
    TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_STAND_FISHING', 0, true)
    local ends = GetGameTimer() + Config.Fish.Time * 1000
    local ok = true
    while GetGameTimer() < ends do
        Wait(0)
        bottomText(('Fisker ... %d'):format(math.ceil((ends - GetGameTimer()) / 1000)), 0.82)
        if IsEntityDead(ped) or #(GetEntityCoords(ped) - start) > 2.0 then ok = false break end
    end
    ClearPedTasks(ped)
    fishing = false
    if ok then TriggerServerEvent('rpr_jobs:fish') end
end

CreateThread(function()
    for _, s in ipairs(Config.Fish.Spots) do
        local b = AddBlipForCoord(s.pos[1], s.pos[2], s.pos[3])
        SetBlipSprite(b, 68) SetBlipColour(b, 3) SetBlipScale(b, 0.7) SetBlipAsShortRange(b, true)
        BeginTextCommandSetBlipName('STRING') AddTextComponentSubstringPlayerName('Fiskested') EndTextCommandSetBlipName(b)
    end
    local sp = Config.Fish.Seller.pos
    local sb = AddBlipForCoord(sp[1], sp[2], sp[3])
    SetBlipSprite(sb, 356) SetBlipColour(sb, 3) SetBlipScale(sb, 0.7) SetBlipAsShortRange(sb, true)
    BeginTextCommandSetBlipName('STRING') AddTextComponentSubstringPlayerName(Config.Fish.Seller.label) EndTextCommandSetBlipName(sb)
    local op = Config.License.Office.pos
    local ob = AddBlipForCoord(op[1], op[2], op[3])
    SetBlipSprite(ob, 498) SetBlipColour(ob, 0) SetBlipScale(ob, 0.7) SetBlipAsShortRange(ob, true)
    BeginTextCommandSetBlipName('STRING') AddTextComponentSubstringPlayerName('Kørekort') EndTextCommandSetBlipName(ob)

    while true do
        local wait = 750
        local ped = PlayerPedId()
        if not fishing and not IsEntityDead(ped) and not IsPedInAnyVehicle(ped, true) then
            local pos = GetEntityCoords(ped)
            for _, s in ipairs(Config.Fish.Spots) do
                if #(pos - v3(s.pos)) < Config.Fish.Radius then
                    wait = 0
                    help('~INPUT_CONTEXT~ Fisk')
                    if IsControlJustReleased(0, 38) then CreateThread(fishOnce) end
                    break
                end
            end
            if #(pos - v3(Config.Fish.Seller.pos)) < 3.0 then
                wait = 0
                help('~INPUT_CONTEXT~ Sælg al din fisk')
                if IsControlJustReleased(0, 38) then TriggerServerEvent('rpr_jobs:fishSell') end
            end
            if #(pos - v3(Config.License.Office.pos)) < 2.0 then
                wait = 0
                help(('~INPUT_CONTEXT~ Tag teoriprøven til kørekort (%d kr.)'):format(Config.License.Price))
                if IsControlJustReleased(0, 38) then TriggerServerEvent('rpr_jobs:licenseTest') end
            end
        end
        Wait(wait)
    end
end)

-- ===== Dokumenter og politiets udstedelse (C19) =====
RegisterCommand('dokumenter', function()
    TriggerServerEvent('rpr_jobs:showDocs', nearestPlayer(3.0))
end, false)

-- /tilladelse giv|inddrag vaaben|koerekort  (politi, til nærmeste spiller)
RegisterCommand('tilladelse', function(_, args)
    local action, doc = args[1], args[2]
    if doc then doc = doc:lower():gsub('å', 'aa'):gsub('ø', 'oe'):gsub('æ', 'ae') end
    if (action ~= 'giv' and action ~= 'inddrag') or (doc ~= 'vaaben' and doc ~= 'koerekort') then
        chat('Tilladelse', 'Brug: /tilladelse giv våben  eller  /tilladelse inddrag kørekort') return
    end
    local target = nearestPlayer(3.0)
    if not target then chat('Tilladelse', 'Der er ingen tæt nok på dig.') return end
    TriggerServerEvent('rpr_jobs:policeDoc', target, action, doc)
end, false)

-- ===== Bank og hæveautomater: "Tryk E" åbner Codex' bankmenu (/bank) =====
local bankPts = {}
RegisterNetEvent('rpr_jobs:bankPoints', function(list) bankPts = list or {} end)
CreateThread(function()
    Wait(4000)
    TriggerServerEvent('rpr_jobs:bankPoints')
    local cool = 0
    while true do
        local sleep = 800
        local ped = PlayerPedId()
        if #bankPts > 0 and not IsPedInAnyVehicle(ped, false) and not IsPedArmed(ped, 7) then
            local c = GetEntityCoords(ped)
            for i = 1, #bankPts do
                local p = bankPts[i]
                local d = #(c - vector3(p[1], p[2], p[3]))
                if d < 12.0 then sleep = 0 end
                if d < 1.8 then
                    -- de 8 sidste punkter er bankskranker (se vRP cfg/atms.lua)
                    local isBank = i > #bankPts - 8
                    BeginTextCommandDisplayHelp('STRING')
                    AddTextComponentSubstringPlayerName(isBank and 'Tryk ~INPUT_CONTEXT~ for at åbne banken' or 'Tryk ~INPUT_CONTEXT~ for at bruge hæveautomaten')
                    EndTextCommandDisplayHelp(0, false, false, -1)
                    if IsControlJustReleased(0, 38) and GetGameTimer() > cool then
                        cool = GetGameTimer() + 1000
                        ExecuteCommand('bank')
                    end
                    break
                end
            end
        end
        Wait(sleep)
    end
end)

-- ===== Weazel News (C24): /nyhed, /kamera og /mikrofon =====
RegisterNetEvent('rpr_jobs:news', function(msg, by)
    TriggerEvent('chat:addMessage', { color = { 230, 60, 60 }, args = { 'WEAZEL NEWS', ('%s  (%s)'):format(msg, by) } })
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostMessagetext('CHAR_LIFEINVADER', 'CHAR_LIFEINVADER', false, 1, 'Weazel News', by)
    EndTextCommandThefeedPostTicker(false, true)
end)

local prop = nil
local function holdProp(model, bone, off, rot, dict, anim)
    local ped = PlayerPedId()
    if prop then DeleteEntity(prop) prop = nil ClearPedTasks(ped) return end
    local h = joaat(model)
    RequestModel(h)
    local t = GetGameTimer() + 5000
    while not HasModelLoaded(h) and GetGameTimer() < t do Wait(50) end
    if not HasModelLoaded(h) then return end
    local c = GetEntityCoords(ped)
    prop = CreateObject(h, c.x, c.y, c.z + 0.2, true, true, false)
    AttachEntityToEntity(prop, ped, GetPedBoneIndex(ped, bone), off[1], off[2], off[3], rot[1], rot[2], rot[3], true, true, false, true, 1, true)
    SetModelAsNoLongerNeeded(h)
    RequestAnimDict(dict)
    t = GetGameTimer() + 3000
    while not HasAnimDictLoaded(dict) and GetGameTimer() < t do Wait(50) end
    TaskPlayAnim(ped, dict, anim, 2.0, 2.0, -1, 49, 0, false, false, false)
end

RegisterCommand('kamera', function()
    holdProp('prop_v_cam_01', 28422, { 0.0, 0.0, 0.0 }, { 0.0, 0.0, 0.0 }, 'missfinale_c2mcs_1', 'fin_c2_mcs_1_camman')
end, false)
RegisterCommand('mikrofon', function()
    holdProp('p_ing_microphonel_01', 60309, { 0.055, 0.05, 0.0 }, { 240.0, 0.0, 0.0 }, 'missheistdocksprep1hold_cellphone', 'hold_cellphone')
end, false)
AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and prop and DoesEntityExist(prop) then DeleteEntity(prop) end
end)

-- ===== Bødetakst (C05) =====
RegisterCommand('boedetakst', function()
    chat('Bødetakst', 'Politiet giver bøder i F9 -> Politi -> Bøde.')
    for _, f in ipairs(Config.Fines) do chat('Bødetakst', ('%s: %d kr.'):format(f[1], f[2])) end
end, false)
RegisterCommand('bødetakst', function() ExecuteCommand('boedetakst') end, false)

CreateThread(function()
    Wait(1000)
    TriggerEvent('chat:addSuggestion', '/dispatch', 'Seneste alarmer for dit job (politi, ambulance, mekaniker, taxa)', { { name = 'nummer', help = 'sæt GPS på alarmen' } })
    TriggerEvent('chat:addSuggestion', '/bødetakst', 'Vis bødetaksterne')
    TriggerEvent('chat:addSuggestion', '/taxameter', 'Start eller stop taxameteret (taxachauffør)')
    TriggerEvent('chat:addSuggestion', '/nyhed', 'Weazel News: send en nyhed til hele byen', { { name = 'tekst', help = '' } })
    TriggerEvent('chat:addSuggestion', '/kamera', 'Hold et tv-kamera (igen for at lægge det)')
    TriggerEvent('chat:addSuggestion', '/mikrofon', 'Hold en mikrofon (igen for at lægge den)')
    TriggerEvent('chat:addSuggestion', '/skraldejob', ('Start skraldejobbet (%d kr. pr. spand)'):format(Config.Skrald.PerDelivery))
    TriggerEvent('chat:addSuggestion', '/busjob', ('Kør bus i Los Santos (%d kr. pr. stop)'):format(Config.Bus.PerDelivery))
    TriggerEvent('chat:addSuggestion', '/minejob', ('Hent sten i stenbruddet (%d kr. pr. brud)'):format(Config.Mine.PerDelivery))
    TriggerEvent('chat:addSuggestion', '/værditransport', ('Kør pengebil mellem bankerne (%d kr. pr. stop)'):format(Config.Vaerdi.PerDelivery))
    TriggerEvent('chat:addSuggestion', '/skovjob', ('Fæld træer ved Paleto (%d kr. pr. træ)'):format(Config.Skov.PerDelivery))
    TriggerEvent('chat:addSuggestion', '/dokumenter', 'Vis dit kørekort og din våbentilladelse til den nærmeste')
    TriggerEvent('chat:addSuggestion', '/tilladelse', 'Politi: udsted eller inddrag til nærmeste', {
        { name = 'giv|inddrag', help = '' }, { name = 'våben|kørekort', help = '' } })
    TriggerEvent('chat:addSuggestion', '/budjob', ('Start et budjob (%d kr. pr. pakke)'):format(Config.Bud.PerDelivery))
    TriggerEvent('chat:addSuggestion', '/regning', 'Send en regning til personen tættest på dig (ambulance, mekaniker, taxa)', {
        { name = 'beløb', help = 'kr.' }, { name = 'tekst', help = 'fx reparation' } })
    TriggerEvent('chat:addSuggestion', '/112', 'Ring til politi og ambulance', { { name = 'besked', help = 'hvad er der sket?' } })
    TriggerEvent('chat:addSuggestion', '/mekaniker', 'Ring efter en mekaniker', { { name = 'besked', help = 'hvad er der galt?' } })
    TriggerEvent('chat:addSuggestion', '/taxa', 'Bestil en taxa', { { name = 'besked', help = 'hvor skal du hen?' } })
end)
