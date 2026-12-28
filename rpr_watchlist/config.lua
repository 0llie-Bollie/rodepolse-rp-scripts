Config = {}

-- Webhook-URL til #【📋】staff-log, hvor pinget kommer, når en person joiner
-- (staff-log -> Indstillinger -> Integrationer -> Webhooks).
-- HEMMELIG: del den aldrig, og send den ikke i Discord eller til andre.
Config.Webhook = GetConvar('rpr_watchlist_webhook', '')   -- sæt i server.cfg: set rpr_watchlist_webhook "https://discord.com/api/webhooks/..."

-- ID på rollen @Staff Team (Discord: Indstillinger -> Avanceret -> Udviklertilstand,
-- højreklik på rollen -> Kopiér rolle-ID). Tom = intet ping, kun beskeden.
Config.StaffRoleId = ''   -- @Staff Team

-- Watchlist-kanal i Discord: staff skriver "ID grund" i kanalen, og serveren læser den hvert minut.
-- BotToken er HEMMELIG som en adgangskode. Del den aldrig.
Config.BotToken    = GetConvar('svend_token', '')   -- samme token som Svend, sættes i server.cfg (set svend_token "...")
Config.ChannelId   = ''   -- 【👁】watchlist
Config.PollSeconds = 60
Config.AppId       = ''   -- Svend: beskeder fra panelet tælles med
-- Ejer-kanal (kun ejeren kan se den): hele watchlisten samlet, ❌ fjerner en person. Tom = slået fra.
Config.OwnerChannelId = ''   -- ejer-watchlist

-- Spillere der holdes øje med (ud over kanalen). id kan være:
--   'discord:123456789012345678'  (bedst, kan ikke skiftes)
--   'license:abc...'  'steam:1100001...'  'fivem:123456'
-- grund vises i Discord-beskeden.
Config.Watchlist = {
    -- { id = 'discord:123456789012345678', grund = 'Mistanke om modding' },
}

-- Ping også hvis navnet indeholder en af disse (små bogstaver). Navne kan skiftes, så brug ID'er først.
Config.Names = {
    -- 'ballademager',
}
