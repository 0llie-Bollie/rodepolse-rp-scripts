-- Røde Pølse RP (rpr_estate): kører inde i vRP (loadScript).
-- Skærme til boliger og firmaer. Knapperne kører vRP's EGNE menuvalg (samme betaling, samme tjek),
-- så skærmen ændrer intet ved reglerne. vRP's menu er stadig åben bagved som reserve.
local lang = vRP.lang
local open = {} -- user.id -> { kind = 'home'|'business', menu = menu, name = homeName }

local ACTIONS = {
    home = {
        buy = function() return lang.home.buy.title() end,
        sell = function() return lang.home.sell.title() end,
        intercom = function() return lang.home.intercom.title() end,
    },
    business = {
        capital = function() return lang.business.addcapital.title() end,
        launder = function() return lang.business.launder.title() end,
        open = function() return lang.business.open.title() end,
        directory = function() return lang.business.directory.title() end,
    },
}

local function valid(user, o)
    if not o or o.menu.closed then return false end
    return user.menu_stack and user.menu_stack[o.menu.stack_index] == o.menu
end

local function homeData(user, name)
    local cfg = vRP.EXT.Home.cfg.homes[name]
    if not cfg then return nil end
    local a = user.address
    return {
        kind = 'home', name = name, buy = cfg.buy_price, sell = cfg.sell_price, max = cfg.max,
        mine = a and a.home == name and a.number or nil,
        other = a and a.home ~= name and (a.home .. ' nr. ' .. a.number) or nil,
        wallet = user:getWallet(),
    }
end

local function businessData(user)
    local B = vRP.EXT.Business
    local b = B:getBusiness(user.cid)
    local d = { kind = 'business', min = B.cfg.minimum_capital, wallet = user:getWallet(), dirty = user:getItemAmount('dirty_money') }
    if b then
        d.biz = { name = b.name, capital = b.capital, laundered = b.laundered }
        d.left = math.max(0, math.min(b.capital - b.laundered, d.dirty))
    end
    return d
end

local function send(user, show)
    local o = open[user.id]
    if not valid(user, o) then open[user.id] = nil TriggerClientEvent('rpr_estate:close', user.source) return end
    local d = o.kind == 'home' and homeData(user, o.name) or businessData(user)
    if not d then return end
    d.show = show
    TriggerClientEvent('rpr_estate:data', user.source, d)
end

local function attach(menu, kind)
    local user = menu.user
    open[user.id] = { kind = kind, menu = menu, name = menu.data and menu.data.name }
    menu:listen('remove', function()
        if open[user.id] and open[user.id].menu == menu then
            open[user.id] = nil
            TriggerClientEvent('rpr_estate:close', user.source)
        end
    end)
    menu:addOption('🖥️ Åbn skærmen', function(m) send(m.user, true) end, 'Vis boligen/firmaet på en skærm.', nil, 1)
    SetTimeout(0, function() async(function() send(user, true) end) end)
end

-- køres efter vRP's egne byggere (vRP er indlæst først), så vRP's valg findes allerede i menuen
vRP.EXT.GUI:registerMenuBuilder('home', function(menu) attach(menu, 'home') end)
vRP.EXT.GUI:registerMenuBuilder('commerce_chamber', function(menu) attach(menu, 'business') end)

local last = {}
RegisterNetEvent('rpr_estate:act', function(action)
    local src = source
    local user = vRP.users_by_source[src]
    if not user or not user:isReady() then return end
    local now = GetGameTimer()
    if last[src] and now - last[src] < 800 then return end
    last[src] = now
    local o = open[user.id]
    if not valid(user, o) then return end
    action = tostring(action)
    async(function()
        -- "Gå ind": direkte til ens egen bolig (vRP's accessHome)
        if o.kind == 'home' and action == 'enter' then
            local a = user.address
            if a and a.home == o.name then
                TriggerClientEvent('rpr_estate:close', src)
                if not user:accessHome(a.home, a.number) then vRP.EXT.Base.remote._notify(src, lang.home.intercom.not_available()) end
            end
            return
        end
        local titleOf = ACTIONS[o.kind] and ACTIONS[o.kind][action]
        if not titleOf then return end
        local title = titleOf()
        for _, opt in ipairs(o.menu.options) do
            if opt[1] == title and opt[2] then
                opt[2](o.menu, opt[4])
                break
            end
        end
        if valid(user, open[user.id]) then send(user, false) end
    end)
end)

AddEventHandler('playerDropped', function() last[source] = nil end)
local Ext = class('RprEstate', vRP.Extension)
Ext.event = {}
function Ext.event:playerLeave(user) open[user.id] = nil end
vRP:registerExtension(Ext)
