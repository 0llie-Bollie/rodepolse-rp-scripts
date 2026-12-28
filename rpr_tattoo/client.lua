-- Røde Pølse RP (rpr_tattoo) klient: saloner, prøv-på og påføring af gemte tatoveringer.
local owned = {}      -- { {samling, navn}, ... } fra serveren
local open = false
local preview = nil   -- { samling, navn } der prøves lige nu
local cam

local function gender()
    local m = GetEntityModel(PlayerPedId())
    if m == GetHashKey('mp_m_freemode_01') then return 'M' end
    if m == GetHashKey('mp_f_freemode_01') then return 'F' end
end

local function apply()
    local ped = PlayerPedId()
    ClearPedDecorations(ped)
    for _, t in ipairs(owned) do
        AddPedDecorationFromHashes(ped, GetHashKey(t[1]), GetHashKey(t[2]))
    end
    if preview then AddPedDecorationFromHashes(ped, GetHashKey(preview[1]), GetHashKey(preview[2])) end
end

RegisterNetEvent('rpr_tattoo:list', function(list)
    if type(list) ~= 'table' then return end
    owned = list
    apply()
    if open then SendNUIMessage({ action = 'owned', owned = owned }) end
end)

-- tøj- og figurskift kan fjerne tatoveringer: læg dem på igen af og til
CreateThread(function()
    Wait(8000)
    TriggerServerEvent('rpr_tattoo:request')
    local lastModel
    while true do
        Wait(5000)
        local m = GetEntityModel(PlayerPedId())
        if m ~= lastModel then lastModel = m apply() end
    end
end)
AddEventHandler('playerSpawned', function() SetTimeout(2000, apply) end)

-- alle tatoveringer, spillet kender, for denne figur, sorteret efter kropsdel
local catalog
local function buildCatalog(g)
    local out = {}
    for _, c in ipairs(Config.Collections) do
        local coll, fmt, a, b, suffix = c[1], c[2], c[3], c[4], c[5]
        local ch = GetHashKey(coll)
        for i = a, b do
            local name = suffix and fmt:format(i, g) or fmt:format(g, i)
            local zone = GetPedDecorationZoneFromHashes(ch, GetHashKey(name))
            if zone and zone >= 0 and zone <= 5 then
                out[#out + 1] = { coll = coll, name = name, zone = zone }
            end
        end
    end
    return out
end

local ZONE_CAM = { [0] = { 0.3, 1.6 }, [1] = { 0.65, 0.9 }, [2] = { 0.3, 1.3 }, [3] = { 0.3, 1.3 }, [4] = { -0.5, 1.5 }, [5] = { -0.5, 1.5 } }
local function camFor(zone)
    local ped = PlayerPedId()
    local z = ZONE_CAM[zone] or ZONE_CAM[0]
    local off = GetOffsetFromEntityInWorldCoords(ped, 0.0, z[2], z[1])
    SetCamCoord(cam, off.x, off.y, off.z)
    local p = GetOffsetFromEntityInWorldCoords(ped, 0.0, 0.0, z[1])
    PointCamAtCoord(cam, p.x, p.y, p.z)
end

local function close()
    if not open then return end
    open = false
    preview = nil
    apply()
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    FreezeEntityPosition(PlayerPedId(), false)
    if cam then RenderScriptCams(false, true, 300, true, false) DestroyCam(cam, false) cam = nil end
end

local function openShop()
    local g = gender()
    if not g then
        BeginTextCommandThefeedPost('STRING') AddTextComponentSubstringPlayerName('Tatoveringer virker kun på freemode-figurer.') EndTextCommandThefeedPostTicker(false, false)
        return
    end
    catalog = buildCatalog(g)
    open = true
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, true)
    ClearPedTasksImmediately(ped)
    cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    SetCamFov(cam, 45.0)
    camFor(0)
    RenderScriptCams(true, true, 400, true, false)
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', catalog = catalog, owned = owned, price = Config.Price, remove = Config.RemovePrice })
end

RegisterNUICallback('zone', function(d, cb) if cam then camFor(tonumber(d.zone) or 0) end cb('ok') end)
RegisterNUICallback('preview', function(d, cb)
    if type(d.coll) == 'string' and type(d.name) == 'string' then preview = { d.coll, d.name } else preview = nil end
    apply()
    cb('ok')
end)
RegisterNUICallback('turn', function(d, cb)
    local ped = PlayerPedId()
    SetEntityHeading(ped, GetEntityHeading(ped) + (tonumber(d.dir) or 1) * 45.0)
    if cam then camFor(tonumber(d.zone) or 0) end
    cb('ok')
end)
RegisterNUICallback('buy', function(d, cb) TriggerServerEvent('rpr_tattoo:buy', tostring(d.coll), tostring(d.name)) preview = nil cb('ok') end)
RegisterNUICallback('remove', function(d, cb) TriggerServerEvent('rpr_tattoo:remove', tostring(d.coll), tostring(d.name)) cb('ok') end)
RegisterNUICallback('close', function(_, cb) close() cb('ok') end)

local function nearShop()
    local p = GetEntityCoords(PlayerPedId())
    for _, s in ipairs(Config.Shops) do if #(p - s) < Config.Radius then return true end end
    return false
end

CreateThread(function()
    for _, s in ipairs(Config.Shops) do
        local b = AddBlipForCoord(s.x, s.y, s.z)
        SetBlipSprite(b, 75) SetBlipScale(b, 0.7) SetBlipColour(b, 1) SetBlipAsShortRange(b, true)
        BeginTextCommandSetBlipName('STRING') AddTextComponentSubstringPlayerName('Tatovør') EndTextCommandSetBlipName(b)
    end
    while true do
        local wait = 1000
        if not open and nearShop() then
            wait = 0
            BeginTextCommandDisplayHelp('STRING')
            AddTextComponentSubstringPlayerName('Tryk ~INPUT_CONTEXT~ for tatovøren')
            EndTextCommandDisplayHelp(0, false, false, -1)
            if IsControlJustReleased(0, 38) and not IsPedInAnyVehicle(PlayerPedId(), false) then openShop() end
        elseif open and (IsEntityDead(PlayerPedId()) or not nearShop()) then
            close()
        end
        Wait(wait)
    end
end)

AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() and open then close() end end)
