-- Røde Pølse RP bilforhandler: kører inde i vRP (loadScript).
-- Almindelige spillere kan kun købe GTA's egne biler i de normale vRP-forhandlere.
-- Importbilerne (rpr_motors) kan kun sælges af en Bilforhandler (perm dealer.sell) til en kunde.
-- Kunder kan stadig hente deres egne importbiler i import-garagen ("Mine køretøjer").
local RES = 'rpr_dealer'
local Config = load(LoadResourceFile(RES, 'config.lua'), '@' .. RES .. '/config.lua', 't', {})()
local lang = vRP.lang
local busy = {}

local function isDealer(user)
    -- kun jobbet Bilforhandler (ejeren/staff er IKKE automatisk forhandler)
    return user and user:hasPermission(Config.Perm)
end

local function notify(user, msg)
    vRP.EXT.Base.remote._notify(user.source, msg)
end

local function kr(n)
    local s = tostring(math.floor(n))
    while true do
        local r, k = s:gsub('^(-?%d+)(%d%d%d)', '%1.%2')
        s = r
        if k == 0 then break end
    end
    return s .. ' kr.'
end

local function distance(a, b)
    local pa, pb = GetPlayerPed(a.source), GetPlayerPed(b.source)
    if pa == 0 or pb == 0 then return math.huge end
    return #(GetEntityCoords(pa) - GetEntityCoords(pb))
end

local function isImport(menu)
    return menu.data and menu.data.type == Config.ImportGarage
end

-- 1) Fjern "Køb" og "Lej" i import-garagen for alle, der ikke er bilforhandler
vRP.EXT.GUI:registerMenuBuilder('garage', function(menu)
    if not isImport(menu) then return end
    local user = menu.user
    if isDealer(user) then return end
    local blocked = { [lang.garage.buy.title()] = true, [lang.garage.rent.title()] = true }
    for i = #menu.options, 1, -1 do
        if blocked[menu.options[i][1]] then table.remove(menu.options, i) end
    end
    menu:addOption('🚗 Køb en importbil', nil, 'Importbiler sælges kun af en <b>bilforhandler</b> ved salgsdisken inde i Premium Deluxe.')
end)

-- Sikkerhed: selv hvis købs/leje-menuen åbnes, er den tom for ikke-forhandlere
local function emptyFor(name)
    vRP.EXT.GUI:registerMenuBuilder(name, function(menu)
        if isImport(menu) and not isDealer(menu.user) then menu.options = {} end
    end)
end
emptyFor('garage.buy')
emptyFor('garage.rent')

-- 2) Forhandlerens salg til en kunde
local function offer(dealer, buyer, model, veh)
    local price = veh[2]
    if busy[dealer.id] then return notify(dealer, 'Vent, du har allerede et tilbud ude.') end
    busy[dealer.id] = true
    notify(dealer, ('Tilbud sendt: %s for %s'):format(veh[1], kr(price)))
    local ok = buyer:request(('Bilforhandleren tilbyder dig <b>%s</b> for <b>%s</b>. Vil du købe den?'):format(veh[1], kr(price)), Config.OfferTime)
    busy[dealer.id] = nil

    if not ok then return notify(dealer, 'Kunden sagde nej (eller svarede ikke).') end
    if vRP.users[buyer.id] ~= buyer or not buyer:isReady() then return notify(dealer, 'Kunden er ikke længere i byen.') end
    if distance(dealer, buyer) > Config.MaxDistance then
        notify(buyer, 'Du gik for langt væk fra forhandleren.')
        return notify(dealer, 'Kunden gik for langt væk.')
    end
    local owned = buyer:getVehicles()
    if owned[model] then
        notify(buyer, 'Du ejer allerede den bil.')
        return notify(dealer, 'Kunden ejer allerede den bil.')
    end
    if not buyer:tryFullPayment(price) then
        notify(buyer, lang.money.not_enough())
        return notify(dealer, 'Kunden har ikke penge nok.')
    end
    owned[model] = 1 -- står i import-garagen, klar til "Mine køretøjer"
    local fee = math.floor(price * Config.Commission)
    if fee > 0 then dealer:giveWallet(fee) end
    notify(buyer, ('Tillykke med din nye <b>%s</b>! Hent den ved garagen udenfor ("Mine køretøjer").'):format(veh[1]))
    notify(dealer, ('Solgt! Du fik %s i provision.'):format(kr(fee)))
    print(('[rpr_dealer] forhandler %d solgte %s til %d for %d'):format(dealer.cid or dealer.id, model, buyer.cid or buyer.id, price))
    TriggerEvent('rpr_log', 'bilsalg', ('Forhandler #%d solgte %s til #%d for %d kr. (provision %d)'):format(dealer.cid or dealer.id, veh[1], buyer.cid or buyer.id, price, fee))
end

vRP.EXT.GUI:registerMenuBuilder('rpr_dealer.pick', function(menu)
    menu.title = 'Vælg bil til kunden'
    menu.css.header_color = 'rgba(200,16,46,0.85)'
    local buyer = menu.data.buyer
    local owned = buyer:getVehicles()
    local list = {}
    for model, veh in pairs(menu.data.vehicles) do
        if model ~= '_config' and type(veh) == 'table' and not owned[model] then list[#list + 1] = { model, veh } end
    end
    table.sort(list, function(a, b) return a[2][1] < b[2][1] end)
    for _, e in ipairs(list) do
        menu:addOption(e[2][1], function(m)
            local dealer = m.user
            dealer:closeMenu(m)
            offer(dealer, buyer, e[1], e[2])
        end, ('Pris: %s'):format(kr(e[2][2])))
    end
    if #list == 0 then menu:addOption('Kunden ejer allerede alle importbiler', nil, '') end
end)

-- 3) Salgsdisken INDE i Premium Deluxe (bilerne hentes stadig ved garagen udenfor)
local function importList()
    return vRP.EXT.Garage.cfg.garage_types[Config.ImportGarage] or {}
end

vRP.EXT.GUI:registerMenuBuilder('rpr_dealer.catalog', function(menu)
    menu.title = 'Katalog · importbiler'
    menu.css.header_color = 'rgba(200,16,46,0.85)'
    local list = {}
    for model, veh in pairs(importList()) do
        if model ~= '_config' and type(veh) == 'table' then list[#list + 1] = veh end
    end
    table.sort(list, function(a, b) return a[2] < b[2] end)
    for _, veh in ipairs(list) do menu:addOption(veh[1], nil, ('Pris: %s · Spørg en bilforhandler'):format(kr(veh[2]))) end
end)

-- N26: katalog-skærm (NUI). vRP-menuen herunder er reserve.
local function nearDesk(user)
    local ped = GetPlayerPed(user.source)
    if ped == 0 then return true end
    local c, p = GetEntityCoords(ped), Config.Showroom
    if c.x == 0 and c.y == 0 then return true end
    return #(c - vector3(p[1], p[2], p[3])) <= 6.0
end
local function openCatalog(user)
    local owned = user:getVehicles() or {}
    local list = {}
    for model, veh in pairs(importList()) do
        if model ~= '_config' and type(veh) == 'table' then
            list[#list + 1] = { model = model, name = veh[1], price = veh[2], owned = owned[model] ~= nil }
        end
    end
    table.sort(list, function(a, b) return a.price < b.price end)
    TriggerClientEvent('rpr_dealer:open', user.source, list, isDealer(user), Config.Commission)
end

-- Prøvekørsel: alle kan prøve en importbil i Config.TestTime sekunder fra kataloget
local testing, testLast = {}, {}
RegisterNetEvent('rpr_dealer:testdrive', function(model)
    local src = source
    local user = vRP.users_by_source[src]
    if not user or not user:isReady() or type(model) ~= 'string' then return end
    local veh = importList()[model]
    if model == '_config' or type(veh) ~= 'table' then return end
    if not nearDesk(user) then return end
    local now = os.time()
    if testing[user.id] and now < testing[user.id] then return notify(user, 'Du er allerede ude at prøvekøre.') end
    local left = (testLast[user.id] or 0) + Config.TestCooldown - now
    if left > 0 then return notify(user, ('Vent %d sek., før du prøvekører igen.'):format(left)) end
    testing[user.id], testLast[user.id] = now + Config.TestTime + 10, now
    TriggerClientEvent('rpr_dealer:testdrive', src, model, veh[1], Config.TestTime, Config.TestSpot, Config.Showroom)
    print(('[rpr_dealer] bruger #%d prøvekører %s'):format(user.id, model))
end)
RegisterNetEvent('rpr_dealer:testdone', function()
    local user = vRP.users_by_source[source]
    if user then testing[user.id] = nil end
end)
local sellLast = {}
RegisterNetEvent('rpr_dealer:sell', function(buyerId, model)
    local src = source
    local dealer = vRP.users_by_source[src]
    if not dealer or not dealer:isReady() or not isDealer(dealer) then return end
    local now = os.time()
    if sellLast[src] and now - sellLast[src] < 2 then return end
    sellLast[src] = now
    -- kundens karakter-ID (det der står i HUD'en og over hovedet)
    local buyer, want = nil, tonumber(buyerId)
    if want then for _, x in pairs(vRP.users) do if x.cid == want and x:isReady() then buyer = x end end end
    local veh = type(model) == 'string' and model ~= '_config' and importList()[model]
    if not buyer or not buyer:isReady() then return notify(dealer, 'Ingen spiller med det ID i byen.') end
    if buyer == dealer then return notify(dealer, 'Du kan ikke sælge til dig selv.') end
    if type(veh) ~= 'table' then return notify(dealer, 'Ukendt bil.') end
    if not nearDesk(dealer) then return notify(dealer, 'Du skal stå ved salgsdisken.') end
    if distance(dealer, buyer) > Config.MaxDistance then return notify(dealer, 'Kunden skal stå her i butikken.') end
    async(function() offer(dealer, buyer, model, veh) end)
end)
AddEventHandler('playerDropped', function() sellLast[source] = nil end)

vRP.EXT.GUI:registerMenuBuilder('rpr_dealer.showroom', function(menu)
    menu.title = 'Premium Deluxe · Bilsalg'
    menu.css.header_color = 'rgba(200,16,46,0.85)'
    local user = menu.user
    openCatalog(user)
    menu:addOption('🖥️ Åbn katalog-skærmen', function(m) openCatalog(m.user) end, 'Biler, priser og salg i én skærm.')
    menu:addOption('📋 Se katalog (liste)', function(m) m.user:openMenu('rpr_dealer.catalog') end, 'Alle importbiler og priser.')
    if isDealer(user) then
        menu:addOption('🤝 Sælg bil til kunde', function(m)
            local dealer = m.user
            local id = tonumber(dealer:prompt('Kundens ID:', ''))
            local buyer = nil
            if id then for _, x in pairs(vRP.users) do if x.cid == id and x:isReady() then buyer = x end end end
            if not buyer or not buyer:isReady() then return notify(dealer, 'Ingen spiller med det ID i byen.') end
            if buyer == dealer then return notify(dealer, 'Du kan ikke sælge til dig selv.') end
            if distance(dealer, buyer) > Config.MaxDistance then return notify(dealer, 'Kunden skal stå her i butikken.') end
            dealer:openMenu('rpr_dealer.pick', { buyer = buyer, vehicles = importList() })
        end, 'Vælg kundens ID og en bil. Kunden får et tilbud og betaler selv. Du får provision.')
    else
        menu:addOption('ℹ️ Sådan køber du', nil, 'Importbiler sælges kun af en <b>bilforhandler</b>. Når du har købt, henter du bilen ved garagen udenfor ("Mine køretøjer").')
    end
end)

local Dealer = class('RprDealer', vRP.Extension)
Dealer.event = {}
function Dealer.event:playerSpawn(user, first_spawn)
    if not first_spawn then return end
    local p = Config.Showroom
    vRP.EXT.Map.remote._addEntity(user.source, 'PoI', { blip_id = 225, blip_color = 1, marker_id = 1,
        title = 'Premium Deluxe · Bilsalg', pos = { p[1], p[2], p[3] - 1 }, scale = { 1.2, 1.2, 0.6 } })
    -- salgsdisken åbnes med E (rpr_dealer:desk), ikke automatisk
end
local deskLast = {}
RegisterNetEvent('rpr_dealer:desk', function()
    local src = source
    local user = vRP.users_by_source[src]
    if not user or not user:isReady() then return end
    local now = GetGameTimer()
    if deskLast[src] and now - deskLast[src] < 800 then return end
    deskLast[src] = now
    if nearDesk(user) then openCatalog(user) end
end)
vRP:registerExtension(Dealer)

-- N27 showroom: et udvalg af importbilerne står udstillet i Premium Deluxe (kun lokalt hos hver spiller).
-- Udvalget skifter hver 20. minut og er det samme for alle.
local SHOW_COUNT = 5
local show = {}
local function pickShowroom()
    local all = {}
    for model, v in pairs(importList()) do
        if model ~= '_config' and type(v) == 'table' then all[#all + 1] = { model = model, name = v[1], price = v[2] } end
    end
    for i = #all, 2, -1 do local j = math.random(i) all[i], all[j] = all[j], all[i] end
    show = {}
    for i = 1, math.min(SHOW_COUNT, #all) do show[i] = all[i] end
    TriggerClientEvent('rpr_dealer:showroom', -1, show)
end
RegisterNetEvent('rpr_dealer:showroomReq', function() TriggerClientEvent('rpr_dealer:showroom', source, show) end)
CreateThread(function()
    Wait(5000)
    math.randomseed(os.time())
    while true do
        pickShowroom()
        Wait(20 * 60 * 1000)
    end
end)

print('[rpr_dealer] importbiler kan kun sælges af bilforhandlere (salgsdisk inde i Premium Deluxe)')
