-- Røde Pølse RP (rpr_mdt) klient: /mdt eller F6. Serveren (rpr_rp) tjekker, at man er politi.
local open = false

local function close()
    if not open then return end
    open = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

RegisterCommand('mdt', function() if not open then TriggerServerEvent('rpr_rp:mdtOpen') end end, false)
RegisterKeyMapping('mdt', 'Politi: åbn MDT', 'keyboard', 'F10')

RegisterNetEvent('rpr_rp:mdtData', function(data)
    if type(data) ~= 'table' then return end
    if data.open and not open then
        open = true
        SetNuiFocus(true, true)
    end
    if open then SendNUIMessage({ action = 'data', data = data }) end
end)

RegisterNUICallback('lookup', function(d, cb) TriggerServerEvent('rpr_rp:mdtLookup', tonumber(d and d.id)) cb('ok') end)
RegisterNUICallback('record', function(d, cb) TriggerServerEvent('rpr_rp:mdtRecord', tonumber(d and d.id), tostring(d and d.text or '')) cb('ok') end)
RegisterNUICallback('wanted', function(d, cb)
    if type(d) == 'table' and (d.action == 'add' or d.action == 'remove') then
        TriggerServerEvent('rpr_rp:wanted', d.action, tonumber(d.id), tostring(d.reason or ''))
        SetTimeout(400, function()
            TriggerServerEvent('rpr_rp:mdtOpen')
            TriggerServerEvent('rpr_rp:mdtLookup', tonumber(d.id))
        end)
    end
    cb('ok')
end)
RegisterNUICallback('refresh', function(_, cb) TriggerServerEvent('rpr_rp:mdtOpen') cb('ok') end)
RegisterNUICallback('close', function(_, cb) close() cb('ok') end)

CreateThread(function()
    TriggerEvent('chat:addSuggestion', '/mdt', 'Politi: åbn MDT (også F10)')
    while true do
        Wait(500)
        if open and IsEntityDead(PlayerPedId()) then close() end
    end
end)
AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() and open then SetNuiFocus(false, false) end end)
