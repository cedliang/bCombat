# Multi-squad teamfight benchmark, analysis and replay

**Status:** Baseline complete & verified · **Branch:** `codex/teamfight_benchmarks` · **Pinned gameplay:** `0aa4540434698e4d766aba5fb6b22267ba87d035` · **Scope:** Tooling, missions, analysis, replay, tests and documentation only (zero changes to `addons/`, defaults, `docs/decision_roadmap.md`, `docs/workpad/` or other branches).

## Goal and decision question

Are soldiers moving with purpose and contributing to the fight as pressure shifts?

A squad can advance faster by leaving people behind. A soldier can look protected while staring at a blind fence. A position can earn a long delay if the soldier can keep fighting from it. This benchmark compares opposed multi-squad fights across those dimensions simultaneously—never collapsing them to a single score—and produces portable evidence plus an interactive offline HTML replay backed by actual server observations.

## Scope and scene panel

All combat scenarios use normal perception (no `reveal` calls), live opposition, `allowDamage true`, `allowFleeing 0` (documented so native fleeing does not deactivate bCombat mid-fight; fleeing state is still logged), and unmodified build defaults for every tactical bCombat setting. Dedicated-server distance degradation is disabled (`bcombat_degradation_distance = -1`, `bcombat_danger_max_distance = -1`, `bcombat_player_positions_until = -1`) and `bcombat_allowed_sides = [west, east]`.

Every multi-squad scene uses mirrored orientations (`_w`: West attacking / East defending; `_e`: East attacking / West defending on identical geometry and squad roles) with three 8-soldier squads per side (`SL`, `TL`, `AR`, `GL`, `Marksman`, `Medic`, `Rifleman`, `Rifleman`):

| Benchmark file | World | Scenario IDs | Window | Purpose |
| --- | --- | --- | ---: | --- |
| `bench_teamfight.sqf` | VR | `broken_ground_24v24_w`, `broken_ground_24v24_e` | 150 s | Priority scene: staggered low usable barriers, tall blind fences/walls, sheds; `A1_AssaultL` (YELLOW), `A2_AssaultR` (RED), `A3_Support` (YELLOW, base of fire then advances at 70 s) vs `D1_Screen` (shifts at 60 s), `D2_Anchor`, `D3_Counter` (counter-moves at 40 s) |
| `bench_teamfight.sqf` | VR | `village_24v24_w`, `village_24v24_e` | 150 s | Defended village: three parallel streets with cross-alleys, houses, compound walls, sandbags; `D3_Reserve` redeploys down a contested street at 50 s |
| `bench_teamfight.sqf` | VR | `waypointless_shift_24v24_w`, `waypointless_shift_24v24_e` | 150 s | Waypointless combat side against an opponent that shifts twice (45 s and 95 s) to test reacquisition, stale-point pursuit and blind holds |
| `bench_teamfight.sqf` | VR | `route_edit_24v24_w`, `route_edit_24v24_e` | 150 s | Broken-ground advance with a 90° east waypoint edit at 55 s mid-contact and reserve counter-shift |
| `bench_teamfight_altis.sqf` | Altis | `altis_village_24v24_w`, `altis_village_24v24_e` | 150 s | Real-terrain defended village on dry outdoor coordinates verified on Altis (with real map structures exported for replay) |
| `bench_teamfight_cal.sqf` | VR | `cal_broken_8v8_w`, `cal_broken_8v8_e` | 120 s | Small-scale 8v8 calibration of broken-ground contact and observer output |
| `bench_teamfight_cal.sqf` | VR | `broken_ground_24v24_minimal_w` | 150 s | Minimal-observation overhead control (no raycast loop, no cover-search wrapper, no tick logs) |
| `bench_teamfight_cal.sqf` | VR | `ctrl_quiet_turn` | 100 s | Focused control: 8-soldier quiet advance with waypoint edit at 45 s |
| `bench_teamfight_cal.sqf` | VR | `ctrl_useful_vs_blind` | 90 s | Focused control: low usable barriers vs tall blind fences with opponent firing 20 s then shifting |
| `bench_teamfight_cal.sqf` | VR | `ctrl_blocked_interrupted` | 90 s | Focused control: blocked cover approach and leader pause / command interruption |
| `bench_teamfight_cal.sqf` | VR | `stress_broken_48v48_w` | 150 s | Conditional 48v48 simulation-health stress check (6×8 vs 6×8) |

Playable single-player spectator missions live under `tools/playable_missions/` (`TeamfightBrokenGround.VR`, `TeamfightVillage.VR`, `TeamfightVillage.Altis`, `TeamfightWaypointless.VR`).

## Observables, proxies and separation of truth

Observer state uses the `BTF_` prefix and never writes `bcombat_*` variables, never calls `reveal`, and never issues AI commands.

- **Observer ground truth** (used only for reporting/replay): torso FIRE-LOD screening rays (`pelvis`, `spine2`, `spine3`) from the most recent active shooter within 10 s or nearest alive enemy within 350 m (plus flank rays from up to 2 other alive enemies within 250 m); `checkVisibility` sight opportunity against up to 3 nearest alive enemies within 300 m; forward vs lateral displacement relative to ordered squad axis; stride bouts, sustained stops (`< 0.3 m/s` for ≥ 4 s), leader pauses (`< 0.3 m/s` for ≥ 2 s with active objective > 35 m away), laggards (`> 25 m` behind squad median progress or `> 30 m` behind leader); stale-point movement proxy (`> 15 m` from true enemy pos or continuing along pre-edit axis after route edit); `HitPart` projectile link counts (`covImpactLinks` = shots fired while observer-screened with fresh personal sight that hit an enemy).
- **Soldier knowledge and ownership** (guarded with `isNil` for cross-build compatibility with `527e4d9` v1.25 and future prototypes): `targetKnowledge`, `currentCommand`, `expectedDestination`, `unitCombatMode`, `behaviour`, `getForcedSpeed`, `bcombat_task`, `bcombat_owner`, `bcombat_owner_log`, `bcombat_suppression_level`, `bcombat_alert`, `bcombat_fire_stopped`, `bcombat_cover_decision`. Missing fields on older builds are emitted as `"na"`/`"unobs"`.
- **Unobservables and proxies** (flagged explicitly in analysis and replay):
  - Intended vs issued move before `bcombat_owner_log` (on builds without decision records) is unobservable; `bcombat_cover_decision` is logged only where present.
  - Suppression recovery uses `bcombat_suppression_level >= 15` or recent `Suppressed` EH (≤ 4 s) as a proxy for meaningful suppression pressure.
  - Useful cover fire counts primary shots linked to `HitPart` impacts on enemies while screened with fresh personal sight; suppressing near-misses are counted separately in raw shots and cannot be distinguished from wasted rounds without a trajectory proxy.
  - Cover search competition wraps `bcombat_fnc_cover_evaluate` transparently in `full` mode only (restored at cleanup) and is absent in `minimal` mode.
  - Server-only headless runs measure server AI locality (`localSrv`) and never substitute for client/Zeus/SP human playtests.

## Statistical design and harness enhancements

- **Unit of replication:** a matched **mission pair** (fresh Docker Arma 3 server and fresh mission per replicate via `--fresh-missions`). Soldiers, squads, shots and frames are nested observations and are never pooled as independent replicates.
- **Bias controls:** mirrored orientations (`_w` / `_e`) share geometry and roles; `--randomize-order --order-seed <seed>` shuffles pair execution order and balances which build launches first within each pair.
- **Artifact compatibility:** `tools/run_tests.py ab` preserves the exact four canonical files (`manifest.json`, `plan.json`, `rows.csv`, `report.md`) for `tools/analyze_benchmarks.py` and `tools/archive_benchmarks.py`. Execution ordering and per-launch wall/boot/error timestamps are saved in the sidecar `schedule.json`.
- **Cross-world support:** `--world <Name>` reads `private _bench_<name> = [...]` from `initServer.sqf`, overrides `mission.sqm` from `tools/test_harness/worlds/<Name>/mission.sqm` and updates the frozen `server.cfg` template before computing manifest digests. Default VR digests remain unchanged.
- **Uncertainty:** `tools/teamfight_analysis.py` computes per-mission summaries, paired mission-pair deltas (mean, median, range, sign counts `n−/n=/n+`), availability denominators (preserving dead soldiers, non-arrivers and non-firers), and deterministic paired bootstrap 95% intervals over mission pairs (10,000 resamples; marked descriptive when `M < 8`). Failed/problem runs are retained in the Mission Ledger.
- **Simulation health:** every run records `simWallRatio`, `fpsMean`, `fpsMin`, `ftP50/95/99/Max`, observer tick ms/pct, search competition counts, and server locality fraction. Low concurrency is used first and compared against `minimal` observation before interpreting load effects as gameplay.

## Verification plan

1. Tier 1: `hemtt check`, `hemtt build --no-bin`
2. Tier 2: `python3 tools/run_tests.py self-test`, `python3 tools/test_analyze_benchmarks.py`, `python3 tools/test_teamfight_tools.py` (including headless Node.js replay-controller checks)
3. Calibration: 8v8 VR, 24v24 VR full vs minimal observer overhead, Altis terrain coordinate probe
4. Baseline campaigns on frozen fixtures:
   - Priority scene same-build A/A pilot: 10 fresh pairs (`broken_ground_24v24_w`/`_e`, `0aa4540` vs `0aa4540`)
   - Secondary VR 24v24 A/A pilot: `village_24v24`, `waypointless_shift_24v24`, `route_edit_24v24` (4 pairs each) + focused micro-controls (2 pairs each)
   - Real-terrain Altis 24v24 A/A pilot: `altis_village_24v24` (4 pairs)
   - Small v1.25 contrast (`0aa4540` vs `527e4d9`): `broken_ground_24v24` and `route_edit_24v24` (4 pairs each, common observables, no gameplay changes)
   - Conditional 48v48 stress check if 24v24 sim health permits
5. Tier 3 regression suite: `python3 tools/run_tests.py --hc -j auto` (`SUITE_DONE`, `failed == 0`, `test_hc_locality` passed, zero RPT errors/warnings).

## Results and handoff

### Frozen-fixture baseline campaigns (86 fresh missions / 43 matched pairs)

All six frozen-fixture campaigns ran on `dev.home.arpa` (12 logical CPUs, 62 GiB RAM, Arma 3 Dedicated Server 2.22, CBA 3.20, HEMTT 1.22.0) with `--fresh-missions --randomize-order`, zero fixture failures, zero timeouts, zero RPT script errors, and 100% `analyze_benchmarks.py` manifest v1 digest verification. Earlier calibration runs (`ab1-4d1e75317795`, `ab1-ac40e0a757e3`, `ab1-6410140537a5`, `ab1-c3b9c1e71850`) caught and resolved a same-timestamp `bcombat_owner_log` dedup bug, scheduled observer preemption, and defenders spawning slightly in front of their VR cover belt before fixtures were frozen.

| Campaign | Run ID | Builds (Base vs Head) | World | Pairs (Missions) | `-j` | Seed | Health |
| --- | --- | --- | --- | ---: | ---: | ---: | --- |
| A: Priority broken ground A/A | `ab1-f6daf224d7c9` | `0aa4540` vs `0aa4540` | VR | 10 (20: 5 `_w`, 5 `_e`) | 4 | 20261222 | 20/20 ok |
| B1: Secondary VR 24v24 A/A | `ab1-7c4a85bbc258` | `0aa4540` vs `0aa4540` | VR | 12 (24: 4 each village / waypointless / route edit) | 4 | 20261223 | 24/24 ok |
| B2: Controls + minimal overhead | `ab1-092c0476d4aa` | `0aa4540` vs `0aa4540` | VR | 8 (16: 2 each 3 controls + minimal 24v24) | 4 | 20261226 | 16/16 ok |
| C: Real-terrain Altis village A/A | `ab1-f576564635a1` | `0aa4540` vs `0aa4540` | Altis | 4 (8: 2 `_w`, 2 `_e`) | 2 | 20261224 | 8/8 ok |
| D: v1.25 contrast (common obs) | `ab1-5ee648e53fa6` | `0aa4540` vs `527e4d9` | VR | 8 (16: 4 broken ground + 4 route edit) | 4 | 20261225 | 16/16 ok |
| E: Conditional 48v48 stress | `ab1-640a6fdb20aa` | `0aa4540` vs `0aa4540` | VR | 1 (2: `stress_broken_48v48_w`) | 2 | 20261228 | 2/2 ok |

### Simulation health & observer overhead

| Mode / Scale | Missions | `simWall` | `fpsMean` | `ftP95` (ms) | `ftP99` (ms) | `ftMax` (ms) | `obsMs` (ms) | Obs wall % | `srchMaxF` | `locSrv` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 24v24 VR minimal (`ab1-092c0476d4aa`) | 4 | 1.00 | 30.1 | 39.0 | 44.0 | 54.2 | 0.00 | 0.00% | na | 1.00 |
| 24v24 VR full (`ab1-f6daf224d7c9`) | 20 | 1.00 | 30.1 | 49.6 | 57.5 | 74.7 | 7.25 | 4.41% | 3.8–4.3 | 1.00 |
| 24v24 Altis Sofia full (`ab1-f576564635a1`) | 8 | 1.00 | 29.5 | 67.5 | 85.0 | — | 25.1 | — | 4.5 | 1.00 |
| 48v48 VR full (`ab1-640a6fdb20aa`) | 2 | 1.00 | 29.7 | 65.0 | 85.0 | — | 14.7 | — | 5.0 | 1.00 |

Full observation adds ~10.6 ms to 95th-percentile frame time on VR (`39.0 -> 49.6 ms`, 4.41% wall time) with **zero** drop in simulation rate (`simWall = 1.00`, `fpsMean = 30.1`). Real-terrain Altis and 48v48 both stay at `simWall = 1.00` and `~29.5–29.7 FPS` at `-j 2`, though Altis observer raycasts against dense town geometry take ~25 ms/batch (`ftP95 = 65–85 ms`).

### Priority baseline & same-build variation (`broken_ground_24v24`, 10 pairs, `ab1-f6daf224d7c9`)

- **Fluidity & cohesion:** `aSync4` 0.10 vs 0.08 (Δ −0.02, 95% CI [−0.05, +0.01]), `aConcFwd` 1.44 vs 1.46 soldiers (+0.02, [−0.36, +0.40]), `aStrideM` 27.4 vs 26.9 m (−0.53, [−1.94, +0.83]), `aSustStp` 0.39 vs 0.37 (−0.02, [−0.04, +0.00]), `aLagFrac` 0.08 vs 0.11 (+0.03, [−0.03, +0.09]), `aSlowGn` 61.8 vs 51.4 m (−10.36, [−24.84, +8.08]), `aFlwPauM` 0.17 vs 0.18 (+0.01, [−0.04, +0.06]), `aFwdM` 70.7 vs 65.1 m (−5.57, [−25.03, +15.96]).
- **Cover funnel:** `covReq` 81.8 vs 93.8, `covMov` 116.6 vs 135.2, `covHold` 52.3 vs 64.0, `covAband` 15.5 vs 15.5, `covPhysM` 0.81 vs 0.79 ([−0.06, +0.03]), `covProtL` 0.89 vs 0.89 ([−0.04, +0.02]).
- **Cover fighting vs blind stagnation:** `protObs` 0.04 vs 0.03, `covUseSh` 11.7 vs 12.6 rds/man, `covHitLk` 0.96 vs 0.92 hits/man, `supRec` 0.17 vs 0.17, `blindSt` 0.14 vs 0.13 ([−0.06, +0.03]), `blind12` 0.10 vs 0.09, `expIdle` 0.12 vs 0.13, `aEvFire` 0.96 vs 0.99, `aEvCov` 0.66 vs 0.73.
- **Casualties & objectives:** `aAlive` 0.73 vs 0.79 (range 0.08–1.00 across missions — wide live-firefight tail!), `dAlive` 0.22 vs 0.21, `aObjArr` 0.07 vs 0.04.

### Secondary & real-terrain baseline highlights (`0aa4540` A/A)

- **VR Defended Village (`village_24v24`, 4 pairs):** tighter corridors produce lower concurrent motion (`aSync4` 0.03, `aConcFwd` 0.92–1.03, `aFwdM` 36–46 m), higher laggards (`aLagFrac` 0.13–0.18), higher casualties (`aAlive` 0.48–0.65), and `blindSt` 0.10–0.13.
- **Altis Sofia Defended Village (`altis_village_24v24`, 4 pairs):** real Mediterranean town geometry sharply exposes blind cover and street laggards — `blindSt` **0.38–0.43**, `blind12` **0.41–0.43**, `aLagFrac` **0.24–0.26**, `covAband` **48–51**, `regSightS` **31.6–32.0 s**, balanced survivors (`aAlive` 0.74–0.90 vs `dAlive` 0.67–0.73).
- **Waypointless Shifting Opponent (`waypointless_shift_24v24`, 4 pairs):** `aSustStp` 0.55–0.62, `blindSt` 0.24–0.27, `blind12` 0.27–0.29, `regSightS` 9.7–12.7 s, `regFireS` 9.6–13.3 s, `aStaleM` 0.06–0.07.
- **Route Edit (`route_edit_24v24`, 4 pairs):** `editPlan` **0.71–0.72**, `editGain` **+31.7 to +34.1 m**, `aStaleM` 0.06–0.10.
- **Focused quiet-turn control (`ctrl_quiet_turn`, 2 pairs):** `aSync4` 0.38–0.41, `aConcFwd` 3.0, `editPlan` **1.00**, `editGain` +58.5–62.3 m.

### v1.25 (`527e4d9`) contrast on common observables (`ab1-5ee648e53fa6`, 8 pairs, zero gameplay changes)

The benchmark clearly distinguishes `0aa4540` (base) from `527e4d9` (head) in **both** directions of the trade-off:
- **On `broken_ground_24v24` (4 balanced pairs, `0aa4540 -> 527e4d9`):**
  - v1.25 advances faster and more concurrently: `aSync4` `0.05 -> 0.12` (+0.07, 4/4+), `aConcFwd` `1.18 -> 1.75` (+0.57, 4/4+), `aFwdM` `49.4 -> 82.9 m` (+33.45 m, 4/4+), `aSlowGn` `43.3 -> 66.2 m` (+22.90 m, 4/4+), `aSustStp` `0.37 -> 0.29` (−0.07, 4/4−), `aObjArr` `0.00 -> 0.21` (+0.21, 4/4+), `blind12` `0.07 -> 0.01` (−0.06, 4/4−).
  - At the cost of worse laggards, weaker cover execution, more exposed idleness, and less useful fire from cover: `aLagFrac` `0.04 -> 0.12` (+0.08, 4/4+), `covPhysM` `0.81 -> 0.64` (−0.17, 4/4−), `covProtL` `0.89 -> 0.81` (−0.07, 3−/1=), `expIdle` `0.13 -> 0.16` (+0.03, 4/4+), `supRec` `0.20 -> 0.12` (−0.08, 4/4−), `covUseSh` `14.38 -> 8.62` (−5.75 rds/man, 4/4−), `covHitLk` `1.00 -> 0.73` (−0.28 hits/man, 4/4−), `srchTot` `413 -> 616` (+203).
- **On `route_edit_24v24` (4 balanced pairs, `0aa4540 -> 527e4d9`):**
  - v1.25 loses editable route obedience completely: `editPlan` **`0.58 -> 0.00`** (−0.58, 4/4−), `aStaleM` doubles **`0.06 -> 0.12`** (+0.06, 4/4+), `covAband` rises `21.8 -> 33.8` (+12.0, 4/4+), `covPhysM` drops `0.79 -> 0.61` (−0.17, 4/4−).

### Representative, bad-tail & misleading-metric sequences (verified in HTML replays)

- **Representative fight (Campaign A):** `ab1-f6daf224d7c9:s9:broken_ground_24v24_w:r5` (base, t≈55 s): `aFwdM = 81.7 m`, `protObs = 0.04`.
- **Bad tail (Campaign A):** `ab1-f6daf224d7c9:s8:broken_ground_24v24_e:r4` (base, t≈95 s): `aSustStp = 0.44`, `aSlowGn = 30.8 m`, 92% attacker casualties.
- **Misleading protection — blind fence (Campaign A):** `ab1-f6daf224d7c9:s2:broken_ground_24v24_e:r1` Soldier `#31` (head, squad 3, t≈91 s): screened **88%** of alive time yet blind stationary **61%** (longest bout **26.0 s**) with **0 useful cover shots**.
- **Misleading protection — Altis stone wall (Campaign C):** `ab1-f576564635a1:s3:altis_village_24v24_w:r2` Soldier `#1` (head, squad 0, t≈146 s): screened **100%** of alive time yet blind stationary **81%** (**71.5 s** continuous blind bout) with **0 useful cover shots**.
- **Misleading speed — laggard gap (Campaign A):** `ab1-f6daf224d7c9:s8:broken_ground_24v24_e:r4` Squad `A2_AssaultR` (head, t≈110 s): mean gain **48.3 m** vs slowest survivor **−44.6 m** (92.9 m gap, p90 spread 37.0 m).
- **Justified cover hold (Campaign A):** `ab1-f6daf224d7c9:s5:broken_ground_24v24_w:r3` Soldier `#18` (head, squad 2, t≈47 s): modest advance **40.2 m**, protected personal obs **26%**, **120 useful cover shots** (**6 enemy hits from cover**).

### Exact rerun commands for arbitrary refs (`0aa4540`, `codex/movement_fluidity`, `codex/successive_cover`, combined)

Run from a clean checkout of `codex/teamfight_benchmarks` (the fixtures stay fixed; substitute `<BASE>` and `<HEAD>` with any Git ref or commit SHA):

```bash
BASE=0aa4540434698e4d766aba5fb6b22267ba87d035
HEAD=codex/movement_fluidity   # or codex/successive_cover, or combined commit SHA

# 1. Priority 24v24 Broken Ground (10 balanced fresh pairs = 20 missions)
python3 tools/run_tests.py ab --base "$BASE" --head "$HEAD" \
  -k bench_teamfight --scenario broken_ground_24v24_w,broken_ground_24v24_e \
  --repeat 5 -j 4 --fresh-missions --randomize-order --order-seed 20261222

# 2. Secondary VR 24v24: Village, Waypointless Shift, Route Edit (4 balanced pairs each = 24 missions)
python3 tools/run_tests.py ab --base "$BASE" --head "$HEAD" \
  -k bench_teamfight \
  --scenario village_24v24_w,village_24v24_e,waypointless_shift_24v24_w,waypointless_shift_24v24_e,route_edit_24v24_w,route_edit_24v24_e \
  --repeat 2 -j 4 --fresh-missions --randomize-order --order-seed 20261223

# 3. Real-terrain Altis 24v24 Sofia Defended Village (4 balanced pairs = 8 missions, low concurrency)
python3 tools/run_tests.py ab --world Altis --base "$BASE" --head "$HEAD" \
  -k bench_teamfight_altis --scenario altis_village_24v24_w,altis_village_24v24_e \
  --repeat 2 -j 2 --fresh-missions --randomize-order --order-seed 20261224

# 4. Standard analyzer + paired mission-level analysis + offline HTML replay + raw validation
RUN_DIR=.hemttout/test/ab/<run_id>
AA_DIR=tmp/teamfight_evidence/runs/ab1-f6daf224d7c9
python3 tools/analyze_benchmarks.py "$RUN_DIR" --noise "$AA_DIR" --baseline 0aa4540 --report tmp/review.md
python3 tools/teamfight_analysis.py "$RUN_DIR" --report tmp/paired.md --json tmp/paired.json
python3 tools/teamfight_replay.py "$RUN_DIR" --out tmp/replay.html
python3 tools/teamfight_replay.py --validate tmp/replay.html "$RUN_DIR"
```

### Verification status

- **Tier 1**: `hemtt check` and `hemtt build --no-bin` pass cleanly (25 SQF files, 1 PBO, 0 warnings).
- **Tier 2 / offline**: `python3 tools/run_tests.py self-test` PASS; `python3 tools/test_analyze_benchmarks.py` 55/55 OK; `python3 tools/test_teamfight_tools.py -v` 5/5 OK (includes headless Node.js controller test and raw-data cross-check); `--validate` passed on all three generated HTML replays (`aa_broken_ground_24v24.html`, `contrast_0aa4540_vs_v125.html`, `secondary_vr_and_altis.html`), and Node.js controller validation passed on all three real replay payloads.
- **Tier 3 (`--hc`)**:
  - `python3 tools/run_tests.py --hc -j auto` (18 parallel shards on 12 cores, 251.2 s): 83/85 passed, 0 script errors, `test_hc_locality` passed; two timing-sensitive tests (`test_perception`, `test_cover_launch_waypoints`) failed under 18-shard CPU oversubscription.
  - Targeted re-run `python3 tools/run_tests.py --filter test_perception,test_cover_launch_waypoints -j 2` (43.8 s): 2/2 PASS, 0 script errors.
  - Full suite `python3 tools/run_tests.py --hc -j 8` (8 parallel shards, 241.6 s): **85/85 PASS**, 0 failed, 0 skipped, 0 script errors, `test_hc_locality` passed.

### Limitations & honest boundaries

- Dedicated-server headless runs only (`locSrv = 1.00`); no human playtest, no Zeus takeover, no JIP, no client rendering check.
- `allowFleeing 0` prevents native Arma fleeing from disabling bCombat mid-fight; fleeing would be an extra source of divergence in missions that leave default fleeing enabled.
- Native Arma FSM movement intent outside bCombat claims is unobservable (`expectedDestination` + `currentCommand` serve as explicit proxies).
- `supRec`, `blindSt`, and `aStaleM` are explicitly marked behavioral proxies; `covHitLk` captures impacts on enemy hitboxes rather than suppressive near-misses.
- Campaign C (Altis) and Campaign D (v1.25 contrast) use 4 balanced pairs per family (descriptive bootstrap intervals only); use `--repeat 5` (10 pairs) for decision-grade comparisons on candidate prototypes.
- No merge, release or integration into `master` has been performed; coordinator owns integration.

