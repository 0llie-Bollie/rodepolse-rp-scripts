-- Røde Pølse RP: røverier og narko. Delt mellem klient og server (serveren læser den via vrpside.lua).
-- Positioner er {x, y, z}. Ret tal her og genstart HELE serveren (vRP husker sine moduler).
Config = {}

-- ===== Butiksrøverier =====
Config.Rob = {
    MinPolice     = 2,      -- antal betjente der skal være i tjeneste. 0 = test. Sæt fx 2 på den rigtige server.
    Duration      = 90,     -- sekunder man skal blive ved kassen
    Radius        = 12.0,   -- meter man må bevæge sig fra kassen under røveriet
    StartDistance = 2.5,    -- meter fra kassen for at starte
    StoreCooldown = 20 * 60, -- sekunder før samme butik kan røves igen
    PlayerCooldown = 10 * 60, -- sekunder før samme spiller kan røve igen
    PayMin        = 1500,   -- kr. kontant
    PayMax        = 4000,
    NeedGun       = true,   -- skal have et skydevåben i hånden
}

-- Kasseapparater. Passer en position ikke, så stil dig ved kassen og skriv /kassepos (kun admin),
-- og ret tallet her.
Config.Stores = {
    -- samme kasser som vRP's madbutikker (cfg/shops.lua)
    { label = '24/7 Innocence Blvd',     pos = { 25.75, -1345.26, 29.50 } },
    { label = 'LTD Grove Street',        pos = { -47.52, -1756.86, 29.42 } },
    { label = 'Rob\'s Liquor Vespucci',  pos = { -1223.18, -907.39, 12.33 } },
    { label = 'LTD Mirror Park',         pos = { 1163.54, -323.54, 69.21 } },
    { label = 'Rob\'s Liquor El Rancho', pos = { 1135.58, -981.78, 46.42 } },
    { label = '24/7 Clinton Ave',        pos = { 374.19, 327.51, 103.57 } },
    { label = 'LTD Little Seoul',        pos = { -707.41, -913.68, 19.22 } },
    { label = '24/7 Sandy Shores',       pos = { 1960.51, 3741.84, 32.34 } },
    { label = '24/7 Route 68',           pos = { 547.99, 2669.76, 42.16 } },
    { label = '24/7 Paleto Bay',         pos = { 1729.54, 6415.77, 35.04 } },
    -- N13 juvelrøveri: længere tid, mere udbytte og kræver flere betjente (sæt minPolice = 3 på den rigtige server)
    { label = 'Vangelico Juvelerer', pos = { -622.2, -230.8, 38.06 }, duration = 180, payMin = 12000, payMax = 22000, minPolice = 3 },
}

-- ===== Røveri af hæveautomat (C02) =====
-- Virker ved alle hæveautomater i spillet (modellerne herunder). Man brænder automaten op med en skærebrænder.
Config.Atm = {
    Models = { 'prop_atm_01', 'prop_atm_02', 'prop_atm_03', 'prop_fleeca_atm' },
    MinPolice      = 2,       -- sæt fx 2 på den rigtige server
    Duration       = 180,     -- sekunder
    Radius         = 3.0,     -- man skal blive ved automaten
    AtmCooldown    = 30 * 60, -- samme automat
    PlayerCooldown = 15 * 60,
    PayMin         = 3000,
    PayMax         = 6000,
}

-- ===== Bankrøveri, Fleeca (C03) =====
Config.Bank = {
    MinPolice   = 2,   -- sæt fx 2 på den rigtige server
    MinRobbers  = 1,   -- spillere ved boksen. Sæt 2 på den rigtige server (kræver OneSync for at tælle)
    Duration    = 240, -- sekunder efter boksen er åbnet
    Radius      = 15.0,
    Cooldown    = 60 * 60, -- samme bank
    PayMin      = 25000, -- i alt, deles mellem røverne ved boksen
    PayMax      = 40000,
    HackSteps   = 6,   -- antal pile i minispillet
    HackTime    = 10,  -- sekunder til hele koden
    FailWait    = 30,  -- sekunder før man må prøve igen efter en fejl
    Banks = {
        { label = 'Fleeca Legion Square', pos = { 147.04, -1044.94, 29.36 } },
        { label = 'Fleeca Hawick',        pos = { 311.46, -283.33, 54.16 } },
        { label = 'Fleeca Rockford',      pos = { -353.94, -54.22, 49.04 } },
        { label = 'Fleeca Great Ocean',   pos = { -2957.65, 481.82, 15.70 } },
    },
}

-- ===== Narko: pluk -> pak -> sælg =====
-- Stederne har ingen blip på kortet. Spillerne skal selv finde dem (eller høre om dem i RP).
Config.Drugs = {
    Field   = { label = 'Hampmark',    pos = { 2224.19, 5576.94, 53.85 }, radius = 15.0 },
    Process = { label = 'Pakkested',   pos = { 1443.16, 6332.49, 23.98 }, radius = 4.0 },
    Dealers = {
        { label = 'Køber i Grove Street', pos = { 340.48, -1856.77, 27.32 } },
        { label = 'Køber ved kanalerne',  pos = { -970.38, -1121.74, 2.17 } },
        { label = 'Køber i Vinewood',     pos = { -410.35, 447.74, 112.58 } },
    },
    DealerRadius = 3.0,

    PickTime     = 4,    -- sekunder pr. pluk
    PickMin      = 1,
    PickMax      = 3,    -- hampblade pr. pluk
    ProcessTime  = 6,    -- sekunder pr. pose
    LeavesPerBag = 5,    -- hampblade pr. pose
    SellTime     = 4,    -- sekunder pr. handel
    SellMax      = 5,    -- poser pr. handel
    PriceMin     = 350,  -- kr. pr. pose
    PriceMax     = 500,
    AlertChance  = 15,   -- % chance for at politiet får et tip ved salg
    Items = { leaf = 'rpr_hamp', bag = 'rpr_pose' },
    LeafName = 'hampblade', BagName = 'pose',
}

-- ===== Kokain (C22): samme gang som hash, men længere væk, mere risiko og højere pris =====
Config.Coke = {
    Field   = { label = 'Kokamark',      pos = { -1011.81, 1049.76, 164.93 }, radius = 12.0 },
    Process = { label = 'Laboratorie',   pos = { 1581.91, 2910.68, 56.93 }, radius = 4.0 },
    Dealers = {
        { label = 'Køber i Richman',   pos = { -1907.71, 292.64, 88.61 } },
        { label = 'Køber ved La Puerta', pos = { -585.19, -1606.84, 27.01 } },
    },
    DealerRadius = 3.0,
    PickTime = 6, PickMin = 1, PickMax = 2,
    ProcessTime = 10, LeavesPerBag = 6,
    SellTime = 5, SellMax = 3,
    PriceMin = 900, PriceMax = 1300,
    AlertChance = 30,
    Items = { leaf = 'rpr_kokablade', bag = 'rpr_kokain' },
    LeafName = 'kokablade', BagName = 'kokain',
}

-- ===== Bandeområder (C21) =====
-- En bande overtager et område ved at have flere medlemmer i det end andre bander i Capture sekunder i træk.
-- Ejeren gemmes på serveren og vises som farvet område på kortet for alle.
Config.Turf = {
    Capture = 5 * 60, -- sekunder
    MinMembers = 1,   -- mindst så mange fra banden i området. Sæt 2-3 på den rigtige server.
    Colors = { ballas = 27, vagos = 46, families = 2 }, -- blipfarver (lilla, gul, grøn)
    Names = { ballas = 'Ballas', vagos = 'Vagos', families = 'Families' },
    Zones = {
        { id = 'grove',    label = 'Grove Street', pos = { 100.0, -1900.0, 21.0 }, radius = 120.0, owner = 'families' },
        { id = 'davis',    label = 'Davis',        pos = { 90.0, -1590.0, 29.0 },  radius = 130.0, owner = 'ballas' },
        { id = 'rancho',   label = 'Rancho',       pos = { 400.0, -1720.0, 29.0 }, radius = 130.0, owner = 'vagos' },
        { id = 'elburro',  label = 'El Burro',     pos = { 1310.0, -1640.0, 52.0 }, radius = 120.0, owner = nil },
        { id = 'cypress',  label = 'Cypress Flats', pos = { 820.0, -2160.0, 29.0 }, radius = 120.0, owner = nil },
    },
}

-- ===== Sorte penge og hvidvask (C23) =====
-- true: røverier og narko giver vRP's genstand "Sorte penge" (dirty_money), som skal vaskes.
-- false: almindelige kontanter som før.
Config.DirtyMoney = true
Config.Launder = {
    label = 'Hvidvask', pos = { 1821.12, 3685.97, 34.28 }, -- Sandy Shores (ingen blip)
    Rate = 0.7,   -- man får 70 % rene penge
    Max  = 50000, -- pr. gang
    Time = 15,    -- sekunder
}

return Config
