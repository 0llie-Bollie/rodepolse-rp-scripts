-- Røde Pølse RP staff-panel. F9: staff får panelet, alle andre får vRP's menu som før.
local rank, rankName = 0, nil
local open = false

RegisterNetEvent('rpr_staff:rank', function(lvl, name) rank = tonumber(lvl) or 0 rankName = name end)
CreateThread(function() Wait(4000) TriggerServerEvent('rpr_staff:whoami') end)

local function close()
    if not open then return end
    open = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

-- F9 er vRP's menutast (control 56). For staff slår vi den fra her og åbner panelet i stedet.
CreateThread(function()
    while true do
        if rank > 0 then
            DisableControlAction(0, 56, true)
            if IsDisabledControlJustPressed(0, 56) and not IsPauseMenuActive() then
                if open then close() else TriggerServerEvent('rpr_staff:open') end
            end
            Wait(0)
        else
            Wait(1000)
        end
    end
end)

RegisterNetEvent('rpr_staff:data', function(d)
    open = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', data = d })
end)
RegisterNetEvent('rpr_staff:players', function(list) SendNUIMessage({ action = 'players', players = list }) end)
RegisterNetEvent('rpr_staff:calls', function(list) SendNUIMessage({ action = 'calls', calls = list }) end)
RegisterNUICallback('call', function(d, cb)
    if d.action == 'goto' then close() end
    TriggerServerEvent('rpr_staff:call', tostring(d.action or ''), tonumber(d.n))
    cb({})
end)
CreateThread(function()
    TriggerEvent('chat:addSuggestion', '/staff', 'Tilkald staff (også i F9-menuen)', { { name = 'grund', help = 'kort, fx "bil sidder fast"' } })
    TriggerEvent('chat:addSuggestion', '/tilkald', 'Tilkald staff', { { name = 'grund', help = 'kort' } })
end)

RegisterNUICallback('close', function(_, cb) close() cb({}) end)
RegisterNUICallback('setperm', function(d, cb) if type(d) == 'table' then TriggerServerEvent('rpr_staff:setperm', d.group, d.perm, d.on == true) end cb({}) end)
RegisterNUICallback('setuperm', function(d, cb) if type(d) == 'table' then TriggerServerEvent('rpr_staff:setuperm', tonumber(d.uid), d.perm, d.on == true) end cb({}) end)
RegisterNetEvent('rpr_staff:perms', function(e) SendNUIMessage({ action = 'perms', editor = e }) end)
RegisterNUICallback('refresh', function(_, cb) TriggerServerEvent('rpr_staff:open') cb({}) end)
RegisterNUICallback('act', function(d, cb)
    -- handlinger der flytter dig eller kameraet: luk panelet først
    if d.action == 'spectate' or d.action == 'noclip' or d.action == 'waypoint' or d.action == 'car' or d.action == 'goto' then close() end
    TriggerServerEvent('rpr_staff:act', d.action, d.target, d.arg)
    cb({})
end)
RegisterNUICallback('vrpmenu', function(d, cb) close() TriggerServerEvent('rpr_staff:vrpmenu', d.which) cb({}) end)

-- ===== frys =====
local isFrozen = false
RegisterNetEvent('rpr_staff:freeze', function(state)
    isFrozen = state and true or false
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, isFrozen)
    local veh = GetVehiclePedIsIn(ped, false)
    if veh ~= 0 then FreezeEntityPosition(veh, isFrozen) end
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(isFrozen and 'Du er frosset af staff.' or 'Du kan bevæge dig igen.')
    EndTextCommandThefeedPostTicker(false, false)
end)
CreateThread(function()
    while true do
        if isFrozen then
            DisableControlAction(0, 24, true) DisableControlAction(0, 25, true) DisableControlAction(0, 75, true)
            Wait(0)
        else Wait(500) end
    end
end)

-- ===== se med (spectate) =====
local spec = nil -- { back = vector3, target = serverId }
local function stopSpectate()
    if not spec then return end
    local ped = PlayerPedId()
    NetworkSetInSpectatorMode(false, ped)
    SetEntityCoords(ped, spec.back.x, spec.back.y, spec.back.z - 1.0, false, false, false, false)
    FreezeEntityPosition(ped, false)
    SetEntityVisible(ped, true, false)
    SetEntityCollision(ped, true, true)
    SetEntityInvincible(ped, false)
    spec = nil
end
-- god mode fra F9: holdes ved hver frame, fordi noclip, koma, spawn og andre scripts ellers slår udødelighed fra
local god = false
RegisterNetEvent('rpr_staff:god', function(on)
    god = on == true
    if god then
        CreateThread(function()
            while god do
                local ped, pid = PlayerPedId(), PlayerId()
                SetEntityInvincible(ped, true) SetPlayerInvincible(pid, true)
                SetEntityProofs(ped, true, true, true, true, true, true, true, true)
                SetEntityCanBeDamaged(ped, false)
                local max = GetEntityMaxHealth(ped)
                if GetEntityHealth(ped) < max then SetEntityHealth(ped, max) end
                Wait(0)
            end
            local ped = PlayerPedId()
            SetEntityInvincible(ped, false) SetPlayerInvincible(PlayerId(), false)
            SetEntityProofs(ped, false, false, false, false, false, false, false, false)
            SetEntityCanBeDamaged(ped, true)
        end)
    end
end)

RegisterNetEvent('rpr_staff:spectate', function(serverId, pos)
    if spec then stopSpectate() return end
    local ped = PlayerPedId()
    spec = { back = GetEntityCoords(ped), target = serverId }
    SetEntityVisible(ped, false, false)
    SetEntityCollision(ped, false, false)
    SetEntityInvincible(ped, true)
    FreezeEntityPosition(ped, true)
    if pos then SetEntityCoords(ped, pos.x, pos.y, pos.z - 15.0, false, false, false, false) end
    local tries = 0
    while spec and tries < 50 do
        local pl = GetPlayerFromServerId(serverId)
        if pl ~= -1 and DoesEntityExist(GetPlayerPed(pl)) then
            NetworkSetInSpectatorMode(true, GetPlayerPed(pl))
            break
        end
        tries = tries + 1
        Wait(100)
    end
    if spec and tries >= 50 then stopSpectate() return end
    CreateThread(function()
        while spec do
            local pl = GetPlayerFromServerId(spec.target)
            if pl == -1 then stopSpectate() break end
            local tped = GetPlayerPed(pl)
            local c = GetEntityCoords(tped)
            SetEntityCoords(PlayerPedId(), c.x, c.y, c.z - 15.0, false, false, false, false)
            BeginTextCommandDisplayHelp('STRING')
            AddTextComponentSubstringPlayerName('Du ser med. Tryk ~INPUT_FRONTEND_RRIGHT~ (Backspace) for at stoppe.')
            EndTextCommandDisplayHelp(0, false, false, -1)
            if IsControlJustPressed(0, 194) or IsControlJustPressed(0, 177) then stopSpectate() break end
            Wait(0)
        end
    end)
end)

-- ===== bil (kun ejer, tjekkes på serveren) =====
RegisterNetEvent('rpr_staff:car', function(model)
    local hash = GetHashKey(model)
    if not IsModelInCdimage(hash) or not IsModelAVehicle(hash) then
        BeginTextCommandThefeedPost('STRING') AddTextComponentSubstringPlayerName('Den bil findes ikke: ' .. model) EndTextCommandThefeedPostTicker(false, false)
        return
    end
    RequestModel(hash)
    local t = 0
    while not HasModelLoaded(hash) and t < 100 do Wait(50) t = t + 1 end
    if not HasModelLoaded(hash) then return end
    local ped = PlayerPedId()
    local c = GetEntityCoords(ped)
    local veh = CreateVehicle(hash, c.x, c.y, c.z, GetEntityHeading(ped), true, false)
    SetVehicleOnGroundProperly(veh)
    SetPedIntoVehicle(ped, veh, -1)
    SetVehicleNumberPlateText(veh, 'STAFF')
    SetModelAsNoLongerNeeded(hash)
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    close()
    stopSpectate()
    if isFrozen then FreezeEntityPosition(PlayerPedId(), false) end
end)
