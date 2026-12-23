# Firing range: what a soldier's skills do to his hits and his spotting

[Report](../../skill_hit_curve.md) · [Testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md)

A VR mission for a disposable dedicated server. Each lane holds one crouched rifleman and one enemy. 112 lanes share a wave of 30 s, and the shooters and targets are replaced between waves. Nothing here is registered in the test suite or changes the checkout's mission. The observer's measurements are logged and never reach a soldier.

## Running

From the repository root. A mission takes one server process, or two with a Headless Client.

```sh
python3 docs/research/probes/skill_hit_curve/run.py docs/research/probes/skill_hit_curve/cases/main.json --seed 1 --log tmp/shc/logs/main1.rpt
python3 -I docs/research/probes/skill_hit_curve/read.py aim tmp/shc/logs/main1.rpt
```

`run.py` packs the harness's VR mission with `server.sqf` as its `initServer` and drops two test-only parts, the settings file and the init probe. The mod therefore runs on its shipped defaults. The cells, the lanes and the seed go in as a parameter file. The log starts with a JSON header that names the arm, the build, the difficulty and a digest of everything injected.

- `--difficulty Veteran` writes the name into a temporary copy of the harness's `server.cfg`.
- `--server-fps N` sets `idleFPSLimit` in that copy. The engine holds 30 without it.
- `--ref REV` picks the bCombat build of a `bcombat` case, by default `67a037c`.
- `--dry` prints the number of cells, lanes and waves and stops.

## Cases

| File | What it varies | Minutes |
| --- | --- | ---: |
| `main.json` | `aimingAccuracy` at four ranges, behind a wall to the thigh, `aimingShake`, `aimingSpeed`, and lying down. No mods | 5 |
| `chest_wall.json` | `aimingAccuracy` at a target behind a wall to the chest | 3 |
| `client.json` | Shooters on a Headless Client beside shooters on the server | 2 |
| `loaded.json` | CBA and bCombat loaded. West shooters are bCombat soldiers, resistance shooters are excluded through `bcombat_allowed_sides` | 2 |
| `veteran.json` | The aim row for `--difficulty Veteran` | 2 |
| `arma_suppression.json` | The engine's own suppression held at a value every frame with `setSuppression` | 5 |
| `spot.json`, `reach.json` | Time to know of a standing man, and the exact reach in steps of 10 m | 6, 2 |
| `spot_fire.json` | The same for a man who fires a round every 1.5 s | 2 |
| `spot_pilot.json` | The same in AWARE for a man who runs or fires, with `doWatch` and standing up | 2 |

A cell accepts `kind` (`aim`, `spot`), `sub`, `values`, `ranges`, `n`, `cover` (`open`, `wall`), `posture` (a `setUnitPos` value), `who` (`west`, `guer`), `owner` (`srv`, `hc`), `beh` (behaviour), `act` (`still`, `run`, `fire`), `watch` (`doWatch` at the target) and `aim` (an `aimingAccuracy` set besides the varied value).

## Reading

```sh
R=docs/research/probes/skill_hit_curve/read.py
python3 -I $R aim LOG...              # rounds, hits, hits a round, first hit, spread
python3 -I $R spot LOG...             # time until the soldier knows of the man
python3 -I $R reach LOG...            # how many knew him, by distance
python3 -I $R checks LOG...           # did the skill hold, frame rate, the difficulty's table
python3 -I $R penalty LOG...          # hits a round at bCombat's suppression levels
python3 -I $R fire F1-bcombat.rpt LOG...   # the fire-effect study's lanes against the range
```

Several logs pool by cell. The unit is the shooter, and every interval is a 95% bootstrap over shooters. A lane is counted and left out when the skill moved, the target did not stand, the shooter knew the target before the start, a shot row is missing, a neighbour's round suppressed him or he fired at something else.

## Traps

- The engine stops at 288 groups a side and is slow to drop empty ones. `SHC_drop` deletes them between waves. Without it a tenth of the lanes had no shooter or no target.
- `disableAI "ALL"` also stops `forceWeaponFire`, so a target that must fire keeps part of his AI.
- `Land_Concrete_SmallWall_4m_F` hides a man only to 0.7 m, whatever its bounding box says. `wallLift` raises it. Read the `exposure` rows before trusting a wall.
- Take the reach of a soldier's eyes in steps of 10 m. It ends within one step.
