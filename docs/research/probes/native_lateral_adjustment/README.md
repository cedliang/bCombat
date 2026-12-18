# Native lateral adjustment probes

Reproducible probes behind [the native lateral adjustment report](../../native_lateral_adjustment.md). Each probe is a VR test file that runs in the normal headless harness on whatever build is installed. Observer measurements (hitpoint lines, wall hits, positions) are logged only. They never feed a soldier's decision.

## Running

From the repository root, after a normal `hemtt build --no-bin` (or a harness run that built the mod):

```sh
docs/research/probes/native_lateral_adjustment/run_probe.sh <probe.sqf> <log name> [repeat]
```

The script copies the probe in as `tests/test_lean_probe.sqf`, inserts it into `initServer.sqf` after `test_edge_response`, runs it with `--no-build`, and then restores both files. The command output goes to `tmp/logs/<log name>.log` and the server RPT to `tmp/logs/<log name>.rpt`. `tmp/` is ignored. If a run is interrupted, restore `initServer.sqf` from `tmp/initServer.sqf.bak` or with `git checkout`.

## Probes

| File | Question | Reader |
| --- | --- | --- |
| `lean_mech.sqf` | Mechanics with no opponent. Settled lean geometry (eye, pelvis, spine and shoulder offsets), the residual left by each exit command, how fast each exit completes, whether turning, `doWatch`, `AWARE`, `doMove` or `moveTo` keep or drop the lean, and the persistent adjusted walk | `analysis/mech.py <rpt>` (`[nl]` rows) |
| `lean_fire.sqf` | Fixed position firing at a wall end. One soldier per lane at a chosen distance `x` from the wall's centre line and depth `y`. He acquires the enemy with no wall for 8 s, then the wall appears, then the arm acts at 12 s. Logs shots, hitpoint lines that reach the enemy's eye, torso points screened by the wall, and the engine's knowledge age | `analysis/fire.py <rpt>...` (`[nf]` rows) |
| `variants/*.sqf` | Self-contained copies of `lean_fire.sqf` with their settings at the top (`NF_xs`, `NF_arms`, `NF_side`, `NF_depth`, `NF_sched`). They record the exact runs quoted in the report | `analysis/fire.py` |
| `walk_lean.sqf` | Walk then lean. bCombat is off (allowed sides set to civilian). `doStop` plus `moveTo` to a neutral window or a lean window, then the lean on arrival | `analysis/walk.py <rpt>...` (`[wl]` rows) |

`lean_fire.sqf` arms:

- `stay`: no action, the neutral kneel control.
- `hold`: `AdjustR` or `AdjustL` at 12 s, `PlayerCrouch` at 17.5 s.
- `step`: the same, with the restore at 13 s.
- `e<seconds>`: a restore that many seconds after the action (exit timing).
- `long`, `longdf`, `fat`, `nfat`: the action alone, the action plus `doFire`, the action plus `fireAtTarget`, and `fireAtTarget` with no lean. These test whether the action's idle loop can be bypassed.
- Named schedules in `NF_sched`: `pm:<anim>` is `playMoveNow`, `mv:[dx,dy,dz]` is `doMove` by an offset, `pos:<unitPos>` is `setUnitPos`, and any other string is `playActionNow`. `pmT` is the fast entry, `playMoveNow` of the transition into the adjusted kneel, which the prototype uses.

| Variant | Purpose |
| --- | --- |
| `fireR1`, `fireR2`, `fireR3` | Right side windows from 2.1 to 2.9 m: neutral, held lean, one-second step |
| `fireL1`, `fireL2` | Left side windows from 2.25 to 2.95 m |
| `fireP`, `firePL` | Exit timing at 2.45 m, right and left: is there a partial lean (no) and how long until the first shot |
| `fireLong`, `fireNfat` | The action's idle loop: `doFire` and `fireAtTarget` do not bypass it |
| `fireGate` | Entry commands: `playMoveNow` into the settled state or into the transition, a repeated action, `doMove` and `setUnitPos` while leaning |
| `pmtR`, `pmtL` | The fast entry on each side: restore commands, `doMove`, `setUnitPos`, going prone, and a second lean cycle (drift) |

## Benchmark readers

`analysis/lanes.py`, `analysis/poll.py` and `analysis/leanscreen.py` read the A/B output of `bench/bench_lean.sqf` (`.hemttout/test/ab/<id>/`):

- `lanes.py <ab dir> [scenario] [metrics...]`: per-role means for base and head.
- `poll.py <head-sN.log> <scenario> <trial>`: the state changes of one lane over time (position, stance, torso screen, contact freshness, command, task, animation, peek, shots and links).
- `leanscreen.py <ab dir>...`: how many of the three torso points the wall screens while the soldier is settled in a lean, by lean origin.

`analysis/sqfrows.py` is the shared RPT row parser.
