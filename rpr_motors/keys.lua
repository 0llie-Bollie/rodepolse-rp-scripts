local function lock()
  TriggerServerEvent("rpr_motors:lock")
end
RegisterCommand("bilnøgle", lock, false)
RegisterCommand("bilnoegle", lock, false)
RegisterKeyMapping("bilnoegle", "Lås dit nærmeste køretøj op eller i", "keyboard", "K")
RegisterCommand("bilbutik", function(_, args)
  -- N28 (Claude): peger på bilforhandlerens salgsdisk (rpr_dealer). Garagen udenfor er til at hente egne biler.
  local place = { -33.78, -1102.02, "Bilforhandler • salgsdisken inde i Premium Deluxe (dine egne biler hentes i garagen udenfor)" }
  if args[1] == "båd" or args[1] == "baad" then place = {-849.50, -1367.70, "Bådgarage • Puerto Del Sol"}
  end
  SetNewWaypoint(place[1],place[2])
  TriggerEvent("chat:addMessage", {args={"GPS", place[3]}})
end, false)
