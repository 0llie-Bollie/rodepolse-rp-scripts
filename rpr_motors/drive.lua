local city=assert(load(LoadResourceFile("rpr_motors","city_config.lua"),"city_config","t",{}))()
local cityAction
local cid,rows,open,doorCar,trial,exercise,cruise,loading
local fuel,applied={},{}
local trip,meters,last,at,warning,sensor=0,0
local assist=GetResourceKvpInt("parking")==1
local function say(msg) TriggerEvent("chat:addMessage",{color={111,192,255},args={"Motor",msg}}) end
local aliases={
  ["bildøre"]="bildoere",
  ["prøvetur"]="proevetur",
  ["værksted"]="vaerksted",
  ["bådleje"]="baadleje",
  ["lægeheli"]="laegeheli",
  ["delnøgle"]="delnoegle",
  ["låsdel"]="laasdel"
}
local function command(name,fn)
  local function run(_,args) fn(args) end
  RegisterCommand(name,run,false)
  if aliases[name] then RegisterCommand(aliases[name],run,false) end
end
local function driver()
  local p=PlayerPedId()
  local v=GetVehiclePedIsIn(p,false)
  if v~=0 and not IsEntityDead(p) and GetPedInVehicleSeat(v,-1)==p then return v end
end
local function car(v) return v and IsThisModelACar(GetEntityModel(v)) end
local function own(v)
  return cid and v and DoesEntityExist(v) and DecorExistOn(v,"vRP.owner") and DecorGetInt(v,"vRP.owner")==cid
end
local function capacity(v) return GetVehicleHandlingFloat(v,"CHandlingData","fPetrolTankVolume") end
local function close()
  open,doorCar=nil,nil
  SetNuiFocus(false,false)
  SendNUIMessage({mode="close"})
end
local function show(mode,data)
  if IsEntityDead(PlayerPedId()) or IsPauseMenuActive() then return end
  open=mode
  SetNuiFocus(true,true)
  SendNUIMessage({mode=mode,rows=data})
end
local defaults={size=100,edge=0,cash=true,bank=true,speed=true}
local prefs=defaults
local saved=GetResourceKvpString("hudChoices")
if saved then
  local ok,value=pcall(json.decode,saved)
  if ok and type(value)=="table" and value.size and value.edge then prefs=value end
end
local function apply() TriggerEvent("rpr:hudPrefs",prefs) end
AddEventHandler("onClientResourceStart",function(n) if n=="hud" or n==GetCurrentResourceName() then SetTimeout(600,apply) end end)
command("hudvalg",function() show("prefs",prefs) end)
command("bilkatalog",function() TriggerServerEvent("rpr:list","catalog") end)
command("minbil",function() TriggerServerEvent("rpr:list","mine") end)
RegisterNetEvent("rpr:identity",function(id,levels) cid,fuel,applied=id,levels,{} end)
RegisterNetEvent("rpr:fuel",function(code,n,id) cid=id;fuel[code]=n;applied[code]=nil end)
RegisterNetEvent("rpr:list",function(mode,data,id)
  cid,rows=id,data
  for _,row in ipairs(data) do
    local h=GetHashKey(row.code)
    if mode=="catalog" then
      row.kind=row.code=="sr650fly" and "Båd" or row.code=="ksd" and "Motorcykel" or "Bil"
      row.seats=IsModelInCdimage(h) and GetVehicleModelNumberOfSeats(h) or 0
    elseif not row.parked then
      for _,v in ipairs(GetGamePool("CVehicle")) do
        if GetEntityModel(v)==h and own(v) then local p=GetEntityCoords(v);row.point={x=p.x,y=p.y};break end
      end
    end
  end
  show(mode,data)
end)
RegisterNetEvent("rpr:flash",function(code,id)
  local p=GetEntityCoords(PlayerPedId())
  for _,v in ipairs(GetGamePool("CVehicle")) do
    if GetEntityModel(v)==GetHashKey(code) and #(GetEntityCoords(v)-p)<8.5 and DecorExistOn(v,"vRP.owner") and DecorGetInt(v,"vRP.owner")==id then
      local old=GetVehicleIndicatorLights(v)
      SetVehicleIndicatorLights(v,0,true);SetVehicleIndicatorLights(v,1,true)
      SetTimeout(330,function()
        if DoesEntityExist(v) and DecorGetInt(v,"vRP.owner")==id then
          SetVehicleIndicatorLights(v,0,old & 2~=0);SetVehicleIndicatorLights(v,1,old & 1~=0)
        end
      end)
      break
    end
  end
end)
local doors={"Venstre fordør","Højre fordør","Venstre bagdør","Højre bagdør","Motorhjelm","Bagklap"}
local function validDoor(v,i)
  return car(v) and driver()==v and own(v) and GetEntitySpeed(v)<0.15 and doors[i+1] and GetIsDoorValid(v,i) and not IsVehicleDoorDamaged(v,i)
end
command("bildøre",function()
  local v=driver()
  if not own(v) or not car(v) or GetEntitySpeed(v)>=0.15 then return say("Hold stille på førersædet i din egen bil.") end
  doorCar=v
  local options={}
  for i=0,5 do if validDoor(v,i) then options[#options+1]={index=i,name=doors[i+1]} end end
  show("doors",options)
end)
local dealer=vector3(-45.4,-1116.7,26.43)
local function endTrial()
  loading=nil
  local t=trial
  trial=nil
  if not t then return end
  local ped=PlayerPedId()
  local seated=GetVehiclePedIsIn(ped,false)==t.v
  if DoesEntityExist(t.v) and GetEntityModel(t.v)==t.h and not NetworkGetEntityIsNetworked(t.v) and GetVehicleNumberPlateText(t.v):match("PROEVE") then
    DeleteVehicle(t.v)
  end
  if seated and not IsEntityDead(ped) then SetEntityCoordsNoOffset(ped,t.home.x,t.home.y,t.home.z,false,false,false) end
  say("Prøveturen er slut.")
end
local function startTrial(row)
  if trial or loading or row.kind=="Båd" then return end
  local ped=PlayerPedId()
  local home=GetEntityCoords(ped)
  if IsPedInAnyVehicle(ped,false) or #(home-dealer)>18 then return say("Stå til fods ved Premium Deluxe i Los Santos for at prøve bilen.") end
  local hash=GetHashKey(row.code)
  if not IsModelInCdimage(hash) or not IsModelAVehicle(hash) then return say("Modellen er ikke tilgængelig.") end
  local token={}
  loading=token
  CreateThread(function()
    RequestModel(hash)
    local limit=GetGameTimer()+12000
    while loading==token and not HasModelLoaded(hash) and GetGameTimer()<limit do Wait(50) end
    if loading~=token then SetModelAsNoLongerNeeded(hash);return end
    loading=nil
    if not HasModelLoaded(hash) or PlayerPedId()~=ped or IsEntityDead(ped) or IsPedInAnyVehicle(ped,false) or #(GetEntityCoords(ped)-home)>3 then
      SetModelAsNoLongerNeeded(hash);return say("Prøvetur afbrudt.")
    end
    local v=CreateVehicle(hash,home.x,home.y,home.z+0.4,GetEntityHeading(ped),false,false)
    SetModelAsNoLongerNeeded(hash)
    if v==0 then return say("Kunne ikke oprette prøvebilen.") end
    SetEntityAsMissionEntity(v,true,true)
    SetVehicleNumberPlateText(v,"PROEVE")
    SetVehicleOnGroundProperly(v)
    SetPedIntoVehicle(ped,v,-1)
    trial={v=v,h=hash,home=home,limit=GetGameTimer()+90000}
    say("90 sekunder og 600 meter fra forhandleren. Afslut med /prøvetur.")
  end)
end
command("prøvetur",function() if trial or loading then endTrial() else TriggerServerEvent("rpr:list","catalog") end end)
RegisterNUICallback("action",function(d,cb)
  cb({ok=true})
  if not open then return end
  local mode=open
  local v=doorCar
  local row=rows and rows[tonumber(d.index)]
  close()
  if cityAction then cityAction(mode,d) end
  if d.action=="save" and mode=="prefs" then
    prefs={size=math.max(80,math.min(120,tonumber(d.size) or 100)),edge=math.max(0,math.min(4,tonumber(d.edge) or 0)),cash=d.cash==true,bank=d.bank==true,speed=d.speed==true}
    SetResourceKvp("hudChoices",json.encode(prefs));apply()
  elseif d.action=="door" and mode=="doors" and type(d.index)=="number" and validDoor(v,d.index) then
    if GetVehicleDoorAngleRatio(v,d.index)>0.05 then SetVehicleDoorShut(v,d.index,false) else SetVehicleDoorOpen(v,d.index,false,false) end
  elseif row and mode=="catalog" then
    if d.action=="gps" then ExecuteCommand(row.kind=="Båd" and "bilbutik båd" or "bilbutik")
    elseif d.action=="trial" then startTrial(row) end
  elseif row and mode=="mine" then
    local point=d.action=="history" and row.history or d.action=="gps" and row.point
    if point and point.x and point.y then SetNewWaypoint(point.x,point.y);say("GPS sat til senest kendte sted.") end
  end
end)
command("bilstatus",function()
  local v=GetVehiclePedIsIn(PlayerPedId(),false)
  if v==0 then return say("Sæt dig i et køretøj.") end
  local flat=0
  for _,i in ipairs({0,1,2,3,4,5,45,47}) do if IsVehicleTyreBurst(v,i,false) then flat=flat+1 end end
  local cap=capacity(v)
  say(("Motor %.0f%% · Karrosseri %.0f%% · Punkteret %d · Tank %s"):format(math.max(0,GetVehicleEngineHealth(v)/10),GetVehicleBodyHealth(v)/10,flat,cap>0 and ("%.0f%%"):format(math.min(100,GetVehicleFuelLevel(v)*100/cap)) or "–"))
end)
local stations={}
for i,p in ipairs(city.stations) do stations[i]=vector3(table.unpack(p)) end
local function fuelCode(v)
  if not own(v) then return end
  for _,code in ipairs(MotorCodes) do if GetHashKey(code)==GetEntityModel(v) then return code end end
end
command("tank",function()
  local p=GetEntityCoords(PlayerPedId())
  local near=stations[1]
  for _,s in ipairs(stations) do if #(p-s)<#(p-near) then near=s end end
  if #(p-near)>16 then SetNewWaypoint(near.x,near.y);return say("GPS til nærmeste station · "..city.fuelPrice.." kr./liter.") end
  local v=driver()
  local code=fuelCode(v)
  if not code or code=="sr650fly" or GetEntitySpeed(v)>0.15 or capacity(v)<=0 then return say("Hold stille i din egen importbil ved pumpen.") end
  local cap=capacity(v)
  local fraction=math.max(0,math.min(1,GetVehicleFuelLevel(v)/cap))
  if fraction>=0.999 then return say("Tanken er fuld.") end
  TriggerServerEvent("rprCity:do","fuel",code,fraction,math.ceil(cap))
end)
command("trip",function()
  meters=0;last=nil
  say("Triptæller nulstillet.")
end)
command("parkering",function()
  assist=not assist;sensor=nil
  SetResourceKvpInt("parking",assist and 1 or 0)
  say(assist and "Parkeringshjælp til under 12 km/t." or "Parkeringshjælp slået fra.")
end)
command("fartpilot",function()
  if cruise then cruise=nil;return say("Fartpilot slået fra.") end
  local v=driver()
  if not car(v) or GetEntitySpeedVector(v,true).y<8 then return say("Kør fremad i bil med mindst 29 km/t.") end
  local c={v=v,speed=GetEntitySpeed(v)}
  cruise=c
  say(("Fartpilot %.0f km/t"):format(c.speed*3.6))
  CreateThread(function()
    while cruise==c do
      if driver()~=v or not GetIsVehicleEngineRunning(v) or IsPauseMenuActive() or IsControlPressed(0,72) or IsControlPressed(0,76) or IsControlPressed(0,75) or GetEntitySpeedVector(v,true).y<4 or HasEntityCollidedWithAnything(v) then
        cruise=nil;say("Fartpilot afbrudt.");break
      end
      if not IsControlPressed(0,71) then SetControlNormal(0,71,math.min(1.0,math.max(0.0,(c.speed-GetEntitySpeed(v))*0.6+0.12))) end
      Wait(0)
    end
  end)
end)
local function marker(e)
  local offset=({{0,-9},{5,-19},{-2,-30}})[e.step]
  return GetOffsetFromCoordAndHeadingInWorldCoords(e.start.x,e.start.y,e.start.z,e.heading,offset[1],offset[2],0.0)
end
command("bakke",function(args)
  if exercise then
    exercise=nil
    if args[1]~="reset" then return say("Øvelse afsluttet.") end
  end
  local v=driver()
  if not car(v) or not own(v) or GetEntitySpeed(v)>0.2 then return say("Hold stille i din egen bil på en plads med 35 m fri bagved.") end
  local e={v=v,start=GetEntityCoords(v),heading=GetEntityHeading(v),step=1,time=GetGameTimer()}
  exercise=e
  say("Bak ind i de tre felter og stop i hvert. /bakke reset starter forfra.")
  CreateThread(function()
    while exercise==e do
      if driver()~=v or not own(v) or #(GetEntityCoords(v)-e.start)>55 or GetGameTimer()-e.time>180000 then exercise=nil;say("Øvelse afbrudt.");break end
      local p=marker(e)
      DrawMarker(1,p.x,p.y,p.z-0.8,0.,0.,0.,0.,0.,0.,3.8,3.8,0.65,60,170,255,140,false,false,2,false,nil,nil,false)
      if #(p-GetEntityCoords(v))<1.9 then
        if GetEntitySpeedVector(v,true).y < -0.3 then e.reversed=true end
        if e.reversed and GetEntitySpeed(v)<0.15 then
          say(("Felt %d/3 · %.1f sek."):format(e.step,(GetGameTimer()-e.time)/1000))
          e.step=e.step+1;e.reversed=false
          if e.step>3 then exercise=nil end
        end
      else e.reversed=false end
      Wait(0)
    end
  end)
end)
local function sense(v)
  if not sensor then
    local low,high=GetModelDimensions(GetEntityModel(v))
    sensor={front={y=high.y,sign=1},back={y=low.y,sign=-1}}
  end
  for _,s in pairs(sensor) do
    if s.handle then
      local result,hit,point=GetShapeTestResult(s.handle)
      if result~=1 then
        s.text=result==2 and hit==1 and ("%.1f m"):format(#(point-s.origin)) or "–"
        s.handle=nil
      end
    end
    if not s.handle then
      s.origin=GetOffsetFromEntityInWorldCoords(v,0.,s.y,0.)
      local p=GetOffsetFromEntityInWorldCoords(v,0.,s.y+s.sign*3.5,0.)
      local o=s.origin
      s.handle=StartShapeTestCapsule(o.x,o.y,o.z,p.x,p.y,p.z,0.23,19,v,7)
    end
  end
  return "For "..(sensor.front.text or "–").." · Bag "..(sensor.back.text or "–")
end
local function reset()
  if open then close() end
  if trial or loading then endTrial() end
  cid,exercise,cruise,last,sensor=nil,nil,nil,nil,nil
  fuel,applied={},{}
  trip,meters=0,0
  TriggerEvent("rpr:instruments",{})
end
RegisterNetEvent("rpr_motors:clear",reset)
AddEventHandler("onClientResourceStop",function(name) if name==GetCurrentResourceName() then reset() end end)
local code
CreateThread(function()
  while true do
    local v=driver()
    local now=GetGameTimer()
    if open and (IsEntityDead(PlayerPedId()) or IsPauseMenuActive() or (doorCar and (v~=doorCar or GetEntitySpeed(v)>0.15))) then close() end
    if trial and (v~=trial.v or now>=trial.limit or #(GetEntityCoords(v)-trial.home)>600) then endTrial();v=driver() end
    if trip~=v then
      trip,meters,last,warning,sensor,code=v,0,nil,nil,nil,nil
      TriggerEvent("rpr:instruments",{})
    end
    if v then
      local p=GetEntityCoords(v)
      local speed=GetEntitySpeed(v)
      if last and now>at and now-at<650 then
        local d=#(p-last)
        if d<math.min(70,1.5+speed*(now-at)*0.0016) and speed>0.15 then
          meters=meters+d
          if FuelTest.enabled and code and own(v) and capacity(v)>0 then
            local cap=capacity(v)
            local level=FuelTest.afterDrive(GetVehicleFuelLevel(v)/cap,cap,d)
            SetVehicleFuelLevel(v,level*cap)
            if not fuel[code] or math.abs(fuel[code]-level)>=0.005 then
              fuel[code]=level
              TriggerServerEvent("rpr:saveFuel",code,level,cid)
            end
          end
        end
      end
      last,at=p,now
      if not warning and (GetVehicleEngineHealth(v)<250 or GetVehicleBodyHealth(v)<200) then warning=true;say("Kritisk skade. Stands sikkert og brug /bilstatus.") end
      local line=("Trip %.2f km"):format(meters/1000)
      if cruise then line=line..(" · %.0f km/t"):format(cruise.speed*3.6) end
      if trial then line=("Prøvetur · %d s"):format(math.ceil((trial.limit-now)/1000)) end
      if exercise then line=("Bak %d/3 · %.1f s"):format(exercise.step,(now-exercise.time)/1000) end
      local distance
      if assist and car(v) and speed<3.34 then distance=sense(v) else sensor=nil end
      TriggerEvent("rpr:instruments",{vehicle=v,journey=line,sensor=distance})
      if not code and cid then code=fuelCode(v) end
      if code and fuel[code] and applied[code]~=v and own(v) then
        SetVehicleFuelLevel(v,capacity(v)*fuel[code]);applied[code]=v
      end
    end
    Wait((v or open) and 125 or 400)
  end
end)



-- City services use the same NUI focus and current-character guards as the catalogue.
local function action(name,...) TriggerServerEvent("rprCity:do",name,...) end
local function route(t,label) SetNewWaypoint(t[1],t[2]);say(label) end
local function at(t,r) return #(GetEntityCoords(PlayerPedId())-vector3(t[1],t[2],t[3]))<r end
local function netcar(net)
  local v=driver()
  if v and NetworkGetEntityIsNetworked(v) and NetworkGetNetworkIdFromEntity(v)==net then return v end
end
local profiles,stamp,stampAt={},0,0
local function serverTime() return stamp+math.floor((GetGameTimer()-stampAt)/1000) end
RegisterNetEvent("rprCity:records",function(t,now,id)
  profiles,stamp,stampAt,cid=t,now,GetGameTimer(),id
end)
RegisterNetEvent("rprCity:route",route)
RegisterNetEvent("rprCity:panel",function(k,data)
  if k=="bank" and not open and not IsPedInAnyVehicle(PlayerPedId(),false) then show(k,data) end
end)
RegisterNetEvent("rprCity:leaveBank",function() if open=="bank" then close() end end)
RegisterNetEvent("rprCity:filled",function(k,n)
  local v=netcar(n)
  fuel[k]=1;applied[k]=nil
  if v and fuelCode(v)==k then SetVehicleFuelLevel(v,capacity(v));applied[k]=v end
end)
RegisterNetEvent("rprCity:washed",function(n)
  local v=netcar(n)
  if v then SetVehicleDirtLevel(v,0.0);WashDecalsFromVehicle(v,1.0);say("Bilen er vasket.") end
end)
command("bank",function() action("bank") end)
local function service()
  if not open and not IsNuiFocused() then action("service") end
end
command("service",service)
command("telefon",service)
command("bilvask",function()
  if not at(city.wash,6) then return route(city.wash,"GPS til bilvask · "..city.washPrice.." kr.") end
  if not driver() or GetEntitySpeed(driver())>0.3 then return say("Hold stille i bilen.") end
  action("wash")
end)
command("værksted",function() route(city.workshop,"Los Santos Customs · reparation, syn og tuning") end)
command("bådleje",function()
  route(city.dock,"Puerto Del Sol · gå ind i bådgaragen og vælg Lej. Lejen gælder indtil du forlader byen.")
end)
command("lægeheli",function() route(city.helipad,"Lægehelikopter · kun ambulancepersonale") end)
command("forsikring",function(a) action("policy",a[1] or fuelCode(driver()),"insurance") end)
command("bilsyn",function() action("policy",fuelCode(driver()),"syn") end)
command("delnøgle",function(a) action("key",fuelCode(driver()),tonumber(a[1])) end)
command("låsdel",function() action("shared") end)
command("bilsalg",function(a) action("sale",a[2],tonumber(a[1]),tonumber(a[3])) end)
command("fragt",function(a) action("freight",a[1]=="stop") end)
command("aflever",function()
  local v=driver()
  if not v or not IsVehicleAttachedToTrailer(v) then return say("Kobl traileren på først.") end
  action("stop")
end)
RegisterNetEvent("rprCity:haul",function(a,b,dest)
  local limit=GetGameTimer()+8000
  while GetGameTimer()<limit and (not NetworkDoesEntityExistWithNetworkId(a) or not NetworkDoesEntityExistWithNetworkId(b)) do Wait(100) end
  if not NetworkDoesEntityExistWithNetworkId(a) or not NetworkDoesEntityExistWithNetworkId(b) then return say("Lastbil mangler. Skriv /fragt stop.") end
  local cab,tail=NetToVeh(a),NetToVeh(b)
  if not IsPedInAnyVehicle(PlayerPedId(),false) and IsVehicleSeatFree(cab,-1) then SetPedIntoVehicle(PlayerPedId(),cab,-1) end
  AttachVehicleToTrailer(cab,tail,3.0)
  route(dest,"Kør til stoppet med traileren og brug /aflever. /fragt stop annullerer.")
end)
local function emergency(v)
  return v and GetVehicleClass(v)==18
end
command("udrykning",function(a)
  local v=driver()
  if not emergency(v) then return say("Kun i et udrykningskøretøj.") end
  local mode=a[1] or (IsVehicleSirenOn(v) and "fra" or "lys")
  if mode~="fra" and mode~="lys" and mode~="sirene" then return say("/udrykning lys, sirene eller fra") end
  SetVehicleHasMutedSirens(v,mode=="lys")
  SetVehicleSiren(v,mode~="fra")
end)
local stationsRadio={
  {name="Sluk radio",id="OFF"},{name="Los Santos Rock Radio",id="RADIO_01_CLASS_ROCK"},
  {name="Non-Stop-Pop FM",id="RADIO_02_POP"},{name="Radio Los Santos",id="RADIO_03_HIPHOP_NEW"},
  {name="West Coast Classics",id="RADIO_09_HIPHOP_OLD"},{name="FlyLo FM",id="RADIO_14_DANCE_02"},
  {name="Blaine County Radio",id="RADIO_11_TALK_02"}
}
command("bilradio",function() if driver() then show("radio",stationsRadio) else say("Sæt dig på førersædet.") end end)
local tuneOptions={[11]="Motor",[12]="Bremser",[13]="Gearkasse",[15]="Affjedring",[16]="Beskyttelse"}
local tuningCar
command("tuning",function()
  local v=driver()
  if not at(city.workshop,10) then return route(city.workshop,"GPS til værkstedet.") end
  if not car(v) or not NetworkGetEntityIsNetworked(v) or GetEntitySpeed(v)>0.2 then return say("Hold stille i en bil.") end
  SetVehicleModKit(v,0)
  local opts={}
  for i=11,16 do
    local n=GetNumVehicleMods(v,i)
    if tuneOptions[i] and n>0 then opts[#opts+1]={name=tuneOptions[i],slot=i,count=n,current=GetVehicleMod(v,i)} end
  end
  tuningCar=VehToNet(v)
  show("tuning",opts)
end)
RegisterNetEvent("rprCity:tune",function(net,slot,n)
  local v=netcar(net)
  if not v or not tuneOptions[slot] or n>=GetNumVehicleMods(v,slot) or not at(city.workshop,10) then return end
  SetVehicleModKit(v,0);SetVehicleMod(v,slot,n,false);say("Monteret · "..tuneOptions[slot])
end)
local puzzle,nextAttempt=nil,0
local function npc(v)
  return v and v~=0 and DoesEntityExist(v) and car(v) and not emergency(v) and not DecorExistOn(v,"vRP.owner")
    and GetEntityPopulationType(v)>=1 and GetEntityPopulationType(v)<=5 and IsVehicleSeatFree(v,-1)
    and GetVehicleNumberOfPassengers(v)==0 and #(GetEntityCoords(v)-GetEntityCoords(PlayerPedId()))<4.0
end
command("biltyveri",function()
  if GetGameTimer()<nextAttempt or open or IsPedInAnyVehicle(PlayerPedId(),false) then return end
  local p=GetEntityCoords(PlayerPedId())
  local v=GetClosestVehicle(p.x,p.y,p.z,3.8,0,70)
  if not npc(v) then return say("Find en tom NPC-bil.") end
  nextAttempt=GetGameTimer()+30000
  local seq={}
  for i=1,5 do seq[i]=math.random(1,4) end
  puzzle={v=v,untilMs=GetGameTimer()+12500,seq=table.concat(seq)}
  show("puzzle",seq)
  if math.random(100)<=40 then action("alarm");SetVehicleAlarm(v,true);StartVehicleAlarm(v) end
end)
cityAction=function(mode,d)
  if mode=="bank" and d.action=="transfer" then action("transfer",d.kind,d.amount)
  elseif mode=="radio" and d.action=="select" and stationsRadio[d.index] and driver() then SetVehRadioStation(driver(),stationsRadio[d.index].id)
  elseif mode=="tuning" and d.action=="tune" and netcar(tuningCar) then action("tune",tuningCar,d.slot,d.level)
  elseif mode=="puzzle" then
    local t=puzzle;puzzle=nil
    if not t or not npc(t.v) then return end
    if d.answer==t.seq and GetGameTimer()<=t.untilMs then
      SetVehicleDoorsLocked(t.v,1);SetVehicleNeedsToBeHotwired(t.v,false);say("Bilen er låst op. Den kan ikke gemmes.")
    else SetVehicleAlarm(t.v,true);StartVehicleAlarm(t.v);action("alarm");say("Forsøg mislykkedes.") end
  end
end
local function setupPlates()
  local dict=CreateRuntimeTxd("rpr_plates")
  for _,id in ipairs({"plate04","plate05"}) do
    CreateRuntimeTextureFromImage(dict,id,"web/"..id..".png")
    AddReplaceTexture("vehshare",id,"rpr_plates",id)
  end
end
local function setPlate(v)
  local kind=GetVehicleClass(v)
  SetVehicleNumberPlateTextIndex(v,(kind==10 or kind==11 or kind==12 or kind==20) and 4 or 3)
end
local prevV,prevSpeed,prevBody,previousTime,critical
local lastCamera
local function roadSign(v)
  if not v then lastCamera=nil;return end
  for i,t in ipairs(city.cameras) do
    if at(t,110) then
      if lastCamera~=i then say("Fartkontrol · "..t[4].." km/t");lastCamera=i end
      return
    end
  end
  lastCamera=nil
end
local function impact(v)
  if not car(v) then prevV=nil;return end
  local now=GetGameTimer()
  local speed=GetEntitySpeedVector(v,true).y
  local body=GetVehicleBodyHealth(v)
  if prevV~=v then
    critical=GetVehicleEngineHealth(v)<=180.0
    if own(v) then
      setPlate(v)
      local t=profiles[fuelCode(v)]
      if t and t.inspection and t.inspection<serverTime() then say("Bilsyn udløbet. Brug /bilsyn på værkstedet.") end
    end
  elseif now-previousTime<430 and prevSpeed>19 and prevSpeed-speed>13 and prevBody-body>35 and HasEntityCollidedWithAnything(v) then
    SetVehicleEngineHealth(v,math.min(180.0,GetVehicleEngineHealth(v)))
    critical=true
    say("Motorskade efter sammenstød. Brug /værksted eller /mekaniker.")
  end
  if critical and GetVehicleEngineHealth(v)>400 then critical=false;SetVehicleEngineOn(v,true,true,false) end
  if critical and GetEntitySpeed(v)<2.0 and GetIsVehicleEngineRunning(v) then SetVehicleEngineOn(v,false,true,false) end
  prevV,prevSpeed,prevBody,previousTime=v,speed,body,now
end
RegisterNetEvent("rprCity:job",function(label,seconds)
  TriggerEvent("hud:job",label,seconds)
end)
RegisterNetEvent("rpr_motors:clear",function()
  profiles={};puzzle=nil;prevV=nil
  TriggerEvent("hud:job","",0)
end)
AddEventHandler("onClientResourceStop",function(n)
  if n==GetCurrentResourceName() then
    RemoveReplaceTexture("vehshare","plate04");RemoveReplaceTexture("vehshare","plate05")
  end
end)
CreateThread(function()
  local ok,err=pcall(setupPlates)
  if not ok then print("[rpr_motors] Nummerplader · "..tostring(err)) end
  while true do
    local v=driver()
    impact(v)
    roadSign(v)
    Wait(v and 140 or 700)
  end
end)



