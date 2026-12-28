-- Kører inde i vRP (indlæst af boot.lua). Flytter indholdet af Admin → Brugere direkte ind i Admin-menuen.
-- Ændrer ingen rettigheder: menuen og handlingerne er vRP's egne, med vRP's egne tilladelsestjek.
local htmlEntities = module("lib/htmlEntities")
local lang = vRP.lang

-- Spillere vises med id-nummer og RP-navn, aldrig med FiveM-kontonavnet (det kan være et rigtigt navn).
local function rpName(tuser)
  local idt = tuser and tuser.identity
  if not idt then return "" end
  local full = ((idt.firstname or "") .. " " .. (idt.name or "")):gsub("^%s+", ""):gsub("%s+$", "")
  return " – " .. htmlEntities.encode(full)
end

local function m_user(menu, id)
  menu.user:openMenu("admin.users.user", {id = id})
end

local function m_by_id(menu)
  local id = parseInt(menu.user:prompt(lang.admin.users.by_id.prompt(), ""))
  if id > 0 then menu.user:openMenu("admin.users.user", {id = id}) end
end

vRP.EXT.GUI:registerMenuBuilder("admin", function(menu)
  local user = menu.user
  if not user:hasPermission("player.list") then return end

  -- fjern den gamle "Brugere"-knap, så alt står ét sted
  local usersTitle = lang.admin.users.title()
  for i = #menu.options, 1, -1 do
    if menu.options[i][1] == usersTitle then table.remove(menu.options, i) end
  end

  -- øverst: dig selv, søg efter id, og alle spillere online
  local i = 1
  menu:addOption("<b>Mig selv</b> (#" .. user.id .. ")", m_user, "Giv dig selv penge eller genstande, se grupper og info.", user.id, i)
  i = i + 1
  menu:addOption("Spiller efter id", m_by_id, "Skriv et bruger-id, også for spillere, der ikke er online.", nil, i)
  i = i + 1

  local ids = {}
  for id in pairs(vRP.users) do if id ~= user.id then ids[#ids + 1] = id end end
  table.sort(ids)
  for _, id in ipairs(ids) do
    menu:addOption("Spiller #" .. id .. rpName(vRP.users[id]), m_user,
      "Info, smid ud, TP, grupper, giv penge og genstande.", id, i)
    i = i + 1
  end
end)

-- vRP's egen spillermenu viser FiveM-kontonavnet i titlen. Vis id og RP-navn i stedet.
vRP.EXT.GUI:registerMenuBuilder("admin.users.user", function(menu)
  local id = menu.data.id
  local tuser = vRP.users[id]
  menu.title = "Spiller #" .. tostring(id) .. (tuser and rpName(tuser) or " (offline)")
end)


-- /saetkontanter beløb (kun admins med vRP's "player.givemoney"): sætter dine egne kontanter til et normalt beløb.
-- Bruges hvis kontanterne er blevet så store, at banken afviser overførsler (over ca. 9 billiarder kr.).
local MAX_SET = 1000000000 -- 1 mia. kr.
local function cmd_kontanter(src, args)
  local user = vRP.users_by_source[src]
  if not user or not user:isReady() then return end
  if not user:hasGroup("superadmin") then
    vRP.EXT.Base.remote._notify(src, "Kun ejeren kan bruge /sætkontanter.")
    return
  end
  local n = math.floor(tonumber(args[1]) or -1)
  if n < 0 or n > MAX_SET then
    vRP.EXT.Base.remote._notify(src, "Brug: /saetkontanter beløb (0 til 1.000.000.000 kr.)")
    return
  end
  local old = user:getWallet()
  user:setWallet(n)
  vRP.EXT.Base.remote._notify(src, ("Dine kontanter er sat til %d kr."):format(n))
  print(("[rpr_admin] bruger #%d satte sine kontanter fra %s til %d kr."):format(user.id, tostring(old), n))
end
RegisterCommand("saetkontanter", cmd_kontanter, false)
RegisterCommand("sætkontanter", cmd_kontanter, false)

-- /vaaben [navn] [skud] (kun ejeren): lægger et våben og skud i F2-inventaret.
-- Fx /vaaben pistol  eller  /vaaben WEAPON_SMG 250
local SHORT = {
  pistol = "WEAPON_PISTOL", kamppistol = "WEAPON_COMBATPISTOL", kniv = "WEAPON_KNIFE",
  smg = "WEAPON_SMG", riffel = "WEAPON_CARBINERIFLE", hagl = "WEAPON_PUMPSHOTGUN",
  stav = "WEAPON_NIGHTSTICK", taser = "WEAPON_STUNGUN", lommelygte = "WEAPON_FLASHLIGHT",
}
local function cmd_vaaben(src, args)
  local user = vRP.users_by_source[src]
  if not user or not user:isReady() then return end
  if not user:hasGroup("superadmin") then
    vRP.EXT.Base.remote._notify(src, "Kun ejeren kan bruge /våben.")
    return
  end
  local name = tostring(args[1] or "pistol")
  local weapon = SHORT[name:lower()] or name:upper()
  if not weapon:match("^WEAPON_[A-Z0-9_]+$") then
    vRP.EXT.Base.remote._notify(src, "Brug: /vaaben pistol (eller kniv, smg, riffel, hagl, taser)")
    return
  end
  local ammo = math.max(0, math.min(1000, math.floor(tonumber(args[2]) or 250)))
  -- Alt går i F2-inventaret: våbnet som genstand og skuddene som ammunition. Brug dem derfra.
  if not user:tryGiveItem("wbody|" .. weapon, 1, false, true) then
    vRP.EXT.Base.remote._notify(src, "Der er ikke plads i dit inventar (F2).")
    return
  end
  if ammo > 0 and not user:tryGiveItem("wammo|" .. weapon, ammo, false, true) then
    vRP.EXT.Base.remote._notify(src, "Våbnet er i dit inventar, men der var ikke plads til skuddene.")
    ammo = 0
  end
  vRP.EXT.Base.remote._notify(src, ("%s og %d skud er lagt i dit inventar (F2)."):format(weapon, ammo))
  print(("[rpr_admin] bruger #%d gav sig selv %s (%d skud)"):format(user.id, weapon, ammo))
end
RegisterCommand("vaaben", cmd_vaaben, false)
RegisterCommand("våben", cmd_vaaben, false)