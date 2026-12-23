# Fire effect probes

[Report](../../fire_effect.md) · [Testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md)

Each probe is a VR mission script for a disposable dedicated server, run either with bCombat (`bcombat`: CBA and the bCombat build of `c1302e7`, mod defaults, every soldier at full detail) or with no mods at all (`native`: plain Arma 3 with its own danger FSM). Nothing here is registered in the test suite or changes the checkout's mission. Observer measurements are logged only and never feed a soldier's decision. The only stimulus the probes add is the scripted rounds and the forced shots.

## Running

From the repository root, through the shared queue (one container per launch):

```sh
R=docs/research/probes/fire_effect/run.py
/home/ced/Projects/bCombat/tmp/overnight/arma_run.sh small python3 $R bcombat batch.sqf --case A1 --params "$(cat PARAMS)" --timeout 1800 --log tmp/fe/A1-bcombat.rpt
/home/ced/Projects/bCombat/tmp/overnight/arma_run.sh small python3 $R native  batch.sqf --case A1 --params "$(cat PARAMS)" --timeout 1800 --log tmp/fe/A1-native.rpt
python3 -I docs/research/probes/fire_effect/read.py curve tmp/fe/A1-*.rpt
```

`run.py` packs the test harness's VR mission with `server.sqf` as its `initServer`, drops the test-only settings file and init probe, adds every `.sqf` of this folder under `fe\`, and writes `--params` (an SQF array) for the probe as `FE_params`. The bCombat build comes from the harness's build cache (`--ref`, default `c1302e7`). The native arm replaces the mod list with nothing. The saved RPT starts with a JSON header naming the arm, build and an overlay digest. The exact parameter lists of the report's runs are in the report.

## Files

| File | What it does | Reader |
| --- | --- | --- |
| `run.py` | Launcher (see above) | |
| `server.sqf` | Boot checks (mod, CBA and danger FSM match the arm), full detail range, settings dump, then the probe | |
| `common.sqf` | Lanes: a rifleman behind a `Land_CncBarrier_F` 1.3 m in front, east soldiers in the open at the lane's range; scripted 6.5 mm rounds with `setShotParents`; per-round closest approach to the subject's eyes, impact point, `Suppressed` distance, `getSuppression` and bCombat level before and 0.6 s after; 0.5 s samples of stance, head and chest exposure (FIRE-LOD rays from the foe's eyes), levels; 5 s bins of rounds fired, hits on the foes, near passes | |
| `batch.sqf` | Runs several probes in one mission: `FE_params` is `[[file, params], ...]` | |
| `calib.sqf` | Real against scripted rounds (one every 3 s, 1.5 m right of the eyes, 100 and 200 m, shooter known or not, COMBAT or AWARE), and the per-pass cost table (rounds at 0.25-10 m, in the open and behind the barrier). Subjects hold fire | `read.py calib`, `read.py rounds` |
| `curve.sqf` | The response curve. One lane per cell and wave: ranges x fire (none, a miss distance, the barrier's face, a mix, or real shooters `real:r1`, `r2`, `r4`, `ar`, `ar2`), with per-cell rate and burst; optional what-if settings | `read.py curve`, `read.py rounds` |
| `place.sqf` | Fire at a remembered position: the enemy is moved behind a wall; then `doSuppressiveFire` (object, remembered position, bare position), `suppressFor` (after `doTarget` or `doWatch`), or nothing; then an end method; then `doFollow` back to the leader | `read.py place` |
| `model.py` | Offline model of bCombat's level under a stream of passes, from the code of `c1302e7` | itself |
| `read.py` | Tables for the report | |

If a launch is interrupted, check `docker ps` for a container named `bcombat-test-fe-...` and stop only that one.
