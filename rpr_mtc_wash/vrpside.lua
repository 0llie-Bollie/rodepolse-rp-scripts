local points={vector3(1197.124, -3253.355, 6.095)}
local event='rpr_mtc_wash:use'

local active={}
local function near(src)
    local u=vRP.users_by_source[src]
    local ped=GetPlayerPed(src)
    if not u or not u:isReady() or ped==0 or GetEntityHealth(ped)<=100 then return end
    for _,p in ipairs(points) do
        if #(GetEntityCoords(ped)-p)<3 then return u end
    end
end
local function note(src,msg) TriggerClientEvent(event..':note',src,msg) end
AddEventHandler('playerDropped',function() active[source]=nil end)

RegisterNetEvent(event,function()
    local src=source
    local u=near(src)
    if not u or active[src] then return end
    local amount=math.min(50000,u:getItemAmount('dirty_money'))
    if amount<2 then return note(src,'Ingen sorte penge at vaske.') end
    local token={}
    active[src]=token
    CreateThread(function()
        for _,label in ipairs({'Vasker','Tørrer','Tæller'}) do
            note(src,label..' penge. Bliv i nærheden.')
            for i=1,5 do
                Wait(1000)
                if active[src]~=token then return end
                if near(src)~=u then
                    active[src]=nil
                    return note(src,'Afbrudt. Du har beholdt pengene.')
                end
            end
        end
        local clean=math.floor(amount*7/10)
        if u:tryTakeItem('dirty_money',amount,nil,true) then
            u:giveWallet(clean)
            note(src,'Du modtog '..clean..' kr. efter gebyr.')
        else note(src,'Beløbet er ikke længere i tasken.') end
        active[src]=nil
    end)
end)
