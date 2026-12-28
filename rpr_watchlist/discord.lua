-- Læser watchlisten fra en Discord-kanal. Staff skriver fx:
--   12 Mistanke om modding                  (kort tal = vRP-ID)
--   123456789012345678 Mistanke om modding  (langt tal = Discord-ID)
--   steam:110000112345678 RDM flere gange
-- Resten af linjen er grunden. Slet beskeden for at fjerne personen.
--
-- Ejer-kanal (Config.OwnerChannelId): botten lægger én besked pr. watchlist-besked,
-- så ejeren ser hele listen samlet. Reager med ❌ for at fjerne personen fra listen
-- (botten sletter så staff-beskeden og ejer-beskeden).
-- Kræver en bot med "Message Content Intent".

DiscordList = {}
local reacted = {}
local mirror = {}   -- [staffMsgId] = ownerMsgId, gemt i mirror.json
local API = 'https://discord.com/api/v10'
local RES = GetCurrentResourceName()

local function headers()
    return { ['Authorization'] = 'Bot ' .. Config.BotToken, ['Content-Type'] = 'application/json' }
end

local function api(method, path, body, cb)
    PerformHttpRequest(API .. path, function(code, data)
        if cb then cb(code, data) end
    end, method, body and json.encode(body) or '', headers())
end

-- synkront kald inde i en tråd, så vi ikke rammer Discords rate limit
local function apiWait(method, path, body)
    local p = promise.new()
    api(method, path, body, function(code, data) p:resolve({ code, data }) end)
    local r = Citizen.Await(p)
    Wait(250)
    return r[1], r[2]
end

local function loadMirror()
    local raw = LoadResourceFile(RES, 'mirror.json')
    local ok, t = pcall(json.decode, raw or '')
    mirror = (ok and type(t) == 'table') and t or {}
end

local function saveMirror()
    SaveResourceFile(RES, 'mirror.json', json.encode(mirror), -1)
end

local prefixes = { vrp = true, discord = true, license = true, license2 = true, steam = true, fivem = true, xbl = true, live = true }

local function parseLine(line)
    line = line:gsub('^%s+', '')
    local first, rest = line:match('^(%S+)%s*(.*)$')
    if not first then return end
    first = first:gsub('[<@!>`]', '')
    if first:match('^%d+$') then
        if #first >= 17 and #first <= 20 then return 'discord:' .. first, rest end
        if #first <= 9 then return 'vrp:' .. tonumber(first), rest end -- kort tal = vRP-ID
        return
    end
    local p = first:match('^(%w+):%S+$')
    if p and prefixes[p:lower()] then return first:lower(), rest end
end

local function label(id)
    local v = id:match('^vrp:(%d+)$')
    if v then return 'vRP-ID ' .. v end
    local d = id:match('^discord:(%d+)$')
    if d then return ('Discord <@%s>'):format(d) end
    return id
end

local function syncOwner(entries)
    if Config.OwnerChannelId == '' then return end
    local oc = Config.OwnerChannelId
    local changed = false

    -- 1) nye staff-beskeder får en ejer-besked
    for msgId, e in pairs(entries) do
        if not mirror[msgId] then
            local lines = {}
            for _, l in ipairs(e.items) do lines[#lines + 1] = ('**%s** · %s'):format(label(l.id), l.grund) end
            local code, data = apiWait('POST', ('/channels/%s/messages'):format(oc), {
                content = ('👁 Tilføjet af **%s**\n%s\n\nReager med ❌ for at fjerne fra watchlisten.'):format(e.author, table.concat(lines, '\n')),
                allowed_mentions = { parse = {} },
            })
            if code == 200 then
                local ok, m = pcall(json.decode, data)
                if ok and m and m.id then
                    mirror[msgId] = m.id
                    changed = true
                    apiWait('PUT', ('/channels/%s/messages/%s/reactions/%%E2%%9D%%8C/@me'):format(oc, m.id))
                end
            else
                print(('[rpr_watchlist] kunne ikke skrive i ejer-kanalen (HTTP %s)'):format(code))
                break
            end
        end
    end

    -- 2) slettede staff-beskeder fjernes også fra ejer-kanalen, og ❌ fra ejeren fjerner personen
    for staffId, ownerId in pairs(mirror) do
        if not entries[staffId] then
            apiWait('DELETE', ('/channels/%s/messages/%s'):format(oc, ownerId))
            mirror[staffId] = nil
            changed = true
        else
            local code, data = apiWait('GET', ('/channels/%s/messages/%s/reactions/%%E2%%9D%%8C'):format(oc, ownerId))
            if code == 200 then
                local ok, users = pcall(json.decode, data)
                local byHuman = false
                if ok and type(users) == 'table' then
                    for _, u in ipairs(users) do if not u.bot then byHuman = true break end end
                end
                if byHuman then
                    apiWait('DELETE', ('/channels/%s/messages/%s'):format(Config.ChannelId, staffId))
                    apiWait('DELETE', ('/channels/%s/messages/%s'):format(oc, ownerId))
                    mirror[staffId] = nil
                    entries[staffId] = nil
                    changed = true
                    print('[rpr_watchlist] ejeren fjernede en person fra watchlisten')
                end
            elseif code == 404 then
                mirror[staffId] = nil -- ejer-beskeden er slettet i hånden, laves igen næste gang
                changed = true
            end
        end
    end

    if changed then saveMirror() end
end

local function poll()
    local code, body = apiWait('GET', ('/channels/%s/messages?limit=100'):format(Config.ChannelId))
    if code ~= 200 or not body then
        print(('[rpr_watchlist] kunne ikke læse kanalen (HTTP %s). Tjek token, kanal-ID og bottens adgang.'):format(code))
        return
    end
    local ok, msgs = pcall(json.decode, body)
    if not ok or type(msgs) ~= 'table' then return end

    local entries = {}
    for _, m in ipairs(msgs) do
        local fromSvend = m.author and m.author.id == Config.AppId
        if not (m.author and m.author.bot) or fromSvend then
            local author = m.author and m.author.username or '?'
            local items = {}
            for line in (m.content or ''):gmatch('[^\r\n]+') do
                if fromSvend then
                    -- Svends panel skriver "ID grund · tilføjet af Navn"
                    local rest, who = line:match('^(.-)%s*·%s*tilføjet af%s+(.+)$')
                    if rest then line, author = rest, who end
                end
                local id, grund = parseLine(line)
                if id then items[#items + 1] = { id = id, grund = grund ~= '' and grund or 'Ingen grund' } end
            end
            if #items > 0 then
                entries[m.id] = { author = author, items = items }
                if not reacted[m.id] then
                    reacted[m.id] = true
                    apiWait('PUT', ('/channels/%s/messages/%s/reactions/%%E2%%9C%%85/@me'):format(Config.ChannelId, m.id))
                end
            end
        end
    end

    syncOwner(entries)

    local list = {}
    for _, e in pairs(entries) do
        for _, l in ipairs(e.items) do
            list[#list + 1] = { id = l.id, grund = ('%s (af %s)'):format(l.grund, e.author) }
        end
    end
    DiscordList = list
end

CreateThread(function()
    if Config.BotToken == '' or Config.ChannelId == '' then
        print('[rpr_watchlist] ingen BotToken/ChannelId i config.lua, så kun listen i config.lua bruges')
        return
    end
    loadMirror()
    while true do
        local ok, err = pcall(poll)
        if not ok then print('[rpr_watchlist] fejl: ' .. tostring(err)) end
        Wait(math.max(30, Config.PollSeconds) * 1000)
    end
end)
