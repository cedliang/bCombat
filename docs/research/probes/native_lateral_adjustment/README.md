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
| `lean_blind.sqf` | Blind fire into the soldier's own cover. A rifleman kneels in the right lean band behind a concrete wall that appears at 8 s. Fire permission comes with the wall (`s`, as `bench_lean`), 2 s after it (`w`, as `lean_fire.sqf`), 6 s before it (`e`, already firing) or never (`q`). A forced fast-entry lean follows at a per-arm time. bCombat's initiative and Halt cover are off, so the engine alone chooses to fire. Logs each round's first strike (projectile `HitPart`), `Penetrated` events, the personal last-seen age, VIEW and links. `variants/blind2.sqf` (`NB_run = 2`) adds leans at 13–15 s and a penetrable tin wall (`thin`) | `analysis/blind.py <rpt>... [--lanes]` (`[nb]` rows) |
| `lean_order.sqf` | How fast a personal Move takes a held soldier out of the lean. A voluntary look or reactive return fire chooses the lean, and the Move arrives at `LO_order` (3 s). Controls: a neutral kneel that already sees (`view`, `viewReact`), a deeper soldier with nothing to see (`blind`), the opponent deleted or the task cleared at the Move, and two lanes that clear the engine's own targeting at the Move (`volUnwatch`, `volForget`) to isolate it. The last two are measurements, never bCombat inputs. `LO_kinds` and `LO_lean` select lanes and switch the lean | `analysis/order.py <rpt>... [--timeline <kind>]` (`[lo]` rows) |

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
- `funnel.py <ab dir>... [--roles] [--scenario NAME]`: per scenario and build, how many assignments reach each stage from opportunity to restore and order, with the costs. The opportunity columns (`opp`, `oppFresh`, `oppEligible`, `eligible`) come from the benchmark's 2 Hz observer: a lean would see the opponent's actual position by the lean's own clearance and screening rules while the neutral kneel does not.
- `opp.py <log>... [--scenario NAME]`: the `[lean opp]` rows of the same observer, per lane: when the opportunities came, the soldier's own sighting age at those moments, whether the mechanism offered a lean and how far his estimate was from the opponent.

`analysis/sqfrows.py` is the shared RPT row parser.
