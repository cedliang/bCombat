# Why a corner is not taken in an Altis town: Gemini's design of the measurement

**Unreviewed proposal.** Written by Gemini (neon, xhigh) on 26 December 2026, reading `master` at `0adbd219` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** The measurement that sizes, in towns on Altis, each cause for which a soldier who could fight from a corner does not: what is counted today, the funnel step by step, corners that never became a candidate, towns and scenes, the standing figure, the work as a bounded task.

---

## Summary for the coordinator

**Recommendation.** Build a read-only Altis town measurement pack strictly under `tools/` and `docs/research/probes/`, touching zero files under `addons/`. Run **12 vs 12** fights at **1× speed** across **three Altis towns** — Sofia (flat village, continuity with existing numbers), Athira (semi-dense provincial town), and Kavala (dense sloped hillside town) — under two regimes (**advancing with waypoints** and **free urban contact without waypoints**, mixing YELLOW and RED squads). Keep the live fights fast and unperturbed by logging lightweight state snapshots every second plus hold and cover-decision transitions, then run a **second, static replay pass on the same Altis map** (no AI fighting) that evaluates the exact logged `(soldierPos, formationSlot, perceivedThreatPos)` snapshots for unconsidered house corners, long-wall ends, and downrange-screened edges. Fix two silent bugs in existing readers (`tools/action_records.py` dropping `"up"` corner turns; `docs/research/probes/routine_use/use.py` comparing raw `[BC_ACT]` time against relative `[BTF_EVT]` time). Adopt **corner-engaged share of living contact time** (paired with **productive corner turns per 100 living contact-soldier-minutes** and **survival delta**) as the round's standing figure, and measure its true same-build spread in a 16-pair A/A run before changing any mod behaviour.

**Three things most likely to go wrong.**
1. **Conflating Cause 1 and Cause 2.** In `addons/main/lib/corner.sqf`, `bcombat_fnc_corner_hope` rejects with `"no line past the edge"` *before* `bcombat_fnc_corner_find` ever checks whether an edge exists. Treating existing `"no line past the edge"` counts (54% in Sofia) as "screened cover ends" will over-credit watching corners when many of those soldiers stood mid-wall.
2. **Denominators shifting under the round's own changes.** Measuring "corners per cover hold" breaks as soon as in-place holds double the hold count. Normalise by **living soldier-seconds under contact in town**, not by holds.
3. **Starving Altis server ticks or perturbing live fights.** Running 24 vs 24 at 2× speed or casting heavy counterfactual geometry rays inside live fights distorts `step.sqf` timing and tick rates. Keep live fights at 12 vs 12, 1× speed, and defer heavy candidate-geometry rays to the static Altis replay pass.

---

## 1. What is already counted today and from which records, and what those counts cannot say

Four diagnostic sources already exist on `master` (v1.30):

1. **Action records (`[BC_ACT]`)** emitted by `addons/main/lib/action.sqf` (level 1 `--action-records` and level 2 `--action-trace`) and read by `tools/action_records.py`, `tools/blind_holds.py`, `tools/voluntary_looks.py`, and `docs/research/probes/routine_use/use.py`.
   - `addons/main/lib/corner.sqf` logs `WIN` `"corner hold"` once in `bcombat_fnc_corner_end` with the furthest stage reached (`"not looked"`, `"no corner"`, `"not seated"`, `"no turn"`, `"turns"`) and the dominant refusal or end reason; `WIN` `"corner offer"` on each sweep in `bcombat_fnc_corner_none` / `bcombat_fnc_corner_tick_ask`; `WIN` `"corner seat"` and `"corner turn"` when choosing against `"wait"`; `WIN` `"corner end"` when a hold with at least one seat closes; and `OPEN`/`LEG`/`CLOSE` for `"corner seat"` (result `"arrived"`) and `"corner turn"` (result `"up"`, legs `"lean"`/`"step"`, `"out"`, `"first round"`, `"back"`, `"home"`, close reason `"<why>, <rounds> rounds"`).
   - At level 2, `bcombat_fnc_task_rejoin` (`addons/main/lib/task.sqf`) calls `bcombat_fnc_action_hold` (`HOLD`) every maintenance sweep (`bcombat_features_clock`, default 3 s in `addons/main/config.sqf`) and at hold end, and `bcombat_fnc_initiative_try` (`addons/main/lib/voluntary.sqf`) / `bcombat_fnc_blind_try` (`addons/main/lib/blind_hold.sqf`) emit `HTRY`. Voluntary rises emit `PEEK` via `bcombat_fnc_action_look_end` (`addons/main/lib/action.sqf`).
2. **Teamfight observer** (`tools/test_harness/bcombat_test.VR/bench/teamfight_observer.sqf`, schema v4): emits `[BTF_META]`, `[BTF_SQMETA]`, `[BTF_ROSTER]` (including `netId`), 1 s `[BTF_TICK]` snapshots (position, heading, speed, stance, behaviour, `currentCommand`, task code, suppression, damage, alive, screen/view flags, perceived position, `expectedDestination`), `[BTF_EVT]` (`shot`, `hit`, `sup`, `kill`, `own`, `lpause`, `scen`), `[BTF_ACTEFF]` (3 s post-arrival effect, fixed 26 December to count enemy knowers), `[BTF_PERF]`, and `[BCOMBAT_BENCH]`.
3. **Existing summary scripts**:
   - `docs/research/probes/routine_use/use.py` produced the v1.30 Sofia table in `docs/plans/dev_adoption.md` (12 fights: 69 cover holds, 49 ended holds with the routine, 41 looked, 4.7 offered, 2.2 set out, 1.3 finished a turn, 2.4 turns, 1.8 out, 1.0 fired, 3.4 rounds, 0.2 hits, 93% blind hold time).
   - `tools/panel.py` reads `[BCOMBAT_BENCH]` CSV lines only; it reports no routine funnel.
4. **Research probes**:
   - `docs/research/probes/holds_and_places/` (`holds_probe.sqf`, `place.sqf`, `read_holds.py`, `read_places.py`): 40 pre-v1.30 Sofia fights scanning 21 lateral cells (±2.5 m, 0.25 m step) at 1.5 s into holds. Showed 56% of kneeling holds had a cover end within 2.5 m, only 11% had an edge showing the enemy's perceived place, and 84% had a distant screen blocking that place; cover classes were 54% wall/fence, 19% house, 9.5% vehicle/wreck.
   - `docs/research/probes/real_ground/survey.sqf`: static dry-run at 6 Altis sites, calling shipped `bcombat_fnc_cover_collect` / `bcombat_fnc_cover_evaluate` but an experimental prototype `SCC_find` (not shipped `bcombat_fnc_corner_offer`) and only on bearings where an enemy already had clear sight to the open start point.

### Bugs and blind spots in today's records

- **Three instrumentation bugs already in the tree**:
  1. `tools/action_records.py` hardcodes `result == "arrived"` and excludes `"up"` from `RESULTS`. Because `bcombat_action_table` (`addons/main/lib/action.sqf`) sets `"corner turn"`'s arrival result to `"up"`, `action_records.py` reports zero arrived corner turns, and `bcombat_fnc_action_end` never schedules `EFF` or `[BTF_ACTEFF]` for corner turns.
  2. `docs/research/probes/routine_use/use.py` matches `[BC_ACT]` `"corner turn"` timestamps (raw mission `time`) against `[BTF_EVT]` `"hit"` timestamps (`time - BTF_t0`, relative to fight start), while `[BTF_META]` never logs `BTF_t0`. Turn-hit windows are shifted by `BTF_t0` seconds.
  3. `bcombat_fnc_action_look_end` (`addons/main/lib/action.sqf`) schedules `PEEK` emission 10 s later via `CBA_fnc_waitAndExecute` (real time, not mission time), and `bcombat_fnc_action_flush` does not flush pending `PEEK` records.
- **Open holds vanish from `"corner hold"`**: `bcombat_fnc_corner_end` runs only when a hold closes. In `docs/plans/dev_adoption.md`, Sofia had 69 holds (`HOLD`) but only 49 ended routine records (`"corner hold"` `WIN`) — 29% of holds were dropped at mission end.
- **Pre-hold attrition is invisible**: Every existing routine reader starts at holds that already exist. None counts soldiers under contact who took `"stay"` under fire without a hold (`bcombat_fnc_evasive_cover` in `addons/main/lib/suppression.sqf`), failed `bcombat_fnc_halt_try` (`addons/main/lib/halt.sqf`), finished a cover move with `_shouldHold == false` (`bcombat_fnc_task_move_to_cover` in `addons/main/lib/task.sqf`), or fought from behind a wall with no hold at all.
- **`"no line past the edge"` conflates downrange screens with having no edge**: `bcombat_fnc_corner_hope` (`addons/main/lib/corner.sqf`) rejects with `"no line past the edge"` *before* `bcombat_fnc_corner_find` scans for a cover end. A soldier sitting in the middle of a 12 m solid wall fails `corner_hope` and is logged as `"no line past the edge"`, indistinguishable from a soldier sitting right beside an open alley whose enemy is behind a second building.
- **`"not permitted"` hides distinct bars**: `bcombat_fnc_corner_tick_ask` collapses the entire boolean `bcombat_fnc_raise_in_cover_free` (`addons/main/lib/predicates.sqf`) into `"not permitted"`, hiding `"squad stopped"`, player-led squads, leaderless holds (which keep a non-`STOP` command under `bcombat_fnc_cover_lock`), and Arma's `"ATTACKFIRE"` / `"ATTACK AND FIRE"` commands (which `bcombat_fnc_raise_in_cover_free` omits even though `bcombat_engine_attack_commands` includes them).
- **Zero visibility of unconsidered cover**: Existing logs cannot tell whether `"no edge"` meant no nearby structure, an enterable house excluded by `bcombat_fnc_cover_collect`, a long wall's end lost to `_endMargin` (1.5 m), or a corner sitting 4–20 m away.
- **Single flat village only**: Today's Altis evidence comes solely from Sofia 24 vs 24 — no sloped terrain, no semi-dense provincial town, no dense multi-storey blocks, and no waypointless urban fight.

---

## 2. The funnel, step by step, from "a soldier under contact in a town" to "he fires from a corner"

Every step below maps to the exact function read on `master`. Steps marked **[NEW]** cannot be sized from existing `[BC_ACT]` + `[BTF_TICK]` records alone.

| Step | Transition | Governing file & function | Existing record | What is needed to count it |
| --- | --- | --- | --- | --- |
| **0. Population** | Living, local, on-foot AI soldier in a town in `COMBAT` with an active perceived contact (own/squad `targetKnowledge` age < 30 s, `assignedTarget`, or fire cue < 15 s) | Mission state; `bcombat_fnc_is_ai_unit` (`addons/main/lib/predicates.sqf`) | `[BTF_TICK]` (lacks squad-perceived contact flag & cover-meta state) | **[NEW]** 1 Hz probe snapshot `[BTP_SNAP]` on every living soldier in contact |
| **1. Cover trigger** | Soldier enters a cover path rather than staying without a hold, pressing on, smoking, or never triggering Halt | `bcombat_fnc_evasive_cover` (`addons/main/lib/suppression.sqf`), `bcombat_fnc_cover_choose` (`addons/main/lib/utility.sqf`), `bcombat_fnc_halt_try` (`addons/main/lib/halt.sqf`), `bcombat_fnc_contact_try` (`addons/main/lib/contact.sqf`, default off in `addons/main/config.sqf`), `bcombat_fnc_position_moves` (`addons/main/lib/position.sqf`) | `[BC_ACT]` `WIN` `"cover"` covers reactive choice only; `"stay"` without `_contactLeg` and `halt_try` refusals emit nothing | **[NEW]** Probe snapshot + transition watcher reading `bcombat_cover_meta`, `bcombat_evasive_cover`, `bcombat_cover_decision`, `bcombat_cover_hold`, and halt state (`bcombat_fnc_group_halt_state`, `bcombat_fnc_unit_in_cover`, distance to `formationPosition`, `bcombat_halt_min_travel` 3 m / `bcombat_halt_radius` `[8,6]`) |
| **2. Candidate & selection** | Cover search produces a spot within `bcombat_corner_catchment` (2.2 m) of an actual edge | `bcombat_fnc_cover_collect`, `bcombat_fnc_cover_eval_outdoor`, `bcombat_fnc_building_position_eval`, `bcombat_fnc_cover_evaluate` (`addons/main/lib/cover.sqf`) | None (only final chosen cover point in `bcombat_cover_move` / `[BC_ACT]` `"cover"`) | **[NEW]** Offline static Altis replay (Section 3) comparing shipped `bcombat_fnc_cover_collect` output against full nearby corner geometry at each trigger/hold snapshot |
| **3. Travel to hold** | Cover move arrives (`_arrived`) AND starts a hold (`_shouldHold`), attaching the routine | `bcombat_fnc_task_move_to_cover` (`addons/main/lib/task.sqf`) → `bcombat_fnc_cover_hold_begin` (`addons/main/lib/owner.sqf`) → `bcombat_fnc_corner_consider` (`addons/main/lib/corner.sqf`) | `[BC_ACT]` `"cover"` `OPEN`/`CLOSE` counts arrivals vs aborts; `"arrived"` with `_shouldHold == false` logs reason `"nothing to return to"`; `HOLD` (level 2) logs active holds every 3 s | Existing `[BC_ACT]` level 2 + probe recording hold-start snapshot on first observation of a new `bcombat_cover_hold` ref (including holds still open at fight end) |
| **4. Search admission** | Holding soldier passes `corner_tick_ask` gates (`asks < 4`, `!has_task`, `cover_at_hold`, `raise_in_cover_free`, `is_in_detail_range`, 3 s since `bcombat_fire_time`) | `bcombat_fnc_corner_tick_ask` (`addons/main/lib/corner.sqf`), `bcombat_fnc_raise_in_cover_free` (`addons/main/lib/predicates.sqf`) | `WIN` `"corner hold"` `"not looked"` collapses all bars into `"not permitted"` or `"busy or not at his cover"` | **[NEW]** Probe decomposes every `bcombat_fnc_raise_in_cover_free` clause separately at hold snapshots: `"squad stopped"`, `is_player_led`, `is_leaderless` / `cover_locked`, `currentCommand` (`ATTACKFIRE` / `MOVE` / `""`), `hold` past cap, `unitPos` lock, hold-fire, AI locks, velocity ≥ 0.5, `has_task` |
| **5. Threat placement** | Soldier has ≥1 enemy in `corner_asks`: age < 30 s, squad view (`squad_view_age >= 0`), range `10 m .. weaponMax`, error ≤ `max(2, 0.2 * dist)` | `bcombat_fnc_corner_threats`, `bcombat_fnc_corner_asks`, `bcombat_fnc_corner_age` (`addons/main/lib/corner.sqf`) | `WIN` `"corner offer"` logs `"no known enemy"` / `"enemy too close"` / `"out of range"` / `"place too vague"` (only per sweep, not per hold) | **[NEW]** Probe logs per-hold threat drop cause, explicitly flagging two hidden drops: `< 10 m` CQB floor (`bcombat_corner_nearest`) and the bug in `bcombat_fnc_corner_threats` that discards `(_knowledge select 1) >= 30` *before* `bcombat_fnc_corner_age` can substitute `squad_view_age` |
| **6. Pre-search sightline sieve (`corner_hope`)** | Any lateral eye ray (`±0.1..2.9 m`, flat Z) clears to 1 m short of the perceived enemy | `bcombat_fnc_corner_hope` (`addons/main/lib/corner.sqf`) | Emits `"no line past the edge"` — **conflated** with step 7's `corner_line_open` and with mid-wall positions that have no edge at all | **[NEW]** Static replay splits `"no line past the edge"` into: (a) **real cover end opening down a street/alley, enemy screened downrange** (watching corner), (b) **no cover end within 2.9 m** (mid-wall / indoor), (c) **slope flat-Z miss** (clear when rays follow `getTerrainHeightASL`, blocked at flat Z) |
| **7. Edge geometry & offer** | `corner_offer` finds a hard cover face, ≥0.6 m hide room, clear 4-ray `corner_line_open`, clear `step_lane`, reach ≤ 2.2 m, unoccupied (`corner_free`), in bounds (`corner_in_bounds`) | `bcombat_fnc_corner_find`, `bcombat_fnc_corner_at_edge`, `bcombat_fnc_corner_line_open`, `bcombat_fnc_corner_free`, `bcombat_fnc_corner_in_bounds` (`addons/main/lib/corner.sqf`), `bcombat_fnc_step_lane` (`addons/main/lib/step.sqf`) | `WIN` `"corner offer"` records refusal strings (`"off terrain"`, `"no edge"`, `"no face"`, `"soft cover"`, `"no room to hide"`, `"no line past the edge"`, `"no room to come out: ..."`, `"too far"`, `"taken"`, `"out of bounds"`) | **[NEW]** Static replay re-tests failed edges with (i) terrain-snapped Z, (ii) step-only standoff `[0.7, 0.9, 1.1] m` vs shipped `[1.3, 1.6, 1.9] m`, (iii) relaxed `"off terrain"` (>0.35 m porch/plinth check), and (iv) watching-corner open-sector rule, sizing each geometric killer |
| **8. Decision to seat** | Offered corner beats `"wait"` and blind-hold rise, passes `corner_turn_barred` and `corner_opens`, and kneels into `task_corner` within 5 s | `bcombat_fnc_corner_tick_watch`, `bcombat_fnc_corner_bid`, `bcombat_fnc_corner_turn_barred`, `bcombat_fnc_corner_weigh`, `bcombat_fnc_corner_choice`, `bcombat_fnc_corner_tick_wait` (`addons/main/lib/corner.sqf`), `bcombat_fnc_blind_try` (`addons/main/lib/blind_hold.sqf`) | `WIN` `"corner seat"` logs `won` / `lost` (`"waiting is better"`) / `not looked` (barred reason) | Existing `[BC_ACT]` level 2 + probe capturing open-hold state at mission end so `"not seated"` holds never vanish |
| **9. Seating execution** | Soldier steps to the seat mark (`_home`) via `step_start`/`step_tick` without aborting | `bcombat_fnc_corner_tick_seat`, `bcombat_fnc_corner_judge`, `bcombat_fnc_corner_yield` (`addons/main/lib/corner.sqf`), `bcombat_fnc_step_start`, `bcombat_fnc_step_tick` (`addons/main/lib/step.sqf`) | `[BC_ACT]` `"corner seat"` `OPEN`/`CLOSE` (`arrived` vs `abandoned`/`interrupted` + reason) | Existing `[BC_ACT]` (plus fixing `action_records.py` / new funnel parser to include open actions) |
| **10. Turn start & emergence** | Seated soldier wins `"corner turn"` against `"wait"`, leans or steps out to `_out` without ducking or aborting | `bcombat_fnc_corner_tick_hold`, `bcombat_fnc_corner_turn`, `bcombat_fnc_corner_tick_out`, `bcombat_fnc_corner_duck` (`addons/main/lib/corner.sqf`) | `WIN` `"corner turn"`; `[BC_ACT]` `"corner turn"` `OPEN`, `LEG` (`"lean"`/`"step"`, `"out"`), `CLOSE` | Existing `[BC_ACT]`, read with a parser that accepts result `"up"` |
| **11. Firing & effect** | Soldier fires ≥1 round while out, lands hits, returns to `_home` without dying; tracks dry turns (`dry >= 3` → `"nobody found"`) and 30 s `maxHold` | `bcombat_fnc_corner_tick_out`, `bcombat_fnc_corner_tick_fix`, `Fired` EH (`addons/main/lib/corner.sqf`); `[BTF_EVT]` `hit`/`kill` (`teamfight_observer.sqf`) | `[BC_ACT]` `"corner turn"` `LEG` `"first round"`, `CLOSE` `"<why>, <rounds> rounds"`; `[BTF_EVT]` `hit` / `kill` | **[NEW]** Fix `BTF_t0` offset (log `BTF_t0` in probe meta) to join corner turns cleanly to `[BTF_EVT]` hits dealt and hits/kills taken while seated or out; split dry turns by `> 50 m` (sight-retest regime) vs `≤ 50 m` |

*Note on player-led squads (Cause 4).* On a headless dedicated server there is no human client (`isPlayer` is always `false`). `tools/test_harness/bcombat_test.VR/tests/test_halt_player_squad.sqf` tests player-led predicates by monkeypatching `bcombat_fnc_is_player_led` and pinning a dummy leader, which cannot measure how often a human player pauses or shifts. Therefore this measurement sizes **followers of stopped AI squads (`"squad stopped"`)** and **leaderless squads** empirically on Altis, while recording the player-led bar as a **structural 100% block** verified in `bcombat_fnc_raise_in_cover_free` (`addons/main/lib/predicates.sqf`) and `bcombat_allow_player_group_halt_cover` (`addons/main/config.sqf`, default `false`).

---

## 3. Counting what never became a candidate

To find corners a soldier could have used without changing mod behaviour — and without using enemy ground truth — split the work into **lightweight live capture** and an **offline static Altis replay pass**.

### Why two passes beat live raycasting
Casting candidate searches across 20 m around 24 fighting soldiers during a live Altis mission risks frame-rate drops that directly alter AI decision timing (`time` caps at +100 ms/frame while CBA timers advance by full wall frame time; recorded in `docs/plans/clock_margins.md` and `AGENTS.md` section 4). Logging snapshots live and re-running geometry queries on a quiet Altis replay server guarantees **zero perturbation** of the live fights and allows re-running new candidate or watching-corner definitions against the exact same recorded fight moments.

*(Dynamic caveat: moving squadmates, smoke clouds, and walls destroyed mid-fight do not exist identically in a static replay. Record live friendly positions within 20 m and `damage` of nearby walls/houses in the snapshot, and log live occupancy separately so any dynamic-only difference is bounded.)*

### Step A: Lightweight live capture (mission-side observer extension, no `addons/` edits)
A mission-side probe script (`probes/town_corners/live_probe.sqf`, loaded by the benchmark mission alongside `teamfight_observer.sqf`) runs a 1 Hz unscheduled snapshot (`[BTP_SNAP]`) plus event snapshots on:
- every new hold (`bcombat_cover_hold` reference change),
- every `"stay"` cover decision (`bcombat_cover_decision` transitioning to `"stay"` with no hold),
- every 3 s while a soldier is in `COMBAT` with an active perceived contact and not in an active corner seat/turn.

Each snapshot writes only cheap reads (no geometry rays): mission `time`, `BTF_t0`, unit `netId`, group, side, combat mode, `getPosASL`, `formationPosition`, `stance`, `currentCommand`, `bcombat_owner` move/fire owner, `bcombat_cover_hold` state and `retained` field, `bcombat_cover_decision`, decomposed booleans for every clause of `bcombat_fnc_raise_in_cover_free`, living nearby friendly positions (`≤ 20 m`), and the unit's **perceived threat list** — strictly from `targetKnowledge` and `bcombat_fnc_squad_view_age` (identical to `bcombat_fnc_corner_asks` / `bcombat_fnc_blind_situation`, never enemy ground truth). As a strictly separate observer-only outcome column (never fed into candidate or corner evaluation), record whether any living enemy is within `200 m` and has open `VIEW` to the tested outer spot, so later analysis can tell whether watching corners actually point where enemies appear.

### Step B: Static Altis replay (`probes/town_corners/replay_eval.sqf`)
A dedicated headless replay mission loads Altis, spawns zero fighting AI (only one dummy observer unit for `checkVisibility` / `cover_collect` compatibility, or calls geometry helpers directly), reads a representative sample of logged snapshots (e.g. every hold start, every non-hold `"stay"` event, and every 5 s of non-corner contact time — roughly 1,500–2,500 snapshots across the run), and performs **three read-only geometric audits** per snapshot using the logged perceived threat list:

1. **Local spot classification (splitting Cause 1 vs Cause 2 at the soldier's actual spot)**:
   - Run a terrain-snapped lateral cover-end scan (`±2.5 m` in `0.25 m` steps, adapting `HP_measure` from `docs/research/probes/holds_and_places/place.sqf`, using `getTerrainHeightASL` + `1.05 m` eye height).
   - Classify the soldier's current spot into one mutually exclusive bucket:
     - `direct_corner_shipped`: shipped `bcombat_fnc_corner_offer` succeeds against a perceived threat.
     - `direct_corner_fixable`: `corner_offer` failed, but succeeds when fixing flat-Z slope rays, allowing step-only standoff `[0.7, 0.9, 1.1] m`, or relaxing `"off terrain"` (`> 0.35 m` house plinth/step).
     - `watching_corner_screened`: cover within `3 m` ends within `2.2 m` (`bcombat_corner_catchment`), the outer spot (`+0.7 m` past the edge) is clear of solids/ledges and opens a street/alley sightline **≥ 15 m** within **±45°** of the perceived threat bearing, and the inner hide spot is screened from all squad-known threats — failing *only* because a distant structure screens the enemy's perceived point.
     - `mid_wall_no_edge`: tall cover ahead, nearest end `> 2.2 m` away (also record distance to nearest end along the wall, up to `10 m`).
     - `inside_building`: overhead roof hit (`lineIntersectsSurfaces` upward within `5 m`).
     - `low_cover_top`: cover below `1.45 m` (candidate for a low-top rise, not a side corner).
     - `open_ground`: no cover within `3 m` ahead.

2. **Reachable unconsidered corner search (Cause 2, across radii `2.2 m`, `8 m`, `15 m`, `20 m`)**:
   - Around both the soldier's position and his `formationPosition` (respecting his waypoint leash via `bcombat_fnc_in_waypoint_leash` and his YELLOW/RED rule), collect all tall solid structures (`height ≥ 1.4 m`, `width ≥ 1.0 m`) within `20 m`:
     - **Enterable houses**: `nearestObjects [_pos, ["House"], 20]` (which `bcombat_fnc_cover_collect` strips out of `_hardObjs` whenever `(buildingPos 0 select 0) != 0`).
     - **Map buildings, ruins, walls, fences, solid cover**: `nearestTerrainObjects [_pos, ["HOUSE", "BUILDING", "RUIN", "WALL", "FENCE", "HIDE", "ROCK", "BUNKER"], 20, false, true]` (note `cover_collect` omits `"HOUSE"`, `"BUILDING"`, `"RUIN"`, `"BUNKER"`).
     - **Non-enterable static structures**: `nearestObjects [_pos, ["Static"], 20]` without `cover_collect`'s 16-object cap before dimension filtering.
   - Extract candidate corner spots from each object:
     - Read `boundingBoxReal [_obj, "FireGeometry"]` (falling back to `boundingBoxReal _obj`; *note: whether `"FireGeometry"` tightly wraps L-shaped Altis houses is unverified, so never trust raw box corners*).
     - For boxy objects (houses, sheds, ruins): take the two silhouette corners on the threat-lee side of the bounding box; cast one horizontal `FIRE` ray inward toward the box centre at `1.05 m` AGL to snap onto the actual exterior masonry face, then step `0.8 m` back along the face and `0.9 m` out from the face onto clear ground.
     - For elongated walls (`length ≥ 4 m`, `thickness < 2 m`): take both ends (ignoring `cover_eval_outdoor`'s `1.5 m` `_endMargin`); cast one `FIRE` ray `0.8 m` past the end along the wall axis to reject joined wall seams; place the hide spot `0.8 m` inside the end and `0.9 m` on the lee side.
   - Filter every candidate spot by physical validity (dry ground, clear standing cylinder, slope OK, not under roof, not colliding with logged live friendly positions within `1.5 m`, and screened from the primary perceived threat at kneeling height `1.05 m`, plus log whether exposed to any *other* squad-perceived threat).
   - For each valid corner candidate, run both **shipped `bcombat_fnc_corner_offer`** (direct line to perceived threat) and the **watching-corner test** (≥ 15 m open sightline past the edge within ±45° of perceived threat bearing).

3. **Attribution against shipped `bcombat_fnc_cover_collect`**:
   - At the same snapshot, invoke shipped `bcombat_fnc_cover_collect` (read-only: it mutates nothing on a dummy unit; verified in `addons/main/lib/cover.sqf`) and check whether any returned outdoor spot falls within `2.2 m` (`bcombat_corner_catchment`) of each valid geometric corner found above.
   - Every missed corner gets a concrete reason tag:
     - `excluded_enterable_house` (exterior of an enterable `House`),
     - `excluded_terrain_class` (map `HOUSE`/`BUILDING`/`RUIN` omitted from `nearestTerrainObjects`),
     - `wall_end_inset_or_single_slot` (elongated wall had `_endMargin = 1.5 m` or only kept its mid-wall winner),
     - `object_cap_16` (object was beyond index 15 of `nearestObjects` before size filtering),
     - `in_cover_veto` (`bcombat_fnc_unit_in_cover` suppressed `halt_try` search),
     - `outside_halt_leash` (valid corner existed at `8–15 m` or `15–20 m` from `formationPosition`, beyond current `bcombat_halt_radius` `[8, 6]`),
     - `offer_geometry_reject` (spot existed, but `corner_offer` refused due to flat-Z slope, `1.3 m` lean standoff, `> 0.35 m` plinth, or `< 10 m` range).

---

## 4. Which towns and scenes on Altis, force sizes, how many fights, and what VR can and cannot stand in for

### Towns and tactical regimes
Use **three Altis towns** covering the three distinct built-up geometries that exist on the map, anchored on coordinates already verified in `tools/test_harness/bcombat_test.VR/bench/bench_teamfight_altis.sqf`, `docs/research/probes/real_ground/survey.sqf`, and `docs/research/probes/town_fluidity/routes.sqf`:

1. **Sofia (flat village core, stone compound walls + low houses)** — centre `[25690, 21270]`. Keeps exact continuity with `docs/plans/dev_adoption.md` and `docs/research/holds_and_places.md` so we can calibrate the new 12 vs 12 figures against the prior 24 vs 24 Sofia baseline.
2. **Athira (semi-dense provincial town, courtyards, gardens, mixed 1–2 storey enterable houses and street blocks)** — corridor around `[13830..14140, 18500..18800]` (already routed in `docs/research/probes/town_fluidity/routes.sqf`; Neochori `[12310..12650, 14250..14520]` is an equally valid fallback if sightlines at Athira spawn points need adjustment). Matches the maintainer's "semi-dense towns" playtest directly.
3. **Kavala (dense sloped hillside town, multi-storey houses, terraces, tight alleys, steep cross-slopes)** — blocks around `[3400..3660, 12700..13180]` (already verified in `survey.sqf` and `town_fluidity/routes.sqf`). Exposes slope flat-Z failures, raised house plinths (`"off terrain"`), narrow alleys (`"no room to come out"`), and dense multi-house downrange screening.

Run **two tactical regimes** in each town, both mirrored (`_a` / `_b` swapping attacker/defender sides to cancel ground asymmetry):
- **Advancing contact (`move`)**: two attacking squads on `MOVE` waypoints (one `YELLOW`, one `RED`) entering two defending squads (one `YELLOW`, one `RED`). Tests waypoint-leash pressure, `"squad stopped"` followers, and mid-advance cover moves.
- **Free town fight (`free`, no waypoints)**: two squads per side (`YELLOW` and `RED`, no waypoints) placed ~70–90 m apart across two street blocks, already in `COMBAT` with a clean initial contact line for one scout per side so fighting begins within 10–15 s. Tests the round's primary target: squads in a town fighting from corners without scripted waypoints.

### Force size, speed, duration, and number of fights
- **Force size: 12 vs 12** (two 6-man squads per side: 24 soldiers total, matching `town_fluidity`'s 6-man squad size and halving `bench_teamfight_altis`'s 48-man load). In `docs/workpad/workplan.md`, 24 vs 24 Sofia fell below 90% frame rate on 33 of 42 servers at 60 fps and lost the clock in 27 of 40 runs at 2× speed. 12 vs 12 keeps full leader/follower and two-squad cross-support dynamics while staying calm at **1× speed** and **30 or 60 fps** (verify `simWall ≥ 0.95` in `[BTF_PERF]`).
- **Fight duration: 150 s** (long enough for contact, multiple holds, corner cycles, and repositioning, short enough to keep total runtime bounded; matches `bench_teamfight_altis.sqf`'s 150 s window).
- **How many fights**:
  - **Diagnostic funnel measurement (main pass)**: 3 towns × 2 regimes × 2 mirrored sides × 3 repeats = **36 fights** (36 × 24 = 864 soldier-fights, ~1,400–2,000 contact-soldier-minutes, giving ~±1.5–2.5 percentage point standard error on major funnel proportions). Run with `--action-trace` (level 2) at 1× speed.
  - **Standing-figure spread calibration (A/A pass)**: 16 mirrored pairs (32 fights) of the exact same `master` build split across the three towns (e.g. 6 pairs Athira `free`, 5 pairs Sofia `move`, 5 pairs Kavala `free`, using `--randomize-order`) to measure the empirical pair SD of the standing figure before any behaviour branch is judged against it.
  - **Disagreement with `docs/workpad/workplan.md` ("How experiments are run")**: That section defaults first-pass lanes to 2× speed. Real-ground town fights must run at **1× speed**: driven steps (`addons/main/lib/step.sqf`) measure positional tick intervals directly, and 2× already broke server clock integrity on Altis (`workplan.md`).

### What VR can and cannot stand in for
- **VR can stand in for**: unit and integration tests of predicates, ownership handoffs, HC locality, deterministic corner-lane geometry (`bench_corner`), rapid 2× screening of flat-ground execution mechanics, and controlled sight-retest probes (`docs/research/sight_retest.md`).
- **VR cannot stand in for**:
  1. **Downrange occlusion**: 84% of Sofia holds had the enemy's perceived place screened by a distant structure (`docs/research/holds_and_places.md`), versus ~40–43% in VR village lanes.
  2. **Real building and wall mix**: VR village has only a handful of placed props (`tools/test_harness/bcombat_test.VR/bench/teamfight_layouts.sqf`), and houses set at height 0 on flat VR ground broke AI routing (`Land_i_House_Small_01_V1_F` 0/8 in or out; recorded in `docs/research/probes/real_ground/README.md` and `AGENTS.md` section 4).
  3. **Terrain cross-slopes and plinths**: VR is perfectly flat, hiding `bcombat_fnc_corner_at_edge` and `bcombat_fnc_corner_hope`'s flat-Z ray bug, `step_lane` `"ledge"` rejections, and `> 0.35 m` `"off terrain"` rejections on raised Altis house steps.
  4. **Real edge clutter**: tapering/broken stone walls, low rubble piles, chainlink/slatted fences, and bushes protruding past masonry ends.
  5. **Altis CPU/pathing load**: map-wide object queries and house-dense `calculatePath` latency (up to 20 frames among houses; recorded in `docs/plans/route_answers.md` and `AGENTS.md` section 4).

---

## 5. The one standing figure for the round and its spread

`docs/workpad/workplan.md` asks for *"one standing figure, the share of soldiers in contact in a town who are at a place they can fight from and what they do there, with no more dead."*

### Primary standing figure
**Corner-engaged share of living contact time (`corner_share`)**:

$$\text{corner\_share} = \frac{\sum_{u,t} \mathbf{1}\!\left[\text{alive}(u,t) \land \text{in\_contact}(u,t) \land \text{corner\_active}(u,t)\right]}{\sum_{u,t} \mathbf{1}\!\left[\text{alive}(u,t) \land \text{in\_contact}(u,t)\right]}$$

- **`in_contact(u,t)`**: at 1 Hz snapshot $t$, soldier $u$ is alive, on foot, in `COMBAT`, and either has a perceived enemy with `age < 30 s` (`targetKnowledge` or squad view), an alive `assignedTarget`, or took incoming fire within `15 s`.
- **`corner_active(u,t)`**: soldier $u$ is currently in a corner routine state `seat`, `hold`, `out`, `fire`, `back`, or `fix` (i.e. has committed to and holds a fighting corner, verified from `[BC_ACT]` `"corner seat"` / `"corner turn"` intervals plus probe snapshot state).

**Why this denominator instead of "share of holds".** Normalising by holds is immediately gameable: adding in-place holds increases the denominator and can make `corners / holds` look *worse* even when twice as many soldiers are fighting from corners; conversely, suppressing holds inflates `corners / holds` while leaving soldiers standing in the street. Normalising by **living contact soldier-seconds** is invariant to how holds are created or broken.

### Two mandatory paired readouts (reported on the same line)
1. **What they do there (`corner_fire_rate`)**: **corner turns that fired ≥ 1 round per 100 living contact-soldier-minutes** (plus rounds fired and hits dealt from corner turns, computed after fixing the `BTF_t0` clock offset). Prevents gaming `corner_share` by seating soldiers at useless corners that never fire.
2. **Casualty guard (`alive_end`)**: **mean fraction of soldiers alive at fight end** (both sides combined in symmetric `free` fights; attackers and defenders separately in `move` fights). Prevents gaming `corner_share` by moving soldiers to exposed corners that get them killed.

### Expected spread between two runs of one build
- **Recorded baseline floors**: `docs/research/pair_symmetry.md` (113 same-build VR village pairs, 353 broken-ground pairs) establishes that two missions of a pair are essentially independent (correlation `−0.01` to `+0.09`), and gives 95% half-widths at **20 pairs** of `±0.018` for sustained stops (SD `0.041`), `±0.046` for short moves (SD `0.105`), and `±0.14` / `±0.10` for attackers/defenders alive (SD `0.31` / `0.23`).
- **Expected spread on 12 vs 12 Altis (unverified until measured)**: At today's v1.30 Sofia rate (~1–3% of contact time at a corner, ~2.4 turns per fight), a single fight's `corner_share` is small and discrete, so relative spread at 16–20 pairs will likely be **~±0.008–0.015 absolute** (roughly **±25–40% relative** while the baseline sits near 2%, tightening sharply in relative terms once the round lifts `corner_share` toward 10–25%). For `alive_end` at 12 vs 12 (half the men of 24 vs 24), pair SD should scale up by roughly $\sqrt{2}$ relative to 24 vs 24 if per-squad variance dominates, or ~`0.20–0.30` (95% half-width ~`±0.10–0.15` at 16 pairs).
- **Exact floor measurement**: The builder's A/A run (16 mirrored pairs, 32 fights, `--randomize-order`) measures and publishes the empirical pair SD and 95% half-width of `corner_share`, `corner_fire_rate`, and `alive_end` directly on the new Altis scenes, using the paired-difference method from `docs/research/pair_symmetry.md`. No later behaviour branch is claimed as an improvement unless it clears the measured A/A 95% interval (or 3 SE for secondary metrics).

---

## 6. The work as a bounded task

### Smallest first step that can be run
Before scaling to 36 + 32 fights, the builder runs a **smoke check of 2 fights** (1 Sofia `move`, 1 Kavala `free`) + the static replay on those 2 logs, confirming: zero RPT script errors, `simWall ≥ 0.95` at 1× speed, every `[BTP_SNAP]` joins cleanly to `[BC_ACT]` and `[BTF_EVT]`, and the replay classifies ≥ 95% of snapshots without error.

### Files to add (and minimal reader fixes)
Keep **zero edits under `addons/`**. Add:
1. `docs/research/probes/town_corners/README.md` — findings report, handback tables, A/A spread floors, and decision readout.
2. `docs/research/probes/town_corners/live_probe.sqf` — read-only 1 Hz + hold/decision transition logger (`[BTP_META]` including `BTF_t0`, `[BTP_SNAP]`, `[BTP_HOLD]`) loaded by the Altis town scenes.
3. `docs/research/probes/town_corners/replay_eval.sqf` — static Altis replay script running the Section 3 local-spot and 20 m unconsidered-corner geometry audit against logged snapshots and shipped `bcombat_fnc_cover_collect` / `bcombat_fnc_corner_offer`.
4. `docs/research/probes/town_corners/analyze.py` — joins `[BC_ACT]`, `[BTF_TICK]`, `[BTF_EVT]`, `[BTP_SNAP]`, and replay output into the full funnel table, unconsidered-corner breakdown, and standing figure with paired A/A spread.
5. `tools/test_harness/bcombat_test.VR/bench/bench_town_corners.sqf` — the 3-town (`sofia`, `athira`, `kavala`) × 2-regime (`move`, `free`) × mirrored 12 vs 12 Altis benchmark harness script, wired as an opt-in scene (not added to `STANDARD` panel defaults).
6. **Two surgical fixes to existing analysis scripts** (optional if preferred in the same PR, otherwise left to `analyze.py` and flagged):
   - `tools/action_records.py`: accept `"up"` in `RESULTS` and `arrived` counting for `"corner turn"`.
   - `docs/research/probes/routine_use/use.py`: document and guard the `BTF_t0` offset (or have `analyze.py` supersede it for the new round).

*(Disagreement with earlier proposals: `docs/workpad/proposals/real_ground_plan_gemini.md` proposed editing `addons/main/lib/action.sqf`, `owner.sqf`, and `corner.sqf`, adding Malden/Stratis boot probes, and promoting `bench_close_fight` into `STANDARD` while dropping `fights30`. Leave all three out: editing `addons/` breaks "no mod code" and collides with behaviour branches, other maps are scope creep, and promoting `bench_close_fight` contradicts maintainer decision row 18 in `docs/workpad/workplan.md`.)*

### What the builder runs
1. **Smoke run (2 fights + replay)**: 1 Sofia `move` + 1 Kavala `free` at 1× speed with `--action-trace`, followed by `replay_eval.sqf` on those 2 logs (~10 min wall time). Verify zero RPT errors and `simWall ≥ 0.95`.
2. **Main funnel run (36 fights + replay)**: 3 towns × 2 regimes × 2 mirrored sides × 3 repeats at 1× speed with `--action-trace` (~1.8–2.2 server hours across 2 parallel slots, plus ~5 min static Altis replay).
3. **A/A spread run (16 mirrored pairs = 32 fights)**: same `master` build against itself with `--randomize-order` and `--action-trace` (~1.6–2.0 server hours).
4. **Verification**: `python3 tools/run_tests.py self-test` plus one Tier 3 sanity check confirming zero regressions to existing harness scenes (since `addons/` is untouched, HEMTT build/check is unchanged).

### Tables the builder must hand back
1. **Master funnel table (overall + split by town and regime)**: rows for Steps 0 through 11 of Section 2, showing counts, % of Step 0 (living contact soldier-minutes), % of previous step, and top 3 refusal reasons at each step (with `raise_in_cover_free` sub-bars and `corner_hope` split cleanly).
2. **Unconsidered-corner matrix (at hold starts and non-hold contact snapshots)**: rows for distance bands (`≤ 2.2 m`, `2.2–8 m`, `8–15 m`, `15–20 m` from soldier and from `formationPosition`), columns for: (a) already offered by `cover_collect`, (b) missed — enterable house exterior, (c) missed — long wall end (`_endMargin` / single-slot), (d) missed — map building/ruin class, (e) missed — 16-object cap / `in_cover` veto; **each cell split into direct line to perceived threat vs watching corner (screened downrange, ≥ 15 m open street within ±45°)**.
3. **Corner-recogniser geometry sensitivity table**: how many additional local corners pass when individually fixing (i) flat-Z slope rays, (ii) step-only standoff `[0.7..1.1] m`, (iii) `> 0.35 m` plinth `"off terrain"`, (iv) `< 10 m` CQB floor, and (v) the `corner_threats` 30 s age pre-filter.
4. **Standing figure & A/A spread table**: `corner_share`, `corner_fire_rate` (turns firing per 100 contact-soldier-minutes, plus rounds and hits), and `alive_end`, with per-town means, paired A/A difference, empirical pair SD, and 95% half-width at 16 pairs.
5. **Health table**: `[BTF_PERF]` `simWall`, min/median FPS, RPT error/warning count (must be 0), and total server hours spent.

### Budget and stopping criteria
- **Builder time**: **6–10 hours** of engineering/analysis work (2–3 h writing `bench_town_corners.sqf` and `live_probe.sqf`, 2–3 h writing and smoke-testing `replay_eval.sqf`, 1–2 h writing `analyze.py` and verifying zero-error runs, 1–2 h inspecting outliers and writing `README.md`).
- **Machine time**: **~4–4.5 server hours** total (2–2.5 hours wall time on 2 calm server slots, leaving capacity for other work per `.agents/skills/arma-queue/SKILL.md`).
- **What closes the measurement task**: The five handback tables are published with zero RPT errors, `simWall ≥ 0.95` on ≥ 90% of missions, and the top two causes of lost corner time are separated beyond sampling noise (≥ 2 SE). Stop here: do not tune thresholds, do not add more maps, and do not re-run to chase tiny sub-causes.

### What the builder must leave alone
- Every file under `addons/` (no behaviour changes, no new CBA settings, no `[BC_ACT]` format changes).
- `STANDARD` benchmark definitions in `tools/panel.py` and `tools/run_tests.py` (not read in full; keep `bench_town_corners` opt-in by name).
- Existing VR tests and existing Sofia `bench_teamfight_altis.sqf`.
- Any player-led simulation hack in the Altis fights (leave player-led squad testing to the behaviour branch that lifts the bar, using a dedicated VR test + human playtest).

---

## 7. What result sends the round to candidates first, and what result to the watching corner first

Do not decide between candidates and watching corners on `hold`-conditioned percentages alone (the flaw in `docs/workpad/proposals/watching_corner_gemini.md`, which cites Sofia's 56% wall-end figure without accounting for soldiers who never enter a hold or who stand in `"squad stopped"`). Decide on the **unconditional share of living contact time without an active corner** ($U = 1 - \text{corner\_share}$), decomposed into four mutually exclusive pools from the replay matrix:

- **Pool A (Pre-hold & permission loss at an *already-present* corner)**: Soldier is within `2.2 m` of a usable corner (direct or watching), but has no hold (`"stay"` without `_contactLeg`, already-covered at Halt, post-hold idle) or is blocked by `"squad stopped"`, leaderless lock, or `ATTACKFIRE`.
- **Pool B (Watching-corner opportunity at current spot)**: Soldier is in a hold (or would be with in-place holds), has a valid cover end within `2.2 m` opening onto a clear street/alley (`≥ 15 m`, within `±45°` of the perceived threat bearing), and fails **only** because the enemy's perceived point is screened downrange (`corner_hope` / `corner_line_open`).
- **Pool C1 (Unconsidered candidates with a *direct* line)**: Soldier has no cover end within `2.2 m` (mid-wall, inside a house, or open), **and** an unconsidered exterior house corner or long-wall end within `2.2–20 m` (within his leash) passes shipped `bcombat_fnc_corner_offer` with a **direct** line to the perceived enemy.
- **Pool C2 (Unconsidered candidates that are *also* screened downrange)**: Soldier has no cover end within `2.2 m`, and the unconsidered house corners or wall ends within `2.2–20 m` have open street sectors toward the threat bearing **but are themselves screened from the enemy's perceived point** — meaning candidates alone would still yield zero corner turns without a watching corner.
- **Pool D (Geometry & recogniser losses)**: Valid edge exists within `2.2 m` with a direct line, but fails `corner_at_edge` due to flat-Z slope rays, `1.3 m` lean standoff, `> 0.35 m` plinth, `< 10 m` range, or `corner_threats` 30 s pre-filter.

### Decision rule

1. **Go to candidates first** (house exterior corners, wall ends, place worth + exposure scoring, and wider formation-slot radius) if **all three hold**:
   - **Pool C1 > Pool B** by a clear margin (e.g. **C1 ≥ 25%** of non-corner contact time and **C1 ≥ 1.5 × B**), meaning soldiers genuinely lack edges with direct sightlines because `cover_collect` pushed them indoors or mid-wall; **and**
   - **C1 ≥ C2** (most unconsidered exterior corners actually see the perceived enemy without needing a watching corner); **and**
   - At least half of C1 sits within the current `8 m` leash or grows strongly in `8–20 m` without high cross-exposure from other squad-known threats.

2. **Go to the watching corner first** (plus in-place holds / lost-enemy memory / lifting `"squad stopped"` if Pool A is large) if **either holds**:
   - **Pool B ≥ Pool C1** (and **B ≥ 25%** of non-corner contact time): soldiers already sit beside usable cover ends facing threat-bearing streets, and downrange buildings are the dominant stopper; **or**
   - **Pool C2 ≫ Pool C1** (e.g. **≥ 70%** of unconsidered exterior house corners and wall ends are *also* screened downrange): in that world, shipping candidates first moves soldiers to house corners where `corner_hope` still refuses them, producing almost zero gain on `corner_share` until the watching corner exists.

3. **Two outcomes that should precede both**:
   - **If Pool A ≥ 35%** of non-corner contact time (especially `"stay"` without a hold and `"squad stopped"` followers): land **in-place holds and lifting the `"squad stopped"` / leaderless / `ATTACKFIRE` bars first** — it is smaller, unlocks the existing routine immediately, and doubles the sample of active holds before evaluating either larger stream.
   - **If Pool D ≥ 20%** on Kavala (flat-Z cross-slope rays, `> 0.35 m` house plinths, or `1.3 m` lean standoff killing edges that otherwise work): land those **small geometric fixes in `addons/main/lib/corner.sqf` first**, because they are pure defect repairs that raise yield for both direct and watching corners without changing cover selection.

*(Unread files noted for completeness: `addons/main/lib/hop.sqf`, `route.sqf`, `lean.sqf`, `fsm.sqf`, `event_handlers.sqf`, `debug.sqf`, `unit.sqf`, `tools/run_tests.py`, and `tools/teamfight_analysis.py` were not read; no claim above depends on their internals.)*
