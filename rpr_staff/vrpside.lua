-- Kører inde i vRP (indlæst af boot.lua via loadScript). Staff-panelet på F9.
-- Alt tjekkes her: rank, mål og værdier. Klienten sender kun ønsker.
local Config = load(LoadResourceFile('rpr_staff', 'config.lua'), '@rpr_staff/config.lua', 't', {})()

local function notify(src, msg) vRP.EXT.Base.remote._notify(src, msg) end
local function log(msg) TriggerEvent('rpr_log', 'staff', msg) print('[rpr_staff] ' .. msg) end

local function rankOf(user)
    if not user then return 0, nil end
    for _, r in ipairs(Config.Ranks) do
        if user:hasGroup(r.group) then return r.level, r.name end
    end
    return 0, nil
end

local function rpName(user)
    local i = user and user.identity
    if i and i.firstname then return (i.firstname .. ' ' .. (i.name or '')):gsub('%s+$', '') end
    return 'Ukendt'
end

local function jobOf(user)
    local g = user:getGroupByType('job')
    if not g then return nil end
    local cfg = vRP.EXT.Group.cfg.groups[g]
    return (cfg and cfg._config and cfg._config.title) or g
end

local function jobList()
    local out = {}
    for name, g in pairs(vRP.EXT.Group.cfg.groups) do
        if g._config and g._config.gtype == 'job' then out[#out + 1] = { id = name, title = g._config.title or name } end
    end
    table.sort(out, function(a, b) return a.title < b.title end)
    return out
end

-- roller man kan give i F9: alle vRP-grupper med en titel, undtagen ejer, staff-ranks og de automatiske grupper
local NO_ROLE = { superadmin = true, user = true, god = true }
local function roleList()
    local out = {}
    for name, g in pairs(vRP.EXT.Group.cfg.groups) do
        local c = g._config
        if c and c.title and not NO_ROLE[name] and c.gtype ~= 'staff' then
            out[#out + 1] = { id = name, title = c.title, gtype = c.gtype or '' }
        end
    end
    table.sort(out, function(a, b) if a.gtype ~= b.gtype then return a.gtype < b.gtype end return a.title < b.title end)
    return out
end
local function rolesOf(u)
    local out = {}
    for name in pairs(u:getGroups()) do out[#out + 1] = name end
    return out
end

local function posOf(src)
    local ped = GetPlayerPed(src)
    if ped and ped ~= 0 then
        local c = GetEntityCoords(ped)
        if c.x ~= 0 or c.y ~= 0 then return c end
    end
    local x, y, z = vRP.EXT.Base.remote.getPosition(src)
    if x then return vector3(x, y, z) end
end

-- ===== Rettigheder pr. rank (ejeren krydser af i F9 → Rettigheder) =====
local PERMS = {
    { 'goto', 'Teleport til spiller' }, { 'bring', 'Hent spiller' }, { 'heal', 'Heal' }, { 'revive', 'Genopliv' },
    { 'noclip', 'Noclip' }, { 'waypoint', 'Teleport til waypoint' }, { 'freeze', 'Frys spillere' }, { 'spectate', 'Se med (spectate)' },
    { 'kick', 'Kick' }, { 'setjob', 'Sæt job' }, { 'role', 'Giv roller' }, { 'announce', 'Besked til alle' }, { 'vrpadmin', 'vRP admin-menu' },
    { 'god', 'God mode' }, { 'weapon', 'Spawn våben' }, { 'item', 'Spawn ting' }, { 'car', 'Spawn bil' }, { 'money', 'Giv penge' },
}
local OWNER_ONLY = { rank = 'Giv staff-rank' }
local perms = {}
local function defaults()
    local out = {}
    for _, r in ipairs(Config.Ranks) do
        if r.level < 4 then
            out[r.group] = {}
            for _, p in ipairs(PERMS) do out[r.group][p[1]] = (Config.Actions[p[1]] or 99) <= r.level end
        end
    end
    return out
end
local function groupOf(user)
    for _, r in ipairs(Config.Ranks) do if user:hasGroup(r.group) then return r.group, r.level end end
end
-- personlige rettigheder: ejeren kan give én bestemt person enkelte ting, uanset rank (gemt pr. spiller-ID)
local uperms = {}
local function hasUperm(user)
    local set = user and uperms[tostring(user.id)]
    return set ~= nil and next(set) ~= nil
end
local function allowed(user, action)
    local g, lvl = groupOf(user)
    if g and lvl >= 4 then return Config.Actions[action] ~= nil end
    if OWNER_ONLY[action] then return false end
    if g and perms[g] and perms[g][action] == true then return true end
    local set = uperms[tostring(user.id)]
    return set ~= nil and set[action] == true
end
local function actionsFor(user)
    local out = {}
    for a in pairs(Config.Actions) do out[a] = allowed(user, a) and 1 or 5 end
    return out
end
local function editorFor(user)
    local _, lvl = groupOf(user)
    if (lvl or 0) < 4 then return nil end
    local groups = {}
    for _, r in ipairs(Config.Ranks) do if r.level < 4 then groups[#groups + 1] = { id = r.group, name = r.name } end end
    local owner = {}
    for _, v in pairs(OWNER_ONLY) do owner[#owner + 1] = v end
    table.sort(owner)
    local list = {}
    for _, p in ipairs(PERMS) do list[#list + 1] = { id = p[1], label = p[2] } end
    return { groups = groups, list = list, perms = perms, ownerOnly = owner, users = uperms }
end
async(function()
    local okU, savedU = pcall(json.decode, vRP:getSData('rpr:staff_userperms') or '')
    if okU and type(savedU) == 'table' then
        for uid, set in pairs(savedU) do
            if type(set) == 'table' then
                local clean = {}
                for _, p in ipairs(PERMS) do if set[p[1]] == true then clean[p[1]] = true end end
                if next(clean) then uperms[tostring(uid)] = clean end
            end
        end
    end
    perms = defaults()
    local raw = vRP:getSData('rpr:staff_perms')
    local ok, saved = pcall(json.decode, raw or '')
    if ok and type(saved) == 'table' then
        for g, set in pairs(saved) do
            if perms[g] and type(set) == 'table' then for a, on in pairs(set) do if perms[g][a] ~= nil then perms[g][a] = on == true end end end
        end
    end
end)
-- ting man kan spawne (vRP's egne + edibles som "edible|id")
local function plainText(s)
    s = tostring(s or ''):gsub('<[^>]->', ''):gsub('%s+', ' ')
    return (s:gsub('^%s+', ''):gsub('%s+$', ''))
end
local function itemList()
    local out, INV = {}, vRP.EXT.Inventory
    local skip = { edible = true, wbody = true, wammo = true }
    for id, it in pairs(INV.items) do
        if not skip[id] and type(it.name) == 'string' then out[#out + 1] = { id = id, name = plainText(it.name) } end
    end
    local E = vRP.EXT.Edible
    if E and E.edibles then
        for id, e in pairs(E.edibles) do out[#out + 1] = { id = 'edible|' .. id, name = plainText(e.name or id) } end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

local function sendRank(user)
    local lvl, name = rankOf(user)
    if lvl <= 0 and hasUperm(user) then lvl, name = 1, 'Særlige rettigheder' end
    TriggerClientEvent('rpr_staff:rank', user.source, lvl, name)
end

local function playerList()
    local out = {}
    for id, u in pairs(vRP.users) do
        if u:isReady() then
            local lvl, rname = rankOf(u)
            out[#out + 1] = { id = id, cid = u.cid, name = rpName(u), job = jobOf(u), rank = rname, level = lvl, ping = GetPlayerPing(u.source), groups = rolesOf(u) }
        end
    end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
end

local function net(name, fn)
    RegisterNetEvent(name, function(...)
        local src, args = source, table.pack(...)
        async(function()
            local user = vRP.users_by_source[src]
            if user and user:isReady() then fn(user, table.unpack(args, 1, args.n)) end
        end)
    end)
end

net('rpr_staff:whoami', function(user) sendRank(user) end)

-- ===== Tilkald staff: spillere kalder fra F9-menuen eller /staff, staff ser dem i panelets "Tilkald"-fane =====
local calls, callN, callLast = {}, 0, {}
local CALL_COOLDOWN = 120

local function callList()
    local out, now = {}, os.time()
    for _, c in ipairs(calls) do
        local u = vRP.users[c.uid]
        out[#out + 1] = { n = c.n, uid = c.uid, cid = c.cid, name = c.name, reason = c.reason, mins = math.floor((now - c.time) / 60), claimed = c.claimed, online = u ~= nil }
    end
    return out
end
local function pushCalls()
    local list = callList()
    for _, u in pairs(vRP.users) do
        if u:isReady() and rankOf(u) > 0 then TriggerClientEvent('rpr_staff:calls', u.source, list) end
    end
end
local function staffOnline()
    local n = 0
    for _, u in pairs(vRP.users) do if u:isReady() and rankOf(u) > 0 then n = n + 1 end end
    return n
end

local function newCall(user, reason)
    reason = tostring(reason or ''):gsub('[%c<>]', ''):gsub('^%s+', ''):gsub('%s+$', ''):sub(1, 150)
    if reason == '' then notify(user.source, 'Skriv kort, hvad du har brug for hjælp til.') return end
    local now = os.time()
    if callLast[user.id] and now - callLast[user.id] < CALL_COOLDOWN then
        notify(user.source, ('Du har lige tilkaldt staff. Vent %d sek.'):format(CALL_COOLDOWN - (now - callLast[user.id])))
        return
    end
    callLast[user.id] = now
    for i = #calls, 1, -1 do if calls[i].uid == user.id then table.remove(calls, i) end end -- én åben sag pr. spiller
    callN = callN + 1
    calls[#calls + 1] = { n = callN, uid = user.id, cid = user.cid, name = rpName(user), reason = reason, time = now }
    for _, u in pairs(vRP.users) do
        if u:isReady() and rankOf(u) > 0 then
            TriggerClientEvent('chat:addMessage', u.source, { color = { 255, 120, 60 }, multiline = true,
                args = { '🆘 Tilkald', ('ID %d %s: %s · F9 → Tilkald'):format(user.id, rpName(user), reason) } })
            notify(u.source, ('🆘 ID %d tilkalder staff. F9 → Tilkald'):format(user.id))
        end
    end
    local n = staffOnline()
    notify(user.source, n > 0 and ('Staff er tilkaldt (%d online). Bliv hvor du er.'):format(n) or 'Staff er tilkaldt, men ingen er online lige nu. Prøv også Discord.')
    log(('#%d %s tilkaldte staff: %s'):format(user.id, rpName(user), reason))
    pushCalls()
end

vRP.EXT.GUI:registerMenuBuilder('main', function(menu)
    menu:addOption('🆘 Tilkald staff', function(m)
        local reason = m.user:prompt('Hvad har du brug for hjælp til? (kort)', '')
        newCall(m.user, reason)
    end, 'Kald på en fra staff, fx ved en fejl eller et regelbrud.')
end)

local function cmd_staff(src, args)
    local user = vRP.users_by_source[src]
    if not user or not user:isReady() then return end
    async(function() newCall(user, table.concat(args, ' ')) end)
end
RegisterCommand('staff', cmd_staff, false)
RegisterCommand('tilkald', cmd_staff, false)

net('rpr_staff:call', function(user, action, n)
    if rankOf(user) <= 0 then return end
    local c, idx
    for i, x in ipairs(calls) do if x.n == tonumber(n) then c, idx = x, i end end
    if not c then TriggerClientEvent('rpr_staff:calls', user.source, callList()) return end
    local target = vRP.users[c.uid]
    local who = ('#%d %s'):format(user.id, rpName(user))
    if action == 'goto' then
        if not target then notify(user.source, 'Spilleren er ikke online.') return end
        local p = posOf(target.source)
        if p then vRP.EXT.Base.remote._teleport(user.source, p.x, p.y, p.z + 0.5) end
        if not c.claimed then c.claimed = rpName(user) end
        log(who .. ' tog ud til tilkald #' .. c.n)
    elseif action == 'claim' then
        c.claimed = rpName(user)
        if target then notify(target.source, rpName(user) .. ' fra staff tager din sag.') end
        log(who .. ' tog tilkald #' .. c.n)
    elseif action == 'close' then
        table.remove(calls, idx)
        if target then notify(target.source, 'Din sag hos staff er lukket.') end
        log(who .. ' lukkede tilkald #' .. c.n)
    else
        return
    end
    pushCalls()
end)

net('rpr_staff:open', function(user)
    local lvl, name = rankOf(user)
    if lvl <= 0 then
        if not hasUperm(user) then user:openMenu('main') return end -- ikke staff: vRP's almindelige menu
        lvl, name = 1, 'Særlige rettigheder'
    end
    TriggerClientEvent('rpr_staff:data', user.source, {
        me = { id = user.id, cid = user.cid, name = rpName(user), rank = name, level = lvl },
        actions = actionsFor(user), players = playerList(), jobs = jobList(), roles = allowed(user, 'role') and roleList() or nil,
        ranks = Config.GiveableRanks, maxMoney = Config.MaxMoney, calls = callList(), editor = editorFor(user),
        items = allowed(user, 'item') and itemList() or nil,
    })
end)

net('rpr_staff:vrpmenu', function(user, which)
    if which == 'admin' then
        if not allowed(user, 'vrpadmin') then return end
        user:openMenu('admin')
    else
        user:openMenu('main')
    end
end)

net('rpr_staff:setperm', function(user, group, action, on)
    local _, lvl = groupOf(user)
    if (lvl or 0) < 4 then return end
    if type(group) ~= 'string' or not perms[group] then return end
    if action == '*' then
        for a in pairs(perms[group]) do perms[group][a] = on == true end
    elseif type(action) == 'string' and perms[group][action] ~= nil then
        perms[group][action] = on == true
    else return end
    vRP:setSData('rpr:staff_perms', json.encode(perms))
    log(('#%d %s ændrede rettigheder for %s: %s = %s'):format(user.id, rpName(user), group, tostring(action), on and 'til' or 'fra'))
    TriggerClientEvent('rpr_staff:perms', user.source, editorFor(user))
end)

net('rpr_staff:setuperm', function(user, uid, action, on)
    local _, lvl = groupOf(user)
    if (lvl or 0) < 4 then return end
    uid = tonumber(uid)
    if not uid or uid < 1 then return end
    local target = vRP.users[uid]
    if target and rankOf(target) >= 4 then return end
    local key = tostring(uid)
    local set = uperms[key] or {}
    if action == '*' then
        set = {}
        if on == true then for _, p in ipairs(PERMS) do set[p[1]] = true end end
    else
        local ok = false
        for _, p in ipairs(PERMS) do if p[1] == action then ok = true end end
        if not ok then return end
        set[action] = (on == true) or nil
    end
    uperms[key] = next(set) and set or nil
    vRP:setSData('rpr:staff_userperms', json.encode(uperms))
    log(('#%d %s ændrede personlige rettigheder for #%d: %s = %s'):format(user.id, rpName(user), uid, tostring(action), on and 'til' or 'fra'))
    TriggerClientEvent('rpr_staff:perms', user.source, editorFor(user))
    if target then
        sendRank(target)
        notify(target.source, uperms[key] and 'Du har fået særlige rettigheder. Tryk F9.' or 'Dine særlige rettigheder er fjernet.')
    end
end)

local frozen, godOn = {}, {}
local rate = {}

net('rpr_staff:act', function(user, action, target_id, arg)
    local lvl = rankOf(user)
    if type(action) ~= 'string' or not Config.Actions[action] then return end
    if not allowed(user, action) then notify(user.source, 'Din rank må ikke det.') return end
    local now = GetGameTimer()
    if rate[user.id] and now - rate[user.id] < 400 then return end
    rate[user.id] = now

    local me = user.source
    local tid = tonumber(target_id)
    local target = tid and vRP.users[tid]
    local selfOnly = { noclip = true, waypoint = true, announce = true, car = true, god = true }
    if not selfOnly[action] then
        if not target or not target:isReady() then notify(me, 'Spilleren er ikke online.') return end
        -- man kan ikke bruge "hårde" handlinger på en med samme eller højere rank (ejeren kan alt)
        local hard = { freeze = true, kick = true, bring = true, spectate = true, rank = true, setjob = true, role = true, money = false }
        if hard[action] and target ~= user and lvl < 4 and rankOf(target) >= math.max(lvl, 1) then
            notify(me, 'Du kan ikke gøre det mod en med samme eller højere rank.') return
        end
    end
    local tname = target and ('#' .. target.id .. ' ' .. rpName(target)) or ''
    local who = ('#%d %s'):format(user.id, rpName(user))

    if action == 'goto' then
        local p = posOf(target.source)
        if p then vRP.EXT.Base.remote._teleport(me, p.x, p.y, p.z + 0.5) end
        log(who .. ' teleporterede til ' .. tname)
    elseif action == 'bring' then
        local p = posOf(me)
        if p then vRP.EXT.Base.remote._teleport(target.source, p.x + 1.0, p.y, p.z + 0.5) end
        notify(target.source, 'Du blev hentet af staff.')
        log(who .. ' hentede ' .. tname)
    elseif action == 'heal' then
        vRP.EXT.Survival.remote._varyHealth(target.source, 200)
        notify(target.source, 'Du blev helet af staff.')
        log(who .. ' helede ' .. tname)
    elseif action == 'revive' then
        if vRP.EXT.Survival.remote.isInComa(target.source) then
            vRP.EXT.Survival.remote._varyHealth(target.source, 100)
            notify(target.source, 'Du blev genoplivet af staff.')
            log(who .. ' genoplivede ' .. tname)
        else
            notify(me, 'Spilleren er ikke bevidstløs.')
        end
    elseif action == 'freeze' then
        frozen[target.id] = not frozen[target.id]
        TriggerClientEvent('rpr_staff:freeze', target.source, frozen[target.id])
        notify(me, (frozen[target.id] and 'Frøs ' or 'Tøede ') .. tname)
        log(who .. (frozen[target.id] and ' frøs ' or ' tøede ') .. tname)
    elseif action == 'spectate' then
        if target == user then return end
        TriggerClientEvent('rpr_staff:spectate', me, target.source, posOf(target.source))
        log(who .. ' så med hos ' .. tname)
    elseif action == 'kick' then
        if target == user then return end
        local reason = tostring(arg or ''):gsub('[%c<>]', ''):sub(1, 120)
        if reason == '' then reason = 'Ingen grund angivet' end
        log(who .. ' kickede ' .. tname .. ': ' .. reason)
        DropPlayer(target.source, 'Du blev kicket af staff: ' .. reason)
    elseif action == 'god' then
        godOn[user.id] = not godOn[user.id]
        TriggerClientEvent('rpr_staff:god', me, godOn[user.id] == true)
        notify(me, godOn[user.id] and 'God mode er slået til.' or 'God mode er slået fra.')
        log(who .. (godOn[user.id] and ' slog god mode til' or ' slog god mode fra'))
    elseif action == 'noclip' then
        vRP.EXT.Admin.remote._toggleNoclip(me)
    elseif action == 'waypoint' then
        vRP.EXT.Admin.remote._teleportToMarker(me)
    elseif action == 'announce' then
        local msg = tostring(arg or ''):gsub('[%c<>]', ''):sub(1, 200)
        if msg == '' then return end
        TriggerClientEvent('chat:addMessage', -1, { color = { 215, 38, 46 }, multiline = true, args = { '📢 Staff', msg } })
        for _, u in pairs(vRP.users) do notify(u.source, 'Staff: ' .. msg) end
        log(who .. ' annoncerede: ' .. msg)
    elseif action == 'setjob' then
        local job = tostring(arg or '')
        local cur = target:getGroupByType('job')
        if job == '' then
            if cur then target:removeGroup(cur) end
            notify(target.source, 'Dit job blev fjernet af staff.')
        else
            local g = vRP.EXT.Group.cfg.groups[job]
            if not (g and g._config and g._config.gtype == 'job') then notify(me, 'Det job findes ikke.') return end
            target:addGroup(job)
            notify(target.source, 'Staff gav dig jobbet ' .. (g._config.title or job) .. '.')
        end
        log(who .. ' satte job på ' .. tname .. ': ' .. (job ~= '' and job or 'intet'))
    elseif action == 'role' then
        local name, on = tostring(arg or ''):match('^([%w_%-%.]+):([01])$')
        local ok = false
        for _, r in ipairs(roleList()) do if r.id == name then ok = r end end
        if not ok then notify(me, 'Den rolle findes ikke.') return end
        if on == '1' then
            if not target:hasGroup(name) then target:addGroup(name) end
            notify(target.source, 'Staff gav dig rollen ' .. ok.title .. '.')
            notify(me, ('%s har nu rollen %s.'):format(tname, ok.title))
        else
            if target:hasGroup(name) then target:removeGroup(name) end
            notify(target.source, 'Staff fjernede din rolle ' .. ok.title .. '.')
            notify(me, ('%s har ikke længere rollen %s.'):format(tname, ok.title))
        end
        log(who .. (on == '1' and ' gav ' or ' fjernede ') .. 'rollen ' .. name .. (on == '1' and ' til ' or ' fra ') .. tname)
    elseif action == 'money' then
        local n = math.floor(tonumber(arg) or 0)
        if n <= 0 or n > Config.MaxMoney then notify(me, 'Ugyldigt beløb.') return end
        target:giveWallet(n)
        notify(target.source, ('Du fik %d kr. af staff.'):format(n))
        log(who .. (' gav %d kr. til '):format(n) .. tname)
    elseif action == 'rank' then
        if target == user or target:hasGroup('superadmin') then notify(me, 'Ejerens rank kan ikke ændres her.') return end
        local new = tostring(arg or '')
        local ok = new == ''
        for _, r in ipairs(Config.GiveableRanks) do if r == new then ok = true end end
        if not ok then return end
        for _, r in ipairs(Config.GiveableRanks) do if target:hasGroup(r) then target:removeGroup(r) end end
        if new ~= '' then target:addGroup(new) end
        sendRank(target)
        local _, rname = rankOf(target)
        notify(target.source, rname and ('Du er nu ' .. rname .. '. Tryk F9 for staff-panelet.') or 'Du er ikke længere staff.')
        log(who .. ' satte rank på ' .. tname .. ': ' .. (rname or 'ingen'))
    elseif action == 'weapon' then
        local w, a = tostring(arg or ''):match('^([%w_]+):?(%d*)$')
        w = (w or ''):upper()
        if not w:match('^WEAPON_[A-Z0-9_]+$') or #w > 40 then notify(me, 'Ugyldigt våben.') return end
        local ammo = math.max(0, math.min(1000, tonumber(a) or 250))
        if not target:tryGiveItem('wbody|' .. w, 1, false, true) then notify(me, 'Der er ikke plads i inventaret (F2).') return end
        if ammo > 0 and not target:tryGiveItem('wammo|' .. w, ammo, false, true) then ammo = 0 end
        notify(me, ('%s og %d skud lagt i F2 hos %s.'):format(w, ammo, tname))
        if target ~= user then notify(target.source, 'Staff gav dig et våben. Se F2.') end
        log(who .. (' spawnede %s (%d skud) til '):format(w, ammo) .. tname)
    elseif action == 'item' then
        local id, a = tostring(arg or ''):match('^(.-):(%d+)$')
        id = id or tostring(arg or '')
        if #id > 60 or not id:match('^[%w_|%-]+$') or not vRP.EXT.Inventory:computeItem(id) then notify(me, 'Den ting findes ikke.') return end
        local n = math.max(1, math.min(100, tonumber(a) or 1))
        if not target:tryGiveItem(id, n, false, true) then notify(me, 'Der er ikke plads i inventaret (maks. 30 kg).') return end
        notify(me, ('%dx %s lagt i F2 hos %s.'):format(n, id, tname))
        if target ~= user then notify(target.source, 'Staff gav dig noget. Se F2.') end
        log(who .. (' spawnede %dx %s til '):format(n, id) .. tname)
    elseif action == 'car' then
        local model = tostring(arg or ''):lower()
        if not model:match('^[%w_]+$') or #model > 30 then notify(me, 'Ugyldigt bilnavn.') return end
        TriggerClientEvent('rpr_staff:car', me, model)
        log(who .. ' spawnede bil: ' .. model)
    end

    -- opdatér panelet
    TriggerClientEvent('rpr_staff:players', me, playerList())
end)

local Ext = class('RprStaff', vRP.Extension)
Ext.event = {}
function Ext.event:playerSpawn(user, first_spawn) if first_spawn then sendRank(user) end end
function Ext.event:playerJoinGroup(user) sendRank(user) end
function Ext.event:playerLeaveGroup(user) sendRank(user) end
function Ext.event:playerLeave(user)
    frozen[user.id] = nil rate[user.id] = nil godOn[user.id] = nil
    local changed = false
    for i = #calls, 1, -1 do if calls[i].uid == user.id then table.remove(calls, i) changed = true end end
    if changed then pushCalls() end
end
vRP:registerExtension(Ext)

SetTimeout(2000, function() for _, u in pairs(vRP.users) do if u:isReady() then sendRank(u) end end end)
