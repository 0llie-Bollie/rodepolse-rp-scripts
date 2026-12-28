-- Loaded by vRP 2 through Proxy. No writes to framework files or balances.
local garage = assert(vRP.EXT.Garage, "vRP Garage er ikke startet")
local prices = module("rpr_motors","prices")
local cfg = garage.cfg
local label = "Import • Bilhandel og garage"
local stock = {_config={map_entity={"PoI",{blip_id=357,blip_color=3,marker_id=1}}}}
for code,entry in pairs(prices) do
  assert(not garage.models[code], "Model findes allerede: "..code)
  assert(type(entry[2])=="number" and entry[2]>0 and entry[2]%1==0)
end
for code,entry in pairs(prices) do
  local target = code=="sr650fly" and cfg.garage_types.boats or stock
  target[code] = {entry[1], entry[2], "Modelkode: "..code}
  garage.models[code] = true
end
cfg.garage_types[label]=stock
-- vRP-garagen ved forhandleren (-45.4,-1116.7) er fjernet efter ejerens ønske: importbilerne hentes i rpr_garage (alle garager).
if vRP.cfg.lang=="da" then
  vRP.luang:loadLocale("da",{garage={
    owned={title="Mine køretøjer",description="Hent et køretøj, du ejer eller lejer.",
      already_out="Køretøjet er allerede ude.",force_out={request="Vil du hente det igen for {1} kr.?"}},
    store={stored="Køretøjet er parkeret.",wrong_garage="Vælg en garage til dette køretøj.",too_far="Kør tættere på med dit køretøj."},
    rent={title="Lej",description="Lej et køretøj, indtil du forlader byen."}
  }})
end

local function active()
  return GetResourceState("rpr_motors")=="started"
end
local cooldown={}
RegisterNetEvent("rpr_motors:lock",function()
  local src=source
  local user=vRP.users_by_source[src]
  if not active() or not user or not user:isReady() or cooldown[src] then return end
  cooldown[src]=true
  SetTimeout(1200,function() cooldown[src]=nil end)
  local model=garage.remote.getNearestOwnedVehicle(src, 8.0)
  if vRP.users_by_source[src]~=user or not user:isReady() then return end
  local function tell(msg) vRP.EXT.Base.remote._notify(src,msg) end
  if type(model)~="string" or user:getVehicles()[model]~=0 then
    tell("Du har ikke et køretøj inden for 8 meter.")
    return
  end
  local locked=garage.remote.vc_toggleLock(src,model)
  if locked==nil then tell("Kunne ikke finde køretøjet.") return end
  TriggerClientEvent("rpr:flash",src,model,user.cid)
  tell(locked and "Køretøjet er låst." or "Køretøjet er låst op.")
end)

local Bridge=class("RprMotors",vRP.Extension)
Bridge.event={}
local function update(user,hide)
  if hide and active() and user:isReady() and vRP.users_by_source[user.source]==user then TriggerClientEvent("rpr:identity",user.source,user.cid,user.cdata.rprFuel or {}) end
  if not active() or GetResourceState("hud")~="started" or not user:isReady() or
     vRP.users_by_source[user.source]~=user or not user.cdata.vitals or not user.getWallet then return end
  local src=user.source

  local food,water=user:getVital("food"),user:getVital("water")
  if not food or not water or not user:getWallet() or not user:getBank() then return end
  TriggerClientEvent("rpr_motors:stats",src,user:getWallet(),user:getBank(),(1-food)*100,(1-water)*100)
  if hide then
    local gui=vRP.EXT.GUI.remote
    gui._removeDiv(src,"money")
    gui._removeProgressBar(src,"vRP:Survival:food")
    gui._removeProgressBar(src,"vRP:Survival:water")
  end
end
function Bridge.event:playerSpawn(user)
  SetTimeout(1800,function() update(user,true) end)
end
function Bridge.event:playerMoneyUpdate(user) update(user,false) end
function Bridge.event:playerVitalChange(user) update(user,false) end
function Bridge.event:playerDeath(user)
  if vRP.EXT.Money.cfg.lose_wallet_on_death then user.cdata.rprCashReserve=nil end
end
function Bridge.event:characterUnload(user)
  TriggerClientEvent("rpr_motors:clear",user.source)
end
vRP:registerExtension(Bridge)
local function sync()
  for _,user in pairs(vRP.users) do update(user,true) end
end
AddEventHandler("onResourceStart",function(name)
  if name=="hud" or name=="rpr_motors" then SetTimeout(2500,sync) end
end)
AddEventHandler("onResourceStop",function(name)
  if name~="hud" and name~="rpr_motors" then return end
  for _,u in pairs(vRP.users) do
    if u:isReady() and u.cdata.vitals then
      local gui=vRP.EXT.GUI.remote
      local money=vRP.EXT.Money.cfg
      local survival=vRP.EXT.Survival.cfg
      if money.money_display then gui._setDiv(u.source,"money",money.display_css,vRP.lang.money.display({u:getWallet()})) end
      if survival.vital_display then
        gui._setProgressBar(u.source,"vRP:Survival:food",survival.vital_display_anchor,"",255,153,0,u:getVital("food"))
        gui._setProgressBar(u.source,"vRP:Survival:water",survival.vital_display_anchor,"",0,125,255,u:getVital("water"))
      end
      TriggerClientEvent("rpr_motors:clear",u.source)
    end
  end
end)
SetTimeout(2500,sync)

module("rpr_motors","night")


