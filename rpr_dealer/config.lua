local Config = {}

-- Navnet på rpr_motors' import-garage (skal være præcis det samme som i rpr_motors/extension.lua)
Config.ImportGarage = 'Import • Bilhandel og garage'

-- Rettighed som jobbet "cardealer" (Bilforhandler) giver i vRP cfg/groups.lua
Config.Perm = 'dealer.sell'

-- Bilforhandleren får denne andel af prisen som provision (0.05 = 5 %)
Config.Commission = 0.05

-- Kunden skal stå inden for så mange meter af forhandleren
Config.MaxDistance = 10.0

-- Salgsdisken inde i Premium Deluxe (ved skrivebordene). Bilerne hentes ved garagen udenfor.
Config.Showroom = { -33.78, -1102.02, 26.42 }

-- Prøvekørsel fra kataloget: sekunder, ventetid mellem to prøveture, og hvor bilen holder (x, y, z, retning)
Config.TestTime = 60
Config.TestCooldown = 90
Config.TestSpot = { -56.79, -1109.85, 26.43, 71.5 }

-- Sekunder kunden har til at svare på tilbuddet
Config.OfferTime = 30

return Config
