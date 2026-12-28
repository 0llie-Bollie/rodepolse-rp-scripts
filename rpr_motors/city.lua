-- Server-side vRP extension. No client-supplied prices, ownership or payout amounts.
local cfg=module("rpr_motors","city_config")
local prices=module("rpr_motors","prices")
local garage,gui=vRP.EXT.Garage,vRP.EXT.GUI
local types=garage.cfg.garage_types
local function active() return GetResourceState("rpr_motors")=="started" end
local function ready(u,id)
  return active() and u and u:isReady() and u.cid==id and vRP.users_by_source[u.source]==u
end
local function tell(u,s) vRP.EXT.Base.remote._notify(u.source,s) end
local function send(u,event,...) TriggerClientEvent("rprCity:"..event,u.source,...) end
local function pos(u)
  local ped=GetPlayerPed(u.source)
  if ped and ped~=0 then return GetEntityCoords(ped) end
end
local function distance(p,t)
  if not p or not t then return math.huge end
  return math.sqrt((p.x-t[1])^2+(p.y-t[2])^2+(p.z-t[3])^2)
end
local function near(u,list,r)
  local p=pos(u)
  for _,point in ipairs(list) do if distance(p,point)<=r then return true end end
end
local function beside(u,b)
  local p=pos(b)
  return p and GetPlayerRoutingBucket(u.source)==GetPlayerRoutingBucket(b.source) and distance(pos(u),{p.x,p.y,p.z})<=5
end
local function driver(u)
  local ped=GetPlayerPed(u.source)
  if not ped or ped==0 then return end
  local v=GetVehiclePedIsIn(ped,false)
  if v and v~=0 and GetPedInVehicleSeat(v,-1)==ped then return v end
end
local function whole(n,max) return type(n)=="number" and n>0 and n<=max and n%1==0 end
local function wallet(u)
  local n=u:getWallet()
  return n>=0 and n<=9007199254740991 and n%1==0
end
local function pay(u,n)
  if not wallet(u) then tell(u,"Kontantsaldoen er for stor. Brug /reserve.") return false end
  if not whole(n,100000000) or not u:tryPayment(n) then tell(u,"Ikke nok kontanter.") return false end
  return true
end
local function confirm(u,text)
  local id=u.cid
  return u:request(text,25) and ready(u,id)
end
local function owned(u,code)
  return type(code)=="string" and prices[code] and u:getVehicles()[code]~=nil and not u.cdata.rent_vehicles[code]
end
local function ownDriver(u,code)
  local v=driver(u)
  if not v or not prices[code] or u:getVehicles()[code]~=0 or GetEntityModel(v)~=GetHashKey(code) then return end
  local id=u.cid
  local x,y,z=garage.remote.getOwnedVehiclePosition(u.source,code)
  if x and y and z and ready(u,id) and driver(u)==v and distance(GetEntityCoords(v),{x,y,z})<3.0 then return v end
end
local function info(u,k)
  u.cdata.rprCars=u.cdata.rprCars or {}
  local t=u.cdata.rprCars
  t[k]=t[k] or {inspection=os.time()+cfg.inspectionDays*86400}
  return t[k]
end
local function sync(u)
  local records={}
  for k in pairs(u:getVehicles()) do if owned(u,k) then records[k]=info(u,k) end end
  send(u,"records",records,os.time(),u.cid)
end
local actions={}
local pending,keys,parked,radar,hauls={},{},{},{},{}
local function run(u,fn,...)
  if not u or not ready(u,u.cid) or pending[u] then return end
  pending[u]=true
  local ok,err=pcall(fn,u,...)
  SetTimeout(500,function() pending[u]=nil end)
  if not ok then print("[rpr_motors] "..tostring(err)) end
end
RegisterNetEvent("rprCity:do",function(action,...)
  if type(action)=="string" and actions[action] then run(vRP.users_by_source[source],actions[action],...) end
end)
-- Service vehicles are only available in their designated garages.
local heli="Lægehelikopter"
types[heli]={_config={permissions={"emergency.vehicle"},map_entity={"PoI",{blip_id=43,blip_color=3,marker_id=1}}},polmav={"Lægehelikopter",25000,"Kun ambulancepersonale"}}
garage.models.polmav=true
table.insert(garage.cfg.garages,{heli,cfg.helipad[1],cfg.helipad[2],cfg.helipad[3],3,1.6})
local roles={police="police",emergency="emergency",[heli]="emergency"}
local restricted={police="police",police2="police",police3="police",ambulance="emergency",polmav=heli}
for name,vehicles in pairs(types) do
  for k,target in pairs(restricted) do if name~=target then vehicles[k]=nil end end
end
for _,menuName in ipairs({"garage","garage.buy","garage.owned","garage.sell","garage.rent"}) do
  gui:registerMenuBuilder(menuName,function(m)
    local group=roles[m.data.type]
    if not group then return end
    if not m.user:hasGroup(group) then m.options={} m.title="Kun tjenestekøretøjer" return end
    for _,o in ipairs(m.options) do
      local fn=o[2]
      if fn then o[2]=function(menu,k,...)
        if menu.user:getMenu()==menu and menu.user:hasGroup(group) and (not restricted[k] or restricted[k]==menu.data.type) then return fn(menu,k,...) end
      end end
    end
  end)
end
-- Replace ATM areas after vRP creates them. Keep vRP's own map markers.
local atms=vRP.EXT.ATM and vRP.EXT.ATM.cfg.atms or {}
local function bankOpen(u)
  if near(u,atms,2.5) then send(u,"panel","bank",{bank=u:getBank(),cash=u:getWallet()})
  else tell(u,"Gå hen til en bank eller hæveautomat.") end
end
actions.bank=bankOpen
function actions.transfer(u,kind,n)
  if not near(u,atms,2.5) or not whole(n,100000000) or not wallet(u) or u:getBank()<0 or u:getBank()>9007199254740991-n or u:getWallet()>9007199254740991-n then
    return tell(u,"Handlen blev afvist. Kontrollér beløb, saldo og afstand til automaten.")
  end
  local ok
  if kind=="deposit" then ok=u:tryDeposit(n) elseif kind=="withdraw" then ok=u:tryWithdraw(n) end
  tell(u,ok and ("Overført %d kr. · Bank %s kr."):format(n,u:getBank()) or "Ikke nok penge.")
end
function actions.service(u)
  u:openMenu("phone.service")
end
local tanks=module("rpr_motors","tanks")
function actions.fuel(u,k,fraction,cap)
  if not prices[k] or k=="sr650fly" or not whole(cap,250) or not near(u,cfg.stations,16) then return end
  if type(fraction)~="number" or not (fraction>=0 and fraction<1) then return end
  local known=(u.cdata.rprFuel or {})[k]
  if known==1 then return tell(u,"Tanken er allerede fuld.") end
  local litres=math.ceil((1-math.min(known or 1,fraction))*(tanks[k] or cap)-0.00001)
  if not whole(litres,250) then return tell(u,"Tanken er fuld.") end
  local v=ownDriver(u,k)
  if not v or GetEntitySpeed(v)>0.2 then return end
  local total=litres*cfg.fuelPrice
  if not confirm(u,("Fyld tanken med ca. %d liter for %d kr.?"):format(litres,total)) then return end
  if driver(u)~=v or not near(u,cfg.stations,16) or GetEntitySpeed(v)>0.2 or u:getVehicles()[k]~=0 then return end
  local f=u.cdata.rprFuel or {}
  if f[k]~=known then return tell(u,"Brændstofniveau ændret. Prøv igen.") end
  if not pay(u,total) then return end
  u.cdata.rprFuel=f;f[k]=1
  send(u,"filled",k,NetworkGetNetworkIdFromEntity(v))
  tell(u,"Tank fyldt for "..total.." kr.")
end
function actions.wash(u)
  local v=driver(u)
  if not v or distance(pos(u),cfg.wash)>6 or GetEntitySpeed(v)>0.3 then return end
  if confirm(u,"Vask bilen for "..cfg.washPrice.." kr.?") and driver(u)==v and distance(pos(u),cfg.wash)<=6 and GetEntitySpeed(v)<0.3 and pay(u,cfg.washPrice) then
    send(u,"washed",NetworkGetNetworkIdFromEntity(v))
  end
end
function actions.policy(u,k,kind)
  if not owned(u,k) or k=="sr650fly" then return tell(u,"Vælg en ejet bil eller motorcykel med modelkode.") end
  local t=info(u,k)
  local inspect=kind=="syn"
  local field=inspect and "inspection" or "insurance"
  local days=inspect and cfg.inspectionDays or cfg.insuranceDays
  local price=inspect and cfg.inspectionPrice or cfg.insurance
  if inspect and (distance(pos(u),cfg.workshop)>10 or not ownDriver(u,k)) then return send(u,"route",cfg.workshop,"Kør bilen til værkstedet.") end
  if (t[field] or 0)>os.time()+86400*3 then return tell(u,"Gyldig til "..os.date("%d/%m/%Y",t[field])..". Forny tidligst tre dage før.") end
  if not confirm(u,("%s · %s i %d dage for %d kr.?"):format(k,inspect and "Bilsyn" or "Forsikring",days,price)) or not owned(u,k) or info(u,k)~=t then return end
  if inspect and (distance(pos(u),cfg.workshop)>10 or not ownDriver(u,k)) then return end
  if not pay(u,price) then return end
  t[field]=math.max(t[field] or 0,os.time())+days*86400
  sync(u);tell(u,"Gyldig til "..os.date("%d/%m/%Y",t[field]))
end
local function target(u,id)
  if not whole(id,65535) then return end
  local b=vRP.users_by_source[id]
  if b and b~=u and ready(b,b.cid) and beside(u,b) then return b end
end
function actions.key(u,k,id)
  local b=target(u,id)
  if not b or not owned(u,k) or not ownDriver(u,k) then return tell(u,"Sid i din egen bil tæt på spilleren. Brug /delnøgle [server-id].") end
  local list=keys[b] or {};keys[b]=list
  local token=tostring(u.cid)..":"..k
  list[token]=not list[token] and {owner=u,cid=u.cid,code=k} or nil
  tell(u,list[token] and "Nøglen er delt." or "Nøglen er taget tilbage.")
  tell(b,(list[token] and "Delt nøgle til " or "Nøgle fjernet · ")..k..". Brug /låsdel")
end
function actions.shared(u)
  for _,key in pairs(keys[u] or {}) do
    local a=key.owner
    if ready(a,key.cid) and owned(a,key.code) and a:getVehicles()[key.code]==0 then
      local x,y,z=garage.remote.getOwnedVehiclePosition(a.source,key.code)
      if x and y and z and distance(pos(u),{x,y,z})<8 and ready(a,key.cid) and GetPlayerRoutingBucket(a.source)==GetPlayerRoutingBucket(u.source) then
        local locked=garage.remote.vc_toggleLock(a.source,key.code)
        if locked~=nil then tell(u,locked and "Låst." or "Låst op.") end
        return
      end
    end
  end
  tell(u,"Ingen delt bil i nærheden.")
end
local function revoke(u,k)
  for _,list in pairs(keys) do for token,key in pairs(list) do if key.owner==u and (not k or k==key.code) then list[token]=nil end end end
end
function actions.sale(u,k,id,price)
  local b=target(u,id)
  local function valid()
    return b and not pending[b] and target(u,id)==b and owned(u,k) and u:getVehicles()[k]==1 and not b:getVehicles()[k] and whole(price,100000000) and wallet(u) and wallet(b) and u:getWallet()+price<=9007199254740991
  end
  if not valid() then return tell(u,"Brug /bilsalg [server-id] [modelkode] [pris]. Parkér først og stå ved køber.") end
  local owner,buyer=u.cid,b.cid
  if not confirm(u,("Sælg %s til ID %d for %d kr.? Tøm bagagerummet først."):format(k,id,price)) then return end
  if not valid() or b.cid~=buyer or not confirm(b,("Køb %s fra ID %s for %d kr. uden bagagerummets indhold?"):format(prices[k][1],u.source,price)) then return tell(u,"Handlen afbrudt.") end
  if not ready(u,owner) or not ready(b,buyer) or not valid() then return end
  local trunk=garage.getVehicleChestId(owner,k)
  local bytes=vRP:getGData("vRP:chest:"..trunk)
  if vRP.EXT.Inventory.chests[trunk] or (bytes and #bytes>0 and next(msgpack.unpack(bytes))) then
    tell(b,"Handlen afbrudt. Bagagerummet skal være tomt.")
    return tell(u,"Tøm og luk bagagerummet før salg.")
  end
  if not ready(u,owner) or not ready(b,buyer) or not valid() then return end
  local state=u:getVehicleState(k)
  b:getVehicleState(k)
  if not ready(u,owner) or not ready(b,buyer) or not valid() or not pay(b,price) then return tell(u,"Handlen afbrudt.") end
  u:giveWallet(price)
  u:getVehicles()[k]=nil;b:getVehicles()[k]=1;b.cdata.rent_vehicles[k]=nil
  b.vehicle_states[k]=state;u.vehicle_states[k]={}
  for _,key in ipairs({"rprParking","rprFuel","rprCars"}) do
    local a=u.cdata[key] or {};b.cdata[key]=b.cdata[key] or {}
    b.cdata[key][k]=a[k];a[k]=nil
  end
  info(b,k).insurance=nil
  revoke(u,k);sync(u);sync(b)
  tell(u,"Solgt for "..price.." kr.");tell(b,"Købt for "..price.." kr. Se /minbil.")
end
function actions.tune(u,net,slot,level)
  if not u:hasGroup("repair") or distance(pos(u),cfg.workshop)>10 or not whole(net,65535) then return tell(u,"Kun for mekanikere ved værkstedet.") end
  if not ({[11]=true,[12]=true,[13]=true,[15]=true,[16]=true})[slot] or type(level)~="number" or level%1~=0 or level< -1 or level>12 then return end
  local v=driver(u)
  if v and NetworkGetNetworkIdFromEntity(v)==net and GetEntitySpeed(v)<0.2 then send(u,"tune",net,slot,level) end
end
local alerts={}
function actions.alarm(u)
  if (alerts[u] or 0)>os.time() or not pos(u) then return end
  alerts[u]=os.time()+90
  local p=pos(u)
  vRP.EXT.Phone:sendServiceAlert(nil,"police",p.x,p.y,p.z,"Muligt biltyveri · alarm fra køretøj")
end

local function cleanHaul(u)
  local t=hauls[u];hauls[u]=nil
  if t then
    for _,v in pairs({t.trailer,t.truck}) do
      if v and v~=0 and DoesEntityExist(v) and Entity(v).state.rprFreight==t.token then DeleteEntity(v) end
    end
  end
end
function actions.freight(u,stop)
  if stop then cleanHaul(u);return tell(u,"Fragtrute annulleret.") end
  if hauls[u] then return send(u,"route",cfg.freight[hauls[u].step],"Næste fragtstop") end
  if distance(pos(u),cfg.freight[1])>20 then return send(u,"route",cfg.freight[1],"Kør til havnen og brug /fragt til fods.") end
  if GetVehiclePedIsIn(GetPlayerPed(u.source),false)~=0 then return tell(u,"Stig ud først.") end
  for _,v in ipairs(GetAllVehicles()) do
    if distance(GetEntityCoords(v),cfg.freight[1])<16 then return tell(u,"Fragtpladsen er optaget.") end
  end
  local t={step=2,started=os.time(),cid=u.cid,token=tostring(u.cid).."-"..GetGameTimer()}
  hauls[u]=t
  local function spawn(code,kind,x)
    local v=CreateVehicleServerSetter(GetHashKey(code),kind,x,-3116.2,5.9,270.0)
    if not v or v==0 then return end
    SetEntityRoutingBucket(v,GetPlayerRoutingBucket(u.source))
    Entity(v).state:set("rprFreight",t.token,true)
    return v
  end
  t.truck=spawn("phantom","automobile",1204.7)
  t.trailer=spawn("trailers","trailer",1193.5)
  if not t.truck or not t.trailer then cleanHaul(u);return tell(u,"Kunne ikke starte fragtruten.") end
  send(u,"haul",NetworkGetNetworkIdFromEntity(t.truck),NetworkGetNetworkIdFromEntity(t.trailer),cfg.freight[2])
end
function actions.stop(u)
  local t=hauls[u]
  if not t or t.cid~=u.cid or driver(u)~=t.truck or not DoesEntityExist(t.trailer) then return end
  local dest=cfg.freight[t.step]
  if distance(pos(u),dest)>22 or distance(GetEntityCoords(t.trailer),dest)>30 or GetEntitySpeed(t.truck)>1.0 then return tell(u,"Hold stille med hele vogntoget ved stoppet.") end
  if t.step==2 then
    if os.time()-t.started<35 then return tell(u,"Vent ved stoppet, mens godset registreres.") end
    t.step=3;t.check=os.time()
    send(u,"route",cfg.freight[3],"Gods hentet. Aflever i Sandy Shores med /aflever.")
  elseif os.time()-t.started>=cfg.haulMinSeconds and os.time()-t.check>=55 then
    hauls[u]=nil
    u:giveBank(cfg.freightPay)
    tell(u,"Leveret · "..cfg.freightPay.." kr. i banken. Stig ud inden 15 sekunder.")
    SetTimeout(15000,function() -- Only remove this delivery.
      for _,v in pairs({t.trailer,t.truck}) do
        if DoesEntityExist(v) and Entity(v).state.rprFreight==t.token then DeleteEntity(v) end
      end
    end)
  else tell(u,"Vent ved aflæsningen og brug /aflever igen.") end
end
local function fine(u,n,label)
  if not ready(u,u.cid) then return end
  if wallet(u) and u:getBank()<=9007199254740991 and u:tryFullPayment(n) then tell(u,label.." · "..n.." kr. betalt.")
  else tell(u,label.." · "..n.." kr. kunne ikke opkræves.") end
end
local jobsFile=LoadResourceFile("rpr_jobs","config.lua")
local jobs=jobsFile and assert(load(jobsFile,"jobs","t",{}))()
local period=(jobs and jobs.Pay.Interval or 15)*60
local epoch=os.time()
local function job(u)
  local group=u:getGroupByType("job") or "citizen"
  local p=jobs and jobs.Pay.Groups[group]
  send(u,"job",p and p.label or group=="citizen" and "Borger" or group,GetResourceState("rpr_jobs")=="started" and (period-(os.time()-epoch)%period) or 0)
end
local function patrol(u,now)
  local v=driver(u)
  if not v or u:hasGroup("police") or u:hasGroup("emergency") then return end
  local p=GetEntityCoords(v)
  local speed=GetEntitySpeed(v)*3.6
  if speed>50 and (radar[u] or 0)<=now then
    for _,c in ipairs(cfg.cameras) do
      if speed>c[4]+5 and distance(p,c)<27 then
        radar[u]=now+60;fine(u,cfg.speedFine,("Fartkamera · %.0f km/t i %d-zone"):format(speed,c[4]));break
      end
    end
  end
  if speed<0.5 and not parked[v] then
    for _,area in ipairs(cfg.noParking) do
      if distance(p,area)<area[4] then
        local code
        for k,state in pairs(u:getVehicles()) do if state==0 and prices[k] and GetEntityModel(v)==GetHashKey(k) then code=k;break end end
        if code then
          parked[v]={u=u,cid=u.cid,code=code,start=now,p={p.x,p.y,p.z},net=NetworkGetNetworkIdFromEntity(v)}
          tell(u,"Parkering forbudt ved indgangen. Flyt bilen inden fem minutter.")
        end
        break
      end
    end
  end
end
local function checkParked(now)
  for v,t in pairs(parked) do
    if not ready(t.u,t.cid) or not DoesEntityExist(v) or NetworkGetNetworkIdFromEntity(v)~=t.net or distance(GetEntityCoords(v),t.p)>3 or GetEntitySpeed(v)>1 or t.u:getVehicles()[t.code]~=0 then parked[v]=nil
    elseif not t.fined and now-t.start>=cfg.parkingSeconds and GetPedInVehicleSeat(v,-1)==0 then
      t.fined=true
      CreateThread(function()
        local x,y,z=garage.remote.getOwnedVehiclePosition(t.u.source,t.code)
        if parked[v]==t and ready(t.u,t.cid) and x and y and z and distance({x=x,y=y,z=z},t.p)<3 then fine(t.u,cfg.parkingFine,"Parkeringsbøde") end
      end)
    end
  end
end
local function init(u)
  local reserve=u.cdata.rprCashReserve
  if type(reserve)=="string" and reserve:match("^%d+$") and #reserve<=15 and wallet(u) and u:getWallet()<=9007199254740991-tonumber(reserve) then
    u.cdata.rprCashReserve=nil
    u:setWallet(u:getWallet()+tonumber(reserve))
    tell(u,"Kontantreserven er lagt tilbage i din pung.")
  end
  sync(u);job(u)
  for i,t in ipairs(atms) do
    u:setArea("vRP:atm:"..i,t[1],t[2],t[3],2.5,2.5,nil,function(a) send(a,"leaveBank") end)
  end
end
local City=class("RprCity",vRP.Extension)
City.event={}
function City.event:playerSpawn(u)
  local id=u.cid
  SetTimeout(2300,function() if ready(u,id) then init(u) end end)
end
function City.event:characterUnload(u)
  revoke(u);cleanHaul(u)
  pending[u],keys[u],alerts[u],radar[u]=nil,nil,nil,nil
  for v,t in pairs(parked) do if t.u==u then parked[v]=nil end end
end
vRP:registerExtension(City)
AddEventHandler("onResourceStart",function(n)
  if n=="rpr_jobs" then epoch=os.time() end
  if n=="rpr_motors" then SetTimeout(3200,function() for _,u in pairs(vRP.users) do if ready(u,u.cid) then init(u) end end end) end
end)
AddEventHandler("onResourceStop",function(n)
  if n=="rpr_motors" or n=="vrp" then for u in pairs(hauls) do cleanHaul(u) end end
end)
CreateThread(function()
  local tick=0
  while true do
    Wait(500)
    tick=tick+1
    if active() then
      local now=os.time()
      for _,u in pairs(vRP.users) do if ready(u,u.cid) then
        patrol(u,now)
        if tick%30==0 then job(u) end
      end end
      if tick%4==0 then checkParked(now) end
      for u,t in pairs(hauls) do if now-t.started>1800 or not ready(u,t.cid) or not DoesEntityExist(t.truck) or not DoesEntityExist(t.trailer) then cleanHaul(u) end end
    end
  end
end)
return {
  pending=pending,
  clear=function(u,k)
    revoke(u,k)
    if u.cdata.rprCars then u.cdata.rprCars[k]=nil end
    sync(u)
  end,
  recovery=function(u,k,normal)
    if owned(u,k) and (info(u,k).insurance or 0)>os.time() then return math.min(normal,cfg.insuredRecovery) end
    return normal
  end
}





