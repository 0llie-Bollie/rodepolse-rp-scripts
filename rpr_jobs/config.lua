-- Røde Pølse RP: løn, budjob, regninger, 112-opkald og hospitalsregning.
-- Delt mellem klient og server. Ret tal her og genstart HELE serveren (vRP husker sine moduler).
Config = {}

-- ===== Løn =====
-- Udbetales i banken hvert Interval-minut til spillere i jobbet. Job vælges ved vRP's jobcenter.
Config.Pay = {
    TaxRate = 0.25, -- N21: 25 % skat af lønnen (ikke kontanthjælp). 0 = ingen skat
    Interval = 15, -- minutter
    Groups = {
        police    = { label = 'Politi',     amount = 600 },
        emergency = { label = 'Ambulance',  amount = 550 },
        repair    = { label = 'Mekaniker',  amount = 400 },
        taxi      = { label = 'Taxa',       amount = 350 },
        news      = { label = 'Weazel News', amount = 300 },
        lawyer    = { label = 'Advokat',    amount = 450 },
        judge     = { label = 'Dommer',     amount = 500 },
        cardealer = { label = 'Bilforhandler', amount = 400 }, -- N09
        citizen   = { label = 'Kontanthjælp', amount = 150 },
    },
}

-- ===== Budjob =====
Config.Bud = {
    Depot = { label = 'Postdepot (GoPostal)', pos = { 69.0, 127.0, 79.2 } },
    Deliveries  = 3,    -- pakker pr. tur
    PerDelivery = 250,  -- kr. pr. pakke
    Bonus       = 150,  -- kr. ekstra for hele turen
    MinSeconds  = 20,   -- mindst så mange sekunder mellem to stop (mod snyd)
    Radius      = 6.0,
    Addresses = {
        { label = 'Grove Street',    pos = { -14.2, -1441.6, 31.1 } },
        { label = 'Mirror Park',     pos = { 1259.8, -582.2, 69.0 } },
        { label = 'Vinewood Hills',  pos = { -174.6, 502.3, 137.4 } },
        { label = 'Del Perro',       pos = { -1294.9, -564.7, 30.6 } },
        { label = 'Vespucci Canals', pos = { -1042.7, -1009.8, 2.2 } },
        { label = 'La Mesa',         pos = { 843.6, -1035.1, 28.2 } },
        { label = 'Rockford Hills',  pos = { -831.1, -228.0, 37.3 } },
        { label = 'Strawberry',      pos = { 254.1, -1361.2, 29.7 } },
        { label = 'Little Seoul',    pos = { -668.5, -931.5, 21.8 } },
        { label = 'Hawick',          pos = { 339.8, -205.3, 54.2 } },
    },
}

-- ===== Skraldemand (C11) =====
Config.Skrald = {
    Name = 'Skraldejobbet',
    DoneText = 'Skrald hentet',
    Depot = { label = 'Renovationen i Davis', pos = { -321.7, -1545.8, 31.0 } },
    Deliveries  = 5,
    PerDelivery = 180,
    Bonus       = 250,
    MinSeconds  = 15,
    Radius      = 8.0,
    Addresses = {
        { label = 'Grove Street', pos = { 101.6, -1885.6, 24.0 } },
        { label = 'Forum Drive', pos = { -167.3, -1640.5, 33.1 } },
        { label = 'Strawberry Ave', pos = { 240.4, -1515.6, 29.1 } },
        { label = 'Davis Ave', pos = { 129.3, -1714.8, 29.1 } },
        { label = 'Carson Ave', pos = { 182.7, -1830.8, 28.1 } },
        { label = 'Jamestown St', pos = { 395.4, -1782.1, 29.0 } },
        { label = 'Rancho', pos = { 407.5, -1633.6, 29.3 } },
        { label = 'Little Seoul', pos = { -651.1, -1004.2, 20.9 } },
        { label = 'Mission Row', pos = { 413.1, -952.0, 29.4 } },
        { label = 'Textile City', pos = { 431.7, -768.1, 29.4 } },
    },
}

-- ===== Bus, mine og skov (N18/N19) =====
-- Samme slags rutejob som budjob og skrald: kør til depotet, så til stoppene.
Config.Bus = {
    Name = 'Busjobbet', DoneText = 'Passagerer afleveret', Command = 'busjob',
    StopText = 'Stoppested: %s', FirstText = 'Du har hentet bussen. Kør ruten.', ArriveText = 'Passagerer afleveret ved %s.',
    Depot = { label = 'Busdepotet i Downtown', pos = { 453.9, -602.4, 28.6 } },
    Deliveries = 6, PerDelivery = 220, Bonus = 450, MinSeconds = 25, Radius = 12.0,
    Addresses = {
        { label = 'Legion Square', pos = { 232.0, -862.0, 30.0 } },
        { label = 'Pillbox Hill', pos = { 307.0, -594.0, 43.3 } },
        { label = 'Mission Row', pos = { 404.0, -986.0, 29.3 } },
        { label = 'Vinewood Boulevard', pos = { 295.0, 190.0, 104.3 } },
        { label = 'Rockford Hills', pos = { -695.0, -251.0, 36.6 } },
        { label = 'Del Perro', pos = { -1338.0, -640.0, 27.0 } },
        { label = 'Vespucci Beach', pos = { -1211.0, -1306.0, 4.6 } },
        { label = 'Little Seoul', pos = { -704.0, -885.0, 23.7 } },
        { label = 'Strawberry', pos = { 195.0, -1290.0, 29.2 } },
        { label = 'Mirror Park', pos = { 1150.0, -455.0, 66.9 } },
    },
}
Config.Mine = {
    Name = 'Minejobbet', DoneText = 'Sten hentet', Command = 'minejob',
    StopText = 'Brud: %s', FirstText = 'Du har fået hakken. Hent sten ved bruddene.', ArriveText = 'Sten hentet ved %s.',
    Depot = { label = 'Davis Quartz stenbrud', pos = { 2943.0, 2746.0, 43.3 } },
    Deliveries = 5, PerDelivery = 200, Bonus = 300, MinSeconds = 20, Radius = 10.0,
    Addresses = {
        { label = 'Nordvæggen', pos = { 2977.0, 2790.0, 40.5 } },
        { label = 'Østvæggen', pos = { 3001.0, 2760.0, 43.0 } },
        { label = 'Bunden', pos = { 2955.0, 2820.0, 42.3 } },
        { label = 'Vestvæggen', pos = { 2925.0, 2800.0, 44.0 } },
        { label = 'Rampen', pos = { 2985.0, 2735.0, 44.5 } },
        { label = 'Gruset', pos = { 2935.0, 2770.0, 39.5 } },
    },
}
Config.Skov = {
    Name = 'Skovjobbet', DoneText = 'Træ fældet', Command = 'skovjob',
    StopText = 'Træ: %s', FirstText = 'Du har fået motorsaven. Fæld træerne.', ArriveText = 'Træ fældet ved %s.',
    Depot = { label = 'Savværket i Paleto', pos = { -552.0, 5348.0, 74.7 } },
    Deliveries = 5, PerDelivery = 210, Bonus = 320, MinSeconds = 20, Radius = 12.0,
    Addresses = {
        { label = 'Skovvejen', pos = { -600.0, 5280.0, 70.5 } },
        { label = 'Bakken', pos = { -640.0, 5330.0, 58.0 } },
        { label = 'Lysningen', pos = { -516.0, 5400.0, 73.0 } },
        { label = 'Skrænten', pos = { -680.0, 5240.0, 85.0 } },
        { label = 'Bækken', pos = { -490.0, 5250.0, 82.0 } },
        { label = 'Hugsten', pos = { -560.0, 5450.0, 64.0 } },
    },
}

-- ===== Værditransport (N14) =====
Config.Vaerdi = {
    Name = 'Værditransport', DoneText = 'Penge afleveret', Command = 'værditransport',
    StopText = 'Afhentning: %s', FirstText = 'Du har hentet pengebilen. Hent kasserne ved bankerne.', ArriveText = 'Pengekasse hentet ved %s.',
    Depot = { label = 'Gruppe 6-depotet', pos = { -4.6, -656.5, 33.45 } },
    Deliveries = 4, PerDelivery = 450, Bonus = 800, MinSeconds = 30, Radius = 10.0,
    AlertPolice = true, -- politiet får besked, når en tur starter
    Addresses = {
        { label = 'Fleeca Legion Square', pos = { 149.5, -1040.0, 29.37 } },
        { label = 'Fleeca Hawick', pos = { 313.8, -278.5, 54.17 } },
        { label = 'Fleeca Rockford', pos = { -351.0, -49.5, 49.04 } },
        { label = 'Fleeca Del Perro', pos = { -1212.6, -330.5, 37.79 } },
        { label = 'Fleeca Great Ocean', pos = { -2962.4, 482.9, 15.70 } },
        { label = 'Pacific Standard', pos = { 235.0, 216.8, 106.29 } },
    },
}

-- ===== Fisker (C12) =====
-- Stå på et fiskested og tryk E. Sælg fisken hos fiskehandleren.
Config.Fish = {
    Time = 12, -- sekunder pr. kast
    Radius = 12.0,
    Spots = {
        { label = 'Del Perro-molen', pos = { -1850.0, -1250.0, 8.6 } },
        { label = 'Paleto-molen', pos = { -275.0, 6635.0, 7.4 } },
        { label = 'Alamo-søen', pos = { 1300.0, 4220.0, 33.9 } },
    },
    Seller = { label = 'Fiskehandler', pos = { -1816.5, -1193.6, 14.3 } },
    -- vRP-genstand -> navn, chance (vægt), pris pr. stk.
    Catch = {
        { id = 'rpr_sild',  name = 'Sild',  weight = 50, price = 40 },
        { id = 'rpr_torsk', name = 'Torsk', weight = 30, price = 80 },
        { id = 'rpr_laks',  name = 'Laks',  weight = 15, price = 150 },
        { id = 'rpr_aal',   name = 'Ål',    weight = 5,  price = 300 },
    },
    NothingChance = 20, -- % chance for ingenting
}

-- ===== Kørekort og våbentilladelse (C18 og C19) =====
Config.License = {
    Office = { label = 'Rådhuset: kørekort', pos = { -544.9, -204.2, 38.2 } },
    Price = 500,
    Questions = { -- { spørgsmål, rigtigt svar } (ja = F5, nej = F6)
        { 'Må man køre over for rødt, hvis der ikke kommer nogen?', false },
        { 'Skal alle i bilen have sele på?', true },
        { 'Må man køre 80 km/t i byen?', false },
        { 'Skal man holde tilbage for fodgængere i et fodgængerfelt?', true },
        { 'Må man tale i håndholdt mobil under kørsel?', false },
        { 'Skal man stoppe, når politiet blinker og bruger sirene bag dig?', true },
        { 'Må man parkere på fortovet?', false },
    },
    Ask = 5,   -- antal spørgsmål pr. prøve
    Pass = 4,  -- rigtige svar for at bestå
    Retry = 5 * 60, -- sekunder før man må prøve igen efter dumpning
}

-- ===== Regninger (/regning id beløb tekst) =====
-- Kun disse jobs kan sende regninger. Politiets bøder ligger i vRP's politimenu.
Config.Invoice = {
    Groups   = { emergency = true, repair = true, taxi = true, lawyer = true },
    Max      = 50000,
    Distance = 5.0,
    AskTime  = 30, -- sekunder til at svare (F5 ja / F6 nej)
}

-- ===== Opkald =====
Config.Calls = {
    Cooldown = 60, -- sekunder mellem opkald pr. spiller
    -- kommando -> vRP-telefonens tjenester
    Commands = {
        ['112']       = { services = { 'police', 'emergency' }, label = '112' },
        ['mekaniker'] = { services = { 'repair' }, label = 'Mekaniker' },
        ['taxa']      = { services = { 'taxi' }, label = 'Taxa' },
    },
}

-- ===== Hospitalsregning =====
-- Trækkes fra banken, når man vågner på hospitalet efter at være død. 0 = slået fra.
Config.HospitalBill = 750

-- ===== Daglig bonus (C17) =====
-- Første gang en figur spawner på en ny dag, får den dette beløb i banken. 0 = slået fra.
Config.DailyBonus = 500

-- ===== Dispatch (C04) =====
-- /dispatch viser de seneste alarmer for dit job. /dispatch 3 sætter GPS på alarm nr. 3.
Config.Dispatch = {
    Keep = 10, -- antal alarmer der gemmes pr. tjeneste
    -- vRP-tjeneste -> job-gruppe, der kan se den
    Services = { police = 'police', emergency = 'emergency', repair = 'repair', taxi = 'taxi' },
}

-- ===== Hospitalets selvbetjening (C07) =====
-- NPC i hospitalet heler dig for et beløb. Kun når ingen ambulancefolk er i drift.
-- Passer stedet ikke, så stil dig rigtigt og skriv /kassepos, og ret tallet.
Config.Hospital = {
    label = 'Hospitalets skranke',
    pos = { -495.5, -336.5, 34.5 }, heading = 85.0,
    price = 1000,
    time = 8, -- sekunder
}

-- ===== Værksted (C08 og C09) =====
-- Mekanikere reparerer gratis her uden reparationssæt. Er ingen mekanikere i drift,
-- kan alle få repareret bilen her for NpcPrice.
Config.Workshop = {
    label = 'Værksted (Los Santos Customs)',
    pos = { -337.0, -136.0, 39.0 }, -- samme sted som Codex' tuning (X09/X23)
    radius = 10.0,
    mechTime = 10, -- sekunder for mekaniker
    npcTime = 20,
    npcPrice = 2500,
}

-- ===== Taxameter (C10) =====
Config.Taxi = {
    start = 50,    -- kr. i startgebyr
    perKm = 15,    -- kr. pr. km
}

-- ===== Nyheder (C24) =====
-- /nyhed tekst: kun Weazel News. Vises for alle spillere.
Config.News = { Cooldown = 60, MaxLength = 150 }

-- ===== Bødetakst (C05) =====
-- Vises med /boedetakst. Politiet giver bøden med vRP's politimenu (F9 -> Politi -> Bøde).
Config.Fines = {
    { 'Fart over grænsen (op til 30 km/t)', 1500 },
    { 'Fart over grænsen (over 30 km/t)', 4000 },
    { 'Kørsel over for rødt', 2000 },
    { 'Kørsel uden sele', 1000 },
    { 'Ulovlig parkering', 750 },
    { 'Uforsvarlig kørsel', 5000 },
    { 'Kørsel uden kørekort', 6000 },
    { 'Flugt fra politiet', 10000 },
    { 'Chikane / trusler', 3000 },
    { 'Vold', 8000 },
    { 'Tyveri', 5000 },
    { 'Butiksrøveri', 15000 },
    { 'Besiddelse af narko', 4000 },
    { 'Salg af narko', 12000 },
    { 'Ulovligt våben', 10000 },
    { 'Skud i offentligt område', 12000 },
}

return Config
