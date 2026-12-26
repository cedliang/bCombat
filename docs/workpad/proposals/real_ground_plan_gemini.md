# Routines on real ground, and how often as a standing figure: Gemini's plan

**Unreviewed proposal.** Written by Gemini (neon, xhigh) on 26 December 2026, reading `master` at `bcd22aca` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** What to count first on real maps with no mod code changed, a taxonomy of places, scenes for the panel, the funnel as a table, quality beyond frequency, sample sizes, and a mission for a person to watch.

---

## Summary for the coordinator

Run a **three-part, no-mod-code measurement** on real maps before changing any behaviour, and repair the **funnel plumbing** before taking a baseline. Reading `addons/main/lib/corner.sqf`, `addons/main/lib/step.sqf`, `addons/main/lib/cover.sqf`, `addons/main/lib/action.sqf`, `tools/action_records.py`, and `tools/panel.py` shows that the 11% Altis edge rate in `docs/research/holds_and_places.md` is not purely a recogniser problem, and that current tooling cannot yet report a truthful routine funnel.

**Recommendation.**
1. **Count with the shipped code first**: probe Altis (seven varied sites), plus Malden and Stratis if the server loads them without extra content (`docs/plans/test_ground.md`), separating four losses: downrange occlusion, `cover.sqf` spot placement, `corner.sqf` recognition, and `step.sqf` execution on slopes and rubble.
2. **Fix the funnel reader and records before snapshotting a baseline**: teach `tools/action_records.py` to count `"up"` turns, `"first round"` legs, per-hold recognition, and `PEEK` looks; flush pending `PEEK` lines in `addons/main/lib/action.sqf`; and join observer `[BTF_EVT]` hits into a standing summary block in `tools/panel.py`.
3. **Add compact real-ground scenes instead of 24v24 Altis at 60 fps**: add a 12v12 sloped-town fight (`bench_town_altis`) and real-terrain structure lanes (`bench_corner_altis`) to `tools/panel.py`'s `STANDARD`, promote `bench_close_fight` into `STANDARD`, and move `fights30` to opt-in. Use **within-fight coin tosses** for quality/lethality and **panels** for frequency and harm.

**Three things most likely to go wrong.**
1. **Misdiagnosing rarity as a ray-recogniser problem** when `bcombat_fnc_cover_collect` (`addons/main/lib/cover.sqf`) excludes enterable houses from outdoor cover, keeps long-wall spots 1.5 m inside ends, and Sofia's 84% downrange screening cannot be cured locally.
2. **Unmeasured slope and rubble defects**: `bcombat_fnc_corner_at_edge` and `bcombat_fnc_corner_hope` drop `getTerrainHeightASL` on lateral offsets, `corner_covered` lets bushes mask real wall corners, and `step_lane` runs with `_boxes = false` while rejecting rubble at 0.3 m.
3. **Broken or starved standing metrics**: `tools/action_records.py` currently drops every `"up"` corner turn and ignores `PEEK` lines, while adding 24v24 Altis at 60 fps to `STANDARD` repeats a known CPU bottleneck (33 of 42 servers under 90% frame rate in `docs/workpad/workplan.md`).

---

## 1. What to count first, with no mod code changed

Existing evidence leaves a wide blind spot. `docs/research/holds_and_places.md` observed 40 fights in **one** flat Altis village (Sofia) using `docs/research/probes/holds_and_places/place.sqf` (`HP_measure`), not the shipped recogniser. `docs/research/probes/real_ground/survey.sqf` sampled six Altis sites, but called the research prototype `SCC_find` (`sc_corner.sqf`), never called `bcombat_fnc_corner_hope`, `bcombat_fnc_corner_offer`, or `bcombat_fnc_step_plan`, and never moved a soldier on real ground.

**Disagreement with the work plan.** In `docs/workpad/workplan.md` ("The next round, proposed 26 December" and "Queued, not started"), the real-ground count is framed around wall and house classes and whole versus broken ends. That is too narrow: it cannot tell whether routines are rare because (a) downrange buildings screen the enemy, (b) `bcombat_fnc_cover_collect` puts soldiers in the middle of walls or skips enterable house exteriors, (c) `bcombat_fnc_corner_find` / `corner_at_edge` fails on real geometry, or (d) `bcombat_fnc_step_start` fails on uneven terrain. Also, "How experiments are run" (rule 3) puts first-pass lanes at 2× speed; do **not** accelerate real-ground probes. `tools/AGENTS.md` limits acceleration to scenes cleared in `docs/research/benchmark_acceleration.md` (not read), `step.sqf` adapts to 0.1/0.2 s engine updates, and static real-ground surveys already finish in ~1 minute at 1× (`docs/research/probes/real_ground/README.md`: 0.05 server hours).

### Maps and structures

`docs/plans/test_ground.md` records that Altis, Stratis, Malden, Livonia, and Tanoa map files are present in the test volume, though only `VR` and `Altis` have `tools/test_harness/worlds/` templates and verified runs. First check with a 10-second boot probe whether `Malden` and `Stratis` load cleanly without extra DLC/licences (*unverified*; skip Livonia and Tanoa unless confirmed free of DLC locks).

- **Altis (required)**: seven sites (extending `docs/research/probes/real_ground/survey.sqf`): sloped town (Kavala hillside), flat village core (Sofia), village edge with broken compound walls and ruins (Kalochori or Oreokastro), stone-walled fields, forest, rocky slope, and an industrial/harbour compound (containers, chainlink fences, wrecks).
- **Malden and Stratis (if bootable)**: one sloped Mediterranean town with hedges/tight courtyards on Malden; one hillside military compound (H-barriers, bunkers, sandbags) and coastal town (Agia Marina) on Stratis.
- **Mission-placed structures**: on VR and on a 10–15° Altis slope, test sandbags, `Land_CncWall4_F`, H-barriers, cargo containers, stacked crates, wrecks, razor wire, camo nets, and `Land_i_House_Small_01_V1_F` at +0.10 m (engine fact recorded in `AGENTS.md` and `docs/research/probes/real_ground/README.md`: height 0 on level ground breaks routing in/out).

### Three probes, zero edits under `addons/`

1. **Static cover-to-corner decomposition** (extending `docs/research/probes/real_ground/survey.sqf`): 60 open spots per site × 4 bearings where an enemy could fire (plus a second unfiltered bearing set representing squad-reported enemies behind intermediate buildings). At each spot call shipped `bcombat_fnc_cover_collect` + `bcombat_fnc_cover_evaluate` (`addons/main/lib/cover.sqf`), then at the chosen spot call shipped `bcombat_fnc_corner_hope`, `bcombat_fnc_corner_offer`, and `bcombat_fnc_step_plan` (`addons/main/lib/corner.sqf`, `addons/main/lib/step.sqf`). To isolate causes without modifying the mod, the probe script itself also:
   - evaluates a shadow copy of `corner_at_edge` with `getTerrainHeightASL` applied to `_mid`, `_mine`, and `_along`, and a shadow copy with reduced standoff (`0.8 m` step-only) to quantify how many offers each fixes;
   - checks whether an enterable house wall lies nearer than the chosen cover (exposing `cover_collect`'s exclusion of enterable houses);
   - logs object kind/model, local terrain slope, distance from chosen spot to nearest real wall end, and exact refusal string.
2. **Real-ground step and lean execution probe** (standalone runner like `docs/research/probes/real_ground/passable.sqf`): at ~200 recognised corners from Probe 1 stratified by structure kind and slope (`0–5°`, `5–12°`, `12–20°`), place one rifleman under `STOP`, call `bcombat_fnc_step_start` to `anchor`, lean, step to `out`, and step back. Measure arrival share, final error, `"lean blocked"`, `"no start"`/`"no stop"`, `"solid"`/`"ledge"`, and frame-to-frame chest-ray wall clipping (as `bench_doorway.sqf` checks).
3. **Live fight dry run** (detached worktree, pattern of `docs/research/probes/holds_and_places/wire.py`): run 10 fights of `bench_teamfight_altis` at **30 fps** (avoiding the 60 fps saturation noted in `docs/workpad/workplan.md`) and 10 fights of a 12v12 sloped-town scene (Kavala) with `bcombat_dev_body = true`, `bcombat_dev_cover = true`, and `--action-records both --action-trace`. Log actual hold counts, `corner_offer` outcomes, seats, turns, and object kinds in live fighting.

### Results that would change the plan

- **If >40% of real-town covers fail with `"too far"` or `"no edge"` because `cover_collect` centred spots on long walls or ignored enterable house exteriors**: prioritise cover-slot generation and exposure-aware cover choice before refining corner rays.
- **If >70% of live holds across both flat Sofia and sloped Kavala still fail `"no line past the edge"` due to a second building downrange**: local sighting-only corners have a hard ceiling near 15–25%; revisit the maintainer's priority between overwatch at cover ends (`docs/plans/blind_hold_return.md`, decision 2) and blind-hold repositioning.
- **If Probe 1's terrain-snapped shadow recogniser or step-only standoff recovers >10 percentage points of corners**: fix `corner_at_edge` and `corner_hope` immediately before building a low-top routine.
- **If Probe 2 shows >5% wall/rubble clipping, >15% failed steps on slopes >10°, or >40% `"lean blocked"`**: harden `step.sqf` and `corner_ahead` on real terrain before raising routine frequency.

---

## 2. Taxonomy of fighting places on real ground, and how a ray recogniser fares

Every claim below is grounded in `bcombat_fnc_corner_find`, `bcombat_fnc_corner_at_edge`, `bcombat_fnc_corner_offer`, `bcombat_fnc_corner_hope`, `bcombat_fnc_corner_ray`, `bcombat_fnc_corner_covered`, and `bcombat_fnc_corner_line_open` (`addons/main/lib/corner.sqf`), `bcombat_fnc_is_hard_occluded` (`addons/main/lib/geometry.sqf`), `bcombat_fnc_step_lane` (`addons/main/lib/step.sqf`), and `bcombat_fnc_cover_collect` / `bcombat_fnc_cover_eval_outdoor` (`addons/main/lib/cover.sqf`).

| Place class | Share / evidence in repo | How current ray recogniser & step fare | Main failure modes |
| --- | --- | --- | --- |
| **Intact building outer corners** | 19% of Altis holds behind houses (`holds_and_places.md`); 393/395 clean anchors on VR placed houses (`step_and_corner.md`) | Strong on flat ground when soldier is near the edge | `cover_collect` skips enterable `House` objects for outdoor cover (`buildingPos 0 != 0` excluded at `cover.sqf`); porches/steps >0.35 m above terrain fail `"off terrain"` (`corner_offer`); narrow alleys break `bcombat_corner_standoffs` (`[1.3, 1.6, 1.9]`), causing `"no edge"` (16–20% in `real_ground/README.md`) |
| **Interiors, doorways, windows, porches** | 7–19% of chosen covers in Altis towns are building slots; 43–50% of next covers ahead lie under a roof (`real_ground/README.md`) | Refused or unsuitable | Upper floors and raised floors >0.35 m fail `"off terrain"`; rooms narrower than 1.3 m fail standoff; doorway fighting belongs to a separate indoor/opening routine |
| **Intact tall walls (≥1.4 m)** | Walls/fences are 54% of Altis village holds (`holds_and_places.md`) | Good at perpendicular ends within 2.2 m | Long walls (`≥5 m`) place spots ≥1.5 m inside ends (`_endMargin` in `cover_eval_outdoor`), often outside `bcombat_corner_catchment = 2.2` m; oblique walls (>~27° off square) shift the visual edge >0.5 m when stepping back to standoff, failing `_lo`/`_hi` (`"no edge"`) |
| **Low walls & barriers (0.7–1.2 m)** | 9–16% of Altis covers (`holds_and_places.md`, `real_ground/README.md`) | Correctly refused as corners (top ray at `1.1 m` misses) | Today `bcombat_fnc_cover_held` (described in `workplan.md`; `suppression.sqf` not read) lays holders prone behind <1.0 m cover 59% of the time; needs the low-top routine, not corner rays |
| **Broken / tapering wall ends & rubble** | Common in Altis villages; unmeasured separately | Poor | `corner_covered` (`[0.35, 0.75, 1.1]`) places `_edge` where wall drops below `1.1 m`. A 0.4–0.9 m rubble tail past `_edge` either blocks `corner_line_open` (which only searches `0.3–1.05 m` past `_edge`) or passes `corner_line_open` and hits `step_lane`'s `0.3 m` GEOM ray (`"no room to come out: solid"`). Standing on rubble >0.35 m above terrain fails `"off terrain"` |
| **Slopes, terraces, embankments** | Rocky slopes had 12% corners in `real_ground/README.md` | **Broken on cross-slopes** | `corner_at_edge` bisection 1, `_mine`, `_along` (bisection 2 and `_room` loop), and `corner_hope` never call `getTerrainHeightASL` on lateral offsets. On a 15–20° cross-slope, 2 m sideways shifts Z by 0.5–0.7 m: uphill rays dive into ground (false `"B"` or false `corner_shut` → `"no room to hide"`), downhill rays float over cover (`"no edge"`). `step_lane` also rejects >0.3 rise/run (~16.7°) as `"ledge"` |
| **Terrain crests / reverse slopes** | `bcombat_fnc_cover_find_defilade` (`cover.sqf`) | Unreliable / not a corner | `corner_ray` calls `lineIntersectsSurfaces` without `terrainIntersectASL` (unlike `bcombat_fnc_hard_occlusion_hit` in `geometry.sqf` and `HP_hit` in `place.sqf`; *unverified* whether `lineIntersectsSurfaces` hits terrain on 2.22). Crests are low-top positions, not corners |
| **Fences (wire, chainlink, wooden/metal slats)** | Bundled in Altis's 54% walls/fences; Altis fence ray normals erred by 23° at 0.15 m (`holds_and_places.md`) | Fragile | `corner_ray` uses `"FIRE", "VIEW"`, `is_hard_occluded` uses `"FIRE", "NONE"`, `step_lane` uses `"GEOM", "NONE"`. Wire fences (`Land_Net_Fence_4m_F`) rightly fail `step_lane` (`solid`) when blocking step-out, but slatted wooden/tin fences cause 2 cm bisection to oscillate between slat and gap, and pass `is_hard_occluded` if they carry FIRE LOD regardless of ballistic penetration (*unverified*) |
| **Vegetation (hedges, bushes, trees)** | 70 of 2,025 Altis holds (`holds_and_places.md`) | **Masks real corners beside bushes** | `corner_ray` (`"FIRE", "VIEW"`) counts bushes as `"B"`. Because `corner_find` takes only the *nearest* `"B"->"O"` transition (`exitWith`), a bush projecting past a stone wall moves `_edge` to the bush's outer fringe, where `is_hard_occluded` rejects `\bush\` as `"soft cover"`, hiding the solid wall edge behind it. Foliage past a valid corner also blocks `corner_line_open`. Thin tree trunks rightly fail `bcombat_corner_room = 0.6` m; low tree canopies with FIRE LOD would pass `is_hard_occluded`, which only filters `\bush\` (*unverified*) |
| **Rocks and boulders** | Rocky slope: 12% corners, 20% `"no line past the edge"` (`real_ground/README.md`) | Fair to poor | Irregular sloping skirts behave like broken wall tails (0.3 m GEOM blocks `step_lane`), faceted normals vary 7.7–15.3° (`holds_and_places.md`), and sloped bases hit the flat-Z bug and `"ledge"` |
| **Vehicles and wrecks** | 192 of 2,025 Altis holds; 77 of 496 cover ends (`holds_and_places.md`) | Mostly missed | `bcombat_corner_heights` checks `0.35 m`, which passes under car/truck chassis clearance (recorded in `holds_and_places.md`), failing `corner_covered` everywhere except behind wheels |
| **Mission-placed objects (Eden/Zeus)** | `Land_CncWall4_F` ray gap recorded in `hop.sqf`; height-0 house bug in `AGENTS.md` | Safety gap on thin-GEOM props | `corner_at_edge` and `corner_step` call `step_lane` with `_boxes = false` so the cover's own box does not refuse him (`step.sqf`). A perpendicular `Land_CncWall4_F` (where GEOM rays at 0.8 m pass through most of the face, recorded in `hop.sqf`) could be stepped into (*verify* in Probe 2). Camo nets trigger `"soft cover"`/`"no line past the edge"`; razor wire blocks `step_lane` at 0.3 m; elevated fortifications/piers fail `"off terrain"` |

---

## 3. Scenes to add to the standard panel, and what each must be able to show

**Disagreement with the work plan.** `tools/panel.py` currently defines `STANDARD = ("fights60", "fights30", "ambush", "travel")` (9.6 server hours at `--pairs 10`, `docs/workpad/shelf_control.md`). `docs/workpad/workplan.md` proposes adding a real-map scene to the panel, while leaving `bench_close_fight` opt-in. Adding 24v24 `bench_teamfight_altis` at 60 fps to `STANDARD` would be a mistake: `workplan.md` already records that 33 of 42 Sofia 60 fps servers fell below 90% frame rate, and `docs/plans/cover_scenes.md` rejected more 24v24 Altis fights for that reason. Meanwhile, running **both** `fights60` and `fights30` on sparse VR layouts (45–50 m between belts, <0.2% attacker time in houses) spends half the panel's budget on frame-rate sensitivity now that the body line is adopted.

### Proposed panel changes

Extend `MEMBERS` in `tools/panel.py` with a per-member `world` field (passed as `--world` to `tools/run_tests.py ab`, which already supports `--world Altis` and `_bench_altis` in `tools/test_harness/bcombat_test.VR/initServer.sqf`), and revise `STANDARD` as follows:

1. **Add `real_town` (`bench_town_altis`, `--world Altis`, 12v12 — two 8-man or 6-man squads per side, 150 s, mirrored `_w`/`_e`, 60 fps if pilot holds ≥55 fps and `simWall = 1.00`, else 30 fps)**:
   - Place it in a **sloped, semi-dense town with mixed houses, compound walls, alleys, and broken structures** (upper/mid Kavala or Oreokastro — giving a second Altis town distinct from flat Sofia, as `docs/research/holds_and_places.md` asked).
   - Include two mirrored families: `town_attack_12v12` (two attacking squads, one YELLOW and one RED, with MOVE waypoints against two defending squads) and `town_free_12v12` (waypointless COMBAT starting ~70 m apart with one defender shift at 55 s — directly measuring the maintainer's goal of urban squads finding their own corners without waypoints).
   - **Must show**: routine frequency and refusal profile on real terrain and slopes; distinct corners occupied per squad; step execution health on real ground; and whether urban routines increase protected hits without stalling movement or raising losses.
2. **Add `real_corners` (`bench_corner_altis`, `--world Altis`, 60 fps, 60 s, 6–8 independent lanes per scenario spaced ≥2 km apart)**:
   - Mirrors `bench_corner.sqf` (one rifleman + static leader behind, no damage, hits/shown/hidden/wallShots counted, action records on), placed at **real map-baked Altis structures**:
     - `altis_house_corner`: intact Altis house corner on a ~5–8° slope;
     - `altis_broken_wall`: broken/tapering stone wall end with rubble apron;
     - `altis_sloped_wall`: intact wall on a ~12–15° cross-slope (regression guard for the flat-Z bug);
     - `altis_fence_or_bush`: wall corner with wire fence or bush beside the edge (must not step through fence or get masked by bush);
     - `altis_low_wall`: low stone wall (~0.8–1.0 m) — unchanged today, primary scene for the future low-top routine.
   - **Must show**: mechanical regressions or gains on real map geometry in ~0.5 server hours, isolated from whole-fight noise.
3. **Promote `close` (`bench_close_fight`: `close_free_24v24` and `close_attack_24v24`, 60 fps) into `STANDARD`**, and **demote `fights30` to opt-in** (`--only fights30`, required only when touching driven-movement timing or frame-rate-sensitive loops).
   - `bench_close_fight` holds 57–60 fps with 13 m spacing and 4:1 tall-to-low cover (`docs/plans/cover_scenes.md`), so promoting it while demoting `fights30` keeps `STANDARD` near ~10–12 server hours at 10 pairs while focusing capacity where routines and cover-to-cover decisions actually trigger.
4. **Keep `bench_teamfight_altis` (Sofia 24v24) as opt-in `--only altis24` at 30 fps** for release-scale real-terrain stress checks, and keep `bench_corner` (VR) as fast offline-layout regression.

**Admission rule for every new scene** (following `docs/plans/cover_scenes.md`): before entering `STANDARD`, prove (a) `simWall == 1.00`, `fpsMean >= 90%` of target, zero script errors, and clean cross-lane isolation; (b) a known toggle (e.g., `bcombat_corner_routine` or `bcombat_allow_driven_movement` on vs off) exceeds the same-build floor; and (c) publish its 10–20 pair same-build floor in `docs/workpad/shelf_control.md`.

---

## 4. The funnel as a table definition

### Defects found in current records that must be fixed first

Reading `addons/main/lib/action.sqf`, `addons/main/lib/corner.sqf`, `tools/action_records.py`, `tools/voluntary_looks.py`, `tools/test_harness/bcombat_test.VR/bench/teamfight_observer.sqf`, and `tools/panel.py` reveals six concrete gaps:

1. **`tools/action_records.py` drops every successful corner turn.** `corner.sqf` closes emerged turns with `result = "up"` (`bcombat_action_table` names `"up"` as its arrived token), but `action_records.py` hardcodes `result == "arrived"` and omits `"up"` from `RESULTS`, printing `arrived = 0` and dropping `"up"` from `ended`.
2. **Sweep counts masquerade as hold counts.** `corner.sqf` writes `WIN` `"corner offer"` (unregistered in `bcombat_action_table`) on every failed sweep (`nothing eligible`, up to 4 + unlimited 2 s `corner_hope` retries) and every win (re-counted if a hold re-asks), so `recognised / holds` cannot be recovered without a once-per-hold tally.
3. **No exact hold denominator in `[BC_ACT]`.** `teamfight_observer.sqf`'s `covHold` polls every 0.5 s (missing short holds and dead soldiers' last logs, `docs/plans/funnel_logging.md`), while `[BC_ACT]` cover-run `CLOSE` `"holding"` omits holds begun without a move (`bcombat_fnc_cover_hold_begin` callers in `task.sqf`, not read in full).
4. **Hits dealt during a turn are not linked.** `[BC_ACT]` rightly records no ground-truth enemy hits (charter: perceived knowledge only); `teamfight_observer.sqf` logs `[BTF_EVT] [relT, "hit", sUid, ...]` using relative `time - BTF_t0`, while `[BC_ACT]` logs raw `time`, and `BTF_t0` is not logged in `BTF_META`.
5. **Voluntary looks (`PEEK`) lose the last 10 s and violate clock rules.** `bcombat_fnc_action_look_end` (`addons/main/lib/action.sqf`) schedules the `PEEK` line via `CBA_fnc_waitAndExecute` (real time, violating `addons/main/AGENTS.md`) and is not flushed by `bcombat_fnc_action_flush`. `tools/action_records.py` skips `PEEK` lines (`LOOKS` list).
6. **`tools/panel.py` prints no funnel.** It reads only `rows.csv` (`[BCOMBAT_BENCH]`), ignoring `[BC_ACT]` and `PEEK`.

### Standing funnel table definition

Reported **per mission** (mean across missions; medians are medians of mission medians; paired `head − base` with 95% CI over mission pairs), split by scene and routine kind (`corner`, later `low top`). Mod-side (`[BC_ACT]`) and observer-side (`[BTF_*]`) columns stay explicitly labelled and separate.

| Row (stage) | Definition & denominator | Mod / observer source | Required small plumbing fix |
| --- | --- | --- | --- |
| **1. Holds begun** | Distinct cover holds started (`n` / mission) | `[BC_ACT]` `WIN` `action="hold"`, `trigger=<cover trigger>`, `answer="won"` | Emit one `bcombat_fnc_action_count` inside `bcombat_fnc_cover_hold_begin` (`addons/main/lib/owner.sqf`) when `count _hold < 8` |
| **2. Holds recognised** | Holds where a routine found a valid place at least once (`n`, `% of holds`); sub-split by target (`own` vs `other` squad-viewed) and top refusal reasons for non-recognised holds (`not looked` vs `nothing eligible`: `no line past the edge`, `no edge`, `too far`, `off terrain`, `taken`, `soft cover`, `no room to come out`) | `[BC_ACT]` `WIN` `action="corner hold"` (`answer`: `won` / `nothing eligible` / `not looked`; `winner`: `own`/`other` or primary refusal reason) | Track `"offered"` and `"asked"` flags on `_r` in `addons/main/lib/corner.sqf`; emit once per hold in `bcombat_fnc_corner_end` (keep existing per-sweep `"corner offer"` as detail) |
| **3. Holds seated & seat attempts** | (a) Distinct holds seated ≥1 time (`n`, `% of recognised`); (b) seat attempts arrived (`n`, `% of seat OPEN`), median time `OPEN→CLOSE`, median `off_m` | (a) `[BC_ACT]` `WIN` `"corner end"` (emitted once per seated hold in `corner_end`); (b) `[BC_ACT]` `OPEN`/`CLOSE` `action="corner seat"`, `result=="arrived"`, `reason="<off> m off"` | Register `"corner hold"` and `"corner end"` in `bcombat_action_table`; check `EFF` against the corner's `against` threat rather than stale `bcombat_cover_meta` |
| **4. Turns started & emerged** | (a) Turns started (`OPEN` `action="corner turn"`, `n` / mission, split `lean` vs `step`); (b) turns emerged (`CLOSE` `result=="up"`, `n`, `% of started`), median `OPEN→LEG("out")` seconds, and top abort reasons (`lean blocked`, `suppressed`, `hit`, `step: ...`, `never out`) | `[BC_ACT]` `OPEN`, `LEG` (`lean`/`step`, `out`, `back`, `home`), `CLOSE` (`result=="up"` vs `"called off"`) | Read each action's arrived token from `ACT` header in `tools/action_records.py` so `"up"` is counted as arrived/emerged and included in `RESULTS` |
| **5. Turns that fired** | Emerged turns with ≥1 rifle round (`n`, `% of emerged`), median `OPEN→LEG("first round")` seconds, rounds / firing turn, and dry-turn share (`no round`) | `[BC_ACT]` `LEG` `method=="first round"` (written by `Fired` EH in `corner_tick_wait`) and `CLOSE` `reason` (`"<why>, <rounds> rounds"`) | Parse `"first round"` leg and round count in `tools/action_records.py`; append `"blind"` tag to `backWhy` when `_blind` is true (`corner_tick_fix`) |
| **6. Hits dealt & taken (turns)** | (a) **Hits dealt** (observer truth): enemy `HitPart` impacts from shots fired during `[open.time, back.time + 0.5]` (`n` / mission, hits / 100 emerged turns); (b) **Hits taken**: mod `CLOSE.hits` (`bcombat_fnc_action_hit`) during open turn (`n` / mission, hits / 100 emerged turns); plus `hits_dealt - hits_taken` | (a) Join `[BC_ACT]` `"corner turn"` (`soldier` netId, times) with `[BTF_ROSTER]` (`netId→uid`) and `[BTF_EVT]` `"hit"` (`teamfight_observer.sqf`); (b) `[BC_ACT]` `CLOSE.hits` | Append `BTF_t0` to `BTF_META` (observer v5, at end of record per `tools/AGENTS.md`) for exact clock join; mark HC-owned soldiers `not observed` (*unverified* whether `HitPart` on remote HC units fires on server) |
| **7. Voluntary looks (`PEEK`)** | Looks started (`n` / mission), split by `report >= 0` (`≤50 m` vs `>50 m`) and `report < 0`: came up (`reached`), clear line (`line`), own sight (`seen`), target order (`order`), fired (`round`), median `up→round` seconds, hits taken after (`after.hits`) | `[BC_ACT]` `PEEK` lines (`addons/main/lib/action.sqf`), already summarised by `tools/voluntary_looks.py` | Replace `CBA_fnc_waitAndExecute` with `CBA_fnc_waitUntilAndExecute` on mission `time` and flush pending `PEEK` records in `bcombat_fnc_action_flush`; surface summary in `tools/action_records.py` and `tools/panel.py` |

**Integration with `tools/panel.py`**: Have `panel.py`'s `verdict_lines()` call a compact summary function in `tools/action_records.py` over each fight member's run directories and append one **Routines & Looks** markdown table per fight scene (keeping `[BCOMBAT_BENCH]` well under its 950-byte `diag_log` cap, while still allowing `--decide` on funnel metrics if a compact count is mirrored or if `panel.py` accepts funnel keys).

---

## 5. Quality beyond frequency: telling a sensible corner from a bad one

The first corner build proved that higher frequency can kill soldiers: aiming cover runs at the corner raised hits taken (0.60 → 0.78) and deaths (0.19 → 0.27) because two thirds of extra hits fell on men hidden from the chosen enemy and open to another (`docs/plans/corner_routine.md`). A sensible corner must score well across four dimensions, keeping observer truth separate from soldier knowledge:

1. **Anchor safety (is he actually screened while waiting?)**
   - *Observer truth* (`BTF_ACTEFF` on `"corner seat"` arrival and 3 s later, plus `[BTF_TICK]` while in `"hold"`): share of knowing enemies who see his torso (`viewers / knowers`, target `hidden share >= 0.90`, `effective seen` high) and `flankExp` rate (`BTF_evalProtection`). **Red flag**: `EFF` (mod's own threat) says protected = 1 while `BTF_ACTEFF` says `viewers > 0` — the exact signature of a corner open to a second threat arc.
   - *Mod-side proxy*: hits taken during `"corner seat"` (`CLOSE.hits`), hits taken between turns (reconstructable from `[BTF_EVT]` `"hit"` / `"sup"` on seated units), and rate of `bcombat_fnc_corner_guard` releasing fire hold (`open == true`) while seated.
2. **Turn productivity and exchange (is coming out worth what he shows?)**
   - **Net hit exchange** (`turn_hits_dealt - turn_hits_taken` per 100 emerged turns) and **hits dealt per firing turn**.
   - **Dry-turn split (`no round` / `turns_out`)**: currently 40% (`docs/plans/corner_known_enemies.md`). Split by range (`≤50 m` vs `>50 m`) and `_blind` flag (`corner.sqf` line 1351). High dry turns >50 m with `_blind == true` reflect Arma's sight-retest schedule (recorded in `AGENTS.md`); high dry turns **within 50 m** (or where `[BTF_TICK]` shows `sightOpp == 0` while out) indicate stale target knowledge, obstructed firing geometry, or leaning at a dead/shifted enemy.
   - **Wall-shot / close-impact rate** (in lanes via `HitPart` within 3 m as in `bench_corner.sqf`, and in fights via rounds fired while `hush` is active): flags corners whose muzzle clips rubble, fence rails, or oblique brick edges.
3. **Body execution cleanliness**
   - **Placement error** (`off_m` on `"corner seat"` and `"home"` legs): median ≤0.10 m, 90th percentile ≤0.20 m. Rising error or `"missed"` / `"solid"` / `"ledge"` / `"no stop"` rates signal terrain/rubble breakdown.
   - **`"lean blocked"` share** of lean turns: >15% means `corner_ahead` is missing slanted walls or clutter.
   - **Home-return completion**: share of turns where `home` leg ends `"arrived"`/`"there"` (vs dropping to `"away"`), and median `back→home` duration (should stay ≤2.0 s).
   - **Premature aborts**: high `"hit"` or `"suppressed"` before `first round` indicates peeking into pre-aimed/heavy fire; high `"friend in the line"` or `"taken"` indicates soldiers crowding one edge.
4. **Urban squad sense (without a squad planner)**
   - **Distinct active corners per squad** (unique anchors seated simultaneously or within a 15 s window per squad, computed from `OPEN` goal coordinates of `"corner seat"`): directly tracks the maintainer's goal ("most soldiers of a squad in a town finding their own corner") emerging from `bcombat_fnc_corner_reserve` and individual choice.
   - **Hold-duration & stagnation guard**: compare `aSustStp`, `aFwdM`, and hold length for corner-seated holds against unseated holds, and verify both sides' survival (`aAlive`, `dAlive`, and total deaths) — never attacker survival alone (`docs/workpad/workplan.md`).

---

## 6. Sample sizes and what comparing two builds can and cannot show

Two facts established in `docs/research/pair_symmetry.md` govern every comparison: (a) paired missions are statistically no more alike than unpaired ones (correlation −0.01 to +0.09), so pairing protects against host-load drift rather than shrinking variance; and (b) fight outcomes move together as one correlated factor (how well the attack went), so an unnamed delta needs ≥3 SE or a second panel.

### What each method resolves (grounded in repo floors)

| Method & unit | Typical size & cost | Can reliably show | Cannot show |
| --- | --- | --- | --- |
| **Whole-fight panel** (`tools/panel.py`, mission pair) | 10 panel pairs = 20 mirrored pairs/scene (~10–12 server hrs for revised `STANDARD`) | **Frequency & execution**: ≥20–30% shifts in funnel counts (holds recognised, seated, turns/fight); `aSustStp` ≥0.02–0.03 (`pair_symmetry.md`: ±0.021 broken ground, ±0.018 village, ±0.029 `close_free`); `aStrideM` ±1.6–2.5 m; step arrival rates and median times (`cover_scenes.md` resolved `t_two` and arrival share in 4 pairs) | **Small-to-moderate survival or casualty changes**: 20 pairs gives `aAlive` ±0.083 (broken ground), ±0.14 (village), ±0.10 (`close_free`), and `dAlive` ±0.071 / ±0.099 (`pair_symmetry.md`). A 12v12 Altis fight has half the soldiers/mission, so expect wider survival intervals (~±0.14–0.20, *verify* on shelf). Detecting a 4 pp survival shift takes 80–160+ pairs. Also misses per-use harm diluted across unseated holds, and symmetric gains cancel in `aAlive − dAlive` |
| **Within-fight coin toss** (soldier occasion, resampled over fights; pattern of `corner_routine.md`, `corner_known_enemies.md`) | 48–96 fights (~500–1,200 tosses/arm; ~4–8 server hrs on VR or 12v12 Altis) | **Per-use quality & lethality**: resolved +0.12 to +0.14 hits dealt/soldier (`0.27 → 0.39`, CI `[+0.03, +0.22]`) and caught the aimed-run harm (`+0.13` hits taken, `+0.055` killed) with 48–96 fights. Removes dilution from non-qualifying holds and eliminates symmetric side-cancellation | **Second-order squad/fight dynamics** (e.g., whether 6 corner-fighting squadmates alter advance pace or crowd each other); **upstream denominator changes** unless the coin is tossed at the upstream choice (e.g., cover selection); **off-path regressions** |
| **Real-ground & VR lanes** (`bench_corner_altis`, `bench_corner`, `bench_doorway`) | 3–4 repeats = 24–32 lanes/scene (~0.5–1.5 server hrs) | **Large mechanical effects on specific structures**: e.g., wall-end hits jumping from 2 → 18 of 24 (`corner_routine.md`), slope/rubble step failures, wall-shot regressions | **Small lane deltas** (correlated lanes within one mission give a noise floor of ~9 of 24 on `corner_house`, `docs/plans/cover_scenes.md`); **multi-enemy flank exposure**; **how often a geometry appears in real play** |

### Practical testing ladder

1. **Screen**: `bench_corner_altis` + `bench_corner` (3 repeats) + 5 pairs of `real_town` & `close`, reading the funnel and execution error against the shelf control.
2. **Quality decision**: within-fight coin toss (48 fights, extended once to 96 if open) with pre-registered pass/fail bounds on hits dealt, hits taken, and killed — aiming for ≥250–400 tosses per arm (on Altis, if baseline frequency is still ~10–15%, run 64–96 12v12 fights to hit that count).
3. **Whole-fight merge/harm check**: `panel.py run --pairs 10` (20 mirrored pairs per scene) using `--decide` on a **behaviour/funnel measure**, never survival; check `aAlive`, `dAlive`, and total deaths against shelf harm floors only.

---

## 7. A small mission for a person to watch

Existing missions leave a gap: `docs/research/probes/step_and_corner/StepAndCorner.VR/` is VR-only, single-soldier, and defaults to standalone prototype code; `tools/playable_missions/TeamfightVillage.Altis/` is a noisy 24v24 battle in flat Sofia where individual corners are hard to inspect.

Create a single-player spectator mission **`tools/playable_missions/UrbanRoutines.Altis`** following the conventions of `tools/playable_missions/README.md` and `StepAndCorner.VR/initPlayerLocal.sqf`: leaves every CBA/bCombat setting untouched (so the maintainer toggles settings freely), sets the player captive and invulnerable, and relies on bCombat's own `bcombat_diagnostic_overlays` (`bcombat_fnc_routine_register` in `addons/main/lib/debug.sqf` already draws `corner` and `look on a report` states, `anchor`, and `out` markers), plus a read-only mission HUD printing per-soldier hold/seat/turn/round/hit counters and last refusal reason without writing mod variables.

### Contents (four menu-selectable scenes on real Altis terrain)

1. **Real-geometry gallery (5 Altis spots, cycled from menu)**: intact sloped house corner, broken stone wall with rubble apron, 12–15° cross-slope wall, wall corner with adjacent wire fence or bush, and a low stone wall (~0.9 m). One friendly rifleman + static leader behind + one firing enemy 55 m downrange (no damage, infinite ammo; menu toggles enemy quiet/firing and YELLOW/RED). Unlike `StepAndCorner.VR`, nothing seats the soldier — shipped bCombat runs end to end.
2. **Urban squad fight without orders (8 vs 8, sloped Kavala or Oreokastro street block)**: two 8-man squads in COMBAT, ~70 m apart among houses, compound walls, and alleys, with no waypoints and no squad planner. Directly tests whether individuals naturally spread across distinct corners. Includes a menu trigger to shift the defenders one block over (testing blind-hold looks and reacquisition).
3. **Advancing squad under contact (8 vs 8, MOVE waypoint down a village street, YELLOW/RED toggle)**: tests orders > formation > initiative, plus an action key ("Issue new MOVE order") that orders the friendly squad elsewhere mid-fight so the watcher can see interruption during steps and turns.
4. **Crossfire intersection (4 vs 6 across two streets ~60° apart)**: two enemy fireteams covering intersecting lanes. Tests whether corners chosen against one threat expose soldiers to a flanker and how quickly fire-hold release (`bcombat_fnc_corner_guard`) responds.

**Controls** (matching `StepAndCorner.VR/initPlayerLocal.sqf`): mouse-wheel menu + hotkeys — `Page Up` cycles cameras (*static beside corner*, *enemy's eye* zoomed to judge exposed torso, *overhead squad*, *free walk*), `Page Down` restarts the scene, `End` issues a live test MOVE order, `Home` returns to free walk, plus a `0.25×` slow-motion toggle.

### What to look for with human eyes

- **Body contact on real ground**: feet floating or clipping through rubble tails, curbs, or wall ends during `step.sqf`; stuttering turns on slopes; pose snaps.
- **Muzzle clearance and weapon visuals**: rounds sparking off brick corners, fence rails, or broken-wall lips; whether `setWeaponReloadingTime` visibly freezes the rifle bolt or looks unnatural up close (still listed open in `docs/workpad/workplan.md`).
- **Corner sense and alley fit**: soldiers backing into the opposite wall of a narrow alley to reach the 1.3 m standoff, stepping out into a second street's fire, getting stuck behind a low wall prone without a line, or ignoring a crisp house corner 3 m away because cover search sent them to a wall centre.
- **Emergent squad spread and rhythm**: in Scene 2, how many of the 8 men end up on distinct corners versus crowding one wall; whether peek pauses look varied and reactive to incoming fire rather than rhythmic bobbing.
- **Immediate obedience**: pressing `End` mid-step or mid-turn — every soldier should abort smoothly within ~1 s and move without snapping back or hanging in `STOP`.
