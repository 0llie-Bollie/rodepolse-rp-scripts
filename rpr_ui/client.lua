-- Røde Pølse RP: fælles UI til alle scripts.
--
-- Notifikation (klient):  exports.rpr_ui:notify('Tekst', 'success'|'error'|'info'|'warn', ms)
-- Notifikation (server):  TriggerClientEvent('rpr_ui:notify', src, 'Tekst', 'success', 5000)
--   GTA-farvekoder som ~g~ ~r~ ~y~ ~b~ ~w~ virker også (som i vRP).
-- Progressbar (klient):   local ok = exports.rpr_ui:progress('Flår dyret', 6000, { canCancel = true })
--   Venter til baren er fuld. Giver false, hvis spilleren afbryder med X eller dør.

local function notify(text, kind, ms)
    SendNUIMessage({ action = 'notify', text = tostring(text or ''), kind = kind or 'info', ms = tonumber(ms) or 5000 })
end
exports('notify', notify)
RegisterNetEvent('rpr_ui:notify', notify)

local busy = false
local function progress(label, ms, opts)
    if busy then return false end
    opts = opts or {}
    ms = math.max(100, tonumber(ms) or 3000)
    busy = true
    SendNUIMessage({ action = 'progress', label = tostring(label or ''), ms = ms })
    local ends, ok = GetGameTimer() + ms, true
    while GetGameTimer() < ends do
        Wait(0)
        if opts.disableMovement then
            DisableControlAction(0, 30, true) DisableControlAction(0, 31, true)
            DisableControlAction(0, 21, true) DisableControlAction(0, 22, true)
        end
        DisableControlAction(0, 24, true) DisableControlAction(0, 25, true) -- ingen skud under baren
        if IsEntityDead(PlayerPedId()) or (opts.canCancel and IsControlJustPressed(0, 73)) then -- X
            ok = false
            break
        end
    end
    SendNUIMessage({ action = 'progressEnd', ok = ok })
    busy = false
    return ok
end
exports('progress', progress)
exports('isBusy', function() return busy end)
