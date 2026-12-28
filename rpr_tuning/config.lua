-- Røde Pølse RP: tuning-zone (N37). Delt mellem klient og server. Priserne tjekkes på serveren.
Config = {}

Config.Radius = 8.0
Config.AtGarages = true      -- værkstedet kan også åbnes fra garagemenuen (E ved en parkeringsgarage, i bilen)
Config.GarageRadius = 10.0
Config.RepairPrice = 1500    -- kr. for at reparere bilen på værkstedet
Config.Shops = {
    vector3(-337.4, -136.9, 39.0),   -- Los Santos Customs, Burton
    vector3(731.6, -1088.8, 22.2),   -- Los Santos Customs, La Mesa
    vector3(-1155.0, -2007.0, 13.2), -- Los Santos Customs, lufthavnen
    vector3(1175.0, 2640.0, 37.8),   -- Route 68
    vector3(110.0, 6627.0, 31.8),    -- Paleto Bay
}

-- trinvise dele: GTA mod-type og pris pr. trin (trin 1, 2, 3 ...). Stock (-1) er gratis.
Config.Levels = {
    { key = 'engine',     label = 'Motor',      mod = 11, prices = { 8000, 16000, 26000, 38000 } },
    { key = 'brakes',     label = 'Bremser',    mod = 12, prices = { 5000, 10000, 16000 } },
    { key = 'gearbox',    label = 'Gearkasse',  mod = 13, prices = { 6000, 12000, 20000 } },
    { key = 'suspension', label = 'Affjedring', mod = 15, prices = { 3000, 6000, 9000, 12000 } },
    { key = 'armor',      label = 'Panser',     mod = 16, prices = { 10000, 18000, 28000, 40000, 55000 } },
}
Config.Toggles = {
    { key = 'turbo', label = 'Turbo',        mod = 18, price = 25000 },
    { key = 'xenon', label = 'Xenon-lygter', mod = 22, price = 3000 },
}
Config.PaintPrice = 2500
Config.TintPrice = 1500
Config.NeonPrice = 5000

-- farver (GTA's farvenumre)
Config.Paints = {
    { 0, 'Sort' }, { 111, 'Hvid' }, { 4, 'Sølv' }, { 27, 'Rød' }, { 35, 'Bordeaux' }, { 38, 'Orange' },
    { 89, 'Gul' }, { 53, 'Grøn' }, { 64, 'Blå' }, { 73, 'Lyseblå' }, { 145, 'Lilla' }, { 135, 'Pink' },
    { 96, 'Brun' }, { 120, 'Krom' }, { 158, 'Guld' }, { 12, 'Mat sort' },
}
Config.Tints = { { 0, 'Ingen' }, { 3, 'Let' }, { 2, 'Mørk' }, { 1, 'Helt sort' } }
Config.Neons = {
    { -1, 'Ingen' }, { 1, 'Rød', 255, 0, 0 }, { 2, 'Blå', 0, 90, 255 }, { 3, 'Grøn', 0, 255, 70 },
    { 4, 'Lilla', 160, 0, 255 }, { 5, 'Hvid', 255, 255, 255 }, { 6, 'Pink', 255, 20, 140 }, { 7, 'Gul', 255, 220, 0 },
}
