Config = {}

Config.MaxWeight     = 30    -- kg, samme for alle (vRP's styrke-træning ændrer det ikke længere)
Config.InventoryKey  = 'F2'  -- kan ændres af hver spiller i FiveM: Indstillinger -> Tastebindinger -> FiveM
Config.GroundMax     = 30    -- kg pr. bunke på jorden
Config.GroundMinutes = 15    -- bunker forsvinder efter så mange minutter
Config.Hotbar        = true  -- tast 1-5 bruger tingen i plads 1-5 (øverste række)
Config.GloveMax      = 5     -- kg i handskerummet (F2 mens du sidder i en bil)
-- bagagerummet bruger vRP's vægt pr. bil (vrp\cfg\garages.lua: vehicle_chest_weights / default_vehicle_chest_weight)

-- F1 = telefonen (sd-phone, resources\sd-phone\configs\phone.lua -> Keybind)

-- ===== lagerskabe (som ox_inventory's stashes) =====
-- Ejeren laver dem i spillet, hvor han står: /lavlager <id> <gruppe> [kg] [navn ...]   og fjerner med /fjernlager <id>
-- gruppe = vRP-gruppe (fx police, ems, ballas, families, vagos) eller en rettighed med punktum (fx police.menu).
-- Ejeren (superadmin) kan altid åbne alle lagre. Indholdet gemmes som vRP-kiste "rpr_stash:<id>".
Config.StashDefaultMax = 300 -- kg, hvis man ikke skriver et tal
Config.StashDistance   = 2.0 -- meter: så tæt skal man stå for at F2 åbner lageret

-- ===== serienumre på våben =====
-- Hvert våben (wbody|WEAPON_X) får sit eget nummer (wbody|WEAPON_X|RP123456) og sin egen plads.
-- Politiet kan slå et nummer op med /serienr RP123456.
Config.SerialPrefix = 'RP'
Config.SerialPerm   = 'police.menu'

-- ===== crafting (arbejdsborde) =====
-- Ejeren sætter et bord, hvor han står: /lavcrafting <id> [gruppe]   og fjerner med /fjerncrafting <id>
-- Uden gruppe kan alle bruge bordet. Opskrifterne herunder kan ændres frit (id'er fra vRP's items).
Config.Recipes = {
    { item = 'medkit',     amount = 1, time = 6,  ingredients = { pills = 3 } },
    { item = 'gold_ingot', amount = 1, time = 10, ingredients = { gold_processed = 10, gold_catalyst = 1 } },
}
Config.CraftMaxAtOnce = 10

-- billeder pr. genstand: filnavn i html/img/ (uden .webp). Der slås op på hele id'et, så anden del (fx "water"
-- i "edible|water") og så første del. Ukendte ting får første bogstav.
-- Våben (wbody|WEAPON_X) finder selv img/weapon_x.webp, og ammunition (wammo|WEAPON_X) vælger efter våbentype.
-- Ikonerne er SwisserDev fivem-inventory-icons (CC0, se html/img/LICENSE.txt). Nye kan lægges i html/img/ som .webp.
Config.Icons = {
    dirty_money = 'moneybag', money = 'cash_stack', money_binder = 'duffel_bag',
    rpr_hamp = 'weed_bud', rpr_pose = 'empty_weed_bag', rpr_kokablade = 'cocaineleaf', rpr_kokain = 'cokebaggy',
    rpr_sild = 'cooked_fish', rpr_torsk = 'cooked_fish', rpr_laks = 'cooked_fish', rpr_aal = 'cooked_fish',
    rpr_koerekort = 'driver_license', rpr_vaabentilladelse = 'weaponlicense',
    water = 'water_bottle', milk = 'milk_carton', coffee = 'coffee', tea = 'tea_cup', icetea = 'juice_carton', orangejuice = 'juice_carton',
    gocagola = 'kurkakola', redgull = 'energy_drink', lemonlimonad = 'soda_bottle', vodka = 'vodka', bread = 'bread', donut = 'donut',
    tacos = 'taco', sandwich = 'sandwich', kebab = 'burrito', pdonut = 'donut', catfish = 'cooked_fish', bass = 'cooked_fish',
    gold_ore = 'gold_ore', gold_processed = 'gold_coin', gold_ingot = 'goldbar', gold_catalyst = 'acetone',
    medkit = 'medkit', pills = 'painkillers', repairkit = 'repairkit', dirty_hookah = 'cigarette_pack',
    whisky = 'whiskey', beer = 'beer', burger = 'burger', phone = 'phone', key = 'vehicle_key', wine = 'wine', hotdog = 'hotdog',
    pizza = 'pizza_slice', bandage = 'bandage', armor = 'armor', lockpick = 'lockpick', handcuffs = 'handcuffs', radio = 'radio',
}

return Config
