-- Røde Pølse RP: /carry (bære) og /loot. Serveren afgør, hvem der bærer hvem.
local carrier, carryingAnim = nil, false

local function loadDict(d)
    RequestAnimDict(d)
    local t = GetGameTimer() + 3000
    while not HasAnimDictLoaded(d) and GetGameTimer() < t do Wait(10) end
end

RegisterNetEvent('rpr_interact:carry', function()
    carryingAnim = true
    loadDict('missfinale_c2mcs_1')
    CreateThread(function()
        while carryingAnim do
            local ped = PlayerPedId()
            if not IsEntityPlayingAnim(ped, 'missfinale_c2mcs_1', 'fin_c2_mcs_1_camman', 3) then
                TaskPlayAnim(ped, 'missfinale_c2mcs_1', 'fin_c2_mcs_1_camman', 8.0, -8.0, -1, 49, 0, false, false, false)
            end
            DisableControlAction(0, 21, true) -- ingen løb
            DisableControlAction(0, 24, true) DisableControlAction(0, 25, true) -- ingen skud
            Wait(0)
        end
    end)
end)

RegisterNetEvent('rpr_interact:carried', function(carrierServerId)
    carrier = carrierServerId
    loadDict('nm')
    CreateThread(function()
        while carrier do
            local ped = PlayerPedId()
            local cp = GetPlayerPed(GetPlayerFromServerId(carrier))
            if cp == 0 or not DoesEntityExist(cp) then
                carrier = nil
                DetachEntity(ped, true, false) ClearPedTasksImmediately(ped)
                break
            end
            if not IsEntityAttachedToEntity(ped, cp) then
                AttachEntityToEntity(ped, cp, 0, 0.27, 0.15, 0.63, 0.5, 0.5, 180.0, false, false, false, false, 2, false)
            end
            if not IsEntityPlayingAnim(ped, 'nm', 'firemans_carry', 3) then
                TaskPlayAnim(ped, 'nm', 'firemans_carry', 8.0, -8.0, -1, 33, 0, false, false, false)
            end
            Wait(0)
        end
    end)
end)

RegisterNetEvent('rpr_interact:carryStop', function()
    local ped = PlayerPedId()
    if carrier then
        carrier = nil
        DetachEntity(ped, true, false)
        ClearPedTasksImmediately(ped)
        SetEntityCoords(ped, GetOffsetFromEntityInWorldCoords(ped, 0.0, 0.6, -0.4))
    end
    if carryingAnim then
        carryingAnim = false
        StopAnimTask(ped, 'missfinale_c2mcs_1', 'fin_c2_mcs_1_camman', 1.0)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    local ped = PlayerPedId()
    if carrier then DetachEntity(ped, true, false) ClearPedTasksImmediately(ped) end
    if carryingAnim then ClearPedTasks(ped) end
end)

CreateThread(function()
    Wait(1500)
    TriggerEvent('chat:addSuggestion', '/carry', 'Bær den nærmeste person (skriv igen for at sætte ned)')
    TriggerEvent('chat:addSuggestion', '/loot', 'Tag kontanter og ting fra en, der er bevidstløs eller i håndjern')
end)