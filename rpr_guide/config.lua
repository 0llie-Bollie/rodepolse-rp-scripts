Config = {}

-- ===== /hjaelp =====
-- { kommando/tast, beskrivelse, kategori }. Tilføj nye kommandoer her, når de bliver meldt i HANDOFF.md.
Config.Help = {
    -- Generelt
    { 'F1', 'Åbn telefonen (NPWD)', 'Generelt' },
    { 'F2', 'Åbn inventaret', 'Generelt' },
    { 'F9', 'Staff-panel eller vRP-menu', 'Generelt' },
    { 'F11', 'Skift taleafstand', 'Generelt' },
    { '/service', 'Åbn tjenester. /telefon virker også', 'Generelt' },
    { 'E', 'Åbn banken ved skranken eller en hæveautomat', 'Generelt' },
    { '/hjælp', 'Denne hjælp. Skriv fx /hjælp bil for at søge', 'Generelt' },
    { '/startguide', 'Vis velkomstguiden igen', 'Generelt' },
    { '/steder', 'GPS til hospital, politi, tøj, hæveautomat, havn', 'Generelt' },
    { '/intro', 'Frivillig rundtur til tre steder i byen', 'Generelt' },
    { '/stoprute', 'Stop rundtur, fototur eller budjob', 'Generelt' },
    { '/fototur', 'Besøg udsigtspunkter og lær byen at kende', 'Generelt' },
    { '/opslag', 'Opslagstavle med RP-arrangementer', 'Generelt' },
    -- Chat og RP
    { '/me', 'Beskriv hvad din karakter gør (15 m)', 'Chat og RP' },
    { '/do', 'Beskriv hvad andre kan se (15 m)', 'Chat og RP' },
    { '/hvisk', 'Hvisk til dem lige ved siden af (3 m)', 'Chat og RP' },
    { '/råb', 'Råb, så folk længere væk hører det (40 m)', 'Chat og RP' },
    { '/ooc', 'Besked uden for rollespillet', 'Chat og RP' },
    { '/scenetekst', 'Læg et kort RP-spor på stedet (30 min)', 'Chat og RP' },
    { '/fjerntekst', 'Fjern din nærmeste scenetekst', 'Chat og RP' },
    { '/id', 'Vis dit RP-navn til den nærmeste spiller', 'Chat og RP' },
    { '/visitkort', 'Giv dit visitkort (fx /visitkort Pølsevognen)', 'Chat og RP' },
    { '/terning', 'Slå med en terning (1–6), vises i nærheden', 'Chat og RP' },
    -- Handlinger
    { 'X', 'Hænder op (tryk igen for at sænke)', 'Handlinger' },
    { 'B (til fods)', 'Peg med fingeren', 'Handlinger' },
    { 'Venstre Ctrl', 'Kryb', 'Handlinger' },
    { 'J', 'Tag hat eller hjelm af og på', 'Handlinger' },
    { 'R', 'Lad våbnet (ingen automatisk reload)', 'Handlinger' },
    { '/emote', 'Emote-menu med søgning og favoritter', 'Handlinger' },
    { '/emote stop', 'Stop din emote', 'Handlinger' },
    { 'Pil ned (hold)', 'Vis spillernes ID over hovedet (blå = taler)', 'Handlinger' },
    { '/håndtryk', 'Giv hånd til nærmeste spiller (de skal sige ja)', 'Handlinger' },
    { '/highfive', 'Highfive med nærmeste spiller (de skal sige ja)', 'Handlinger' },
    -- Tøj
    { 'E', 'Åbn tøjmenuen i en tøjbutik eller frisøren (/tøj virker også)', 'Tøj' },
    { '/tøj', 'Samme som G', 'Tøj' },
    { '/outfit', 'Gem og tag outfits på (/outfit gem fest)', 'Tøj' },
    -- Bil (Codex)
    { 'B (i bil)', 'Spænd selen', 'Bil' },
    { '/sele', 'Spænd selen', 'Bil' },
    { 'K', 'Lås eller lås din bil op', 'Bil' },
    { '/bilnøgle', 'Samme som K', 'Bil' },
    { 'Piletast ← →', 'Blinklys venstre / højre', 'Bil' },
    { 'End', 'Havariblink', 'Bil' },
    { '/bilbutik', 'GPS til Premium Deluxe i Los Santos. /bilbutik båd viser havnen', 'Bil' },
    { '/delnøgle [id]', 'Del eller fjern en bilnøgle', 'Bil' },
    { '/låsdel', 'Lås en bil med delt nøgle', 'Bil' },
    { '/værksted', 'GPS til Los Santos Customs', 'Bil' },
    { '/bådleje', 'Find bådudlejningen', 'Bil' },
    { '/lægeheli', 'GPS til lægehelikopteren', 'Bil' },
    { '/bilkatalog', 'Se alle biler og priser', 'Bil' },
    { '/minbil', 'Dine køretøjer og hvor de er', 'Bil' },
    { '/bilstatus', 'Motor, karrosseri, dæk og tank', 'Bil' },
    { '/biltjek', 'Tjek at alle bilmodeller er indlæst', 'Bil' },
    { '/hudvalg', 'Tilpas HUD’et', 'Bil' },
    { '/prøvetur', 'Prøvetur hos forhandleren', 'Bil' },
    { '/tank', 'Tank bilen op', 'Bil' },
    { '/fartpilot', 'Fartpilot til/fra', 'Bil' },
    { '/bildøre', 'Åbn døre, motorhjelm og bagklap', 'Bil' },
    { '/bakke', 'Parkeringsøvelse', 'Bil' },
    { '/trip', 'Triptæller', 'Bil' },
    { '/parkering', 'Parkeringshjælp til/fra', 'Bil' },
    -- Job
    { '/budjob', 'Start et budjob (250 kr. pr. pakke + bonus)', 'Job' },
    { 'Jobcenter', 'Vælg job (mekaniker, taxa, borger) ved jobcentret. Løn hvert 15. min. i banken', 'Job' },
    { '/regning', 'Send regning til nærmeste person (ambulance, mekaniker, taxa)', 'Job' },
    { '/112', 'Ring til politi og ambulance', 'Job' },
    { '/mekaniker', 'Ring efter en mekaniker', 'Job' },
    { '/taxa', 'Bestil en taxa', 'Job' },
    { '/dispatch', 'F7: alarmer for politi, ambulance, mekaniker og taxa. "Jeg kører" og GPS. /dispatch 2 sætter GPS', 'Job' },
    { 'U', 'Åbn radioen (kanaler, politi- og EMS-kanaler er låst)', 'Handlinger' },
    { '/bødetakst', 'Vis bødetaksterne', 'Job' },
    { 'Dagens bonus', '500 kr. i banken første gang du logger ind hver dag', 'Job' },
    { 'Hæveautomat', 'Sæt ind og hæv ved den blå markør ved automaterne ($ på kortet)', 'Job' },
    -- Kriminalitet
    { 'Røveri', 'Stå ved kassen i en butik med et våben og tryk E. Politiet får en alarm', 'Kriminalitet' },
    { 'Narko', 'Find marken, pak poserne og find en køber. Ingen steder på kortet', 'Kriminalitet' },
    { 'Hæveautomat', 'Stå ved en automat med et våben i hånden og tryk E. 3 minutter', 'Kriminalitet' },
    { 'Bankrøveri', 'Ved boksen i en Fleeca-bank: tryk E og tast pilene i rækkefølge', 'Kriminalitet' },
    { 'Hospital', 'Bliv behandlet ved skranken for 1000 kr., når ingen ambulance er på arbejde', 'Job' },
    { 'Værksted', 'Los Santos Customs: mekanikere reparerer gratis. Ellers 2500 kr., når ingen mekaniker er på arbejde', 'Job' },
    { '/taxameter', 'Taxachauffør: start og stop taxameteret', 'Job' },
    { '/skraldejob', 'Tøm skraldespande fra renovationen i Davis (180 kr. pr. spand + bonus)', 'Job' },
    { 'Fisker', 'Fisk på molerne og ved Alamo-søen (E). Sælg hos fiskehandleren ved Del Perro', 'Job' },
    { 'Kørekort', 'Teoriprøve på rådhuset for 500 kr. Svar ja med F5 og nej med F6', 'Job' },
    { '/dokumenter', 'Vis kørekort og våbentilladelse til den nærmeste', 'Job' },
    { '/tilladelse', 'Politi: /tilladelse giv våben eller /tilladelse inddrag kørekort', 'Job' },
    { '/bande', 'Se din bande. Leder: /bande optag og /bande smid. Alle: /bande forlad', 'Kriminalitet' },
    { 'Bandeområder', 'Farvede områder på kortet. Flest medlemmer i 5 min. overtager området', 'Kriminalitet' },
    { 'Kokain', 'Som hash, men længere væk, farligere og bedre betalt. Ingen steder på kortet', 'Kriminalitet' },
    { 'Sorte penge', 'Røverier og narko giver sorte penge. Vask dem et hemmeligt sted (70 %)', 'Kriminalitet' },
    { '/nyhed', 'Weazel News: send en nyhed til hele byen. /kamera og /mikrofon giver props', 'Job' },
    { 'Advokat og dommer', 'Gives af en admin. Advokater kan bruge /regning', 'Job' },
    -- N25 (Claude): runde 3
    { '/busjob', 'Kør bus mellem stoppestederne i Los Santos (220 kr. pr. stop + bonus)', 'Job' },
    { '/minejob', 'Hent sten i stenbruddet ved Davis Quartz (200 kr. pr. brud)', 'Job' },
    { '/skovjob', 'Fæld træer ved savværket i Paleto (210 kr. pr. træ)', 'Job' },
    { '/værditransport', 'Kør pengebil mellem bankerne (450 kr. pr. stop). Politiet ved besked', 'Job' },
    { 'Jobbil', 'Når du når depotet i et job, holder jobbets bil klar', 'Job' },
    { 'Jagt', 'Jagtbutik ved Paleto Forest: musket kræver våbentilladelse. Flå dine dyr med E, sælg kød og skind', 'Job' },
    { 'Skat', '25 % skat af lønnen. Kontanthjælp er skattefri', 'Job' },
    { 'Bilforhandler', 'Importbiler købes hos en bilforhandler ved salgsdisken inde i Premium Deluxe. /bilbutik viser vejen', 'Bil' },
    { 'Bugsering', 'Mekanikere henter kranvogn og autotransporter i garagen ved Los Santos Customs', 'Bil' },
    { 'Boliger', 'Lejligheder fra 600.000 kr. Gå til en bolig-markør (hus på kortet)', 'Generelt' },
    { 'Tatovør', 'Tatoveringer ved tatovør-saloner (blæk på kortet). Prøv før du køber, 2.500 kr. stykket', 'Generelt' },
    { 'Tuning', 'Kør ind hos Los Santos Customs og tryk E: motor, turbo, farver, neon. Du betaler kun det, du beholder', 'Bil' },
    { 'Showroom', 'Udvalgte importbiler står udstillet i Premium Deluxe og skifter hver 20. minut', 'Bil' },
    { '/visid', 'Vis dit ID-kort med foto til den nærmeste', 'Generelt' },
    { '/visid', 'Vis dit ID-kort (navn, alder, højde) til den nærmeste', 'Generelt' },
    { '/lod', 'Køb lod i ugens lotto (250 kr., højst 10). /lotto viser puljen. Trækning søndag kl. 20', 'Generelt' },
    { 'Home', 'Hold Home nede: scoreboard med ID\'er og hvor mange der er på job', 'Generelt' },
    { 'Butikker', 'Stå ved kassen i en butik og tryk E: læg varer i kurven og betal med kontanter eller bank', 'Generelt' },
    { 'Bevidstløs', 'G sender nødsignal til EMS. Efter 1 min. kan du give op med mellemrum og vågne på hospitalet', 'Generelt' },
    { 'AFK', 'Står du helt stille i 20 min., bliver du sendt ud', 'Generelt' },
    { '/mdt', 'Politi: MDT med opslag, efterlysninger og strafferegister (også F10)', 'Job' },
    { '/efterlys', 'Politi: /efterlys ID grund, /efterlysninger og /fjernefterlysning ID', 'Job' },
    { 'Juvelrøveri', 'Vangelico: stå ved disken med et våben. 3 minutter og stort udbytte', 'Kriminalitet' },
    { 'Bandekrig', 'Områder giver point hvert 10. min. Ugens bedste bande får en bonus søndag kl. 20', 'Kriminalitet' },
    { 'Parkering', 'Blå cirkel på jorden (P på kortet): tryk E for at hente eller parkere alle dine biler', 'Bil' },
    { '/garage', 'GPS til den nærmeste parkeringsgarage', 'Bil' },
    { '/staff', 'Tilkald staff: /staff grund, eller "Tilkald staff" i F9-menuen', 'Generelt' },
}

-- ===== velkomstguide =====
Config.Rules = {
    { 'RDM', 'Dræb ikke andre uden en god RP-grund.' },
    { 'VDM', 'Brug ikke din bil som våben.' },
    { 'Metagaming', 'Brug ikke info fra uden for spillet (Discord, streams) i RP.' },
    { 'Powergaming', 'Gør ikke urealistiske ting, og tving ikke andre uden at de kan reagere.' },
    { 'FailRP', 'Spil realistisk – ignorer fx ikke at du bliver skudt eller holdt op.' },
}

Config.FirstGoals = {
    { 'Skift tøj', 'Find en tøjbutik (bøjle på kortet) og tryk E.' },
    { 'Lær byen at kende', 'Skriv /intro for en kort rundtur, eller /steder for GPS.' },
    { 'Få en bil', 'Køb en GTA-bil i en bilbutik, eller en importbil hos bilforhandleren (/bilbutik).' },
}

-- ===== /steder =====
-- Bruger koordinater, der allerede findes i vRP og tøjmenuen.
Config.Places = {
    hospital = { label = 'Hospital (Mount Zonah)', pos = vector3(-492.1, -336.7, 34.4) },
    politi   = { label = 'Politistation (Mission Row)', pos = vector3(437.1, -996.3, 30.7) },
    raadhus  = { label = 'Rådhus (ID og navn)', pos = vector3(-546.1, -205.3, 38.2) },
    havn     = { label = 'Havn (bådgarage)', pos = vector3(-849.5, -1367.7, 1.6) },
    toej     = { label = 'Nærmeste tøjbutik', nearest = 'clothing' },
    atm      = { label = 'Nærmeste hæveautomat', nearest = 'atm' },
}

Config.ATMs = {
    vector3(89.6, 2.2, 68.3), vector3(-526.5, -1222.8, 18.5), vector3(-2072.5, -317.2, 13.3),
    vector3(-821.6, -1081.9, 11.1), vector3(1686.7, 4815.9, 42.0), vector3(-386.7, 6046.1, 31.5),
    vector3(158.6, 234.2, 106.6), vector3(147.6, -1035.8, 29.3), vector3(-1212.6, -330.8, 37.8),
    vector3(-2962.6, 482.6, 15.7), vector3(-112.2, 6469.3, 31.6), vector3(237.0, 217.8, 106.3),
}

Config.ClothingShops = {
    vector3(72.3, -1399.1, 29.4), vector3(-703.8, -152.3, 37.4), vector3(-167.9, -299.0, 39.7),
    vector3(428.7, -800.1, 29.5), vector3(-829.4, -1073.7, 11.3), vector3(-1447.8, -242.5, 49.8),
    vector3(11.6, 6514.2, 31.9), vector3(123.6, -219.4, 54.6), vector3(1696.3, 4829.3, 42.1),
    vector3(618.1, 2759.6, 42.1), vector3(1190.6, 2713.4, 38.2), vector3(-1193.4, -772.3, 17.3),
    vector3(-3172.5, 1048.1, 20.9), vector3(-1108.4, 2708.9, 19.1),
}

-- ===== /intro: frivillig rundtur. Ingen udbetaling. =====
Config.Intro = {
    { label = 'Rådhuset', text = 'Her kan du skifte navn på din figur. Gå ind i markøren.', pos = vector3(-546.1, -205.3, 38.2) },
    { label = 'Tøjbutikken', text = 'Tryk E i butikken for at skifte tøj. /outfit gemmer favoritter.', pos = vector3(-167.9, -299.0, 39.7) },
    { label = 'Hospitalet', text = 'Her ender du, hvis du kommer slemt til skade.', pos = vector3(-492.1, -336.7, 34.4) },
}
Config.ArriveRadius = 8.0

-- ===== /fototur: udsigtspunkter. Besøg gemmes kun lokalt. =====
Config.Photo = {
    { label = 'Vinewood-skiltet', text = 'Byens vartegn. Herfra kan du se hele Los Santos.', pos = vector3(711.4, 1198.0, 348.5) },
    { label = 'Del Perro Pier', text = 'Pariserhjulet og stranden. Et godt sted at mødes.', pos = vector3(-1646.5, -1112.1, 13.0) },
    { label = 'Mount Chiliad', text = 'Det højeste punkt på øen. Pas på vejen ned.', pos = vector3(501.6, 5604.3, 797.9) },
    { label = 'Galileo-observatoriet', text = 'Udsigt over byens lys om aftenen.', pos = vector3(-438.8, 1076.1, 352.4) },
    { label = 'Sandy Shores', text = 'Ørkenbyen ved Alamo-søen. Nord for byen.', pos = vector3(1961.5, 3740.5, 32.3) },
}
Config.PhotoRadius = 25.0

-- ===== /opslag: RP-arrangementer =====
-- Tilføj rigtige opslag her. Et opslag vises kun til og med sin udløbsdato (ÅÅÅÅ-MM-DD).
-- Eksempel (kopier og ret, fjern -- foran):
-- { title = 'Biltræf ved havnen', text = 'Mød op med din bedste bil. Ingen ræs.', from = 'Ollie_Bollie', expires = '2027-01-31' },
Config.Board = {
}
