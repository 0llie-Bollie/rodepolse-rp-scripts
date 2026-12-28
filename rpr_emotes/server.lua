-- Læser vRP's egen emote-liste (vrp/cfg/emotes.lua), så der kun findes ét sted at rette emotes.
-- Emotes med tilladelseskrav i vRP springes over, så menuen aldrig omgår vRP's rettigheder.
local list = {}

local function loadVrpEmotes()
    local src = LoadResourceFile('vrp', 'cfg/emotes.lua')
    if not src then print('[rpr_emotes] kunne ikke læse vrp/cfg/emotes.lua') return end
    local chunk, err = load(src, '@vrp/cfg/emotes.lua', 't', {})
    if not chunk then print('[rpr_emotes] fejl i emotes.lua: ' .. tostring(err)) return end
    local ok, cfg = pcall(chunk)
    if not ok or type(cfg) ~= 'table' or type(cfg.emotes) ~= 'table' then print('[rpr_emotes] uventet format') return end
    list = {}
    for _, e in ipairs(cfg.emotes) do
        if type(e) == 'table' and type(e[1]) == 'string' and not e.permissions then
            list[#list + 1] = { title = e[1], upper = e[2] == true, seq = e[3], looping = e[4] == true }
        end
    end
    print(('[rpr_emotes] %d emotes indlæst fra vRP'):format(#list))
end

CreateThread(loadVrpEmotes)

RegisterNetEvent('rpr_emotes:list', function()
    TriggerClientEvent('rpr_emotes:list', source, list)
end)
