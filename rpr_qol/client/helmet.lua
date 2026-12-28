-- Hjelm og hat: ingen automatisk motorcykelhjelm, og J tager hat/hjelm af og på igen.
local PED_FLAG_PUT_ON_MOTORCYCLE_HELMET = 35
local HAT_PROP = 0

local saved = nil -- { drawable, texture } for den hat, der blev taget af

if Config.NoAutoHelmet then
    CreateThread(function()
        while true do
            SetPedConfigFlag(PlayerPedId(), PED_FLAG_PUT_ON_MOTORCYCLE_HELMET, false)
            Wait(1000) -- PlayerPedId skifter ved respawn og nyt tøj
        end
    end)
end

local function notify(msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, false)
end

RegisterCommand('+rpr_hat', function()
    local ped = PlayerPedId()
    local drawable = GetPedPropIndex(ped, HAT_PROP)
    if drawable ~= -1 then
        saved = { drawable, GetPedPropTextureIndex(ped, HAT_PROP) }
        ClearPedProp(ped, HAT_PROP)
        notify('Hat/hjelm taget af')
    elseif saved then
        SetPedPropIndex(ped, HAT_PROP, saved[1], saved[2], true)
        saved = nil
        notify('Hat/hjelm taget på')
    end
end, false)
RegisterCommand('-rpr_hat', function() end, false)
RegisterKeyMapping('+rpr_hat', 'Tag hat/hjelm af eller på', 'keyboard', Config.HatKey)
