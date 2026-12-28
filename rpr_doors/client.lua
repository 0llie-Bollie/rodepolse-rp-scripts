-- Fælles 10 m-zoner fra vRP Map. Test punktets position, ikke spillerens.
local rodZones=GlobalState.rodRemovedPoints or {}
AddStateBagChangeHandler('rodRemovedPoints','global',function(_,_,value) rodZones=value or {} end)
local function rodOff(x,y,z)
    if type(x)~='number' then
        if not x then return false end
        x,y,z=x.x or x[1],x.y or x[2],x.z or x[3]
    end
    if not (x and y and z) then return false end
    for _,p in ipairs(rodZones) do
        if (x-p.x)^2+(y-p.y)^2+(z-p.z)^2<=100.0 then return true end
    end
    return false
end

-- Røde Pølse RP: døre i politistationen. Låste døre kan ikke åbnes; politiet trykker E for at låse op/i.
local state, police, added = {}, false, false

local function hashOf(id, i) return GetHashKey('rpr_door_' .. id .. '_' .. i) end

local function addDoors()
    if added then return end
    added = true
    for _, d in ipairs(Config.Doors) do
        for i, dd in ipairs(d.doors) do
            local h = hashOf(d.id, i)
            if not IsDoorRegisteredWithSystem(h) then AddDoorToSystem(h, GetHashKey(dd[1]), dd[2], dd[3], dd[4], false, false, false) end
        end
    end
end

local function apply(id)
    for _, d in ipairs(Config.Doors) do
        if d.id == id then
            for i in ipairs(d.doors) do
                DoorSystemSetDoorState(hashOf(d.id, i), state[id] and 1 or 0, false, false)
            end
        end
    end
end

RegisterNetEvent('rpr_doors:state', function(s, isPolice)
    addDoors()
    police = isPolice == true
    state = type(s) == 'table' and s or {}
    for _, d in ipairs(Config.Doors) do apply(d.id) end
end)
RegisterNetEvent('rpr_doors:set', function(id, locked)
    addDoors()
    state[id] = locked
    apply(id)
end)

local function text3d(x, y, z, txt)
    SetTextScale(0.32, 0.32) SetTextFont(4) SetTextCentre(true) SetTextOutline()
    SetTextColour(255, 255, 255, 230)
    BeginTextCommandDisplayText('STRING') AddTextComponentSubstringPlayerName(txt)
    SetDrawOrigin(x, y, z, 0) EndTextCommandDisplayText(0.0, 0.0) ClearDrawOrigin()
end

CreateThread(function()
    while true do
        local wait = 1000
        local p = GetEntityCoords(PlayerPedId())
        -- kun i nærheden af stationen
        if #(p - vector3(460.0, -995.0, 30.0)) < 70.0 then
            wait = 250
            local best, bd
            for _, d in ipairs(Config.Doors) do
                local dd = d.doors[1]
                local x, y, z = dd[2], dd[3], dd[4]
                if #d.doors > 1 then x = (dd[2] + d.doors[2][2]) / 2 y = (dd[3] + d.doors[2][3]) / 2 end
                local dist = #(p - vector3(x, y, z))
                if dist < d.dist + 0.5 and (not bd or dist < bd) and not rodOff(x,y,z) then best, bd = { d = d, x = x, y = y, z = z }, dist end
            end
            if best then
                wait = 0
                local locked = state[best.d.id]
                local txt = locked and '~r~Låst' or '~g~Åben'
                if police then txt = txt .. '~w~  [E] ' .. (locked and 'Lås op' or 'Lås') end
                text3d(best.x, best.y, best.z + 0.2, txt)
                if police and IsControlJustReleased(0, 38) then
                    TriggerServerEvent('rpr_doors:toggle', best.d.id)
                    RequestAnimDict('anim@heists@keycard@')
                    TaskPlayAnim(PlayerPedId(), 'anim@heists@keycard@', 'exit', 8.0, 1.0, -1, 48, 0, false, false, false)
                end
            end
        end
        Wait(wait)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, d in ipairs(Config.Doors) do
        for i in ipairs(d.doors) do
            local h = hashOf(d.id, i)
            if IsDoorRegisteredWithSystem(h) then RemoveDoorFromSystem(h) end
        end
    end
end)
