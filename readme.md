# bCombat v1.26

**bCombat** is an infantry AI enhancement mod for **Arma 3 (2.22+)** supporting Singleplayer, Hosted Multiplayer, Dedicated Server, Headless Clients (HC), Zeus, and Join-in-Progress (JIP). It requires **CBA_A3**.

In [v1.26](changelog.txt), soldiers compare smoke with taking cover, confirm contacts from personal sightings and rejoin the squad’s route after taking cover. Direct Cover Hops are now on by default.

---

## Highlights & Features

bCombat features an event-driven AI morale, suppression, and tactical decision system layered cleanly over Arma 3's native infantry AI:

### Core Features
- **Two-channel morale: suppression and alertness**: incoming fire (close bullets, hits, explosions within 30 m) suppresses a soldier, which lowers his aim and spotting and drives crouch/prone posture and cover reactions. Perception (spotting an enemy, a dead squadmate, heard gunfire, a distant explosion) only alerts him: he crouches for a while, but his aim is unaffected. Gunfire he can hear, the enemy's (in full) or his own side's and his own (at half), keeps him alert for as long as a fight goes on, whether or not it is aimed at him. Leaders use the larger of the background and leader gains once per report. Friendly shots convey no enemy location. A precise enemy fix within 150 m and less than 10 seconds old keeps effective alertness at least 20. Raw alertness still decays with a 30-second half-life. Setting First Contact Alertness to zero disables the minimum.
- **Native real-time bullet suppression**: uses Arma 3's `Suppressed` event handler, which reports every round passing close to a soldier with its measured pass distance, as the only incoming-fire sensor.
- **Never pinned beside a grenade**: when an enemy hand grenade lands near a soldier (the same event, Arma 2.22), bCombat drops whatever was holding the soldier in place and stays off until it has gone off.
- **Automatic gunfire-aware stance handling**: units crouch, sprint, or go prone dynamically based on danger level, movement state, and CQB distance.
- **Event-driven task scheduler**: coordinates `Fire`, `Move to Cover`, and `Throw` tasks with priority preemption and full AI state restoration.
- **Stop to shoot only when it pays**: a soldier on the move follows the squad's speed mode, which the mission sets. On `LIMITED` it stops to shoot, on `FULL` it fires on the move, and on `NORMAL` machine gunners stop to give covering fire while riflemen stop only from cover or for a single close-range burst.

### Optional (Toggleable) Features
All options can be configured at runtime or server/mission level via **CBA Settings** (`Addon Options` / `cba_settings.sqf`):
- **Cover decisions** compare staying, continuing, pressing on and nearby spots in terrain and buildings. A sheltered approach reduces travel cost. Under loose fire from an enemy it can place, a soldier prefers cover it can fire from; under close fire, a hit or heavy suppression, the most protective cover
- Aggressive return fire and suppressive fire (`suppressFor`)
- **Experimental: Contact Cover** is off by default in **bCombat → Cover & Stance**. With **Cover Eligible Units** set to **All units**, an AI-led formation member in COMBAT may walk 3–10 m to nearby hard cover on a fresh enemy sighting, before coming under fire. The spot must protect the soldier in their current posture, offer a usable firing stance and stay near the moving formation slot. If the squad halts, a suitable hold can transfer to halt cover in place. The pilot can slow an advance, especially around low walls.
- Halt cover: when an AI-led squad halts in combat, soldiers standing in the open take cover a few metres from their formation slots, facing the enemy they know, and rejoin when the squad moves on (opt-in for the AI in a player's squad)
- Initiative in lulls: a soldier who knows where the enemy is, but has had nothing to react to for a few seconds, takes one short action: rises to fire, lays a burst on the enemy's cover, or steps a few metres along its own cover to get a line of sight
- Mutual covering / watch-six fire support for suppressed squadmates
- Specialized overwatch stop behavior for machinegunners and fireteams
- **Confirm Visible Contacts** lets a soldier react when Arma has reported a precise, fresh personal sighting and is still registering the target. A sound alone can raise alertness and prompt a search near the event.
- **Pursue Hidden Targets** allows one advance toward a recently observed point when an assigned enemy disappears. Soldiers wait for three seconds without firing before setting out. A mission Move or STOP takes precedence. As soon as a MOVE waypoint becomes active, bCombat excludes the group leader from new searches. Free formation members can still investigate or pursue within the waypoint limits. Once issued, the engine can finish the walk even after the sighting expires.
- MP-safe enhanced hearing for gunfire and hand-grenade detonations
- Threat investigation behavior for alerted units
- Dynamic frag and smoke grenade throwing with vanilla and modded throwables
- Under incoming fire, soldiers compare temporary smoke concealment with keeping their current protection, pressing on and moving to cover. A good run wins even in the open. A soldier who recently saw the shooter can use smoke without a follow-up move. A screen takes time to form and can obscure both sides. Smoke remains independent of the Cover setting.
- When an AI soldier leading others on a MOVE waypoint leaves cover, it rejoins the group route so it can follow later waypoint edits. A detached soldier keeps its personal Move. For scripted teams, a direct Move to several soldiers at exactly the active waypoint can look like the shared route. In that case bCombat favours the waypoint. Use group waypoints for a route you intend to edit.
- On long MOVE waypoints in COMBAT, free AI followers can renew their existing formation order while their AI leader is moving. This lets more of the squad advance together. The maintenance interval controls how often bCombat checks. Individual Move and Stop orders take precedence.
- **Direct Cover Hops** are on by default in **bCombat → Cover & Stance**. Soldiers can dash up to 12 m along a clear route to cover, including around a corner. They can also dash out of close fire at the start of a longer move or finish a stalled approach. Turn off `bcombat_allow_direct_hop` to use normal movement throughout.

---

## Compatibility & Notes

- **Other AI mods**: Avoid running other AI mods that override `danger.fsm` or directly conflict with `CfgAISkill`.
- **Mission control**: bCombat yields to the mission's AI locks (`disableAI` `PATH`, `MOVE`, `COVER`, `SUPPRESSION`, `FIREWEAPON`, `HEARING`, …), to `ignoreTarget`, and to skills set in Eden, by script or by Zeus, including changes made during the mission. It never changes stamina, loadouts or group orders. A soldier checks again for a new Move or Stop immediately before starting a cover walk or dash.
- **Arma 3 Campaigns**: To avoid disrupting scripted campaign pacing, disable investigation via CBA Settings:
  `bcombat_allow_investigate = false;`
- **Crowded Missions (200+ AI)**: Consider disabling enhanced hearing for lower CPU load.
  `bcombat_allow_hearing = false;`

---

## Requirements & Installation

- **Arma 3**: `2.22` or newer
- **Dependency**: `CBA_A3` (`CBA_Extended_EventHandlers`, `cba_main` / CBA Settings)

1. Remove any older `@bcombat` installation (and any obsolete `userconfig\bcombat*` `.hpp` config files).
2. Download or build `@bcombat` (containing `mod.cpp`, `bcombat.paa`, and `addons\bcombat_main.pbo`).
3. Enable both **CBA_A3** and **@bcombat** in your Arma 3 launcher or server `-mod=` / `-serverMod=` command line.
4. No `-filePatching` startup parameter is required for bCombat configuration.

---

## Configuration (CBA Settings) & Migration

bCombat registers all settings via **CBA Settings** (`CBA_fnc_addSetting`) during `PreInit` (`XEH_preInit.sqf` -> `addons/main/config.sqf`), before any unit `Init`/`InitPost` or mission script runs.

- **Two menus in Addon Options**: **bCombat** holds the feature switches you turn on or off from mission to mission (cover, return and suppressive fire, overwatch, targeting, pursuit, initiative, grenades and smoke, hearing, visible contact confirmation, the experimental options, and their player-squad versions). **bCombat Advanced** holds the tuning that works on default: distances, cooldowns, burst lengths, suppression and alertness amounts, performance limits and diagnostics. Both use the same subheadings.
- **Authoritative sync across SP, Hosted, Dedicated, HC, Clients, and JIP**:
  - All gameplay settings use `isGlobal = 1` and preserve `bcombat_*` variable names (with scalar CBA settings synchronizing into array globals such as `bcombat_grenades_distance` and `bcombat_smoke_grenades_distance`).
  - Machine-local diagnostics (`bcombat_debug_enable`, `bcombat_debug_chat`, `bcombat_debug_levels_str`, `bcombat_startup_hint`, `bcombat_dev_mode`) use `isGlobal = 0` with headless-safe defaults: Dedicated Servers and Headless Clients default to `bcombat_debug_enable = true` and `bcombat_debug_chat = false`, while SP/Host/Client default to `bcombat_debug_enable = false` and `bcombat_debug_chat = true`.
- **Precedence** (highest to lowest):
  1. CBA Settings `force` directives (`userconfig/cba_settings.sqf` on Server > Mission > Client).
  2. CBA Settings overrides (Eden Addon Options / `cba_settings.sqf`).
  3. Built-in bCombat defaults in `addons/main/config.sqf`.
- **Migrating from legacy `\@bcombat\config.sqf`**:
  - Legacy server-only `\@bcombat\config.sqf` overrides (loaded via `-filePatching`) are **no longer executed** so Server, Headless Clients, Clients, and JIP never diverge. If `\@bcombat\config.sqf` is detected with `-filePatching`, bCombat logs a migration reminder in the RPT.
  - Move overrides into `userconfig/cba_settings.sqf` (or Eden Addon Options) — see `config.sqf.example` for copy-paste examples.
- **Startup log & diagnostics**:
  - Every instance emits a startup line in the RPT with an explicit role tag (`SP`, `HOST`, `DEDICATED`, `HC`, or `CLIENT`):
    `[bcombat] role=DEDICATED version=1.26 config=CBA enable=true detector=native debugEnable=true debugChat=false debugLevels=[0] filePatching=false`
  - To monitor perception, turn on **Enable Debug Logging** and include `3` in **Debug Levels** on the machine that owns the AI. Filter its RPT for `perception`. The fire-task and danger messages show the VIEW score (above `0.5` permits direct fire). Suppression and frag messages show seconds since the soldier last saw or took fire from the contact (`-1` means no personal sighting or threat timestamp) and the engine's estimated position error in metres. At 12 seconds bCombat stops using that memory to start suppression or select a frag target. The contact message shows whether a detection counted as first contact.
  - To see why a soldier took, held or left cover, include `70` in **Debug Levels** on the machine that owns the AI and filter its RPT for `L70`. Each line is one decision: requested (by what: incoming fire, a hit, a request, a contact or a halt; and for what: "evade" for the most protective cover, "fight" for cover it can fire from, followed by the stance it can fire from there, such as "fight Up"), moving, abandoned, arrived, holding, released or retained, with the command bCombat issued and the reason (a hold ends on "threat lost", "order resumed", "leader moved off", "covered" when a squadmate's fire covers the run back to a leader who moved off, "squad moving" or "combat over" for halt cover, or a cap or new order; "waiting for cover" means the soldier waits for that fire before an exposed run back). Hearing scouts log their move to the heard position and its end the same way. With **Developer Visual Overlays** on, the soldier's overhead label shows the newest one for 20 seconds. The last ten are kept per soldier on that machine, with or without debug logging.
  - **Compatibility note**: Legacy `bDetect`, custom `HandleDamage`/`Killed` damage handlers, and custom surrender/fleeing scripts have been removed. Remove any obsolete `bdetect_*`, `bcombat_ballistics_native_handler`, `bcombat_damage_multiplier`, `bcombat_allow_friendly_capped_damage`, `bcombat_allow_fleeing`, or `bcombat_allow_surrender` overrides from `cba_settings.sqf`.

---

## HEMTT Build (Linux)

### Prerequisites
- [HEMTT](https://hemtt.dev/) (`1.22.0` or newer)
- Runtime dependency: `CBA_A3` (`CBA_Extended_EventHandlers`, `cba_main` / CBA Settings)

### Build & Inspect Commands
Run from the repository root:

```bash
hemtt check
hemtt build --no-bin
hemtt utils pbo inspect .hemttout/build/addons/bcombat_main.pbo
```

- **Build output**: `.hemttout/build/` (complete mod folder containing `mod.cpp`, `bcombat.paa`, `config.sqf.example`, docs, and `addons/bcombat_main.pbo`).
- **PBO prefix**: `x\bcombat\addons\main` (defined in `addons/main/$PBOPREFIX$` and `.hemtt/project.toml`).
- `--no-bin` skips Windows Arma 3 Tools model binarization while still rapifying `addons/main/config.cpp` into `config.bin` and compiling SQF scripts to `.sqfc`.

---

## Deployment & Smoke Test

1. Copy `.hemttout/build/addons/bcombat_main.pbo` into your server mod's `addons/` directory (for example `servermods/@bcombat/addons/`).
2. Remove any older `bcombat.pbo` from that `addons/` directory so both PBOs do not register `CfgPatches.bcombat`.
3. Restart the Arma 3 server after swapping PBOs.
4. **Smoke test**:
   - Start a mission and confirm the RPT logs `[bcombat] role=DEDICATED version=1.26 config=CBA ... detector=native debugEnable=true debugChat=false` (and `role=HC ... debugChat=false` on Headless Clients).
   - Override settings via `userconfig/cba_settings.sqf` (for example `bcombat_debug_levels_str = "0, 9";` or `force bcombat_degradation_distance = -1;`) and confirm the RPT reflects the updated values across Server and HC.
   - Use server-owned or HC-owned AI on both sides when testing suppression.

---

## Automated Testing

bCombat includes a zero-host-pollution headless Arma 3 test harness (`tools/run_tests.py`) backed by Docker (`ghcr.io/brettmayson/arma3server/arma3server:latest`) and a persistent named Docker volume, plus an AI agent testing skill at [`.agents/skills/bcombat-testing/SKILL.md`](.agents/skills/bcombat-testing/SKILL.md).

```bash
# Offline harness self-test (PBO pack/unpack round-trip via HEMTT + RPT parser tests)
python3 tools/run_tests.py self-test

# One-time interactive seeding of Arma 3 Dedicated Server + CBA_A3 into the Docker volume
python3 tools/run_tests.py seed

# Run the headless dedicated-server contract suite (add --hc to include Headless Client HC1)
python3 tools/run_tests.py
python3 tools/run_tests.py --hc --verbose

# The default sizes shards from CPU and available RAM. Use -j 1 for a single mission.
python3 tools/run_tests.py --hc -j 4
python3 tools/run_tests.py --hc -j auto

# Run a targeted subset of tests while iterating
python3 tools/run_tests.py --no-build -k phase2,cover_geometry

# Fast SQF iteration. The first call starts a warm worker and later calls reload the scripts.
python3 tools/run_tests.py --pool -k danger_queue
python3 tools/run_tests.py pool status
python3 tools/run_tests.py pool stop

# Hunt flaky tests with ten independent copies under the shared resource limits
python3 tools/run_tests.py --no-build -k lof_safety --repeat 10 --timeout 500

# Compare benchmark results against master using spare workers to split scenarios
python3 tools/run_tests.py ab --base master --head . -j auto
python3 tools/run_tests.py ab -k cover_hold --scenario squad_sustained_20s --repeat 3
```

On Linux, independent runs by the same user share CPU and RAM limits for starting servers. A server frees its startup slot at `SUITE_START`. Benchmarks balance scenarios across repeats and reuse cached Git builds. Working-tree builds are refreshed unless you specify `--no-build`.

Use `--pool -k ...` for local SQF iteration only. It restarts the mission inside a running server, reloads the current addon scripts and checks their revision markers. Changes to the mission, headers, compiled configuration or FSM cause a fresh boot. Use `pool start -j 2` to prewarm two workers and `--pool -j 2 -k ...` to use both. Stop them when finished to release RAM. Run `--hc -j auto` on fresh servers for verification.

See [`.agents/skills/bcombat-testing/SKILL.md`](.agents/skills/bcombat-testing/SKILL.md) for container mount details, flags (`-j`/`--jobs`, `-k`/`--filter`, `--no-build`, `--timeout`, `--save-log`, `--image`, `--volume`), and instructions for adding new SQF tests under `tools/test_harness/bcombat_test.VR/tests/`.

---

## Links & Media

- **Official BI Forum Thread**: http://forums.bistudio.com/showthread.php?171436-OPEN-BETA-SP-bCombat-infantry-AI-Mod
- **Videos**:
  - http://www.youtube.com/watch?v=vGKy2fEPwD8
  - http://www.youtube.com/watch?v=GZ3PC-mrGE4
  - http://www.youtube.com/watch?v=8u8bUqCppG4
  - http://www.youtube.com/user/MrFabrizioT

---

## Credits

bCombat was created by **Fabrizio_T** and is dedicated to the OFP/ARMA community and Bohemia Interactive.

This mod wouldn't have seen the light without the support of the original testers:
Mustangdelta, Lordprimate, ebarstad, TheCapulet, Mr_Centipede, Katipo66, gammadust, RAINF, gagi, Kremator, SavageCDN, stun, froggyluv, The Hebrew Hammer, bravo409, GDSN, willywonka.

Thanks as well to the talented modders who inspired this work:
TonyRanger, Kronzky, Monsada, Solus, keycat, SNKMAN, Rg7621, Protegimus, Sickboy, zGuba.

---

## Disclaimer

The modification is provided as is, without warranty of any kind. Author is not responsible for any direct, indirect, incidental or consequential damage of any kind, without limitation.
