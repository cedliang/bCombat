# Cover Participation Research

- **Status**: Complete (research branch `codex/cover_participation_research_gemini`, read-only on production code)
- **Executable baseline**: `e98f9f6af9529748967afd24addce7d7419d985a` (`e98f9f6`; docs-only branch base `cfe2799`)
- **Engine / Mods**: Arma 3 Dedicated Server `2.22.154089` x64 Linux, CBA `3.20.0.261124`, bCombat `1.26.0`
- **Probes & Readers**: [`docs/research/probes/cover_participation/`](probes/cover_participation/README.md)
- **Raw Artifacts & Index**: `tmp/cover_participation_research/` (`INDEX.md`, `catalog.csv`, `SHA256SUMS`, `results/figures/*.svg`)

---

## Executive Summary

| Question | Answer | Confidence |
| --- | --- | --- |
| Can existing 4 Hz benchmarks distinguish useful sheltered participation from blind inactivity? | **No.** `BCB_isExposed` suffers a severe squadmate "meat-shield" artifact (falsely marking `95.1%` of rear-row soldiers screened at `t=0` in `openVerified` and `27.5%` in `aj_diag`), and Arma 3's `targetKnowledge` `lastSeen` is refreshed by groupmates even while the soldier sits blind behind a 3.5 m concrete wall. | High (`32` v1.26 VR + `16` Altis + `64` new `e98f9f6` missions) |
| Does ~1 m behind the same wall change participation? | **Dramatically at rest, but initial cover dives cannot reliably land on that 0.3 m edge.** At a `Land_CncWall4_F`, `3 cm` inside the east corner yields `91.7%` torso protection and `36.5` bullet-clear sheltered shots; `0.30 m` inward drops to `0.0` shots and `36.1 s` quiet blind (`6/6`). Yet dispatching real cover moves to that exact corner fails `12/12` from behind (stops `1.94–1.99 m` short) and spills `0.85–0.89 m` outside laterally. | High (`38` missions, `352` lane-runs, light controls match) |
| Can an engaging spot vanish during per-object reduction before `Fight`/`Hold` scores engagement? | **Yes.** On stock Altis `Land_Stone_8mD_F`, `cover_eval_outdoor` picked blind full-height `stock_lee_2` (`sc=48.76–49.04`) and discarded participating low-height `stock_lee_0` (`sc=47.50–47.83`, `eng=Up/Middle`, `sc+engage=62.50–62.83`) before `cover_evaluate` saw it (`3/11` evals). On `>=5 m` walls, `_endMargin = 1.5 m` also removes 56% of wall width, and centerline `cover_spot_engage_stance` ignores the rifleman's `+11–15 cm` right-shoulder offset. | High (`154` live funnel audits) |
| Is native `AdjustL`/`AdjustR` (or `LeanLeft`/`LeanRight`) viable for AI cover peeking? | **No — definitive negative feasibility result.** `LeanLeft` is a no-op (`0.000 m`). `AdjustL`/`AdjustR` are **not in-place**: they step feet `0.22–0.56 m`, drift `0.18–0.46 m` irreversibly per cycle (`0.67–1.36 m` over 3 cycles), **bypass `disableAI "PATH"`, `disableAI "MOVE"`, and `doStop`**, stall subsequent `doMove` for **`5.3–8.1 s`** without exiting `Aadj...`, and fail `6/6` to clear a `1.0 m` wall inset. By contrast, a bounded `0.35 s` hop-style lateral step (`AmovPknlMrunSrasWrflDr` + brake) moves **`1.07 m` (`6/6`)**, yields `19.2/19.2` bullet-clear shots from a cover hold, and obeys later `doMove`. | High (`144` neutral runs detail+native + `102` combat runs) |
| What did reachable-cover selector `J` actually buy on `e98f9f6`? | More torso protection (`+2.01 s`, vs `−0.74 s` A/A) and slightly less exposed stationary time (`−0.74 s`), **with zero gain in protected personal sight (`+0.01 s`) and `0.00` bullet-clear sheltered shots in both A and J (`0/240` actors)**. Almost all extra shelter went to silent waiting (`+1.09 s` under fire, `+0.54 s` quiet blind, `+0.43 s` quiet blind during a 10 s lull); `5/12` (`42%`) of J-addition actors fired zero rounds afterward (`30/54 = 56%` in v1.26). | High (`12` `e98f9f6` missions, `288` actors + `48` v1.26 missions) |

**Decision guidance**: Do **not** implement `AdjustL`/`AdjustR` peeking, do **not** shrink `_endMargin` blindly before landing dispersion is controlled, and do **not** prioritize selector `J` ahead of post-arrival cover participation. **Intervene first on deliberate post-arrival corner / raised-cover participation from owned cover holds** — treating a bounded `~1.0 m` corner peek-out step (or vertical observation peek behind raised cover) as the soldier's next utility-compared micro-tactical action once safely in cover, rather than trying to hit a 30 cm sweet spot during a high-speed dive under fire.

**Scope & limits**: All new measurements are dedicated-server VR experiments on `e98f9f6` with invulnerable actors (`allowDamage false`) to avoid survival-bias censoring; lethality, player perception of animation smoothness, and dense urban multi-story interiors remain human playtest questions (Section 6.5). Production code (`addons/`), the test harness (`tools/`), `docs/decision_roadmap.md`, `docs/workpad/`, and all prior research pins remain untouched.

---

## 1. Part 1 — Establishing a Useful Measurement

### 1.1 Audit of Existing Benchmarks and Saved v1.26 Traces

We audited the stock benchmark suite (`bench_cover_intents.sqf`, `bench_advance.sqf`, `bench_lull.sqf`, `bench_halt_cover.sqf`) and ran a retrospective participation analyzer ([`audit_aj_traces.py`](probes/cover_participation/audit_aj_traces.py)) over all 48 saved v1.26 (`9ad144b`) missions in `tmp/reachable_cover_research/` (`32` VR missions in `openVerified`, `16` Altis missions in `gate`).

| Participation Dimension | Stock Benchmarks / Saved 4 Hz Traces | Gap Identified | Resolved by New 10 Hz Observer (`observer.sqf`) |
| --- | --- | --- | --- |
| 1. Actual protection during encounter | `BCB_isExposed` single-ray chest check (`maxResults=1`, no person filter) | **Meat-shield defect**: squadmates count as hard cover (`487/512 = 95.1%` rear-row actors marked screened at `t=0` in open VR ground in `openVerified`; `44/160 = 27.5%` in `aj_diag`). Single chest height hides low/partial cover. | Non-person 3-height `FIRE`/`GEOM` rays (`0.60 m` low, `aimPos` torso, `eyePos` head; `maxResults=4`, `CAManBase` filtered out) + legacy `BCB_isExposed` logged alongside for calibration. |
| 2. Exposed stationary time | Reconstructable from 4 Hz `live` (`exposed && speed < 0.3`) | Inflated/deflated by meat-shield screening and 0.25 s cadence. | Exact 10 Hz non-person `exp_still_s` + `max_exp_still_s` streak. |
| 3. Time to first protection anywhere | Collapsed to `0.0 s` median in `openVerified` due to `t=0` meat-shield. | Could not separate open spawn from reaching real cover. | `t_first_low_s`, `t_first_torso_s`, and `t_first_sust_torso_s` (sustained ≥ 1.0 s non-person cover). |
| 4. Protected while maintaining fresh personal info | Not recorded. | **Engine discovery (`e98f9f6`)**: `targetKnowledge` element 2 (`lastSeen`) is continuously refreshed by groupmates who have LOS even while the subject sits blind (`eyeVis = 0`) behind a 3.5 m wall. | Logs BOTH `torso_tk5_s` (`targetKnowledge` `seenAge <= 5 s`) AND strictly personal `torso_eye5_s` (own `eyeVis > 0.5` within last 5 s) + `torso_live_eye_s`. |
| 5. Actual useful responses from shelter | Only `fired` timestamp joined to nearest 4 Hz `live` sample. | Cannot tell if bullets hit the wall 0.5 m ahead or cleared past cover; cannot tell exposed vs partially sheltered stance at shot time. | `FiredMan` logs exact projectile-line 3.0 m clearance (`getPosASL _proj` along `velocity _proj`), 3-height protection at shot instant, `eyeVis`, `owner_holds`, and active task. |
| 6. Lost participation while contact remains relevant | `silent_under_pressure` vs `silent_unexplained` only via `Suppressed` EHs. | Continuous invulnerable enemy fire in `openVerified` made blind soldiers appear "under pressure" for 12–16 s; slow `bcombat_suppression_level` decay masks quiet lulls. | Separates `torso_sup_wait_s` (actual incoming bullet pass within 3 s) from `torso_qblind_eye_s` (protected, own eye stale > 5 s, no shot, no pass in 3 s). |
| 7. Re-engagement after sight loss | Not recorded. | No per-soldier visual line or sight-loss episode tracking. | Tracks `sight_losses`, `reengaged`, `reengage_med_s`, and `brief_peeks` (≤ 4 s excursions with sight/shot returning to cover). |
| 8. Response to lull, changed contact or order | Only `bench_lull` has a static lull; `openVerified` has continuous fire and fixed enemies. | Could not separate justified caution under fire from blind stalling during quiet or flanking. | Controlled multi-phase encounters: active fire → silent lull (`BLUE`) → shifted contact (`+18–22 m`) → enemy removed + mission `doMove` / leader advance. |
| 9. Movement & formation after release | `owner` release reason + `gap` at 4 Hz. | Post-release displacement after explicit order or leader move not measured in single-wall settings. | Logs `rel_why`, `post_order_disp3_s` (time to move 3 m after order/leader move), `post_end_adv_m`, and endpoint formation slot `gap`. |

### 1.2 Two Engine Measurement Traps Confirmed Experimentally

1. **The `BCB_isExposed` meat-shield artifact**: `tools/test_harness/bcombat_test.VR/bench/helpers.sqf:74-79` casts `lineIntersectsSurfaces [eyePos _shooter, _target, _unit, _shooter, true, 1, "FIRE", "GEOM"]` with `maxResults = 1` and ignores only `_unit` and `_shooter`. Any intervening squadmate returns a hit and marks the rear soldier "screened" in completely open terrain. In saved v1.26 `openVerified`, front-row roles `0–1` were `0/256` screened at `t=0` while rear-row roles `2–5` were **`487/512` (`95.1%`)** falsely screened at `t=0`. In our `e98f9f6` `aj_diag` + `aj_diag_aa` missions (`240` detailed actors against 3 spread East shooters), non-person rays recorded `0/80` front and `0/160` rear protected at `t=0`, whereas legacy `BCB_isExposed` falsely marked **`44/160` (`27.5%`)** rear-row soldiers protected at `t=0`.
2. **Group-shared `targetKnowledge` `lastSeen` inflation**: Arma 3 (`2.22.154089`) populates `_u targetKnowledge _e` element 2 (`lastSeen`) from groupmates' visual sightings even when `_u` has `checkVisibility = 0.0` behind a solid 3.47 m concrete wall. In `aj_diag`, Arm J gained **`+2.59 s`** of `torso_tk5_s` (`5.29 → 7.88 s`) over Arm A while gaining **`+0.01 s`** of strictly personal `torso_eye5_s` (`3.27 → 3.28 s`). Measuring `targetKnowledge` alone mistakes a squadmate's line of sight for personal situational awareness from shelter.

### 1.3 Observer-Effect Controls & Sampling Integrity

Our opt-in observer ([`observer.sqf`](probes/cover_participation/observer.sqf)) is strictly read-only: it never calls `reveal`, `doWatch`, `doTarget`, or mutates bCombat variables. Every panel was paired with `--light` observer-effect controls (disabling 10 Hz raycasts and hooks, recording only endpoints and `FiredMan`/`Suppressed` EHs). In `same_wall_rest`, light controls matched detail runs tightly across all 9 lanes (e.g., `full_edge`: `48.5 [44–53]` light vs `45.8 [36–52]` detail; `full_shadow_35` / `full_mid_1m` / `full_stock_15m`: `0.0` light vs `0.0–5.0` detail; `exposed_ctrl`: `53.5` vs `54.0`). In `same_wall_matched`, light controls preserved the exact rank ordering (`rear_stone_edge205` `29.0` vs `33.8`, `side_full_edge265` `18.0` vs `17.3`, `side_full_stock115` `4.0` vs `5.2`). All 64 new `e98f9f6` missions passed with **zero RPT script errors/warnings** and **zero cross-lane isolation leaks** (`hearing=0 assignedTarget=0 suppressed=0 hit=0`).

---

## 2. Part 2 — The Same-Wall Experiment (`e98f9f6`)

All Part 2 experiments ran on `e98f9f6` across 38 validated VR missions (`352` lane-runs, `154` live candidate funnel audits). Solid raised cover (`h = 1.14 m`, zero under-gap) was constructed using a single `Land_Stone_4m_F` (`h = 1.79 m`, buried `0.66 m` base) placed at `dz = -0.65 m` — avoiding a pilot artifact where a floating `Land_BagFence_Long_F` at `dz = +0.25 m` allowed prone rifles to clear under the gap while blocking prone eyes.

### 2.1 At Rest Behind the Same Wall (`same_wall_rest`, `n=6` + `n=2` light)

Soldiers stood/crouched behind the same obstacle facing a live opponent `80 m` north across four controlled phases: `0–16 s` active fire (`YELLOW`), `16–26 s` silent lull (`BLUE`), `26–36 s` contact shifted `+18 m` east (`YELLOW`), and `36–48 s` opponent removed + mission `doMove [15, 20, 0]` at `38 s`.

```
  East corner of Land_CncWall4_F (dx = 5.36 m, hx = 2.68 m, h = 3.47 m)
  Threat 80 m North (y = +80)
          |
  [=================== WALL (x = -2.68 .. +2.68, y = 0) ===================]
                          ^        ^         ^     ^
                     x=1.15   x=1.65    x=2.35  x=2.65  (all y = -1.37)
                   stock_15m  mid_1m   shadow_35  edge
                    0.0 clr   0.0 clr   0.0 clr  36.5 clr shots!
                   31.5s bld 32.3s bld 36.1s bld  1.4s bld
```

| Lane (`n=6`, 36.1 s live) | Offset from East Edge | Low Prot (s) | Torso Prot (s) | Exp Still (s) | Prot + Own Eye ≤5s (s) | Quiet Blind (s) | Total Shots (min–max) | Bullet-Clear Sheltered Shots | Lull Clear | Shift Clear | `doMove` 3 m (s) | Light Control Shots (`n=2`) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `0: full_edge` | `-0.03 m` (`x=2.65`) | 31.7 | 33.1 | 3.0 | **28.1** | **1.4** | **45.8** (36–52) | **36.5** | 9.5 | 2.3 | 2.5 (6/6) | 48.5 [44–53] |
| `3: full_shadow_35` | `-0.33 m` (`x=2.35`) | 36.1 | 36.1 | 0.0 | **0.0** | **36.1** | **0.0** (0–0) | **0.0** | 0.0 | 0.0 | 3.0 (6/6) | 0.0 [0–0] |
| `1: full_mid_1m` | `-1.03 m` (`x=1.65`) | 35.9 | 35.9 | 0.2 | 2.8 | 32.3 | 0.7 (0–4) | **0.0** | 0.0 | 0.2 | 2.7 (6/6) | 0.0 [0–0] |
| `2: full_stock_15m` | `-1.53 m` (`x=1.15`) | 35.7 | 35.7 | 0.4 | 1.9 | 31.5 | 5.0 (0–30)* | **0.0** | 0.0 | 0.0 | 2.7 (6/6) | 0.0 [0–0] |
| `4: raised_edge` (`1.14 m`) | `-0.05 m` (`x=2.05`) | 34.1 | 18.9 | 17.2 | 15.5 | 1.9 | 46.3 (44–50) | **39.8** | 10.7 | 2.2 | 2.4 (6/6) | 45.0 [44–46] |
| `5: raised_mid_1m` (`1.14 m`) | `-1.05 m` (`x=1.05`) | 35.3 | 26.2 | 9.6 | 10.3 | 10.8 | 21.2 (11–33) | **12.5** | 0.0 | 0.2 | 2.6 (6/6) | 24.5 [15–34] |
| `6: low_edge` (`0.87 m`) | `-0.04 m` (`x=1.52`) | 33.5 | 17.8 | 17.7 | 16.5 | 0.0 | 45.0 (33–59) | **37.8** | 10.2 | 5.5 | 3.1 (6/6) | 46.5 [43–50] |
| `7: low_mid_1m` (`0.87 m`) | `-1.04 m` (`x=0.52`) | 34.0 | 21.6 | 12.8 | 18.6 | 0.6 | 28.3 (22–35) | **27.0** | 6.0 | 2.2 | 2.7 (6/6) | 28.5 [23–34] |
| `8: exposed_ctrl` | no wall | 0.0 | 0.0 | 35.4 | 0.0 | 0.0 | 54.0 (50–60) | 0.0 | 5.8 | 15.7 | 3.5 (6/6) | 53.5 [53–54] |

*\*In `full_stock_15m`, 5/6 repeats fired 0 rounds; 1/6 repeat walked out exposed after contact shifted and fired 30 exposed rounds (`0` sheltered).*

**Key physics behind the 0.30 m cliff**: Measured in `calibrate-01.rpt`, a standing Arma 3 rifleman's eye sits `[+0.148, +0.348, 1.529] m` right/forward/up of feet; crouched sits `[+0.107, +0.362, 1.048] m` right of feet, and the rifle barrel sits slightly further right. At `x = 2.65` behind a `2.68 m` half-width wall, the soldier's torso and legs stay behind concrete (`91.7%` torso-protected) while his right-offset eye and barrel clear the corner cleanly (`36.5` bullet-clear sheltered shots). Just `0.30 m` left (`x = 2.35`), eye and barrel sit behind solid concrete (`0/6` sight, `0/6` shots). Behind raised (`1.14 m`) and low (`0.87 m`) walls, bCombat's vertical posture (`task_fire_update_peek`) already keeps soldiers participating `1.0 m` inward (`12.5` and `27.0` clear sheltered shots), though edge positions still double to triple volume and react better during lulls and contact shifts. All 54/54 soldiers obeyed the post-encounter `doMove` within `2.4–3.5 s`.

### 2.2 True Mission Restrictions (`same_wall_restrictions`, `n=4`, 30 s)

| Lane (`n=4`) | Restriction | Low Prot (s) | Torso Prot (s) | Prot + Own Eye ≤5s (s) | Quiet Blind (s) | Total Shots | Bullet-Clear Sheltered |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `0: full_edge_blue` | `combatMode "BLUE"` | 30.0 | 29.7 | 28.0 | 1.6 | **0.0** (4/4) | **0.0** |
| `1: full_edge_nopath` | `disableAI "PATH"` | 30.0 | 28.2 | 24.9 | 0.0 | 41.8 (30–53) | **33.2** |
| `2: full_deep_nopath` | `disableAI "PATH"` (1 m in) | 30.0 | 30.0 | 0.0 | 30.0 | **0.0** (4/4) | **0.0** |
| `3: full_edge_dostop` | Mission `doStop` | 30.0 | 27.4 | 26.1 | 0.0 | 50.8 (42–55) | **46.5** |
| `4: raised_mid_fixmid` | Fixed `setUnitPos "MIDDLE"` | 30.0 | 30.0 | 4.2 | 22.2 | 7.5 (0–30)* | **0.0** |
| `5: raised_mid_auto` | Unrestricted control | 29.3 | 20.3 | 10.9 | 7.1 | 15.5 (0–30) | **12.8** |
| `6: low_mid_fixdown` | Fixed `setUnitPos "DOWN"` | 30.0 | 30.0 | 0.0 | 30.0 | **0.0** (4/4) | **0.0** |
| `7: low_mid_auto` | Unrestricted control | 29.2 | 15.9 | 11.9 | 1.3 | 24.5 (17–32) | **22.8** |

*\*1/4 `raised_mid_fixmid` repeat fired 30 blocked rounds into the stone crest (`0` bullet-clear); `0/4` stood up.*

Every mission restriction held cleanly: `BLUE` fired zero rounds, `PATH`/`doStop` stayed pinned without blocking firing where sight existed, and fixed `MIDDLE`/`DOWN` prevented vertical stance overrides.

### 2.3 Where Opportunities Disappear During Candidate Generation and Per-Object Reduction (`same_wall_approach`, `n=6` hops ON + `n=6` hops OFF)

Our read-only funnel audit wrapped `bcombat_fnc_cover_eval_outdoor` across `154` live wall evaluations (`12` missions, soldiers starting in the open east of the wall with a blind prone leader at `[0, -12, 0]`):

1. **Stage 1 — Candidate generation (`_endMargin = 1.5 m`, `cover.sqf:566`)**: On any wall with `_maxDim >= 5 m` (`Land_CncWall4_F`, `Land_Stone_8m_F`, `Land_Stone_8mD_F`), lee candidates are clamped `1.50 m` inward from both ends (`x ∈ [-1.18, +1.18]` on `Land_CncWall4_F`), deleting `56%` of wall length including the entire near-corner firing zone (`x ∈ [2.35, 2.68]`).
2. **Stage 2 — Centerline engagement check (`cover_spot_engage_stance`, `cover.sqf:1129-1144`)**: Even when hypothetical near-end points (`probe_end_m010_E` at `x = 2.58`, where `same_wall_rest` produced `36.5` clear sheltered shots) are evaluated, `cover_spot_engage_stance` casts from `[pt.x, pt.y, z]` with zero lateral shoulder offset. Every protected point behind a uniform full wall therefore scores `eng = ""` (`0/53` full-wall evaluations found any engaging candidate).
3. **Stage 3 — Per-object reduction before `Fight`/`Hold` engagement scoring (`cover.sqf:720-729`)**: On heterogeneous single obstacles — demonstrated live on standard Altis damaged wall `Land_Stone_8mD_F` (`hold_damaged_8mD`, `3/11` evaluations across `3/12` missions) — `cover_eval_outdoor` picks one winner per object using cheap score alone (where `full` height enjoys a `+10` base bonus over `low`), discarding the participating low-height candidate before `cover_evaluate` can award the `+15` low-cover engagement bonus:
   - `run=9a204ad801f3-2` (hops ON, `t=4.19 s`): cheap winner `stock_lee_2` (`mx=-2.52, full, app=0, sc=48.76, eng=""`) **killed** `stock_lee_0` (`mx=-0.52, low, app=8, sc=47.50, eng="Up", Fight/Hold sc+engage=62.50` — **`+13.74` points higher**).
   - `run=8b4df356094f-1` (hops OFF, `t=4.25 s`): cheap winner `stock_lee_2` (`sc=49.04, eng=""`) **killed** `stock_lee_0` (`sc=47.83, eng="Up", sc+engage=62.83`).
   - `run=8b4df356094f-5` (hops OFF, `t=5.34 s`): cheap winner `stock_lee_2` (`sc=48.79, eng=""`) **killed** `stock_lee_0` (`sc=47.54, eng="Middle", sc+engage=62.54`).
   - *Nuance preserved*: In all 3 runs, live opponent fire arrived at `t=4.0 s` before the halt search ran, so the runtime intent at `t=4.19–5.34 s` was `evade` (which does not award the engage bonus). The read-only evaluator nonetheless establishes structurally that at the exact same position under `Fight` or `Hold`, per-object reduction destroys the `+13.75`-point winning participating candidate before `cover_evaluate` ever sees it.

Summary across approach lanes (`same_wall_approach`, `n=6` per mode):

| Lane | Mode | Torso Prot (s) | Exp Still (s) | Own Eye ≤5s (s) | Quiet Blind (s) | Shots | Bullet-Clear Sheltered | Stop Err (m) | Med Stop X (m) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `0: fight_full_sq` | hops ON | 25.7 | 4.0 | 4.9 | **19.0** | 5.5 | **0.0** | 0.92 | 2.15 |
| `0: fight_full_sq` | hops OFF | 21.2 | 7.2 | 10.0 | 9.7 | 16.7 | 7.3 | 1.44 | 2.57 |
| `1: fight_full_ang30` | hops ON | 25.6 | 4.2 | 5.1 | **19.2** | 7.0 | **0.0** | 1.50 | 1.39 |
| `2: fight_damaged_8mD` | hops ON | 13.9 | 16.6 | 11.9 | **0.0** | 30.2 | **22.0** | 0.42 | 2.54 |
| `3: fight_stone4m_sq` | hops ON | 25.3 | 3.6 | 7.9 | **14.2** | 7.8 | **0.0** | 1.98 | 1.64 |
| `4: hold_full_sq` | hops ON | 22.8 | 4.4 | 4.8 | **17.0** | 5.5 | **0.0** | 1.25 | 2.55 |
| `6: fight_raised` (`1.14 m`) | hops ON | 20.6 | 10.0 | 9.7 | 3.5 | 28.7 | **12.8** | 1.99 | 1.58 |
| `7: fight_low` (`0.87 m`) | hops ON | 19.6 | 11.1 | 17.6 | 0.5 | 29.2 | **27.5** | 0.17 | -0.93 |
| `8: evade_full_sq` | hops ON | 27.9 | 2.7 | 5.7 | **20.6** | 2.8 | **0.0** | 1.02 | 1.37 |

Notice the `fight_full_sq` hops OFF surprise: because native `doMove` stopped `1.44 m` short of `[1.18, -1.36]` on the approach from `[3.6, -4.5]`, `stop_x_med` accidentally landed at **`2.57 m`** (right on the corner!), producing `7.3` sheltered clear shots versus `0.0` with hops ON (`stop_x_med = 2.15 m`, deep blind)! That foreshadows the landing-precision findings in Section 2.4.

### 2.4 Matched Real Executions (`same_wall_matched`, `n=6` hops ON + `n=6` hops OFF + `n=2` light)

To test whether a hypothetically "better" corner spot actually works when executed through `bcombat_fnc_task_move_to_cover`, we dispatched matched pairs ~1 m apart on the same wall from identical starts (36 s live: active → lull → shifted contact → leader move):

| Lane (`n=6` each) | Goal `[x, y]` | Hops | Stop Err (m) [min–max] | Med Stop X | Torso Prot (s) | Exp Still (s) | Own Eye ≤5s (s) | Quiet Blind (s) | Shots | Bullet-Clear Sheltered | Light Shots (`n=2`) |
| --- | --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `0: rear_full_stock115` | `[1.15, -1.37]` | ON / OFF | `1.81` / `1.95` | `1.51` / `1.49` | 21.8 / 15.3 | 7.3 / 12.5 | 8.5 / 2.4 | 12.6 / 11.4 | 5.5 / 5.0 | **0.0 / 0.2** | 6.5 |
| `1: rear_full_mid165` | `[1.65, -1.37]` | ON / OFF | `1.82` / `1.93` | `1.54` / `1.54` | 24.0 / 22.0 | 7.9 / 10.0 | 6.5 / 6.8 | 17.1 / 14.6 | 6.0 / 6.2 | **0.3 / 2.7** | 6.0 |
| `2: rear_full_edge265` | `[2.65, -1.37]` | ON / OFF | **`1.94` / `1.99`** | **`1.46` / `1.76`** | 29.6 / 23.1 | 2.3 / 8.6 | 6.9 / 2.9 | **22.6 / 20.1** | 1.2 / 1.3 | **0.0 / 0.0** | 8.0 |
| `3: side_full_stock115` | `[1.15, -1.37]` | ON / OFF | `1.29` / `1.28` | `2.30` / `2.47` | 24.2 / 24.5 | 5.4 / 6.4 | 6.7 / 7.3 | 16.3 / 17.1 | 5.2 / 7.3 | **0.0 / 0.0** | 4.0 |
| `4: side_full_inset215` | `[2.15, -1.37]` | ON / OFF | `0.51` / `0.79` | `2.49` / `2.93` | 26.5 / 25.2 | **5.1** / 7.9 | 8.8 / 11.5 | 16.0 / 8.8 | 5.8 / 17.8 | 1.2 / 4.7 | 4.0 |
| `5: side_full_edge265` | `[2.65, -1.37]` | ON / OFF | `0.89` / `0.85` | **`3.55` / `3.50`** | 22.1 / 23.6 | **12.0 / 9.9** | 5.9 / 8.8 | 15.5 / 11.6 | 17.3 / 18.7 | **0.0 / 5.0** | 18.0 |
| `6: rear_stone_mid105` | `[1.05, -1.10]` | ON / OFF | `0.97` / `0.94` | `2.07` / `1.97` | 26.5 / 26.6 | 6.2 / 6.7 | 6.8 / 9.5 | 18.1 / 16.3 | 4.7 / 9.2 | **0.0 / 5.8** | 16.0 |
| `7: rear_stone_edge205` | `[2.05, -1.10]` | ON / OFF | **`0.29`** / `0.78` | **`2.14`** / `2.48` | 27.5 / 21.8 | **6.6** / 12.8 | **16.2** / 8.1 | **5.7** / 11.5 | **33.8** / 23.2 | **16.0 / 4.2** | 29.0 |
| `8: rear_raised_mid105` | `[1.05, -1.10]` | ON / OFF | `1.10` / `0.96` | `2.01` / `2.02` | 27.6 / 26.0 | 6.7 / 7.7 | 12.9 / 12.2 | 5.9 / 5.5 | 16.3 / 18.8 | **8.2 / 9.3** | 29.5 |
| `9: rear_raised_edge205` | `[2.05, -1.10]` | ON / OFF | `0.82` / `0.86` | `2.71` / `2.85` | 23.1 / 19.3 | 11.6 / 14.6 | 8.6 / 6.4 | 8.7 / 6.5 | 27.3 / 26.3 | 9.2 / 0.2 | 20.5 |

**Three critical findings from matched executions**:

1. **Hypothetical edge scores fail in execution when arrival tolerance is `0.5–2.0 m`**:
   - From behind (`rear_full_edge265`), `task_move_to_cover` stopped `1.94–1.99 m` short of `[2.65, -1.37]` (`stop_x_med = 1.46–1.76 m`) in **12/12 runs** (both hops ON and OFF!) because its early-arrival check triggers as soon as the soldier is already shielded behind the wall (`y ≈ -2.7 m`), leaving him `22.6 s` quiet blind (`0.0` sheltered shots).
   - From outside laterally (`side_full_edge265`), stopping `0.85–0.89 m` short left the soldier at **`x = 3.50–3.55 m`** — **`0.85 m` OUTSIDE the wall (`hx = 2.68 m`)**, exposed for `10–12 s`! That directly confirms why `cover.sqf:563-566` originally added `_endMargin = 1.5 m`.
2. **When direct hop DOES have a clean line to a near-corner point (`rear_stone_edge205`), it beats native `doMove` decisively**: `err = 0.29 m` vs `0.78 m`, half the exposed stationary time (`6.6 s` vs `12.8 s`), double the protected fresh eye time (`16.2 s` vs `8.1 s`), and **nearly 4× more bullet-clear sheltered shots (`16.0` vs `4.2`)**.
3. **Architectural lesson**: A 30 cm corner firing window is narrower than the `0.5–2.0 m` stopping tolerance of an emergency dive into cover. **Do not shrink `_endMargin` blindly**; instead, let the emergency dive get the soldier safely into shelter first, and then play the corner deliberately from the hold.

### 2.5 Representative Individual Timelines (Part 2)

**Timeline 1 — Same wall, 1.00 m apart at rest** (`same_wall_rest-01.rpt`, `4ac1d8113184-1`, `Land_CncWall4_F`):
- **`0: full_edge` (`[2.65, -1.37]`)**: Starts prone at `t=0.00 s` (`prot=[1,1,0], vis=1.0`), opens fire at `t=0.23 s`, rises to crouch at `t=0.53 s` (`prot=[1,1,0]`, torso/legs behind concrete, head/barrel clearing the corner), and delivers **26 bullet-clear sheltered shots** during `t=0.23–25.82 s` across active fire and lull while `cover_choose` repeatedly selects `stay(65)`. When contact shifts `+18 m` east at `t=26.0 s`, he briefly takes a small cover adjustment, re-engages (`10` more clear shots `t=29.0–35.8 s`), and immediately obeys `doMove [15, 20]` at `t=38.0 s`, reaching `[12.8, 9.0]` by `t=47.3 s`.
- **`1: full_mid_1m` (`[1.65, -1.37]`, exactly 1.00 m west)**: Sits prone at `[1.57, -1.29]` with `prot=[1,1,1], vis=0.0, seenAge=-1` for the **entire 36.0 s** across active fire, lull, and shifted contact — **0 shots, 0 tasks, 0 personal sightings** — then stands up cleanly at `t=38.9 s` when `doMove` arrives and reaches `[13.3, 18.5]` by `t=47.5 s`.

**Timeline 2 — Why an edge goal fails on approach vs succeeds with clean hop landing** (`same_wall_matched-01.rpt`, `528b088e3c21-1`, hops ON):
- **`2: rear_full_edge265` (goal `[2.65, -1.37]`)**: Starts `[1.39, -3.95]` (`prot=[1,1,1]`), runs `doMove` (`no room to blend`), enters `STOP` hold **at `t=0.36 s` at `[1.39, -2.74]`** (`1.94 m` short!). Drops prone blind until `threat lost` releases him at `t=9.75 s`. Walking back to leader carries him exposed around the corner at `t=12.63 s` (`[3.36, -0.79], prot=[0,0,0]`), triggering an `evade` hop back behind the wall to `[2.36, -2.02]` where he sits **blind (`vis=0`, 0 shots)** through lull and contact shift until `t=32.19 s`.
- **`7: rear_stone_edge205` (goal `[2.05, -1.10]` on `Land_Stone_4m_F`)**: Direct hop lands at `[1.98, -1.01]` (`0.11 m` error!). Fires sheltered rounds through `t=6–16.8 s`, holds quietly during the `18–28 s` lull, immediately spots the shifted `+18 m` east opponent at `t=28.02 s` (`vis=0.893`) and fires **7 clear shots (`t=28.38–32.0 s`)**; when `max hold reached` fires at `t=32.26 s`, incoming fire triggers a `2 m` direct hop deeper behind the stone wall (`[0.90, -1.02]`), releasing cleanly at `t=41.65 s` (`threat lost`) after enemy removal.

---

## 3. Part 3 — Native Posture and Small Adjustment Feasibility

### 3.1 Stock Configuration Verification

Extracting `addons/anims_f.pbo` from `bcombat_arma3_test` (`2.22.154089`) and derapifying `config/sdr/config.bin` (SHA-256 `0ab08c3770df227bcdf4485ca5b544bc14464d3bad9b27ddccd1f7f3516d970e`, matching `docs/workpad/prototypes.md`) confirmed:
- `RifleStandActions` / `RifleKneelActions` map `AdjustL`, `AdjustR`, `AdjustF`, `AdjustB` to `AadjPercMstpSrasWrflD{left,right,up,down}` and `AadjPknlMstpSrasWrflD{left,right,up,down}` (plus prone `AadjPpneMstpSrasWrflD{left,right}`), each with its own `collisionShape`, `adjstance`, and reverse `AdjustR`/`AdjustL` action back to `Amov...Dnon`.
- **No `LeanLeft`/`LeanRight` action exists** in `CfgMovesMaleSdr` (player leaning is a player-only bone blend `leanLRot`/`leanRRot`).

### 3.2 Part 3A — Stationary Neutral Mechanics (`posture_neutral`, `n=4` detail + `n=2` native, 20 Hz, 14 s)

**`detail` (bCombat `e98f9f6`) and `native` (unmodded Arma 3 `2.22.154089`) were bit-for-bit identical across all 24 lanes**, proving every defect below is a stock Arma 3 engine property:

| Lane (`n=4` detail / `n=2` native) | Lock / Event | Eye Shift Rel Feet `dX` (m) | World Eye `dX` (m) | Feet Shift Active (m) | End Feet Drift (m) | `doMove` Delay `tMove` (s) | Broke `Aadj`? | End Anim |
| --- | --- | ---: | ---: | ---: | ---: | ---: | :---: | --- |
| `0,1: ctrl_stand / crouch` | none | `0.000` | `0.000` | `0.000` | `0.000` | — | — | `amov...dnon` |
| `23: lean_action_L` (`LeanLeft`) | none | **`0.000`** | **`0.000`** | `0.000` | `0.000` | — | — | `amovpercm...dnon` |
| `2: actN_stand_L_rest` | restore `AdjustR` | `-0.192` | `-0.649` | **`0.488`** | **`0.399`** | — | yes | `amovpercm...dnon` |
| `3: actN_stand_R_rest` | restore `AdjustL` | `+0.118` | `+0.654` | **`0.557`** | **`0.455`** | — | yes | `amovpercm...dnon` |
| `4: actN_crouch_L_rest` | restore `AdjustR` | `-0.250` | `-0.521` | **`0.273`** | **`0.223`** | — | yes | `amovpknlm...dnon` |
| `5: actN_crouch_R_rest` | restore `AdjustL` | `+0.190` | `+0.397` | **`0.217`** | **`0.176`** | — | yes | `amovpknlm...dnon` |
| `9: actN_crouch_L_cyc3` | 3× adjust/restore | `-0.229` | `-0.499` | `0.273` | **`0.668`** (`0.223→0.445→0.668`) | — | yes | `amovpknlm...dnon` |
| `10: actN_stand_R_cyc3` | 3× adjust/restore | `+0.083` | `+0.619` | `0.557` | **`1.364`** (`0.455→0.910→1.364`) | — | yes | `amovpercm...dnon` |
| `11: actN_crouch_L_nopath` | `disableAI "PATH"` | `-0.287` | `-0.558` | **`0.273`** | **`0.223`** | — | yes | `amovpknlm...dnon` |
| `12: actN_crouch_L_nomove` | `disableAI "MOVE"` | `-0.208` | `-0.479` | **`0.273`** | **`0.223`** | — | yes | `amovpknlm...dnon` |
| `13: actN_crouch_L_dostop` | `doStop` | `-0.233` | `-0.504` | **`0.273`** | **`0.223`** | — | yes | `amovpknlm...dnon` |
| `6: actN_crouch_L_mv` | `doMove +12 m` | `-0.256` | `-0.527` | `0.273` | `10.99` | **`5.32 s`** | **NO** | **`aadjpknlm...dleft`** |
| `7: pmN_crouch_L_mv` | `doMove +12 m` | `-0.233` | `-0.504` | `0.273` | `10.98` | **`5.25 s`** | **NO** | **`aadjpknlm...dleft`** |
| `8: pmN_stand_R_mv` | `doMove +12 m` | `+0.085` | `+0.621` | `0.557` | `7.25` | **`8.04 s`** | **NO** | **`aadjpercmrun...right`** |
| `14: sw_crouch_L_mv` | `switchMove` + `doMove` | `-0.235` | `-0.235` | `0.000` | `11.33` | `1.20 s` | **NO** | **`aadjpknlm...dleft`** |
| `15: pmN_crouch_U_mv` | `Aadj...Dup` + `doMove` | `-0.008` (`+0.21 Z`) | `-0.007` | `0.017` | `8.96` | **`6.65 s`** | **NO** | **`aadjpknlmrun...up`** |
| `16: pmN_prone_L_rest` | `AadjPpne...Dleft` | `-0.777` (`+0.36 Z`) | `-1.219` | `0.456` | `0.077` | — | yes | `amovppnem...dnon` |
| `17: vert_crouch_up_mv` | `setUnitPosWeak "Up"` | `0.000` (`+0.48 Z`) | `0.000` | **`0.000`** | `11.82` | **`1.60 s`** | **YES** | `amovpknlm...dnon` |
| `18: step_wlkR_10s` | `Mwlk...Dr` 1.3 s | `+0.059` | `+0.909` | `0.850` | `1.136` | — | yes | `amovpknlm...dnon` |
| `19: step_runR_04s` | `Mrun...Dr` 0.45 s | `+0.116` | `+0.428` | `0.311` | `1.224` | — | yes | `amovpknlm...dnon` |
| `20: step_wlkR_nopath` | `Mwlk...Dr` + `PATH` lock | `+0.041` | `+0.935` | **`0.895`** | **`1.182`** | — | yes | `amovpknlm...dnon` |
| `21: domove_10m_lat` | `doMove +1.0 m` | `-0.103` | `+0.426` | `0.429` | `0.429` | — | yes | `amovpknlm...dnon` |
| `22: domove_15m_lat` | `doMove +1.5 m` | `-0.080` | `+1.139` | `1.016` | `1.016` | — | yes | `amovpknlm...dnon` |

**Four independent disqualifiers for `AdjustL`/`AdjustR` on AI**:
1. **Irreversible linear foot drift**: Entry root motion steps `0.273 m` (crouch) / `0.557 m` (stand), while reverse exit returns only `~0.05–0.10 m`. Three peek cycles drift **`0.668 m` (crouch)** and **`1.364 m` (stand)** — literally walking the soldier out from behind cover.
2. **Bypasses all mission movement locks**: `disableAI "PATH"`, `disableAI "MOVE"`, and `doStop` are completely ignored by `AdjustL`/`AdjustR` (and by raw `playMoveNow` walk steps). Any mechanism using them **requires full movement authority**.
3. **5.3–8.1 second `doMove` stall and permanent `Aadj` stickiness**: Issuing `doMove` to an AI in `Aadj...` stalls movement for `5.25–5.32 s` (crouch), `6.65 s` (high crouch), and `8.04–8.23 s` (standing) compared to `1.60 s` for `setUnitPosWeak "Up"` — and the soldier **never exits `Aadj...`** afterward, running in `aadj...mrun...` states even after reaching the destination!
4. **No true lean alternative**: `LeanLeft` does nothing (`0.000 m`); `switchMove` skips entry root motion (`0.000 m` feet) but still leaves the AI permanently stuck in `Aadj...` after `doMove` and teleports animation cleanly only without blend.

### 3.3 Part 3B — Combat Challenge Behind Full & Raised Walls (`posture_combat`, `n=6`, 24 s)

Soldiers started crouched behind a real wall with zero personal sight (`vis=0`, `seenAge=-1`, shared `reveal 1.5`, blind prone leader at `[0, -12]` with `enableAttack false`), received the adjustment at `t=3.0 s`, restored at `t=14.0 s` (for `AdjustR`/vertical), and received a mission `doMove +15 m` at `t=17.0 s`:

| Lane (`n=6`) | Geometry / Setup | Mechanism | `dx` (m) | Max Vis | Fresh Sight (s) | Shots (`3–14 s`) | Bullet-Clear Shots | Post-Order Move (m) |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `0: marg_free_ctrl` | Full `-0.30 m` / free | none | `0.00` | `0.00` | `0.0` | `0.0` | `0.0` | `4.79` |
| `1: marg_free_adjR_act` | Full `-0.30 m` / free | `AdjustR` crouch | `+0.21` | `1.00` | `6.2` | `6.7` | `6.7` | `7.26` |
| `2: marg_free_adjR_stand` | Full `-0.30 m` / free stand | `AdjustR` stand | `+0.49` | `1.00` | `4.4` | `2.0` | `2.0` | `8.01` |
| `3: marg_hold_ctrl` | Full `-0.30 m` / cover hold | none | `0.00` | `0.00` | `0.0` | `0.0` | `0.0` | `9.26` |
| `4: marg_hold_adjR_act` | Full `-0.30 m` / cover hold | `AdjustR` crouch | `+0.21` | `1.00` | `6.2` | `6.3` | `6.3` | `7.81` |
| `5: marg_hold_stepWlk` | Full `-0.30 m` / cover hold | `Mwlk...Dr` 1.0 s | `+0.97` | `1.00` | `9.5` | **`18.3`** | **`18.3`** | **`11.36`** |
| `6: marg_nopath_adjR` | Full `-0.30 m` / `PATH` lock | `AdjustR` crouch | **`+0.21`** | `1.00` | `6.1` | `6.7` | `6.7` | `0.00` |
| `7: marg_dostop_adjR` | Full `-0.30 m` / mission `doStop` | `AdjustR` crouch | **`+0.21`** | `1.00` | `5.2` | `6.3` | `6.3` | `0.00` |
| `8: deep_hold_ctrl` | Full **`-1.00 m`** / cover hold | none | `0.00` | `0.00` | `0.0` | **`0.0`** | **`0.0`** | `8.53` |
| `9: deep_hold_adjR_act` | Full **`-1.00 m`** / cover hold | `AdjustR` crouch | `+0.21` | **`0.00`** | **`0.0`** | **`0.0`** | **`0.0`** | `7.11` |
| `11: deep_hold_domove15` | Full **`-1.00 m`** / release+`doMove` | `doMove +1.5 m` | `+0.76` | `1.00` | `3.1` | `5.7` | `1.5` | `5.13` |
| `10: deep_hold_stepRun` | Full **`-1.00 m`** / cover hold | `Mrun...Dr` 0.45 s | `+1.48` | `1.00` | `10.3` | **`18.7`** | **`18.7`** | `8.79` |
| `12: deep_hold_hopStep` | Full **`-1.00 m`** / cover hold | hop-style `Mrun...Dr` 0.35 s | **`+1.07`** | **`1.00`** | **`10.3`** | **`19.2`** | **`19.2`** | `6.59` |
| `13: raised_hold_ctrl` | Raised `1.14 m` / cover hold | none | `0.00` | `0.00` | `8.4`* | **`0.0`** | **`0.0`** | `4.55` |
| `14: raised_hold_rawUp` | Raised `1.14 m` / cover hold | `setUnitPosWeak "Up"` | `+0.03` | `1.00` | `8.0` | `14.5` | `3.0` | `5.84` |
| `15: raised_hold_peekVar` | Raised `1.14 m` / cover hold | `bcombat_peek_stance="Up"` | `+0.02` | `0.67` | `9.0` | `11.0` | `3.5` | `7.76` |
| `16: raised_nopath_vertUp` | Raised `1.14 m` / `PATH` lock | `setUnitPosWeak "Up"` | `+0.02` | `0.50` | `9.5` | `8.3` | `1.8` | **`0.03`** |

*\*Note on raised cover `13–16`: `fresh` in `raised_hold_ctrl` reflects `targetKnowledge` freshness from the standing opponent at spawn; `visMax=0.0` and `0.0` shots confirm zero live sight. On `14–16`, `bcombat` maintenance returned soldiers back to crouched `"Middle"` within ~0.5–2 s on several repeats (and `15` only stood in `4/6` repeats while `16` stood in `3/6` repeats), and several standing shots clipped the `1.14 m` crest (`1.8–3.5` bullet-clear vs `8.3–14.5` total).*

**Timeline 3 — Deep cover hold: staying blind vs `AdjustR` vs `1.07 m` hop-style corner step** (`posture_combat-01.rpt`, `62bc3f410c0f-1`, all starting `[1.68, -1.55]`, `1.00 m` inside `Land_CncWall4_F`):
- **`8: deep_hold_ctrl`**: Remains crouched under `STOP` (`prot=[1,1,1], vis=0, seenAge=-1`) for `0–17 s`, **0 shots**, then releases cleanly on mission `doMove` at `t=17.01 s`, reaching `[14.4, -1.38]` by `t=23.7 s`.
- **`9: deep_hold_adjR_act`**: Triggers `AdjustR` at `t=3.02 s`, feet step `+0.21 m` to `[1.89, -1.62]` — **still `0.79 m` short of the wall corner (`vis=0`, `0 shots` for the entire `3–14 s` window)**. Restores `AdjustL` at `t=14.02 s` leaving `[1.85, -1.60]` (`+0.17 m` drift).
- **`12: deep_hold_hopStep`**: At `t=3.02 s`, briefly suppresses `MOVE`/`PATH` (exact `hop.sqf` pattern), runs `AmovPknlMrunSrasWrflDr` for `0.35 s`, brakes with `AmovPknlMstpSrasWrflDnon` and re-enables `MOVE`/`PATH`. Lands at **`[2.704 → 2.752, -1.553]` (`+1.072 m`, `6/6` identical to the millimetre!)** while `cmd=STOP` remains intact; acquires live personal sight at `t=3.71 s` (`seenAge=0.03, vis=1.0`), triggers `bcombat_fnc_task_fire` at `t=4.05 s`, delivers **19/19 bullet-clear shots (`t=4.05–16.64 s`)**, and releases cleanly on mission `doMove` at `t=17.01 s` (`[8.25, -1.67]` by `t=23.2 s`).

**Why this fits the maintainer's intent cleanly**: Peeking out from behind full cover does **not** require fragile reversible animation leans. A bounded `~1.0 m` hop-style corner step (stopping cleanly in normal crouch with zero `Aadj` stickiness) **is** a realistic, controllable micro-tactical next action — and because `deep_hold_domove15` stopped short at `+0.76 m` (`1.5` clear shots), an obstacle-checked short lateral step using existing `bcombat_fnc_hop_boxes_clear` + `AmovPknlMrunSrasWrflDr/Dl` outperforms native `doMove` on sub-1.5 m corner displacements!

---

## 4. Part 4 — Implications for Reachable Cover (v1.26 Retrospective + `e98f9f6` Diagnostic)

### 4.1 Retrospective Audit of Saved v1.26 (`9ad144b`) A/J Traces

Re-analyzing `tmp/reachable_cover_research/openVerified` (`32` VR missions: `8` each `lots_shadow0`, `lots_shadow1`, `lotsAA_shadow0`, `lotsAA_shadow1`, `96` actors/arm) and `gate` (`16` Altis missions, `96` actors/arm):

| Dataset (v1.26 `9ad144b`) | Arm / Diff | Exposed (s) | Exp Still (s) | Screened Still (s) | Sheltered Active (s) | Silent Under Fire (s) | Silent Unexplained (s) | Screened Shots | Goal Gain (m) | Holds Fired >0 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| `lots_shadow0` (8 msn) | A (`n=96`) | 38.63 | 25.08 | 18.03 | 3.94 | 12.81 | 0.64 | 1.53 | +5.51 | `17/88` (19%) |
| `lots_shadow0` (8 msn) | J (`n=96`) | 34.40 | 22.52 | 21.70 | 4.22 | 16.42 | 0.44 | 0.76 | +1.78 | `19/96` (20%) |
| `lots_shadow0` | **J − A** | **−4.23** | **−2.56** | **+3.67** | **+0.28** | **+3.61** | −0.21 | −0.77 | −3.73 | — |
| `lots_shadow1` (8 msn) | **J − A** | **−2.91** | **−3.17** | **+2.44** | **−0.14** | **+1.91** | +0.39 | −0.64 | −1.25 | `11/82` (13%) |
| `lotsAA_shadow0/1` | **A/A noise** | `+0.26 / +1.21` | `+1.07 / +2.02` | `−0.52 / −0.56` | `−0.64 / +0.44` | `−0.13 / −0.90` | `+0.17 / +0.29` | `−0.07 / −0.49` | `+1.27 / −0.98` | — |
| `streetGate` Altis (8 msn) | J / K (`n=96` ea) | 20.3 / 18.4 | 13.8 / 12.1 | 23.7 / 25.8 | 1.21 / 3.50 | 8.58 / 8.88 | **12.37 / 11.70** | 0.59 / 0.72 | +0.33 / +4.80 | `6/57` / `10/53` |
| `streetGateDamage` Altis | J / K (`n=96` ea) | 7.5 / 8.9 | 4.67 / 5.78 | 15.1 / 14.1 | 1.16 / 1.15 | 2.45 / 2.84 | **10.71 / 9.23** | 0.57 / 0.43 | +3.74 / +3.89 | `3/29` / `3/27` |

In v1.26 `openVerified`:
- Almost **100%** of J's extra screened stationary time (`+3.67 s` shadow0, `+2.44 s` shadow1) went into `silent_under_pressure` (`+3.61 s` / `+1.91 s`), while `sh_active_s` was flat (`+0.28 s` / `−0.14 s`, inside A/A noise).
- Across the **54 actual J additions** in `openVerified`, soldiers moved **backward** (`−4.81 m` for 15 Press-replaced and 12 Cover-replaced, `−5.47 m` for 27 light), and **`30/54` (`56%`) fired zero rounds** for the rest of the 60 s mission.
- In `lots_shadow0`, J's 96 holds ended via `max hold reached` (`53`), `censored` (`34`), `anchor too far` (`6`), `move ended` (`3`) — **`0` adaptive `threat lost` releases**.
- In Altis `streetGate` (real town geometry), **`11.7–12.4 s`** of sheltered time was **silent unexplained** (no passes, no shots), and only `16/110` (`14.5%`) cover holds fired a single round.

### 4.2 Bounded Diagnostic A vs J on Current Baseline `e98f9f6` (`aj_diag` & `aj_diag_aa`, `12` missions, `288` actors)

To resolve the 4 Hz ambiguity on current `e98f9f6` without rebasing J, [`j_overlay.sqf`](probes/cover_participation/j_overlay.sqf) ported J's exact 3-depth + `0.50 m` short-stop + single local end-box sweep into `scene_aj_diag.sqf` (exact `openVerified/lots` angled `Land_CncWall4_F` layout, paired A vs J within every mission across both mirror hands, `10 Hz` non-person observer, plus `26–36 s` silent lull, `36–46 s` `+22 m` shifted contact, and `46–56 s` enemy deletion):

| Metric (`e98f9f6`, 46 s live + 10 s post-end) | Arm A (`n=72`) | Arm J (`n=72`) | Paired `J − A` Mean [min, max] (`12` pairs) | Same-Build `A/A` Mean [min, max] (`8` pairs) |
| --- | ---: | ---: | ---: | ---: |
| **Torso protected (non-person, s)** | 8.27 | **10.28** | **`+2.01`** `[-5.07, +9.00]` (med `+2.65`) | `−0.74` `[-6.33, +3.79]` |
| Exposed stationary (s) | 21.88 | 21.14 | `−0.74` `[-7.11, +4.29]` | `+2.19` `[-2.70, +6.37]` |
| **Protected + fresh OWN eye ≤5s (s)** | 3.27 | **3.28** | **`+0.01`** `[-2.15, +1.33]` | `−0.10` `[-1.20, +1.17]` |
| Protected + group-shared `TK` ≤5s (s) | 5.29 | 7.88 | `+2.59` `[-4.06, +9.51]` *(group-sharing artifact!)* | `−0.27` `[-3.48, +2.35]` |
| Protected under live fire pass ≤3s (s) | 5.83 | 6.92 | `+1.09` `[-4.96, +7.06]` | `−0.80` `[-5.28, +2.76]` |
| **Protected + quiet blind (own eye, s)** | 1.42 | **1.97** | **`+0.54`** `[-2.17, +3.15]` | `−0.23` `[-2.17, +2.72]` |
| **Quiet blind during 10 s lull (s)** | 0.90 | **1.33** | **`+0.43`** `[-1.85, +2.17]` | `−0.49` `[-1.66, +1.10]` |
| **Bullet-clear sheltered shots** | **0.00** | **0.00** | **`+0.00`** `[0.00, 0.00]` | **`+0.00`** `[0.00, 0.00]` |
| Total shots (all exposed)* | 19.11 | 24.94 | `+5.83` `[-15.83, +18.83]` | `−0.56` `[-13.00, +18.67]` |
| Shots during cover holds (exposed/blind) | 2.10 | 3.26 | `+1.17` `[-6.50, +9.33]` | `−1.21` `[-8.50, +2.33]` |
| Lull advance (m, `26–36 s`) | +0.19 | −0.62 | `−0.80` `[-3.78, +2.68]` | `−0.69` `[-7.56, +4.49]` |
| Post-end advance (m, `46–56 s`) | +2.86 | +2.24 | `−0.62` `[-5.70, +3.49]` | `−0.93` `[-8.03, +9.16]` |
| Total advance at 56 s (m) | +11.15 | +10.66 | `−0.49` `[-10.54, +4.83]` | `−3.95` `[-17.31, +3.50]` |
| Cover holds (`n`, med dur, fired >0) | `43`, `15.7 s`, `9/43` (21%) | `42`, `17.4 s`, `11/42` (26%) | `max hold`: 17 vs 16; `censored`: 14 vs 17 | `60`, `9.3 s`, `6/60` (10%) |

*\*Preserved variance note: Total exposed rifle volume varies widely across seeds (`aj_diag` detail `+5.83` vs `aj_diag --light` `n=2` (`24` vs `24` actors) `A=32.08, J=15.96, diff=-16.12`). In sharp contrast, simultaneous protected personal observation (`+0.01 s`) and bullet-clear sheltered shots (`0.00` vs `0.00`) are invariant across every repeat.*

**J-addition cohort on `e98f9f6`**: `12` of `72` Arm J actors received `13` J additions (`0` local end-box rejections). Of those `12` actors, **`5/12` (`42%`) fired zero rounds afterward**, **`0/12` fired a single bullet-clear sheltered shot**, and mean total advance was `+6.16 m` (vs `+11.15 m` Arm A).

**Timeline 4 — The J-addition reality in two contrasting soldiers** (`p4_full/aj_diag-01-8d14013fa4f7/`):
- **Prolonged blind hold (`aj_diag-05.rpt`, `aid=11`, `J_s0_r1` AR)**: Advances to `y=19.14 m` firing `7` open shots; at `t=7.87 s`, **J adds `[-4.06, 9.75]` (`sc=47.76` vs `stock=0`)**, `10 m` backward. Direct hop is rejected (`man in the way`), so he runs exposed `6.3 s` backward (`sup 12→73`), arriving behind the wall at `[-4.67, 8.94]` at `t=14.21 s` (`prot=[1,1,1], vis=0`). He then sits crouched and **completely silent (`0` shots, `vis=0`, `0.0 m` moved)** through active fire (`14–26 s`), the entire **10 s silent lull (`26–36 s`, `sup` still `75→73`)**, the **10 s shifted contact (`36–46 s`)** — where `t=44.30 s` logs `OWNER retained via 'none' (squad stopped)` — and **remains held at `t=56.0 s`, 10 s after every enemy was deleted** (`42 s` continuous silent hold!).
- **Nuanced suppressive-fire case (`aj_diag-02.rpt`, `aid=12`, `J_s0_r2`)**: Receives J addition `[-4.06, 9.75]` (`sc=56.02` vs `stock=49.56`) at `t=5.84 s`, arrives at `[-3.73, 8.79]` at `t=10.25 s` (`prot=[1,1,1], vis=0`), stays silent `10–21 s`, then fires **11 blind suppressive rounds (`t=21.19–28.19 s`, `prot=[1,1,1], vis=0, bulletClr=1` — clearing the first 3 m past the angled wall edge without visual line to the target)** before `max hold reached` finally releases him.

### 4.3 Priority Order: Which Problem Deserves Intervention First?

1. **First — Post-arrival corner / raised-cover participation from owned cover holds**: Across both stock A and selector J, **0.00** bullet-clear sheltered shots occurred in `aj_diag`, and `74–87%` of cover holds fired zero rounds. Giving a soldier who is already safely in an owned cover hold a deliberate, bounded next action — a `~1.0 m` obstacle-checked lateral corner step (Part 3B) or vertical observation peek behind raised cover — fixes the primary participation bottleneck for *every* cover selector.
2. **Second — Cover-hold lull responsiveness & retention**: Even during a 10 s zero-fire lull (`aj_diag`) and after enemy removal (`J_s0_r1`), soldiers stayed pinned under `STOP` because suppression decays slowly (`75→73` over 10 s) and `squad stopped` extends blind holds.
3. **Third — Per-object candidate retention in `cover_eval_outdoor` for `Fight`/`Hold`**: Keeping up to two representatives per object (best `low` and best `full`) when `Fight`/`Hold` will score engagement is a small, clean, bounded fix that prevents blind full cover from silently destroying `+13.75`-point engaging low slots on heterogeneous obstacles (`Land_Stone_8mD_F`, ruins, stepped walls).
4. **Fourth — Landing precision & `_endMargin`**: Do **not** reduce `_endMargin = 1.5 m` in isolation; `same_wall_matched` proved `0.5–2.0 m` arrival dispersion makes aiming an initial emergency dive at a 30 cm wall corner either stop blind or spill exposed.
5. **Fifth — Reachable-cover selector `J`**: Useful *after* items 1–2 ensure that putting more soldiers behind full walls produces fighting positions rather than longer silent holds.

---

## 5. Recommendations

### 5.1 What Future Cover Benchmarks Should Measure

Every future cover/advance/lull benchmark should record a **vector of simultaneous and sequential metrics** (never collapsing them into one scalar):
1. **Non-person 3-height protection** (`low 0.60 m`, `torso aimPos`, `head eyePos` with `CAManBase` filtered out via `maxResults >= 4`) — replace or pair `BCB_isExposed` to eliminate the meat-shield artifact.
2. **Exposed stationary time & longest streak** (`!torsoProtected && speed < 0.3`).
3. **Time to first sustained real protection** (`≥ 1.0 s` non-person torso cover).
4. **Simultaneous protection + personal eye freshness (`torso_eye5_s`)** tracked *separately* from **`targetKnowledge` freshness (`torso_tk5_s`)** so group target-sharing cannot masquerade as personal observation.
5. **Actual projectile-line sheltered shots (`shots_shelter_clear`)** measured from `FiredMan`'s `_proj` position + velocity vector (`3.0 m` non-person ray) paired with `lowProtected == 1` and `eyeVis > 0.5`.
6. **Live-fire waiting vs quiet blind streaks** (`recent bullet pass ≤ 3 s` vs `stale personal eye & no recent pass/shot`), plus explicit **controlled lull, shifted contact, and post-order/leader-move displacement (`disp3_s`)**.
7. **Always include a `--light` observer-effect control** and **same-build A/A noise calibration** on multi-soldier scenarios.

### 5.2 Which Existing Mechanisms Already Work

- **Mission restriction guards** (`BLUE` hold-fire, `disableAI "PATH"`, mission `doStop`, fixed `MIDDLE`/`DOWN` stances) all held cleanly across `same_wall_restrictions` (`32/32` lane-runs).
- **Vertical firing peek (`bcombat_fnc_task_fire_update_peek`)** already delivers strong sheltered participation behind low (`0.87 m`, `27.0` clear sheltered shots 1 m inward) and solid raised (`1.14 m`, `12.5` clear sheltered shots 1 m inward) cover whenever `task_fire` is active and stance is unrestricted.
- **Direct hop precision on clean near-corner lines** (`rear_stone_edge205`: `0.29 m` stop error vs `0.78 m` native `doMove`, `16.0` vs `4.2` clear sheltered shots).
- **Post-encounter order responsiveness when not trapped in a retained hold** (`54/54` obeyed `doMove` within `2.4–3.5 s` in `same_wall_rest`).
- **Existing lateral peek search (`bcombat_fnc_cover_find_peek_pos`) and obstacle box sweep (`bcombat_fnc_hop_boxes_clear`)**: already provide perceived-anchor-only geometry and collision checks, ready to support a bounded corner micro-step.

### 5.3 Which Prototype / Behavioural Change Deserves the Next Experiment

**Smallest useful next experiment — "Owned-Hold Corner Micro-Step (`task_peek` from Cover Hold)"**:
- **Premise**: Once a soldier is already safely inside a bCombat-owned cover hold (`owner_holds == true`, `currentCommand == "STOP"`), has a known threat anchor (`age < 30 s`), low/moderate suppression (`level <= 45`, no bullet pass in last `2.5 s`), `may_open_fire`, `can_reposition`, no mission movement/stance lock, and **zero current muzzle/eye line** to the perceived threat anchor, allow the soldier's existing initiative/utility decision (`lib/initiative.sqf` / `lib/utility.sqf`) to compare **staying sheltered** against **taking ONE bounded `~0.8–1.2 m` lateral corner step** along the obstacle (or a brief vertical observation peek behind raised cover `1.0–1.35 m`).
- **Execution**: Reuse `bcombat_fnc_cover_find_peek_pos` extended with a shorter `1.0 m` step probe (`[1.0, 1.5, 2.5]`) and verify obstacle clearance with `bcombat_fnc_hop_boxes_clear` (plus floor & reservation checks). Execute sub-1.5 m shifts using the verified `0.35 s` hop-style lateral step (`disableAI "MOVE"/"PATH"` → `playMoveNow "AmovPknlMrunSrasWrflDr/Dl"` → brake `AmovPknlMstpSrasWrflDnon` → re-enable `MOVE`/`PATH` → update cover-hold anchor/position while keeping owned `STOP` or cleanly handing off to `task_fire`). No parallel peek controller; one movement owner (`bcombat_fnc_owner_may_act`), bounded retries with hysteresis, and immediate yield to incoming fire (`Evade`) or mission orders.
- **Measure**: Run `same_wall_approach`, `same_wall_matched`, and `aj_diag` A/B against `e98f9f6` — target outcome is a large jump in `torso_eye5_s` and `shots_shelter_clear` behind full walls with zero regression in `same_wall_restrictions`, zero increase in exposed stationary death-traps, and clean release after lull/contact end.

### 5.4 Is Native Lateral Posture Adjustment Viable?

**No.** `LeanLeft`/`LeanRight` do not work on AI (`0.000 m`), and `AdjustL`/`AdjustR` fail four hard criteria (irreversible `0.18–0.46 m`/cycle foot drift, bypassing `PATH`/`MOVE`/`doStop` locks, `5.3–8.1 s` `doMove` stall with permanent `Aadj` stickiness, and failure to clear a `1.0 m` full-wall inset). Stop exploring `Aadj...` animations for AI. Where a lateral corner adjustment *is* viable is a **bounded `~1.0 m` hop-style lateral crouch step** owned by the existing movement owner (`lib/owner.sqf`) and scored as a competing micro-tactical choice inside `lib/initiative.sqf` / `lib/utility.sqf` (never a parallel peek loop, and strictly gated by movement authority).

### 5.5 What Remains a Human Playtest Question

Automated headless VR tests cannot settle:
1. **Visual believability of a `0.35 s` lateral crouch run-step (`AmovPknlMrunSrasWrflDr/Dl`)** vs slower crouch walk (`AmovPknlMwlkSrasWrflDr`, `1.0 s`) at close range from a player's viewpoint (snappy tactical sidestep vs robotic twitch?).
2. **Casualty trade-off under lethal fire (`allowDamage true`)**: how aggressive a corner peek-out should be against lethal players/snipers — specifically the right suppression threshold and quiet delay before a soldier steps to the corner (`2.5 s` vs `5.0 s`) so soldiers feel bold and alive without feeding easy headshots.
3. **Dense urban & uneven terrain play** (Altis/Tanoa/Livonia compound doorways, sloping walls, rubble, multi-soldier corners) where two squadmates sharing one wall end could crowd each other if reservation spacing (`1.2–1.5 m`) is too tight.
4. **Perceived responsiveness during lulls and flanking**: whether releasing cover holds earlier on quiet lulls feels natural and cohesive with squad movement in real missions (Antistasi, Liberation, Zeus).

---

## 6. Verification & Reproducibility

- **Unit tests**: `python3 -B docs/research/probes/cover_participation/test_readers.py` — `5/5` passed.
- **Build & harness checks**: `hemtt check`, `hemtt build --no-bin`, `python3 tools/run_tests.py self-test`, `git diff --check`, and `git diff e98f9f6 -- addons tools` (empty — zero production/harness drift).
- **Raw artifacts**: All `64` validated `e98f9f6` RPT missions, `48` retrospective v1.26 audit outputs, CSV/JSON summaries, and `3` SVG figures are indexed with SHA-256 checksums in `tmp/cover_participation_research/INDEX.md` and `tmp/cover_participation_research/SHA256SUMS` (`384` files verified via `sha256sum -c`). Full replay commands are documented in [`docs/research/probes/cover_participation/README.md`](probes/cover_participation/README.md).
