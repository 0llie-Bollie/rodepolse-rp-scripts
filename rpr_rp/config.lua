-- Delt mellem klient og server. Ret tal her og genstart serveren.
Config = {}

-- N03 efterlysning: hvem må efterlyse
Config.PolicePerm = 'police.menu'

-- N16 lotteri: lod i kiosken (eller /lod overalt), trækning hver søndag kl. 20 (serverens tid)
Config.Lotto = {
    Price = 250,          -- kr. pr. lod
    MaxPerPerson = 10,    -- lodder pr. figur pr. uge
    PotShare = 0.7,       -- så stor en del af lodsalget går til vinderen
    StartPot = 25000,     -- ekstra i puljen hver uge
    DrawDay = 1,          -- os.date('*t').wday: 1 = søndag
    DrawHour = 20,
}

-- N12 våbenhandler: åben for alle. Betales med kontanter eller bank. Ingen blip, man skal kende stedet.
Config.Guns = {
    Pos = { 755.67, -3195.43, 6.07 },  -- havnen (Elysian Island), flyttet efter ejerens ønske
    AlertChance = 20,                 -- % chance for et anonymt tip til politiet
    Pay = 'full',                     -- 'full' = kontanter, ellers banken; 'wallet' = kun kontanter; eller en vRP-genstand fx 'dirty_money'
    Items = {
        { id = 'wbody|WEAPON_PISTOL',     label = 'Pistol',              price = 30000 },
        { id = 'wbody|WEAPON_SNSPISTOL',  label = 'SNS-pistol',          price = 22000 },
        { id = 'wbody|WEAPON_PISTOL50',     label = 'Desert Eagle',          price = 55000 },
        { id = 'wbody|WEAPON_ASSAULTRIFLE', label = 'AK-47',                 price = 200000 },
        { id = 'wbody|WEAPON_MICROSMG',   label = 'Micro SMG',           price = 85000 },
        { id = 'wbody|WEAPON_KNIFE',      label = 'Kniv',                price = 2500 },
        { id = 'wammo|WEAPON_PISTOL',     label = 'Pistolammo (250 stk.)', price = 25000, amount = 250 },
        { id = 'wammo|WEAPON_SNSPISTOL',  label = 'SNS-ammo (250 stk.)',  price = 20800, amount = 250 },
        { id = 'wammo|WEAPON_PISTOL50',     label = 'Desert Eagle-ammo (250 stk.)', price = 25000, amount = 250 },
        { id = 'wammo|WEAPON_ASSAULTRIFLE', label = 'AK-ammo (250 stk.)', price = 35000, amount = 250 },
        { id = 'wammo|WEAPON_MICROSMG',   label = 'SMG-ammo (250 stk.)',  price = 25000, amount = 250 },
    },
}

-- N20 jagt: skyd dyr i jagtområdet, flå dem med E, sælg i jagtbutikken (blip på kortet)
Config.Hunt = {
    Zone = { pos = { -600.0, 5450.0, 60.0 }, radius = 650.0 },   -- skovene ved Paleto
    Shop = { label = 'Jagtbutik', pos = { -679.0, 5834.0, 17.33 } }, -- Paleto Forest-hytten
    SkinTime = 6,       -- sekunder
    Cooldown = 20,      -- sekunder mellem to dyr (mod snyd)
    Meat = { id = 'rpr_vildtkod', name = 'Vildtkød', min = 1, max = 3, price = 180 },
    Hide = { id = 'rpr_skind', name = 'Dyreskind', min = 1, max = 1, price = 350 },
    License = 'rpr_vaabentilladelse', -- fra rpr_jobs (/tilladelse). Kræves for at købe geværet
    Rifle = { id = 'wbody|WEAPON_MUSKET', label = 'Jagtgevær (musket)', price = 15000 },
    Ammo = { id = 'wammo|WEAPON_MUSKET', label = 'Patroner (20 stk.)', amount = 20, price = 600 },
}

-- N32 bevidstløs-skærm. Skal passe med vRP cfg/client.lua (coma_max_duration, coma_min_duration, coma_threshold)
Config.Coma = { MaxMinutes = 10, MinMinutes = 1, Threshold = 120, SosCooldown = 60 }

-- N22 AFK: smides ud efter så mange minutter uden at bevæge sig (staff er undtaget)
Config.AfkMinutes = 20
Config.AfkExempt = { 'superadmin', 'admin', 'mod', 'support' }

-- N23 annonceringer: én besked hvert Interval-minut, på skift
Config.Announce = {
    Interval = 30,
    Messages = {
        'Husk serverreglerne: ingen RDM, VDM, metagaming eller powergaming. Bliv i din rolle.',
        'Join vores Discord: discord.gg/X5BzG29bU5 (ansøgninger, support og nyheder).',
        'Brug /hjælp for at se alle kommandoer, og /112 hvis du har brug for politi eller ambulance.',
        'Importbiler købes hos en bilforhandler inde i Premium Deluxe.',
        'Ledige job: /budjob, /skraldejob, /busjob, /minejob og /skovjob.',
    },
}

-- N24 Discord-log: rpr_jobs' rpr_log. Uden webhook skriver Svend i  set rpr_log_channel "KANAL-ID"  (server.cfg)
