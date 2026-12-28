Config = {}

Config.Key = 'G'            -- bruges ikke længere: butikken åbnes med E, eller /tøj
Config.OnlyAtShops = false  -- false = /tøj og /outfit virker overalt. true = kun i tøjbutikker
Config.ShopRadius = 6.0
Config.Blips = true
Config.MaxOutfits = 10      -- /outfit: maks gemte outfits pr. spiller

-- GTA's tøjbutikker
Config.Shops = {
    vector3(72.3, -1399.1, 29.4),    vector3(-703.8, -152.3, 37.4),
    vector3(-167.9, -299.0, 39.7),   vector3(428.7, -800.1, 29.5),
    vector3(-829.4, -1073.7, 11.3),  vector3(-1447.8, -242.5, 49.8),
    vector3(11.6, 6514.2, 31.9),     vector3(123.6, -219.4, 54.6),
    vector3(1696.3, 4829.3, 42.1),   vector3(618.1, 2759.6, 42.1),
    vector3(1190.6, 2713.4, 38.2),   vector3(-1193.4, -772.3, 17.3),
    vector3(-3172.5, 1048.1, 20.9),  vector3(-1108.4, 2708.9, 19.1),
}

-- Kategorier: comp = tøjdel, prop = tilbehør (kan tages af), overlay = ansigt (skæg, øjenbryn).
-- tab = fanen i menuen (toej / tilbehoer / ped), icon = ikon i ikonbaren, hair = hårfarver.
-- Rækkefølgen her er rækkefølgen i menuen. /outfit gemmer alt i listen.
Config.Categories = {
    { label = 'Hatte / hjelme',  prop = 0,     tab = 'toej',      icon = '🧢' },
    { label = 'Jakker / overdel', comp = 11,   tab = 'toej',      icon = '🧥' },
    { label = 'Undertrøjer',     comp = 8,     tab = 'toej',      icon = '👕' },
    { label = 'Arme / handsker', comp = 3,     tab = 'toej',      icon = '🧤' },
    { label = 'Bukser',          comp = 4,     tab = 'toej',      icon = '👖' },
    { label = 'Sko',             comp = 6,     tab = 'toej',      icon = '👟' },
    { label = 'Maske',           comp = 1,     tab = 'tilbehoer', icon = '🎭' },
    { label = 'Briller',         prop = 1,     tab = 'tilbehoer', icon = '🕶️' },
    { label = 'Øreringe',        prop = 2,     tab = 'tilbehoer', icon = '💎' },
    { label = 'Halskæde / slips', comp = 7,    tab = 'tilbehoer', icon = '📿' },
    { label = 'Vest',            comp = 9,     tab = 'tilbehoer', icon = '🦺' },
    { label = 'Taske',           comp = 5,     tab = 'tilbehoer', icon = '🎒' },
    { label = 'Mærker',          comp = 10,    tab = 'tilbehoer', icon = '🏷️' },
    { label = 'Ur',              prop = 6,     tab = 'tilbehoer', icon = '⌚' },
    { label = 'Armbånd',         prop = 7,     tab = 'tilbehoer', icon = '💍' },
    { label = 'Hår',             comp = 2,     tab = 'ped',       icon = '💇', hair = true },
    { label = 'Skæg',            overlay = 1,  tab = 'ped',       icon = '🧔' },
    { label = 'Øjenbryn',        overlay = 2,  tab = 'ped',       icon = '🤨' },
    { label = 'Brysthår',        overlay = 10, tab = 'ped',       icon = '🐻' },
}
-- N44 frisører: GTA's egne saloner. G åbner menuen direkte på hår, skæg og øjenbryn (fanen "ped").
Config.Barbers = {
    vector3(-814.3, -183.8, 37.6),   -- Hair on Hawick
    vector3(136.8, -1708.4, 29.3),   -- Herr Kutz, Davis
    vector3(1212.8, -472.9, 66.2),   -- Herr Kutz, Mirror Park
    vector3(-1282.6, -1116.8, 7.0),  -- Beach Combover, Vespucci
    vector3(1931.5, 3729.7, 32.8),   -- O'Sheas, Sandy Shores
    vector3(-278.1, 6228.5, 31.7),   -- Herr Kutz, Paleto Bay
    vector3(-33.6, -152.3, 57.1),    -- Bob Mulét, Hawick
}

-- N44 frisører: GTA's egne saloner. G åbner menuen direkte på hår, skæg og øjenbryn (fanen "ped").
Config.Barbers = {
    vector3(-814.3, -183.8, 37.6),   -- Hair on Hawick
    vector3(136.8, -1708.4, 29.3),   -- Herr Kutz, Davis
    vector3(1212.8, -472.9, 66.2),   -- Herr Kutz, Mirror Park
    vector3(-1282.6, -1116.8, 7.0),  -- Beach Combover, Vespucci
    vector3(1931.5, 3729.7, 32.8),   -- O'Sheas, Sandy Shores
    vector3(-278.1, 6228.5, 31.7),   -- Herr Kutz, Paleto Bay
    vector3(-33.6, -152.3, 57.1),    -- Bob Mulét, Hawick
}
