-- Kører inde i vRP (indlæst af boot.lua). Viser kun RP-navne: aldrig konto-id, licens, telefonnummer eller rigtige navne.
local MAX_DIST = 4.0     -- meter, når serveren kan se positioner (OneSync)
local COOLDOWN = 3000    -- ms mellem tilbud pr. spiller
local ASK_TIME = 15      -- sekunder modtageren har til at svare (F5 ja / F6 nej)
local KINDS = { id = true, card = true, handshake = true, highfive = true }

local last = {}
local busy = {} -- spillere, der har et åbent spørgsmål

local function rpName(user)
    local id = user.identity
    if not id then return 'Ukendt' end
    local s = ((id.firstname or '') .. ' ' .. (id.name or '')):gsub('[~<>%^]', '')
    return s
end

local function clean(s, max)
    s = tostring(s or ''):gsub('%c', ' '):gsub('[~<>%^]', ''):gsub('%s+', ' '):gsub('^%s+', ''):gsub('%s+$', '')
    local ok, len = pcall(utf8.len, s)
    if not ok or not len then return s:gsub('[\128-\255]', ''):sub(1, max) end
    if len > max then s = s:sub(1, utf8.offset(s, max + 1) - 1) end
    return s
end

local function notify(src, msg) vRP.EXT.Base.remote._notify(src, msg) end

-- med OneSync tjekker serveren afstanden; uden OneSync tjekker modtagerens klient den
local function closeEnough(a, b)
    local pa, pb = GetPlayerPed(a), GetPlayerPed(b)
    if not pa or pa == 0 or not pb or pb == 0 then return true end
    return #(GetEntityCoords(pa) - GetEntityCoords(pb)) <= MAX_DIST
end

local labels = { card = 'et visitkort', handshake = 'et håndtryk', highfive = 'en highfive' }

RegisterNetEvent('rpr_social:offer', function(kind, target, extra)
    local src = source
    target = tonumber(target)
    if not KINDS[kind] or not target or target == src then return end
    local now = GetGameTimer()
    if last[src] and now - last[src] < COOLDOWN then return end
    last[src] = now

    local user, tuser = vRP.users_by_source[src], vRP.users_by_source[target]
    if not user or not tuser or not user:isReady() or not tuser:isReady() then return end
    if not closeEnough(src, target) then notify(src, 'Personen er for langt væk.') return end

    local name = rpName(user)

    if kind == 'id' then
        TriggerClientEvent('rpr_social:receive', target, 'id', src, { name = name })
        notify(src, ('Du viste dit ID til %s.'):format(rpName(tuser)))
        return
    end

    if busy[target] then notify(src, 'Personen er optaget lige nu.') return end
    busy[target] = true
    local company = kind == 'card' and clean(extra, 30) or nil

    async(function()
        local ok = tuser:request(('%s vil give dig %s. Tag imod?'):format(name, labels[kind]), ASK_TIME)
        busy[target] = nil
        -- tjek at begge stadig er online og tæt på
        if vRP.users_by_source[src] ~= user or vRP.users_by_source[target] ~= tuser then return end
        if not ok then notify(src, ('%s sagde nej.'):format(rpName(tuser))) return end
        if not closeEnough(src, target) then notify(src, 'I gik fra hinanden.') return end

        if kind == 'card' then
            TriggerClientEvent('rpr_social:receive', target, 'card', src, { name = name, company = company })
            notify(src, ('%s tog imod dit visitkort.'):format(rpName(tuser)))
        else
            TriggerClientEvent('rpr_social:anim', src, kind, 'a', target)
            TriggerClientEvent('rpr_social:anim', target, kind, 'b', src)
        end
    end)
end)

AddEventHandler('playerDropped', function()
    last[source] = nil
    busy[source] = nil
end)

-- ===== ID over hovedet (hold pil ned) =====
-- Klienterne får en liste: server-id (source) -> karakter-ID (hver karakter har sit eget). Kun tal, ingen navne.
-- Karakter-ID'et lægges også på spillerens state bag (rpr_cid), så HUD'en kan vise det.
local idmap = {}
local function sendIds(target) TriggerClientEvent('rpr_social:ids', target or -1, idmap) end
RegisterNetEvent('rpr_social:idsRequest', function() sendIds(source) end)
AddEventHandler('playerDropped', function()
    if idmap[source] then idmap[source] = nil sendIds() end
end)

local IdExt = class('RprSocialIds', vRP.Extension)
IdExt.event = {}
local function setCid(user)
    if not user or not user.source or not user.cid then return end
    idmap[user.source] = user.cid
    Player(user.source).state:set('rpr_cid', user.cid, true)
    sendIds()
end
function IdExt.event:characterLoad(user) setCid(user) end
function IdExt.event:playerSpawn(user, first_spawn)
    if first_spawn then setCid(user) end
end
vRP:registerExtension(IdExt)
-- hvis ressourcen genstartes med spillere online
for src, user in pairs(vRP.users_by_source) do if user.cid then idmap[src] = user.cid; Player(src).state:set('rpr_cid', user.cid, true) end end
