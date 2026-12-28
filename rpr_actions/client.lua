-- Hænder op, pege og krybe. Alt er GTA's egne animationer, ingen ekstra filer.
local handsUp, pointing, crouched = false, false, false
local handsUpSince = 0

local function loadDict(dict)
    RequestAnimDict(dict)
    local t = GetGameTimer() + 3000
    while not HasAnimDictLoaded(dict) and GetGameTimer() < t do Wait(10) end
    return HasAnimDictLoaded(dict)
end

-- kan figuren lave en handling lige nu? (ikke i bil, ved indstigning, død, fald, svømning)
local function canAct(ped)
    return not IsPedInAnyVehicle(ped, true) and not IsPedGettingIntoAVehicle(ped) and not IsEntityDead(ped)
        and not IsPedRagdoll(ped) and not IsPedSwimming(ped) and not IsPedFalling(ped)
end

-- må tasten starte noget? (ikke mens pausemenu, chat eller en anden menu har fokus)
local function canStart(ped)
    return canAct(ped) and not IsPauseMenuActive() and not IsNuiFocused()
end

-- ===== Hænder op (X) =====
RegisterCommand('+rpr_handsup', function()
    local ped = PlayerPedId()
    if handsUp then
        handsUp = false
        ClearPedSecondaryTask(ped)
        return
    end
    if not canStart(ped) or not loadDict('missminuteman_1ig_2') then return end
    handsUp = true
    handsUpSince = GetGameTimer()
    TaskPlayAnim(ped, 'missminuteman_1ig_2', 'handsup_base', 8.0, -8.0, -1, 49, 0, false, false, false)
end, false)
RegisterCommand('-rpr_handsup', function() end, false)
RegisterKeyMapping('+rpr_handsup', 'Hænder op', 'keyboard', Config.HandsUpKey)

CreateThread(function()
    while true do
        if handsUp then
            local ped = PlayerPedId()
            DisableControlAction(0, 24, true)  -- skyd
            DisableControlAction(0, 25, true)  -- sigt
            DisableControlAction(0, 140, true) -- slag
            DisableControlAction(0, 141, true)
            DisableControlAction(0, 142, true)
            if not canAct(ped) then
                handsUp = false -- indstigning, fald, død: slip hænderne og giv styringen tilbage
                ClearPedSecondaryTask(ped)
            elseif GetGameTimer() - handsUpSince > 800 and not IsEntityPlayingAnim(ped, 'missminuteman_1ig_2', 'handsup_base', 3) then
                handsUp = false -- animationen blev afbrudt af noget andet
            end
            Wait(0)
        else
            Wait(250)
        end
    end
end)

-- ===== Pege (B, til fods) =====
local function stopPointing()
    local ped = PlayerPedId()
    pointing = false
    RequestTaskMoveNetworkStateTransition(ped, 'Stop')
    if not IsPedInjured(ped) then ClearPedSecondaryTask(ped) end
    SetPedConfigFlag(ped, 36, false)
    ClearPedSecondaryTask(ped)
end

RegisterCommand('+rpr_point', function()
    local ped = PlayerPedId()
    if pointing then stopPointing() return end
    if not canStart(ped) or handsUp then return end
    RequestAnimDict('anim@mp_point')
    local t = GetGameTimer() + 3000
    while not HasAnimDictLoaded('anim@mp_point') and GetGameTimer() < t do Wait(10) end
    SetPedCurrentWeaponVisible(ped, false, true, true, true)
    SetPedConfigFlag(ped, 36, true)
    TaskMoveNetworkByName(ped, 'task_mp_pointing', 0.5, false, 'anim@mp_point', 24)
    RemoveAnimDict('anim@mp_point')
    pointing = true
end, false)
RegisterCommand('-rpr_point', function() end, false)
RegisterKeyMapping('+rpr_point', 'Peg', 'keyboard', Config.PointKey)

CreateThread(function()
    while true do
        if pointing then
            local ped = PlayerPedId()
            if not IsTaskMoveNetworkActive(ped) or not canAct(ped) then
                stopPointing()
            else
                -- vinkel følger kameraet
                local camPitch = GetGameplayCamRelativePitch()
                camPitch = math.max(-70.0, math.min(42.0, camPitch))
                camPitch = (camPitch + 70.0) / 112.0
                local camHeading = GetGameplayCamRelativeHeading()
                local cosH, sinH = math.cos(math.rad(camHeading)), math.sin(math.rad(camHeading))
                camHeading = math.max(-180.0, math.min(180.0, camHeading))
                camHeading = (camHeading + 180.0) / 360.0

                local coords = GetOffsetFromEntityInWorldCoords(ped, (cosH * -0.2) - (sinH * (0.4 * camHeading + 0.3)), (sinH * -0.2) + (cosH * (0.4 * camHeading + 0.3)), 0.6)
                local ray = StartShapeTestCapsule(coords.x, coords.y, coords.z - 0.2, coords.x, coords.y, coords.z + 0.2, 0.4, 95, ped, 7)
                local _, blocked = GetShapeTestResult(ray)

                SetTaskMoveNetworkSignalFloat(ped, 'Pitch', camPitch)
                SetTaskMoveNetworkSignalFloat(ped, 'Heading', camHeading * -1.0 + 1.0)
                SetTaskMoveNetworkSignalBool(ped, 'isBlocked', blocked == true or blocked == 1)
                SetTaskMoveNetworkSignalBool(ped, 'isFirstPerson', GetCamViewModeForContext(GetCamActiveViewModeContext()) == 4)
            end
            Wait(0)
        else
            Wait(250)
        end
    end
end)

-- ===== Krybe (venstre Ctrl) =====
local function setCrouch(on)
    local ped = PlayerPedId()
    crouched = on
    if on then
        RequestAnimSet('move_ped_crouched')
        local t = GetGameTimer() + 3000
        while not HasAnimSetLoaded('move_ped_crouched') and GetGameTimer() < t do Wait(10) end
        SetPedMovementClipset(ped, 'move_ped_crouched', 0.25)
        SetPedStrafeClipset(ped, 'move_ped_crouched_strafing')
    else
        ResetPedMovementClipset(ped, 0.25)
        ResetPedStrafeClipset(ped)
    end
end

RegisterCommand('+rpr_crouch', function()
    local ped = PlayerPedId()
    if crouched then setCrouch(false) return end
    if canStart(ped) then setCrouch(true) end
end, false)
RegisterCommand('-rpr_crouch', function() end, false)
RegisterKeyMapping('+rpr_crouch', 'Kryb', 'keyboard', Config.CrouchKey)

CreateThread(function()
    while true do
        local ped = PlayerPedId()
        if crouched then
            DisableControlAction(0, 36, true) -- GTA's egen snige-tilstand på samme tast
            if not canAct(ped) then setCrouch(false) end
            Wait(0)
        else
            -- GTA's snige-tilstand slås fra til fods, så Ctrl kun betyder krybe
            if not IsPedInAnyVehicle(ped, false) then DisableControlAction(0, 36, true) Wait(0) else Wait(250) end
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if crouched then setCrouch(false) end
    if pointing then stopPointing() end
    if handsUp then ClearPedSecondaryTask(PlayerPedId()) end
end)
