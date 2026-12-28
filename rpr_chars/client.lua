-- Røde Pølse RP: karaktervælger (klient). Viser skærmen og sender valg til serveren.
local open = false
local pendingMenu
local nuiReady = false
local joining = LocalPlayer.state.rodPickerSeen ~= true
local deadline
local readyCid, transition, readyModel
RegisterNetEvent('rpr_chars:stateReady',function(cid,model)
    readyCid=cid
    readyModel=tonumber(model) or (model and GetHashKey(model))
end)

-- Cover the very first game frame even if Chromium has not drawn the NUI yet.
-- These natives only last one frame, so stopping the resource cannot trap the player.
CreateThread(function()
    while joining or open or transition do
        if joining and NetworkIsPlayerActive(PlayerId()) then
            deadline=deadline or GetGameTimer()+45000
            if GetGameTimer()>deadline then joining=false end
        end
        if joining or transition or open then
            HideHudAndRadarThisFrame()
            SetEntityLocallyInvisible(PlayerPedId())
            if joining or transition then
                DrawRect(0.5,0.5,1.0,1.0,20,6,12,255)
                DisableAllControlActions(0)
            end
        end
        Wait(0)
    end
end)

-- Local state survives resource restarts but not a new game session.
RegisterNUICallback('arrivalReady',function(_, cb)
    nuiReady = true
    cb({skip = LocalPlayer.state.rodPickerSeen == true})
    if pendingMenu then SendNUIMessage(pendingMenu) end
end)

AddEventHandler('playerSpawned',function()
    if joining then
        deadline=GetGameTimer()+20000
        SendNUIMessage({action='arrivalSpawn'})
    end
end)

local function setHidden(hidden)
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, hidden)
    SetEntityVisible(ped, not hidden, false)
    SetEntityInvincible(ped, hidden)
    SetPlayerControl(PlayerId(), not hidden, 0)
end

local function closeUI()
    open = false
    pendingMenu = nil
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    setHidden(false)
    if IsScreenFadedOut() then DoScreenFadeIn(800) end
end

RegisterNetEvent('rpr_chars:open', function(chars, slots, first)
    joining=false
    transition=nil
    open = true
    setHidden(true)
    SetNuiFocus(true, true)
    LocalPlayer.state:set('rodPickerSeen',true,false)
    pendingMenu = {
        action = 'open', chars = chars, slots = slots, first = first,
        limits = {
            minAge = Config.MinAge, maxAge = Config.MaxAge,
            minHeight = Config.MinHeight, maxHeight = Config.MaxHeight,
            nameMin = Config.NameMin, nameMax = Config.NameMax,
        },
    }
    if nuiReady then SendNUIMessage(pendingMenu) end
end)

RegisterNetEvent('rpr_chars:close', function(switching,cid)
    joining=false
    local token={}
    transition=token
    SetNuiFocus(false,false)
    SendNUIMessage({action='entering'})
    local limit=GetGameTimer()+12000
    local stable=0
    while transition==token and GetGameTimer()<limit do
        local ped=PlayerPedId()
        local correct=not readyModel or (GetEntityModel(ped) & 0xffffffff)==(readyModel & 0xffffffff)
        if (not cid or readyCid==cid) and correct and HasCollisionLoadedAroundEntity(ped) then
            stable=stable+1
            if stable>=4 then break end
        else
            stable=0
        end
        Wait(25)
    end
    if transition~=token then return end
    transition=nil
    closeUI()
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
            SetEntityLocallyInvisible(PlayerPedId())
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
