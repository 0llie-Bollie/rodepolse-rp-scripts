-- Røde Pølse RP (rpr_estate) klient: viser bolig-/firmaskærmen. Serveren kører vRP's egne valg.
local shown = false

local function hide(release)
    if not shown then return end
    shown = false
    SendNUIMessage({ action = 'close' })
    if release ~= false then SetNuiFocus(false, false) end
end

RegisterNetEvent('rpr_estate:data', function(d)
    if type(d) ~= 'table' then return end
    if d.show and not shown then
        shown = true
        SetNuiFocus(true, true)
    end
    if shown then SendNUIMessage({ action = 'data', data = d }) end
end)
RegisterNetEvent('rpr_estate:close', function() hide() end)

-- valg der spørger om tekst (vRP's eget tekstfelt): luk skærmen først, så vRP's felt får musen
local PROMPT = { intercom = true, capital = true, launder = true, open = true, directory = true }
RegisterNUICallback('act', function(d, cb)
    local a = tostring(d and d.action or '')
    if PROMPT[a] then hide() end
    TriggerServerEvent('rpr_estate:act', a)
    cb('ok')
end)
RegisterNUICallback('close', function(_, cb) hide() cb('ok') end)

CreateThread(function()
    while true do
        Wait(500)
        if shown and (IsEntityDead(PlayerPedId()) or IsPedInAnyVehicle(PlayerPedId(), false)) then hide() end
    end
end)
AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() and shown then SetNuiFocus(false, false) end end)
