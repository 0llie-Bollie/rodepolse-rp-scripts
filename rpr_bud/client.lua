-- Budjob (forberedt): hent pakker ved depotet og kør dem ud til skiftende adresser.
-- Der udbetales INGEN løn endnu. Forslag til løn står i HANDOFF.md og skal godkendes af ejeren
-- og laves på serveren gennem vRP, før det slås til.
-- Bruger rpr_guide's rute, så /stoprute også stopper budjobbet.

local DEPOT = { label = 'Postdepot (GoPostal)', pos = vector3(69.0, 127.0, 79.2) }

local ADDRESSES = {
    { label = 'Grove Street', pos = vector3(-14.2, -1441.6, 31.1) },
    { label = 'Mirror Park', pos = vector3(1259.8, -582.2, 69.0) },
    { label = 'Vinewood Hills', pos = vector3(-174.6, 502.3, 137.4) },
    { label = 'Del Perro', pos = vector3(-1294.9, -564.7, 30.6) },
    { label = 'Vespucci Canals', pos = vector3(-1042.7, -1009.8, 2.2) },
    { label = 'La Mesa', pos = vector3(843.6, -1035.1, 28.2) },
    { label = 'Rockford Hills', pos = vector3(-831.1, -228.0, 37.3) },
    { label = 'Strawberry', pos = vector3(254.1, -1361.2, 29.7) },
    { label = 'Little Seoul', pos = vector3(-668.5, -931.5, 21.8) },
    { label = 'Hawick', pos = vector3(339.8, -205.3, 54.2) },
}

local DELIVERIES = 3 -- pakker pr. tur

local function chat(msg) TriggerEvent('chat:addMessage', { color = { 255, 210, 90 }, args = { 'Budjob', msg } }) end

local function shuffle(t)
    local c = {}
    for i, v in ipairs(t) do c[i] = v end
    for i = #c, 2, -1 do local j = math.random(i) c[i], c[j] = c[j], c[i] end
    return c
end

RegisterCommand('budjob', function()
    if GetResourceState('rpr_guide') ~= 'started' then chat('Budjobbet kræver rpr_guide.') return end
    if exports.rpr_guide:routeName() == 'Budjobbet' then chat('Du er allerede i gang. /stoprute stopper.') return end

    local stops = { { label = DEPOT.label, text = ('Du har hentet %d pakker. Kør dem ud.'):format(DELIVERIES), pos = DEPOT.pos } }
    for i, a in ipairs(shuffle(ADDRESSES)) do
        if i > DELIVERIES then break end
        stops[#stops + 1] = { label = ('Levering: %s'):format(a.label), text = ('Pakke afleveret i %s.'):format(a.label), pos = a.pos }
    end

    exports.rpr_guide:startRoute({
        name = 'Budjobbet', stops = stops, radius = 6.0,
        onDone = function() chat('Alle pakker er leveret. Skriv /budjob for en ny tur. (Der er ingen løn endnu.)') end,
    })
    chat('Kør til depotet og hent pakkerne. /stoprute stopper jobbet.')
end, false)

CreateThread(function()
    Wait(1000)
    TriggerEvent('chat:addSuggestion', '/budjob', 'Start et budjob (ingen løn endnu)')
end)
