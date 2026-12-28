-- Røde Pølse RP: blacklist. Revolvere og SMG'er er IKKE med her: de er tilladt.
Config = {}

-- våben der fjernes fra alle (tunge våben, sprængstoffer, maskingeværer, tung snigskytte)
Config.Weapons = {
    'WEAPON_RPG', 'WEAPON_HOMINGLAUNCHER', 'WEAPON_COMPACTLAUNCHER', 'WEAPON_GRENADELAUNCHER', 'WEAPON_GRENADELAUNCHER_SMOKE',
    'WEAPON_EMPLAUNCHER', 'WEAPON_FIREWORK', 'WEAPON_MINIGUN', 'WEAPON_RAILGUN', 'WEAPON_RAILGUNXM3',
    'WEAPON_RAYPISTOL', 'WEAPON_RAYCARBINE', 'WEAPON_RAYMINIGUN',
    'WEAPON_MG', 'WEAPON_COMBATMG', 'WEAPON_COMBATMG_MK2',
    'WEAPON_HEAVYSNIPER', 'WEAPON_HEAVYSNIPER_MK2',
    'WEAPON_GRENADE', 'WEAPON_STICKYBOMB', 'WEAPON_PROXMINE', 'WEAPON_PIPEBOMB', 'WEAPON_MOLOTOV',
}

-- køretøjer der ikke må findes: biler med våben, biler der kan flyve, kampvogne og fly/helikoptere med våben
Config.Vehicles = {
    -- flyvende biler og motorcykler
    'oppressor', 'oppressor2', 'deluxo', 'scramjet', 'vigilante', 'toreador', 'stromberg', 'thruster',
    -- biler med våben
    'ruiner2', 'tampa3', 'dune3', 'insurgent', 'insurgent3', 'technical', 'technical2', 'technical3', 'limo2',
    'nightshark', 'menacer', 'caracara', 'barrage', 'halftrack', 'apc', 'zr380', 'zr3802', 'zr3803',
    'brutus', 'brutus2', 'brutus3', 'scarab', 'scarab2', 'scarab3', 'dominator4', 'dominator5', 'dominator6',
    'impaler2', 'impaler3', 'impaler4', 'imperator', 'imperator2', 'imperator3', 'issi4', 'issi5', 'issi6',
    'slamvan4', 'slamvan5', 'slamvan6', 'monster3', 'monster4', 'monster5', 'cerberus', 'cerberus2', 'cerberus3',
    'bruiser', 'bruiser2', 'bruiser3', 'deathbike', 'deathbike2', 'deathbike3', 'jb7002', 'mule4', 'pounder2', 'speedo4',
    'boxville5', 'trailerlarge', 'chernobog', 'khanjali', 'rhino', 'minitank',
    -- fly og helikoptere med våben
    'hydra', 'lazer', 'strikeforce', 'raiju', 'mogul', 'rogue', 'starling', 'pyro', 'molotok', 'nokota', 'tula',
    'bombushka', 'volatol', 'seabreeze', 'avenger', 'avenger2', 'streamer216',
    'savage', 'hunter', 'akula', 'buzzard', 'annihilator2', 'valkyrie', 'valkyrie2', 'conada2',
}
