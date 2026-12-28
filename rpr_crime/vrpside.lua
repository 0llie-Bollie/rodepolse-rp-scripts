-- Kører inde i vRP (indlæst af boot.lua via loadScript). Serveren bestemmer alt: tid, afstand, penge og genstande.
local src_cfg = LoadResourceFile('rpr_crime', 'config.lua')
local Config = load(src_cfg, '@rpr_crime/config.lua', 't', {})()
local R, D = Config.Rob, Config.Drugs

local function notify(src, msg) vRP.EXT.Base.remote._notify(src, msg) end
local function userOf(src) local u = vRP.users_by_source[src] return (u and u:isReady()) and u or nil end

-- position: med OneSync fra serveren, ellers spørg klienten via vRP
local function posOf(src)
    local ped = GetPlayerPed(src)
    if ped and ped ~= 0 then
        local c = GetEntityCoords(ped)
        if c and (c.x ~= 0 or c.y ~= 0) then return c.x, c.y, c.z end
    end
    return vRP.EXT.Base.remote.getPosition(src)
end

local function dist(x, y, z, p) return math.sqrt((x - p[1]) ^ 2 + (y - p[2]) ^ 2 + (z - p[3]) ^ 2) end

local function policeAlert(x, y, z, msg)
    if vRP.EXT.Phone then vRP.EXT.Phone:sendServiceAlert(nil, 'police', x, y, z, msg) end
end

local function policeCount()
    local n = 0
    for _ in pairs(vRP.EXT.Group:getUsersByGroup('police') or {}) do n = n + 1 end
    return n
end

-- ===== Genstande =====
vRP.EXT.Inventory:defineItem('rpr_hamp', 'Hampblade', 'Friske blade fra marken. Kan pakkes til poser.', nil, 0.05)
vRP.EXT.Inventory:defineItem('rpr_pose', 'Pose hash', 'Pakket og klar til salg. Ulovligt.', nil, 0.1)
vRP.EXT.Inventory:defineItem('rpr_kokablade', 'Kokablade', 'Kan forarbejdes til kokain. Ulovligt.', nil, 0.05)
vRP.EXT.Inventory:defineItem('rpr_kokain', 'Kokain', 'Pakket og klar til salg. Meget ulovligt.', nil, 0.1)

-- C23: kriminalitet giver sorte penge (vRP's genstand dirty_money), som skal vaskes
local function payCrime(user, amount, text)
    if Config.DirtyMoney then
        user:tryGiveItem('dirty_money', amount, nil, true)
        notify(user.source, ('%s ~r~%d kr. i sorte penge~w~. Vask dem, før du bruger dem.'):format(text or '', amount))
    else
        user:giveWallet(amount)
        notify(user.source, ('%s ~g~%d kr.'):format(text or '', amount))
    end
end

-- ===== Butiksrøverier =====
local active = {}      -- source -> { store, t }
local storeLast = {}   -- butik -> os.time()
local playerLast = {}  -- user_id -> os.time()

local function stopRob(src, msg)
    if not active[src] then return end
    active[src] = nil
    TriggerClientEvent('rpr_crime:robEnd', src)
    if msg then notify(src, msg) end
end

RegisterNetEvent('rpr_crime:robStart', function(i)
    local src = source
    i = tonumber(i)
    local store = i and Config.Stores[i]
    local user = userOf(src)
    if not store or not user or active[src] then return end
    async(function()
        local now = os.time()
        for _, a in pairs(active) do
            if a.store == i then notify(src, 'Butikken bliver allerede røvet.') return end
        end
        if storeLast[i] and now - storeLast[i] < R.StoreCooldown then
            notify(src, 'Kassen er tom. Kom igen senere.') return
        end
        if playerLast[user.id] and now - playerLast[user.id] < R.PlayerCooldown then
            notify(src, ('Du skal vente %d min. før du kan røve igen.'):format(math.ceil((R.PlayerCooldown - (now - playerLast[user.id])) / 60))) return
        end
        local minPolice = store.minPolice or R.MinPolice -- N13: juvelbutikken kan kræve flere betjente
        if policeCount() < minPolice then
            notify(src, ('Der skal være mindst %d betjente i tjeneste.'):format(minPolice)) return
        end
        local x, y, z = posOf(src)
        if not x or dist(x, y, z, store.pos) > R.StartDistance + 2.0 then return end

        active[src] = { store = i, t = now }
        storeLast[i] = now
        playerLast[user.id] = now
        TriggerClientEvent('rpr_crime:robBegin', src, i, store.duration or R.Duration)
        policeAlert(store.pos[1], store.pos[2], store.pos[3], 'Butiksrøveri: ' .. store.label)
        TriggerEvent('rpr_log', 'roeveri', ('Bruger #%d røver %s'):format(user.id, store.label))
        notify(src, 'Alarmen er gået! Bliv ved kassen.')
    end)
end)

RegisterNetEvent('rpr_crime:robCancel', function()
    stopRob(source, 'Røveriet blev afbrudt. Du forlod butikken.')
end)

RegisterNetEvent('rpr_crime:robFinish', function()
    local src = source
    local a = active[src]
    local user = userOf(src)
    if not a or not user then return end
    async(function()
        local store = Config.Stores[a.store]
        if os.time() - a.t < (store.duration or R.Duration) - 2 then TriggerEvent('rpr_flag', src, 'butiksrøveri afsluttet for tidligt') return end
        local x, y, z = posOf(src)
        if not x or dist(x, y, z, store.pos) > R.Radius + 5.0 then stopRob(src, 'Røveriet blev afbrudt.') return end
        active[src] = nil
        local pay = math.random(store.payMin or R.PayMin, store.payMax or R.PayMax)
        TriggerClientEvent('rpr_crime:robEnd', src)
        payCrime(user, pay, 'Du tømte kassen. Stik af!')
    end)
end)

AddEventHandler('playerDropped', function() active[source] = nil end)

-- ===== Hæveautomat (C02) =====
local A = Config.Atm
local atmActive = {}    -- source -> { key, pos, t }
local atmLast = {}      -- nøgle (afrundet position) -> os.time()
local atmPlayerLast = {} -- user_id -> os.time()

local function atmKey(p) return ('%d:%d'):format(math.floor(p[1] + 0.5), math.floor(p[2] + 0.5)) end

local function stopAtm(src, msg)
    if not atmActive[src] then return end
    atmActive[src] = nil
    TriggerClientEvent('rpr_crime:atmEnd', src)
    if msg then notify(src, msg) end
end

RegisterNetEvent('rpr_crime:atmStart', function(p)
    local src = source
    local user = userOf(src)
    if not user or atmActive[src] or type(p) ~= 'table' then return end
    p = { tonumber(p[1]), tonumber(p[2]), tonumber(p[3]) }
    if not p[1] or not p[2] or not p[3] then return end
    async(function()
        local now = os.time()
        local key = atmKey(p)
        if atmLast[key] and now - atmLast[key] < A.AtmCooldown then notify(src, 'Automaten er allerede tømt.') return end
        if atmPlayerLast[user.id] and now - atmPlayerLast[user.id] < A.PlayerCooldown then
            notify(src, ('Du skal vente %d min. før du kan prøve igen.'):format(math.ceil((A.PlayerCooldown - (now - atmPlayerLast[user.id])) / 60))) return
        end
        if policeCount() < A.MinPolice then notify(src, ('Der skal være mindst %d betjente i tjeneste.'):format(A.MinPolice)) return end
        local x, y, z = posOf(src)
        if not x or dist(x, y, z, p) > A.Radius + 1.0 then return end
        atmActive[src] = { key = key, pos = p, t = now }
        atmLast[key] = now
        atmPlayerLast[user.id] = now
        TriggerClientEvent('rpr_crime:atmBegin', src, p, A.Duration)
        policeAlert(p[1], p[2], p[3], 'Alarm fra hæveautomat')
        TriggerEvent('rpr_log', 'roeveri', ('Bruger #%d brænder en hæveautomat op'):format(user.id))
        notify(src, 'Automatens alarm er gået! Bliv ved den.')
    end)
end)

RegisterNetEvent('rpr_crime:atmCancel', function() stopAtm(source, 'Du stoppede. Automaten er ikke åben.') end)

RegisterNetEvent('rpr_crime:atmFinish', function()
    local src = source
    local a, user = atmActive[src], userOf(src)
    if not a or not user then return end
    async(function()
        if os.time() - a.t < A.Duration - 2 then TriggerEvent('rpr_flag', src, 'hæveautomat afsluttet for tidligt') return end
        local x, y, z = posOf(src)
        if not x or dist(x, y, z, a.pos) > A.Radius + 3.0 then stopAtm(src, 'Røveriet blev afbrudt.') return end
        atmActive[src] = nil
        local pay = math.random(A.PayMin, A.PayMax)
        TriggerClientEvent('rpr_crime:atmEnd', src)
        payCrime(user, pay, 'Automaten er åben.')
    end)
end)

AddEventHandler('playerDropped', function() atmActive[source] = nil end)

-- ===== Bankrøveri (C03) =====
local BK = Config.Bank
local bankActive = {} -- bank -> { src, t }
local bankLast = {}

local function stopBank(i, msg)
    local b = bankActive[i]
    if not b then return end
    bankActive[i] = nil
    TriggerClientEvent('rpr_crime:bankEnd', b.src)
    if msg then notify(b.src, msg) end
end

local function bankOf(src) for i, b in pairs(bankActive) do if b.src == src then return i, b end end end

RegisterNetEvent('rpr_crime:bankCheck', function(i)
    -- før minispillet: må banken røves nu?
    local src = source
    i = tonumber(i)
    local bank = i and BK.Banks[i]
    if not bank or not userOf(src) then return end
    local now = os.time()
    if bankActive[i] then notify(src, 'Banken bliver allerede røvet.') return end
    if bankLast[i] and now - bankLast[i] < BK.Cooldown then notify(src, 'Boksen er tom. Kom igen senere.') return end
    if policeCount() < BK.MinPolice then notify(src, ('Der skal være mindst %d betjente i tjeneste.'):format(BK.MinPolice)) return end
    TriggerClientEvent('rpr_crime:bankHack', src, i, BK.HackSteps, BK.HackTime)
end)

local function robbersNear(bank)
    local list = {}
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        local ped = GetPlayerPed(id)
        if ped and ped ~= 0 then
            local c = GetEntityCoords(ped)
            if (c.x ~= 0 or c.y ~= 0) and dist(c.x, c.y, c.z, bank.pos) <= BK.Radius and userOf(id) then list[#list + 1] = id end
        end
    end
    return list
end

RegisterNetEvent('rpr_crime:bankStart', function(i, ok)
    local src = source
    i = tonumber(i)
    local bank = i and BK.Banks[i]
    local user = userOf(src)
    if not bank or not user or bankActive[i] or bankOf(src) then return end
    async(function()
        local x, y, z = posOf(src)
        if not x or dist(x, y, z, bank.pos) > 4.0 then return end
        if not ok then
            policeAlert(bank.pos[1], bank.pos[2], bank.pos[3], 'Mislykket forsøg på at åbne boksen: ' .. bank.label)
            notify(src, ('Forkert kode! Alarmen er gået. Vent %d sek.'):format(BK.FailWait))
            return
        end
        local now = os.time()
        if bankLast[i] and now - bankLast[i] < BK.Cooldown then return end
        local robbers = robbersNear(bank)
        local n = math.max(#robbers, 1) -- uden OneSync kan serveren ikke tælle: så tæller kun du
        if n < BK.MinRobbers then notify(src, ('I skal være mindst %d røvere ved boksen.'):format(BK.MinRobbers)) return end
        bankActive[i] = { src = src, t = now }
        bankLast[i] = now
        TriggerClientEvent('rpr_crime:bankBegin', src, i, BK.Duration)
        policeAlert(bank.pos[1], bank.pos[2], bank.pos[3], 'BANKRØVERI: ' .. bank.label)
        TriggerEvent('rpr_log', 'bank', ('Bruger #%d røver %s (%d røvere)'):format(user.id, bank.label, n))
        notify(src, 'Boksen er åben! Hold banken i ' .. BK.Duration .. ' sek.')
    end)
end)

RegisterNetEvent('rpr_crime:bankCancel', function()
    local i = bankOf(source)
    if i then stopBank(i, 'Bankrøveriet blev afbrudt. Du forlod boksen.') end
end)

RegisterNetEvent('rpr_crime:bankFinish', function()
    local src = source
    local i, b = bankOf(src)
    if not i then return end
    async(function()
        local bank = BK.Banks[i]
        if os.time() - b.t < BK.Duration - 2 then TriggerEvent('rpr_flag', src, 'bankrøveri afsluttet for tidligt') return end
        local x, y, z = posOf(src)
        if not x or dist(x, y, z, bank.pos) > BK.Radius + 5.0 then stopBank(i, 'Bankrøveriet blev afbrudt.') return end
        bankActive[i] = nil
        TriggerClientEvent('rpr_crime:bankEnd', src)
        local robbers = robbersNear(bank)
        local found = false
        for _, id in ipairs(robbers) do if id == src then found = true end end
        if not found then robbers[#robbers + 1] = src end
        local total = math.random(BK.PayMin, BK.PayMax)
        local each = math.floor(total / #robbers)
        for _, id in ipairs(robbers) do
            local u = userOf(id)
            if u then
                payCrime(u, each, ('Bankrøveri (%d røvere): din andel.'):format(#robbers))
            end
        end
    end)
end)

AddEventHandler('playerDropped', function()
    local i = bankOf(source)
    if i then bankActive[i] = nil end
end)

-- ===== Narko =====
local lastDrug = {} -- source -> { action, t (ms) }

local function rateOk(src, seconds)
    local now = GetGameTimer()
    local l = lastDrug[src]
    if l and now - l < (seconds - 1) * 1000 then return false end
    lastDrug[src] = now
    return true
end

-- hash (Config.Drugs) og kokain (Config.Coke) bruger samme kode
local TYPES = { hash = D, coke = Config.Coke }

RegisterNetEvent('rpr_crime:drug', function(action, idx, kind)
    local src = source
    local user = userOf(src)
    local T = TYPES[kind] or D
    if not user or not T then return end
    local leaf, bag = T.Items.leaf, T.Items.bag
    async(function()
        local x, y, z = posOf(src)
        if not x then return end

        if action == 'pick' then
            if dist(x, y, z, T.Field.pos) > T.Field.radius + 3.0 or not rateOk(src, T.PickTime) then return end
            local n = math.random(T.PickMin, T.PickMax)
            if not user:tryGiveItem(leaf, n) then notify(src, 'Du har ikke plads til flere blade.') end

        elseif action == 'process' then
            if dist(x, y, z, T.Process.pos) > T.Process.radius + 3.0 or not rateOk(src, T.ProcessTime) then return end
            if user:getItemAmount(leaf) < T.LeavesPerBag then
                notify(src, ('Du skal bruge %d %s.'):format(T.LeavesPerBag, T.LeafName)) return
            end
            if user:tryGiveItem(bag, 1, true) and user:tryTakeItem(leaf, T.LeavesPerBag) then
                user:tryGiveItem(bag, 1)
            else
                notify(src, 'Du har ikke plads.')
            end

        elseif action == 'sell' then
            local dealer = T.Dealers[tonumber(idx) or 0]
            if not dealer or dist(x, y, z, dealer.pos) > T.DealerRadius + 3.0 or not rateOk(src, T.SellTime) then return end
            local n = math.min(user:getItemAmount(bag), T.SellMax)
            if n < 1 then notify(src, 'Køberen kigger på dig: "Du har jo ingenting."') return end
            if user:tryTakeItem(bag, n) then
                local pay = 0
                for _ = 1, n do pay = pay + math.random(T.PriceMin, T.PriceMax) end
                payCrime(user, pay, ('Du solgte %d stk.'):format(n))
                if math.random(100) <= T.AlertChance then
                    policeAlert(dealer.pos[1], dealer.pos[2], dealer.pos[3], 'Tip: mistænkelig handel i området')
                end
            end
        end
    end)
end)

-- ===== Hvidvask (C23) =====
local LW = Config.Launder
local laundering = {}
RegisterNetEvent('rpr_crime:launder', function()
    local src = source
    local user = userOf(src)
    if not user or laundering[src] then return end
    async(function()
        local x, y, z = posOf(src)
        if not x or dist(x, y, z, LW.pos) > 4.0 then return end
        local amount = math.min(user:getItemAmount('dirty_money'), LW.Max)
        if amount < 1 then notify(src, 'Du har ingen sorte penge.') return end
        if not user:tryTakeItem('dirty_money', amount, nil, true) then return end
        laundering[src] = true
        local clean = math.floor(amount * LW.Rate)
        TriggerClientEvent('rpr_crime:busy', src, LW.Time, 'Vasker penge')
        SetTimeout(LW.Time * 1000, function()
            laundering[src] = nil
            if not vRP.users_by_source[src] then return end
            user:giveWallet(clean)
            notify(src, ('Du vaskede %d kr. sorte penge og fik ~g~%d kr.~w~ rene (%d %% gebyr).'):format(amount, clean, math.floor((1 - LW.Rate) * 100 + 0.5)))
        end)
    end)
end)
AddEventHandler('playerDropped', function() laundering[source] = nil end)
AddEventHandler('playerDropped', function() lastDrug[source] = nil end)

-- ===== Bander (C20) =====
-- Grupperne står i vRP's cfg/groups.lua (gtype "gang"). Ledere har gruppen <bande>_leder.
local GANGS = { ballas = 'Ballas', vagos = 'Vagos', families = 'Families' }
local gangBusy = {}

local function rpName(user)
    local id = user.identity
    if not id then return 'Ukendt' end
    return (((id.firstname or '') .. ' ' .. (id.name or '')):gsub('[~<>%^]', ''))
end

local function leaderOf(user)
    for g in pairs(GANGS) do if user:hasGroup(g .. '_leder') then return g end end
end

RegisterNetEvent('rpr_crime:gang', function(action, target)
    local src = source
    local user = userOf(src)
    if not user then return end
    target = tonumber(target)

    if action == 'info' then
        local g = user:getGroupByType('gang')
        if not g or not GANGS[g] then notify(src, 'Du er ikke med i en bande.') return end
        local names = {}
        for _, u in pairs(vRP.EXT.Group:getUsersByGroup(g) or {}) do names[#names + 1] = rpName(u) end
        notify(src, ('%s%s. Online: %s'):format(GANGS[g], leaderOf(user) == g and ' (du er leder)' or '', table.concat(names, ', ')))
        return
    end

    if action == 'forlad' then
        local g = user:getGroupByType('gang')
        if not g then notify(src, 'Du er ikke med i en bande.') return end
        user:removeGroup(g)
        if user:hasGroup(g .. '_leder') then user:removeGroup(g .. '_leder') end
        notify(src, ('Du har forladt %s.'):format(GANGS[g] or g))
        return
    end

    local g = leaderOf(user)
    if not g then notify(src, 'Kun en bandeleder kan det.') return end
    local tuser = target and userOf(target)
    if not tuser or target == src then notify(src, 'Der er ingen tæt nok på dig.') return end
    async(function()
        local x1, y1, z1 = posOf(src)
        local x2, y2, z2 = posOf(target)
        if not x1 or not x2 or dist(x1, y1, z1, { x2, y2, z2 }) > 4.0 then notify(src, 'Personen er for langt væk.') return end
        if action == 'optag' then
            if tuser:getGroupByType('gang') == g then notify(src, 'Personen er allerede med.') return end
            if gangBusy[target] then return end
            gangBusy[target] = true
            local ok = tuser:request(('%s vil optage dig i %s. Vil du være med?'):format(rpName(user), GANGS[g]), 20)
            gangBusy[target] = nil
            if ok then
                tuser:addGroup(g) -- vRP fjerner selv en anden bande (samme gtype)
                notify(src, ('%s er nu med i %s.'):format(rpName(tuser), GANGS[g]))
                notify(target, ('Velkommen i %s!'):format(GANGS[g]))
            else
                notify(src, 'Personen sagde nej.')
            end
        elseif action == 'smid' then
            if tuser:getGroupByType('gang') ~= g then notify(src, 'Personen er ikke med i din bande.') return end
            tuser:removeGroup(g)
            notify(src, ('%s er smidt ud af %s.'):format(rpName(tuser), GANGS[g]))
            notify(target, ('Du er smidt ud af %s.'):format(GANGS[g]))
        end
    end)
end)
AddEventHandler('playerDropped', function() gangBusy[source] = nil end)

-- ===== Bandeområder (C21) =====
local TF = Config.Turf
local owners, progress = {}, {} -- zone id -> bande / { gang, secs }
for _, zn in ipairs(TF.Zones) do
    local saved = GetResourceKvpString('rpr_turf:' .. zn.id)
    if saved == 'none' then owners[zn.id] = nil
    elseif saved and TF.Names[saved] then owners[zn.id] = saved
    else owners[zn.id] = zn.owner end
end

local function turfState()
    local st = {}
    for _, zn in ipairs(TF.Zones) do st[zn.id] = owners[zn.id] or false end
    return st
end

local function notifyGang(g, msg)
    for _, u in pairs(vRP.EXT.Group:getUsersByGroup(g) or {}) do notify(u.source, msg) end
end

RegisterNetEvent('rpr_crime:turfRequest', function()
    TriggerClientEvent('rpr_crime:turfState', source, turfState())
end)

CreateThread(function()
    local STEP = 10
    while true do
        Wait(STEP * 1000)
        -- tæl bandemedlemmer i hvert område (kræver OneSync, ellers sker der intet)
        local counts = {}
        for _, user in pairs(vRP.users) do
            if user:isReady() then
                local g = user:getGroupByType('gang')
                local ped = GetPlayerPed(user.source)
                if g and TF.Names[g] and ped and ped ~= 0 then
                    local c = GetEntityCoords(ped)
                    for _, zn in ipairs(TF.Zones) do
                        if (c.x ~= 0 or c.y ~= 0) and math.sqrt((c.x - zn.pos[1]) ^ 2 + (c.y - zn.pos[2]) ^ 2) <= zn.radius then
                            counts[zn.id] = counts[zn.id] or {}
                            counts[zn.id][g] = (counts[zn.id][g] or 0) + 1
                        end
                    end
                end
            end
        end
        local changed = false
        for _, zn in ipairs(TF.Zones) do
            local leader, best, tie = nil, 0, false
            for g, n in pairs(counts[zn.id] or {}) do
                if n > best then leader, best, tie = g, n, false elseif n == best then tie = true end
            end
            if leader and not tie and best >= TF.MinMembers and leader ~= owners[zn.id] then
                local p = progress[zn.id]
                if not p or p.gang ~= leader then
                    progress[zn.id] = { gang = leader, secs = 0 }
                    notifyGang(leader, ('I er begyndt at overtage %s. Bliv der i %d min.'):format(zn.label, math.ceil(TF.Capture / 60)))
                    if owners[zn.id] then notifyGang(owners[zn.id], ('%s angriber jeres område %s!'):format(TF.Names[leader], zn.label)) end
                    p = progress[zn.id]
                end
                p.secs = p.secs + STEP
                if p.secs >= TF.Capture then
                    local old = owners[zn.id]
                    owners[zn.id] = leader
                    progress[zn.id] = nil
                    SetResourceKvp('rpr_turf:' .. zn.id, leader)
                    changed = true
                    notifyGang(leader, ('~g~%s er nu jeres område!'):format(zn.label))
                    if old then notifyGang(old, ('~r~I har mistet %s til %s.'):format(zn.label, TF.Names[leader])) end
                end
            else
                progress[zn.id] = nil
            end
        end
        if changed then TriggerClientEvent('rpr_crime:turfState', -1, turfState()) end
    end
end)

-- ===== Bandekrig (N15): point for områder, ugens vinder søndag kl. 20 =====
-- Hvert 10. minut får banden 1 point pr. område, den ejer. Vinderens medlemmer i byen får en bonus.
local WAR_BONUS = 2500
local function warPoints(g) return tonumber(GetResourceKvpString('rpr_turfpts:' .. g)) or 0 end
CreateThread(function()
    while true do
        Wait(10 * 60 * 1000)
        for _, zn in ipairs(TF.Zones) do
            local g = owners[zn.id]
            if g then SetResourceKvp('rpr_turfpts:' .. g, tostring(warPoints(g) + 1)) end
        end
        local t, week = os.date('*t'), os.date('%Y-%W')
        if t.wday == 1 and t.hour == 20 and GetResourceKvpString('rpr_turfwar_week') ~= week then
            SetResourceKvp('rpr_turfwar_week', week)
            local best, pts = nil, 0
            for g in pairs(TF.Names) do if warPoints(g) > pts then best, pts = g, warPoints(g) end end
            if best then
                TriggerClientEvent('chat:addMessage', -1, { color = { 200, 16, 46 }, args = { '⚔️ Bandekrig', ('Ugens vinder er %s med %d point!'):format(TF.Names[best], pts) } })
                for _, u in pairs(vRP.EXT.Group:getUsersByGroup(best) or {}) do payCrime(u, WAR_BONUS, 'Bonus for at vinde bandekrigen:') end
                TriggerEvent('rpr_log', 'bandekrig', ('%s vandt ugen med %d point'):format(TF.Names[best], pts))
            end
            for g in pairs(TF.Names) do SetResourceKvp('rpr_turfpts:' .. g, '0') end
        end
    end
end)

-- ===== vRP-hændelser =====
local Ext = class('RprCrime', vRP.Extension)
Ext.event = {}
function Ext.event:playerDeath(user)
    stopRob(user.source, 'Røveriet mislykkedes.')
    stopAtm(user.source, 'Røveriet mislykkedes.')
    local i = bankOf(user.source)
    if i then stopBank(i, 'Bankrøveriet mislykkedes.') end
end
vRP:registerExtension(Ext)
