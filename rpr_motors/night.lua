-- Runs inside the vRP extension. All private state belongs to the current character.
local g,gui=vRP.EXT.Garage,vRP.EXT.GUI
local prices=module("rpr_motors","prices")
local city=module("rpr_motors","city")
local busy,rate=city.pending,{}
local function current(u,id)
  return u and vRP.users_by_source[u.source]==u and u.cid==id and u:isReady() and GetResourceState("rpr_motors")=="started"
end
local function tell(u,s) vRP.EXT.Base.remote._notify(u.source,s) end
local function records(u)
  u.cdata.rprParking=u.cdata.rprParking or {}
  u.cdata.rprFuel=u.cdata.rprFuel or {}
  return u.cdata.rprParking,u.cdata.rprFuel
end
-- vRP stores a numeric wallet. At 1e23 even a 270000 kr. debit rounds to zero.
-- Keep overflow as decimal digits per character, only after explicit consent.
local limit=9007199254740991
local batch=100000000
local function adjust(s,n)
  local out={}
  for i=#s,1,-1 do
    local x=tonumber(s:sub(i,i))+n
    out[i]=tostring(x%10)
    n=x//10
  end
  assert(n>=0)
  local result=((n>0 and tostring(n) or "")..table.concat(out)):gsub("^0+","")
  return result~="" and result or "0"
end
local function safeWallet(u,m)
  local amount=u:getWallet()
  if type(amount)~="number" or amount~=amount or amount<0 or amount==math.huge or amount%1~=0 then
    tell(u,"Ugyldig kontantsaldo. Handlen er afbrudt.")
    return false
  end
  if amount<=limit then return true end
  local id=u.cid
  if u.cdata.rprCashReserve then
    tell(u,"Kontantsaldoen er igen for høj. Handlen er afbrudt.")
    return false
  end
  local ok=u:request("Saldoen er for stor til præcis betaling. Behold 100 mio. kr. kontant og flyt resten til /reserve? Reserven mistes også ved død.",30)
  if not ok or not current(u,id) or u:getMenu()~=m or u:getWallet()~=amount or u.cdata.rprCashReserve then return false end
  local digits=math.type(amount)=="integer" and tostring(amount) or string.format("%.0f",amount)
  if not digits:match("^%d+$") then return false end
  u.cdata.rprCashReserve=adjust(digits,-batch)
  u:setWallet(batch)
  tell(u,"Resten er gemt på figuren. Se /reserve eller brug /reserve hent.")
  return true
end
RegisterCommand("reserve",function(src,args)
  local u=vRP.users_by_source[src]
  if not u or not current(u,u.cid) or busy[u] then return end
  local s=u.cdata.rprCashReserve
  if not s then return tell(u,"Ingen kontanter i reserve.") end
  if s=="0" then u.cdata.rprCashReserve=nil;return tell(u,"Ingen kontanter i reserve.") end

  if #s<=15 and u:getWallet()>=0 and u:getWallet()<=limit-tonumber(s) then
    u.cdata.rprCashReserve=nil
    u:setWallet(u:getWallet()+tonumber(s))
    return tell(u,"Resten er lagt tilbage i din pung. Reserven er lukket.")
  end
  if args[1]=="hent" then
    local cash=u:getWallet()
    if not (cash>=0 and cash<batch and cash%1==0) then return tell(u,"Du kan højst fylde op til 100 mio. kr.") end
    local n=math.min(batch-cash,#s>9 and batch or tonumber(s))
    s=adjust(s,-math.floor(n))
    if s=="0" then u.cdata.rprCashReserve=nil else u.cdata.rprCashReserve=s end
    u:setWallet(cash+n)
  end
  tell(u,"Kontantreserve "..s.." kr. Brug /reserve hent for at fylde op.")
end,false)
local function transact(kind,fn,m,code,mod,index)
  local u=m.user
  local id=u.cid
  local cars=u:getVehicles()
  local history,fuel=records(u)
  if kind=="garage.buy" or kind=="garage.rent" or kind=="garage.sell" or (kind=="garage.owned" and cars[code]==0) then
    if not safeWallet(u,m) then return end
  end
  if kind=="garage" then
    local before={}
    for k,v in pairs(cars) do before[k]=v end
    local p=GetEntityCoords(GetPlayerPed(u.source))
    fn(m,code,mod,index)
    if not current(u,id) then return end
    for k,v in pairs(cars) do
      if v==1 and before[k]==0 then
        history[k]={x=p.x,y=p.y,stamp=os.date("%d/%m/%Y %H:%M")}
      end
    end
  elseif kind=="garage.owned" then
    local previous=cars[code]
    if previous==nil then return end
    local fee=city.recovery(u,code,g.cfg.force_out_fee)
    if previous==0 then
      if not u:request(vRP.lang.garage.owned.force_out.request({fee}),15) then return end
      if not current(u,id) or u:getWallet()<fee then return tell(u,"Du mangler kontanter til genafhentning.") end
    end
    local state=u:getVehicleState(code)
    if not current(u,id) or cars[code]~=previous or u:getMenu()~=m then return end
    u:closeMenu(m)
    -- Wait for the tunnel to finish loading, then verify the exact owned model.
    local snapshot={customization=state.customization,condition=state.condition,locked=state.locked}
    g.remote.spawnVehicle(u.source,code,snapshot)
    if not current(u,id) then return end
    local x,y,z=g.remote.getOwnedVehiclePosition(u.source,code)
    if not current(u,id) then return end
    if not (x and y and z) then return tell(u,"Afhentning mislykkedes. Ingen betaling. Se /minbil.") end
    if previous==0 and not u:tryPayment(fee) then
      g.remote._despawnVehicle(u.source,code)
      return tell(u,"Ikke nok kontanter. Den tidligere position er bevaret.")
    end
    cars[code]=0
    state.position={x,y,z}
    g.remote._setOutVehicles(u.source,{[code]={snapshot,state.position,state.rotation}})
    TriggerClientEvent("rpr:fuel",u.source,code,fuel[code],id)
  elseif kind=="garage.sell" then
    if cars[code]~=1 or u.cdata.rent_vehicles[code] then return end
    fn(m,code,mod,index)
    if not cars[code] then history[code],fuel[code]=nil,nil;city.clear(u,code) end
  elseif not cars[code] then
    u.cdata.rent_vehicles[code]=nil
    history[code],fuel[code]=nil,nil
    fn(m,code,mod,index)
    if cars[code] then city.clear(u,code) end
  end
end
for _,kind in ipairs({"garage","garage.buy","garage.rent","garage.sell","garage.owned"}) do
  gui:registerMenuBuilder(kind,function(menu)
    for _,o in ipairs(menu.options) do
      if (kind=="garage" and o[1]==vRP.lang.garage.store.title()) or prices[o[4]] then
        local fn=o[2]
        o[2]=function(m,code,mod,index)
          local u=m.user
          if busy[u] or not current(u,u.cid) or u:getMenu()~=m then return end
          busy[u]=true
          local ok,err=pcall(transact,kind,fn,m,code,mod,index)
          SetTimeout(550,function() busy[u]=nil end)
          if not ok then print("[rpr_motors] "..tostring(err)) end
        end
      end
    end
  end)
end
local catalogue={}
for k,v in pairs(prices) do
  catalogue[#catalogue+1]={code=k,name=v[1],price=v[2],kg=g.cfg.vehicle_chest_weights[k] or g.cfg.default_vehicle_chest_weight}
end
table.sort(catalogue,function(a,b) return a.name<b.name end)
RegisterNetEvent("rpr:list",function(mode)
  local src=source
  local u=vRP.users_by_source[src]
  if not u or not current(u,u.cid) or rate[src] then return end
  local id=u.cid
  rate[src]=true
  SetTimeout(800,function() rate[src]=nil end)
  if mode=="catalog" then TriggerClientEvent("rpr:list",src,mode,catalogue,id) return end
  if mode~="mine" then return end
  local rows={}
  local history=records(u)
  for code,status in pairs(u:getVehicles()) do
    local h=history[code]
    local row={code=code,name=prices[code] and prices[code][1] or code,rent=u.cdata.rent_vehicles[code]==true,parked=status==1,history=h}
    local reg=u.cdata.rprCars and u.cdata.rprCars[code]
    if reg and not row.rent and code~="sr650fly" then
      row.cover=reg.insurance and reg.insurance>os.time() and os.date("%d/%m/%Y",reg.insurance) or "Ingen"
      row.syn=reg.inspection and reg.inspection>os.time() and os.date("%d/%m/%Y",reg.inspection) or "Udløbet"
    end
    if status==0 then
      local pos=u:getVehicleState(code).position
      if not current(u,id) then return end
      if pos then row.point={x=pos[1],y=pos[2]} end
    else row.point=h end
    rows[#rows+1]=row
  end
  if current(u,id) then TriggerClientEvent("rpr:list",src,mode,rows,id) end
end)
-- Driving can only reduce the stored fraction. Refills are server purchases.
RegisterNetEvent("rpr:saveFuel",function(code,level,id)
  local u=vRP.users_by_source[source]
  if not current(u,id) or not prices[code] or u:getVehicles()[code]~=0 or type(level)~="number" or not(level>=0 and level<=1) then return end
  local ped=GetPlayerPed(source)
  local v=GetVehiclePedIsIn(ped,false)
  if v==0 or GetPedInVehicleSeat(v,-1)~=ped or GetEntityModel(v)~=GetHashKey(code) then return end
  local _,fuel=records(u)
  if level<(fuel[code] or 1) then fuel[code]=level end
end)
return true





