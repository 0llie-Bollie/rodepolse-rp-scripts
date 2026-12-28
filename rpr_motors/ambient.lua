-- GTA's automatiske politi. Spillerstyrede beredskaber bruger egne systemer.
local policeServices = {1, 2, 4, 6, 7, 8, 9, 10, 12, 13, 14, 15}
local function quietPolice()
  local player = PlayerId()
  SetAudioFlag("PoliceScannerDisabled", true)
  DistantCopCarSirens(false)
  SetMaxWantedLevel(0)
  ClearPlayerWantedLevel(player)
  SetDispatchCopsForPlayer(player, false)
  SetPoliceIgnorePlayer(player, true)
  for _, id in ipairs(policeServices) do EnableDispatchService(id, false) end
  SetCreateRandomCops(false)
  SetCreateRandomCopsNotOnScenarios(false)
  SetCreateRandomCopsOnScenarios(false)
end

AddEventHandler("playerSpawned", quietPolice)
CreateThread(function()
  while not NetworkIsPlayerActive(PlayerId()) do Wait(250) end
  quietPolice()
  while true do
    Wait(1500)
    if GetPlayerWantedLevel(PlayerId()) > 0 or GetMaxWantedLevel() > 0 then
      quietPolice()
    end
  end
end)
