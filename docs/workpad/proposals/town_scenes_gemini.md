# Town scenes for the benchmarks: Gemini's design

**Unreviewed proposal.** Written by Gemini (neon, xhigh) on 26 December 2026, reading `master` at `0adbd219` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** What today's scenes can and cannot measure for a squad in a town, up to five scenes on Altis, the traps of real ground, the measures and the pairs they need, and the scenes as a bounded build task.

---

## Summary for the coordinator

Build four Altis scenes across three new benchmark files, paired with three small measurement fixes that must land first. Today's VR scenes overstate corner uptake by roughly five to one, while the lone Altis fight (`bench_teamfight_altis.sqf`, 24v24 in flat Sofia) saturates a 60 fps server, has no slopes, mixes waypoint attack orders with combat modes, and yields only 2.4 corner turns and 0.2 turn hits per fight.

The recommended set is: (1) a 12v12 sloped town assault under `MOVE` orders (Kavala), (2) a 12v12 waypointless town-block fight contrasting `YELLOW` and `RED` behind screening houses (Athira or Neochori), (3) a 1×-speed multi-archetype Altis corner-lane suite splitting 40 m geometry lanes from 65 m sight-retest and screened-corner lanes, and (4) a 5-man simulated player-led urban squad lane. Keep Sofia 24v24 untouched at 30 fps as an opt-in continuity check. Start with a bounded Step 1 (plumbing fixes, the two 12v12 fights, and the Altis corner lanes) before adding the player-led lane.

Three things are most likely to go wrong:
1. **Broken corner telemetry before the first baseline runs.** `tools/action_records.py` drops every emerged `"corner turn"` because its `RESULTS` set omits `"up"`, and `docs/research/probes/routine_use/use.py` compares relative `[BTF_EVT]` hit times against absolute `[BC_ACT]` mission times (shifted by `BTF_t0`, about 3–6 s). Fixing both precedes any Altis count.
2. **CPU saturation or 2× speed distorting Altis timing.** 24v24 on Altis misses 60 fps on most servers, and accelerating Altis lanes breaks `step.sqf` tick adaptation and Arma's >50 m sight-retest schedule. Size fights at 12v12 and run lanes at 1×.
3. **Treating whole-fight losses as a 10–20 pair gate.** On 12v12 Altis, survival half-widths will be roughly ±0.14–0.22 at 20 pairs and symmetric gains cancel across sides. Use panels for corner frequency, blind time, and ground; use within-fight coin tosses for per-use lethality and safety.

---

## 1. What today's scenes measure and what they cannot, for this aim

The round's aim is a squad in a town on a real map fighting from its corners. Measured against `master` (v1.30), the existing benchmark suite exposes how far VR diverges from Altis and where coverage is absent.

**VR teamfights (`tools/test_harness/bcombat_test.VR/bench/bench_teamfight.sqf`, `teamfight_layouts.sqf`).** The standard panel in `tools/panel.py` (`STANDARD = ("fights60", "fights30", "ambush", "travel")`) runs only VR scenes; `tools/panel.py` has no `world` field in `MEMBERS` and never passes `--world` in `ab_command`. On `broken_ground_24v24` (46 props in belts 45–50 m apart, median threat range 191 m) and `village_24v24` (31 props, 12 houses along three parallel VR streets, median range 156 m), holders find a corner in 57% (37 of 66) and 64% (22 of 34) of looked holds (`docs/plans/dev_adoption.md`), producing 21 and 12 corner turns per fight. Because VR props sit on flat ground with long unobstructed lines past their edges, these scenes mask the real-map bottlenecks.

**Close VR fights (`tools/test_harness/bcombat_test.VR/bench/bench_close_fight.sqf`).** Opt-in (`close` in `tools/panel.py`), with 160 props on a regular staggered grid (median nearest cover 13 m), `close_free_24v24` (waypointless `COMBAT`, 75 m separation, opponent shifts at 45 s and 95 s) and `close_attack_24v24`. They hold 57–60 fps and test dense urban cover cadence, but use flat VR blocks and uniform 4 m walls—no slopes, curbs, porches, rubble, bushes, compound courtyards, or irregular enterable houses. Moreover, `close_free_24v24` calls `reveal [_x, 1.5]` between facing squads at mission start, bypassing natural target acquisition and memory.

**VR corner and doorway lanes (`bench_corner.sqf`, `bench_doorway.sqf`).** Single rifleman plus pinned leader, `allowDamage false`, `enableAttack false`, no throwables, 8 trials spaced 3050 m apart. They isolate basic recogniser and step mechanics on VR blocks (`Land_VR_Block_05_F`, `Land_Wall_IndCnc_4_F`), but have three blind spots for this round: (a) flat VR shapes only; (b) `bench_corner.sqf` places the enemy at 60 m—inside Arma's >50 m sight-retest cliff (`docs/research/sight_retest.md`)—confounding step/recogniser checks with engine visibility lag; (c) no downrange screening house, no squadmate contention, no leaderless hold, and no player-led squad.

**The lone Altis fight (`bench_teamfight_altis.sqf`).** `altis_village_24v24_w` / `_e` puts 24v24 into flat Sofia (~20 m ASL; three attacking squads on `MOVE` waypoints vs three defending squads, 150 s). It already proved why VR misleads: in 12 v1.30 fights (`docs/plans/dev_adoption.md`), only 4.7 of 41 looked holds (11%) were offered a corner, yielding 2.4 turns, 1.0 firing turn, and 0.2 recorded hits per fight, with 93% of held seconds blind (`blindSt` 0.38–0.43, `regSightS` 31.6–32.0 s in `docs/plans/teamfight_benchmarks.md`). Refusals were 54% `"no line past the edge"` (intermediate buildings screening the enemy, 84% in `docs/research/holds_and_places.md`) and 39% `"no edge"` (matching `addons/main/lib/cover.sqf`, where `bcombat_fnc_cover_collect` excludes enterable houses from outdoor cover via `buildingPos 0` and `bcombat_fnc_cover_eval_outdoor` sets `_endMargin = 1.5` on walls ≥ 5 m).

What `bench_teamfight_altis.sqf` cannot measure:
- **60 fps fights without CPU starvation.** 33 of 42 Sofia 24v24 servers at 60 fps fell below 90% frame rate (`docs/workpad/workplan.md`), running at 93–95% even at one-third machine load; observer raycasts jump from 7.25 ms/batch on VR to 25.1 ms on Altis (`docs/plans/teamfight_benchmarks.md`).
- **Sloped towns and uneven ground.** Sofia sits on a flat plateau. `addons/main/lib/corner.sqf` (`bcombat_fnc_corner_at_edge` bisection 1, `_mine`, `_along`; `bcombat_fnc_corner_hope`) omits `getTerrainHeightASL` on lateral offsets, `bcombat_fnc_corner_offer` rejects >0.35 m height off terrain (`"off terrain"`), and `addons/main/lib/step.sqf` (`bcombat_fnc_step_lane`) rejects slopes above 0.3 rise/run (`"ledge"`). Flat Sofia barely tests these.
- **Waypointless urban fighting and `YELLOW` vs `RED` separation.** Sofia gives every attacking squad `MOVE` waypoints and mixes `A1`/`A3` (`YELLOW`) with `A2` (`RED`) in an assault. It cannot isolate `YELLOW` slot-bettering (up to ~20 m) against `RED` closing with no orders.
- **Holds begun in place, watching corners, leaderless holds, and player-led squads.** Sofia starts attackers ~120 m outside town advancing in `AWARE`; it neither stages soldiers already behind urban walls at contact nor tests player-led squads (`bcombat_fnc_raise_in_cover_free` in `addons/main/lib/predicates.sqf` currently bars them).
- **Turn quality.** At 2.4 turns per fight, 20 pairs contain ~48 turns total—too sparse to detect changes in firing share or survival.

**Disagreement with `docs/workpad/workplan.md` and `docs/workpad/proposals/real_ground_plan_gemini.md`.** `workplan.md` proposes adding a real-map fight to the panel without sizing 24v24 Altis CPU saturation, keeps rule 3 ("lanes get their first pass at twice the speed"), and frames the round around one standing whole-fight figure ("with no more dead"). All three should change: Altis 60 fps fights must drop to 12v12; Altis lanes must run at 1× normal speed; and whole-fight losses cannot decide at 10–20 pairs. `real_ground_plan_gemini.md` (written pre-v1.30 on `bcd22aca`) asserts that per-hold refusal counters are missing—contradicted on v1.30 `master`, where `bcombat_fnc_corner_count` in `addons/main/lib/corner.sqf` already emits `"corner hold"` WIN counts—while missing the `BTF_t0` clock-offset bug in `use.py` and omitting player-led squads.

---

## 2. The scenes

Four new Altis scenes cover the round without bloating server hours. Existing `bench_teamfight_altis.sqf` (Sofia 24v24) stays untouched as an opt-in 30 fps continuity stress test rather than joining the routine 60 fps panel. Exact coordinates inside the candidate towns below must be confirmed by a one-time scout run on Altis (`unverified` offline) using the dry-ground and building-passability checks in Section 3.

### Scene 1: Sloped town assault (`town_slope_assault_12v12`, in `bench_town_altis.sqf`)
- **Place on Altis:** Sloped Mediterranean semi-dense town with enterable stone houses, terraced streets, compound walls, curbs, and 6–15° grades. Primary candidate: Kavala hillside/mid-town near the `KavalaS` route (`[3385, 12994]` to `[3550, 12671]`) or core `[3650, 13100]`, where `docs/research/probes/real_ground/survey.sqf` measured the highest prototype corner rate on Altis (19%, 26% under roof) and `docs/research/town_fluidity.md` recorded zero minute-long stalls on `KavalaS` (avoid `KavalaN`, which stalled 6 of 12 squads).
- **Forces:** 12v12—two 6-man rifle squads per side (`A1`, `A2` attacking; `D1`, `D2` defending), mirrored `_w` / `_e` so each build attacks uphill and downhill equally and cancels terrain asymmetry. Halving unit count from 24v24 cuts both AI and observer raycast load roughly in half so 60 fps holds cleanly.
- **Distances:** Attackers start 110–130 m from the far objective along two parallel streets, making initial contact at 55–75 m (beyond Arma's 50 m sight-retest boundary) and fighting through blocks at 25–45 m (inside 50 m).
- **Orders and combat modes:** Attackers run `AWARE` with `MOVE` waypoints (`A1` `YELLOW` `COLUMN`, `A2` `RED` `WEDGE`). Defenders start in `COMBAT` behind existing walls and house corners: `D1` (`YELLOW`, no waypoints) holds the mid-block perimeter in place; `D2` (`RED`) starts deeper and receives a cross-block `MOVE` waypoint at 50 s so threat bearings shift mid-fight.
- **Length:** 150 s at 60 fps (`-limitFPS=60`).
- **What it shows:** Corner uptake, execution on slopes/rubble/houses, holds begun where defenders already stand behind walls, order obedience (`aFwdM`, `aSustStp`), and whether `YELLOW` vs `RED` squads diverge cleanly under waypoints.
- **What closes it:** If a 10-pair pilot fails `simWall == 1.00` or `fpsMean >= 54` (`>= 90%`), or if Kavala terrain yields `< 10` looked holds per fight, relocate the box to another sloped Athira/Pyrgos sector; once stable, it graduates into the `altis_towns` panel preset.

### Scene 2: Waypointless town block (`town_block_free_12v12`, in `bench_town_altis.sqf`)
- **Place on Altis:** Semi-dense flat-to-gently-sloped town core with intersecting streets, garden walls, and intervening houses that screen most of the opposing line—reproducing the downrange screening that caused 54% of Sofia corner refusals. Primary candidates: Athira core (around `[13970, 18660]`, zero minute-long stalls on `AthiraS` in `docs/research/town_fluidity.md`) or Neochori (`[12470, 14330]`).
- **Forces:** 12v12—two 6-man squads per side (`S1`, `S2` vs `O1`, `O2`), mirrored `_w` / `_e`.
- **Distances:** Opposing squads begin 50–70 m apart across one intervening block. One open cross-street provides a natural 45–55 m sightline for two flanking soldiers, while the remaining ~75% of both squads begin behind houses and compound walls with no direct line to the enemy. Unlike `bench_close_fight.sqf`, **no scripted `reveal` is used** (staying strictly inside the perceived-knowledge charter): the natural street contact and heard gunfire bring both squads into the fight organically. Opposing squads `O1`/`O2` shift laterally 25–35 m via `MOVE` waypoints at 45 s and 95 s so lost-enemy memory and watching corners re-trigger.
- **Orders and combat modes:** Focal side (`S1`, `S2`) has **no waypoints** and starts in `COMBAT`: `S1` is `YELLOW` and `S2` is `RED`. Both mirror onto the opposing side (`O1` `YELLOW`, `O2` `RED` between shifts).
- **Length:** 150 s at 60 fps.
- **What it shows:** The round's centrepiece. Directly tests: (a) holds begun where soldiers already stand in cover, (b) watching corners taken toward where screened enemies will emerge, (c) house-corner and wall-end candidates plus widened `YELLOW` slot radius (up to ~20 m) read via squad-level displacement in `BTF_SQUAD_SUM` (`S1` stays near its slot; `S2` may press in `RED`), and (d) blind-hold recovery when enemies relocate.
- **What closes it:** Pilot must verify natural contact within 15 s in ≥ 90% of missions without `reveal`, and baseline blind-hold share ≥ 50% (matching real towns). If natural contact stalls >10% of missions, widen the single flanking street sightline rather than adding `reveal`.

### Scene 3: Real-ground corner lanes (`bench_corner_altis.sqf`)
- **Place on Altis:** Seven map-baked Altis structure archetypes spaced ≥ 2 km apart across Altis (well beyond both 750 m side memory and rifle hearing), run concurrently in one fresh mission:
  1. Whole stone/concrete compound wall end, flat ground (Sofia/Kalochori) — enemy at **40 m** (real-wall parity with VR).
  2. Broken/slanted compound wall end (Kalochori) — enemy at **40 m** (tests edge falloff and `_endMargin`).
  3. Enterable Altis house outer corner, flat ground (Athira/Sofia) — enemy at **40 m** (tests house-corner candidate, recogniser, and 0.35 m step/porch threshold).
  4. House or retaining wall corner on a **6–12° slope** (Kavala) — enemy at **40 m** (tests cross-slope Z drift in `bcombat_fnc_corner_at_edge`/`bcombat_fnc_corner_hope` and `bcombat_fnc_step_lane` `"ledge"`).
  5. Garden bush/fence beside a solid wall end (Kalochori/Athira) — enemy at **40 m** (tests `"FIRE","VIEW"` masking in `bcombat_fnc_corner_find` before `is_hard_occluded` rejects soft foliage).
  6. Screened street corner with an intervening house blocking the enemy's initial position; enemy walks into the street at `t = 12 s` — run as two lanes, **40 m** and **65 m** (tests watching corners, lost-enemy memory, and step-vs-lean sight retest beyond 50 m).
  7. Leaderless hold at a real house corner — 2-man squad whose leader is killed cleanly at `t = 0` after contact, leaving the follower in a leaderless hold at a real corner (**40 m**).
- **Forces:** 1–2 riflemen (pinned leader where squad-led) vs 1 target rifleman per lane (`allowDamage false`, `enableAttack false`, throwables stripped, mirroring `bench_corner.sqf`), ~20 units total.
- **Orders and combat modes:** `COMBAT` `YELLOW` on lanes 1–7, plus lane 3 duplicated in `RED` (`enableAttack true`) to check that real-ground corners suppress Arma's `ATTACK` walk-off.
- **Length:** 55 s at 1× normal speed, 60 fps.
- **What it shows:** Separates geometry, recogniser, and step execution (offered, refusal reason, seated, seat error, emerged turns, rounds fired, wall hits, time to first shot) from whole-fight noise.
- **What closes it:** Each lane must pass `BCB_beginIsolationCheck` (zero cross-lane hearing/knowledge) and show a non-zero baseline delta when `bcombat_allow_driven_movement` is toggled off vs on.

### Scene 4: Player-led urban squad lane (`bench_player_town_altis.sqf`)
- **Place on Altis:** Three independent street/courtyard blocks with real house corners and compound walls (Athira/KavalaS), spaced ≥ 2 km apart in one fresh mission.
- **Forces:** Per lane, 1 muted stand-in leader + 4 AI subordinates vs 3 opposing riflemen across a 35–45 m street (`allowDamage false` on the focal squad so every scripted order phase is scored without random deaths; 24 units total).
- **Orders and combat modes:** Focal group flagged as player-led via a scoped `bcombat_fnc_is_player_led` override (details and caveats in Section 5). Lane 1 runs `YELLOW` halt → 2 m leader fidget → `doMove` 18 m → `doStop` → `doFollow`; Lane 2 repeats in `RED`; Lane 3 halts in `YELLOW` then switches to `setCombatMode "GREEN"` mid-turn.
- **Length:** 75 s at 1× normal speed, 60 fps.
- **What it shows:** Subordinate corner uptake on real Altis walls under a player leader, survival of holds across a 2 m fidget, immediate release and obedience (`tObey`) on `doMove`, `doStop`, `doFollow`, and `GREEN`, and zero leaked AI-only leader commands.
- **What closes it:** Deferred to Step 2 (after Step 1 establishes the baseline). Must pass an automated obedience check (`tObey <= 2 s`, zero stranded `STOP` or corner reservations) alongside a positive corner-use signal once player-led routines are enabled; human playtest still owns final sign-off.

*(Left out intentionally: a fifth indoor/doorway/low-top Altis fight. Low-top cover hides only 9% of Altis town holds per `docs/workpad/workplan.md`, and the low-top routine and indoor clearing are deferred to the next round. Adding a fifth scene now would tax server hours without testing this round's code.)*

---

## 3. Traps of real ground and how each scene avoids them

The repository documents three engine traps on real maps, plus three harness traps that hit Altis specifically.

1. **Houses without routes (`AGENTS.md` §4; `docs/research/probes/real_ground/README.md`).** Placed at z = 0 on level ground (VR or the Altis salt lake), `Land_i_House_Small_01_V1_F` gave 0 of 8 routes in or out and `Land_i_House_Big_01_V1_F` gave 3 of 8 in and 4 of 8 out (`DoNotPlan`). On sloping Altis ground 20 of 21 worked, with the lone failure sitting on `< 0.1 m` slope across its footprint.
   - *Avoidance:* Scenes 1–4 use **map-baked Altis towns only** (no script-placed houses at z = 0; if any auxiliary cover prop is ever placed, `BTF_placeProp` in `teamfight_layouts.sqf` already lifts `BTF_raisedHouses` by `+0.1 m`). During coordinate scouting, run a one-time `calculatePath` check into and out of every enterable house inside the chosen Kavala, Athira/Neochori, and lane footprints, rejecting flat-sunk unroutable houses from the arena.

2. **Side memory of deleted enemies (`AGENTS.md` §4; `docs/research/used_ground.md`).** Deleting a live enemy known to the opposing side leaves permanent (≥ 30 min) per-side route avoidance up to ~600 m laterally and arbitrarily far along routes crossing the spot (0 deflected at ≥ 750 m). Neither `forgetTarget`, `deleteCenter`, `skipTime`, nor `CARELESS` clears it; only `setCaptive true` or killing with a living witness for 10–15 s avoids it.
   - *Avoidance:* (a) Every scene runs in a **fresh mission** (already the default in `tools/run_tests.py ab`; never chain Altis missions with `--chained`). (b) **Zero live enemy deletions mid-scene** in any of the four scenes (unlike the contact probe in `docs/research/town_fluidity.md`; in Scene 3 lane 7 the leader is *killed* cleanly via damage, never deleted alive). (c) Concurrent lanes in Scenes 3 and 4 sit **≥ 2 km apart**, safely past both 750 m side avoidance and rifle gunshot hearing (`bulletSpeed / 2`, ~450 m; engine fact recorded in `tools/AGENTS.md` and `docs/research/used_ground.md`), verified by `BCB_beginIsolationCheck` (`tools/test_harness/bcombat_test.VR/bench/helpers.sqf`).

3. **Sight retests beyond 50 m (`AGENTS.md` §4; `docs/research/sight_retest.md`).** Beyond 50 m Arma retests whether a soldier sees an enemy only when `seconds_since_last_test + 10 × (own_move_m + enemy_move_m) >= 20`, unless the enemy fires; no script command (`reveal`, `doTarget`, `doWatch`) triggers a retest. Within 50 m it tests at once.
   - *Avoidance:* Scenes 1 and 2 deliberately span both regimes (55–75 m street approaches closing to 25–45 m urban blocks) so the mod faces both real costs. Scene 3 **explicitly splits** geometry lanes at **40 m** (eliminating the 50 m cliff so recogniser/step mechanics are measured cleanly) from the watching-corner / step-vs-lean retest lane at **65 m** (measuring the actual engine retest cost flagged in Decision 23).

4. **Three additional Altis harness traps recorded in the repo:**
   - **60 fps CPU saturation (`docs/workpad/workplan.md`, `docs/plans/teamfight_benchmarks.md`):** Avoided by sizing Scenes 1 and 2 at 12v12 (24 units) instead of 24v24 (48 units), and gating pilot acceptance on `simWall == 1.00` and `fpsMean >= 54` (`>= 90%`).
   - **Degradation distance on headless servers (`tools/AGENTS.md`, `addons/main/lib/predicates.sqf`):** Headless servers have no human players; every scene sets and restores `bcombat_degradation_distance = -1`, `bcombat_danger_max_distance = -1`, and `bcombat_player_positions_until = -1` (already standard in `bench_teamfight_altis.sqf`).
   - **Spawn validity and smoke cleanup:** Verify `!(surfaceIsWater _p)`, use `BTF_spawnSquad` with `_findSafe = true` (`findEmptyPosition`), assert startup roof/LOS sanity as `bench_close_fight.sqf` does, and note that `initServer.sqf` cleans `SmokeShell` only within 7000 m of `[4096, 4096, 0]` (harmless in fresh missions, but another reason never to chain Altis benchmarks).

---

## 4. The measures

Paired missions in bCombat are nearly uncorrelated (`r = -0.01` to `+0.09`, `docs/research/pair_symmetry.md`); pairing cancels host-load drift, not mission noise, and fight metrics move together as one factor. Every A/B run must pre-register one `--decide` measure and read the rest as complementary diagnostics or harm guards.

**Measurement plumbing bugs on v1.30 `master` that must be fixed before measuring:**
1. `tools/action_records.py` (`summarise`, `RESULTS`) omits `"up"` and counts success only when `result == "arrived"`. Because `bcombat_action_table` in `addons/main/lib/action.sqf` declares `"corner turn"` with success `"up"` and `bcombat_fnc_corner_tick_fix` (`addons/main/lib/corner.sqf`) closes emerged turns with `"up"`, `action_records.py` currently reports zero emerged turns. Fix `RESULTS` and per-kind success matching (`"up"` for `"corner turn"`).
2. `docs/research/probes/routine_use/use.py` joins `[BTF_EVT]` `"hit"` lines (which `teamfight_observer.sqf` logs as relative `_relT = time - BTF_t0`) directly against `[BC_ACT]` `OPEN`/`CLOSE` timestamps (absolute mission `time`). Because `BTF_t0` is ~3–6 s and not logged in `BTF_META`, every turn-hit attribution window in `use.py` is shifted by `BTF_t0`—longer than a turn. Fix by appending `BTF_t0` to `BTF_META` (bumping `BTF_observerVersion` from 4 to 5, positional append only so old parsers stay intact) and integrating the corner-funnel reader into `tools/action_records.py` / `tools/panel.py`.
3. `addons/main/lib/action.sqf` (`bcombat_fnc_action_look_end`) schedules `PEEK` logging with real-time `CBA_fnc_waitAndExecute` (10 s) and `bcombat_fnc_action_flush` neither flushes pending `PEEK` records nor emits `"corner hold"` summaries for holds still open at fight end. This is mod code (left out of Step 1's tools-only task, but flagged for the first mod branch).

**Expected spreads and pair counts by measure** (grounded in `docs/research/pair_symmetry.md`, `docs/workpad/shelf_control.md`, `docs/plans/cover_scenes.md`, `docs/plans/dev_adoption.md`, `docs/plans/corner_routine.md`, `docs/plans/teamfight_benchmarks.md`; 12v12 Altis floors are scaled estimates marked `unverified` until measured on the same-build shelf):

| Measure | Exact signals | Baseline / spread | Pairs needed |
| --- | --- | --- | --- |
| **Use of corners** | Per-fight `"corner hold"` funnel (`looked → offered → set out → seated → turns → emerged "up" → fired`, plus top refusal reasons `"no line past the edge"`, `"no edge"`, `"off terrain"`, `"ledge"`), active corners per squad, and per-lane rates in Scene 3. | Sofia 24v24: 4.7/41 offered (11%), 2.4 turns (`dev_adoption.md`). Action-record arrival/count SD is ~25–35% of mean per mission (`benchmark_analysis.md`, `cover_scenes.md`). Scene 3: VR `bench_corner` floor is ~9 of 24 lanes at 3 repeats due to within-mission correlation (`cover_scenes.md`). | **Fights:** 10 panel pairs (20 mirrored pairs) resolves ≥ 25–30% relative shifts (and big jumps like 11% → 30%+ in 5–10 pairs). **Lanes (Scene 3):** 4–6 repeats (24–36 runs/archetype) resolves ≥ 35–40 pp mechanical jumps. |
| **Fire from cover** | Observer `covUseSh` (rds/man), `covHitLk` (hits/man), `protObs`, plus aligned `[BC_ACT]`/`[BTF_EVT]` firing-turn share, rounds per turn, dry-turn share, and hits dealt/taken during turns (with `BTF_t0` fixed). | VR broken ground `covUseSh` ~12, `protObs` 0.03–0.04 (`teamfight_benchmarks.md`); Sofia turn hits 0.2/fight (`dev_adoption.md`). Shot/hit counts carry high mission variance (`benchmark_reliability.md`: live 4-lane duel SD 10.5 shots/man). | **20 mirrored pairs** resolves ≥ 25–35% shifts in `covUseSh` and firing-turn share. **Per-use lethality and net hit exchange** (`hits_dealt - hits_taken`): do **not** use whole fights; use **within-fight coin tosses** resampled by fight (48–96 fights, ~500–1,200 occasions, as in `corner_routine.md` and `corner_known_enemies.md`). |
| **Losses** | `aAlive`, `dAlive`, **total dead of 24**, `aDmg`, `dDmg`. Report all three together because symmetric improvements cancel or favour defenders (`workplan.md`). | 24v24 VR broken ground 20-pair half-width: ±0.083 (`aAlive`), ±0.071 (`dAlive`); VR village: ±0.14 / ±0.099 (`pair_symmetry.md`, `shelf_control.md`); total dead of 48 SE ±0.31 at 160 pairs (`dev_adoption.md`, ~±1.7 dead at 20 pairs). On **12v12 Altis** (half as many men), expect 20-pair half-width **±0.14 to ±0.22** (`unverified` until shelf run). | **Never `--decide` at 10–20 pairs.** Use 20 mirrored pairs as a **large-harm guard** only. Resolving 4–5 pp survival takes 80–160+ pairs—or within-fight coin tosses (48–96 fights) for per-use mortality. |
| **Ground** | `aFwdM`, `aSustStp`, `aStrideM`, `aLagFrac`, `aObjArr`, plus squad-level displacement in `BTF_SQUAD_SUM` (checking `YELLOW` restraint vs `RED` closing in Scene 2). | 24v24 VR 20-pair half-widths (`shelf_control.md`, `cover_scenes.md`): `aSustStp` ±0.018–0.029 (tightest), `aStrideM` ±1.6–2.5 m, `aLagFrac` ±0.032–0.047, `aFwdM` ±11–12 m (`close_free` ±4.4 m, `close_attack` ±7.7 m). Expect similar or slightly wider (±8–13 m `aFwdM`, ±0.025–0.035 `aSustStp`) on 12v12 Altis (`unverified`). | **10–20 mirrored pairs** resolves `aSustStp` (≥ 0.03) and `aStrideM` (≥ 2.5 m); **20–40 pairs** resolves `aFwdM` (≥ 8–12 m) and `YELLOW` vs `RED` displacement separation. |
| **Time without sight** | Observer `blindSt`, `blind12`, `regSightS`, `sightOpp`, paired with action-trace `blind held s / total held s` (`tools/blind_holds.py`, `use.py`). Note `BTF_evalSightAndKnowledge` (`teamfight_observer.sqf`) excludes `supRec` (`suppression >= 15` or near miss ≤ 4 s), so always read `blindSt` beside `supRec` and held-blind share. | Sofia 24v24: `blindSt` 0.38–0.43, `blind12` 0.41–0.43, `regSightS` ~32 s, held seconds blind 93% (`teamfight_benchmarks.md`, `dev_adoption.md`). VR broken ground `blindSt` 95% CI half-width ~±0.04–0.05 at 10 pairs. Expect **±0.03–0.05 at 20 pairs** on Altis (`unverified`). | **10–20 mirrored pairs** resolves a 5–8 pp drop in `blindSt` or blind-hold share; **20–40 pairs** resolves 5–8 s shifts in `regSightS`. |

---

## 5. A player-led squad in a benchmark: what can be done without a human

On a headless dedicated server (with or without a Headless Client), `allPlayers` is empty and `isPlayer _unit` is always `false` for every soldier (`HC1` is a `HeadlessClient_F`, not a squad leader). The repository already simulates a player-led squad in `tools/test_harness/bcombat_test.VR/tests/test_halt_player_squad.sqf`, `tests/test_corner_permission.sqf`, and `bench/bench_halt_cover.sqf`: spawn an AI stand-in leader, lock its movement (`disableAI "PATH"`, `disableAI "MOVE"`), and temporarily override `bcombat_fnc_is_player_led` (`addons/main/lib/predicates.sqf`) to return `true` for the flagged group, restoring the original function on cleanup.

**Code audit of what the stub covers and where it leaks (verified in `addons/main/lib/`):**
- **Covered cleanly through `bcombat_fnc_is_player_led`:** `bcombat_fnc_raise_in_cover_free` (`predicates.sqf`), `bcombat_fnc_corner_judge` and `bcombat_fnc_corner_may_pulse` (`corner.sqf`), `bcombat_fnc_squad_contact` and `bcombat_fnc_blind_trace` (`blind_hold.sqf`), `bcombat_fnc_can_move_to_cover`, `bcombat_fnc_group_halt_state`, `bcombat_fnc_order_reading`, `bcombat_fnc_leash_area`, and `bcombat_fnc_cover_slot_anchor` (`movement.sqf`), `bcombat_fnc_halt_block` and `bcombat_fnc_halt_try` (`halt.sqf`), and `bcombat_fnc_cover_claim_move`, `bcombat_fnc_cover_attack_watch`, and `bcombat_fnc_cover_lock_review` (`owner.sqf`). (Callers in `contact.sqf`, `voluntary.sqf`, `grenades.sqf`, `stride.sqf`, and `task.sqf` appeared in grep but were not read in full.)
- **Raw `isPlayer` / `allPlayers` calls that bypass the stub:**
  1. `addons/main/lib/combat_order.sqf` (`bcombat_fnc_combat_order_wait`): `case (isPlayer _leader)` (COMBAT hand-back).
  2. `addons/main/lib/hearing.sqf` (`bcombat_fnc_danger`, `bcombat_fnc_hearing_leader`): `isPlayer _leader` and `isPlayer (leader _listener)` (behaviour escalation and leader investigation).
  3. `addons/main/lib/predicates.sqf` (`bcombat_fnc_is_ai_unit`, `bcombat_fnc_can_escalate`, `bcombat_fnc_in_formation`, `bcombat_fnc_cover_duty_ai`): all check raw `isPlayer _unit`, so bCombat still treats the stand-in leader itself as an AI unless the leader is muted (`disableAI "PATH","MOVE","TARGET","AUTOTARGET","AUTOCOMBAT"`, `setCombatMode "BLUE"`, `allowDamage false`, or excluded via `bcombat_allowed_units`—and the fixture should track an `aiOnly` leak counter just as `bench_halt_cover.sqf` does).
  4. `addons/main/lib/step.sqf`: reads `allPlayers` to estimate whether Arma ticks AI movement every 0.1 s (within 100 m of a player) or 0.2 s (farther away). On a headless server with no human client, AI movement ticks at 0.2 s (engine behaviour observed in `step.sqf`; exact client-vs-server tick difference is only partially recorded in `docs/research/step_and_corner.md` — `not read` in full).

**What CAN be measured honestly without a human (Scene 4):**
- Policy gates: whether subordinates of a `bcombat_fnc_is_player_led` squad actually enter holds, reserve corners, seat, and fire turns on real Altis geometry when `player_order_free` holds, both in `YELLOW` and `RED`, and with `bcombat_allow_player_group_cover` toggled.
- Leader-motion hysteresis: holds and corners surviving a 2 m leader fidget and terminating cleanly via `"squad moving"` + `doFollow` on a 5–10 m leader walk-off.
- Order precedence: immediate abandonment of a seat or live turn (`tObey`), zero stranded `STOP`/claims, and zero rounds fired after scripted `doMove`, `doStop`, `doFollow`, and `setCombatMode "GREEN"`.

**What CANNOT be measured without a human (stays in the manual playtest matrix in `tools/AGENTS.md`):**
- Native Arma player command-bar semantics (`1-1 Move`, `1-6 Stop`, `2-Target`, `3-Engage at Will`, `7-Combat Mode`), which can differ from scripted `doMove`/`doStop` in `currentCommand` and `expectedDestination` timing (`unverified` in headless probes).
- Real human movement cadence (irregular stop-start, peeking, sprinting away, looking around), client-local squad ownership at 60+ fps, and `selectPlayer` / Zeus `remoteControl` handovers.
- Visual feel—whether subordinates using corners beside a player look decisive rather than fidgety or disobedient.

Do **not** mix a stubbed player-led squad into Scenes 1 or 2; keep it isolated in Scene 4 so raw-`isPlayer` leaks cannot contaminate AI-led fight metrics.

---

## 6. The scenes as a bounded build task

Keep the builder's first task strictly **tools and benchmarks only (zero mod code)**, delivering the smallest set that can run and be inspected on Altis before any feature branch starts.

**Smallest first step (Step 1 — builds the baseline and gates the round):**
1. **Measurement fixes (prerequisite):**
   - `tools/action_records.py`: accept `"up"` in `RESULTS` and per-kind success matching (`"corner turn"` succeeds on `"up"`), add a reusable corner-funnel summary (absorbing `docs/research/probes/routine_use/use.py` logic) that aligns `[BTF_EVT]` hits using `BTF_t0`, and add offline unit tests in `tools/test_action_records.py` (`not read` — check existing test filename before editing).
   - `tools/test_harness/bcombat_test.VR/bench/teamfight_observer.sqf`: append `BTF_t0` to `BTF_META` and bump `BTF_observerVersion` to 5 (keeping `[BCOMBAT_BENCH]` under its 950-byte assertion).
   - `tools/panel.py`: add optional `world` per member in `MEMBERS` (default `"VR"`), pass `--world` in `ab_command`, add an opt-in `altis_towns` member (`bench_town_altis`, `--world Altis`, 60 fps, `--action-records 2`), and surface the corner-funnel summary alongside `teamfight_analysis.py` output. Keep `STANDARD` unchanged until the shelf control proves stability.
2. **Coordinate scouting & validation (one-off scratch probe, not committed as a test):**
   - Scout exact dry coordinates on Altis for Kavala (`town_slope_assault_12v12`), Athira/Neochori (`town_block_free_12v12`), and the seven ≥ 2 km-spaced archetypes of `bench_corner_altis.sqf`. Verify house passability (`calculatePath`), zero water/roof spawns, slope grades, and natural contact without `reveal` in Scene 2.
3. **New benchmark files and harness wiring:**
   - `tools/test_harness/bcombat_test.VR/bench/bench_town_altis.sqf` (new): Scenes 1 and 2 (`town_slope_assault_12v12_w/_e`, `town_block_free_12v12_w/_e`) reusing `teamfight_observer.sqf` and `teamfight_layouts.sqf`.
   - `tools/test_harness/bcombat_test.VR/bench/bench_corner_altis.sqf` (new): Scene 3 (the seven real-ground corner lanes, plus the `RED` house-corner lane), reusing `bench/helpers.sqf` and `BCB_beginIsolationCheck`.
   - `tools/test_harness/bcombat_test.VR/initServer.sqf`: register `bench_town_altis` and `bench_corner_altis` in `_bench_altis` (picked up automatically by `parse_registered_bench` and `apply_world_fixtures` in `tools/run_tests.py`).
   - `tools/benchmark_analysis/metrics.py`: add `UNITS`, `RELATED`, and `NOTES` entries for `bench_town_altis` and `bench_corner_altis` (aliasing `bench_teamfight_altis` for `bench_town_altis`).
   - `tools/AGENTS.md` and `docs/workpad/shelf_control.md`: document the new scenes and record the v1.30 same-build shelf floors.

**Explicitly left out of Step 1 (Step 2 / later branches):**
- Scene 4 (`bench_player_town_altis.sqf`) — build in Step 2 right before player-led routines land so its assertions match the final player-led gate.
- Playable Eden mission (`tools/playable_missions/`) mirroring Scene 2 for human eyes — small follow-up once coordinates lock in.
- Fixing `bcombat_fnc_action_look_end` real-time delay / `bcombat_fnc_action_flush` (`addons/main/lib/action.sqf`) — belongs in the first mod branch, not a zero-mod-code tools task.
- Replacing or dropping `fights30` / `fights60` in `tools/panel.py`'s `STANDARD` — wait until `altis_towns` has a clean shelf control and proves lower cost/higher signal.

**Budget:**
- **Builder time:** 10–14 hours for Step 1 (2–3 h plumbing + tests, 2–3 h Altis scouting + passability verification, 4–5 h `bench_town_altis.sqf` + `bench_corner_altis.sqf` + wiring, 2–3 h pilot, sensitivity check, shelf run, and write-up). Step 2 (`bench_player_town_altis.sqf` + playable mission) is an additional 4–6 hours.
- **Server time (through `tools/arma_queue.py`):** ~0.5 server-hours for scouting and `bench_corner_altis` pilot (6 repeats); ~4–5 server-hours for a 10-pair (20 mirrored missions/side) same-build shelf control of `bench_town_altis` at 60 fps plus one 5-pair known-toggle sensitivity check (`bcombat_allow_driven_movement=false` vs `true`).

**Verification and handoff (what Step 1 hands back):**
- Clean Tier 1 (`hemtt check && hemtt build --no-bin`), Tier 2 (`python3 tools/run_tests.py self-test`, plus tool unit tests), and **one pass** of Tier 3 (`python3 tools/run_tests.py --hc -j auto`, per Decision 39 — no repeat chases), zero RPT script errors or warnings.
- Pilot health table proving `simWall == 1.00`, `fpsMean >= 54` (`>= 90%`), `obsMs` budget, zero `BCB_beginIsolationCheck` cross-lane events, and natural contact rate in Scene 2.
- Known-toggle sensitivity check (`bcombat_allow_driven_movement=false` vs `true`) confirming the scenes and fixed `action_records.py` cleanly detect corner-routine activity and aligned turn hits.
- Baseline v1.30 corner-funnel breakdown by refusal reason on sloped Kavala, flat-screened Athira/Neochori, and the seven Altis structure archetypes—answering directly whether watching corners or house-corner candidates unlock more urban fights—plus the 10-pair same-build shelf floors for every metric in Section 4.

**What would close the idea:** If 12v12 Altis still fails `fpsMean >= 54` under normal queue load, drop to 8v8 (two 4-man fireteams) before abandoning 60 fps; if natural contact in Scene 2 cannot reach ≥ 90% of missions without `reveal`, replace the site rather than violating perceived-knowledge-only; if `bench_corner_altis` shows no refusal gap between VR and Altis walls/slopes, retire the duplicate wall lanes and keep only house, slope, clutter, screened, and leaderless lanes.
