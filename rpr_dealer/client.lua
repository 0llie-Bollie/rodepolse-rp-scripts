-- Røde Pølse RP (rpr_dealer) klient: katalog-skærmen ved salgsdisken. Serveren tjekker alt ved salg.
local open = false

-- ===== N27 showroom-biler i Premium Deluxe (lokale, kan ikke køres) =====
local SPOTS = {
    vector4(-45.65, -1093.66, 25.44, 69.5),
    vector4(-48.27, -1101.86, 25.44, 297.5),
    vector4(-39.60, -1096.01, 25.44, 66.5),
    vector4(-51.21, -1096.77, 25.44, 254.5),
    vector4(-43.11, -1102.43, 25.44, 37.5),
}
local shown, cars = {}, {}
local function clearCars()
    for _, v in ipairs(cars) do if DoesEntityExist(v) then DeleteEntity(v) end end
    cars = {}
end
local spawning = false
local function spawnCars()
    if spawning then return end
    spawning = true
    clearCars()
    for i, c in ipairs(shown) do
        local s = SPOTS[i]
        if not s then break end
        local h = GetHashKey(c.model)
        if IsModelInCdimage(h) and IsModelAVehicle(h) then
            RequestModel(h)
            local t = 0
            while not HasModelLoaded(h) and t < 100 do Wait(50) t = t + 1 end
            if HasModelLoaded(h) then
                local v = CreateVehicle(h, s.x, s.y, s.z, s.w, false, false)
                SetEntityAsMissionEntity(v, true, true)
                SetVehicleOnGroundProperly(v)
                FreezeEntityPosition(v, true)
                SetEntityInvincible(v, true)
                SetVehicleDoorsLocked(v, 2)
                SetVehicleNumberPlateText(v, 'RPR SALG')
                SetVehicleDirtLevel(v, 0.0)
                SetModelAsNoLongerNeeded(h)
                cars[i] = v
            end
        end
    end
    spawning = false
end
RegisterNetEvent('rpr_dealer:showroom', function(list)
    if type(list) ~= 'table' then return end
    shown = list
    local p = GetEntityCoords(PlayerPedId())
    if #(p - vector3(-45.0, -1098.0, 26.0)) < 120.0 then spawnCars() else clearCars() end
end)
local function draw3d(x, y, z, text)
    SetTextScale(0.32, 0.32) SetTextFont(4) SetTextCentre(true) SetTextOutline()
    SetTextColour(255, 255, 255, 230)
    BeginTextCommandDisplayText('STRING') AddTextComponentSubstringPlayerName(text)
    SetDrawOrigin(x, y, z, 0) EndTextCommandDisplayText(0.0, 0.0) ClearDrawOrigin()
end
local function kr(n)
    local s = tostring(math.floor(n or 0)):reverse():gsub('(%d%d%d)', '%1.'):reverse()
    return (s:gsub('^%.', '')) .. ' kr.'
end
CreateThread(function()
    Wait(6000)
    TriggerServerEvent('rpr_dealer:showroomReq')
    local inside = false
    while true do
        local p = GetEntityCoords(PlayerPedId())
        local near = #(p - vector3(-45.0, -1098.0, 26.0)) < 120.0
        if near ~= inside then
            inside = near
            if near then spawnCars() else clearCars() end
        end
        local wait = near and 0 or 2000
        if near then
            local any = false
            for i, v in ipairs(cars) do
                if v and DoesEntityExist(v) then
                    local c = GetEntityCoords(v)
                    if #(p - c) < 4.0 and shown[i] then
                        any = true
                        draw3d(c.x, c.y, c.z + 1.3, ('%s~n~~g~%s~w~~n~Spørg en bilforhandler ved disken'):format(shown[i].name or shown[i].model, kr(shown[i].price)))
                    end
                end
            end
            if not any then wait = 250 end
        end
        Wait(wait)
    end
end)
AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() then clearCars() end end)

local function close()
    if not open then return end
    open = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

RegisterNetEvent('rpr_dealer:open', function(list, dealer, commission)
    if open then return end
    open = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', cars = list, dealer = dealer, commission = commission })
end)

RegisterNUICallback('sell', function(data, cb)
    if type(data) == 'table' then TriggerServerEvent('rpr_dealer:sell', tonumber(data.buyer), tostring(data.model or '')) end
    cb('ok')
end)
RegisterNUICallback('close', function(_, cb) close() cb('ok') end)
RegisterNUICallback('test', function(data, cb)
    if type(data) == 'table' and type(data.model) == 'string' then TriggerServerEvent('rpr_dealer:testdrive', data.model) end
    cb('ok')
end)

-- ===== Prøvekørsel =====
local test = nil -- { veh, ends, back }
local function endTest(msg)
    if not test then return end
    local t = test
    test = nil
    local ped = PlayerPedId()
    DoScreenFadeOut(400) Wait(450)
    if DoesEntityExist(t.veh) then
        if GetVehiclePedIsIn(ped, false) == t.veh then TaskLeaveVehicle(ped, t.veh, 16) Wait(100) end
        SetEntityAsMissionEntity(t.veh, true, true) DeleteVehicle(t.veh)
    end
    SetEntityCoords(ped, t.back.x, t.back.y, t.back.z - 1.0, false, false, false, false)
    Wait(300) DoScreenFadeIn(500)
    TriggerServerEvent('rpr_dealer:testdone')
    BeginTextCommandThefeedPost('STRING') AddTextComponentSubstringPlayerName(msg or 'Prøveturen er slut.') EndTextCommandThefeedPostTicker(false, false)
end
RegisterNetEvent('rpr_dealer:testdrive', function(model, name, secs, spot, back)
    if test or type(spot) ~= 'table' then return end
    close()
    local h = GetHashKey(model)
    if not IsModelInCdimage(h) then TriggerServerEvent('rpr_dealer:testdone') return end
    RequestModel(h)
    local n = 0
    while not HasModelLoaded(h) and n < 200 do Wait(50) n = n + 1 end
    if not HasModelLoaded(h) then TriggerServerEvent('rpr_dealer:testdone') return end
    DoScreenFadeOut(300) Wait(350)
    local v = CreateVehicle(h, spot[1], spot[2], spot[3], spot[4] or 0.0, true, false)
    SetModelAsNoLongerNeeded(h)
    SetVehicleNumberPlateText(v, 'PROEVE')
    SetVehicleOnGroundProperly(v)
    SetVehicleDirtLevel(v, 0.0)
    SetVehicleEngineOn(v, true, true, false)
    SetPedIntoVehicle(PlayerPedId(), v, -1)
    DoScreenFadeIn(400)
    test = { veh = v, ends = GetGameTimer() + (tonumber(secs) or 60) * 1000, back = vector3(back[1], back[2], back[3]), out = 0, name = name }
end)
CreateThread(function()
    while true do
        if test then
            local ped = PlayerPedId()
            local left = math.ceil((test.ends - GetGameTimer()) / 1000)
            SetTextFont(4) SetTextScale(0.5, 0.5) SetTextCentre(true) SetTextOutline() SetTextColour(255, 255, 255, 235)
            BeginTextCommandDisplayText('STRING') AddTextComponentSubstringPlayerName(('Prøvetur: ~r~%s~w~ · %d sek. tilbage'):format(test.name or '', math.max(0, left)))
            EndTextCommandDisplayText(0.5, 0.92)
            if left <= 0 then endTest('Prøveturen er slut. Spørg en bilforhandler, hvis du vil købe bilen.')
            elseif not DoesEntityExist(test.veh) or IsEntityDead(test.veh) or IsEntityDead(ped) then endTest('Prøveturen blev afbrudt.')
            elseif GetVehiclePedIsIn(ped, false) ~= test.veh then
                test.out = test.out + 1
                if test.out > 300 then endTest('Du forlod prøvebilen.') end -- ca. 5 sek.
            else test.out = 0 end
            Wait(0)
        else
            Wait(500)
        end
    end
end)
AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() and test and DoesEntityExist(test.veh) then DeleteVehicle(test.veh) end end)

CreateThread(function()
    while true do
        Wait(500)
        if open and (IsEntityDead(PlayerPedId()) or GetEntitySpeed(PlayerPedId()) > 3.0) then close() end
    end
end)
AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() and open then SetNuiFocus(false, false) end end)

-- salgsdisken: tryk E (ingen automatisk menu)
local DESK = vector3(-33.78, -1102.02, 26.42)
CreateThread(function()
    while true do
        local wait = 1000
        if not open then
            local ped = PlayerPedId()
            local d = #(GetEntityCoords(ped) - DESK)
            if d < 25.0 then wait = 250 end
            if d < 1.8 and not IsPedInAnyVehicle(ped, false) then
                wait = 0
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName('Tryk ~INPUT_CONTEXT~ for bil-kataloget')
                EndTextCommandDisplayHelp(0, false, false, -1)
                if IsControlJustReleased(0, 38) then TriggerServerEvent('rpr_dealer:desk') end
            end
        end
        Wait(wait)
    end
end)