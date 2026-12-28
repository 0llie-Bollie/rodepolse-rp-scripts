-- Røde Pølse RP: karaktervælger (klient). Viser skærmen og sender valg til serveren.
local open = false

local function setHidden(hidden)
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, hidden)
    SetEntityVisible(ped, not hidden, false)
    SetEntityInvincible(ped, hidden)
    SetPlayerControl(PlayerId(), not hidden, 0)
end

local function closeUI()
    open = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    setHidden(false)
    if IsScreenFadedOut() then DoScreenFadeIn(800) end
end

RegisterNetEvent('rpr_chars:open', function(chars, slots, first)
    open = true
    setHidden(true)
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'open', chars = chars, slots = slots, first = first,
        limits = {
            minAge = Config.MinAge, maxAge = Config.MaxAge,
            minHeight = Config.MinHeight, maxHeight = Config.MaxHeight,
            nameMin = Config.NameMin, nameMax = Config.NameMax,
        },
    })
end)

RegisterNetEvent('rpr_chars:close', function(switching)
    if switching then DoScreenFadeOut(300) end
    closeUI()
    -- sikkerhed: bliv aldrig hængende i sort skærm
    SetTimeout(6000, function() if IsScreenFadedOut() or IsScreenFadingOut() then DoScreenFadeIn(800) end end)
end)

-- ny karakter: fuldt liv, ingen skader, ikke død
RegisterNetEvent('rpr_chars:healed', function()
    local ped = PlayerPedId()
    if IsEntityDead(ped) then
        local p = GetEntityCoords(ped)
        NetworkResurrectLocalPlayer(p.x, p.y, p.z, GetEntityHeading(ped), true, false)
        ped = PlayerPedId()
    end
    ClearPedTasksImmediately(ped)
    ClearPedBloodDamage(ped)
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
end)

RegisterNetEvent('rpr_chars:error', function(msg)
    SendNUIMessage({ action = 'error', msg = msg })
end)

RegisterNUICallback('select', function(d, cb) TriggerServerEvent('rpr_chars:select', d.cid) cb({}) end)
RegisterNUICallback('create', function(d, cb) TriggerServerEvent('rpr_chars:create', d) cb({}) end)
RegisterNUICallback('delete', function(d, cb) TriggerServerEvent('rpr_chars:delete', d.cid) cb({}) end)

-- mens vælgeren er åben: ingen HUD, ingen våben og ingen bevægelse
CreateThread(function()
    while true do
        if open then
            HideHudAndRadarThisFrame()
            DisableAllControlActions(0)
            Wait(0)
        else
            Wait(500)
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and open then closeUI() end
end)

CreateThread(function()
    Wait(1000)
    TriggerEvent('chat:addSuggestion', '/karakter', 'Skift eller opret karakter (3 pladser)')
end)
