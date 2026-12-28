-- Kører inde i vRP (indlæst af boot.lua via loadScript). Al betaling sker her på serveren.
local Config = load(LoadResourceFile('rpr_jobs', 'config.lua'), '@rpr_jobs/config.lua', 't', {})()
local P, B, I, C = Config.Pay, Config.Bud, Config.Invoice, Config.Calls

local function notify(src, msg) vRP.EXT.Base.remote._notify(src, msg) end
local function userOf(src) local u = vRP.users_by_source[src] return (u and u:isReady()) and u or nil end

local function posOf(src)
    local ped = GetPlayerPed(src)
    if ped and ped ~= 0 then
        local c = GetEntityCoords(ped)
        if c and (c.x ~= 0 or c.y ~= 0) then return c.x, c.y, c.z end
    end
    return vRP.EXT.Base.remote.getPosition(src)
end
local function dist(x, y, z, p) return math.sqrt((x - p[1]) ^ 2 + (y - p[2]) ^ 2 + (z - p[3]) ^ 2) end

local function clean(s, max)
    s = tostring(s or ''):gsub('%c', ' '):gsub('[~<>%^]', ''):gsub('%s+', ' '):gsub('^%s+', ''):gsub('%s+$', '')
    local ok, len = pcall(utf8.len, s)
    if not ok or not len then return (s:gsub('[\128-\255]', ''):sub(1, max)) end
    if len > max then s = s:sub(1, utf8.offset(s, max + 1) - 1) end
    return s
end

local function rpName(user)
    local id = user.identity
    if not id then return 'Ukendt' end
    return clean((id.firstname or '') .. ' ' .. (id.name or ''), 40)
end

local function jobOf(user)
    local g = user:getGroupByType('job')
    return (g and P.Groups[g]) and g or 'citizen'
end

-- ===== Løn =====
CreateThread(function()
    while true do
        Wait(P.Interval * 60 * 1000)
        for _, user in pairs(vRP.users) do
            if user:isReady() then
                local info = P.Groups[jobOf(user)]
                if info and info.amount > 0 then
                    -- N21 skat: trækkes af lønnen (ikke af kontanthjælp)
                    local tax = (jobOf(user) ~= 'citizen') and math.floor(info.amount * (P.TaxRate or 0)) or 0
                    user:giveBank(info.amount - tax)
                    if tax > 0 then
                        notify(user.source, ('Løn (%s): %d kr. - skat %d kr. = ~g~%d kr.~w~ i banken.'):format(info.label, info.amount, tax, info.amount - tax))
                    else
                        notify(user.source, ('Løn (%s): ~g~%d kr.~w~ er sat ind i banken.'):format(info.label, info.amount))
                    end
                end
            end
        end
    end
end)

-- ===== Budjob =====
local bud = {} -- source -> { stops, next, last }

local JOBS = { bud = Config.Bud, skrald = Config.Skrald, bus = Config.Bus, mine = Config.Mine, skov = Config.Skov, vaerdi = Config.Vaerdi }

RegisterNetEvent('rpr_jobs:budStart', function(kind)
    local src = source
    local B = JOBS[kind] or Config.Bud
    kind = JOBS[kind] and kind or 'bud'
    if not userOf(src) then return end
    local list = {}
    for i, a in ipairs(B.Addresses) do list[i] = a end
    for i = #list, 2, -1 do local j = math.random(i) list[i], list[j] = list[j], list[i] end
    local stops = { B.Depot }
    for i = 1, math.min(B.Deliveries, #list) do stops[#stops + 1] = list[i] end
    bud[src] = { stops = stops, next = 1, last = os.time(), cfg = B }
    TriggerClientEvent('rpr_jobs:budRoute', src, stops, B.Radius, kind)
    if B.AlertPolice then -- N14: politiet ved, at en pengebil er ude
        for _, u in pairs(vRP.users) do
            if u:isReady() and u:hasPermission('police.menu') then
                notify(u.source, ('Værditransport på vej fra %s. Hold øje.'):format(B.Depot.label))
            end
        end
    end
end)

RegisterNetEvent('rpr_jobs:budArrive', function(index)
    local src = source
    local job = bud[src]
    local user = userOf(src)
    index = tonumber(index)
    if not job or not user or index ~= job.next then return end
    local B = job.cfg
    async(function()
        local stop = job.stops[index]
        local x, y, z = posOf(src)
        if not x or dist(x, y, z, stop.pos) > B.Radius + 15.0 then return end
        local now = os.time()
        if index > 1 and now - job.last < B.MinSeconds then
            notify(src, 'Stoppet blev ikke godkendt (for hurtigt).')
            TriggerEvent('rpr_flag', src, 'rutejob: stop for hurtigt efter hinanden')
            bud[src] = nil
            TriggerClientEvent('rpr_jobs:budCancel', src)
            return
        end
        job.last = now
        job.next = index + 1
        if index > 1 then
            user:giveWallet(B.PerDelivery)
            notify(src, ('%s: ~g~%d kr.'):format(B.DoneText or 'Pakke leveret', B.PerDelivery))
        end
        if index == #job.stops then
            bud[src] = nil
            if B.Bonus > 0 then
                user:giveWallet(B.Bonus)
                notify(src, ('Hele turen klaret! Bonus: ~g~%d kr.'):format(B.Bonus))
            end
        end
    end)
end)

RegisterNetEvent('rpr_jobs:budStop', function() bud[source] = nil end)

-- ===== Regninger =====
local invoiceBusy = {}

RegisterNetEvent('rpr_jobs:invoice', function(target, amount, text)
    local src = source
    target = tonumber(target)
    amount = math.floor(tonumber(amount) or 0)
    local user, tuser = userOf(src), target and userOf(target)
    if not user or not tuser or target == src then return end
    local job = user:getGroupByType('job')
    if not job or not I.Groups[job] then notify(src, 'Kun ambulance, mekaniker, taxa og advokater kan sende regninger.') return end
    if amount < 1 or amount > I.Max then notify(src, ('Beløbet skal være mellem 1 og %d kr.'):format(I.Max)) return end
    if invoiceBusy[target] then notify(src, 'Personen har allerede en regning til svar.') return end
    text = clean(text, 60)
    if text == '' then text = 'ingen tekst' end
    async(function()
        local x1, y1, z1 = posOf(src)
        local x2, y2, z2 = posOf(target)
        if not x1 or not x2 or dist(x1, y1, z1, { x2, y2, z2 }) > I.Distance then notify(src, 'Personen er for langt væk.') return end
        invoiceBusy[target] = true
        local label = (P.Groups[job] and P.Groups[job].label) or job
        notify(src, 'Regningen er sendt. Venter på svar.')
        local ok = tuser:request(('Regning fra %s (%s): %d kr. for "%s". Betal?'):format(label, rpName(user), amount, text), I.AskTime)
        invoiceBusy[target] = nil
        if not ok then notify(src, 'Regningen blev afvist.') return end
        if not vRP.users_by_source[src] then return end
        if tuser:tryFullPayment(amount) then
            user:giveBank(amount)
            notify(target, ('Du betalte %d kr.'):format(amount))
            notify(src, ('Regningen er betalt: ~g~%d kr.~w~ i banken.'):format(amount))
        else
            notify(target, 'Du har ikke penge nok.')
            notify(src, 'Personen havde ikke penge nok.')
        end
    end)
end)

AddEventHandler('playerDropped', function()
    bud[source] = nil
    invoiceBusy[source] = nil
end)

-- ===== Opkald: /112, /mekaniker, /taxa =====
local lastCall = {}
for cmd, def in pairs(C.Commands) do
    RegisterCommand(cmd, function(src, args)
        local user = userOf(src)
        if not user then return end
        local msg = clean(table.concat(args, ' '), 100)
        if msg == '' then notify(src, ('Skriv hvad der er sket, fx /%s der er sket et uheld'):format(cmd)) return end
        local now = os.time()
        if lastCall[src] and now - lastCall[src] < C.Cooldown then
            notify(src, ('Vent %d sek. før du ringer igen.'):format(C.Cooldown - (now - lastCall[src]))) return
        end
        lastCall[src] = now
        async(function()
            local x, y, z = posOf(src)
            if not x then return end
            for _, service in ipairs(def.services) do
                vRP.EXT.Phone:sendServiceAlert(nil, service, x, y, z, ('%s: %s'):format(rpName(user), msg))
            end
            notify(src, ('Dit opkald til %s er sendt.'):format(def.label))
        end)
    end, false)
end
AddEventHandler('playerDropped', function() lastCall[source] = nil end)

-- ===== Dispatch (C04) =====
-- Vi lytter på vRP-telefonens alarmer (også dem fra vRP's egen telefon og fra rpr_crime) uden at ændre vRP's filer.
local DP = Config.Dispatch
local alerts = {} -- tjeneste -> liste (nyeste først)
local alertN = 0
local dispatchPush -- sættes længere nede
do
    local Phone = vRP.EXT.Phone
    local orig = Phone.sendServiceAlert
    function Phone:sendServiceAlert(sender, service_name, x, y, z, msg)
        if DP.Services[service_name] and x then
            local list = alerts[service_name] or {}
            alertN = alertN + 1
            table.insert(list, 1, { id = alertN, t = os.date('%H:%M'), service = service_name, msg = clean(msg, 100), x = x, y = y, z = z, resp = {} })
            while #list > DP.Keep do table.remove(list) end
            alerts[service_name] = list
            if dispatchPush then dispatchPush(service_name) end
        end
        return orig(self, sender, service_name, x, y, z, msg)
    end
end

RegisterCommand('dispatch', function(src, args)
    local user = userOf(src)
    if not user then return end
    local out, allowed = {}, false
    for service, group in pairs(DP.Services) do
        if user:hasGroup(group) then
            allowed = true
            for _, a in ipairs(alerts[service] or {}) do out[#out + 1] = a end
        end
    end
    if not allowed then notify(src, 'Kun politi, ambulance, mekaniker og taxa kan se dispatch.') return end
    if args[1] then TriggerClientEvent('rpr_jobs:dispatchList', src, out, tonumber(args[1])) return end
    TriggerClientEvent('rpr_jobs:dispatchOpen', src)
end, false)

-- N30 dispatch-skærm (F7): samme alarmer som /dispatch, med "Jeg kører" og GPS
local function dispatchFor(user)
    local out, allowed = {}, false
    for service, group in pairs(DP.Services) do
        if user:hasGroup(group) then
            allowed = true
            for _, a in ipairs(alerts[service] or {}) do
                out[#out + 1] = { id = a.id, t = a.t, service = a.service, msg = a.msg, x = a.x, y = a.y, resp = a.resp }
            end
        end
    end
    table.sort(out, function(a, b) return a.id > b.id end)
    return allowed and out or nil
end
local function sendDispatch(user, open)
    local list = dispatchFor(user)
    if not list then
        if open then notify(user.source, 'Kun politi, ambulance, mekaniker og taxa kan se dispatch.') end
        return
    end
    TriggerClientEvent('rpr_jobs:dispatchData', user.source, list, open and true or false)
end
dispatchPush = function(service)
    local group = DP.Services[service]
    for _, u in pairs(vRP.users) do
        if u:isReady() and u:hasGroup(group) then sendDispatch(u, false) end
    end
end
RegisterNetEvent('rpr_jobs:dispatchOpen', function()
    local user = userOf(source)
    if user then sendDispatch(user, true) end
end)
local respLast = {}
RegisterNetEvent('rpr_jobs:dispatchRespond', function(id)
    local src = source
    local user = userOf(src)
    if not user then return end
    local now = GetGameTimer()
    if respLast[src] and now - respLast[src] < 1000 then return end
    respLast[src] = now
    id = tonumber(id)
    for service, group in pairs(DP.Services) do
        if user:hasGroup(group) then
            for _, a in ipairs(alerts[service] or {}) do
                if a.id == id then
                    local me = rpName(user)
                    for _, r in ipairs(a.resp) do if r == me then return end end
                    if #a.resp >= 6 then return end
                    a.resp[#a.resp + 1] = me
                    for _, u in pairs(vRP.users) do
                        if u:isReady() and u:hasGroup(group) and u ~= user then notify(u.source, ('%s kører til alarm %s: %s'):format(me, a.t, a.msg)) end
                    end
                    dispatchPush(service)
                    return
                end
            end
        end
    end
end)
AddEventHandler('playerDropped', function() respLast[source] = nil end)

-- ===== Log til konsol og Discord (C26) og snydelog (C27) =====
-- Andre rpr-scripts kalder TriggerEvent('rpr_log', 'type', 'tekst'). Webhook sættes i server.cfg:
--   set rpr_log_webhook "https://discord.com/api/webhooks/..."
-- (skriv aldrig linket i en fil, der deles. server.cfg er kun på serveren)
local LOG_COLORS = { roeveri = 15158332, bank = 10038562, doed = 9807270, snyd = 16711680, job = 3066993, nyhed = 3447003 }
local flags = {} -- source -> antal mistænkelige hændelser

AddEventHandler('rpr_log', function(kind, msg)
    kind, msg = tostring(kind or 'info'), clean(msg, 300)
    print(('[rpr_log] %s: %s'):format(kind, msg))
    local embed = { title = kind, description = msg, color = LOG_COLORS[kind] or 8421504,
        footer = { text = os.date('%Y-%m-%d %H:%M:%S') } }
    local hook = GetConvar('rpr_log_webhook', '')
    if hook ~= '' then
        PerformHttpRequest(hook, function() end, 'POST', json.encode({ username = 'Røde Pølse RP', embeds = { embed } }), { ['Content-Type'] = 'application/json' })
        return
    end
    -- N24: ingen webhook? Så skriver Svend loggen i kanalen  set rpr_log_channel "KANAL-ID"
    local token, channel = GetConvar('svend_token', ''), GetConvar('rpr_log_channel', '')
    if token == '' or not channel:match('^%d+$') then return end
    PerformHttpRequest(('https://discord.com/api/v10/channels/%s/messages'):format(channel), function(code)
        if code ~= 200 then print(('[rpr_log] Svend kunne ikke skrive i log-kanalen (HTTP %s)'):format(tostring(code))) end
    end, 'POST', json.encode({ embeds = { embed }, allowed_mentions = { parse = {} } }),
        { ['Authorization'] = 'Bot ' .. token, ['Content-Type'] = 'application/json' })
end)

AddEventHandler('rpr_flag', function(src, why)
    src = tonumber(src)
    if not src then return end
    flags[src] = (flags[src] or 0) + 1
    local user = vRP.users_by_source[src]
    local who = user and ('bruger #%d'):format(user.id) or ('kilde %d'):format(src)
    TriggerEvent('rpr_log', 'snyd', ('%s: %s (%d. gang)'):format(who, clean(why, 120), flags[src]))
    if flags[src] == 5 then
        for _, a in pairs(vRP.EXT.Group:getUsersByPermission('player.kick') or {}) do
            notify(a.source, ('~r~Snydealarm:~w~ %s har 5 mistænkelige hændelser. Se konsollen.'):format(who))
        end
    end
end)
AddEventHandler('playerDropped', function() flags[source] = nil end)

-- ===== Bank- og hæveautomatpunkter (Tryk E) =====
-- Sender vRP's liste (cfg/atms.lua, inkl. bankskranker) til klienten. Selve bankmenuen er Codex' (rpr_motors /bank).
local function bankPoints()
    local out = {}
    local list = vRP.EXT.ATM and vRP.EXT.ATM.cfg and vRP.EXT.ATM.cfg.atms or {}
    for _, p in ipairs(list) do out[#out + 1] = { p[1], p[2], p[3] } end
    return out
end
RegisterNetEvent('rpr_jobs:bankPoints', function()
    TriggerClientEvent('rpr_jobs:bankPoints', source, bankPoints())
end)

-- ===== Nyheder (C24) =====
local lastNews = 0
RegisterCommand('nyhed', function(src, args)
    local user = userOf(src)
    if not user then return end
    if not user:hasGroup('news') then notify(src, 'Kun Weazel News kan sende nyheder.') return end
    local msg = clean(table.concat(args, ' '), Config.News.MaxLength)
    if msg == '' then notify(src, 'Skriv nyheden, fx /nyhed Stor brand i Sandy Shores') return end
    if os.time() - lastNews < Config.News.Cooldown then notify(src, 'Vent lidt før næste nyhed.') return end
    lastNews = os.time()
    TriggerClientEvent('rpr_jobs:news', -1, msg, rpName(user))
    TriggerEvent('rpr_log', 'nyhed', ('%s: %s'):format(rpName(user), msg))
end, false)

-- ===== Fisker (C12) =====
local F = Config.Fish
for _, c in ipairs(F.Catch) do vRP.EXT.Inventory:defineItem(c.id, c.name, 'Frisk fisk. Sælg den hos fiskehandleren.', nil, 0.5) end
local fishLast = {}

RegisterNetEvent('rpr_jobs:fish', function()
    local src = source
    local user = userOf(src)
    if not user then return end
    local now = GetGameTimer()
    if fishLast[src] and now - fishLast[src] < (F.Time - 1) * 1000 then return end
    fishLast[src] = now
    async(function()
        local x, y, z = posOf(src)
        if not x then return end
        local ok = false
        for _, s in ipairs(F.Spots) do if dist(x, y, z, s.pos) <= F.Radius + 3.0 then ok = true break end end
        if not ok then return end
        if math.random(100) <= F.NothingChance then notify(src, 'Ingen bid denne gang.') return end
        local total = 0
        for _, c in ipairs(F.Catch) do total = total + c.weight end
        local r, pick = math.random(total), F.Catch[1]
        for _, c in ipairs(F.Catch) do r = r - c.weight if r <= 0 then pick = c break end end
        if user:tryGiveItem(pick.id, 1) then notify(src, ('Du fangede en %s!'):format(pick.name:lower()))
        else notify(src, 'Du har ikke plads til flere fisk.') end
    end)
end)

RegisterNetEvent('rpr_jobs:fishSell', function()
    local src = source
    local user = userOf(src)
    if not user then return end
    async(function()
        local x, y, z = posOf(src)
        if not x or dist(x, y, z, F.Seller.pos) > 6.0 then return end
        local pay, count = 0, 0
        for _, c in ipairs(F.Catch) do
            local n = user:getItemAmount(c.id)
            if n > 0 and user:tryTakeItem(c.id, n) then pay = pay + n * c.price count = count + n end
        end
        if count == 0 then notify(src, 'Du har ingen fisk at sælge.') return end
        user:giveWallet(pay)
        notify(src, ('Du solgte %d fisk for ~g~%d kr.'):format(count, pay))
    end)
end)
AddEventHandler('playerDropped', function() fishLast[source] = nil end)

-- ===== Kørekort (C18), våbentilladelse (C19) og /dokumenter =====
local L = Config.License
vRP.EXT.Inventory:defineItem('rpr_koerekort', 'Kørekort', 'Dit kørekort. Vis det med /dokumenter.', nil, 0.01)
vRP.EXT.Inventory:defineItem('rpr_vaabentilladelse', 'Våbentilladelse', 'Udstedt af politiet. Vis den med /dokumenter.', nil, 0.01)
local testing, failedAt = {}, {}

RegisterNetEvent('rpr_jobs:licenseTest', function()
    local src = source
    local user = userOf(src)
    if not user or testing[src] then return end
    async(function()
        local x, y, z = posOf(src)
        if not x or dist(x, y, z, L.Office.pos) > 4.0 then return end
        if user:getItemAmount('rpr_koerekort') > 0 then notify(src, 'Du har allerede et kørekort.') return end
        if failedAt[user.id] and os.time() - failedAt[user.id] < L.Retry then
            notify(src, ('Du dumpede for nylig. Prøv igen om %d min.'):format(math.ceil((L.Retry - (os.time() - failedAt[user.id])) / 60))) return
        end
        if not user:tryFullPayment(L.Price) then notify(src, ('Prøven koster %d kr.'):format(L.Price)) return end
        testing[src] = true
        notify(src, ('Teoriprøve: %d spørgsmål. Svar ja med F5 og nej med F6.'):format(L.Ask))
        local qs = {}
        for i, q in ipairs(L.Questions) do qs[i] = q end
        for i = #qs, 2, -1 do local j = math.random(i) qs[i], qs[j] = qs[j], qs[i] end
        local right = 0
        for n = 1, math.min(L.Ask, #qs) do
            if not vRP.users_by_source[src] then testing[src] = nil return end
            local answer = user:request(('Spørgsmål %d: %s'):format(n, qs[n][1]), 20)
            if (answer and true or false) == qs[n][2] then right = right + 1 end
        end
        testing[src] = nil
        if right >= L.Pass then
            user:tryGiveItem('rpr_koerekort', 1)
            notify(src, ('~g~Bestået!~w~ %d af %d rigtige. Du har fået dit kørekort.'):format(right, L.Ask))
        else
            failedAt[user.id] = os.time()
            notify(src, ('~r~Dumpet.~w~ %d af %d rigtige. Du skal have %d rigtige.'):format(right, L.Ask, L.Pass))
        end
    end)
end)
AddEventHandler('playerDropped', function() testing[source] = nil end)

local DOCS = { koerekort = 'rpr_koerekort', vaaben = 'rpr_vaabentilladelse' }

-- politiet udsteder eller inddrager over for den nærmeste spiller
RegisterNetEvent('rpr_jobs:policeDoc', function(target, action, doc)
    local src = source
    target = tonumber(target)
    local user, tuser = userOf(src), target and userOf(target)
    local item = DOCS[doc]
    if not user or not tuser or not item or target == src then return end
    if not user:hasGroup('police') then notify(src, 'Kun politiet kan det.') return end
    async(function()
        local x1, y1, z1 = posOf(src)
        local x2, y2, z2 = posOf(target)
        if not x1 or not x2 or dist(x1, y1, z1, { x2, y2, z2 }) > 4.0 then notify(src, 'Personen er for langt væk.') return end
        local name = doc == 'vaaben' and 'våbentilladelse' or 'kørekort'
        if action == 'giv' then
            if tuser:getItemAmount(item) > 0 then notify(src, ('Personen har allerede en %s.'):format(name)) return end
            tuser:tryGiveItem(item, 1)
            notify(src, ('Du udstedte en %s til %s.'):format(name, rpName(tuser)))
            notify(target, ('Politiet har udstedt en %s til dig.'):format(name))
        elseif action == 'inddrag' then
            local n = tuser:getItemAmount(item)
            if n < 1 or not tuser:tryTakeItem(item, n) then notify(src, ('Personen har ingen %s.'):format(name)) return end
            notify(src, ('Du inddrog %ss %s.'):format(rpName(tuser), name))
            notify(target, ('Politiet har inddraget dit %s.'):format(name))
        end
    end)
end)

-- vis dine dokumenter for den nærmeste (eller kun dig selv)
RegisterNetEvent('rpr_jobs:showDocs', function(target)
    local src = source
    local user = userOf(src)
    if not user then return end
    target = tonumber(target)
    async(function()
        local has = {}
        if user:getItemAmount('rpr_koerekort') > 0 then has[#has + 1] = 'Kørekort' end
        if user:getItemAmount('rpr_vaabentilladelse') > 0 then has[#has + 1] = 'Våbentilladelse' end
        local msg = ('%s viser: %s'):format(rpName(user), #has > 0 and table.concat(has, ', ') or 'ingen dokumenter')
        notify(src, msg)
        if target and target ~= src and userOf(target) then
            local x1, y1, z1 = posOf(src)
            local x2, y2, z2 = posOf(target)
            if x1 and x2 and dist(x1, y1, z1, { x2, y2, z2 }) <= 4.0 then notify(target, msg) end
        end
    end)
end)

-- ===== Hospital (C07), værksted (C08/C09) og taxameter (C10) =====
local HS, WS = Config.Hospital, Config.Workshop
local working = {} -- source -> true, mens en handling står på

local function groupCount(name)
    local n = 0
    for _ in pairs(vRP.EXT.Group:getUsersByGroup(name) or {}) do n = n + 1 end
    return n
end

RegisterNetEvent('rpr_jobs:hospital', function()
    local src = source
    local user = userOf(src)
    if not user or working[src] then return end
    async(function()
        local x, y, z = posOf(src)
        if not x or dist(x, y, z, HS.pos) > 4.0 then return end
        if groupCount('emergency') > 0 then
            notify(src, 'Der er ambulancefolk på arbejde. Ring /112, så kommer de.') return
        end
        if not user:tryFullPayment(HS.price) then notify(src, ('Det koster %d kr. Du har ikke penge nok.'):format(HS.price)) return end
        working[src] = true
        notify(src, ('Du betalte %d kr. Lægen tager sig af dig.'):format(HS.price))
        TriggerClientEvent('rpr_jobs:busy', src, HS.time, 'Bliver behandlet')
        SetTimeout(HS.time * 1000, function()
            working[src] = nil
            if not vRP.users_by_source[src] then return end
            vRP.EXT.PlayerState.remote._setHealth(src, 200)
            notify(src, 'Du er helet. God bedring!')
        end)
    end)
end)

RegisterNetEvent('rpr_jobs:repair', function()
    local src = source
    local user = userOf(src)
    if not user or working[src] then return end
    async(function()
        local x, y, z = posOf(src)
        if not x or dist(x, y, z, WS.pos) > WS.radius + 5.0 then return end
        local mech = user:hasGroup('repair')
        local time = WS.mechTime
        if not mech then
            if groupCount('repair') > 0 then notify(src, 'Der er mekanikere på arbejde. Ring /mekaniker.') return end
            if not user:tryFullPayment(WS.npcPrice) then notify(src, ('Reparation koster %d kr. Du har ikke penge nok.'):format(WS.npcPrice)) return end
            notify(src, ('Du betalte %d kr. Værkstedet reparerer bilen.'):format(WS.npcPrice))
            time = WS.npcTime
        end
        working[src] = true
        TriggerClientEvent('rpr_jobs:busy', src, time, mech and 'Reparerer' or 'Værkstedet reparerer')
        if mech then vRP.EXT.Base.remote._playAnim(src, false, { task = 'WORLD_HUMAN_WELDING' }, false) end
        SetTimeout(time * 1000, function()
            working[src] = nil
            if not vRP.users_by_source[src] then return end
            if mech then vRP.EXT.Base.remote._stopAnim(src, false) end
            vRP.EXT.Garage.remote._fixNearestVehicle(src, 7)
            notify(src, 'Bilen er repareret.')
        end)
    end)
end)

RegisterNetEvent('rpr_jobs:taxiMeter', function(passengers, km, price)
    local src = source
    local user = userOf(src)
    if not user or not user:hasGroup('taxi') or type(passengers) ~= 'table' then return end
    km, price = tonumber(km) or 0, math.floor(tonumber(price) or 0)
    for n, id in ipairs(passengers) do
        if n > 4 then break end
        id = tonumber(id)
        if id and id ~= src and vRP.users_by_source[id] then TriggerClientEvent('rpr_jobs:taxiShow', id, km, price) end
    end
end)

AddEventHandler('playerDropped', function() working[source] = nil end)

-- ===== Hospitalsregning og daglig bonus (C17) =====
local function dailyBonus(user)
    if (Config.DailyBonus or 0) <= 0 or not user.cdata then return end
    local today = os.date('%Y-%m-%d')
    if user.cdata.rpr_daily == today then return end
    user.cdata.rpr_daily = today
    user:giveBank(Config.DailyBonus)
    notify(user.source, ('Dagens bonus: ~g~%d kr.~w~ er sat ind i banken. Velkommen tilbage!'):format(Config.DailyBonus))
end

local died = {}
local Ext = class('RprJobs', vRP.Extension)
Ext.event = {}
function Ext.event:playerDeath(user)
    TriggerEvent('rpr_log', 'doed', ('Bruger #%d (%s) døde'):format(user.id, rpName(user)))
    died[user.id] = true
    bud[user.source] = nil
end
function Ext.event:playerSpawn(user, first_spawn)
    if first_spawn then SetTimeout(5000, function() if user:isReady() then dailyBonus(user) end end) end
    if not died[user.id] then return end
    died[user.id] = nil
    if first_spawn or Config.HospitalBill <= 0 then return end
    local bank = user:getBank()
    local bill = math.min(Config.HospitalBill, math.max(0, bank))
    if bill > 0 then user:setBank(bank - bill) end
    notify(user.source, ('Hospitalsregning: %d kr. er trukket fra banken.'):format(bill))
end
function Ext.event:characterUnload(user) died[user.id] = nil end
vRP:registerExtension(Ext)
