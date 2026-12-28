Config = {}

-- vRP-grupper -> rank-niveau (højeste tæller). Grupperne står i [vrp]\vrp\cfg\groups.lua.
Config.Ranks = {
    { group = 'superadmin', level = 4, name = 'Ejer' },
    { group = 'admin',      level = 3, name = 'Admin' },
    { group = 'mod',        level = 2, name = 'Moderator' },
    { group = 'support',    level = 1, name = 'Support' },
}

-- hvilket niveau der skal til for hver handling (1 = Support, 2 = Mod, 3 = Admin, 4 = kun Ejer)
-- Ejerens ønske: alle staff-ranks kan genoplive og noclippe.
-- ('goto' er et Lua-ord, derfor står det i [' '])
Config.Actions = {
    ['goto'] = 1, bring = 1, heal = 1, revive = 1, noclip = 1,
    freeze = 2, spectate = 2, kick = 2,
    waypoint = 3, announce = 3, setjob = 3, vrpadmin = 3, role = 3,
    money = 4, rank = 4, car = 4, weapon = 4, item = 4, god = 4, -- 4 = kun ejer fra start; ejeren kan give dem i F9 → Rettigheder
}

-- ranks ejeren kan give i panelet (gruppe-navne fra Config.Ranks, ikke superadmin)
Config.GiveableRanks = { 'support', 'mod', 'admin' }

Config.MaxMoney = 10000000 -- højeste beløb ejeren kan give på én gang

return Config
