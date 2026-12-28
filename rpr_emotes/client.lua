-- Emote-menu: /emote åbner, /emote stop stopper, /e <navn> spiller direkte.
-- Ingen fast tast, så den ikke støder sammen med andre taster. Spillere kan selv binde en under FiveM-tastebindinger.
local emotes = {}
local open = false
local playing = nil

-- danske navne til vRP's emotes (titlen fra vRP bruges, hvis den ikke står her)
local DA = {
    ['Handsup'] = 'Hænder op', ['No'] = 'Ryst på hovedet', ['Damn'] = 'Pokkers', ['Dance'] = 'Dans',
    ['Salute'] = 'Honnør', ['Rock'] = 'Rock', ['Sit Chair'] = 'Sid på stol', ['Bum sign'] = 'Tiggerskilt',
    ['Bum wash'] = 'Vask dig', ['Clipboard'] = 'Clipboard', ['Binoculars'] = 'Kikkert', ['Cheer'] = 'Hep',
    ['Crink'] = 'Drik', ['Smoke'] = 'Ryg', ['Smoke nervous'] = 'Ryg nervøst', ['Guard'] = 'Vagt',
    ['Partying'] = 'Fest', ['Statue'] = 'Statue', ['Music'] = 'Spil musik', ['Jog'] = 'Jog på stedet',
    ['Lean'] = 'Læn dig op ad', ['Flex'] = 'Vis muskler', ['Camera'] = 'Kamera', ['Sit'] = 'Sid ned',
    ['Pushups'] = 'Armbøjninger', ['Situps'] = 'Mavebøjninger', ['Mobile'] = 'Mobil', ['Diggit'] = 'Kig på',
    ['Sunbath'] = 'Solbad', ['Sunbath2'] = 'Solbad 2', ['Yoga'] = 'Yoga',
}

local function notify(msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, false)
end

local function favourites()
    local ok, t = pcall(json.decode, GetResourceKvpString('emote_favs') or '{}')
    return ok and type(t) == 'table' and t or {}
end

local function stopEmote()
    local ped = PlayerPedId()
    if playing then
        playing = nil
        ClearPedTasks(ped)
        ClearPedSecondaryTask(ped)
    end
end

local function canEmote(ped)
    return not IsPedInAnyVehicle(ped, true) and not IsEntityDead(ped) and not IsPedRagdoll(ped)
        and not IsPedSwimming(ped) and not IsPedFalling(ped)
end

local function playEmote(e)
    local ped = PlayerPedId()
    if not canEmote(ped) then notify('Du kan ikke lave en emote lige nu.') return end
    stopEmote()
    playing = e.title
    if type(e.seq) == 'table' and e.seq.task then
        TaskStartScenarioInPlace(ped, e.seq.task, 0, not e.seq.play_exit)
        return
    end
    CreateThread(function()
        local me = playing
        repeat
            for _, step in ipairs(e.seq or {}) do
                local dict, name, loops = step[1], step[2], tonumber(step[3]) or 1
                RequestAnimDict(dict)
                local t = GetGameTimer() + 3000
                while not HasAnimDictLoaded(dict) and GetGameTimer() < t do Wait(10) end
                for _ = 1, loops do
                    if playing ~= me then return end
                    TaskPlayAnim(ped, dict, name, 8.0, -8.0, -1, e.upper and 48 or 0, 0, false, false, false)
                    Wait(100)
                    while playing == me and IsEntityPlayingAnim(ped, dict, name, 3) do Wait(100) end
                end
            end
        until not e.looping or playing ~= me
        if playing == me then playing = nil end
    end)
end

local function findEmote(q)
    q = tostring(q or ''):lower()
    for _, e in ipairs(emotes) do
        if e.title:lower() == q or (DA[e.title] or ''):lower() == q then return e end
    end
    for _, e in ipairs(emotes) do
        if (DA[e.title] or e.title):lower():find(q, 1, true) or e.title:lower():find(q, 1, true) then return e end
    end
end

local function openMenu()
    if open then return end
    if #emotes == 0 then notify('Emotes indlæses stadig. Prøv igen om lidt.') TriggerServerEvent('rpr_emotes:list') return end
    local items = {}
    for i, e in ipairs(emotes) do items[i] = { id = i, title = DA[e.title] or e.title } end
    open = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', items = items, favs = favourites() })
end

local function closeMenu()
    open = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

RegisterNUICallback('play', function(d, cb)
    local e = emotes[tonumber(d.id) or 0]
    closeMenu()
    if e then playEmote(e) end
    cb({})
end)
RegisterNUICallback('stop', function(_, cb) closeMenu() stopEmote() cb({}) end)
RegisterNUICallback('close', function(_, cb) closeMenu() cb({}) end)
RegisterNUICallback('favs', function(d, cb)
    if type(d.favs) == 'table' then SetResourceKvp('emote_favs', json.encode(d.favs)) end
    cb({})
end)

RegisterCommand('emote', function(_, args)
    local a = table.concat(args, ' ')
    if a == '' then openMenu()
    elseif a:lower() == 'stop' then stopEmote()
    else
        local e = findEmote(a)
        if e then playEmote(e) else notify('Den emote findes ikke. Skriv /emote for menuen.') end
    end
end, false)
RegisterCommand('e', function(_, args) ExecuteCommand('emote ' .. table.concat(args, ' ')) end, false)
RegisterKeyMapping('emote', 'Emote-menu', 'keyboard', '')

RegisterNetEvent('rpr_emotes:list', function(l) emotes = l or {} end)

-- stop emoten, hvis man bevæger sig, sætter sig i en bil eller dør
CreateThread(function()
    TriggerServerEvent('rpr_emotes:list')
    while true do
        if playing then
            local ped = PlayerPedId()
            if not canEmote(ped) or IsControlJustPressed(0, 32) or IsControlJustPressed(0, 33)
               or IsControlJustPressed(0, 34) or IsControlJustPressed(0, 35) or IsControlJustPressed(0, 22) then
                stopEmote()
            end
            Wait(0)
        else
            Wait(300)
        end
    end
end)

CreateThread(function()
    Wait(1000)
    TriggerEvent('chat:addSuggestion', '/emote', 'Åbn emote-menuen, eller skriv navn / stop', { { name = 'navn / stop', help = 'fx dans, yoga, stop' } })
    TriggerEvent('chat:addSuggestion', '/e', 'Kort for /emote', { { name = 'navn / stop', help = '' } })
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if open then SetNuiFocus(false, false) end
    stopEmote()
end)
