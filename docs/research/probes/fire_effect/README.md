# Fire effect probes

[Report](../../fire_effect.md) · [Testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md)

Each probe is a VR mission script for a disposable dedicated server. It runs in one of two arms:
- `bcombat`: CBA and the bCombat build of `c1302e7`, mod defaults, every soldier at full detail.
- `native`: no mods at all, plain Arma 3 with its own danger FSM.

Nothing here is registered in the test suite or changes the checkout's mission. Observer measurements are logged only and never feed a soldier's decision. The only stimulus the probes add is the scripted rounds and the forced shots.

## Running

From the repository root, through the shared queue. A case runs both arms at once, two containers:

```sh
tmp/overnight/arma_run.sh small docs/research/probes/fire_effect/cases/run_case.sh F2
python3 -I docs/research/probes/fire_effect/read.py curve tmp/fe/F1-*.rpt     # or gaps, rounds, calib, place
```

[cases/](cases/) holds the exact `--params` of every run in the report (`CASE-ARM.txt`). [run_case.sh](cases/run_case.sh) gives each arm the case's time limit and logs to `tmp/fe/CASE-ARM.rpt`. Case K60 runs at 60 fps.

To run a single arm by hand:

```sh
python3 docs/research/probes/fire_effect/run.py bcombat batch.sqf --case NAME --params "$(cat PARAMS)" --timeout 1800 --log tmp/fe/NAME-bcombat.rpt
```

`run.py` packs the test harness's VR mission:
- It uses `server.sqf` as the mission's `initServer` and drops the test-only settings file and init probe.
- It adds every `.sqf` of this folder under `fe\` and writes `--params` (an SQF array) for the probe as `FE_params`.

The bCombat build comes from the harness's build cache (`--ref`, default `c1302e7`). The native arm replaces the mod list with nothing. The saved RPT starts with a JSON header naming the arm, the build and an overlay digest.

Options:
- **`--server-fps N`** runs that server with `idleFPSLimit = N`. It writes a temporary copy of the harness's `server.cfg` and never changes the file. The harness default is 30.
- **`--dry PATH`** builds and packs the mission to `PATH` without starting a server.

## Files

| File | What it does | Reader |
| --- | --- | --- |
| `run.py` | Launcher (see above) | |
| `server.sqf` | Boot checks (mod, CBA and danger FSM match the arm), full detail range, settings dump, then the probe | |
| `common.sqf` | The lane machinery; see the list after this table | |
| `batch.sqf` | Runs several probes in one mission: `FE_params` is `[[file, params], ...]` | |
| `calib.sqf` | Real against scripted rounds: one every 3 s, 1.5 m right of the eyes, at 100 and 200 m, shooter known or not, COMBAT or AWARE. Also the per-pass cost table: rounds at 0.25–10 m, in the open and behind the barrier. Subjects hold fire | `read.py calib`, `read.py rounds` |
| `curve.sqf` | The response curve; see its parameters below | `read.py curve`, `gaps`, `rounds` |
| `place.sqf` | Fire at a remembered position; see its sequence below | `read.py place` |
| `model.py` | Offline model of bCombat's level under a stream of passes, from the code of `c1302e7` | itself |
| `read.py` | Tables for the report. Logs from the revisions listed in `HITS_UNKNOWN` print `nan` for the subject's hits on his target | |
| `cases/` | Parameters of each run, and `run_case.sh` | |

**`common.sqf`** sets up and measures each lane:
- **The scene.** A rifleman stands behind a `Land_CncBarrier_F` 1.3 m in front of him, or on open ground. East soldiers stand in the open at the lane's range.
- **Scripted rounds.** 6.5 mm rounds with `setShotParents`, aimed at a pass distance from the eyes, or half way up the barrier's face for "cover".
- **Per round:**
  - closest approach to the subject's eyes
  - impact point
  - `Suppressed` distance
  - `getSuppression` and the bCombat level before and 0.6 s after
- **0.5 s samples:** stance, head and chest exposure (FIRE-LOD rays from the foe's eyes), and the levels.
- **5 s bins:**
  - rounds fired
  - where each of his rounds first struck: an east soldier, his own barrier or elsewhere
  - near passes and rounds that struck him
  - the danger-queue explosion and hit causes (bCombat arm)

**`curve.sqf`** runs one lane per cell and wave. Its parameters are:
- ranges
- fire: none, a pass distance, `cover`, `[mix, rate, burst]`, `[distance, rate, burst]`, or real shooters `real:r1`, `r2`, `r4`, `ar` and `ar2`
- waves
- rounds a second and rounds a burst
- the first wave number
- what-if settings (`[[global, value], ...]`, restored at the end)
- the first grid cell, to keep a later call in the same mission on fresh ground
- the barrier (`false` gives `/open` lanes)

Each wave logs its lowest frame rate and sim/real ratio (`fpsmin`, `ratiomin`).

**`place.sqf`** runs this sequence:
1. The enemy is moved behind a wall, or hidden with `hideObjectGlobal` (`Gone` arms).
2. The arm's command:
   - `doSuppressiveFire` at the object, the remembered position or a bare position
   - `suppressFor` after `doTarget` or `doWatch`
   - nothing
3. An end method.
4. `doFollow` back to the leader.

Its parameters are `[[[arm, end, attack], ...], range, endAt, backAt, stopAt]`. With `attack` false the group gets `enableAttack false` (`/noattack`).

If a launch is interrupted, check `docker ps` for a container named `bcombat-test-fe-...` and stop only that one.
