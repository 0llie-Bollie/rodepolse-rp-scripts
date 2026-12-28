-- Fjerner blacklistede våben og blacklistede køretøjer i nærheden. Revolvere og SMG'er er tilladt.
local weapons, vehicles = {}, {}
for _, w in ipairs(Config.Weapons) do weapons[#weapons + 1] = GetHashKey(w) end
for _, m in ipairs(Config.Vehicles) do vehicles[GetHashKey(m)] = true end

local function notify(msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, false)
end

CreateThread(function()
    while true do
        Wait(1000)
        local ped = PlayerPedId()
        for _, h in ipairs(weapons) do
            if HasPedGotWeapon(ped, h, false) then
                RemoveWeaponFromPed(ped, h)
                notify('Det våben er ikke tilladt på Røde Pølse RP.')
            end
        end
        local veh = GetVehiclePedIsIn(ped, false)
        if veh ~= 0 and vehicles[GetEntityModel(veh)] then
            TaskLeaveVehicle(ped, veh, 16)
            notify('Det køretøj er ikke tilladt på Røde Pølse RP.')
            Wait(500)
            SetEntityAsMissionEntity(veh, true, true)
            DeleteEntity(veh)
        end
        -- NPC-trafik og parkerede køretøjer i nærheden
        local p = GetEntityCoords(ped)
        for _, v in ipairs(GetGamePool('CVehicle')) do
            if vehicles[GetEntityModel(v)] and #(GetEntityCoords(v) - p) < 300.0 and NetworkHasControlOfEntity(v) then
                local drv = GetPedInVehicleSeat(v, -1)
                if drv == 0 or not IsPedAPlayer(drv) then
                    SetEntityAsMissionEntity(v, true, true)
                    DeleteEntity(v)
                end
            end
        end
    end
end)

-- militærbasen og NPC'er spawner ikke kampvogne og kampfly
CreateThread(function()
    for m in pairs(vehicles) do SetVehicleModelIsSuppressed(m, true) end
end)
