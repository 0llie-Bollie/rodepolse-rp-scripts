Config = {}

Config.Key = 'U'          -- åbner radioen (spillerne kan selv ændre den under Indstillinger → Taster → FiveM)
Config.MaxChannel = 500   -- kanal 1 til 500
-- Man taler i radioen ved at holde venstre Alt nede (pma-voice: voice_defaultRadio).

-- Låste kanaler: kun dem med en af rettighederne kan komme ind. Ejeren (superadmin) kommer altid ind.
-- Rettighederne findes i vRP's cfg/groups.lua ("police" og "emergency").
Config.Locked = {
    [1]  = { label = 'Politi 1',        perms = { 'police.menu' } },
    [2]  = { label = 'Politi 2',        perms = { 'police.menu' } },
    [3]  = { label = 'Politi 3',        perms = { 'police.menu' } },
    [4]  = { label = 'Politi 4',        perms = { 'police.menu' } },
    [5]  = { label = 'Politi 5',        perms = { 'police.menu' } },
    [6]  = { label = 'EMS 1',           perms = { 'emergency.service' } },
    [7]  = { label = 'EMS 2',           perms = { 'emergency.service' } },
    [8]  = { label = 'EMS 3',           perms = { 'emergency.service' } },
    [9]  = { label = 'Politi + EMS',    perms = { 'police.menu', 'emergency.service' } },
    [10] = { label = 'Politi + EMS 2',  perms = { 'police.menu', 'emergency.service' } },
}

return Config
