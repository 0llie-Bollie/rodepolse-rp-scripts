-- Røde Pølse RP (rpr_kiosk) klient: "Tryk E" ved alle butikker og kiosk-skærmen. Serveren tjekker priser, plads og afstand.
local open, shopK = false, nil
local shops = {}

local function close()
    if not open then return end
    open = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

RegisterNetEvent('rpr_kiosk:shops', function(list) if type(list) == 'table' then shops = list end end)

RegisterNetEvent('rpr_kiosk:open', function(title, items, k)
    if open then return end
    open, shopK = true, k
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', title = title, items = items })
end)

RegisterNetEvent('rpr_kiosk:done', function() SendNUIMessage({ action = 'done' }) end)

RegisterNUICallback('buy', function(data, cb)
    if type(data) == 'table' and type(data.cart) == 'table' then TriggerServerEvent('rpr_kiosk:buy', data.cart, shopK) end
    cb('ok')
end)
RegisterNUICallback('close', function(_, cb) close() cb('ok') end)

-- "Tryk E" ved kassen
CreateThread(function()
    while true do
        local wait = 750
        local ped = PlayerPedId()
        if not open then
            local p = GetEntityCoords(ped)
            local best, bd
            for _, s in ipairs(shops) do
                local d = #(p - vector3(s.x, s.y, s.z))
                if d < 2.0 and (not bd or d < bd) then best, bd = s, d end
                if d < 30.0 and wait > 250 then wait = 250 end
            end
            -- med våben i hånden er E ved kassen til røveri (rpr_crime), ikke til at handle
            if best and not IsPedInAnyVehicle(ped, false) and GetSelectedPedWeapon(ped) == GetHashKey('WEAPON_UNARMED') then
                wait = 0
                BeginTextCommandDisplayHelp('STRING')
                if best.locked then
                    AddTextComponentSubstringPlayerName('Denne butik er kun for ' .. tostring(best.locked) .. '.')
                else
                    AddTextComponentSubstringPlayerName('Tryk ~INPUT_CONTEXT~ for at åbne butikken')
                end
                EndTextCommandDisplayHelp(0, false, false, -1)
                if not best.locked and IsControlJustReleased(0, 38) then TriggerServerEvent('rpr_kiosk:openAt', best.k) end
            end
        else
            if IsEntityDead(ped) or GetEntitySpeed(ped) > 3.0 then close() end
            wait = 500
        end
        Wait(wait)
    end
end)
AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() and open then SetNuiFocus(false, false) end end)
