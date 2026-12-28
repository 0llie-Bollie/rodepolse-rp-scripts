-- Røde Pølse RP: tatovør. Delt mellem klient og server.
Config = {}

Config.Price = 2500        -- pris pr. tatovering
Config.RemovePrice = 1000  -- laserfjernelse
Config.Max = 40            -- højst så mange på én karakter
Config.Radius = 4.0

-- GTA's tatovørsaloner
Config.Shops = {
    vector3(322.1, 180.4, 103.6),    -- Vinewood Blvd
    vector3(-1153.6, -1425.6, 4.9),  -- Vespucci
    vector3(1322.6, -1651.9, 52.3),  -- El Burro Heights
    vector3(-3170.0, 1075.0, 20.8),  -- Chumash
    vector3(1864.6, 3747.7, 33.0),   -- Sandy Shores
    vector3(-293.7, 6200.0, 31.5),   -- Paleto Bay
}

-- GTA's tatoverings-samlinger. %s = M eller F (mand/kvinde), %03d = nummer.
-- Klienten spørger spillet om kropsdelen for hver; dem spillet ikke kender, vises ikke.
Config.Collections = {
    { 'multiplayer_overlays', 'FM_Tat_Award_%s_%03d', 0, 19 },
    { 'multiplayer_overlays', 'FM_Tat_%s_%03d', 0, 47 },
    { 'mpbeach_overlays', 'MP_Bea_%s_Back_%03d', 0, 1 },
    { 'mpbeach_overlays', 'MP_Bea_%s_Chest_%03d', 0, 1 },
    { 'mpbeach_overlays', 'MP_Bea_%s_Head_%03d', 0, 2 },
    { 'mpbeach_overlays', 'MP_Bea_%s_LArm_%03d', 0, 2 },
    { 'mpbeach_overlays', 'MP_Bea_%s_RArm_%03d', 0, 2 },
    { 'mpbeach_overlays', 'MP_Bea_%s_Neck_%03d', 0, 1 },
    { 'mpbeach_overlays', 'MP_Bea_%s_Stom_%03d', 0, 1 },
    { 'mpbusiness_overlays', 'MP_Buis_%s_Neck_%03d', 0, 3 },
    { 'mpbusiness_overlays', 'MP_Buis_%s_LArm_%03d', 0, 1 },
    { 'mpbusiness_overlays', 'MP_Buis_%s_RArm_%03d', 0, 1 },
    { 'mpbusiness_overlays', 'MP_Buis_%s_Chest_%03d', 0, 2 },
    { 'mpbusiness_overlays', 'MP_Buis_%s_Back_%03d', 0, 1 },
    { 'mpbusiness_overlays', 'MP_Buis_%s_Stomach_%03d', 0, 1 },
    { 'mphipster_overlays', 'FM_Hip_%s_Tat_%03d', 0, 48 },
    { 'mpchristmas2_overlays', 'MP_Xmas2_%s_Tat_%03d', 0, 29 },
    -- disse samlinger har M/F til sidst
    { 'mpbiker_overlays', 'MP_MP_Biker_Tat_%03d_%s', 0, 60, true },
    { 'mpgunrunning_overlays', 'MP_Gunrunning_Tattoo_%03d_%s', 0, 30, true },
    { 'mpsmuggler_overlays', 'MP_Smuggler_Tattoo_%03d_%s', 0, 32, true },
    { 'mpimportexport_overlays', 'MP_MP_ImportExport_Tat_%03d_%s', 0, 11, true },
    { 'mpstunt_overlays', 'MP_MP_Stunt_tat_%03d_%s', 0, 49, true },
}
