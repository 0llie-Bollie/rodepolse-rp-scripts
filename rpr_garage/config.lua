-- Røde Pølse RP: parkeringsgarager. Delt mellem klient og server.
-- Kun x og y bruges: klienten finder selv jordens højde, så den blå cirkel ligger på jorden.
-- Ligger en garage forkert i spillet: stå et bedre sted og skriv /nygarage navn, og /fjerngarage ved den gamle.
Config = {}

Config.Radius = 4.0        -- hvor tæt man skal være (også i bil) for "Tryk E"
Config.ForceFee = 2500     -- pris for at hente en bil, der står ude et sted (bjærgning)
Config.DrawDistance = 40.0 -- hvor langt væk cirklen kan ses
Config.Color = { 40, 130, 255, 150 }
Config.Blip = { sprite = 357, color = 3, scale = 0.55 }
Config.StoreRadius = 15.0  -- hvor tæt bilen skal holde, når man parkerer

Config.Garages = {
    -- Los Santos
    { 'Legion Square', 215.9, -809.8 },
    { 'Pink Cage Motel', 273.4, -344.0 },
    { 'San Andreas Ave', -330.7, -780.3 },
    { 'Spanish Ave', -1160.9, -741.4 },
    { 'Clinton Ave', 69.8, 12.6 },
    { 'Little Seoul', -453.7, -786.8 },
    { 'Laguna Place', 364.4, 297.8 },
    { 'Lufthavnen', -773.1, -2033.0 },
    { 'Vespucci Strand', -1185.3, -1500.6 },
    { 'Havnen · Elysian Island', 165.8, -3227.2 },
    { 'Mirror Park', 1036.0, -763.0 },
    { 'Rockford Plaza', -168.0, -180.0 },
    { 'Vanilla Unicorn', 140.0, -1278.0 },
    { 'Grove Street', 105.0, -1940.0 },
    { 'Maze Bank Arena', -255.0, -2025.0 },
    { 'Galileo Observatoriet', -411.0, 1175.0 },
    { 'Lufthavnen · Terminal', -1030.0, -2700.0 },
    { 'Rådhuset · Rockford Hills', -520.0, -260.0 },
    { 'Puerto del Sol', -760.0, -1340.0 },
    { 'Vinewood Bowl', 685.0, 575.0 },
    { 'Pillbox Hospital', 320.0, -590.0 },
    { 'Davis', 375.0, -1610.0 },
    { 'Vespucci', -1080.0, -850.0 },
    { 'Textile City', 420.0, -800.0 },
    { 'Murrieta Heights', 1140.0, -470.0 },
    { 'Havnen · Terminal', 815.0, -2980.0 },
    { 'Vinewood Blvd', 290.0, 180.0 },
    { 'Hawick', 230.0, -160.0 },
    { 'Pacific Bluffs', -2030.0, -460.0 },
    { 'Morningwood', -1440.0, -410.0 },
    { 'Del Perro', -1400.0, -570.0 },
    { 'La Mesa', 780.0, -1060.0 },
    { 'Chamberlain Hills', -150.0, -1630.0 },
    { 'Rancho', 400.0, -2000.0 },
    -- Vestkysten og bjergene
    { 'Chumash', -3150.0, 1080.0 },
    { 'Banham Canyon', -2960.0, 470.0 },
    -- Blaine County
    { 'Motor Motel · Route 68', 1137.8, 2663.5 },
    { 'Harmony', 590.0, 2745.0 },
    { "Larry's RV · Route 68", 1225.0, 2710.0 },
    { 'Sandy Shores · Liquor Ace', 884.0, 3649.7 },
    { 'Sandy Shores', 1737.0, 3718.9 },
    { 'Sandy Shores · Hospital', 1840.0, 3670.0 },
    { 'Yellow Jack', 1985.0, 3054.0 },
    { 'Senora Fwy', 2680.0, 3270.0 },
    { 'Tataviam Truckstop', 2565.0, 385.0 },
    { 'Stenbruddet', 2580.0, 2770.0 },
    { 'Grapeseed', 1695.0, 4785.0 },
    { 'Grapeseed · Tankstation', 1695.0, 4930.0 },
    -- Paleto Bay
    { 'Paleto · Procopio', 78.3, 6418.7 },
    { 'Paleto · Banken', -110.0, 6455.0 },
    { 'Paleto · Sheriff', -450.0, 6020.0 },
    { 'Paleto · Hospital', -250.0, 6330.0 },
    { 'Paleto · Tankstation', 1700.0, 6420.0 },
    { 'Paleto · Savværket', -570.0, 5340.0 },
    { 'Paleto Forest', -680.0, 5800.0 },
}
