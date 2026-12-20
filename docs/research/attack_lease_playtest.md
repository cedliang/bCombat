# ATTACK lease: experimental playtest build

An experimental branch from the ATTACK authority research (report `docs/research/attack_authority_claude.md` on branch `codex/attack_authority_claude`). It is a playtest candidate, not a release or merge proposal. It changes combat mode, which the charter does not normally allow, and needs the maintainer's decision before any production use.

## Build

| | |
| --- | --- |
| Branch | `codex/attack_authority_claude_lease` |
| Gameplay revision | `54ef7f1363b405e0be76185099637167c98a90c5` (production code identical to `c1b45c5`, which the encounter study ran; the later commits change a comment and tests) |
| Base | `ceb886e9e97ce8be49ad704b229d7687ddd8e11e` (`origin/codex/cover_reassessment`, gameplay identical to `7094277`) |
| PBO | `bcombat_main.pbo`, SHA-256 `c82f64299908a9dd890f6362e1cab194b6b6c130e5edadbed2a8da1fdde5a4bb`, HEMTT 1.22.0 `hemtt build --no-bin`. The A/B harness mounted the same bytes |
| Requires | Arma 3 2.22 or later, CBA |

The PBO is in the research evidence archive `attack_authority_claude_evidence.zip` (SHA-256 `a8f59bf6371ed3455d618307cc44ce85313d7d22cefcd70cfe1f0f5054fd1454`) as `logs/prototype/bcombat_main.pbo`. To rebuild it, check out the revision and run `hemtt build --no-bin`. The output is `.hemttout/build/addons/bcombat_main.pbo`. Compare its SHA-256 with the value above.

## Install

1. Close the game. Back up the current `@bcombat/addons/bcombat_main.pbo` (and its `.bisign`, if any).
2. Copy the playtest `bcombat_main.pbo` into `@bcombat/addons/`. Remove any old `.bisign` for it. The build is unsigned, so servers that verify signatures will reject it.
3. Start with CBA and `@bcombat`. The RPT start line should read `bcombat v1.28`. In *Options → Addon Options → bCombat → Cover & Stance* the setting **ATTACK Lease (experimental)** should be present and on.
4. To return to the base behaviour without reinstalling, turn the setting off. To uninstall, restore the backup.

On a dedicated server or with a Headless Client, install the same PBO on every machine that runs AI, and set the setting on the server.

## What changed

When a bCombat soldier moves to cover or holds it while the engine has him in `ATTACK`, the engine's attack is ended for one frame by unit combat mode BLUE, and his previous unit combat mode returns on the next frame. The cover move goes out as an ordinary `doMove` in the same frame. While bCombat holds his `STOP`, any new `ATTACK` is ended in the same way. He keeps his target and knowledge and goes on firing, and the engine starts a new `ATTACK` by itself, typically 13–30 s later or once the hold ends. Nothing changes for player-led squads, with the setting off, or for soldiers in WHITE, GREEN or BLUE. A Move or STOP that someone else gave and the `ATTACK` had buried is left to run. Group combat mode and `enableAttack` are never written.

## What the automated runs showed

- Encounter fixture (54 sites, 300 s, damage on): holds displaced more than 3 m fell from 24 of 224 to 1 of 189. Arrival at cover when ATTACK ran during the move rose from 46 % to 71 %. No combat difference was resolved. East killed was −0.35 (−0.89 to +0.19) on the point estimate, lowest in RED squads without a waypoint.
- Benchmarks (two A/B runs, five repeats per build, plus a same-build A/A): cover moves lost to the engine's attack fell to about zero in `attack_red` and by half in `attack_red_heavy`. In the ATTACK-over-hold lanes, ATTACK fell to 0–15 % of the time, exposure fell to under 1 %, and drift from the hold fell from up to 22 m to at most 2.2 m. Against: idle share in `attack_red` rose from 0.27 to 0.31 in all five repeats, and shots in the ATTACK lanes did not rise.
- Tier 3 with a Headless Client: 83 of 84 tests passed with zero script errors, including `test_hc_locality`. The one failure was the known flaky `test_attack_cover` K2, which also fails on the base (base 2/6 passes, prototype 5/6).

## Playtest guidance

Play each scene twice, once with the setting on and once off, and note the differences. Open fights with no waypoint matter most, because there ATTACK is the only thing that makes the squad engage.

| Scene | Look for |
| --- | --- |
| AI squad, RED, no waypoint, contact at 100–200 m across scattered cover | Do soldiers reach cover and stay there under fire, instead of being pulled out by the attack? Do they still close on and kill the enemy, or does the fight stall with soldiers idle in cover? |
| AI squad on a MOVE or SAD waypoint into contact | Waypoint progress, cohesion, and whether soldiers leave cover once the threat passes |
| Your own squad (player leader): Engage, then Move and Stop mid-fight | No change expected. Player-led squads are excluded. Report any difference |
| AI squads near your squad, and Zeus | Listen for radio calls ("weapons hold", "open fire", "engage at will") at the moment a soldier dives for cover. Watch for stance or weapon flicker. Give Zeus `doMove`/`doStop` orders to an attacking AI soldier and check they are obeyed. Remote-control a soldier in a hold |
| Mission-set unit combat modes (a unit set to GREEN or YELLOW by the mission) | The unit's mode should still read as the mission set it after a fight |
| Dedicated server with HC, AI local to the HC | Same as the first scene. Check the RPT on server and HC for script errors |

Write down the scene, side, combat mode, waypoint, setting on or off, and what you saw. Mark it as a human observation. Each release is recorded in the soldier's `bcombat_owner_log` variable as `[time, "attack", "released", "", <command after the release>, "cover travel" or "hold"]`, and at debug level 70 the RPT shows `owner <unit>: attack released [] hold -> <command>`.

## Known open points

- The engine sometimes buries a `doMove` under an `ATTACK` and sometimes accepts it, and the condition is unknown. The lease's branch that yields to a buried Move has not been exercised.
- `setUnitCombatMode`'s argument locality has not been confirmed. The release runs only for local soldiers.
- Releasing over a hold uses the `CommandChanged` event and the maintenance tick. In the encounter runs an ATTACK in a hold lasted at most 4.6 s.
- A wall-edge benchmark lane with no ATTACK fell to one shot in 2 of 5 prototype runs and in none of 11 base runs. The lease's code does not run for a soldier who is not in ATTACK, so this is recorded as unexplained.
