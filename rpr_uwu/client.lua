local points={vector3(-584.25, -1061.5, 22.37),vector3(-581.0, -1073.4, 22.33)}
local event='rpr_uwu:use'
local label='UwU Café'

local blip=AddBlipForCoord(points[2].x,points[2].y,points[2].z)
SetBlipSprite(blip,52)
SetBlipColour(blip,8)
SetBlipScale(blip,0.65)
SetBlipAsShortRange(blip,true)
BeginTextCommandSetBlipName('STRING')
AddTextComponentSubstringPlayerName('UwU Café')
EndTextCommandSetBlipName(blip)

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
