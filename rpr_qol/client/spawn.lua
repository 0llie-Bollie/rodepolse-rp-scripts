-- Sikker spawn på sidste position.
-- vRP flytter spilleren til den gemte position ca. 2 sek. efter spawn. Hvis positionen er i luften
-- (fx efter noclip, helikopter eller fald) eller verden ikke er indlæst endnu, falder man og dør,
-- og så sender vRP en til rådhuset. Her holder vi spilleren fast, til jorden er indlæst,
-- og sætter dem ned på jorden, hvis de står i luften.

local watching = false

local function groundBelow(x, y, z)
    local found, gz = GetGroundZFor_3dCoord(x, y, z + 1.0, false)
    if found then return gz end
    return nil
end

local function settle(ped, pos)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    RequestCollisionAtCoord(pos.x, pos.y, pos.z)
    local untilT = GetGameTimer() + 10000
    while not HasCollisionLoadedAroundEntity(ped) and GetGameTimer() < untilT do
        RequestCollisionAtCoord(pos.x, pos.y, pos.z)
        Wait(100)
    end
    local cur = GetEntityCoords(ped)
    local gz = groundBelow(cur.x, cur.y, cur.z)
    -- står man mere end 3 m over jorden og ikke i en bil, så sæt figuren ned på jorden
    if gz and cur.z - gz > 3.0 and not IsPedInAnyVehicle(ped, false) then
        SetEntityCoordsNoOffset(ped, cur.x, cur.y, gz + 0.3, false, false, false)
    end
    Wait(500)
    FreezeEntityPosition(ped, false)
    -- kort beskyttelse mod faldskade lige efter spawn
    SetTimeout(3000, function() SetEntityInvincible(PlayerPedId(), false) end)
end

-- efter hvert spawn: vent på vRP's teleport (stort spring i position) og land sikkert
AddEventHandler('playerSpawned', function()
    if watching then return end
    watching = true
    CreateThread(function()
        local ped = PlayerPedId()
        local start = GetEntityCoords(ped)
        local untilT = GetGameTimer() + 8000
        local moved = false
        while GetGameTimer() < untilT do
            Wait(100)
            ped = PlayerPedId()
            local p = GetEntityCoords(ped)
            if #(p - start) > 30.0 then moved = true break end
        end
        settle(ped, GetEntityCoords(ped))
        watching = false
    end)
end)
