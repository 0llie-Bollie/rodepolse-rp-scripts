-- Blinklys: venstre / højre / havari. Synkroniseres til alle spillere via serveren.
-- state: 0 = slukket, 1 = venstre, 2 = højre, 3 = havari
local state = 0
local turnedSince = 0.0

local function apply(veh, s)
    if not DoesEntityExist(veh) then return end
    -- SetVehicleIndicatorLights: index 1 = venstre, 0 = højre
    SetVehicleIndicatorLights(veh, 1, s == 1 or s == 3)
    SetVehicleIndicatorLights(veh, 0, s == 2 or s == 3)
end

local function myVehicle()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then return veh end
    return nil
end

local function setState(s)
    local veh = myVehicle()
    if not veh then return end
    state = (state == s) and 0 or s
    turnedSince = 0.0
    apply(veh, state)
    if NetworkGetEntityIsNetworked(veh) then
        TriggerServerEvent('rpr_qol:indicator', VehToNet(veh), state)
    end
end

local function bind(name, label, key, s)
    RegisterCommand('+' .. name, function() setState(s) end, false)
    RegisterCommand('-' .. name, function() end, false)
    RegisterKeyMapping('+' .. name, label, 'keyboard', key)
end

bind('rpr_ind_left',   'Blinklys venstre', Config.IndicatorLeftKey, 1)
bind('rpr_ind_right',  'Blinklys højre',   Config.IndicatorRightKey, 2)
bind('rpr_ind_hazard', 'Havariblink',      Config.HazardKey, 3)

-- andre spilleres blinklys
RegisterNetEvent('rpr_qol:indicator', function(netId, s)
    if not NetworkDoesNetworkIdExist(netId) then return end
    local veh = NetToVeh(netId)
    if veh == myVehicle() then return end
    apply(veh, s)
end)

-- nulstil når man stiger ud, og slå blinket fra efter et sving
CreateThread(function()
    local lastVeh = nil
    while true do
        local veh = myVehicle()
        if veh ~= lastVeh then
            state = 0
            lastVeh = veh
        end
        if veh and Config.AutoCancel and (state == 1 or state == 2) then
            local steer = GetVehicleSteeringAngle(veh)
            local turningTheRightWay = (state == 1 and steer > 15.0) or (state == 2 and steer < -15.0)
            if turningTheRightWay then
                turnedSince = turnedSince + 0.2
            elseif turnedSince > 0.6 and math.abs(steer) < 5.0 then
                setState(state) -- samme tast igen = slukker
            end
        end
        Wait(200)
    end
end)
