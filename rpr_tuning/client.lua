-- Røde Pølse RP (rpr_tuning) klient: prøv dele på bilen, betal på serveren, ellers sættes bilen tilbage.
local open, veh, orig, waiting = false, nil, nil, false
local autoDone, stillSince = false, nil

local function read(v)
    local s = { levels = {}, toggles = {} }
    for _, l in ipairs(Config.Levels) do s.levels[l.key] = GetVehicleMod(v, l.mod) end
    for _, t in ipairs(Config.Toggles) do s.toggles[t.key] = IsToggleModOn(v, t.mod) end
    s.paint1, s.paint2 = GetVehicleColours(v)
    s.tint = GetVehicleWindowTint(v)
    local any = false
    for i = 0, 3 do if IsVehicleNeonLightEnabled(v, i) then any = true end end
    s.neon = any and -2 or -1 -- -2 = har neon i en farve vi ikke kender
    return s
end

local function setNeon(v, id)
    for _, n in ipairs(Config.Neons) do
        if n[1] == id then
            local on = id >= 0
            for i = 0, 3 do SetVehicleNeonLightEnabled(v, i, on) end
            if on then SetVehicleNeonLightsColour(v, n[3], n[4], n[5]) end
            return
        end
    end
end

local function apply(v, s)
    SetVehicleModKit(v, 0)
    for _, l in ipairs(Config.Levels) do if s.levels[l.key] ~= nil then SetVehicleMod(v, l.mod, s.levels[l.key], false) end end
    for _, t in ipairs(Config.Toggles) do if s.toggles[t.key] ~= nil then ToggleVehicleMod(v, t.mod, s.toggles[t.key]) end end
    if s.paint1 then SetVehicleColours(v, s.paint1, s.paint2 or s.paint1) end
    if s.tint then SetVehicleWindowTint(v, s.tint) end
    if s.neon and s.neon ~= -2 then setNeon(v, s.neon) end
end

-- parkeringsgaragerne fra rpr_garage (kun x og y)
local Garages = {}
do
    local src = Config.AtGarages and LoadResourceFile('rpr_garage', 'config.lua')
    if src then
        local env = {}
        local f = load(src, '@rpr_garage/config.lua', 't', env)
        if f and pcall(f) and env.Config and env.Config.Garages then
            for _, gg in ipairs(env.Config.Garages) do Garages[#Garages + 1] = { x = gg[2], y = gg[3] } end
        end
    end
end
RegisterNetEvent('rpr_garage:list', function(list)
    if not Config.AtGarages or type(list) ~= 'table' then return end
    Garages = {}
    for _, gg in ipairs(list) do Garages[#Garages + 1] = { x = gg.x, y = gg.y } end
end)
local function nearGarage(p, extra)
    for _, gg in ipairs(Garages) do
        local dx, dy = p.x - gg.x, p.y - gg.y
        if dx * dx + dy * dy < (Config.GarageRadius + (extra or 0)) ^ 2 then return true end
    end
    return false
end

local function nearShop()
    local p = GetEntityCoords(PlayerPedId())
    for _, s in ipairs(Config.Shops) do if #(p - s) < Config.Radius then return true end end
    return false
end

local function close(revert)
    if not open then return end
    open = false
    if revert and veh and DoesEntityExist(veh) and orig then apply(veh, orig) end
    if veh and DoesEntityExist(veh) then FreezeEntityPosition(veh, false) end
    veh, orig, waiting = nil, nil, false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

local function openShop()
    local ped = PlayerPedId()
    local v = GetVehiclePedIsIn(ped, false)
    if v == 0 or GetPedInVehicleSeat(v, -1) ~= ped then return end
    SetVehicleModKit(v, 0)
    veh, orig = v, read(v)
    local max = {}
    for _, l in ipairs(Config.Levels) do max[l.key] = math.min(GetNumVehicleMods(v, l.mod), #l.prices) end
    FreezeEntityPosition(v, true)
    open = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', cfg = { levels = Config.Levels, toggles = Config.Toggles, paints = Config.Paints, tints = Config.Tints, neons = Config.Neons,
        paintPrice = Config.PaintPrice, tintPrice = Config.TintPrice, neonPrice = Config.NeonPrice }, cur = orig, max = max,
        repair = true, repairPrice = Config.RepairPrice })
end

-- skærmen sender hele den ønskede tilstand; vi prøver den på bilen med det samme
RegisterNUICallback('preview', function(s, cb)
    if open and veh and DoesEntityExist(veh) and type(s) == 'table' then
        local full = { levels = {}, toggles = {} }
        for k, v in pairs(orig.levels) do full.levels[k] = (s.levels and tonumber(s.levels[k])) or v end
        for k, v in pairs(orig.toggles) do if s.toggles and s.toggles[k] ~= nil then full.toggles[k] = s.toggles[k] and true or false else full.toggles[k] = v end end
        full.paint1 = tonumber(s.paint1) or orig.paint1
        full.paint2 = tonumber(s.paint2) or orig.paint2
        full.tint = tonumber(s.tint) or orig.tint
        full.neon = tonumber(s.neon) or orig.neon
        apply(veh, full)
    end
    cb('ok')
end)
RegisterNUICallback('pay', function(cart, cb)
    if open and not waiting and type(cart) == 'table' then
        waiting = true
        TriggerServerEvent('rpr_tuning:pay', cart)
    end
    cb('ok')
end)
RegisterNetEvent('rpr_tuning:result', function(ok)
    if not open then return end
    waiting = false
    if ok then close(false) else SendNUIMessage({ action = 'failed' }) end
end)
RegisterNUICallback('close', function(_, cb) close(true) cb('ok') end)
RegisterNUICallback('repair', function(_, cb)
    close(true)
    TriggerServerEvent('rpr_tuning:repair')
    cb('ok')
end)

CreateThread(function()
    for _, s in ipairs(Config.Shops) do
        local b = AddBlipForCoord(s.x, s.y, s.z)
        SetBlipSprite(b, 72) SetBlipScale(b, 0.7) SetBlipColour(b, 1) SetBlipAsShortRange(b, true)
        BeginTextCommandSetBlipName('STRING') AddTextComponentSubstringPlayerName('Tuning') EndTextCommandSetBlipName(b)
    end
    while true do
        local wait = 1000
        local ped = PlayerPedId()
        local here = nearShop()
        if not here then autoDone, stillSince = false, nil end
        if not open and here then
            local v = GetVehiclePedIsIn(ped, false)
            if v ~= 0 and GetPedInVehicleSeat(v, -1) == ped then
                wait = 0
                -- menuen åbner af sig selv, når man holder stille et øjeblik (én gang pr. besøg); E åbner igen
                if not autoDone then
                    if GetEntitySpeed(v) < 1.0 then
                        stillSince = stillSince or GetGameTimer()
                        if GetGameTimer() - stillSince > 800 then autoDone = true openShop() end
                    else stillSince = nil end
                end
                if not open then
                    BeginTextCommandDisplayHelp('STRING')
                    AddTextComponentSubstringPlayerName('Hold stille, eller tryk ~INPUT_CONTEXT~ for værkstedet (tuning og reparation)')
                    EndTextCommandDisplayHelp(0, false, false, -1)
                    if IsControlJustReleased(0, 38) then openShop() end
                end
            end
        elseif open and (IsEntityDead(ped) or not veh or not DoesEntityExist(veh) or GetVehiclePedIsIn(ped, false) ~= veh) then
            close(true)
        end
        Wait(wait)
    end
end)
AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() and open then close(true) end end)

-- åbnet fra garagemenuen (rpr_garage)
AddEventHandler('rpr_tuning:openHere', function()
    if open then return end
    local p = GetEntityCoords(PlayerPedId())
    if nearShop() or nearGarage(p) then openShop() end
end)

RegisterNetEvent('rpr_tuning:repaired', function()
    local v = GetVehiclePedIsIn(PlayerPedId(), false)
    if v == 0 then return end
    SetVehicleFixed(v) SetVehicleDeformationFixed(v)
    SetVehicleEngineHealth(v, 1000.0) SetVehicleBodyHealth(v, 1000.0) SetVehiclePetrolTankHealth(v, 1000.0)
    SetVehicleDirtLevel(v, 0.0) WashDecalsFromVehicle(v, 1.0)
end)
