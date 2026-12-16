# Cover Participation Research Probes

Opt-in isolated VR fixtures, readers and unit tests supporting
[`docs/research/cover_participation.md`](../../cover_participation.md).

None of these missions are registered in `tools/test_harness/bcombat_test.VR` or
loaded by the default test suite. Production gameplay (`addons/`) and the test
harness (`tools/`) remain unmodified against executable baseline `e98f9f6`
(`e98f9f6af9529748967afd24addce7d7419d985a`; docs-only branch base `cfe2799`).

## Environment Pins

- **Executable baseline**: `e98f9f6af9529748967afd24addce7d7419d985a` (`e98f9f6`)
- **Arma 3 dedicated server**: `2.22.154089` x64 Linux (`ghcr.io/brettmayson/arma3server/arma3server:latest`, volume `bcombat_arma3_test`)
- **CBA**: `3.20.0.261124`
- **bCombat mod version**: `1.26.0` (built from `e98f9f6`, cached in `.hemttout/test/builds/`)

## Files

| File | Role |
| --- | --- |
| `launch.py` | Isolated Docker VR launcher (`--mode detail\|native`, `--no-hops`, `--light`, `--repeat N`, `-j K`) with strict zero-error RPT validation and load sampling. |
| `probe.sqf` | Mission dispatcher: configures neutral degradation/danger settings, installs read-only hooks, runs `scene.sqf`, flushes `[BCR]` rows, restores settings. |
| `observer.sqf` | Strictly read-only 10 Hz observer separating ground truth (non-person 3-height `FIRE`/`GEOM` rays, actual projectile-line clearance in `FiredMan`) from AI perceived state (`targetKnowledge`, personal `eyeVis`, `owner_log`, `cover_choose`). |
| `scene_calibrate.sqf` | Wall `FireGeometry` / `Geometry` inventory and initial 20 Hz posture/lean/adjust pilot. |
| `scene_same_wall_rest.sqf` | Part 2A: 1 m same-wall pairs at rest across full (`Land_CncWall4_F`), solid raised (`Land_Stone_4m_F` at `dz=-0.65`, `h=1.14 m`), low (`Land_BagFence_Long_F`, `h=0.87 m`), and exposed control, through active fire, controlled lull, shifted contact, encounter end and mission `doMove`. |
| `scene_same_wall_restrictions.sqf` | Part 2B: mission restriction controls (`BLUE` hold-fire, `disableAI "PATH"`, mission `doStop`, fixed `MIDDLE` behind raised cover, fixed `DOWN` behind low cover) vs unrestricted controls. |
| `scene_same_wall_approach.sqf` | Part 2C: open-ground approaches under `Fight`, `Hold` and `Evade` across full (square/angled), damaged heterogeneous (`Land_Stone_8mD_F`), 4 m stone, raised and low walls, with read-only per-object candidate funnel logging. |
| `scene_same_wall_matched.sqf` | Part 2D: matched real executions of ~1 m separated destinations on the same wall dispatched through `bcombat_fnc_task_move_to_cover` (hops ON vs `--no-hops`, plus `--light` observer control). |
| `scene_posture_neutral.sqf` | Part 3A: 20 Hz stationary feasibility study of `AdjustL`/`AdjustR` (`playActionNow`, `playMoveNow`, `switchMove`), high-crouch `Dup`, prone `Dleft`, 3-cycle drift accumulation, `doMove` interruption, `PATH`/`MOVE`/`doStop` locks, `LeanLeft`, vertical `setUnitPosWeak`, and short walk/run/`doMove` lateral steps. |
| `scene_posture_combat.sqf` | Part 3B: combat challenge behind full (`0.30 m` marginal and `1.00 m` deep) and raised (`1.14 m`) cover across free soldiers, genuine bCombat cover holds, `PATH` and `doStop` restrictions, comparing `AdjustR`, timed lateral walk/run steps, hop-style steps, short `doMove`, and vertical stance peeks. |
| `j_overlay.sqf` | Bounded opt-in port of reachable-cover selector J (3 behind-end depths + 0.50 m normal check + single local end-box sweep) onto `e98f9f6`, active only for `"J"` units in `aj_diag`. |
| `scene_aj_diag.sqf` | Part 4: paired A vs J (and `aj_diag_aa` same-build A/A control) on 4 independent 6-man teams in `openVerified/lots` angled-wall geometry with full 10 Hz observer plus controlled lull (`26-36 s`), shifted contact (`36-46 s`) and encounter end (`46-56 s`). |
| `audit_aj_traces.py` | Retrospective participation audit of saved v1.26 `openVerified` and `gate` traces. |
| `analyze_participation.py` | Multi-dimensional Part 1/2 analyzer (simultaneous protection, personal eye freshness vs group-shared `targetKnowledge`, quiet-blind streaks, bullet-clear sheltered shots, landing precision, candidate funnels). |
| `analyze_posture.py` | Part 3A/3B analyzer for `posture_neutral` and `posture_combat` RPTs. |
| `analyze_aj_diag.py` | Part 4 paired A vs J / A/A analyzer (meat-shield `t=0` audit, J-addition cohort, cover hold breakdown, paired team diffs). |
| `test_readers.py` | Offline unit tests for RPT validation and all four analyzers. |

## Replay Commands

All raw outputs in this study were stored under the main checkout's ignored
`tmp/cover_participation_research/`. Substitute `<OUT>` with any writable output
directory:

```bash
# 0. Offline unit tests
python3 -B docs/research/probes/cover_participation/test_readers.py

# 1. Retrospective audit of saved v1.26 A/J traces
python3 -B docs/research/probes/cover_participation/audit_aj_traces.py \
  <OUT>/aj_audit_openVerified tmp/reachable_cover_research/openVerified
python3 -B docs/research/probes/cover_participation/audit_aj_traces.py \
  <OUT>/aj_audit_gate tmp/reachable_cover_research/gate

# 2. Calibration (detail & native)
python3 -B docs/research/probes/cover_participation/launch.py <OUT>/calibrate calibrate --repeat 1 -j 1
python3 -B docs/research/probes/cover_participation/launch.py <OUT>/calibrate calibrate --mode native --repeat 1 -j 1

# 3. Part 2 — Same-wall experiments (e98f9f6)
python3 -B docs/research/probes/cover_participation/launch.py <OUT>/p2_full same_wall_rest --repeat 6 -j 4
python3 -B docs/research/probes/cover_participation/launch.py <OUT>/p2_full same_wall_rest --light --repeat 2 -j 2
python3 -B docs/research/probes/cover_participation/launch.py <OUT>/p2_full same_wall_restrictions --repeat 4 -j 4
python3 -B docs/research/probes/cover_participation/launch.py <OUT>/p2_full same_wall_approach --repeat 6 -j 4
python3 -B docs/research/probes/cover_participation/launch.py <OUT>/p2_full same_wall_approach --no-hops --repeat 6 -j 4
python3 -B docs/research/probes/cover_participation/launch.py <OUT>/p2_full same_wall_matched --repeat 6 -j 4
python3 -B docs/research/probes/cover_participation/launch.py <OUT>/p2_full same_wall_matched --no-hops --repeat 6 -j 4
python3 -B docs/research/probes/cover_participation/launch.py <OUT>/p2_full same_wall_matched --light --repeat 2 -j 2
python3 -B docs/research/probes/cover_participation/analyze_participation.py <OUT>/results/p2 <OUT>/p2_full

# 4. Part 3 — Native posture & small adjustments (e98f9f6 + native)
python3 -B docs/research/probes/cover_participation/launch.py <OUT>/p3_full posture_neutral --repeat 4 -j 4
python3 -B docs/research/probes/cover_participation/launch.py <OUT>/p3_full posture_neutral --mode native --repeat 2 -j 2
python3 -B docs/research/probes/cover_participation/launch.py <OUT>/p3_full posture_combat --repeat 6 -j 4
python3 -B docs/research/probes/cover_participation/analyze_posture.py <OUT>/results/p3 <OUT>/p3_full

# 5. Part 4 — Bounded A vs J participation diagnostic (e98f9f6)
python3 -B docs/research/probes/cover_participation/launch.py <OUT>/p4_full aj_diag --repeat 6 -j 4
python3 -B docs/research/probes/cover_participation/launch.py <OUT>/p4_full aj_diag_aa --repeat 4 -j 4
python3 -B docs/research/probes/cover_participation/launch.py <OUT>/p4_full aj_diag --light --repeat 2 -j 2
python3 -B docs/research/probes/cover_participation/analyze_aj_diag.py <OUT>/results/p4 <OUT>/p4_full
```
