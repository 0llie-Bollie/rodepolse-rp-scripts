-- Røde Pølse RP: inventar (F2). Venstre = dig, højre = jorden. Serveren styrer alt indhold.
local open = false
local wantOpen = false -- kun F2 må åbne skærmen; andre svar opdaterer bare listen
local order = {}   -- rækkefølge på dine pladser (gemmes lokalt): { fullid, ... }
local lastItems = {}

local function loadOrder()
    local s = GetResourceKvpString('rpr_inv_order')
    if s then local ok, t = pcall(json.decode, s) if ok and type(t) == 'table' then order = t end end
end
local function saveOrder() SetResourceKvp('rpr_inv_order', json.encode(order)) end
loadOrder()

-- hvad står jeg ved? I en bil = handskerum, ved et bagagerum = bagagerum, ellers jorden
local trunkVeh = nil
-- afstand fra spilleren til bagagerummet. Mange modbiler har "boot"-knoglen et forkert sted
-- (eller foran, på biler med motoren bagi), så bilens bagende tæller altid også.
local function flat(a, b) return #(vector2(a.x, a.y) - vector2(b.x, b.y)) end
local function bootDist(v, c)
    local mn = GetModelDimensions(GetEntityModel(v))
    local d = flat(GetOffsetFromEntityInWorldCoords(v, 0.0, mn.y - 0.3, 0.0), c)
    local bone = GetEntityBoneIndexByName(v, 'boot')
    if bone ~= -1 then
        local bd = flat(GetWorldPositionOfEntityBone(v, bone), c)
        if bd < d then d = bd end
    end
    return d
end
-- lagerskabe og arbejdsborde (fra serveren)
local stashes, benches = {}, {}
RegisterNetEvent('rpr_inventory:spots', function(s, b) stashes = s or {} benches = b or {} end)
local function nearSpot(list, r)
    local c = GetEntityCoords(PlayerPedId())
    local best, bd
    for _, p in ipairs(list) do
        local d = #(c - vector3(p.x, p.y, p.z + 0.95))
        if d <= r and (not bd or d < bd) then best, bd = p, d end
    end
    return best
end
local function context()
    local ped = PlayerPedId()
    local st = not IsPedInAnyVehicle(ped, false) and nearSpot(stashes, Config.StashDistance)
    if st and st.ok then return { kind = 'stash', id = st.id } end
    local veh = GetVehiclePedIsIn(ped, false)
    if veh ~= 0 then
        if NetworkGetEntityIsNetworked(veh) then return { kind = 'glove', net = NetworkGetNetworkIdFromEntity(veh) } end
        return nil
    end
    local c = GetEntityCoords(ped)
    local best, bd
    for _, v in ipairs(GetGamePool('CVehicle')) do
        if #(GetEntityCoords(v) - c) < 8.0 and NetworkGetEntityIsNetworked(v) then
            local d = bootDist(v, c)
            if d < 2.3 and math.abs(GetEntityCoords(v).z - c.z) < 2.5 and (not bd or d < bd) then best, bd = v, d end
        end
    end
    if best then return { kind = 'trunk', net = NetworkGetNetworkIdFromEntity(best) }, best end
end

local function close()
    if not open then return end
    if trunkVeh and DoesEntityExist(trunkVeh) then SetVehicleDoorShut(trunkVeh, 5, false) end
    trunkVeh = nil
    open = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

RegisterCommand('inventar', function()
    if open then close() return end
    if IsPauseMenuActive() or IsPedDeadOrDying(PlayerPedId(), true) then return end
    wantOpen = true
    local want, veh = context()
    if veh and GetVehicleDoorLockStatus(veh) < 2 then trunkVeh = veh SetVehicleDoorOpen(veh, 5, false, false) end
    TriggerServerEvent('rpr_inventory:open', want)
end, false)
RegisterKeyMapping('inventar', 'Åbn inventar', 'keyboard', Config.InventoryKey)

RegisterNetEvent('rpr_inventory:data', function(d)
    lastItems = d.items or {}
    if not open then
        if not wantOpen and not d.force then return end
        open = true
        SetNuiFocus(true, true)
    end
    wantOpen = false
    SendNUIMessage({ action = 'open', data = d, icons = Config.Icons, order = order })
end)

RegisterNUICallback('close', function(_, cb) close() cb({}) end)
RegisterNUICallback('use', function(d, cb)
    -- ammunition og våben: luk, så man ser våbnet i hånden
    if d.base == 'wbody' then close() end
    TriggerServerEvent('rpr_inventory:use', d.id, d.amount) cb({})
end)
RegisterNUICallback('give', function(d, cb) TriggerServerEvent('rpr_inventory:give', d.id, d.amount) cb({}) end)
RegisterNUICallback('drop', function(d, cb) TriggerServerEvent('rpr_inventory:drop', d.id, d.amount) cb({}) end)
RegisterNUICallback('pickup', function(d, cb) TriggerServerEvent('rpr_inventory:pickup', d.id, d.amount) cb({}) end)
RegisterNUICallback('buy', function(d, cb) TriggerServerEvent('rpr_inventory:buy', d.id, d.amount) cb({}) end)
RegisterNUICallback('craft', function(d, cb) TriggerServerEvent('rpr_inventory:craft', d.id, d.amount) cb({}) end)
RegisterNUICallback('order', function(d, cb)
    if type(d.order) == 'table' then order = d.order saveOrder() end
    cb({})
end)

-- ===== tast 1-5: brug tingen i plads 1-5 =====
local function itemInSlot(n)
    local have = {}
    for _, it in ipairs(lastItems) do have[it.id] = it end
    -- samme regel som layout() i app.js: order[i] = '' (tom), 'id' (resten) eller { id, n } (delt stak)
    local rem, slots, first = {}, {}, {}
    for _, it in ipairs(lastItems) do rem[it.id] = it.amount or 1 end
    local function put(i, id) slots[i] = have[id] if not first[id] or i < first[id] then first[id] = i end end
    local idx = {}
    for i in pairs(order) do if type(i) == 'number' then idx[#idx + 1] = i end end
    table.sort(idx)
    for _, i in ipairs(idx) do
        local e = order[i]
        if type(e) == 'table' and type(e.id) == 'string' and have[e.id] and (rem[e.id] or 0) > 0 then
            local c = math.min(math.max(1, math.floor(tonumber(e.n) or 1)), rem[e.id])
            put(i, e.id) rem[e.id] = rem[e.id] - c
        end
    end
    for _, i in ipairs(idx) do
        local e = order[i]
        if type(e) == 'string' and e ~= '' and have[e] and not slots[i] and (rem[e] or 0) > 0 then put(i, e) rem[e] = 0 end
    end
    local k = 1
    for _, it in ipairs(lastItems) do
        if (rem[it.id] or 0) > 0 then
            if not first[it.id] then while slots[k] do k = k + 1 end put(k, it.id) end
            rem[it.id] = 0
        end
    end
    return slots[n]
end

if Config.Hotbar then
    for i = 1, 5 do
        RegisterCommand('rpr_slot' .. i, function()
            if open or IsPauseMenuActive() then return end
            local it = itemInSlot(i)
            if it then TriggerServerEvent('rpr_inventory:use', it.id, 0) end
            -- vis hotbaren i 3 sek., som i ox_inventory
            SendNUIMessage({ action = 'hotbar', items = lastItems, order = order, icons = Config.Icons })
        end, false)
        RegisterKeyMapping('rpr_slot' .. i, ('Brug ting i plads %d'):format(i), 'keyboard', tostring(i))
    end
    -- hent listen én gang, så 1-5 virker før man har åbnet F2
    CreateThread(function() Wait(8000) TriggerServerEvent('rpr_inventory:open') end)
end

-- ===== bunker på jorden: lille markør =====
local piles = {}
RegisterNetEvent('rpr_inventory:piles', function(list) piles = list or {} end)
CreateThread(function() Wait(5000) TriggerServerEvent('rpr_inventory:pilesRequest') end)
CreateThread(function()
    while true do
        local sleep = 1000
        if #piles > 0 then
            local c = GetEntityCoords(PlayerPedId())
            for _, p in ipairs(piles) do
                local d = #(c - vector3(p.x, p.y, p.z))
                if d < 20.0 then
                    sleep = 0
                    DrawMarker(20, p.x, p.y, p.z + 0.35, 0, 0, 0, 0, 180.0, 0, 0.25, 0.25, 0.2, 215, 38, 46, 170, true, true, 2, false, nil, nil, false)
                    if d < 2.5 and not open then
                        BeginTextCommandDisplayHelp('STRING')
                        AddTextComponentSubstringPlayerName('Der ligger ting på jorden. Tryk ~y~F2~w~ for at se dem.')
                        EndTextCommandDisplayHelp(0, false, false, -1)
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

-- ===== lagerskabe (F2 ved skabet) og arbejdsborde (E ved bordet) =====
CreateThread(function()
    while true do
        local sleep = 1000
        local c = GetEntityCoords(PlayerPedId())
        for _, p in ipairs(stashes) do
            local d = #(c - vector3(p.x, p.y, p.z + 0.95))
            if d < 15.0 then
                sleep = 0
                DrawMarker(1, p.x, p.y, p.z, 0, 0, 0, 0, 0, 0, 1.0, 1.0, 0.25, 52, 152, 219, 140, false, false, 2, false, nil, nil, false)
                if d < Config.StashDistance and not open then
                    BeginTextCommandDisplayHelp('STRING')
                    AddTextComponentSubstringPlayerName(p.ok and ('Tryk ~y~F2~w~ for at åbne ' .. tostring(p.label)) or (tostring(p.label) .. ' er låst for dig.'))
                    EndTextCommandDisplayHelp(0, false, false, -1)
                end
            end
        end
        for _, p in ipairs(benches) do
            local d = #(c - vector3(p.x, p.y, p.z + 0.95))
            if d < 15.0 then
                sleep = 0
                DrawMarker(1, p.x, p.y, p.z, 0, 0, 0, 0, 0, 0, 1.0, 1.0, 0.25, 230, 126, 34, 140, false, false, 2, false, nil, nil, false)
                if d < 2.0 and not open then
                    BeginTextCommandDisplayHelp('STRING')
                    AddTextComponentSubstringPlayerName(p.ok and ('Tryk ~INPUT_CONTEXT~ for at bruge ' .. tostring(p.label)) or (tostring(p.label) .. ' er ikke for dig.'))
                    EndTextCommandDisplayHelp(0, false, false, -1)
                    if p.ok and IsControlJustReleased(0, 38) then
                        wantOpen = true
                        TriggerServerEvent('rpr_inventory:open', { kind = 'craft', id = p.id })
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

-- intet skyderi eller kamera mens inventaret er åbent
CreateThread(function()
    while true do
        if open then
            DisableControlAction(0, 1, true) DisableControlAction(0, 2, true)
            DisableControlAction(0, 24, true) DisableControlAction(0, 25, true)
            DisableControlAction(0, 142, true) DisableControlAction(0, 257, true)
            if IsPedDeadOrDying(PlayerPedId(), true) then close() end
            Wait(0)
        else
            Wait(400)
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then close() end
end)

CreateThread(function()
    Wait(1000)
    TriggerEvent('chat:addSuggestion', '/inventar', 'Åbn dit inventar (F2)')
    TriggerEvent('chat:addSuggestion', '/serienr', 'Slå et våbens serienummer op (politi)', { { name = 'nummer', help = 'fx RP123456' } })
    TriggerEvent('chat:addSuggestion', '/lavlager', 'Ejer: lav et lagerskab her', { { name = 'id', help = 'kort navn, fx politi1' }, { name = 'gruppe', help = 'police, ems, ballas ... eller alle' }, { name = 'kg', help = 'valgfrit, standard 300' }, { name = 'navn', help = 'valgfrit' } })
    TriggerEvent('chat:addSuggestion', '/fjernlager', 'Ejer: fjern et lagerskab', { { name = 'id', help = '' } })
    TriggerEvent('chat:addSuggestion', '/lavcrafting', 'Ejer: lav et arbejdsbord her', { { name = 'id', help = '' }, { name = 'gruppe', help = 'valgfrit (alle kan ellers bruge det)' }, { name = 'navn', help = 'valgfrit' } })
    TriggerEvent('chat:addSuggestion', '/fjerncrafting', 'Ejer: fjern et arbejdsbord', { { name = 'id', help = '' } })
end)
