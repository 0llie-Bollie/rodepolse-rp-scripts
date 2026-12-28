local points={vector3(-584.25, -1061.5, 22.37),vector3(-581.0, -1073.4, 22.33)}
local event='rpr_uwu:use'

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

local list,prices={},{}
for _,row in ipairs({
    {'coffee','Kaffe',10},{'tea','Te',12},{'icetea','Iste',18},
    {'orangejuice','Appelsinjuice',20},{'donut','Donut',15},{'sandwich','Sandwich',25}
}) do
    local id='edible|'..row[1]
    list[#list+1]={id=id,name=row[2],desc='UwU Café',price=row[3]}
    prices[id]=row[3]
end
RegisterNetEvent(event,function()
    local src=source
    if near(src) then TriggerEvent('rpr_kiosk:openCustom',src,'uwu','Pølse RP · UwU Café',list) end
end)
AddEventHandler('rpr_kiosk:customBuy',function(key,src,cart)
    if key~='uwu' or type(cart)~='table' or active[src] then return end
    local u=near(src)
    if not u then return end
    local total,w=0,0
    for id,n in pairs(cart) do
        if not prices[id] or type(n)~='number' or n<1 or n>10 or n%1~=0 then return note(src,'Vælg højst 10 af hver vare.') end
        local item=vRP.EXT.Inventory:computeItem(id)
        if not item then return note(src,'Varen er udsolgt.') end
        total=total+prices[id]*n
        w=w+item.weight*n
    end
    if total==0 then return end
    if u:getInventoryWeight()+w>u:getInventoryMaxWeight() then return note(src,'Ikke plads i tasken.') end
    active[src]=u
    async(function()
        local ok,err=pcall(function()
            if near(src)~=u then return end
            if not u:tryFullPayment(total) then return note(src,'Du har ikke penge nok.') end
            for id,n in pairs(cart) do u:tryGiveItem(id,n,nil,true) end
            TriggerClientEvent('rpr_kiosk:done',src)
            note(src,'Tak for besøget! Du betalte '..total..' kr.')
        end)
        if active[src]==u then active[src]=nil end
        if not ok then print(err) end
    end)
end)
