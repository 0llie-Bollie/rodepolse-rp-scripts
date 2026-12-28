-- Manuel reload: blokerer auto-reload og auto-skift af våben, når magasinet er tomt.
if not Config.ManualReload then return end

CreateThread(function()
    while true do
        SetWeaponsNoAutoreload(true)
        SetWeaponsNoAutoswap(true)
        Wait(5000) -- sættes igen jævnligt, fx efter respawn
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    SetWeaponsNoAutoreload(false)
    SetWeaponsNoAutoswap(false)
end)
