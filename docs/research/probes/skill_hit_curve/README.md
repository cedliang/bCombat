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

## Every round of the fire-effect lanes

`fire_shots.py` runs the fire-effect study's case F1 again and logs one row for each round its riflemen fire. The scene, the passes, the launcher and the build (`c1302e7`) come unchanged from that study's commit `4b7ddca` on `claude/fire_effect`, which must be fetched. [`shots.sqf`](shots.sqf) is added to its shared script. It only observes.

```sh
P=docs/research/probes/skill_hit_curve
python3 $P/fire_shots.py bcombat --log tmp/shc/shots/b1.rpt
python3 $P/fire_shots.py native --log tmp/shc/shots/n1.rpt
python3 $P/fire_shots.py bcombat --what-if $P/cases/no_stance.sqf --log tmp/shc/shots/s1.rpt
```

One server process and 10 minutes each. The missions have no seed: the study draws its passes with `random`.

**A row** holds the time, bCombat's level, Arma's suppression at the shot and its highest value in the last second, `aimingAccuracy`, stance, `unitPos`, animation, seconds since the stance last changed, whether his eyes see the target's head and chest, the weapon's swing in the last 0.25 s, the error in mrad and what the round struck. The `FES_shot` function lists the fields in order.

| What-if file | What it does |
| --- | --- |
| [`posture.sqf`](cases/posture.sqf) | On plain Arma the rifleman crouches and lies down, crouches and stands, or only holds his fire, on a schedule. With or without passes |
| [`no_stance.sqf`](cases/no_stance.sqf) | bCombat asks for no stance and no raise to peek, the first-contact study's switch |

The schedule's lanes come from `--params`. Half of each mission stands behind the barrier, half in the open (the last but one value):

```sh
F='["none",1,1],["none",1,2],["none",1,3],["none",1,4],["none",1,5],["none",1,6],["none",1,7],["none",1,8]'
python3 $P/fire_shots.py native --what-if $P/cases/posture.sqf --log tmp/shc/shots/p2.rpt \
  --params "[[\"curve.sqf\",[[50,100,200],[$F],4,1,1,30,[],0,true,false]],[\"curve.sqf\",[[50,100,200],[$F],4,1,1,40,[],0,false,false]]]"
```

With passes, the list is `["none",1,1],["none",1,2],1.501,1.502,1.504,3.001,3.002,3.004` and the last value `true`. To put every lane behind the barrier, use `[1.501,1.502,1.502,1.502,3.001,3.002,3.002,3.002]` twice.

```sh
S=$P/shots.py      # RANGE_LOG: the aim and arma_suppression logs of the range
python3 -I $S share b1.rpt b2.rpt b3.rpt                       # hits a round as a share of the control
python3 -I $S by b1.rpt b2.rpt b3.rpt                          # by posture change, pause, swing, suppression and level
python3 -I $S posture p1.rpt p2.rpt x1.rpt                     # the schedule, by rounds since the change
python3 -I $S ledger b1.rpt b2.rpt b3.rpt -- RANGE_LOG...      # every lost hit put down once
python3 -I $S explain b1.rpt b2.rpt b3.rpt -- RANGE_LOG... -- p1.rpt p2.rpt x1.rpt   # what each cause predicts
python3 -I $S rest b1.rpt b2.rpt b3.rpt -- RANGE_LOG... -- p1.rpt p2.rpt x1.rpt      # where the unpredicted part sits
```

The unit is the lane, and every interval is a 95% bootstrap over lanes.

## Traps

- The engine stops at 288 groups a side and is slow to drop empty ones. `SHC_drop` deletes them between waves. Without it a tenth of the lanes had no shooter or no target.
- `disableAI "ALL"` also stops `forceWeaponFire`, so a target that must fire keeps part of his AI.
- `Land_Concrete_SmallWall_4m_F` hides a man only to 0.7 m, whatever its bounding box says. `wallLift` raises it. Read the `exposure` rows before trusting a wall.
- Take the reach of a soldier's eyes in steps of 10 m. It ends within one step.
- Behind the study's low barrier Arma's own soldier lies down and never fires. Without bCombat's stance orders so does bCombat's. That arm cannot show what the orders cost.
- In a row, `unitPos` answers in capitals (`AUTO`, `UP`, `MIDDLE`, `DOWN`).
