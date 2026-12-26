# A corner that watches where the enemy would appear: Gemini's design

**Unreviewed proposal.** Written by Gemini (neon, xhigh) on 26 December 2026, reading `master` at `bcd22aca` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** A corner taken toward where an enemy would come into view when his place itself is screened: what the code asks today, what such a corner is toward, its worth and cost, what he does there, how it ends, how a squad spreads over corners with nobody assigning them.

---

## Summary for the coordinator

Extend `addons/main/lib/corner.sqf` with a **watching mode** that takes a corner when no clear line reaches the remembered enemy place, aiming instead at the **threat-side edge of the open sector past the cover** (merging two of the brief's three candidates: the far screen's edge when an enemy sits behind his own cover, and the first depth-opening ray within ±45° of the threat bearing when another building screens him). Do not use `calculatePath` to predict enemy routes.

Unify this with the maintainer's "look for information" into **one behaviour** in `addons/main/lib/corner.sqf`, fed by a dated sighting memory of up to 150 s (not Arma's raw 360 s position alone, which drifts). Keep the cover hold as sole owner, keep `bcombat_corner_aim = false`, and never let a watching corner extend hold deadlines on an active `MOVE` route. Let squadmates fan out across corners without a planner by penalising watch turns whose sector overlaps a nearby squadmate already watching that street.

**Three things most likely to go wrong:**

1. **Dying to unknown flankers while watching empty streets.** Watching turns have a much lower firing rate than fighting turns, while `anchor` and `out` expose a wide arc to unplaced enemies. Mitigate by keeping soldiers deep between slow watch turns, checking known viewers at `out` (not just `anchor`), pricing unwatched flank openness by rays, and preferring lean over step within 50 m.
2. **Slowing advancing squads.** Extending memory to 2–3 minutes can trap soldiers in holds on a route. Mitigate by keeping the 10 s threat-lost clock on active `MOVE` routes, letting `resume`'s blind-time term run unchecked against watching, and capping empty watch looks.
3. **Missing targets during brief peeks.** First-time acquisition of an *unknown* enemy and gaze drift back toward a wall-hidden `targetKnowledge` point are unmeasured. Probe both in VR and dry-run Altis villages before changing mod behaviour.

---

## 1. What the code asks of a corner today, gate by gate

Every check below is traced from `addons/main/lib/corner.sqf` (entered from `bcombat_fnc_cover_hold_begin` in `addons/main/lib/owner.sqf`), `addons/main/lib/blind_hold.sqf`, `addons/main/lib/step.sqf`, `addons/main/lib/geometry.sqf`, `addons/main/lib/predicates.sqf`, and `addons/main/lib/movement.sqf`.

| Stage & function | Gate | About | Screened place fails? |
| --- | --- | --- | --- |
| **A. Search admission**<br>`corner_allowed`, `corner_judge`, `corner_tick_ask` | `bcombat_dev_body`, `bcombat_allow_driven_movement`, `bcombat_corner_routine`; unit alive/local, same hold, before `hold select 4` (cap); `asks < 4` (every 5 s, or 2 s if stopped by `corner_hope`); `!has_task`; `cover_at_hold` (≤ 3 m of `holdAt`); `raise_in_cover_free` (`COMBAT`, `STOP`/`ATTACK`, AI-led, `can_reposition`, `may_open_fire`, locks free, not `squad stopped`); in detail range; after first sweep, `bcombat_fire_time` ≥ 3 s ago. | Soldier, hold & permissions | No |
| **B. Threat & memory**<br>`corner_asks`, `corner_threats`, `corner_age`, `anchor_from_knowledge` | Candidates: 1st placed enemy from `[assignedTarget, getAttackTarget, hold threat, findNearestEnemy]`; with `bcombat_dev_cover`, plus up to 8 from `targetsQuery` (`age < 30 s`) that have `squad_view_age >= 0` (`bcombat_corner_ask_reported = false` bars heard-only). Each must be living non-captive hostile `CAManBase`, not ignored, valid `anchor_from_knowledge` (`age <= 60 s`), `(_knowledge select 1) < 30 s`, range `10 m` to `weapon_max_range`, error `<= max(2, 0.2 * dist)` (unless `"sample"`). | **Enemy** | Fails only if memory > 30 s or heard-only. *Bug noted:* `corner_threats` drops a personal contact aged ≥ 30 s before `corner_age` can apply a fresh squadmate view. |
| **C. Pre-search sieve**<br>`corner_hope` | Casts up to 16 `terrainIntersectASL` + `lineIntersects` rays at kneeling eye height (1.05 m) from `±[0.1, 0.5, 0.9, 1.3, 1.7, 2.1, 2.5, 2.9]` m across the threat line all the way to 1 m short of `_point`. Drops the enemy if none clears. | **Enemy line** | **YES — primary killer.** Rejects nearly all 84% of screened Altis holds as `"no line past the edge"` before geometry is even probed. |
| **D. Local cover scan**<br>`corner_offer`, `corner_find`, `corner_at_edge` | Foot within 0.35 m of terrain (`"off terrain"`). Scans `±2.4 m` (`8 × 0.3 m`) perpendicular to `_fwd` (unit-to-`_point`): `corner_shut` (GEOM/FIRE at 0.35, 1.0 m) for reachability; `corner_covered` (3 FIRE/VIEW rays at 0.35, 0.75, 1.1 m, **length 3 m** only) for `"B"` vs `"O"`. Bisects `"B"`/`"O"` to 2 cm, finds `_face` within 3 m, picks standoff in `[1.3, 1.6, 1.9]` m via `corner_ahead` (`>= 1.2 m` over `0, ±30°, ±60°`), re-bisects edge (`±0.5 m`), sets `_anchor` (`0.35 m` R / `0.30 m` L inside edge), verifies `is_hard_occluded` within 3 m (`"soft cover"`), verifies `>= 0.6 m` reachable covered room inward (`"no room to hide"`). | **Place** (oriented only by bearing `_fwd`) | **No** (bar walls 3–4 m away or edges shifting > 0.5 m at standoff). `corner_covered` uses 3 m rays and already finds the cover end regardless of distant screens. |
| **E. Sightline past edge**<br>`corner_at_edge` lines 281–295 | Tries `_edge + _side * (_past + [0, 0.15, 0.3, 0.45, 0.6])` m (`_past` = 0.30 R / 0.45 L) until `corner_line_open` passes (4 FIRE/VIEW rays, centre & `+0.15 m` eye, heights 0.82 & 1.05 m, all the way to `min(dist - 1, 250)` m toward `_point`). Sets `_outAt`. Also tests `lean` via `corner_line_open` to `_point`. | **Enemy line** | **YES — second killer.** Fails `"no line past the edge"` and never constructs `_outAt` or evaluates `lean`. |
| **F. Step clearance & bounds**<br>`corner_at_edge`, `corner_offer`, `corner_free`, `corner_in_bounds` | `step_lane` from `anchor` to `out + 0.25 m` (water, terrain, ledge, GEOM; no boxes/men). `reach <= 2.2 m`; `anchor` and `out` within 2.9 m of `holdAt`; `corner_free` (no group reservation, no known enemy within 1.5 m at error ≤ 2 m, no living non-enemy within 1.5 m); `can_move_to_cover` at both points. | **Place** (plus proximity) | No |
| **G. Bid, turn & termination**<br>`corner_bid`, `corner_turn_barred`, `corner_choice`, `corner_tick_fix` | Re-checks `corner_covered` at `anchor`, `corner_opens` (no other known enemy sees `anchor` who couldn't see current spot), `getSuppression <= 0.25`, `corner_line_open` from `out` to `_point`, `is_lof_clear` to `_point`, ≥ 3 s left in hold. Prices turn with `15 * _share` (`0.93–0.99`, assuming enemy is at `_point`); ends routine after `dry >= 3` empty turns. | Mix: place (`covered`, `opens`), permissions, and **enemy line** (`corner_line_open`, `choice` share, `dry`) | **YES — third killer.** `corner_turn_barred` rejects `"no line"`, and `corner_choice`/`dry` assume an enemy is waiting at `_point`. |

**Key takeaway:** The place-recognition half (`corner_find` + first half of `corner_at_edge`) already separates *place* from *enemy line* almost cleanly. A screened cover end passes Stage D and fails only at **three enemy-line gates** (`corner_hope`, `corner_at_edge`'s `corner_line_open`, and `corner_turn_barred`'s `corner_line_open`) plus the 30 s memory limit in `corner_threats`.

---

## 2. What a watching corner is toward

To evaluate a screened place, first construct `out` from the place alone: when `corner_line_open` to `_point` fails in `bcombat_fnc_corner_at_edge`, place `_outAt` at `_edge + _side * _past` (`0.30 m` R, `0.45 m` L; if still within `corner_covered` at 3 m due to a slanted face, step `+0.15 m` up to `+0.30 m`), then verify `step_lane`, `corner_free`, and `corner_in_bounds` as today. Now ask what `_outAt` looks toward.

### Candidate A: The far screen on the line to the remembered place and its edges

- **Computation from perceived knowledge:** Cast 1 kneeling-eye FIRE/VIEW ray from `_outAt` toward `_point`, hitting the blocking surface at `H` (distance `d_screen`).
  - *Sub-case A1 (enemy's own cover):* If `H distance2D _point <= 8 m` (or `d_screen >= 0.75 * dist`), `H` is the wall/rock the enemy ducked behind. Probe ±1.5 m and ±3 m laterally across `H` to confirm free space beside it; watch `H` (or its nearer edge).
  - *Sub-case A2 (intermediate building/wall):* Sweep rays outward in angle from `_fwd` (`±6°, ±12°, ±20°, ±30°, ±45°`, biased to `_side`) to find the first ray that jumps cleanly past `d_screen` (e.g., clears to `>= max(15, d_screen + 8)` m), and watch just past that far edge.
- **Ray cost:** 1 ray to locate `H`; 2–4 rays in Sub-case A1 (**3–5 rays**); 7–10 rays + 1 muzzle check in Sub-case A2 (**9–12 rays**).
- **What a player would say:** In A1, spot-on ("holding the wall that guy just ducked behind"). In A2, natural when the far house ends within ~35–40° ("holding the street corner across from him"). **Fails badly** when a wide compound wall sits 10 m ahead with no edge in view: staring at `H` itself looks foolish, so A2 must reject whenever no clear edge appears. It also fails on sloped Altis streets if rays are cast horizontally (hitting uphill roads or sailing over downhill roofs).

### Candidate B: The open sector from the place past the edge, in the bearing of the threat

- **Computation from perceived knowledge:** Needs only the bearing `_fwd` and rough distance `R` of the remembered threat (works for stale sightings, squad reports, and heard-shot/fire bearings alike). From `_outAt`, cast a bounded fan across `[-18°, -8°, 0°, +8°, +18°, +30°, +45°]` relative to `_fwd` (where `+` is `_side`, the open side of the cover). To handle Altis slopes, aim each ray at terrain-following eye height (`getTerrainHeightASL + 1.05` m at probe distances, e.g. 15 m and `min(R, 90)` m, or bisected on a hit) and reject endpoints on water (`surfaceIsWater`) or steep cliffs (`surfaceNormal select 2 < 0.7`). Measure clear depth `D(θ)` along each ray, verify that `_anchor` is still blocked on that bearing (so stepping out buys real sight gain, `D_out - D_anchor >= 10 m`), and select the **threat-side leading edge** of the open sector (smallest `|θ|` with `D(θ) >= 15 m`, or `>= 12 m` if `R < 25 m`), nudged ~3° inside the open lane so the muzzle clears both walls.
- **Ray cost:** 7 fan bearings × 1–2 rays + 1–2 muzzle/anchor-gain checks = **10–16 rays** (~0.2–0.4 ms). A cheap pre-sieve (`corner_watch_hope`) testing `±[0.5, 1.3, 2.1, 2.9]` m at `0°` and `+25°` to 12 m costs 8–12 `lineIntersects` calls (~0.06 ms) and replaces `corner_hope` when no direct corner exists.
- **What a player would say:** Natural in towns ("watching down the street toward the fighting"). **Failure mode:** if unweighted by angle, a soldier may ignore a close house North and stare 45° East down a long empty road merely because it is deeper. Constraining the fan to `±45°`, scoring smaller `|θ|` higher than depth past 40 m, and aiming at the *threat-side edge* of the open sector (where an enemy emerging from behind the screen appears first) avoids this.

### Candidate C: The ground an enemy must cross to reach the soldier or his squad

- **Computation from perceived knowledge:** Arma 3 has no navmesh API (`AGENTS.md` §4). Approximating enemy approach paths from `_point` to `getPos _unit` requires either (i) calling `calculatePath` via a planning agent (`addons/main/lib/route.sqf` — not read; `docs/plans/route_answers.md` not read, summary in `AGENTS.md` §4: 2–20 frames async, fires twice, returns only the first segment of a long path, planning helper visible to Game Logic triggers and Zeus Auto Add Objects per `docs/decision_roadmap.md`), then raycasting from `_outAt` to the returned waypoints, or (ii) building a 2D visibility/reachability grid in SQF around the soldier.
- **Ray cost:** Async 2–20 frames + 20–50 visibility rays for `calculatePath`, or 50–100+ main-thread rays for an SQF grid.
- **What a player would say:** Good in a single-corridor street; poor and brittle in real towns where multiple alleys exist, where the enemy is holding rather than rushing straight at `_unit`, or where Arma's pathfinder detours around a wall/house (or around side-memory exposure, `docs/research/used_ground.md`). Calling a global pathfinder from an unseen backyard behind three houses also pushes against the charter's "knowing only what this soldier knows" test.

### Recommendation: Unify Candidate A and Candidate B, reject Candidate C

Notice that **the first angular jump past an intermediate screen (A2) and the threat-side leading edge of the open sector (B) are the same ray.** Compute it in one synchronous 10–16 ray pass:

1. Cast 1 eye ray from `_outAt` to `_point`. Clear -> **direct fighting corner** (unchanged).
2. Blocked at `H` within 8 m of `_point` (or `>= 75%` of range) -> **close-screen watch** (A1): verify free ground beside `H` and watch `H`/its edge.
3. Blocked nearer -> **sector-edge watch** (A2 + B): run the 7-bearing terrain-following fan within `±45°` of `_fwd`, take the smallest-`|θ|` ray reaching `>= 15 m` (or `>= 12 m` when `R < 25 m`) of walkable non-water ground with `>= 10 m` sight gain over `_anchor`, verify muzzle clearance and `lean` clearance along that ray, and set `_watchPos` at `min(D - 2, max(15, d_screen + 4))` m along it.
4. No ray clears -> **no watching corner** (`"sector too shallow"`). Never watch a blank wall.

---

## 3. What it is worth in the mod's common comparison

Current scores in `addons/main/lib/voluntary.sqf`, `addons/main/lib/blind_hold.sqf`, `addons/main/lib/corner.sqf`, and `addons/main/lib/utility.sqf`:

- `continue` (blind): `0 - 0.4 * _seconds` (`voluntary.sqf`, `blind_hold.sqf`).
- `recover`: `_level * (0.4 - 0.2 * _bold)` (zeroed once `blind_may_leave` is true, `blind_hold.sqf` line 238).
- `stay` (blind, when nothing else is offered): `8 * (1 - _contact / 30) - 0.4 * _seconds` (`+3` if a look is merely resting).
- `resume` (when `blind_may_leave` is true; absent for halted squads): `4 + clamp(_gap, 0, 7) + (0.3 * min(_seconds, 12) if nothing offered now)`.
- `corner` (direct fighting turn, `corner_choice`): `wait = 2 + _recover`; `lean/step = 15 * _share * (1 - 0.25 * _age / 30) - 3 - 0.2 * _cells * (1 + _wait / 3) - 2 * _dry + _recover * 0.55`. At `_level = 0`, `_dry = 0`, fresh: **~9.95** (lean R) / **~9.85** (step R), falling to **~6.5** at 30 s.

### Scoring a watching corner on the same scale

A watching corner should sit **below** a direct fighting corner (~10) and **above** passive waiting (`wait = 2`, `stay` decaying) and stationary `resume (4)` while contact is fresh, yet **lose quickly to `resume`** as soon as the squad moves or looks come up empty:

`watch_score = 11.5 * _sourceWeight * _freshness * _sectorQuality - 3 - 0.2 * _cells * (1 + _wait / 3) - 2 * _dry - _exposureCost - _overlapCost + _recover * (1 - _outShare)`

- `_sourceWeight`: `1.0` for close-screen watch (enemy's own cover, squad-seen) or stale direct corner; `0.85` for street/sector edge (squad-seen); `0.65` for heard-shot / fire-bearing memory.
- `_freshness`: `1 / (1 + _age / 45)` for `_age <= 150 s`, else `0` (smooth decay: 1.0 at 0 s, 0.75 at 15 s, 0.50 at 45 s, 0.31 at 100 s).
- `_sectorQuality`: `clamp((D - 12) / 28, 0, 1) * clamp(1 - abs(_theta) / 55, 0.25, 1)` (1.0 for straight 40 m+ street; ~0.2 for an oblique 18 m alley).
- `_exposureCost`: `0` to `3.5` from unwatched flank openness at `out` (Section 5).
- `_overlapCost`: `0` normally, `3.5–5.0` if a nearby squadmate is already watching the same sector (Section 7).

**Boundary reversals (per `docs/decision_roadmap.md` §1):**
- Fresh street edge (`_age = 5 s`, `theta = 10°`, `D = 45 m`, lean R `5 cells`, low flank exposure `0.5`, unsuppressed): `11.5 * 0.85 * 0.90 * 0.82 - 3 - 1.0 - 0.5` ≈ **+2.7** — wait, let's check the gross constant! Against `resume = 4`, a fresh street edge needs net **~6.5–7.5** to win briefly when stationary, so set the base gain to **14.0** (giving **~6.8** for a fresh clean lean R on a street edge, **~7.9** on the enemy's own cover, **~5.8** for a step R, still cleanly below a direct fighting corner's **9.95**!). Check the reversals at base `14.0`:
  - Stationary leader on a route (`resume = 4`), fresh street edge, clean lean: **6.8 > 4** (wins 1st look). Leader moves 3.5 m away (`resume = 7.5`): **6.8 < 7.5** (`resume` wins — he follows his squad!).
  - After 1 empty look (`-2`): **4.8**, and crucially **do NOT let a watching corner suppress `blind_hold.sqf` line 243's `+0.3 * min(_seconds, 12)` term on `resume`**! After 8 s without a view on a route, `resume` reaches `6.4` and pulls him back to his duty; at a halt (no `resume`), **4.8 > wait (2)** lets him take a second look.
  - Suppression rises to 15 (`_bold = 0.5`, `_recover = 4.5`): `wait` rises to `6.5`, watch lean rises only `+2.5` (to `9.3` -> `6.8`? No, `+2.5` puts watch at `9.3` vs `wait 6.5` if `_outShare = 0.45`; for a watch turn use `_outShare = 0.75` so recovery pays less while out: watch becomes `6.8 + 1.1 = 7.9`, and by suppression 20 `wait = 8.0` beats watching!).
  - Same corner with a squadmate already watching that street (`-4.5`): **2.3** -> loses to `resume` and barely beats `wait`, or loses to an unwatched alternate edge.

### What makes a watching corner worth nothing (hard 0 / refused)

1. **No perceived memory of an enemy** (no known/remembered hostile within 150 s, or enemy within 10 m, or flags dropped).
2. **Shallow sector or no sight gain:** clear depth `< 15 m` (`< 12 m` if threat `< 25 m`), or `D_out - D_anchor < 10 m`, or watched ground is water/cliff.
3. **Same sector already watched by a squadmate** (within ~15 m and `±20°`, or same watch point within 12 m), unless he is in a *direct* fighting corner.
4. **Permissions, pressure, or known flanking threat:** `may_open_fire` false (hold-fire `GREEN`/`BLUE` stays hard), `getSuppression > 0.25`, `corner_opens` at `anchor`, or a different known enemy flanking `out` (Section 5).

---

## 4. What he does there — and unifying it with the look for information

### Seated, hidden, and resting between looks

Keep `addons/main/lib/corner.sqf`'s proven rule from `docs/plans/corner_routine.md`: **do not sit idle 0.30 m inside an exposed edge.** In `"watch"`, the soldier stays at his deeper hold position until a look wins the comparison. Between two **watching** turns (where rest is longer than a fighting turn), if `anchor` has high flank openness (Section 5), step back to the deeper hold spot rather than sitting in `"hold"` 0.30 m inside the edge for 8–12 s; sit in `"hold"` between turns only when the corner has a deep side wall screening the flank (which `docs/research/holds_and_places.md` found at 57% of measurable Altis corners) or during active fighting turns.

While hidden and during steps, keep `bcombat_fnc_corner_kneel`, `bcombat_fnc_corner_guard` (5 Hz check releasing fire whenever any known enemy/vehicle sees him), and `bcombat_fnc_corner_keep` (RED `ATTACK` pulse).

### Coming out: lean vs step, facing, duration, and cadence

- **Lean vs step:** Within 50 m (most urban street corners), Arma tests sight immediately (`docs/research/sight_retest.md`); **prefer kneeling lean** whenever `corner_ahead >= 1.2 m` and the leaned eye clears `_watchPos` (half the cells shown and half the hits taken in `docs/research/step_and_corner.md`, 0.75 s out, 0.8 s back). Beyond 50 m, a lean moves `aimPos` only 0.25–0.30 m (2.5–3 s credit on the 20 s sight-retest clock), whereas a step from deeper cover (`1.0–1.5 m` + `0.7 m` step out) nearly or fully resets the 20 s clock at once. For a watch turn beyond 50 m targeting a remembered enemy (`Case A` or stale direct corner), price `_wait` with `bcombat_fnc_corner_due` just as today — naturally favouring a step or waiting until the retest is due.
- **Facing down the watched sector:** `bcombat_fnc_step_start` already turns the soldier via `setVectorDir` to `_offer get "facing"` (now set to `_anchor getDir _watchPos`). Because Arma may pull his head back toward a wall-hidden `targetKnowledge` point once the step ends, issue `doWatch (ASLToAGL _watchPos)` ONLY while `isNull assignedTarget _unit` (remembering that position-form `doWatch` clears `assignedTarget`, `task.sqf` line 1170) and release it immediately via `bcombat_fnc_watch_release` (`addons/main/lib/unit.sqf`) in `corner_back`, `corner_break`, and `corner_end`. Verify necessity in Probe 2 (Section 8).
- **How long out:** Shorter than a fighting turn, because an empty street is all risk: **2.0–2.5 s** when watch depth `< 50 m` (subject to Probe 1 on unknown-enemy acquisition time!), **2.5–3.5 s** beyond 50 m (never the 12 s of `bcombat_blind_look_seconds`, which exposes him too long at an open corner). Cut short immediately on hit, `getSuppression > 0.5`, incoming fire (`corner_duck`), friend in LOF, or any lock/order (`corner_judge`).
- **How often:** Rest **4–8 s** (bold to cautious, jittered `0.7–1.3×`), multiplying by `(1 + dry)` on each empty look (~5 s, ~10 s, ~15 s). Cap at **2 empty looks** on a `MOVE` route and **3 empty looks** at a halt/waypointless hold (then sleep until new contact/gunfire or end). Also suppress a look if a nearby squadmate just looked down the same sector within 6–8 s.

### What makes him fire

Nothing scripted fires or aims for him. In `"fire"`, `bcombat_fnc_corner_hush` is `false`, leaving Arma's native spotting and weapon control free. If an enemy is in or walks into the watched sector, Arma acquires and fires. On the first shot (`Fired` EH, `rounds >= 1`) or a fresh personal sighting (`targetKnowledge select 2 >= outAt` with clear visibility), **the turn promotes seamlessly to a direct fighting turn**: window expands to `bcombat_corner_window = 5 s` / `bcombat_corner_burst = 4`, `dry` resets to `0`, `"for"` binds to the spotted enemy, and his new sighting is shared automatically by Arma to his squad within 0.1 s (`docs/research/holds_and_places.md`). Do not trigger blind suppressive bursts on a pure watch turn.

### Joining with "the look for information" as one behaviour

The maintainer's "look for information" (`docs/workpad/workplan.md`) and a watching corner share the **exact same epistemic state**: the soldier has a dated memory (up to 150 s) of where enemies may be, has no confirmed target in his line right now, and steps/leans out briefly to check and refresh squad information.

Implement them as **one routine (`addons/main/lib/corner.sqf`) with two modes on the same offer record**:
- `"direct"`: line to `_point` is open AND sighting is fresh (`<= 30 s`). Uses current fighting score (`15 * _share`), 1.5–5 s rest, 3.5–5 s window.
- `"watch"`: EITHER line to `_point` is open with a **stale** memory (`30–150 s`, i.e., the pure information look), OR line to `_point` is **screened** and `out` opens onto the close-screen edge or street sector (`0–150 s`). Uses the watching score above, 4–8 s rest, 2.0–3.5 s window, strict flank-exposure pricing, and instant promotion to `"direct"` on sight/fire.

When a low-top routine is later added behind a low wall, it plugs into the same dated memory and comparison rather than inventing a separate "look for information" controller.

---

## 5. What it costs: exposure to known and unknown enemies

In `docs/plans/corner_routine.md` ("Why the aimed run lost"), soldiers sent to wait at `anchor` (`0.30–0.35 m` inside an edge) saw living enemies with a line to them jump from **0.32 to 0.82** and hits in 8 s triple (**0.058 → 0.181**). Two thirds of the extra hits (`+0.079` of `+0.123`, 63 vs 25) fell on soldiers **well hidden from the chosen enemy and hit by another**; of those 63, the squad had demonstrably met the shooter beforehand in only 21 (a lower bound). Conversely, in `docs/plans/corner_known_enemies.md`, soldiers who stayed deep and stepped up *only for active fighting turns* took no extra hits even when a further known enemy saw `out` (0.52 → 0.42), because they dealt heavy fire during the brief exposure (0.29 → 0.77).

A **watching** corner does *not* enjoy that lethal trade-off: most watch turns will find nobody, so every second exposed at `anchor` or `out` is paid in full against unknown shooters down the street or across the open flank.

### Controlling both halves of the cost (perceived knowledge + local geometry only)

1. **Known enemies at `anchor` AND `out`:**
   - Keep `bcombat_fnc_corner_opens` at `anchor`, and widen `bcombat_fnc_corner_viewers`'s target window from 30 s (`bcombat_initiative_memory_seconds`) to `120 s` (matching the longer watch memory) so an enemy seen across the street 45 s ago is not forgotten by the safety check.
   - **New gate for watching corners:** run `bcombat_fnc_corner_viewers` at **`out`** as well. For a direct fighting turn, the earlier coin justified ignoring another viewer at `out`; for a low-payoff *watching* turn, any known enemy or vehicle outside the watched `±30°` cone who has a line to `out` must **veto** the watch turn (`"flank viewer at out"`).
   - Keep `bcombat_fnc_corner_guard` at 5 Hz across all states so any known viewer releases his weapon within 0.2 s.
2. **Unknown enemies — geometric exposure arc (zero omniscience):**
   - When a corner offer is built (cached once per corner, **10–11 rays total**), measure how open `anchor` and `out` are to directions the soldier is NOT watching:
     - **At `anchor`** (chest height 0.75 m, 25 m rays): cast 5 rays toward the open side and flanks (`+30°, +60°, +90°, +135°, -90°` relative to `_fwd`, `+` = open side `_side`). Compute `anchorOpen` = share of rays that travel clear `>= 15 m`.
       - A 90° building corner with nearby buildings across the street has low `anchorOpen`; an isolated boulder or thin wall in open ground has `anchorOpen` near 1.0.
       - If `anchorOpen > 0.4`, **do not rest at `anchor` between watch turns** — return to the deeper cover spot (`"watch"` state) after each watch turn, paying ~1.4 s of covered movement behind the wall to eliminate 8–12 s of naked-edge waiting!
     - **At `out`** (chest height 0.75 m, 40 m rays): cast 5 rays **outside the watched `±30°` cone** (`+45°, +75°, +110°, -45°, -90°` relative to `watchBearing`). Compute `outFlankOpen` = count of rays clear `>= 20 m`.
       - Subtract `0.7 * outFlankOpen` (up to **-3.5 points**) from the watch turn's score. Stepping out into a four-way crossroads or open field (`outFlankOpen >= 4`) pays `-2.8` to `-3.5`, causing `wait` or a better-screened corner to win; leaning past a building wall down a walled street (`outFlankOpen <= 1`) pays almost nothing!
3. **Never re-enable `bcombat_corner_aim` for watching corners.** Cover selection's own exposure term (the work plan's cover-worth step) must price multi-angle safety before cover runs ever prefer corners.

---

## 6. How it ends — and keeping the squad's task served

Every exit runs through the existing hold and corner owners (`addons/main/lib/owner.sqf`, `addons/main/lib/task.sqf`, `addons/main/lib/corner.sqf`):

| Event | Mechanism | Result |
| --- | --- | --- |
| **Enemy appears** | Native spotting while out (`Fired` EH or personal sight `>= outAt` + visible). | Promotes offer from `"watch"` to `"direct"` in place; extends turn to normal 5 s / 4-round burst; resets `dry = 0`; squad gets spot within 0.1 s. |
| **Squad moves on (halt)** | `group_halt_state` advances `_epoch` -> `cover_exit_reason` returns `"squad moving"` -> `task_rejoin` releases `"move"` -> `owner_release` calls `corner_release`. | Routine ends immediately (or on turn end within ~1–2 s); soldier follows squad. |
| **Squad moves on (`MOVE` route)** | Leader gains 5 m quiet / 10 m under fire (`cover_exit_reason`: `"leader moved off"` / `"covered"`), or leader's own `"order resumed"` after quiet window, or `maxHold` (30 s / 15 s), or `resume` beats watch in `blind_offer`. | **Hard rule:** watching corners NEVER lengthen `maxHold`, NEVER suppress `"order resumed"`, and NEVER extend `bcombat_cover_threat_lost_age` (10 s) on an active `MOVE` waypoint. `task_self_clear` invokes `task_rejoin` the moment a 2.5 s watch turn finishes. |
| **Mission / player / Zeus order or lock** | `corner_judge` runs every frame (`step_locked`, `step_sent`, `can_move_to_cover` at 5 Hz, stance, `may_open_fire`, `TARGET`/`COVER`/`ANIM` locks); `owner_on_command_changed` drops claim on external command. | Immediate yield; `watch_release` clears any `doWatch`; `corner_unkneel` restores weak stance; mission locks untouched. |
| **Memory goes stale** | Dated memory exceeds 150 s, or `targetKnowledge` loses both flags, or `dry` hits cap (2 on route, 3 at halt/waypointless). | Watch bid drops to 0; routine sleeps until fresh contact/gunfire or ends (`"memory stale"` / `"nobody found"`). |

**Crucial interaction with `addons/main/lib/halt.sqf`:** `bcombat_halt_threat_memory` is currently `60 s` (`halt.sqf` line 40; `cover_exit_reason` line 1392). While a squad is **halted** (`haltEpoch >= 0`, `maxHold = 300 s` member / `120 s` leader), extending threat retention to `150 s` ONLY for halted / waypointless / `HOLD`–`GUARD`–`SENTRY` holds lets watching corners stay active for 2–3 minutes when the squad's duty *is* holding ground, without ever stalling a squad on a `MOVE` waypoint!

---

## 7. How several men of one squad end at different corners watching different ways

Strictly inside the charter — no squad planner, no allocator, no synthetic waypoints:

1. **Spatial separation + existing reservations:** Soldiers arrive at different walls and buildings across the squad's 15–40 m footprint. `bcombat_fnc_corner_reserve` already reserves both `anchor` and `out` in `bcombat_cover_blacklist` (`~1.73 m` radius), and `bcombat_fnc_corner_free` refuses any occupied/reserved spot. Behind a single house or wall, `corner_find` evaluates **both** Left and Right ends: once Soldier A claims the Right end, Soldier B finds it `"taken"` and naturally takes the Left end.
2. **Local geometry + per-soldier threat order:** Each soldier evaluates `corner_asks` from his own position and faces different local walls, so his open-sector fan finds the streets accessible from *his* side of the block.
3. **Individual visual awareness of squadmates' watched sectors (the missing piece):** A real infantryman sees which street his buddy 10 m away is already covering and watches the next threat axis instead.
   - Store `[outASL, watchBearing, watchPosASL, seatAt]` on each seated watching soldier's `bcombat_corner` record (readable locally; no messages, no coordinator).
   - When Soldier B scores a candidate watching corner (testing *both* ends returned by `corner_find`, and if the best fan ray is heavily overlapped, also evaluating the second distinct open ray in his fan!), he checks every other living local squadmate `M` within `30 m` who is either (a) watching a corner with an earlier `seatAt` (or currently out), or (b) actively engaging/holding a working view (`time - bcombat_fire_time < 5`).
   - **Overlap test:** `abs(angleDiff(watchBearing, dirM)) <= 25°` AND perpendicular distance between the two sightlines `<= 10 m`, OR `watchPos distance2D watchPosM <= 12 m`.
   - Apply `-4.5` points to a **watching** candidate for each overlapping squadmate (never to a direct fighting corner — doubling up fire on a live enemy is good).
   - **No race or flip-flop:** `bcombat_corner_frame` already limits corner evaluation to **one soldier per frame** (`corner.sqf` line 1068), and ordering overlap checks by earlier `seatAt` ensures Soldier A holds the primary street while Soldier B (evaluated a frame later or slower by `initiative_disposition`) picks the opposite end or secondary alley, and Soldier C stays in reserve rather than crowding the same angle.
4. **Honest limit:** Watching corners alone only act on soldiers who already hold within 2.2 m of a cover end (~56% of Altis holds, up from 11% today — roughly a 4×–5× gain!). Reaching *"most soldiers of a squad in a town"* still depends on two later pieces: cover selection valuing safe corners (37% of Altis holds currently stop mid-wall because `cover_eval_outdoor` in `addons/main/lib/cover.sqf` line 665 keeps wall spots 1.5 m from ends without valuing ends) and halted/free-group positioning bringing idle soldiers into holds near corners.

---

## 8. Engine facts this rests on — recorded vs needing a probe

### Recorded in the repository (Arma 3 2.22.154089 Linux dedicated server)

- **Sight retest beyond 50 m** (`docs/research/sight_retest.md`, `AGENTS.md` §4): `seconds + 10 * (observerMove + targetMove) >= 20`; instant within 50 m; enemy firing or walking 2 m seen at once; lean moves `aimPos` `0.25–0.30 m` (2.5–3 s credit); no scripted command forces a retest; reported enemy first tested in 2–4 s. *Limits:* flat VR, daylight, one enemy, no HC.
- **Squad knowledge sharing and 360 s forgetting** (`docs/research/holds_and_places.md`, `docs/research/engine_knowledge.md`, `docs/plans/blind_hold_return.md`): spotter's target reaches squadmates' `targets [true, 0]` in 0.1 s (0.1 m error, independent of distance/radios), flags follow in 1.6–5 s, never gives a sight time; other squads get nothing; heard shot within ~50 m sets sight time (37–58 m error for other squads); moving target's reported position **extrapolates in a straight line after turning behind a wall** (31–45 m error while error field stays ~0.015); flags and `knowsAbout` drop together 360 s after last sight renewal (~110 s for scripted `reveal`); `targetsQuery` retains dead squadmates' dates; non-owner `targetKnowledge` differs (must read where `local _unit`).
- **Side route-avoidance memory** (`docs/research/used_ground.md`, `AGENTS.md` §4): alive-deleted known enemies persist ≥ 30 min up to 600 m; released only when a living soldier who knows them learns they died or became captive. Any watching-corner benchmark must use fresh missions or proper kill/captive resets.
- **Driven step, lean, fire hold, RED pulse, `doWatch`** (`docs/research/step_and_corner.md`, `docs/plans/corner_routine.md`, `addons/main/lib/task.sqf`, `addons/main/lib/unit.sqf`, `AGENTS.md` §4): step arrives within 0.05 m median in 1.1–1.4 s with per-frame `setDestination` (`LEADER DIRECT`, no replan) cleared to `DoNotPlan`; lean needs ≥ 1.2 m ahead and drifts 0.17–0.27 m; `setWeaponReloadingTime` leaks ~1/30 in full view; `attack_pulse` holds RED 64/64; position-form `doWatch` clears `assignedTarget` and sticks across locality round-trips unless cleared by `watch_release`.
- **Altis cover ends & normals** (`docs/research/holds_and_places.md`): 56% of kneeling holds have a cover end within 2.5 m (11% clear to threat, 41% screened); 84% of edges have a second face (57% ≥ 1.5 m deep); normals accurate on houses/walls, noisy on fences/bushes.

### Engine facts that NEED A PROBE before building

1. **First acquisition of an *unknown* enemy during a 2–3.5 s corner peek:** `sight_retest.md` tested re-acquiring a *known* enemy; `engine_knowledge.md` saw 2.8–3.8 s for initial detection of a stationary enemy at 34 m. Probe a kneeling soldier leaning/stepping out onto a street with an *unknown* enemy (still, walking, firing) at 30, 60, and 100 m. This sets the minimum useful watch window.
2. **Gaze stability (`setVectorDir` alone vs `doWatch _watchPos`):** When the soldier knows an enemy sits behind a house at `0°` and steps out facing `+30°` down a street, probe whether Arma snaps his head/rifle back toward `0°` without `doWatch`, and whether `doWatch _watchPos` speeds or slows spotting/firing on a second enemy in the `+30°` street.
3. **Unseen death retention in `targetKnowledge`:** Probe whether `targetKnowledge` flags drop or stay `knowsAbout = 4` for 360 s when a known enemy dies unseen behind a house (decides whether `alive _enemy` on a 150 s memory is leaking ground truth or matching engine state).
4. **Sloped Altis streets, curbs, and broken walls with `corner_find` + `step_lane`:** Everything in `step.sqf` and `corner.sqf` has run on flat VR only. Probe real Altis village walls, house plinths (`off terrain > 0.35 m`), and 10–15° slopes.
5. **Squadmate fresh sighting vs retest clock beyond 50 m:** Probe whether a squadmate's fresh sighting of a known enemy who shifted 3 m affects another squadmate's 20 s retest clock (unverified).

---

## 9. Measurement, funnel, tests, stages, and closure rules

### Disagreements with `docs/workpad/workplan.md`

1. **Wrong bottleneck diagnosed for Altis rarity.** The work plan's "The next round, proposed 26 December" pins the 11% Altis corner rate mainly on cover selection and schedules exposure scoring, memory, and information looks without a watching-corner item. Yet `docs/research/holds_and_places.md` already showed **56% of kneeling Altis holds are already at a cover end**, and 84% fail solely because another structure screens `_point`. Even perfect corner-seeking cover choice will still fail most Altis corners until the routine can watch a screened street/edge. Watching corners should come **before** moving blind holders to corners and **with** information looks.
2. **Splitting "look for information" from watching corners creates duplicate machinery.** The work plan defines the information look as peering at a remembered place *visible from `out`*. In towns, remembered places are usually screened too. One `"watch"` mode in `corner.sqf` handles both stale visible places and screened street edges.
3. **"Arma already remembers for six minutes, so no new store is needed" contradicts the repository's own research.** `docs/research/engine_knowledge.md` proved Arma's `targetKnowledge` position extrapolates moving targets tens of metres off after a turn while reporting error `0.015`, and `holds_and_places.md` proved squadmates get no sight time and `targetsQuery` keeps dead squadmates' dates. A small dated sighting cache (extending `bcombat_position_sight` in `addons/main/lib/geometry.sqf`) is needed so 2–3 minute memories stay anchored to real observations.
4. **Footprint reservations alone do not spread a squad across directions.** Reserving `anchor`/`out` stops collisions at one edge, not two men 5 m apart watching the same street. Sector-overlap pricing is needed.
5. **Missing the harder probe.** The work plan suggests probing whether a step sees sooner than a lean beyond 50 m (`sight_retest.md` already gives the displacement math for known enemies); the unmeasured risks are *unknown-enemy* acquisition during a 2–3 s peek and gaze pull toward hidden `targetKnowledge`.

### Stage 0 — First measurement with no behaviour change

1. Run Probes 1 and 2 above in VR (~15 min).
2. Wire a **read-only dry-run observer** into `bench_teamfight_altis` (plus a **second** sloped Altis village, addressing the single-village caveat in `holds_and_places.md`) and `close_free` / `close_attack` (20 fights each). Whenever `corner_offer` fails on a hold, run the watching-corner recogniser and log (without commanding anyone):
   - Share of holds gaining a watching corner (split by close-screen vs sector-edge, and by Altis object class).
   - **Ground-truth check (observer only):** in the next 15 s, how often a living enemy actually enters the watched `±20°` sector in clear LOS of `out`; how many enemies have LOS to `anchor` and `out` inside vs outside the watched cone (known vs unknown); how well `anchorOpen` and `outFlankOpen` predict flank hits; distinct sectors per squad; p50/p95/max ms per call.
   - **Pre-committed Stage 0 stop rule:** Close or redesign before coding if `< 20%` of Altis holds get a valid watching corner, OR an enemy enters the watched sector within 15 s in `< 15%` of offered corners, OR unwatched-flank enemy sightlines at `out` exceed watched-cone sightlines by `> 2:1` even after arc filtering.

### Funnel (`addons/main/lib/action.sqf`, plain behaviour names)

Record watching corners through the existing `corner seat` / `corner turn` action table with distinct triggers (`"corner watch offer"`, `"corner watch seat"`, `"corner watch turn"`):
- **Offered / refused:** count by mode (`direct`, `close screen`, `open sector`) and refusal (`no memory`, `no cover end`, `sector too shallow`, `no sight gain`, `flank viewer`, `exposed flank`, `sector watched`, `taken`, `out of bounds`).
- **Chosen:** won vs `wait` / `resume` / `recover` with margin.
- **Started → Arrived/Out:** time from offer to seat, seat to out, step error, lean vs step.
- **Effective:** (i) *new sighting gained* (personal `targetKnowledge` refreshed during/within 1 s of look), (ii) *squad informed* (enemy unseen by squad for > 10 s), (iii) *promoted to fire* (rounds fired, time to first round), (iv) *hits taken* while out/seated and in the next 10 s.
- **Ended:** reason (`promoted`, `window`, `no sight`, `suppressed`, `hit`, `incoming fire`, `squad moving`, `order`, `memory stale`, `empty looks`).

### Automated VR tests (Tier 3 with HC)

- `test_corner_watch_find`: screened house corner opens onto `+20°` street (found); blank wall 8 m ahead across `±45°` (refused); enemy's own cover within 8 m (found); wide-open boulder flank (penalised/refused); water sector (refused); no memory (refused).
- `test_corner_watch_turn`: brief watch peek releases `doWatch` on return and fires zero wall rounds; enemy walking into watched street triggers sighting, fire, promotion to direct corner, and squad knowledge refresh; known flanking enemy seeing `out` vetoes watch turn; empty street backs off and stops at max empty looks.
- `test_corner_watch_squad`: three squadmates behind town walls with one threat take distinct corners/bearings via reservations + sector-overlap penalty, without oscillation.
- `test_corner_watch_orders`: active `MOVE` waypoint / leader moving 5 m off / `doMove` / `moveTo` / `ANIM` & `COVER` locks / `GREEN` hold-fire / grenade / waypoint shrink / HC locality transfer (extending `test_hc_corner`) all end cleanly with zero stranded `STOP`, kneel, or `doWatch`.

### Stages behind a dev switch

Keep all new behaviour behind **`bcombat_dev_cover`** (once the current adoption release clears the existing dev switches) with a script variable `bcombat_corner_watch` for A/B isolation:

- **Stage 1 (Screened corners on current 30 s memory):** Close-screen + sector-edge recognition, `out` known-viewer veto, `anchorOpen`/`outFlankOpen` exposure terms, deep rest between watch turns, brief watch window, squadmate sector-overlap penalty. Judge by **in-fight coin toss** (48 fights, split across two Altis villages + `close_free` + `close_attack`, 30 s post-toss window, split by close-screen vs sector-edge).
- **Stage 2 (Unified 150 s memory & information looks):** Add the dated sighting memory (for halted, waypointless, and defensive holds — never extending active `MOVE` route holds), bringing stale direct corners and heard-fire bearings into the same `"watch"` mode. Run in-fight coin toss split by memory age (`<= 30 s` vs `> 30 s`), plus the whole-fight harm panel (20 pairs on broken ground, VR village, Altis village, and close fights).
- **Stage 3 (Maintainer playtest on Altis):** Watch semi-dense town fights with Developer Visual Overlays showing `"corner: watch"` and the watched point via `bcombat_fnc_routine_register` before adopting.

### What result closes the idea

- **Close at Stage 0** on the dry-run stop rule above (`< 20%` Altis coverage, `< 15%` 15 s sector occupancy, or `> 2:1` unwatched-flank sightline ratio).
- **Close at Stage 1 or 2** if, over 48–96 fights (95% CI by whole fights):
  - **Safety fail:** hits taken or deaths in the 30 s after the toss rise with the 95% CI wholly above 0 while hits dealt (self + squad) do not rise by more.
  - **Utility fail:** fresh sightings gained rise by `< +5` percentage points AND `< 10%` of watch turns result in a sighting or shot (watching empty streets for no gain).
  - **Advance harm:** in the 20-pair whole-fight panel, attackers' sustained stops exceed the same-build floor (`+0.021` broken ground / `+0.018` village) or ground gained falls past its floor (`-14 m`).
- **Narrow keep:** If close-screen watching (enemy's own cover) passes while distant street-edge watching fails (or vice versa), split by mode in the coin data and keep only the passing mode.
