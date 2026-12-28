-- /hjaelp, /startguide, /steder, /intro, /fototur, /opslag og /stoprute
local uiOpen = false

local function chat(title, msg) TriggerEvent('chat:addMessage', { color = { 155, 77, 255 }, args = { title, msg } }) end

local function notify(msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, false)
end

local function openUI(view, data)
    uiOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', view = view, data = data })
end

local function closeUI()
    uiOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

RegisterNUICallback('close', function(_, cb) closeUI() cb({}) end)

-- ===== 01: /hjaelp =====
RegisterCommand('hjaelp', function(_, args)
    local items = {}
    for _, h in ipairs(Config.Help) do items[#items + 1] = { key = h[1], text = h[2], cat = h[3] } end
    openUI('help', { items = items, query = table.concat(args, ' ') })
end, false)
RegisterCommand('hjælp', function(_, args) ExecuteCommand('hjaelp ' .. table.concat(args, ' ')) end, false)
-- ===== 05: velkomstguide =====
local function showGuide()
    local rules, goals = {}, {}
    for _, r in ipairs(Config.Rules) do rules[#rules + 1] = { name = r[1], text = r[2] } end
    for _, g in ipairs(Config.FirstGoals) do goals[#goals + 1] = { name = g[1], text = g[2] } end
    openUI('guide', { rules = rules, goals = goals })
end
RegisterCommand('startguide', showGuide, false)

RegisterNUICallback('guideDone', function(data, cb)
    SetResourceKvpInt('guide_seen', 1)
    closeUI()
    if data and data.intro then ExecuteCommand('intro') end
    cb({})
end)

-- Vis guiden én gang, første gang man spawner
AddEventHandler('playerSpawned', function()
    if GetResourceKvpInt('guide_seen') == 1 then return end
    SetTimeout(4000, function()
        if not uiOpen and not IsNuiFocused() then showGuide() end
    end)
end)

-- ===== ruter (intro, fototur, budjob deler /stoprute) =====
local route = nil -- { name, stops, index, blip, onArrive, onDone }

local function clearBlip()
    if route and route.blip then RemoveBlip(route.blip) route.blip = nil end
end

local function stopRoute(silent)
    if not route then return false end
    clearBlip()
    local name = route.name
    if route.onStop then route.onStop() end
    route = nil
    if not silent then notify(('%s er stoppet.'):format(name)) end
    return true
end

local function setTarget()
    clearBlip()
    local s = route.stops[route.index]
    route.blip = AddBlipForCoord(s.pos.x, s.pos.y, s.pos.z)
    SetBlipSprite(route.blip, 1)
    SetBlipColour(route.blip, 27)
    SetBlipRoute(route.blip, true)
    SetBlipRouteColour(route.blip, 27)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(s.label)
    EndTextCommandSetBlipName(route.blip)
    notify(('Næste mål (%d/%d): ~p~%s~s~'):format(route.index, #route.stops, s.label))
end

-- Eksporteres, så rpr_bud kan bruge samme rutelogik og samme /stoprute
local function startRoute(opts)
    stopRoute(true)
    route = { name = opts.name, stops = opts.stops, index = 1, radius = opts.radius or Config.ArriveRadius,
              onArrive = opts.onArrive, onDone = opts.onDone, onStop = opts.onStop }
    setTarget()
end
exports('startRoute', startRoute)
exports('stopRoute', function() return stopRoute(true) end)
exports('routeName', function() return route and route.name or nil end)

RegisterCommand('stoprute', function()
    if not stopRoute(false) then notify('Du har ingen aktiv rute.') end
end, false)

CreateThread(function()
    while true do
        local wait = 1000
        if route then
            local s = route.stops[route.index]
            local d = #(GetEntityCoords(PlayerPedId()) - s.pos)
            if d < 60.0 then
                wait = 0
                DrawMarker(1, s.pos.x, s.pos.y, s.pos.z - 1.0, 0, 0, 0, 0, 0, 0, route.radius * 0.4, route.radius * 0.4, 0.6, 155, 77, 255, 120, false, false, 2, false, nil, nil, false)
            end
            if d <= route.radius then
                local r = route
                if r.onArrive then r.onArrive(s, r.index) end
                if route ~= r then goto continue end -- ruten blev stoppet i onArrive
                if s.text then chat(s.label, s.text) end
                if r.index >= #r.stops then
                    clearBlip()
                    route = nil
                    if r.onDone then r.onDone() else notify(('%s er færdig. Godt gået!'):format(r.name)) end
                else
                    r.index = r.index + 1
                    setTarget()
                end
            end
        end
        ::continue::
        Wait(wait)
    end
end)

-- ===== 11: /intro =====
RegisterCommand('intro', function()
    startRoute({ name = 'Rundturen', stops = Config.Intro })
    chat('Rundtur', 'Følg den lilla rute på kortet. Skriv /stoprute for at stoppe.')
end, false)

-- ===== 18: /fototur =====
local function visitedSet()
    local raw = GetResourceKvpString('photo_visited')
    local ok, t = pcall(json.decode, raw or '{}')
    return ok and type(t) == 'table' and t or {}
end

RegisterCommand('fototur', function(_, args)
    local visited = visitedSet()
    if (args[1] or '') == 'status' then
        local n = 0
        for _, p in ipairs(Config.Photo) do if visited[p.label] then n = n + 1 end end
        chat('Fototur', ('Du har besøgt %d af %d udsigtspunkter.'):format(n, #Config.Photo))
        return
    end
    -- start ved de steder, man ikke har set endnu
    local stops = {}
    for _, p in ipairs(Config.Photo) do if not visited[p.label] then stops[#stops + 1] = p end end
    if #stops == 0 then
        chat('Fototur', 'Du har set alle udsigtspunkter! Skriv /fototur nulstil for at starte forfra.')
        if (args[1] or '') == 'nulstil' then SetResourceKvp('photo_visited', '{}') chat('Fototur', 'Nulstillet.') end
        return
    end
    startRoute({
        name = 'Fototuren', stops = stops, radius = Config.PhotoRadius,
        onArrive = function(s)
            local v = visitedSet()
            v[s.label] = true
            SetResourceKvp('photo_visited', json.encode(v))
        end,
        onDone = function() chat('Fototur', 'Du har set alle udsigtspunkter. Flot!') end,
    })
    chat('Fototur', ('%d udsigtspunkter tilbage. Nyd udsigten, og tag selv et billede, hvis du vil.'):format(#stops))
end, false)

-- ===== 06: /steder =====
local function nearestOf(list)
    local p = GetEntityCoords(PlayerPedId())
    local best, bd = nil, math.huge
    for _, v in ipairs(list) do
        local d = #(p - v)
        if d < bd then best, bd = v, d end
    end
    return best
end

RegisterCommand('steder', function(_, args)
    local key = (args[1] or ''):lower():gsub('æ', 'ae'):gsub('ø', 'oe'):gsub('å', 'aa')
    if key == 'bil' or key == 'biler' or key == 'bilbutik' then ExecuteCommand('bilbutik') return end
    local place = Config.Places[key]
    if not place then
        local keys = {}
        for k in pairs(Config.Places) do keys[#keys + 1] = k end
        table.sort(keys)
        chat('Steder', 'Skriv /steder ' .. table.concat(keys, ' | ') .. '. Biler: /bilbutik')
        return
    end
    local pos = place.pos
    if place.nearest == 'clothing' then pos = nearestOf(Config.ClothingShops)
    elseif place.nearest == 'atm' then pos = nearestOf(Config.ATMs) end
    SetNewWaypoint(pos.x, pos.y)
    notify(('GPS sat: ~p~%s~s~'):format(place.label))
end, false)

-- ===== 19: /opslag =====
RegisterCommand('opslag', function() TriggerServerEvent('rpr_guide:board') end, false)
RegisterNetEvent('rpr_guide:board', function(posts) openUI('board', { posts = posts }) end)

-- forslag i chatten
CreateThread(function()
    Wait(1000)
    TriggerEvent('chat:addSuggestion', '/hjælp', 'Søg i kommandoer og taster', { { name = 'søgeord', help = 'fx bil, tøj, chat' } })
    TriggerEvent('chat:addSuggestion', '/startguide', 'Vis velkomstguiden igen')
    TriggerEvent('chat:addSuggestion', '/steder', 'GPS til et sted', { { name = 'sted', help = 'hospital, politi, rådhus, havn, tøj, atm' } })
    TriggerEvent('chat:addSuggestion', '/intro', 'Kort rundtur til tre steder')
    TriggerEvent('chat:addSuggestion', '/stoprute', 'Stop rundtur, fototur eller budjob')
    TriggerEvent('chat:addSuggestion', '/fototur', 'Besøg udsigtspunkter', { { name = 'status / nulstil', help = '' } })
    TriggerEvent('chat:addSuggestion', '/opslag', 'Opslagstavle med RP-arrangementer')
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if uiOpen then SetNuiFocus(false, false) end
    clearBlip()
end)
