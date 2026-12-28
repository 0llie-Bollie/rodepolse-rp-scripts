Config = {}

-- banderne: vRP-gruppe -> navn og lederens gruppe (fra vrp/cfg/groups.lua)
-- Bandetøjet ligger som fanen "Bande" i tøjmenuen (/tøj eller E i en tøjbutik). Kun medlemmer ser fanen.
-- Lederen tager tøjet på og trykker "Gem det, jeg har på, som bandetøj" i fanen. Mænd og kvinder gemmes hver for sig.
Config.Gangs = {
    ballas   = { label = 'Ballas',   leader = 'ballas_leder' },
    vagos    = { label = 'Vagos',    leader = 'vagos_leder' },
    families = { label = 'Families', leader = 'families_leder' },
}

-- hvilke dele af tøjet der er "bandetøj" (ansigt, hår og krop røres ikke)
-- drawable: 1 maske, 3 arme, 4 bukser, 5 taske, 6 sko, 7 tilbehør, 8 undertrøje, 9 vest, 10 mærker, 11 trøje
-- prop: 0 hat, 1 briller, 6 ur, 7 armbånd
Config.Parts = { 'drawable:1', 'drawable:3', 'drawable:4', 'drawable:5', 'drawable:6', 'drawable:7', 'drawable:8',
    'drawable:9', 'drawable:10', 'drawable:11', 'prop:0', 'prop:1', 'prop:6', 'prop:7' }

return Config
