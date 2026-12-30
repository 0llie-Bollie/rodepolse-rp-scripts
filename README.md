# Røde Pølse RP – scripts

Danish-language FiveM resources for **vRP 2** (vRP-framework/vRP) with **oxmysql**, written for the Røde Pølse RP server.
Danske FiveM-scripts til vRP 2. Al tekst i spillet er på dansk.

## What's in here

| Resource | What it does |
|---|---|
| `rpr_jobs` | Wages, job menus, billing (`/regning`), service calls (`/112`, `/mekaniker`, `/taxa`), driving licence test, shared Discord log (`rpr_log`) |
| `rpr_crime` | Store robberies and drug economy |
| `rpr_radio` | Police/EMS radio with locked channels |
| `rpr_inventory` | Inventory UI (icons: SwisserDev, CC0) |
| `rpr_garage`, `rpr_dealer`, `rpr_tuning`, `rpr_motors`, `rpr_biltjek`, `rpr_engines` | Vehicles: garage, dealership, tuning, vehicle systems |
| `rpr_staff`, `rpr_admin`, `rpr_watchlist`, `rpr_blacklist` | Staff tools, admin commands, watchlist with Discord alerts |
| `rpr_chars`, `rpr_clothing`, `rpr_tattoo` | Characters, clothing, tattoos |
| `rpr_mdt`, `rpr_doors`, `rpr_estate`, `rpr_kiosk`, `rpr_interact`, … | MDT, doors, housing, shops, interaction menu and more |

Vehicle models, MLOs and clothing packs used on the server are third-party and **not** included.

## Install

1. Only the MIT folders listed under License may be used on your server. The rest needs permission.
2. Add `ensure rpr_<name>` to `server.cfg` after vRP and oxmysql.
3. Secrets go in `server.cfg`, never in the code:

```cfg
set rpr_log_webhook        "https://discord.com/api/webhooks/..."
set rpr_watchlist_webhook  "https://discord.com/api/webhooks/..."
set svend_token            "your-discord-bot-token"
set rpr_log_channel        "channel id"
```

Discord role/channel IDs for the watchlist are set in `rpr_watchlist/config.lua`.

## License

All rights reserved – see [LICENSE](LICENSE). You may read the code, but not copy or use it without permission.

Open under MIT (free to use): `rpr_dealer`, `rpr_doors`, `rpr_estate`, `rpr_garage`, `rpr_guide`, `rpr_interact`, `rpr_kiosk`, `rpr_mdt`, `rpr_motors`, `rpr_qol`, `rpr_rp`, `rpr_rpchat`, `rpr_sdphone`, `rpr_tuning`, `rpr_watchlist` – each has its own LICENSE file.

Third-party: inventory icons by SwisserDev (CC0).
