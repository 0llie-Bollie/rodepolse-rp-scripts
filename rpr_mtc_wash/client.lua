local points={vector3(1197.124, -3253.355, 6.095)}
local event='rpr_mtc_wash:use'
local label='Vask op til 50.000 kr. (30 % gebyr, 15 sek.)'

RegisterNetEvent(event..':note',function(msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false,false)
end)
CreateThread(function()
    while true do
        local sleep=650
        local pos=GetEntityCoords(PlayerPedId())
        for _,p in ipairs(points) do
            local d=#(p-pos)
            if d<14 then
                sleep=0
                DrawMarker(2,p.x,p.y,p.z+0.2,0.,0.,0.,0.,180.,0.,0.22,0.22,0.22,255,90,140,200,false,true,2,false,nil,nil,false)
                if d<1.8 then
                    BeginTextCommandDisplayHelp('STRING')
                    AddTextComponentSubstringPlayerName('~INPUT_CONTEXT~ '..label)
                    EndTextCommandDisplayHelp(0,false,true,-1)
                    if IsControlJustReleased(0,38) then TriggerServerEvent(event) end
                end
            end
        end
        Wait(sleep)
    end
end)
