# Probes: fire at an enemy out of sight

Report: [Fire at an enemy who has gone out of sight](../../unseen_fire.md). One disposable dedicated server a launch, never the test suite.

```sh
P=docs/research/probes/unseen_fire
python3 $P/run.py bcombat lanes.sqf --case reach --params "$(cat $P/cases/reach.json)" --timeout 1500 --log reach-bcombat.rpt
python3 $P/run.py native  lanes.sqf --case reach --params "$(cat $P/cases/reach.json)" --timeout 1500 --log reach-native.rpt
python3 $P/read.py lanes reach-bcombat.rpt
```

- `run.py` builds the mission and starts it with plain Arma (`native`) or with bCombat `67a037c` (`bcombat`, another build with `--ref`). `--hc` makes every soldier local to a Headless Client.
- `lanes.sqf` is the experiment. Its header lists every key a lane can set. `commands.sqf` prints the engine's own description of each firing command.
- `read.py` reads the raw rows, `ownership.py` what ended the command and what followed, `spread.py` how far rounds left the line.

| Parameters in `cases/` | Question | Lanes an arm |
| --- | --- | --- |
| `reach` | Which commands fire, by weapon and range, and at what | 142 |
| `own`, `own2` | Locks, modes, orders and the clean end | 140, 52 |
| `end`, `end2` | Ways to end it, and what follows each | 92, 94 |
| `ar` | Spread of machine gunners and riflemen | 30 |
| `base` | Ordinary fire at an enemy in view | 30 |
| `hc` | The same on a Headless Client (`--hc`) | 30 |
| `ev` | Orders given while it runs and the events they raise. Its `none` lanes are not controls: their retry gave them the command | 24 |
| `near`, `gap` | Cover and reeds close to the shooter, and how far short of the place reeds may stand | 26, 28 |
| `stale2` | How long knowledge follows a hidden man | 28 |

In lanes with the `low` screen the engine sometimes went on seeing the enemy although every VIEW ray was closed (`seenAge` near 0). They are not cleanly hidden, and the report uses the wall and the reeds.

## The review of the fire-effect study

`fire_effect_recount.py LOG...` recounts that study's rates from the raw shot times. `fire_effect_mechanism.py FOLDER` splits them by posture, exposure, dose and time since the last pass. `fire_effect_channel.py FOLDER` separates rate of fire from accuracy. The logs are that study's own (`claude/fire_effect`) and are not in Git.

## Whole fights

`fight.sh REF SCENARIOS [BENCH WORLD]` runs the 24 against 24 benchmark in a clone under `tmp/` with `fight_watch.sqf` executed first, and `fight_read.py RUN_FOLDER/*-s*.log` counts what covering fire did: every squadmate's look at a run and what kept him from covering it, where his line to a remembered place stops, every burst and every covering round's distance from a friendly. It needs a build with `lib/covering.sqf`. The runs behind the plan's table:

    fight.sh 709b1b4 bench_teamfight/broken_ground_24v24,bench_teamfight/village_24v24
    fight.sh 709b1b4 altis_village_24v24 bench_teamfight_altis Altis

## bCombat's own burst

Report: [bCombat's own burst at an enemy out of view](../../unseen_suppress.md).

    python3 $P/burst_cases.py 1 > burst1.json
    python3 $P/run.py bcombat lanes.sqf --ref 6ce9de3 --case burst --params "$(cat burst1.json)" --timeout 1500 --log burst1.rpt
    python3 $P/burst_read.py lanes burst1.rpt
    $P/burst_fight.sh 6ce9de3 bench_teamfight bench_teamfight/broken_ground_24v24,bench_teamfight/village_24v24 1
    $P/burst_fight.sh 6ce9de3 bench_first_contact hidden_120_lethal 4 2
    python3 $P/burst_read.py fights RUN_FOLDER/*-s*.log
    python3 $P/burst_hold.py 48 150 RUN_FOLDER/*-s*.log

- `burst_watch.sqf` logs every burst, every call that laid none, and every choice that only a running burst refused. Its header explains each field. `run.py` and `burst_fight.sh` pack it.
- `burst_fight.sh` runs the same build on both sides with the shipped burst lengths. The test mission's own settings force riflemen's bursts to 0.2 s. It takes `bench_first_contact` from `claude/first_contact_review`, which is not on master.
- `burst_hold.py` takes the number of bCombat soldiers and the seconds of one mission: 48 and 150 for the 24 v 24 scenes, 24 and 70 for first contact.
