-- Når en spiller på watchlisten forbinder, sendes en besked til staff via Discord-webhook.
-- /watchreload (kræver ace: command.watchreload) genindlæser config.lua uden genstart.

local function lower(s) return (s or ''):lower() end

local function findMatch(name, ids)
    local set = {}
    for _, id in ipairs(ids) do set[lower(id)] = true end
    for _, w in ipairs(Config.Watchlist) do
        if w.id and set[lower(w.id)] then return w.id, w.grund end
    end
    for _, w in ipairs(DiscordList or {}) do
        if set[lower(w.id)] then return w.id, w.grund end
    end
    local n = lower(name)
    for _, part in ipairs(Config.Names) do
        if part ~= '' and n:find(lower(part), 1, true) then return 'navn: ' .. part, 'Navn på watchlisten' end
    end
end

local function sendWebhook(name, matched, grund, ids, uid)
    if Config.Webhook == '' then
        print(('[rpr_watchlist] %s matcher %s, men der er ingen webhook i config.lua'):format(name, matched))
        return
    end
    local ping = Config.StaffRoleId ~= '' and ('<@&%s>'):format(Config.StaffRoleId) or ''
    local who = uid and ('vRP-ID %s'):format(uid) or matched
    ping = ('⚠️ **%s** · %s · %s ⚠️'):format(who, grund or 'Ingen grund', ping)
    local shown = {}
    for _, id in ipairs(ids) do
        if not id:find('^ip:') then shown[#shown + 1] = id end -- IP sendes aldrig til Discord
    end
    local body = {
        username = 'Røde Pølse RP · Watchlist',
        content = ping,
        allowed_mentions = { roles = Config.StaffRoleId ~= '' and { Config.StaffRoleId } or {} },
        embeds = { {
            title = '🚨 Spiller på watchlisten joiner',
            color = 0xC478FF,
            fields = {
                { name = 'Steam-/FiveM-navn', value = name, inline = true },
                { name = 'vRP-ID', value = uid and tostring(uid) or 'Ny spiller', inline = true },
                { name = 'Matchede', value = matched, inline = true },
                { name = 'Grund', value = grund or 'Ingen grund angivet' },
                { name = 'ID\'er', value = table.concat(shown, '\n'):sub(1, 1000) },
            },
            timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ'),
        } },
    }
    PerformHttpRequest(Config.Webhook, function(code)
        if code < 200 or code >= 300 then print(('[rpr_watchlist] webhook fejlede (HTTP %s)'):format(code)) end
    end, 'POST', json.encode(body), { ['Content-Type'] = 'application/json' })
end

-- vRP-ID slås op i vRP's egen tabel ud fra spillerens identifiers (nye spillere har intet endnu)
local function lookupVrpId(ids, cb)
    if #ids == 0 or GetResourceState('oxmysql') ~= 'started' then return cb(nil) end
    local marks = {}
    for i = 1, #ids do marks[i] = '?' end
    exports.oxmysql:query(('SELECT user_id FROM vrp_user_ids WHERE identifier IN (%s) LIMIT 1'):format(table.concat(marks, ',')),
        ids, function(rows) cb(rows and rows[1] and rows[1].user_id or nil) end)
end

AddEventHandler('playerConnecting', function(name)
    local src = source
    local ids = GetPlayerIdentifiers(src)
    lookupVrpId(ids, function(uid)
        local all = {}
        for _, id in ipairs(ids) do all[#all + 1] = id end
        if uid then table.insert(all, 1, 'vrp:' .. uid) end
        local matched, grund = findMatch(name, all)
        if matched then
            print(('[rpr_watchlist] %s (vRP-ID %s) er på watchlisten (%s)'):format(name, uid or 'ny', matched))
            sendWebhook(name, matched, grund, ids, uid)
        end
    end)
end)

RegisterCommand('watchreload', function(src)
    local code = LoadResourceFile(GetCurrentResourceName(), 'config.lua')
    local fn = code and load(code, '@config.lua')
    if fn and pcall(fn) then
        print(('[rpr_watchlist] genindlæst: %d ID\'er, %d navne'):format(#Config.Watchlist, #Config.Names))
    else
        print('[rpr_watchlist] config.lua kunne ikke indlæses, den gamle liste bruges stadig')
    end
end, true)
