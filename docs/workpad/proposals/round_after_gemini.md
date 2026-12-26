# The round after this one: Gemini on what to prepare now

**Unreviewed proposal.** Written by Gemini (neon, xhigh) on 26 December 2026, reading `master` at `0adbd219` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** Cover to cover with no order, posture behind a low top, short rushes and the common part of routines: what each needs from this round, what to extract now and what to put off on purpose.

---

## Summary for the coordinator

Do not build any of the four follow-on items—cover-to-cover advancing, low-cover posture cycling, short rushes, or a shared routine layer—in this round. Keep this round focused on making town squads fight from corners, while settling **four narrow interfaces** so the next round plugs in without tearing up this one:

1. **One dated threat-memory API** with a short-cached squad snapshot and a duty split (short retention on live `MOVE` waypoints, long retention when halted).
2. **One routine-agnostic place-worth query** between cover selection and routines, returning whether a spot can be fought from without exposing corner geometry to `addons/main/lib/cover.sqf` or `addons/main/lib/utility.sqf`.
3. **One in-place hold admission path** in `addons/main/lib/owner.sqf`, plus a routine-stance query in `addons/main/lib/suppression.sqf` (`bcombat_fnc_stance_set`) replacing its hard-coded `"Middle"` override.
4. **One utility scale** shared by blind holds and local repositioning (`addons/main/lib/voluntary.sqf`, `addons/main/lib/position.sqf`, `addons/main/lib/blind_hold.sqf`), plus **one read-only polyline trace** at the end of this round to gate cover-to-cover advancing before anyone writes mover code.

**Three things most likely to go wrong**

1. **Baking corner assumptions into this round's new seams**: hard-coding kneeling, mandatory step seating, corner-only fields in cover selection, or aiming cover moves at a 0.35 m edge would force a rewrite when the low-top routine arrives.
2. **Letting long threat memory or unguarded holds break `MOVE` routes and orders**: over-retaining threats on live waypoints or duplicating player-led and leaderless permission checks will stall future rushes and erode mission tangentiality.
3. **Building cover-to-cover closing or rushes without measuring real town routes first**: straight hops reach only 2–10% of next town cover and 43–50% sits under roofs (`docs/research/probes/real_ground/README.md`). Measuring actual planned routes after exterior house corners land avoids repeating earlier negatives.

---

## 1. The four items of the round after, each in five lines: what it is, what it needs from this round

**Closing with the enemy from cover to cover with no order**
- What it is: a free or halted soldier in `RED` moves from cover to better cover by individual worth comparison, while in `YELLOW` he only betters his place near his formation slot.
- Needs this round's dated threat memory, multi-threat and arc-aware place worth, exterior house-corner and wall-end candidates, and a single utility scale shared with blind holds.
- Needs the routine-agnostic place-worth query so a move is bought only when the destination gives a verified shot or routine that the current place lacks.
- Needs one read-only trace at the end of this round sampling actual `addons/main/lib/route.sqf` polylines on Altis towns and close fights to test whether safe outdoor destinations exist.
- Leave alone now: write no advancing mover, no covering-fire logic, and do not fold in `addons/main/lib/contact.sqf`.

**Posture behind cover with a low top**
- What it is: a stationary-first routine behind 0.4–1.3 m walls, kerbs, hoods, and sills that hides in the highest screened stance, rises to the lowest firing stance, fires, and drops back.
- Needs `bcombat_fnc_stance_set` (`addons/main/lib/suppression.sqf`) to ask the active routine for its wanted stance instead of hard-coding `"Middle"` on `bcombat_fnc_corner_seated`.
- Needs this round's in-place hold admission through `addons/main/lib/owner.sqf` so a soldier already stopped behind low cover gets a hold and routine review.
- Needs the cover-selection place-worth query to stay routine-agnostic so low-top spots can be valued later without changing `addons/main/lib/cover.sqf`.
- Leave alone now: do not globally disable evasive `"stay"` ducking or build a driven posture-transition tool before VR probes measure `setUnitPosWeak` timing and prone standoff.

**Short rushes across open ground**
- What it is: bounded forward dashes on a live `MOVE` waypoint between screened spots—up to 25 m from a squadmate with sight to the spot, 15 m without, shrinking near and never passing the waypoint.
- Needs this round's real-ground spacing measurements, clean order handback on interrupted hops, and short threat-memory retention on active `MOVE` waypoints.
- Needs multi-threat path and spot exposure in `addons/main/lib/utility.sqf`, and unblocked return paths in `addons/main/lib/combat_order.sqf` and `addons/main/lib/stride.sqf`.
- Needs arrival spots to connect to a corner, low top, or direct shot so a soldier does not dash 15 m only to hide blind.
- Leave alone now: do not add sprint hops, vaulting, rush movers, or any squad-level bounding planner.

**The shared part of routines**
- What it is: a common hold-attached runner owning lifecycle, single per-frame loop and silent-handler rescue, per-frame permission checks, fire-hold guard, sight-retest timing, reservations, and overlay/action records.
- Needs this round's corner extensions (watching corner, player-led, leaderless, threat memory) not to add direct reads of `bcombat_corner` outside `addons/main/lib/corner.sqf`.
- Needs `bcombat_corner` to keep hold lifecycle fields distinct from corner geometry and store reserved points as a list rather than fixed `anchor` and `out` keys.
- Needs permission fixes (the full engine-attack command list in `bcombat_fnc_raise_in_cover_free`, player-order release, leaderless lock safety) centralised in one predicate.
- Leave alone now: do not extract a shared `routine.sqf` or plugin registry until `addons/main/lib/corner.sqf` settles and the second routine is written alongside it.

---

## 2. What a second routine would be, which is the best candidate, and what it would share with the corner. What to extract now and what to leave until it exists

First, a code correction on `master` (v1.30): the overlay routine registry (`bcombat_fnc_routine_register`) lives in `addons/main/lib/debug.sqf`, not `addons/main/lib/owner.sqf`. `addons/main/lib/owner.sqf` owns the movement claim (`bcombat_owner`, `bcombat_fnc_owner_may_act`) and hooks the corner directly in `bcombat_fnc_cover_hold_begin` (`bcombat_fnc_corner_consider`) and `bcombat_fnc_owner_release` (`bcombat_fnc_corner_release`).

### Candidate second routines

- **Low top (walls, low fences, sandbags, kerbs, car hoods, window sills) — best candidate.** It addresses the largest open combat loss outside town corners: `docs/workpad/workplan.md` reports 59% of ordinary holds end prone with no line and 200 m ambush kills trail vanilla Arma (1.9 vs 2.7), while `docs/research/probes/real_ground/README.md` records that 38–41% of cover on Altis walled fields and rocky slopes (and 12–17% in towns) can be fired over. Architecturally, it exercises every axis where a second routine differs from a corner: variable hidden and firing stances (`Down`/`Middle`/`Up`), stationary operation with zero horizontal step (working with Driven Movement off, wounded legs, and off-terrain floors/balconies/sills), stance-specific hidden rays, and overlap competition with both corners (at the ends of ~1.1 m walls) and `addons/main/lib/blind_hold.sqf`.
- **Reverse slope / terrain crest — strong third candidate.** It reuses horizontal stepping, so it tests less of the abstraction, and requires extending `bcombat_fnc_step_lane` (`addons/main/lib/step.sqf`) past its current `0.3 * (_len max 1)` slope cap.
- **Window / doorway opening — poor second candidate.** `bcombat_fnc_step_lane` refuses positions more than `0.35 m` off terrain, indoor routing is fragile (`AGENTS.md` section 4 records houses at height 0 giving 0/8 routes; `docs/workpad/workplan.md` records 17–22 s doorway entries), and missions often lock `PATH` on garrisons. Firing over a ~1 m sill comes free from a stationary low-top routine without indoor pathing.
- **Launcher from cover — not a place routine.** `docs/workpad/workplan.md` notes the delay is Arma's target switching, not cover geometry.

### What a second routine shares with `addons/main/lib/corner.sqf`

About two-thirds of `addons/main/lib/corner.sqf` is hold-and-turn machinery rather than corner geometry:
- **Shared:** per-hold lifecycle (`bcombat_fnc_corner_consider`, `end`, `release`, `yield`, `give`), single per-frame loop and silent-handler recovery (`bcombat_fnc_corner_rescue`), per-frame permission check before any action (`judge`), fire-hold guard (`bcombat_corner_hush` via `setWeaponReloadingTime`), threat sourcing and squad-dated sightings (`bcombat_corner_ask_squad`), rotating viewer checks once hidden heights are parameterised, the 50 m sight-retest clock (`AGENTS.md` section 4; `docs/research/sight_retest.md`), the `task_corner` task shell, `RED` attack pulse (`bcombat_corner_pulse`), `isEqualRef` reservation tracking, the `bcombat_blind_offers` integration (`addons/main/lib/blind_hold.sqf`), `addons/main/lib/action.sqf` logging, and `bcombat_fnc_routine_register` (`addons/main/lib/debug.sqf`).
- **Corner-only (~30–35%):** lateral edge scan and bisection, `bcombat_corner_spots`, `bcombat_corner_standoffs`, `bcombat_corner_lean_free`, lean versus `addons/main/lib/step.sqf` stepping, and the `bcombat_allow_driven_movement` gate.

On v1.30 `master`, only six files call into corner hooks outside `addons/main/lib/corner.sqf`: `addons/main/lib/owner.sqf` (`consider`, `release`), `addons/main/lib/unit.sqf` (`release`), `addons/main/lib/task.sqf` (`yield`, `aim`, `seated`), `addons/main/lib/suppression.sqf` (`duck`, `state`, `down`, `seated`), `addons/main/lib/maintenance.sqf` (`seated`, `rescue`), and `addons/main/lib/initiative.sqf` (`down`).

### What to extract now vs leave until a second routine exists

I agree with the workplan's decision row 36—and disagree with `docs/workpad/proposals/routine_architecture_gemini.md`—on **timing**: do **not** create a shared `routine.sqf` or plugin registry in this round. Watching corners, threat memory, player-led holds, and leaderless holds will rewrite large parts of `addons/main/lib/corner.sqf`; extracting first means refactoring twice.

I **disagree** with `docs/workpad/workplan.md` on the eventual split ("each routine implements 'do one turn'"). Giving each routine its own turn loop would duplicate the state machine, fire-hold, suppression abort, sight-retest wait, and permission checks. When the shared runner is extracted alongside the low top, the runner should own the turn loop and states, while each routine provides only geometry recognition, seat/expose/withdraw body transitions, hidden heights, and worth estimates—dispatched by function name rather than stored code values so test overrides keep working.

**Do now (minimal boundary hygiene):**
1. Replace `case ([_unit] call bcombat_fnc_corner_seated): { _st = "Middle"; };` in `bcombat_fnc_stance_set` (`addons/main/lib/suppression.sqf`) with a routine-stance query (`bcombat_fnc_corner_stance`, returning `"Middle"` or `""`).
2. Keep all external calls behind thin query functions; do not add direct `getVariable "bcombat_corner"` reads in other files.
3. Store reserved spots as an array on the offer rather than hard-coding `anchor` and `out` keys.
4. Keep the new cover-selection place-worth query routine-agnostic (see Section 6).

**Leave until the low top is built:** extracting `routine.sqf`, adding a routine plugin registry, multi-routine bidding or seating-cost comparison, mid-hold routine switching, and refactoring existing corner tests.

---

## 3. Cover to cover with no order: the smallest thing this round can measure that would tell whether it can work, given five earlier negatives

### Why a hard measurement gate is mandatory

Five closed prototypes in `docs/research/closed_contact_prototypes.md` already failed under contact:
- `advance_under_contact`: only 19 choices in 10 fights; leader bounds stranded followers.
- `cover_ahead`: 40 m spacing found forward cover in 6/136 tries; at 20 m it lost by 32 points to the `-2/m` closer penalty.
- `covering_fire` and `covering_fire_volume`: 0 bursts in 720 runs (67/91 fire lines struck the shooter's own cover within 3 m); at 170 m enemy suppression averaged 4–10/100 and failed to cut runner hits; 1 in 2,336 rounds passed 0.73 m from a friendly.
- `alarm_strides`: 19/152 stands, followers gained 5–6 m while 3/19 leaders jumped 50 m+ ahead.
- `alarm_renewal`: 9–12% qualified and 88% of walkers stopped short.

Subsequent work added four more constraints:
- `docs/research/follower_bound.md`: broken ground had cover within 40 m in 1/473 quiet holds; Sofia had it in 48/100, but 56% of town follower time was under Arma `ATTACK`, yielding ~1 move per squad per fight.
- `docs/workpad/workplan.md` (citing `docs/plans/cover_to_cover.md`, not read, and `docs/plans/corner_routine.md`, not read): `bcombat_corner_aim` doubled/tripled flank hits (2/3 from other enemies); blind-look traces found direct-view cover within 15 m in only 3–13% of looks; the first `RED` coin trial doubled hits (0.13 to 0.26), arrived in 63% in 7.2 s, and hid 96% of the time (1.2 rounds); the second `RED` coin trial (straight "unseen" legs) was still exposed 10% of the way (0.23 vs 0.15 hits) and barely lifted corner availability (40% vs 32%).
- `docs/research/position_replay.md`: suppressive fire works at 80 m (0.57 suppression, 0.24× hit rate) and fails at 200 m (0.15).
- `docs/research/probes/real_ground/README.md`: in Altis towns, next cover ahead averages 10–13 m, only **2–10% is reachable by straight direct hop**, and **43–50% lies under a roof** (`docs/workpad/workplan.md` notes 17–22 s to enter a house).

### The smallest measurement this round can run

Do **not** write advancing mover code. Instead, run one **read-only dry-run trace** at the end of this round—*after* exterior house corners, multi-threat exposure worth, and watching corners are active—on `bench_close_fight` (`close_free_24v24`, `close_attack_24v24`) and two or three Altis town scenes (an optional baseline pass during real-ground measurement gives the before/after delta cheaply).

At every calm (`bcombat_suppression_level <= 25`), blind-or-idle moment of a free soldier (no live `MOVE` waypoint, including stalled `ATTACK`, not already holding a working shot or active corner), evaluate candidates inside the `YELLOW` (15–20 m slot) and `RED` (25 m trip, 35 m buddy-sight, 20 m blind, 30 m enemy floor) bounds using only perceived knowledge, and record **four numbers**:

1. **Supply of usable outdoor destinations:** fraction of blind/idle moments that have a candidate passing multi-threat and arc safety, **not under a roof** (`bcombat_fnc_route_on_ground` in `addons/main/lib/route.sqf`, reporting outdoor and indoor separately), AND offering a pre-verified direct shot or routine (`watching` or live corner) that his current spot lacks. This directly tests whether exterior house corners fix the second `RED` coin's 32%→40% emptiness.
2. **Actual-route exposure, not straight-line exposure:** `bcombat_fnc_cover_path_term` checks a straight segment, which missed the 10% exposure in the second `RED` coin because town movement bends around buildings. Request the actual polyline via `bcombat_fnc_route_request` (`addons/main/lib/route.sqf`) and sample both perceived-threat sightlines (what runtime AI may use) and—strictly in test instrumentation, never in runtime AI—ground-truth enemy sightlines to measure ambush surprise rate.
3. **Transit feasibility and expected time:** share reachable by straight hop or route hop (`addons/main/lib/hop.sqf`, `addons/main/lib/route.sqf`) versus slow native walks or doorway entries.
4. **Emergent friendly-fire overlap within 100 m:** for exposed legs, share where a squadmate is *already* firing (`bcombat_fire_time <= 3 s`) within 100 m on the seeing threat. This tests whether settled corner fighters naturally create covering fire without recruiting shooters.

**What closes the idea:** If after exterior house corners and watching corners land, fewer than ~15–20% of blind/idle town moments have a safe outdoor routine-improving destination, or more than half of perceived-screened *actual* routes are still exposed on the polyline or require indoor/slow walks, **close `RED` cover-to-cover closing** and keep only short `YELLOW`/local shifts.

**Smallest first playable step next round (if the trace passes):** one paired coin-in-fight trial limited to outdoor, route-screened, routine-verified destinations in `RED`—leaving out indoor moves, sprint hops, and covering-fire discounts.

**Disagreement with `docs/workpad/workplan.md`:** The workplan still states that cover-to-cover with no order takes over Contact Cover (`addons/main/lib/contact.sqf`). Checking `bcombat_fnc_contact_valid` shows it requires `vectorMagnitude velocity _leader >= 0.5` and an unhalted group—the opposite regime. Do not fold `addons/main/lib/contact.sqf` into no-order cover; retire it or leave it separate (agreeing with `docs/workpad/proposals/cover_to_cover_no_order_gemini.md`).

---

## 4. Low cover: what posture and a look over the top need from the body tools that the corner does not

`addons/main/lib/corner.sqf` and `addons/main/lib/step.sqf` assume one fixed stance (`"Middle"`), horizontal displacement via played walk strides, and `1.2 m` forward clearance for a kneeling lean (`bcombat_corner_heights = [0.35, 0.75, 1.1]`, `bcombat_fnc_corner_line_open` reading `"Middle"` from `bcombat_stance_heights`, `bcombat_step_stops`/`bcombat_step_strides` containing only `"Up"` and `"Middle"`, and `bcombat_fnc_stance_set` in `addons/main/lib/suppression.sqf` hard-coding `_st = "Middle"` when `bcombat_fnc_corner_seated`).

A low-top routine differs on four axes:

1. **Vertical stance transitions via native `setUnitPosWeak` instead of `step.sqf`.**
   - *Engine facts recorded in the repository:* `bcombat_stance_heights` (`addons/main/lib/movement.sqf`, VR `B_Soldier_F`/MX) gives `[muzzle, eye]` as `"Down"` `[0.17, 0.38]`, `"Middle"` `[0.82, 1.05]`, `"Up"` `[1.30, 1.53]` (0.1 m muzzle margin). `docs/research/body_floor.md` (Parts A and C) records prone-to-kneel clip metadata at `1.012 s`, prone-to-stand at `1.654 s` (upper bounds; playback can exit earlier), and prone-to-crouch 2 m at `1.738 s` floor / `1.821 s` hop / `2.180 s` Arma. `docs/workpad/workplan.md` (citing `docs/plans/blind_hold_return.md`, not read) reports `setUnitPosWeak` reaching the raised pose in `0.5–0.6 s` median in fights. `docs/research/sight_retest.md` and `AGENTS.md` section 4 record that beyond 50 m Arma retests sight when `seconds + 10 * metres >= 20`; vertical `aimPos` travel counts as `0.45 m` (kneel↔stand, 4.5 s credit), `0.71 m` (prone↔kneel, 7.1 s), and `1.17 m` (prone↔stand, 11.7 s)—more than a lean (`0.25–0.30 m`). `docs/research/holds_and_places.md` notes vehicles expose a prone body beneath undercarriage clearance. `docs/research/step_and_corner.md` records prone crawl (`AmovPpneMrunSlowWrflD...`) at 0.35–0.75 m/s (2.2 s), too slow for combat seating. `docs/workpad/workplan.md` also notes a first-round aim penalty after posture change (`docs/research/skill_hit_curve.md`, not read).
   - *Engine facts unverified (probe in VR before building):* median `setUnitPosWeak` time to first round and back to wholly hidden for `Down→Middle→Down`, `Middle→Up→Middle`, and `Down→Up→Down` behind 0.5–1.3 m walls; 63-cell exposure per band; **whether a driven posture animation (`playMoveNow`) materially beats `setUnitPosWeak`** (under Charter principle 3, do not build a driven posture tool unless a probe proves a real gap); **minimum prone wall standoff and rear leg room (~1.2 m)** so going prone facing a wall neither slides the soldier out of cover nor blocks the rifle; close-muzzle deflection near a crest; and whether `setWeaponReloadingTime` fire-hold (`bcombat_corner_hush`) behaves cleanly during prone↔crouch↔stand transitions (recorded for kneeling steps/leans in `addons/main/lib/corner.sqf`, unverified during vertical transitions).
2. **Stance-aware `stance_set` and hidden-height rays.** `bcombat_fnc_stance_set` (`addons/main/lib/suppression.sqf`) must query the routine's currently wanted stance (`"Down"`, `"Middle"`, `"Up"`, or `""`) rather than forcing `"Middle"`. Hidden-body checks (currently `bcombat_corner_heights = [0.35, 0.75, 1.1]`) must match the hidden stance—for `"Down"`, rays around `[0.20, 0.38]`, where the low ray also rejects car undercarriages. Weak-stance ownership must detect strong mission `setUnitPos` overrides for any stance and withdraw, noting `AGENTS.md` section 4's finding that `setUnitPos` is lost in 17 of 44 locality handovers.
3. **Stationary-first, off-terrain, and free of the Driven Movement gate.** Unlike a corner's tight lean band, a low top works in place (`reach = 0`) whenever current standing ground passes hidden and firing rays—meaning it works with Driven Movement off, with wounded legs (`bcombat_fnc_hop_wounded` in `addons/main/lib/predicates.sqf` blocks hops and steps at leg damage `>= 0.5`), and off terrain (balconies, rooftops, window sills where `bcombat_fnc_step_lane` rejects `> 0.35 m` above terrain). Optional depth adjustment should remain a later step-only add-on (rising to `"Middle"` first if prone, because `addons/main/lib/step.sqf` has no prone strides).
4. **Coexistence with `addons/main/lib/blind_hold.sqf` and evasive `"stay"` ducking.** v1.30 already raises prone holders via `bcombat_fnc_blind_rises` (`addons/main/lib/blind_hold.sqf`) and `bcombat_fnc_opening_to_fire` (`addons/main/lib/task.sqf`). A low-top routine must participate in `bcombat_blind_offers` and supersede `blind_look` where a low top applies so two controllers never fight over `setUnitPosWeak`.

**Disagreements with `docs/workpad/workplan.md`:** First, do not require every routine to seat at an anchor first; low top should be stationary-first. Second, do **not** globally weaken `"stay"` ducking (`bcombat_evasive_cover` in `addons/main/lib/suppression.sqf` and `addons/main/lib/utility.sqf`) before the low-top routine ships: `docs/workpad/workplan.md` notes ducking cut 10-second deaths from 43% to 19%, so replacing it safely requires a routine that drops back down between bursts.

**Smallest first playable step next round:** a stationary-only `Down↔Middle` and `Middle↔Up` routine driven by `setUnitPosWeak` (no depth step, no driven animation, no global `"stay"` change). **Closes if:** VR probes show `setUnitPosWeak` transitions are too slow or too exposed to beat staying knelt, or prone standoff geometry makes `< 1.0 m` cover unusable in real fights.

---

## 5. Short rushes across open ground: what the engine and the body tools allow today

The maintainer chose Option B: on a live `MOVE` waypoint, an individual soldier may dash ahead up to 25 m from a squadmate who has sight to the spot, or 15 m without, shrinking as the squad nears the waypoint and never passing it. Because the charter forbids a squad planner or synthetic waypoints, every rush must remain a single soldier's decision using his perceived squadmates and the group's live waypoint.

### What the engine and current body tools allow

- **Native `doMove`, `moveTo`, and `setDestination` are unsuitable under contact.** `docs/research/movement_execution.md` records 18–22% timeouts and 220 men stalled ≥2.5 s under fire; `docs/research/body_floor.md` (Part D) records `doMove` moving 0/12 under `ATTACK` and `moveTo` moving 3/11 under `ATTACK` and 0/720 on free soldiers without `STOP`; `addons/main/lib/route.sqf` records per-frame `setDestination` failing at ≥60 fps.
- **Long strides (`addons/main/lib/stride.sqf`) do not run under alarm.** `bcombat_fnc_can_stride` rejects `combatBehaviour group _unit == "COMBAT"`, and `alarm_strides` (`docs/research/closed_contact_prototypes.md`) showed disabling `AUTOCOMBAT` unbounds leader travel (3/19 leaders jumped 50 m+ ahead).
- **Direct hops (`addons/main/lib/hop.sqf`) and route hops (`addons/main/lib/route.sqf`) already provide most of the locomotion.**
  - `bcombat_hop_gaits` provides crouched rifle runs at `2.93 m/s` (slide `0.63 m`), upright rifle runs at `3.93 m/s` (slide `0.85 m`), and pistol runs at `3.55`/`3.93 m/s`, steering via `setVectorDir` once per animation step at `170°/s` with zero client stutter (`docs/research/movement_execution.md`).
  - Straight/two-leg corner hops default to `bcombat_hop_max_dist = 12 m`, voluntary positioning hops already pass `40 m` straight (`bcombat_fnc_task_move_to_cover` in `addons/main/lib/task.sqf`), and `bcombat_fnc_route_request` (`addons/main/lib/route.sqf`) plans up to `bcombat_route_max_dist = 60 m` via a short-lived `VirtualMan_F` agent (2–4 frames typical, up to 20 among houses, `AGENTS.md` section 4; shortening capped at `bcombat_route_shorten_checks = 32` / ≤9 ms; 192/192 arrivals in `docs/research/movement_execution.md`).
  - `addons/main/lib/hop.sqf` already supports upright starts (`bcombat_hop_upright_start`), moving takeovers (`bcombat_hop_takeover`), screened final strides (`bcombat_hop_stop_screened`), body-wounded men with sound legs (`bcombat_fnc_hop_wounded`, leg damage `< 0.5`), and silent-handler recovery (`bcombat_fnc_hop_silent`). Running a rush at `bcombat_task_prio_initiative` lets reactive incoming-fire cover preempt it mid-rush automatically.

### What the engine and body tools still block or lack

1. **No sprint (`Meva`) gait in `addons/main/lib/hop.sqf`.** `docs/research/body_floor.md` (Part F) measured upright `Meva` at `5.05 m/s` (slide `1.09 m`) and crouched `Meva` at `4.32 m/s` (slide `1.92 m`, up to `2.854 m`), with second-clip stalls possible when chained explicitly (Part C). Today's upright `Mrun` (`3.93 m/s`) takes roughly 4.5–7.0 s for 15–25 m; upright `Meva` could save ~1–1.5 s, but sustained fatigue and stopping error over 15–25 m are **unverified**.
2. **No firing while rushing.** `docs/research/body_floor.md` (Part H) recorded 0/192 driven runs firing in `Mrun` (`disableWeapons = 1`) and 0/192 autonomous shots in driven `Mtac`.
3. **Terrain-only, outdoor-only, slope-capped, no vaulting.** `bcombat_fnc_route_on_ground` (`addons/main/lib/route.sqf`) and `bcombat_fnc_hop_boxes_clear` (`addons/main/lib/hop.sqf`) refuse off-terrain (`> 0.35 m`), roofs (`Building` overhead), water, `> 0.45 m/m` slopes, and `> 1.2 m` leg elevation change (rejecting 21–23% of hops on Altis slopes, `docs/research/probes/real_ground/README.md`). `docs/research/body_floor.md` (Part F) measured `Aovr` vaulting `0.80 m` in 2.0 s and failing `0.95 m`, with no vault owner or landing check. Long 30+ point town routes blocked in 23/24 runs (`docs/research/movement_execution.md`).
4. **Order ownership and leader rhythm—the main constraint.** Any rush ending in a hold claims `"move"` (`STOP`), blocking `addons/main/lib/combat_order.sqf` and `addons/main/lib/stride.sqf`. `bcombat_fnc_hop_order_replaced` (`addons/main/lib/predicates.sqf`) still ignores `doFollow` inside `3 m` of the destination (`0/49` caught, `docs/workpad/workplan.md`), interruption order handback still has open fixes, and `bcombat_fnc_position_free` currently excludes squads with an active waypoint. Most critically, `docs/workpad/workplan.md` notes from `route_rushes` (not read) that dense ground offered a screened spot ≤15 m ahead in 29% of looks (0.8% on sparse ground), **the leader stood still in 3/4 of follower looks** (61% under `ATTACK` on Altis), and only **1% of those spots had a firing line**.

**Smallest first playable step next round:** upright `Mrun` straight/two-leg hops up to 20–25 m on a live `MOVE` waypoint into outdoor screened spots that satisfy Option B's buddy-LOS bound and have a verified shot or routine (or cover progress when the leader is advancing)—after order-handback fixes land, with no sprint gait, no vaulting, and no indoor rushes. **Closes if:** real-ground spacing counts show too few clear forward lanes, or rushes leave followers stranded ahead of `ATTACK`-held leaders without improving waypoint arrival or casualties.

---

## 6. Interfaces to settle in this round, and decisions to put off on purpose

### Interfaces to settle in this round

1. **Dated threat memory with a short-cached squad snapshot and duty split.**
   - Separate observed ASL position, timestamp, source (`own_sight`, `squad_sight`, `heard_shot`, `incoming_fire`), and age-grown uncertainty from Arma's raw `targetKnowledge` (`docs/research/engine_knowledge.md` records `targetKnowledge` extrapolating 31–45 m with error `0.015`, while `addons/main/lib/blind_hold.sqf` documents `targetsQuery` preserving dead spotters' dates).
   - Cache the squad's threat list briefly per group on the local machine (cleared on locality loss in `addons/main/lib/unit.sqf`) so exposure worth, watching corners, corner viewer checks, and later low-top/cover-to-cover share one query without multiplying `targetsQuery`/`targetKnowledge` work on Altis.
   - Lock the duty-split retention from day one: ~10 s on live `MOVE` waypoints (never stalling `addons/main/lib/combat_order.sqf`, `addons/main/lib/stride.sqf`, or future rushes), and 120–180 s only on halted, waypointless, `HOLD`, `GUARD`, or `SENTRY` duties.
2. **Routine-agnostic place-worth query (the join between cover selection and routines).**
   - Define one read-only contract—e.g. `[unit, spotASL, threats, options]` returning `[capable, kind, worthTerms, peekASL]`—using cheap ray sieves on all candidates and deeper verification on finalists only.
   - Keep `addons/main/lib/cover.sqf` and `addons/main/lib/utility.sqf` completely ignorant of corner internals (`standoffs`, `side`, `lean`), so adding the low top later automatically makes cover selection and local repositioning value low tops too.
   - Keep new house-corner and wall-end candidates at safe staging depth (~1.25 m inside the edge, **not** the refuted `0.35 m` `bcombat_corner_aim` edge—disagreeing with `docs/workpad/workplan.md` where it still favours aiming at the routine anchor), and preserve up to two spots per wall/house into finalists.
3. **One in-place hold admission path, routine-stance hook, and centralised permission gate.**
   - Admit in-place holds ("hold here" for `"stay"` under fire and idle halted soldiers beside cover) through the single `bcombat_owner` `"move"` claim and `bcombat_fnc_cover_hold_begin` (`addons/main/lib/owner.sqf`), including stationary waypointless leaders (currently `bcombat_fnc_task_move_to_cover` in `addons/main/lib/task.sqf` skips creating a hold when `_anchor` is null and `_priorMove` is empty).
   - Replace `bcombat_fnc_stance_set`'s hard-coded `"Middle"` (`addons/main/lib/suppression.sqf`) with a routine-stance query (`bcombat_fnc_corner_stance` now, generalised later).
   - Update `bcombat_fnc_raise_in_cover_free` (`addons/main/lib/predicates.sqf`) to check `bcombat_engine_attack_commands` instead of `["STOP", "ATTACK"]`, and centralise player-led (`CommandChanged` / player-order release) and leaderless (`bcombat_fnc_cover_locked`) routine permissions in one place rather than duplicating them across `addons/main/lib/blind_hold.sqf` and `addons/main/lib/corner.sqf`.
4. **One comparison scale and stable instrumentation.**
   - Bring local repositioning (`bcombat_fnc_position_value` in `addons/main/lib/position.sqf`, currently ~0–43) onto the same utility scale as `bcombat_fnc_initiative_try` (`addons/main/lib/voluntary.sqf`) and `bcombat_fnc_blind_offer` (`addons/main/lib/blind_hold.sqf`, ~0–15), so future `RED` cover-to-cover only adds a leash and advance term.
   - Keep `bcombat_fnc_routine_register` (`addons/main/lib/debug.sqf`) returning `[step, places]` and keep `addons/main/lib/action.sqf` funnel names stable so standing town figures compare cleanly across rounds.

### Decisions to put off on purpose

- **Extracting `routine.sqf`, a routine registry, multi-routine bidding, and mid-hold routine switching** — wait until the low-top routine exists and `addons/main/lib/corner.sqf` stops churning.
- **Global changes to `"stay"` ducking or a driven posture-transition tool** — wait for VR probes and the low-top routine.
- **Sprint (`Meva`) hops, vaulting (`Aovr`), and off-terrain or indoor driven movement** — wait until real-ground measurements and playtests justify the ground-check and safety work.
- **`RED` cover-to-cover advancing movers and `MOVE`-waypoint rush movers** — wait for this round's read-only polyline trace and order-handback repairs.
- **Emergent covering-fire discounts or squadmate-stagger caps** — premature before corners generate sustained town fire, and only effective within ≤100 m (`docs/research/position_replay.md`).
- **Folding `addons/main/lib/contact.sqf` into no-order cover** — keep separate or retire.
- **Permanent CBA settings** — keep all new behaviour behind `bcombat_dev_body` and `bcombat_dev_cover` plus script flags (`AGENTS.md` section 3).
