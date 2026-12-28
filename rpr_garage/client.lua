-- Røde Pølse RP (rpr_garage) klient: blå cirkel på jorden, "Tryk E" og blips. Serveren tjekker afstanden.
local garages, blips = {}, {}
local open = nil
local uiOpen = false
local police, pdPoints, pdBlips, pdReady = false, {}, {}, false
local function clearPd()
    for _,b in ipairs(pdBlips) do if DoesBlipExist(b) then RemoveBlip(b) end end
    pdBlips={}
end
RegisterNetEvent('rpr_garage:pdPoints',function(list)
    clearPd()
    pdPoints=list
    pdReady=true
    for _,g in ipairs(list) do
        local b=AddBlipForCoord(g.x,g.y,g.z)
        SetBlipSprite(b,50)
        SetBlipColour(b,38)
        SetBlipScale(b,Config.Blip.scale)
        SetBlipAsShortRange(b,true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName('Politigarage')
        EndTextCommandSetBlipName(b)
        pdBlips[#pdBlips+1]=b
    end
end)
CreateThread(function()
    while not pdReady do TriggerServerEvent('rpr_flaxpd:points') Wait(5000) end
end)

local function closeUI()
    uiOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    if not police then TriggerServerEvent('rpr_garage:closed') end
    police=false
    open=nil
end

RegisterNetEvent('rpr_garage:ui', function(data)
    if type(data) ~= 'table' then return end
    police=data.police==true
    if police then open=nil end
    uiOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', cars = data.cars or {}, fee = data.fee or 0,
        inCar = IsPedInAnyVehicle(PlayerPedId(), false), police = police, name = police and 'Politigarage' or open and garages[open] and garages[open].name or 'Parkering' })
end)
RegisterNetEvent('rpr_garage:close', function() if uiOpen then closeUI() end end)
RegisterNUICallback('close', function(_, cb) closeUI() cb({}) end)
RegisterNUICallback('take', function(d, cb) if type(d) == 'table' and type(d.model) == 'string' and uiOpen then if police then TriggerServerEvent('rpr_flaxpd:garage','take',d.model) else TriggerServerEvent('rpr_garage:take', d.model) end end cb({}) end)
RegisterNUICallback('store', function(_, cb)
    if uiOpen and police then TriggerServerEvent('rpr_flaxpd:garage','store')
    elseif uiOpen then TriggerServerEvent('rpr_garage:store') end
    cb({})
end)
RegisterNUICallback('standard',function(_,cb)
    if police and uiOpen then closeUI() TriggerServerEvent('rpr_flaxpd:garage','standard') end
    cb({})
end)
RegisterNUICallback('tune', function(_, cb) closeUI() TriggerEvent('rpr_tuning:openHere') cb({}) end)

local function clearBlips()
    for _, b in ipairs(blips) do if DoesBlipExist(b) then RemoveBlip(b) end end
    blips = {}
end

RegisterNetEvent('rpr_garage:list', function(list)
    if type(list) ~= 'table' then return end
    clearBlips()
    garages = list
    for _, g in ipairs(garages) do
        local b = AddBlipForCoord(g.x + 0.0, g.y + 0.0, 0.0)
        SetBlipSprite(b, Config.Blip.sprite)
        SetBlipColour(b, Config.Blip.color)
        SetBlipScale(b, Config.Blip.scale)
        SetBlipAsShortRange(b, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName('Parkering')
        EndTextCommandSetBlipName(b)
        blips[#blips + 1] = b
    end
end)

local function help(text)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayHelp(0, false, true, -1)
end

-- jordens højde findes, når man er tæt på (så er kortet indlæst)
-- Under tage og i parkeringshuse rammer en måling fra højt oppe taget. Mål derfor først lige over
-- spilleren, og gem kun en højde, der passer med det niveau, spilleren står på.
local function groundZ(g, pz)
    if g.z and math.abs(pz - g.z) < 6.0 then return g.z end
    local ok, z = GetGroundZFor_3dCoord(g.x + 0.0, g.y + 0.0, pz + 1.5, false)
    if ok and math.abs(pz - z) < 6.0 then g.z = z return z end
    if g.z then return g.z end
    ok, z = GetGroundZFor_3dCoord(g.x + 0.0, g.y + 0.0, pz + 50.0, false)
    if ok then return z end
    return nil
end

CreateThread(function()
    local C = Config.Color
    while true do
        local wait = 750
        local p = GetEntityCoords(PlayerPedId())
        local nearIdx
        for i, g in ipairs(garages) do
            local dx, dy = p.x - g.x, p.y - g.y
            local d2 = dx * dx + dy * dy
            if d2 < Config.DrawDistance * Config.DrawDistance then
                local z = groundZ(g, p.z)
                if z then
                    wait = 0
                    DrawMarker(1, g.x + 0.0, g.y + 0.0, z + 0.02, 0, 0, 0, 0, 0, 0, Config.Radius * 2, Config.Radius * 2, 0.6, C[1], C[2], C[3], C[4], false, false, 2, false, nil, nil, false)
                    if d2 < Config.Radius * Config.Radius and math.abs(p.z - z) < 5.0 then nearIdx = i end
                end
            end
        end
        local nearPd,withinPd=false,false
        for _,g in ipairs(pdPoints) do
            local d=(p.x-g.x)^2+(p.y-g.y)^2+(p.z-g.z)^2
            if d<Config.DrawDistance^2 then
                wait=0
                DrawMarker(1,g.x,g.y,g.z-0.98,0,0,0,0,0,0,Config.Radius*2,Config.Radius*2,0.6,C[1],C[2],C[3],C[4],false,false,2,false,nil,nil,false)
                if d<Config.Radius^2 then nearPd=true end
                if d<=25 then withinPd=true end
            end
        end
        if uiOpen and police and not withinPd then closeUI() end
        if nearPd and not uiOpen then
            local inCar=IsPedInAnyVehicle(PlayerPedId(),false)
            help('Tryk ~INPUT_CONTEXT~ for at åbne politigaragen')
            if inCar then DisableControlAction(0,86,true) end
            if IsControlJustReleased(0,38) or (inCar and IsDisabledControlJustReleased(0,86)) then
                TriggerServerEvent('rpr_flaxpd:garage','open')
            end
        elseif nearIdx and not uiOpen then
            local inCar = IsPedInAnyVehicle(PlayerPedId(), false)
            help(inCar and 'Tryk ~INPUT_CONTEXT~ for garagen (parkér eller hent bil)' or 'Tryk ~INPUT_CONTEXT~ for at åbne garagen')
            if inCar then DisableControlAction(0, 86, true) end -- E er hornet i bilen
            if IsControlJustReleased(0, 38) or (inCar and IsDisabledControlJustReleased(0, 86)) then
                open = nearIdx
                TriggerServerEvent('rpr_garage:open', nearIdx)
            end
        end
        if open then
            local g = garages[open]
            if not g or (p.x - g.x) ^ 2 + (p.y - g.y) ^ 2 > (Config.Radius + 4.0) ^ 2 then
                open = nil
                if uiOpen then closeUI() end
            end
        end
        Wait(wait)
    end
end)

-- /garage: GPS til den nærmeste garage
RegisterCommand('garage', function()
    local p = GetEntityCoords(PlayerPedId())
    local best, bd
    for _, g in ipairs(garages) do
        local d = (p.x - g.x) ^ 2 + (p.y - g.y) ^ 2
        if not bd or d < bd then best, bd = g, d end
    end
    if not best then return end
    SetNewWaypoint(best.x + 0.0, best.y + 0.0)
    TriggerEvent('chat:addMessage', { color = { 40, 130, 255 }, args = { '🅿️ Garage', ('GPS sat til %s (%d m).'):format(best.name, math.floor(math.sqrt(bd))) } })
end, false)

CreateThread(function()
    TriggerEvent('chat:addSuggestion', '/garage', 'GPS til den nærmeste parkeringsgarage')
    TriggerEvent('chat:addSuggestion', '/nygarage', 'Ejer: sæt en garage, hvor du står', { { name = 'navn', help = 'fx Legion Square' } })
    TriggerEvent('chat:addSuggestion', '/lav_garager', 'Ejer: lav en garage, hvor du står', { { name = 'navn', help = 'fx Legion Square' } })
    TriggerEvent('chat:addSuggestion', '/fjerngarage', 'Ejer: fjern den nærmeste garage')
    TriggerEvent('chat:addSuggestion', '/flytgarage', 'Ejer: flyt den nærmeste garage (inden for 60 m) hen hvor du står')
end)

AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() then clearPd() clearBlips() if uiOpen then SetNuiFocus(false, false) end end end)
