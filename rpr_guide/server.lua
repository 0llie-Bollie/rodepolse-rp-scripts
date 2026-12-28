-- Opslagstavlen: serveren kender datoen og sender kun opslag, der ikke er udløbet.
local function parseDate(s)
    local y, m, d = tostring(s or ''):match('^(%d%d%d%d)%-(%d%d)%-(%d%d)$')
    if not y then return nil end
    return os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 23, min = 59, sec = 59 })
end

local function activePosts()
    local now, out = os.time(), {}
    for _, p in ipairs(Config.Board) do
        local exp = parseDate(p.expires)
        if exp and exp >= now and p.title and p.title ~= '' then
            out[#out + 1] = { title = p.title, text = p.text or '', from = p.from or '', expires = p.expires }
        end
    end
    return out
end

local last = {}
RegisterNetEvent('rpr_guide:board', function()
    local src = source
    local now = GetGameTimer()
    if last[src] and now - last[src] < 2000 then return end
    last[src] = now
    TriggerClientEvent('rpr_guide:board', src, activePosts())
end)

AddEventHandler('playerDropped', function() last[source] = nil end)
