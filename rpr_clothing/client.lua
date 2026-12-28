local open = false
local cam = nil
local heading = 0.0
local backup = nil

-- ===== hjælpere =====
-- getItem: vare, tekstur. Hat/briller/ur m.m. og skæg/øjenbryn kan være -1 (ingen).
local function getItem(ped, c)
    if c.overlay then
        local v = GetPedHeadOverlayValue(ped, c.overlay)
        if v == 255 or v == nil then v = -1 end
        return v, 0
    end
    if c.prop then
        return GetPedPropIndex(ped, c.prop), GetPedPropTextureIndex(ped, c.prop)
    end
    return GetPedDrawableVariation(ped, c.comp), GetPedTextureVariation(ped, c.comp)
end

local function counts(ped, c, drawable)
    if c.overlay then return GetPedHeadOverlayNum(c.overlay), 0 end
    if c.prop then
        local n = GetNumberOfPedPropDrawableVariations(ped, c.prop)
        local t = drawable >= 0 and GetNumberOfPedPropTextureVariations(ped, c.prop, drawable) or 0
        return n, t
    end
    return GetNumberOfPedDrawableVariations(ped, c.comp), GetNumberOfPedTextureVariations(ped, c.comp, drawable)
end

local function canBeNone(c) return c.prop ~= nil or c.overlay ~= nil end

-- farver: hår (to farver) og skæg/øjenbryn (to farver)
local function getColors(ped, c)
    if c.hair then return GetPedHairColor(ped), GetPedHairHighlightColor(ped) end
    if c.overlay then
        local ok, _, _, c1, c2 = GetPedHeadOverlayData(ped, c.overlay)
        if ok then return c1 or 0, c2 or 0 end
        return 0, 0
    end
end

local function setColors(ped, c, c1, c2)
    if c1 == nil then return end
    if c.hair then SetPedHairColor(ped, c1, c2 or c1)
    elseif c.overlay then SetPedHeadOverlayColor(ped, c.overlay, 1, c1, c2 or c1) end
end

local function setItem(ped, c, drawable, texture)
    if c.overlay then
        local c1, c2 = getColors(ped, c)
        SetPedHeadOverlay(ped, c.overlay, drawable < 0 and 255 or drawable, 1.0)
        setColors(ped, c, c1, c2)
    elseif c.prop then
        if drawable < 0 then ClearPedProp(ped, c.prop)
        else SetPedPropIndex(ped, c.prop, drawable, math.max(texture, 0), true) end
    else
        SetPedComponentVariation(ped, c.comp, drawable, math.max(texture, 0), 0)
    end
end

local function snapshot(ped)
    local s = {}
    for i, c in ipairs(Config.Categories) do
        local d, t = getItem(ped, c)
        local c1, c2 = getColors(ped, c)
        s[i] = { d, t, c1, c2 }
    end
    return s
end

local function restore(ped, snap)
    for i, c in ipairs(Config.Categories) do
        local p = snap[i]
        if p then
            setItem(ped, c, p[1], p[2])
            if p[3] ~= nil then setColors(ped, c, p[3], p[4]) end
        end
    end
end

local function state()
    local ped = PlayerPedId()
    local out = {}
    for i, c in ipairs(Config.Categories) do
        local d, t = getItem(ped, c)
        local nd, nt = counts(ped, c, d)
        local c1, c2 = getColors(ped, c)
        local changed = false
        if backup and backup[i] then
            local b = backup[i]
            changed = b[1] ~= d or (d >= 0 and b[2] ~= t) or (b[3] ~= nil and (b[3] ~= c1 or b[4] ~= c2))
        end
        out[i] = {
            label = c.label, tab = c.tab, icon = c.icon,
            kind = c.hair and 'hair' or (c.overlay and 'overlay' or (c.prop and 'prop' or 'comp')),
            drawable = d, texture = t, maxDrawable = nd, maxTexture = nt, none = canBeNone(c),
            color1 = c1, color2 = c2, changed = changed,
        }
    end
    return out
end

local function hairPalette()
    local list = {}
    local n = GetNumHairColors()
    for i = 0, n - 1 do
        local r, g, b = GetPedHairRgbColor(i)
        list[#list + 1] = { r, g, b }
    end
    return list
end

local function notify(msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, false)
end

-- Fortæl vRP med det samme, at tøjet er ændret. Ellers gemmer vRP det først efter op til 30 sek.,
-- og så kan en død eller et genlogin lige efter give det gamle tøj tilbage.
local function pushToVrp()
    local ped = PlayerPedId()
    local custom = { modelhash = GetEntityModel(ped) }
    for i = 0, 20 do
        custom['drawable:' .. i] = { GetPedDrawableVariation(ped, i), GetPedTextureVariation(ped, i), GetPedPaletteVariation(ped, i) }
    end
    for i = 0, 10 do
        custom['prop:' .. i] = { GetPedPropIndex(ped, i), math.max(GetPedPropTextureIndex(ped, i), 0) }
    end
    custom.hair_color = { GetPedHairColor(ped), GetPedHairHighlightColor(ped) }
    for i = 0, 12 do
        local ok, index, _, pcolor, scolor, opacity = GetPedHeadOverlayData(ped, i)
        if ok then custom['overlay:' .. i] = { index, pcolor, scolor, opacity } end
    end
    -- vRP's egen tunnel: PlayerState.update({customization = ...}), uden svar (rid -1).
    -- vRP tjekker selv, at spilleren er logget ind, og gemmer kun på afsenderens egen figur.
    TriggerServerEvent('vRP.EXT.PlayerState:tunnel_req', 'update', { n = 1, { customization = custom } }, GetCurrentResourceName(), -1)
end

-- ===== kamera =====
local function camFor(cat)
    if not cam then return end
    local ped = PlayerPedId()
    local c = Config.Categories[cat] or {}
    local z, dist = 0.2, 2.2
    if c.prop == 0 or c.prop == 1 or c.prop == 2 or c.comp == 1 or c.comp == 2 or c.overlay == 1 or c.overlay == 2 then z, dist = 0.65, 0.9
    elseif c.overlay == 10 then z, dist = 0.35, 1.2
    elseif c.comp == 4 then z, dist = -0.45, 1.6
    elseif c.comp == 6 then z, dist = -0.85, 1.2 end
    -- kameraet står lidt til højre, så menuen til venstre ikke dækker figuren
    local pos = GetOffsetFromEntityInWorldCoords(ped, 0.0, dist, z) -- figuren står midt på skærmen
    local look = GetOffsetFromEntityInWorldCoords(ped, 0.0, 0.0, z)
    SetCamCoord(cam, pos.x, pos.y, pos.z)
    PointCamAtCoord(cam, look.x, look.y, look.z)
end

-- Frigiver altid mus og kamera, også hvis noget gik galt undervejs
local function releaseControls()
    SetNuiFocus(false, false)
    RenderScriptCams(false, true, 400, true, false)
    if cam then DestroyCam(cam, false); cam = nil end
    FreezeEntityPosition(PlayerPedId(), false)
end

local function closeMenu(save, reason)
    if not open then return end
    local ped = PlayerPedId()
    open = false
    if save then
        pushToVrp()
    elseif backup and not IsEntityDead(ped) then
        restore(ped, backup)
    end
    backup = nil
    releaseControls()
    SendNUIMessage({ action = 'close' })
    if reason then notify(reason) end
end

local function openMenu(startTab)
    if open then return end
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) or IsEntityDead(ped) then return end
    open = true
    backup = snapshot(ped)
    heading = GetEntityHeading(ped)
    FreezeEntityPosition(ped, true)
    ClearPedTasksImmediately(ped)
    cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    SetCamFov(cam, 45.0)
    camFor(2)
    RenderScriptCams(true, true, 400, true, false)
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', items = state(), palette = hairPalette(), tab = startTab })
end

local function nearBarber()
    local p = GetEntityCoords(PlayerPedId())
    for _, s in ipairs(Config.Barbers or {}) do
        if #(p - s) < Config.ShopRadius then return true end
    end
    return false
end

local function nearShop()
    local p = GetEntityCoords(PlayerPedId())
    for _, s in ipairs(Config.Shops) do
        if #(p - s) < Config.ShopRadius then return true end
    end
    return false
end

-- Lukker menuen ved død eller i bil, så mus og kamera aldrig hænger fast
CreateThread(function()
    while true do
        if open then
            local ped = PlayerPedId()
            if IsEntityDead(ped) or IsPedInAnyVehicle(ped, false) then closeMenu(false, 'Tøjmenuen blev lukket.') end
            Wait(250)
        else
            Wait(1000)
        end
    end
end)

-- ===== NUI =====
local function clampSet(ped, c, d, t)
    local nd = counts(ped, c, d)
    local min = canBeNone(c) and -1 or 0
    if nd <= 0 then d = min end
    if d >= nd then d = nd - 1 end
    if d < min then d = min end
    local _, nt = counts(ped, c, d)
    if nt <= 0 then t = 0 elseif t >= nt then t = nt - 1 elseif t < 0 then t = 0 end
    setItem(ped, c, d, t)
end

RegisterNUICallback('change', function(data, cb)
    local ped = PlayerPedId()
    local i = tonumber(data.index)
    local c = Config.Categories[i]
    if not c then return cb({}) end
    local d, t = getItem(ped, c)
    local nd = counts(ped, c, d)
    local min = canBeNone(c) and -1 or 0
    local dir = tonumber(data.dir) or 0
    if data.field == 'drawable' then
        d = d + dir
        if d >= nd then d = min elseif d < min then d = nd - 1 end
        t = 0
        setItem(ped, c, d, t)
    else
        local _, nt = counts(ped, c, d)
        if nt > 0 then t = (math.max(t, 0) + dir) % nt end
        setItem(ped, c, d, t)
    end
    cb({ items = state() })
end)

-- skriv et nummer direkte i feltet
RegisterNUICallback('set', function(data, cb)
    local ped = PlayerPedId()
    local c = Config.Categories[tonumber(data.index)]
    local v = math.floor(tonumber(data.value) or 0)
    if not c then return cb({}) end
    local d, t = getItem(ped, c)
    if data.field == 'drawable' then clampSet(ped, c, v, 0) else clampSet(ped, c, d, v) end
    cb({ items = state() })
end)

-- hårfarve / skægfarve: slot 1 = farve, slot 2 = sekundær (highlight)
RegisterNUICallback('color', function(data, cb)
    local ped = PlayerPedId()
    local c = Config.Categories[tonumber(data.index)]
    local v = math.floor(tonumber(data.value) or 0)
    if not c or not (c.hair or c.overlay) then return cb({}) end
    if v < 0 or v >= GetNumHairColors() then return cb({}) end
    local c1, c2 = getColors(ped, c)
    if tonumber(data.slot) == 2 then c2 = v else c1 = v end
    setColors(ped, c, c1, c2)
    cb({ items = state() })
end)

-- nulstil én del (index) eller alt til det, man havde på, da menuen blev åbnet
RegisterNUICallback('reset', function(data, cb)
    if not backup then return cb({}) end
    local ped = PlayerPedId()
    local i = tonumber(data.index)
    if i and Config.Categories[i] and backup[i] then
        local c, b = Config.Categories[i], backup[i]
        setItem(ped, c, b[1], b[2])
        if b[3] ~= nil then setColors(ped, c, b[3], b[4]) end
    else
        restore(ped, backup)
    end
    cb({ items = state() })
end)

RegisterNUICallback('focus', function(data, cb) camFor(tonumber(data.index)); cb({}) end)

RegisterNUICallback('rotate', function(data, cb)
    heading = (heading + (tonumber(data.dir) or 0) * 12.0) % 360.0
    SetEntityHeading(PlayerPedId(), heading)
    cb({})
end)

RegisterNUICallback('save', function(_, cb) closeMenu(true, 'Tøjet er gemt.'); cb({}) end)
RegisterNUICallback('cancel', function(_, cb) closeMenu(false, 'Ændringerne er fortrudt.'); cb({}) end)

-- ===== åbning =====
-- G-tasten er fjernet (ejerens ønske). Man trykker E i butikken, eller skriver /tøj eller /skin.
local function openHere()
    if nearBarber() then return openMenu('ped') end
    if Config.OnlyAtShops and not nearShop() then
        notify('Du skal være i en tøjbutik.')
        return
    end
    openMenu()
end
RegisterCommand('tøj', function() openHere() end, false)
-- /skin virker som kommando, men er ikke bundet til nogen tast
RegisterCommand('skin', function() openHere() end, false)
CreateThread(function() Wait(1000) TriggerEvent('chat:addSuggestion', '/skin', 'Åbn tøjmenuen (i en tøjbutik)') end)

-- ===== /outfit: navngivne favoritter =====
-- Gemmes lokalt på spillerens PC. Kan kun tages på i en tøjbutik (samme regel som menuen),
-- så man aldrig får tøj, man ikke ellers kunne vælge der.
local KVP = 'rpr_outfits'

local function loadOutfits()
    local raw = GetResourceKvpString(KVP)
    if not raw or raw == '' then return {} end
    local ok, t = pcall(json.decode, raw)
    return ok and type(t) == 'table' and t or {}
end

local function saveOutfits(t) SetResourceKvp(KVP, json.encode(t)) end

local function cleanName(s)
    s = tostring(s or ''):gsub('[%c<>~%^]', ''):gsub('^%s+', ''):gsub('%s+$', '')
    return s:sub(1, 24):lower()
end

local function chat(msg) TriggerEvent('chat:addMessage', { color = { 155, 77, 255 }, args = { 'Outfit', msg } }) end

RegisterCommand('outfit', function(_, args)
    local sub = (args[1] or ''):lower()
    local outfits = loadOutfits()
    local model = tostring(GetEntityModel(PlayerPedId()))

    if sub == '' or sub == 'liste' then
        local names = {}
        for name, o in pairs(outfits) do if o.model == model then names[#names + 1] = name end end
        table.sort(names)
        chat(#names == 0 and 'Ingen gemte outfits. Brug /outfit gem <navn>.' or ('Dine outfits: ' .. table.concat(names, ', ')))
        return
    end

    if sub == 'gem' then
        local name = cleanName(table.concat(args, ' ', 2))
        if name == '' then chat('Brug: /outfit gem <navn>') return end
        local count = 0
        for _ in pairs(outfits) do count = count + 1 end
        if not outfits[name] and count >= Config.MaxOutfits then chat(('Du kan højst have %d outfits.'):format(Config.MaxOutfits)) return end
        outfits[name] = { model = model, v = 2, parts = snapshot(PlayerPedId()) }
        saveOutfits(outfits)
        chat(('Gemt som "%s".'):format(name))
        return
    end

    if sub == 'slet' then
        local name = cleanName(table.concat(args, ' ', 2))
        if outfits[name] then outfits[name] = nil saveOutfits(outfits) chat(('"%s" er slettet.'):format(name))
        else chat('Det outfit findes ikke.') end
        return
    end

    -- /outfit <navn> tager det på
    local name = cleanName(table.concat(args, ' '))
    local o = outfits[name]
    if not o then chat('Det outfit findes ikke. Se /outfit liste.') return end
    if o.model ~= model then chat('Det outfit hører til en anden figur.') return end
    if o.v ~= 2 then chat('Det outfit er gemt med den gamle tøjmenu. Tag det på i menuen og gem det igen.') return end
    if Config.OnlyAtShops and not nearShop() then chat('Du skal være i en tøjbutik for at skifte outfit.') return end
    if open or IsPedInAnyVehicle(PlayerPedId(), false) then return end
    restore(PlayerPedId(), o.parts)
    pushToVrp()
    chat(('Du har nu "%s" på.'):format(name))
end, false)

TriggerEvent('chat:addSuggestion', '/outfit', 'Gem eller tag et outfit på (i tøjbutik)', {
    { name = 'gem / slet / liste / navn', help = 'fx /outfit gem fest eller /outfit fest' },
})

-- prompt og blips
CreateThread(function()
    if Config.Blips then
        for _, s in ipairs(Config.Shops) do
            local b = AddBlipForCoord(s.x, s.y, s.z)
            SetBlipSprite(b, 73); SetBlipScale(b, 0.7); SetBlipColour(b, 27); SetBlipAsShortRange(b, true)
            BeginTextCommandSetBlipName('STRING'); AddTextComponentSubstringPlayerName('Tøjbutik'); EndTextCommandSetBlipName(b)
        end
        for _, s in ipairs(Config.Barbers or {}) do
            local b = AddBlipForCoord(s.x, s.y, s.z)
            SetBlipSprite(b, 71); SetBlipScale(b, 0.7); SetBlipColour(b, 27); SetBlipAsShortRange(b, true)
            BeginTextCommandSetBlipName('STRING'); AddTextComponentSubstringPlayerName('Frisør'); EndTextCommandSetBlipName(b)
        end
    end
    while true do
        local wait = 1000
        local barber = not open and nearBarber()
        if barber or (not open and nearShop()) then
            wait = 0
            BeginTextCommandDisplayHelp('STRING')
            AddTextComponentSubstringPlayerName(barber and 'Tryk ~INPUT_CONTEXT~ for frisøren (hår, skæg, øjenbryn)' or 'Tryk ~INPUT_CONTEXT~ for at skifte tøj')
            EndTextCommandDisplayHelp(0, false, false, -1)
            if IsControlJustReleased(0, 38) and not IsPedInAnyVehicle(PlayerPedId(), false) then openHere() end
        end
        Wait(wait)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if open then closeMenu(false) else releaseControls() end
end)
