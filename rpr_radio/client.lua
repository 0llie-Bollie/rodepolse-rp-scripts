-- Røde Pølse RP radio (klient). Selve stemmen klares af pma-voice; her er kun skærm og kanalvalg.
local open = false
local volume = 30
local wanted = 0 -- den kanal vi sidst bad om

local function voice() return exports['pma-voice'] end
local function current() return LocalPlayer.state.radioChannel or 0 end

local function notify(msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, true)
end

local function push()
    SendNUIMessage({ action = 'state', channel = current(), volume = volume, max = Config.MaxChannel })
end

local function setOpen(state)
    open = state
    SetNuiFocus(state, state)
    if state then
        TriggerServerEvent('rpr_radio:access')
        SendNUIMessage({ action = 'open' })
        push()
    else
        SendNUIMessage({ action = 'close' })
    end
end

local function join(ch)
    ch = math.floor(tonumber(ch) or 0)
    if ch < 0 or ch > Config.MaxChannel then
        notify(('Kanalen skal være mellem 1 og %d.'):format(Config.MaxChannel)); return
    end
    wanted = ch
    voice():setRadioChannel(ch)
    if ch == 0 then notify('📻 Du har slukket radioen.') end
    SetTimeout(700, function()
        push()
        if ch > 0 and current() == ch then
            local lock = Config.Locked[ch]
            notify(('📻 Du er på kanal ~y~%d~w~%s. Hold ~y~venstre Alt~w~ for at tale.'):format(ch, lock and (' (' .. lock.label .. ')') or ''))
        end
    end)
end

RegisterCommand('radio', function(_, args)
    if args[1] then
        local a = tostring(args[1]):lower()
        if a == 'af' or a == 'sluk' or a == 'off' then join(0) else join(a) end
        return
    end
    setOpen(not open)
end, false)
RegisterKeyMapping('radio', 'Åbn radioen', 'keyboard', Config.Key)
TriggerEvent('chat:addSuggestion', '/radio', 'Åbn radioen, eller skriv en kanal', { { name = 'kanal', help = '1-' .. Config.MaxChannel .. ', eller "af" for at slukke' } })

-- pma-voice afviste kanalen (låst)
RegisterNetEvent('pma-voice:radioChangeRejected', function()
    local lock = Config.Locked[wanted]
    notify(('🔒 Kanal %d er låst%s.'):format(wanted, lock and (' (' .. lock.label .. ')') or ''))
    SendNUIMessage({ action = 'rejected', channel = wanted })
    SetTimeout(300, push)
end)

RegisterNetEvent('rpr_radio:kicked', function(ch)
    notify(('📻 Du er røget af kanal %d, fordi du ikke længere har adgang.'):format(ch))
    push()
end)

RegisterNetEvent('rpr_radio:access', function(list)
    SendNUIMessage({ action = 'access', list = list })
end)

RegisterNUICallback('join', function(data, cb) join(data.channel); cb({}) end)
RegisterNUICallback('leave', function(_, cb) join(0); cb({}) end)
RegisterNUICallback('volume', function(data, cb)
    volume = math.max(0, math.min(100, math.floor(tonumber(data.volume) or volume)))
    voice():setRadioVolume(volume)
    push(); cb({})
end)
RegisterNUICallback('close', function(_, cb) setOpen(false); cb({}) end)

-- lille mærke i hjørnet, når man er på en kanal
CreateThread(function()
    local last = -1
    while true do
        local ch = current()
        if ch ~= last then
            last = ch
            SendNUIMessage({ action = 'badge', channel = ch, label = Config.Locked[ch] and Config.Locked[ch].label or nil })
        end
        Wait(500)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and open then SetNuiFocus(false, false) end
end)
