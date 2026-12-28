-- Røde Pølse RP (rpr_rp): kører inde i vRP (loadScript).
-- N03 efterlysning · N04 ID-kort · N16 lotteri · N22 AFK-kick · N23 annonceringer · N24 Discord-log
local RES = 'rpr_rp'
local env = {}
load(LoadResourceFile(RES, 'config.lua'), '@' .. RES .. '/config.lua', 't', env)()
local Config = env.Config

-- N41: Røde Pølse-notifikationer via rpr_ui (vRP's egen, hvis rpr_ui ikke kører)
local function notify(src, msg, kind)
    if GetResourceState('rpr_ui') == 'started' then TriggerClientEvent('rpr_ui:notify', src, msg, kind or 'info')
    else vRP.EXT.Base.remote._notify(src, msg) end
end
local function chat(src, title, msg, color)
    TriggerClientEvent('chat:addMessage', src, { color = color or { 255, 90, 90 }, args = { title, msg } })
end
local function userOf(src)
    local u = vRP.users_by_source[src]
    if u and u:isReady() then return u end
end
local function nameOf(u)
    local id = u.identity
    if id then return ('%s %s'):format(id.firstname or '?', id.name or '?') end
    return 'ukendt'
end
local function clean(s, n)
    s = tostring(s or ''):gsub('[%c<>]', ''):gsub('^%s+', ''):gsub('%s+$', '')
    return s:sub(1, n or 80)
end
local function kr(n)
    local s = tostring(math.floor(n))
    while true do local r, k = s:gsub('^(-?%d+)(%d%d%d)', '%1.%2') s = r if k == 0 then break end end
    return s .. ' kr.'
end
local function isPolice(u) return u:hasGroup('superadmin') or u:hasPermission(Config.PolicePerm) end
local function forPolice(fn)
    for _, u in pairs(vRP.users) do if u:isReady() and isPolice(u) then fn(u) end end
end

-- ===== N24 log: bruger den fælles rpr_log (rpr_jobs), som nu også kan skrives af Svend =====
local function log(kind, text) TriggerEvent('rpr_log', kind, text) end

-- ===== N03 efterlysning =====
local wanted = {} -- cid -> { name, reason, by, time }
local function saveWanted() vRP:setSData('rpr:wanted', json.encode(wanted)) end
CreateThread(function()
    Wait(2000)
    async(function()
        local raw = vRP:getSData('rpr:wanted')
        local ok, data = pcall(json.decode, raw or '')
        if ok and type(data) == 'table' then
            for k, v in pairs(data) do wanted[tonumber(k) or k] = v end
        end
    end)
end)

-- ID = karakter-ID (det man ser over hovedet og i HUD'en)
local function byCid(n)
    n = tonumber(n)
    if not n then return nil end
    for _, u in pairs(vRP.users) do if u.cid == n and u:isReady() then return u end end
end

RegisterNetEvent('rpr_rp:wanted', function(action, target, reason)
    local src = source
    local me = userOf(src)
    if not me then return end
    if not isPolice(me) then return notify(src, 'Kun politiet kan bruge efterlysninger.') end
    if action == 'list' then
        local n = 0
        for cid, w in pairs(wanted) do
            n = n + 1
            chat(src, '🚨 Efterlyst', ('%s (figur %s): %s · af %s, %s'):format(w.name, tostring(cid), w.reason, w.by, os.date('%d/%m %H:%M', w.time)))
        end
        if n == 0 then chat(src, '🚨 Efterlysninger', 'Ingen er efterlyst lige nu.', { 120, 200, 120 }) end
        return
    end
    local tu = byCid(target)
    if not tu or not tu:isReady() then return notify(src, 'Ingen spiller med det ID i byen.') end
    if action == 'add' then
        reason = clean(reason, 80)
        if reason == '' then return notify(src, 'Skriv en grund: /efterlys ID grund') end
        wanted[tu.cid] = { name = nameOf(tu), reason = reason, by = nameOf(me), time = os.time() }
        saveWanted()
        forPolice(function(p) chat(p.source, '🚨 Efterlysning', ('%s (ID %d) er efterlyst: %s'):format(nameOf(tu), tu.cid, reason)) end)
        log('efterlysning', ('%s (ID %d) efterlyst af %s (ID %d): %s'):format(nameOf(tu), tu.cid, nameOf(me), me.cid, reason))
    elseif action == 'remove' then
        if not wanted[tu.cid] then return notify(src, 'Personen er ikke efterlyst.') end
        wanted[tu.cid] = nil
        saveWanted()
        forPolice(function(p) chat(p.source, '🚨 Efterlysning', ('%s (ID %d) er ikke længere efterlyst.'):format(nameOf(tu), tu.cid), { 120, 200, 120 }) end)
        log('efterlysning', ('%s (ID %d) fjernet af %s (ID %d)'):format(nameOf(tu), tu.cid, nameOf(me), me.cid))
    end
end)

-- ===== N29 politi-MDT (skærmen ligger i rpr_mdt) =====
local mdtLast = {}
local function mdtWanted()
    local list = {}
    for cid, w in pairs(wanted) do
        local online
        for _, u in pairs(vRP.users) do if u.cid == cid and u:isReady() then online = u.cid end end
        list[#list + 1] = { name = w.name, reason = w.reason, by = w.by, time = os.date('%d/%m %H:%M', w.time), id = online }
    end
    table.sort(list, function(a, b) return a.time > b.time end)
    return list
end
local function mdtSend(src, extra)
    local data = extra or {}
    data.wanted = mdtWanted()
    TriggerClientEvent('rpr_rp:mdtData', src, data)
end
RegisterNetEvent('rpr_rp:mdtOpen', function()
    local src = source
    local me = userOf(src)
    if not me then return end
    if not isPolice(me) then return notify(src, 'MDT er kun for politiet.', 'error') end
    mdtSend(src, { open = true, officer = nameOf(me) })
end)
RegisterNetEvent('rpr_rp:mdtLookup', function(id)
    local src = source
    local me = userOf(src)
    if not me or not isPolice(me) then return end
    local now = GetGameTimer()
    if mdtLast[src] and now - mdtLast[src] < 500 then return end
    mdtLast[src] = now
    local tu = byCid(id)
    if not tu or not tu:isReady() then return mdtSend(src, { person = false }) end
    async(function()
        local idn = tu.identity or {}
        local recs = {}
        for i = math.max(1, #(tu.police_records or {}) - 29), #(tu.police_records or {}) do recs[#recs + 1] = tostring(tu.police_records[i]) end
        local w = wanted[tu.cid]
        mdtSend(src, { person = {
            id = tu.cid, name = nameOf(tu), age = idn.age, phone = idn.phone, reg = idn.registration,
            height = tonumber(vRP:getCData(tu.cid, 'rpr:height')),
            license = tu:getItemAmount('rpr_koerekort') > 0, gun = tu:getItemAmount('rpr_vaabentilladelse') > 0,
            wanted = w and w.reason or false, records = recs,
        } })
    end)
end)
RegisterNetEvent('rpr_rp:mdtRecord', function(id, text)
    local src = source
    local me = userOf(src)
    if not me or not isPolice(me) then return end
    local tu = byCid(id)
    text = clean(text, 160)
    if not tu or not tu:isReady() or text == '' or not tu.insertPoliceRecord then return end
    tu:insertPoliceRecord(('%s · %s (%s)'):format(os.date('%d/%m %H:%M'), text, nameOf(me)))
    log('register', ('%s (ID %d) skrev i registret for %s (ID %d): %s'):format(nameOf(me), me.cid, nameOf(tu), tu.cid, text))
    notify(src, 'Skrevet i registret.', 'success')
end)
AddEventHandler('playerDropped', function() mdtLast[source] = nil end)

-- ===== N32 nødsignal fra bevidstløs spiller =====
local sosLast = {}
RegisterNetEvent('rpr_rp:sos', function()
    local src = source
    local u = userOf(src)
    if not u then return end
    local now = os.time()
    if sosLast[u.id] and now - sosLast[u.id] < Config.Coma.SosCooldown then return end
    sosLast[u.id] = now
    async(function()
    if not vRP.EXT.Survival.remote.isInComa(src) then return end
    local ped = GetPlayerPed(src)
    local c = ped ~= 0 and GetEntityCoords(ped) or nil
    local n = 0
    for _, e in pairs(vRP.users) do
        if e:isReady() and (e:hasPermission('emergency.service') or e:hasGroup('emergency')) then
            n = n + 1
            chat(e.source, '🚑 Nødsignal', ('%s (ID %d) er bevidstløs og har brug for hjælp.%s'):format(nameOf(u), u.id, c and ' GPS er sat.' or ''), { 255, 120, 120 })
            if c then vRP.EXT.Map.remote._setGPS(e.source, c.x, c.y) end
        end
    end
    notify(src, n > 0 and ('Nødsignal sendt til %d fra EMS.'):format(n) or 'Ingen fra EMS er i tjeneste lige nu. Prøv igen senere.', n > 0 and 'success' or 'warn')
    end)
end)

-- ===== N04 ID-kort =====
RegisterNetEvent('rpr_rp:showId', function(target)
    local src = source
    local me = userOf(src)
    target = tonumber(target)
    if not me or (target and not userOf(target)) then return end
    if target then
        local a, b = GetPlayerPed(src), GetPlayerPed(target)
        if a == 0 or b == 0 or #(GetEntityCoords(a) - GetEntityCoords(b)) > 4.0 then target = nil end
    end
    async(function()
        local id = me.identity or {}
        local h = tonumber(vRP:getCData(me.cid, 'rpr:height'))
        local card = { first = id.firstname or '?', last = id.name or '?', age = id.age, height = h, reg = id.registration, phone = id.phone, id = me.cid, owner = src }
        TriggerClientEvent('rpr_rp:idcard', src, card)
        if target then
            local tcard = {}
            for k, v in pairs(card) do tcard[k] = v end
            if wanted[me.cid] and isPolice(vRP.users_by_source[target]) then tcard.wanted = wanted[me.cid].reason end
            TriggerClientEvent('rpr_rp:idcard', target, tcard)
            notify(target, nameOf(me) .. ' viser dig sit ID-kort.')
        else
            notify(src, 'Ingen tæt på dig. Kun du kan se kortet.')
        end
    end)
end)

-- ===== N16 lotteri =====
local lotto = { week = '', tickets = {}, pot = 0 }
local function weekKey() return os.date('%Y-%W') end
local function saveLotto() vRP:setSData('rpr:lotto', json.encode(lotto)) end
CreateThread(function()
    Wait(2500)
    async(function()
        local ok, data = pcall(json.decode, vRP:getSData('rpr:lotto') or '')
        if ok and type(data) == 'table' and data.tickets then lotto = data end
    end)
end)
local function countFor(cid) local n = 0 for _, t in ipairs(lotto.tickets) do if t.cid == cid then n = n + 1 end end return n end
local function pot() return math.floor(#lotto.tickets * Config.Lotto.Price * Config.Lotto.PotShare) + Config.Lotto.StartPot end

RegisterNetEvent('rpr_rp:lotto', function(n)
    local src = source
    local u = userOf(src)
    if not u then return end
    n = math.floor(tonumber(n) or 0)
    if n == 0 then
        return chat(src, '🎟️ Lotto', ('Puljen er %s. Du har %d lod. Trækning søndag kl. %d. Køb med /lod antal (%s pr. lod).')
            :format(kr(pot()), countFor(u.cid), Config.Lotto.DrawHour, kr(Config.Lotto.Price)), { 255, 210, 90 })
    end
    if n < 1 or countFor(u.cid) + n > Config.Lotto.MaxPerPerson then
        return notify(src, ('Du kan højst have %d lod om ugen.'):format(Config.Lotto.MaxPerPerson))
    end
    if not u:tryFullPayment(n * Config.Lotto.Price) then return notify(src, vRP.lang.money.not_enough()) end
    for _ = 1, n do lotto.tickets[#lotto.tickets + 1] = { cid = u.cid, name = nameOf(u) } end
    saveLotto()
    chat(src, '🎟️ Lotto', ('Du købte %d lod. Puljen er nu %s. Held og lykke!'):format(n, kr(pot())), { 255, 210, 90 })
end)

local function draw()
    if #lotto.tickets == 0 then lotto.week = weekKey() saveLotto() return end
    local win = lotto.tickets[math.random(#lotto.tickets)]
    local prize = pot()
    async(function()
        local wu
        for _, u in pairs(vRP.users) do if u.cid == win.cid then wu = u end end
        if wu then
            wu:giveBank(prize)
        else
            -- vinderen er offline: gem gevinsten, den udbetales ved næste login
            local raw = vRP:getCData(win.cid, 'rpr:lotto_prize')
            vRP:setCData(win.cid, 'rpr:lotto_prize', tostring((tonumber(raw) or 0) + prize))
        end
        TriggerClientEvent('chat:addMessage', -1, { color = { 255, 210, 90 }, args = { '🎟️ Lotto', ('Ugens vinder er %s, som vinder %s!'):format(win.name, kr(prize)) } })
        log('lotto', ('%s (figur %s) vandt %s'):format(win.name, tostring(win.cid), kr(prize)))
        lotto = { week = weekKey(), tickets = {}, pot = 0 }
        saveLotto()
    end)
end
CreateThread(function()
    Wait(10000)
    while true do
        local t = os.date('*t')
        if t.wday == Config.Lotto.DrawDay and t.hour == Config.Lotto.DrawHour and lotto.week ~= weekKey() then draw() end
        Wait(60000)
    end
end)

-- ===== N22 AFK-kick =====
RegisterNetEvent('rpr_rp:afk', function()
    local src = source
    local u = vRP.users_by_source[src]
    if u then
        for _, g in ipairs(Config.AfkExempt) do if u:hasGroup(g) then return end end
    end
    DropPlayer(src, ('Du var AFK i %d minutter. Du er velkommen tilbage!'):format(Config.AfkMinutes))
end)

-- ===== N23 annonceringer =====
CreateThread(function()
    local i = 0
    while true do
        Wait(Config.Announce.Interval * 60000)
        i = i % #Config.Announce.Messages + 1
        TriggerClientEvent('chat:addMessage', -1, { color = { 200, 16, 46 }, args = { '🌭 Røde Pølse RP', Config.Announce.Messages[i] } })
    end
end)

-- ===== N12 våbenhandler (åben for alle) =====
local G = Config.Guns
local function atDealer(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    return #(GetEntityCoords(ped) - vector3(G.Pos[1], G.Pos[2], G.Pos[3])) <= 5.0
end
local gunCooldown = {}
-- køb via kiosk-skærmen (rpr_kiosk): kurv med flere våben på én gang
AddEventHandler('rpr_kiosk:customBuy', function(key, src, cart)
    if key ~= 'guns' or type(cart) ~= 'table' then return end
    local u = vRP.users_by_source[src]
    if not u or not u:isReady() then return end
    if not atDealer(src) then return notify(src, 'Du skal stå ved våbenhandleren.') end
    local now = os.time()
    if gunCooldown[u.id] and now - gunCooldown[u.id] < 5 then return end
    gunCooldown[u.id] = now
    async(function()
        local byId, lines, total, n = {}, {}, 0, 0
        for _, it in ipairs(G.Items) do byId[it.id] = it end
        for id, qty in pairs(cart) do
            n = n + 1
            local it = byId[id]
            qty = math.floor(tonumber(qty) or 0)
            if n > 200 or not it or qty < 1 or qty > 100000 then return notify(src, 'Ugyldig kurv.') end
            total = total + it.price * qty
            lines[#lines + 1] = { it, qty }
        end
        if #lines == 0 then return end
        local basket = {}
        for _, l in ipairs(lines) do
            basket[l[1].id] = (l[1].amount or 1) * l[2]
            if not u:tryGiveItem(l[1].id, (l[1].amount or 1) * l[2], true) then return notify(src, 'Du har ikke plads til det hele.') end
        end
        if u:getInventoryWeight() + vRP.EXT.Inventory:computeItemsWeight(basket) > u:getInventoryMaxWeight() then
            return notify(src, 'Du har ikke plads til det hele.')
        end
        local paid
        if G.Pay == 'full' then paid = u:tryFullPayment(total)
        elseif G.Pay == 'wallet' then paid = u:tryPayment(total)
        else paid = u:tryTakeItem(G.Pay, total, nil, true) end
        if not paid then return notify(src, ('Du har ikke %s i kontanter eller i banken.'):format(kr(total))) end
        local names = {}
        for _, l in ipairs(lines) do
            u:tryGiveItem(l[1].id, (l[1].amount or 1) * l[2], nil, true)
            names[#names + 1] = l[2] .. 'x ' .. l[1].label
        end
        notify(src, ('Du købte %s for %s.'):format(table.concat(names, ', '), kr(total)))
        log('vaaben', ('%s (ID %d) købte %s hos våbenhandleren for %d kr.'):format(nameOf(u), u.id, table.concat(names, ', '), total))
        TriggerClientEvent('rpr_kiosk:done', src)
        if math.random(100) <= G.AlertChance then
            forPolice(function(p)
                chat(p.source, '📞 Anonymt tip', 'Der bliver solgt våben nede ved havnen.')
                vRP.EXT.Map.remote._setGPS(p.source, G.Pos[1], G.Pos[2])
            end)
        end
    end)
end)

vRP.EXT.GUI:registerMenuBuilder('rpr_rp.guns', function(menu)
    menu.title = 'Våbenhandleren'
    menu.css.header_color = 'rgba(40,40,40,0.9)'
    for _, it in ipairs(G.Items) do
        menu:addOption(it.label, function(m)
            local u = m.user
            if not u:isReady() or not atDealer(u.source) then return notify(u.source, 'Du skal stå ved våbenhandleren.') end
            local now = os.time()
            if gunCooldown[u.id] and now - gunCooldown[u.id] < 5 then return end
            gunCooldown[u.id] = now
            if not u:tryGiveItem(it.id, it.amount or 1, true) then return notify(u.source, 'Du har ikke plads til det.') end
            local paid
            if G.Pay == 'full' then paid = u:tryFullPayment(it.price)
            elseif G.Pay == 'wallet' then paid = u:tryPayment(it.price)
            else paid = u:tryTakeItem(G.Pay, it.price, nil, true) end
            if not paid then return notify(u.source, G.Pay == 'full' and ('Du har ikke %s i kontanter eller i banken.'):format(kr(it.price)) or 'Du har ikke nok penge.') end
            u:tryGiveItem(it.id, it.amount or 1)
            notify(u.source, ('Du købte %s.'):format(it.label))
            log('vaaben', ('%s (ID %d) købte %s hos våbenhandleren'):format(nameOf(u), u.id, it.label))
            if math.random(100) <= G.AlertChance then
                forPolice(function(p)
                    chat(p.source, '📞 Anonymt tip', 'Der bliver solgt våben nede ved havnen.')
                    vRP.EXT.Map.remote._setGPS(p.source, G.Pos[1], G.Pos[2])
                end)
            end
        end, ('Pris: %s %s'):format(kr(it.price), G.Pay == 'full' and '(kontanter eller bank)' or (G.Pay == 'wallet' and '' or 'i sorte penge')))
    end
end)

-- ===== N20 jagt =====
local H = Config.Hunt
vRP.EXT.Inventory:defineItem(H.Meat.id, H.Meat.name, 'Frisk vildtkød. Sælg det i jagtbutikken.', nil, 0.8)
vRP.EXT.Inventory:defineItem(H.Hide.id, H.Hide.name, 'Skind fra et dyr. Sælg det i jagtbutikken.', nil, 1.0)
local huntLast = {}
local function posNear(src, p, r)
    local ped = GetPlayerPed(src)
    if ped == 0 then return true end -- uden OneSync kan serveren ikke se positionen
    local c = GetEntityCoords(ped)
    if c.x == 0 and c.y == 0 then return true end
    return math.sqrt((c.x - p[1]) ^ 2 + (c.y - p[2]) ^ 2) <= r
end
RegisterNetEvent('rpr_rp:skin', function()
    local src = source
    local u = userOf(src)
    if not u then return end
    local now = os.time()
    if huntLast[u.id] and now - huntLast[u.id] < H.Cooldown then
        return TriggerEvent('rpr_flag', src, 'flåede dyr for hurtigt')
    end
    if not posNear(src, H.Zone.pos, H.Zone.radius + 50.0) then return TriggerEvent('rpr_flag', src, 'flåede dyr uden for jagtområdet') end
    huntLast[u.id] = now
    local meat, hide = math.random(H.Meat.min, H.Meat.max), math.random(H.Hide.min, H.Hide.max)
    u:tryGiveItem(H.Meat.id, meat)
    u:tryGiveItem(H.Hide.id, hide)
end)

vRP.EXT.GUI:registerMenuBuilder('rpr_rp.hunt', function(menu)
    menu.title = H.Shop.label
    menu.css.header_color = 'rgba(60,90,40,0.9)'
    menu:addOption('🥩 Sælg kød og skind', function(m)
        local u = m.user
        local total = 0
        for _, it in ipairs({ H.Meat, H.Hide }) do
            local n = u:getItemAmount(it.id)
            if n > 0 and u:tryTakeItem(it.id, n, nil, true) then total = total + n * it.price end
        end
        if total == 0 then return notify(u.source, 'Du har intet at sælge.') end
        u:giveWallet(total)
        notify(u.source, ('Du solgte dit bytte for ~g~%s'):format(kr(total)))
    end, ('Kød %s/stk. · skind %s/stk.'):format(kr(H.Meat.price), kr(H.Hide.price)))
    for _, it in ipairs({ H.Rifle, H.Ammo }) do
        menu:addOption(it.label, function(m)
            local u = m.user
            if u:getItemAmount(H.License) < 1 then return notify(u.source, 'Du skal have en våbentilladelse fra politiet.') end
            if not u:tryFullPayment(it.price) then return notify(u.source, 'Du har ikke penge nok.') end
            if not u:tryGiveItem(it.id, it.amount or 1) then u:giveWallet(it.price) return notify(u.source, 'Du har ikke plads.') end
            notify(u.source, ('Du købte %s.'):format(it.label))
            log('vaaben', ('%s (ID %d) købte %s i jagtbutikken'):format(nameOf(u), u.id, it.label))
        end, ('Pris: %s · kræver våbentilladelse'):format(kr(it.price)))
    end
end)

-- ===== N40 scoreboard (Home): kun ID'er og hvor mange der er på job (ingen navne, mod metagaming) =====
local SCORE_JOBS = { { 'police', '👮 Politi' }, { 'emergency', '🚑 EMS' }, { 'repair', '🔧 Mekaniker' }, { 'taxi', '🚕 Taxa' }, { 'cardealer', '🚗 Bilforhandler' } }
local scoreLast = {}
RegisterNetEvent('rpr_rp:score', function()
    local src = source
    local now = GetGameTimer()
    if scoreLast[src] and now - scoreLast[src] < 1500 then return end
    scoreLast[src] = now
    local players, jobs = {}, {}
    for _, j in ipairs(SCORE_JOBS) do jobs[#jobs + 1] = { label = j[2], n = 0 } end
    for _, u in pairs(vRP.users) do
        if u:isReady() then
            players[#players + 1] = { id = u.cid }
            for i, j in ipairs(SCORE_JOBS) do if u:hasGroup(j[1]) then jobs[i].n = jobs[i].n + 1 end end
        end
    end
    table.sort(players, function(a, b) return a.id < b.id end)
    TriggerClientEvent('rpr_rp:score', src, { players = players, jobs = jobs, max = GetConvarInt('sv_maxclients', 48) })
end)
AddEventHandler('playerDropped', function() scoreLast[source] = nil end)

local gunsLast = {}
RegisterNetEvent('rpr_rp:gunsOpen', function()
    local src = source
    local now = GetGameTimer()
    if gunsLast[src] and now - gunsLast[src] < 1000 then return end
    gunsLast[src] = now
    local u = vRP.users_by_source[src]
    if not u or not u:isReady() then return end
    local p = GetEntityCoords(GetPlayerPed(src))
    if #(p - vector3(G.Pos[1], G.Pos[2], G.Pos[3])) > 3.0 then return end
    async(function()
        if GetResourceState('rpr_kiosk') == 'started' then
            local list = {}
            for _, it in ipairs(G.Items) do list[#list + 1] = { id = it.id, name = it.label, price = it.price, desc = G.Pay == 'full' and 'Kontanter eller bank' or '' } end
            TriggerEvent('rpr_kiosk:openCustom', src, 'guns', 'Våbenhandleren', list)
        else u:openMenu('rpr_rp.guns') end
    end)
end)
AddEventHandler('playerDropped', function() gunsLast[source] = nil end)
-- ===== Login: efterlyst-besked og lotto-gevinst =====
local Ext = class('RprRp', vRP.Extension)
Ext.event = {}
function Ext.event:playerSpawn(user, first_spawn)
    if not first_spawn then return end
    -- våbenhandleren: grøn cirkel på jorden, og man trykker E (rpr_rp:gunsOpen)
    TriggerClientEvent('rpr_rp:gunsPos', user.source, G.Pos)
    local hmenu
    local s = H.Shop.pos
    vRP.EXT.Map.remote._addEntity(user.source, 'PoI', { blip_id = 141, blip_color = 25, marker_id = 1, title = H.Shop.label, pos = { s[1], s[2], s[3] - 1 }, scale = { 0.8, 0.8, 0.4 } })
    user:setArea('rpr_rp:hunt', s[1], s[2], s[3], 1.5, 1.5,
        function(u) hmenu = u:openMenu('rpr_rp.hunt') end,
        function(u) if hmenu then u:closeMenu(hmenu) hmenu = nil end end)
end
function Ext.event:characterLoad(user)
    SetTimeout(5000, function()
        if not user:isReady() then return end
        if wanted[user.cid] then
            forPolice(function(p) chat(p.source, '🚨 Efterlyst i byen', ('%s (ID %d): %s'):format(nameOf(user), user.id, wanted[user.cid].reason)) end)
        end
        async(function()
            local prize = tonumber(vRP:getCData(user.cid, 'rpr:lotto_prize'))
            if prize and prize > 0 then
                vRP:setCData(user.cid, 'rpr:lotto_prize', '0')
                user:giveBank(prize)
                chat(user.source, '🎟️ Lotto', ('Du vandt i lotto, mens du var væk! %s er sat ind i banken.'):format(kr(prize)), { 255, 210, 90 })
            end
        end)
    end)
end
vRP:registerExtension(Ext)

print('[rpr_rp] efterlysning, ID-kort, lotto, AFK, annonceringer og Discord-log klar')

CreateThread(function() Wait(1500) for _, u in pairs(vRP.users) do if u:isReady() then TriggerClientEvent('rpr_rp:gunsPos', u.source, G.Pos) end end end)
