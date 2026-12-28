Config = {}

Config.Duration   = 7000   -- ms teksten bliver over hovedet
Config.MaxLength  = 120    -- maks tegn (ikke bytes) i en besked
Config.Cooldown   = 1500   -- ms mellem beskeder pr. spiller (fælles for alle kommandoer)

-- Rækkevidde i meter pr. type
Config.Range = {
    me    = 15.0,
    ['do'] = 15.0,
    hvisk = 3.0,
    raab  = 40.0,
}

-- Farver (R, G, B)
Config.Colors = {
    me    = { 196, 120, 255 }, -- lilla
    ['do'] = { 255, 120, 196 }, -- pink
    hvisk = { 170, 200, 255 }, -- lyseblå
    raab  = { 255, 210, 90 },  -- gul
}

-- /scenetekst: korte RP-spor på et sted
Config.Scene = {
    MaxPerPlayer = 3,        -- aktive tekster pr. spiller
    MaxTotal     = 60,       -- aktive tekster på hele serveren
    ViewDistance = 8.0,      -- meter
    Lifetime     = 30 * 60,  -- sekunder (30 min)
    MaxLength    = 80,
}
