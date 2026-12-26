# House corners and wall ends as places to stop: Gemini's build plan

**Unreviewed proposal.** Written by Gemini (neon, xhigh) on 26 December 2026, reading `master` at `0adbd219` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** How a cover spot is made from an object today and where a house corner or a wall end is lost, the new candidates and their geometry, houses a soldier can enter, the cost of a search, scoring against today's spots, reservations, and the first playable step.

---

## Summary for the coordinator

Build **exterior house corners and wall-end staging spots** behind a re-registered `bcombat_dev_cover` switch, paired in the same first playable step with a **bounded known-enemy finalist check** and a small **corner-readiness bonus (`+4` points, Fight and Halt only)**. Place corner-staging spots **`1.10 m` laterally inside the shadow edge** (`1.10 m` off a house wall with a `1.5 m` eave fallback; `0.95 m` off a long wall) outside both the `"FireGeometry"` and `"Geometry"` bounding boxes, never at the `0.35 m` firing anchor (`bcombat_corner_aim` stays off). Keep two separate geometry layers sharing physical constants: cheap shape-based generation plus a 3-ray readiness check in `addons/main/lib/cover.sqf`, and exact ray-bisection in `addons/main/lib/corner.sqf` on arrival. Tighten the early-cover stop in `addons/main/lib/task.sqf` from `2.2 m` to `1.0 m` for tagged corner-staging moves so soldiers approaching along a wall do not halt outside `bcombat_fnc_corner_find`'s `2.4 m` lateral scan.

This plan departs from `docs/workpad/workplan.md` by refusing to ship corner candidates before known-flanker protection, and departs from `docs/workpad/proposals/cover_candidates_gemini.md` by cutting out a whole-mod exposure overhaul before town corners can be played, fixing its diagonal-house flank-angle error (`~23°` at `45°`, not `51°`), dropping L-shape inward snapping that breaks `bcombat_fnc_hop_boxes_clear`, adding a 1-ray collection seam filter, and fixing the `2.2 m` arrival trap.

**Three things most likely to go wrong:**
1. **Dying at diagonal corners to unplaced flankers.** At `45°` a receding house face leaves only `~23°` of flank screen; known-enemy checks cover only squad-placed shooters.
2. **Real-map house geometry rejecting hops and steps.** Deep Altis roof eaves (`"under roof"`), raised slabs (`"off terrain"`), or wide `"Geometry"` boxes can force slow native detours or block `bcombat_fnc_corner_offer`.
3. **Street crowding and downstream `corner_guard` load.** Multiplied town holds can stack approaches (`< 0.6 m` pairs) and push 5 Hz guard rays past frame budgets at 48–100 soldiers.

---

## 1. How a cover spot is made today from an object, step by step, and where a corner of a house or the end of a wall is lost

Every cover search enters `addons/main/lib/cover.sqf` either directly through `bcombat_fnc_find_cover_pos` (Halt Cover in `addons/main/lib/halt.sqf`, explicit cover requests) or through `bcombat_fnc_cover_pool` and `bcombat_fnc_cover_choose` in `addons/main/lib/utility.sqf` (reactive incoming fire in `addons/main/lib/suppression.sqf`, Contact Cover in `addons/main/lib/contact.sqf`). Voluntary positioning (`bcombat_fnc_position_moves` in `addons/main/lib/position.sqf`) calls `bcombat_fnc_cover_collect` in raw-slot mode (`_slots = []`), bypassing `bcombat_fnc_cover_score` and `bcombat_fnc_cover_evaluate`.

Step by step on v1.30 `master`:

1. **Pre-collection short-circuits.** In `bcombat_fnc_evasive_cover` (`addons/main/lib/suppression.sqf`), a 1-second protected `Stay`/`Continue` cache re-tests one `bcombat_fnc_close_cover_probe` ray (`0.60 m` or confirmed height) and skips everything. In `bcombat_fnc_cover_choose` (`addons/main/lib/utility.sqf`), if `Stay` (`65` low, `75` full) or `Continue` meets `bcombat_fnc_cover_move_bound` (`63` in Evade at drive `0`, up to `74` in Fight at drive `1`), `bcombat_fnc_cover_pool` never runs. For destination-only callers (`bcombat_fnc_find_cover_pos`), `bcombat_fnc_cover_collect` exits with `[]` if `bcombat_fnc_unit_in_cover` finds hard cover within `3 m` or inside a `House` bounding box at `0.60 m`.
2. **Enterable houses (interior only).** When building radius `_r2 > 0` (default `25 m` in `bcombat_cover_radius`, reduced to `0` on unanchored incoming fire in `bcombat_fnc_cover_pool`), `bcombat_fnc_cover_collect` queries `nearestObjects [_p, ["House"], _r2]`, keeps living houses with a non-zero `buildingPos 0`, and truncates to the **nearest 4 houses**. `bcombat_fnc_building_position_eval` checks every `_building buildingPos -1` against `_area`, travel (`1.2 m.._maxTravel`), reservation, occupancy, and `0.85 m` / `1.35 m` protection (`bcombat_fnc_cover_destination_protected`). Each house contributes at most 2 finalists (best slot plus best `"low"` window slot when best was `"full"`), all with `_kind = 1`. **No exterior spot is ever created for an enterable house.**
3. **Outdoor object collection and the 16-object cap.** When `_r1 > 0` (default `40 m`), `bcombat_fnc_cover_collect` builds `_hardObjs` with `pushBackUnique` from four queries:
   - `nearestTerrainObjects [_p, ["ROCK", "ROCKS", "WALL", "FENCE", "TREE", "SMALL TREE", "HIDE"], _r1, true]` (`damage < 1`);
   - `_p nearObjects ["Static", _r1]` where `alive _x && { !(_x isKindOf "House") || { ((_x buildingPos 0) select 0) == 0 } }`;
   - `nearestObjects [_p, ["LandVehicle", "Air"], _r1]` (`!alive`, wrecks only);
   - `_p nearObjects ["ThingX", _r1]` excluding weapon holders.
   It sorts `_hardObjs` by 3D `distanceSqr` from `_unitASL` to `getPosASL _x` (the object's centre) and **truncates to 16 objects before inspecting any object's dimensions**.
4. **Object geometry filtering (`bcombat_fnc_cover_eval_outdoor`).** Reads `boundingBoxReal [_obj, "FireGeometry"]` (falling back to visual `boundingBoxReal _obj` when any dimension `<= 0.01 m`). Rejects boxes with any dimension `<= 0.05 m`, `_bottomClearance > 0.6 m` (measured only at box centre `[_cx, _cy]`), `_exposedHeight < 0.65 m` or `>= 30 m`, thin elongated objects (`_minDim < 0.12 m`), small non-elongated objects (`_minDim < 0.30 m || _maxDim < 0.45 m`), and `\bush\` models when unanchored.
5. **Candidate point generation (`bcombat_fnc_cover_eval_outdoor`).**
   - *Elongated* (`_maxDim >= 2.0 m` and aspect `>= 2.0`): sets `_endMargin = 0.55 m` (`< 5 m`) or **`1.5 m` (`>= 5 m`)**. Projects `_unitASL` onto the long axis clamped to `[_cx - _inset, _cx + _inset]` (`_inset = (_hx - _endMargin) max 0`) for `_anchorX` (or `_anchorY`), places the lee line at `_hy + 0.85 m` away from `_threatASL`, adds `_anchorX ± 2.0 m` clamped to the same inset when long dim `>= 3.0 m` (deduped at `0.8 m`), and when `_hasAnchor` adds one `_endASL` point `0.85 m` off the far short end along the centreline. (Only `_slots` projection mode samples `_cx` and `_cx ± _inset` on walls `>= 5 m`.)
   - *Non-elongated* (boxy non-enterable buildings, kiosks, large containers with aspect `< 2`, rocks): projects away from `_threatASL` through the box centre at `[0°]` (`< 2.5 m`) or `[0°, +30°, -30°]` (`>= 2.5 m`), exiting the box at `_boxExit` **clamped to `[0.25, 8.0] m`**, plus `0.85 m`.
6. **Per-spot filtering and single-winner reduction (`bcombat_fnc_cover_eval_outdoor`).** Each generated point is filtered for water, `surfaceNormal Z >= 0.70`, `_area`, travel (`>= 1.2 m` 2D and `<= _maxTravel` 3D), `bcombat_fnc_cover_is_reserved`, `bcombat_fnc_cover_is_occupied`, `bcombat_fnc_cover_pos_clear` (2 GEOM rays at `+0.60 m`), and hard protection (`0.60 m` and `1.35 m`; close `<= 3 m` probe when `_maxTravel > 0`). Incoming hard spots earn `+8` (`bcombat_cover_approach_bonus`) if a point `1 m` back toward `_unitASL` passes `0.60 m` close protection, even when that `1 m` point lies inside `_obj`. Each surviving spot is scored with `bcombat_fnc_cover_score`, and **only the single highest cheap score per object survives** into `_finalists`.
7. **Soft bushes and terrain defilade.** Bushes (`_maxTravel == 0`, `_bestScore < 18`, max 6 within `20 m`) and terrain defilade (`!_obstaclesOnly`, `_bestScore < 30`, 8 fixed radial samples, max 1 finalist via `bcombat_fnc_cover_find_defilade`) run only as fallbacks.
8. **Finalist pricing (`bcombat_fnc_cover_evaluate`).** Prices up to `4` straight-line routes (`bcombat_cover_path_finalists`, `+0.6/m` sheltered, skipped `< 3 m`) and, for `fight`/`hold` intents, up to `4` direct-fire opportunities (`bcombat_cover_fight_finalists`, `bcombat_fnc_cover_spot_engage_stance` testing muzzle and eye *over* cover in `Middle` and `Up`: `+15` low, `+5` full). Neither multi-threat exposure nor corner firing potential is scored.
9. **Post-choice aim (`bcombat_fnc_corner_aim` in `addons/main/lib/corner.sqf`, called from `bcombat_fnc_task_set` in `addons/main/lib/task.sqf`).** Off by default (`bcombat_corner_aim = false`) after `docs/plans/corner_routine.md` showed it tripled first-8 s hold hits (`0.058 → 0.181`).

**Exactly where house corners and wall ends are lost:**
- **Enterable houses are explicitly excluded** from `_hardObjs` by `!(_x isKindOf "House") || ((_x buildingPos 0) select 0) == 0` in `bcombat_fnc_cover_collect`, and `"HOUSE"`, `"BUILDING"`, `"RUIN"`, `"BUNKER"`, `"CHURCH"`, `"CHAPEL"`, `"FUELSTATION"`, `"BUSSTOP"` are absent from `nearestTerrainObjects` (compared with `bcombat_hop_terrain_box_types` in `addons/main/lib/hop.sqf`). *Unverified:* which Altis map buildings lack `"Static"` inheritance and are therefore missed by `nearObjects ["Static"]`.
- **Non-enterable boxy houses sample behind their centre (`0°, ±30°`), not their silhouette corners**, and the `min 8.0` clamp on `_boxExit` places spots *inside* structures wider than `16 m`, where `bcombat_fnc_cover_pos_clear` rejects them.
- **Sorting by centre distance and capping at 16 before size filtering** lets tiny `ThingX` props and thin poles crowd out both large houses (whose centre is `5–8 m` behind their near wall) and the free end segment of a multi-wall chain.
- **Long walls (`>= 5 m`) inset spots by `1.5 m` and only step `±2 m` from the soldier's projection.** Approaching the middle of an `8–12 m` wall never samples the ends, and even when an end sample lands at `1.5 m` inside the end, **one-winner-per-object reduction** drops it in favour of the nearer middle spot before finalist evaluation.
- **Finalist scoring awards `0` firing credit to tall cover corners.** `bcombat_fnc_cover_spot_engage_stance` tests shooting *over* cover only, so a tall house corner or stone wall can never earn firing value against a closer blind middle or a low wall (`+15`).
- **Arrival stops up to `2.2 m` short along covered walls.** Even if a spot sat `1.25–1.5 m` inside an end, `_isArrived` and `_hopArrival` in `bcombat_fnc_task_move_to_cover` (`addons/main/lib/task.sqf`) end a move at `<= 2.2 m` once covered—leaving the soldier `2.7–3.5 m` inside the edge, outside `bcombat_fnc_corner_find`'s `2.4 m` lateral scan (`8 × 0.3 m`) and `bcombat_corner_catchment` (`2.2 m`).

---

## 2. The new candidates: shape, exact standing spot, side, multi-threat testing, and geometry sharing

### Finding corners from an object's shape (no class names)

Use `boundingBoxReal [_obj, "FireGeometry"]` (fallback `boundingBoxReal _obj`, as in `bcombat_fnc_cover_eval_outdoor`) plus `boundingBoxReal [_obj, "Geometry"]` (matching `bcombat_fnc_hop_boxes_collect` in `addons/main/lib/hop.sqf`).

1. **Boxy structures (enterable and non-enterable houses, sheds, bunkers, ruins, large containers):** qualify when `_maxDim >= 3.0 m`, `_minDim >= 1.5 m`, and `_exposedHeight >= 1.35 m` (checked at the candidate ground point rather than only at box centre so sloped hillside foundations are not rejected). Compute the 4 world-space horizontal corners $C_0..C_3$ of the outer footprint enclosing both `"FireGeometry"` and `"Geometry"` boxes via `modelToWorldWorld`, with outward horizontal unit normals $\hat{n}_k$ for edges $e_0..e_3$. Let $\hat{f}$ be the 2D unit vector from box centre toward `_threatASL`.
   - When `_hasAnchor` is false, generate only the lee face away from `_unitASL` (no directional corner-staging spots).
   - When `_hasAnchor` is true, edge $e_k$ is a **lee face** if $\hat{n}_k \cdot \hat{f} < -0.21$ (`> 12°` behind the threat plane). A rectangle has 1 lee face (square-on) or 2 lee faces (diagonal).
   - The **two silhouette corners** are the outer endpoints where a lee face meets a non-lee face (both ends of a single lee face; the two outer endpoints of two diagonal lee faces, never the rear apex).
   - Generate at most **3 spots per house**, deduplicated at `1.2 m`: one **safe lee spot** (soldier projected onto the nearest lee face, inset `1.5 m` from ends or midpoint if `< 3 m`) and **left and right corner-staging spots** on the two silhouette corners.
   - **L-shaped houses and cutouts:** Do **not** snap candidates inward into an L-shaped bounding-box cutout as `docs/workpad/proposals/cover_candidates_gemini.md` proposed. `bcombat_fnc_hop_boxes_clear` (`addons/main/lib/hop.sqf`) and `bcombat_fnc_route_lane_clear` (`addons/main/lib/route.sqf`) reject any segment entering the object's full `"Geometry"` rectangle widened by `0.4 m`, so an inward-snapped point would be refused by every direct hop and route leg. If a box corner lies over an empty cutout, `bcombat_fnc_cover_destination_protected` (`<= 3 m` close probe) discards it cleanly.
2. **Elongated walls (`_maxDim >= 4.0 m`, aspect `>= 2.0`, `_minDim >= 0.12 m`, `_exposedHeight >= 1.1 m`):** keep the safe middle/approach spot `_anchorX` (making `_anchorX ± 2.0 m` lazy—generated only when `_anchorX` is reserved or occupied—and restricting `_endASL` to fire within `45°` of the wall's long axis). Add up to **2 end-staging spots** inward from the left and right ends along the lee face, deduplicated against `_anchorX` at `1.0 m`.
3. **1-ray seam filter (before spot validation):** Before spending `cover_pos_clear` and protection rays on any corner-staging or wall-end spot, cast **one `3 m` `FIRE` ray** from `0.45 m` past the box end (`C + 0.45 * u_out + d_wall * n_lee`, `+0.85 m` Z) toward `_threatASL` (matching `bcombat_fnc_corner_covered` at chest height). If anything non-man hits within `3 m`, the end is a joined wall seam (`Land_City_8m_F` chains, where `docs/research/reachable_cover.md` found 62 of 67 Altis end promotions blocked) or an abutting building—skip generating that corner-staging spot immediately.

### Where exactly the soldier stands, and which side

At each silhouette corner $C$ on a lee face with inward unit tangent $\hat{u}_{\text{in}}$, outward normal $\hat{n}_{\text{lee}}$, and length $L_{\text{face}}$, let $\hat{s}_{\text{in}}$ be the unit vector perpendicular to $\hat{f}$ pointing into the object's shadow ($\hat{u}_{\text{in}} \cdot \hat{s}_{\text{in}} > 0$). Skip grazing faces with $\hat{u}_{\text{in}} \cdot \hat{s}_{\text{in}} < 0.35$.

Place the staging spot at lateral shadow depth **`d_shadow = 1.10 m`** and wall clearance **`d_wall = 1.10 m` (houses)** or **`0.95 m` (walls)**:
$$t = \frac{d_{\text{shadow}} - d_{\text{wall}}(\hat{n}_{\text{lee}} \cdot \hat{s}_{\text{in}})}{\hat{u}_{\text{in}} \cdot \hat{s}_{\text{in}}}$$
Clamped to $[0.6,\ L_{\text{face}} - 0.6]$ (skip corner-staging if $L_{\text{face}} < 1.2\text{ m}$). Set $P = C + t\,\hat{u}_{\text{in}} + d_{\text{wall}}\,\hat{n}_{\text{lee}}$ at `getTerrainHeightASL`. On houses, test `bcombat_fnc_route_on_ground` (`addons/main/lib/route.sqf`: no water, `abs(z - terrainZ) <= 0.35`, no `"Building"` hit on upward `[+0.5, +12 m]` GEOM/FIRE ray); if a roof eave hits at `1.10 m`, retry once at **`d_wall = 1.50 m`** (still inside `bcombat_corner_standoffs = [1.3, 1.6, 1.9]` and `bcombat_corner_reach = 3.0 m`).

- **Why `1.10 m` shadow depth (and not `0.35 m` or `1.5 m`):**
  - Square-on (`0°`, house `d_wall = 1.10 m`): `45°` open-side flank screen (vs `15°` for `bcombat_corner_aim`'s `0.35 m` at `1.3 m` standoff); distance to `corner.sqf`'s `anchor` (`0.35 m` R / `0.30 m` L, `1.3 m` standoff) is `0.78–0.82 m` (inside `bcombat_corner_catchment = 2.2 m`); distance to `out` is `1.41–1.56 m` (inside `bcombat_corner_place = 2.9 m`); lateral edge distance is `1.10 m` (inside `bcombat_fnc_corner_find`'s `2.4 m` scan with `1.30 m` of slack).
  - Diagonal (`45°`, house `d_wall = 1.10 m`): $t = 2.65\text{ m}$, keeping `1.10 m` lateral shadow depth, `1.55 m` face distance along $\hat{f}$, `0.83 m` to `anchor`, and `1.44 m` to `out`. **Correction to `cover_candidates_gemini.md`:** because a `45°` lee face slopes away from the threat, $C$ sits `2.65 m` ahead of the soldier along $\hat{f}$, so the actual flank angle past $C$ is **`~22.5°`**, not `51°`. That narrower diagonal margin is why known-enemy testing cannot wait for a later stage.
- **Which side:** Evaluate **both** left and right corners and retain up to **3 exterior finalists per house** (safe lee + left + right, deduped at `1.2 m`) and **2 per long wall** (safe middle + best free end, or both free ends). Generating both sides lets exposure and corner-readiness reject a flanked or crate-blocked side without discarding the clear opposite corner during cheap reduction, and lets two squadmates take opposite corners of one house.
- **Arrival alignment (`addons/main/lib/task.sqf`):** Tag corner-staging spots in `_meta` (`cornerStaging = true`, `cornerSide`, `cornerEdge`). In `bcombat_fnc_task_move_to_cover`, tighten `_isArrived` and `_hopArrival`'s early-cover stop from `2.2 m` to **`1.0 m`** when `cornerStaging` is true (matching `_position` in `task.sqf`). Without this fix, a soldier approaching along a covered wall stops up to `2.2 m` early (`~2.8–3.3 m` inside the edge), outside `corner_find`'s `2.4 m` scan.

### Testing for exposure to other known enemies

Add `bcombat_fnc_squad_threats` in `addons/main/lib/geometry.sqf`, reading only what the soldier and his living local squadmates (`bcombat_fnc_squad_eyes` in `addons/main/lib/blind_hold.sqf`) perceive:

- Read candidate enemy identities from `_unit targets [true, 0]` (never passing a distance cap: `addons/main/lib/corner.sqf` records that `targets` filters by true distance).
- For each candidate, require `_unit targetKnowledge _e` to have `groupKnows || unitKnows`, `!ignored` (`select 7`), and hostile perceived side (`select 4`). Date it by the youngest positive `lastSeen` (`<= time`) across `bcombat_fnc_squad_eyes` (using `bcombat_fnc_blind_sight_age` from `addons/main/lib/blind_hold.sqf`, the squad-clock rule settled in `docs/workpad/workplan.md` row 7). Drop undated reports (`lastSeen <= 0`, eliminating 360 s ghosts from dead spotters or scripted `reveal`, recorded in `docs/research/holds_and_places.md`) and reports aged `>= 30 s` (`bcombat_initiative_memory_seconds`).
- **Charter purity:** Do **not** check `alive _e` on unseen enemies (unlike older `bcombat_fnc_perceived_contact` in `geometry.sqf`). Relying solely on flags, hostile perceived side, and a living squadmate's `< 30 s` sight time never leaks ground-truth death of an unseen enemy; once a squadmate sees a corpse or the `30 s` window lapses, the threat drops naturally.
- Pass the dating member's position and error through `bcombat_fnc_anchor_from_knowledge` (`geometry.sqf`), which rejects coarse heard-shot fixes (error `37–58 m` within `~50 m`, recorded in `docs/research/holds_and_places.md`). Exclude the primary threat (by identity on knowledge anchor, or within `12°` azimuth on a fire bearing).
- Cache the raw group threat entries on `group _unit` for **`0.25 s`** (machine-local; cleared in `bcombat_fnc_on_unit_local` in `addons/main/lib/unit.sqf`).
- Weight each threat by range (`1.0` to `120 m`, ramping to `0.25` at `350 m`), age (`1.0` for `0–10 s` to tolerate Arma's `20 s` sight-retest lag beyond `50 m` recorded in `AGENTS.md` §4, ramping to `0` at `30 s`), and angular error (`error / dist`, `1.0` to `0.4`). Cluster within `12°` azimuth (cap **4 clusters**, cluster weight capped at `1.5`).
- On up to **4 finalists** in `bcombat_fnc_cover_evaluate`, cast **1 `FIRE` ray** (`bcombat_fnc_is_hard_occluded`) per cluster at the spot's actual shelter height (`0.95 m` kneeling full, `0.60 m` low, `0.85 m` building, `1.35 m` mission-locked `UP`, `0.30 m` mission-locked `DOWN` or prone `Stay`).

### One geometry, shared with the corner routine or not, and why

**Keep two layers, sharing constants and eligibility—do NOT share `bcombat_fnc_corner_find`.**

`bcombat_fnc_corner_find` plus `bcombat_fnc_corner_at_edge` (`addons/main/lib/corner.sqf`) casts roughly **150–250 rays** per call (`3.4 ms` mean, `10 ms` p95 in `docs/plans/corner_routine.md`), which is why `corner.sqf` restricts it to one soldier per frame (`bcombat_corner_frame`). Calling it on 3–4 finalists inside a synchronous cover search would blow the `5–7 ms` budget by `3–5×`.

Instead:
- **`addons/main/lib/cover.sqf` (selection)** uses cheap box-edge geometry + 1-ray seam filter + a bounded **3-ray readiness check** on finalists (`1` GEOM ray at `0.8 m` from staging to `P_out`, `1` FIRE muzzle ray + `1` VIEW eye check from `P_out` using `bcombat_stance_heights get "Middle"` and `bcombat_corner_spots`).
- **`addons/main/lib/corner.sqf` (on arrival)** runs `bcombat_fnc_corner_find` once from the soldier's actual arrived feet to resolve the exact 2 cm edge, standoff, lean room, and `bcombat_fnc_step_lane` against live obstacles and slopes.
- **Shared contract:** `cover.sqf` reads `bcombat_corner_spots`, `bcombat_corner_standoffs`, `bcombat_corner_catchment`, `bcombat_corner_place`, and a single new eligibility helper `bcombat_fnc_corner_unit_allowed` in `corner.sqf` (so when routines unlock for player-led squads per maintainer decision 32, `cover.sqf` follows without editing two places). When the watching-corner work adds a "what a routine at a place would give" function, it replaces the 3-ray readiness check at that one call site using the candidate's already-known `[cornerSide, cornerEdge]`.

---

## 3. Houses a soldier can enter: engine routing and keeping outside corners apart from inside places

### Engine facts on routes around and through houses

- **Recorded in `AGENTS.md` §4 and `docs/research/probes/real_ground/README.md`:**
  - `Land_i_House_Small_01_V1_F` and `Land_i_House_Big_01_V1_F` set at height `0` on level ground give AI soldiers no route in or out (`0/8` in and `0/8` out for small house; `3/8` and `4/8` for big house on VR; `0/8, 0/8` and `2/8, 5/8` on Altis salt lake; same with bCombat off). The soldier stands with `DoNotPlan`. Raising them `0.10 m` restores `8/8` passage.
  - On Altis's real terrain, 36% of these houses stand within 5 cm of ground, yet sloping ground lets `20/21` in and `17/21` out; overall Altis `doMove` achieved `29/31` in and `25/31` out within a minute.
  - `calculatePath` / `VirtualMan_F` (`addons/main/lib/route.sqf`) takes 2–4 frames in the open and up to 20 frames among houses (`docs/research/frame_rate_audit.md`), and fails with `"no route"` if the final planned cell lies `> 2.5 m` from the goal (`bcombat_fnc_route_on_path`).
  - Direct hops (`bcombat_fnc_hop_path_clear` in `addons/main/lib/hop.sqf`) and routes (`bcombat_fnc_route_on_ground` in `addons/main/lib/route.sqf`) refuse spots off terrain (`abs(z - terrainZ) > 0.35 m`), under a `"Building"` roof (`[+0.5, +12 m]` upward ray), or crossing any object's `"Geometry"` box widened by `0.4 m` (`bcombat_fnc_hop_boxes_clear`).
  - `bench_doorway` (`tools/test_harness/bcombat_test.VR/bench/bench_doorway.sqf`) and `docs/workpad/workplan.md` note that entering a house takes `~17–22 s` on `doMove`, whereas a direct hop reaches an outdoor corner in `2–5 s`.
- **Unverified (must check in Step 1's VR test and Altis survey):**
  - Whether a height-0 `Land_i_House_Small_01_V1_F` or `Land_i_House_Big_01_V1_F` also breaks *exterior* `doMove` / `VirtualMan_F` routing around its outside corners (likely unaffected since the blocked node is the doorway roadway-LOD entry, but unverified).
  - Exact horizontal overhang between `"Geometry"` and `"FireGeometry"` boxes, roof eave widths, and raised porch slab heights across Altis house classes.

### Keeping an outside corner strictly apart from an inside place

1. **Separate cover tuple kinds (`_kind = 1` vs `_kind = 2`).** Interior `buildingPos` slots from `bcombat_fnc_building_position_eval` keep `_kind = 1`: `bcombat_fnc_task_move_to_cover` (`addons/main/lib/task.sqf`) never hops to `_kind == 1`, gives it a `20–30 s` travel deadline (`[10, 20 + random 10]`), and `bcombat_fnc_cover_dispatch` / `bcombat_fnc_halt_try` reserve it for `45 s`. Exterior house corners and lee faces receive **`_kind = 2`**: eligible for direct hops, corner hops, `route.sqf` hops, `10 s` deadline, `25 s` reservation TTL, and `0.5 * deltaZ` vertical cost.
2. **Geometric exclusion of interiors, porches, and eaves.** Every exterior house candidate must:
   - sit outside BOTH `"FireGeometry"` and `"Geometry"` horizontal boxes (never inside an L-recess or courtyard footprint that `hop_boxes_clear` would refuse);
   - pass `bcombat_fnc_route_on_ground` (`!surfaceIsWater`, `abs(z - terrainZ) <= 0.35`, no `"Building"` overhead in `[+0.5, +12 m]`), which cleanly excludes indoor rooms, covered verandas, balconies, and raised steps;
   - use `getTerrainHeightASL` for Z and pass `bcombat_fnc_cover_pos_clear`.
   Note that `bcombat_fnc_close_cover_probe` (`addons/main/lib/cover.sqf`) accepts hits `<= 3 m` before checking `_insideHouse`, and because exterior points sit outside `boundingBoxReal _hitObj`, they can never falsely qualify as `_insideHouse`.
3. **Keeping unlocked indoor soldiers sensible.** An unlocked mission-placed soldier already inside a house qualifies for `Stay` (`75` full) via `insideHouse` in `bcombat_fnc_close_cover_probe` (`bcombat_fnc_cover_held` in `utility.sqf`). Unflanked, `Stay = 75` dominates `bcombat_fnc_cover_move_bound` (`63–74`) and skips collection. If flanked or searching, withholding the `+8` approach bonus whenever the `1 m` approach point enters `_obj`'s `"Geometry"` box and zeroing `cover_path_term` shelter credit whenever a `0.8 m` GEOM ray from `_unitASL` to `_candASL` hits `_obj` ensures he never gets fake credit for walking "through" the house wall to an exterior corner.

---

## 4. Cost: rays, objects, measured baseline, and bounds

### Measured baseline today

- **VR 16 walls (`docs/research/performance_profile.md`):** `4.44–4.52 ms` per fresh Evade solve (`84–86%` in `cover_collect`), casting `48` `cover_pos_clear` (`96` GEOM rays) + `112` protection (`112` FIRE rays) + `2` path rays = **`~210` rays/solve**. Four concurrent solves take `17–19 ms`; eight take **`34–37 ms`** (breaching a `33.3 ms` 30 FPS frame).
- **Altis streets (`docs/research/reachable_cover.md`, `docs/research/probes/real_ground/README.md`):** `22.6–22.8 ms` per 4 fresh solves = **`5.7 ms/solve`** (`5 ms` Kavala, `6 ms` Kalochori, `7 ms` Sofia medians), averaging `28.5` `cover_pos_clear` (`57` GEOM) + `56.6` protection (`56.6` FIRE) + `2.5` path prices (`~12.5` FIRE) = **`~126` rays/solve** plus interior building slots.
- **Downstream corner cost (`docs/plans/corner_routine.md`):** `bcombat_fnc_corner_find` takes `3.4 ms` mean (`10 ms` p95), capped at 1 soldier/frame; `bcombat_fnc_corner_guard` takes `0.71 ms` mean (`3.0 ms` max) at 5 Hz per seated soldier (`5.9 ms/s` mean, `28 ms/s` peak with 10 seated in 24v24).

### Object and ray budget of the proposed design (fresh Fight solve in an Altis town)

Keep the **total outdoor object cap at 16** (do not stack houses on top of 16 objects): reserve up to **4 slots** for exterior structures (sorted by nearest box surface `(unit distance2D center) - 0.5 * maxDim`), and give the remaining **12 slots** (up to 16 when fewer than 4 structures exist) to non-house outdoor objects **pre-filtered** by zero-ray bounding-box dimensions (`_exposedHeight >= 0.65`, `_minDim >= 0.12`) before truncating. Interior houses stay capped at 4 within `_r2`.

| Phase | Today (Altis streets) | Proposed Step 1 | Delta |
| --- | ---: | ---: | ---: |
| Interior houses (4 houses, `buildingPos`) | `~24` FIRE | `~24` FIRE | `0` |
| Exterior houses (up to 4 houses × ≤3 spots; 1-ray seam filter + roof check + clear + prot + approach) | `0` | `~45–60` (GEOM + FIRE) | `+50` |
| Non-house outdoor objects (`16 → 12`; lazy `±2 m`; enfilade-only `_endASL`; 1-ray seam filter on wall ends) | `~105–130` (GEOM + FIRE) | `~60–85` | `-45` |
| Finalist path (`4 × ≤6` + 1 wall-crossing GEOM on exterior houses) + direct engage (`4 × ≤4`) | `15–35` (typ. `20`) | `15–39` (typ. `22`) | `+2` |
| Finalist known-enemy exposure (`≤4` finalists × `0–4` clusters) | `0` | `0–16` FIRE (typ. `4–8`) | `+6` |
| Finalist corner-readiness (`≤3` Fight/Halt finalists × `3` rays) | `0` | `0–9` (typ. `3–6`) | `+4` |
| **Total fresh Fight solve** | **`~126–170` rays (`5–7 ms`)** | **`~140–195` rays (`~5.8–8.2 ms` est., unverified)** | **`~+15–25` rays (`~+0.7–1.5 ms` est.)** |

### How cost is bounded

1. **Fixed object cap (`16` outdoor total, `4` interior)** plus pre-cap clutter filtering and lazy `±2 m` wall offsets (making exterior houses nearly ray-neutral in collection).
2. **1-ray seam filter** drops joined wall ends before `cover_pos_clear` and protection checks.
3. **`0.25 s` machine-local group threat cache** on `group _unit` avoids repeating `targets` + `targetKnowledge` across an ambushed squad.
4. **Fixed finalist caps:** `4` path, `4` direct engage, `4` known-enemy exposure (`<= 16` rays), `3` corner-readiness (`<= 9` rays).
5. **Per-frame machine-local budget valve (matching `bcombat_corner_frame` and `bcombat_position_frame`):**
   - Voluntary/Halt searches: cap at **2 full solves per `diag_frameNo`** (extending `maintenance.sqf`'s existing position-scan throttle to Halt).
   - Reactive incoming fire (stays synchronous—never deferred across frames, per `docs/research/performance_profile.md`): cap total finalist exposure + corner-readiness evaluations across all soldiers on the machine at **`12` finalist evaluations per `diag_frameNo`** (`~2–3 ms` extra cap in an 8-man simultaneous ambush). Overflow soldiers still receive an immediate synchronous cover decision on cheap + path + engage scores with `cornerBonus = 0` so no one takes an unvetted flanked corner.
6. **Downstream `corner_guard` load:** Stagger initial `guardAt` across `[0, 0.2 s]` in `bcombat_fnc_corner_consider` so newly seated town squads do not spike on one frame, and reuse the `0.25 s` group threat cache in `bcombat_fnc_corner_viewers` if profiling at 48–100 soldiers shows `corner_guard` exceeding `40 ms/s`.

---

## 5. Scoring against today's spots so old behaviour stays the fallback

All new terms live in `bcombat_fnc_cover_score` units inside `bcombat_fnc_cover_evaluate` (`addons/main/lib/cover.sqf`):

1. **Identical base terms.** Exterior house spots and wall ends use the exact same `base` (`55` full, `45` low), `travel` (`-1/m`, `-2.5/m` past `14 m` incoming), `path` (`+0.6/m` sheltered), `vertical` (`-0.5 * deltaZ`), `direction`, and `slot` (`-0.25/m` past `8 m`). No flat "house" or "corner" base bonus.
2. **Honest approach and path terms.** Withhold `+8` (`bcombat_cover_approach_bonus`) whenever the `1 m` nominal approach point lies inside `_obj`'s unexpanded horizontal `"Geometry"` box (confirmed necessary alongside valid alternatives in `docs/research/reachable_cover.md`). Cap `bcombat_fnc_cover_path_term` shelter credit to `0` when one `0.8 m` GEOM ray from `_unitASL` to `_candASL` hits `_obj` itself, so running around a house is not credited as a sheltered straight line through it.
3. **Known-enemy exposure via the refund formulation (`W_known = 10` points).** Adding a raw negative penalty to only 4 finalists lets unmeasured finalist #5 keep `0` and win falsely (flagged in both `exposure_term_codex.md` and `exposure_term_gemini.md`). Instead, whenever `bcombat_fnc_squad_threats` returns `>= 1` cluster:
   - Deduct `exposurePrior = -10` from every non-`press` option before Stage B sorting (`0` when no other threat exists—zero effect on single-enemy fights).
   - Measure up to `4` cover finalists (plus `Stay`/`Continue` before dominance in `bcombat_fnc_cover_choose`, updating `bcombat_evasive_cover` cache in `suppression.sqf` with the net exposure offset) in descending order of pre-exposure score `S_pre`, pruning once `S_pre <= _bestMeasured`.
   - Refund non-negative `knownShelter = 10 * (0.35 ^ W_exp)` (`+10` when screened → net `0`; `+3.5` for one fresh close flanker → net `-6.5`; `+1.2` for two → net `-8.8`). Unmeasured finalists stay at `-10`, so finalist #5 can never beat measured #1–4, `sum(terms) == score`, and `bcombat_fnc_cover_move_bound` stays sound.
4. **Corner-readiness bonus (`bcombat_cover_corner_bonus = 4` points, Fight and Halt only).** Awarded to at most `3` tagged corner-staging finalists only when **all** hold:
   - `_intent in ["fight", "hold"]` (strictly **`0` in `"evade"`**);
   - direct `bcombat_fnc_cover_spot_engage_stance` returned `""` (never stacks with low-wall `+15`);
   - `height == "full"`, `_kind == 2`, on terrain, not under roof;
   - `[_unit] call bcombat_fnc_corner_unit_allowed` (respects Driven Movement, Initiative, and whatever squad rules `corner.sqf` enforces), `may_open_fire`, `!fire_locked_by_mission`;
   - **not exposed to any other known squad threat** (`W_exp == 0`);
   - `P_out` (`0.45 m` past `cornerEdge`) is inside `_area` (honouring `HOLD`/`GUARD`/`SENTRY` waypoint bounds and Halt leashes), passes 2D `bcombat_fnc_cover_lane_blocked`, passes `1` GEOM step-out ray at `0.8 m`, and passes kneeling muzzle FIRE + eye VIEW to `_threatASL`.

Because `+4 <= 5` (today's Fight engagement ceiling for full cover: `15 - 10 = 5`), **`bcombat_fnc_cover_move_bound` (`addons/main/lib/utility.sqf`) does not increase at all**, so an unflanked `Stay` that previously skipped collection still skips collection.

**Reversal table (proving old behaviour stays the fallback):**
- *Fight/Halt at a tall blind house or `8 m` wall (unflanked, clear line):* corner-staging (`55 + 4 = 59`) beats blind middle (`55`) by `+4` points (worth up to `4 m` open or `~6–10 m` sheltered travel along the face).
- *Unflanked low sandbag wall (`45 + 15 = 60`):* still beats a tall corner (`59`) at equal distance.
- *Heavy fire / hit / suppression `> 25` (`intent == "evade"`):* corner bonus is `0`; nearer safe middle wins, while an exterior house corner still wins when it is simply the nearest hard cover.
- *Joined wall seam, crate-blocked corner, or house blocking the sightline:* bonus is `0`; nearer safe middle wins.
- *Flanked by a known squad enemy:* exposed corner loses its `+4` bonus AND pays `-6.5` to `-8.8` (`10.5–12.8` point swing), losing decisively to the opposite house corner, safe lee middle, or a ground-floor interior room.
- *Driven Movement or Initiative off:* bonus is `0`; exterior house faces still provide ordinary hard cover without paying extra travel for a disabled routine.

---

## 6. Reservations within a squad, and two men at two corners of one house

Today `bcombat_cover_blacklist` on `group _unit` (`addons/main/lib/cover.sqf`) stores atomic `isNil`-protected 3D ASL reservations (`bcombat_fnc_cover_blacklist_add`, `_purge`, `_release`) checked at `distanceSqr < 3.0` (`~1.73 m`, `bcombat_fnc_cover_is_reserved`), alongside `bcombat_fnc_cover_is_occupied` (`1.5 m` 3D for any living `CAManBase`) and `bcombat_fnc_cover_lane_blockers` (all living non-enemies plus moving groupmates' reserved destinations, `1.5 m` corridor). When seated, `bcombat_fnc_corner_reserve` (`addons/main/lib/corner.sqf`) adds reservations for both `anchor` and `out` for the duration of the hold (`+10 s`).

- **Two squadmates at opposite corners of one house:** Because exterior house collection generates *both* silhouette corners and keeps up to 3 spots per house, Soldier 1's synchronous `bcombat_fnc_cover_dispatch` reserves only the first corner (`1.73 m` radius). Soldier 2 skips that corner, sees the opposite corner unreserved and free of Soldier 1's fire lane (separated by the house), and takes the opposite corner naturally—no squad planner needed. On narrow sheds (`< 4.0 m` wide), the two corners lie `< 1.8 m` apart, so Soldier 1's reservation correctly stops Soldier 2 from piling onto the same tiny structure.
- **Same corner during approach vs seated:** While Soldier 1 runs to a `1.10 m` staging spot, his `1.73 m` reservation already covers `0.63 m` past the edge (spanning `anchor` and `out`), preventing a second squadmate from claiming the same corner's step-out room. Once seated, `bcombat_fnc_corner_reserve` explicitly locks `anchor` and `out` for the full hold (covering long `300 s` Halt holds after the initial `25 s` cover reservation expires).
- **Fire-lane safety across neighbouring corners:** Checking `bcombat_fnc_cover_lane_blocked` at `P_out` during corner-readiness prevents a rear squadmate from picking a corner whose firing lane crosses a teammate already holding or moving to a forward house corner.
- **Known limits to watch, not over-engineer in Step 1:**
  - `bcombat_cover_blacklist` is group-local (`group _unit`), so two *different* friendly squads fighting on the same street can race for one corner until one arrives (where `cover_is_occupied`, `corner_free`, and `hop_man_in_lane` prevent overlap). Keep reservations group-local in Step 1 (no side-wide state to complicate locality).
  - Endpoint reservations do not reserve approach lanes: `docs/research/reachable_cover.md` recorded close pairs (`< 0.6 m`) rising from `11/72` to `29/72` when squadmates shared one wall's turn. Keeping the corner bonus modest (`+4` points) and offering opposite corners reduces funneling; track `< 0.6 m` pairs and abandoned cover moves in the Altis benchmark.

---

## 7. The first playable step, behind `bcombat_dev_cover`

### Contents (and what is left out)

Re-register **`bcombat_dev_cover`** in `addons/main/config.sqf` (`["bCombat Dev", "Dev Features"]`, `"Dev: Cover Decisions"`, global `CHECKBOX`, default `false`; `changelog.txt` already begins with `Unreleased`, satisfying the self-test release guard). Add script variables only (no extra CBA settings) to isolate parts in A/B runs: `bcombat_cover_house_exterior = true`, `bcombat_cover_wall_ends = true`, `bcombat_cover_known_exposure = true`, `bcombat_cover_corner_bonus = 4`. With `bcombat_dev_cover = false`, every new path exits immediately with v1.30 parity.

**Included in Step 1:**
1. `addons/main/lib/geometry.sqf` + `addons/main/lib/unit.sqf`: `bcombat_fnc_squad_threats` (`0.25 s` group cache, strict perceived-knowledge dating without `alive _e`, cleared in `bcombat_fnc_on_unit_local`).
2. `addons/main/lib/cover.sqf`: exterior structure pass inside `bcombat_fnc_cover_collect` (max 4 structures inside the 16-object total outdoor cap + pre-cap clutter filter); `bcombat_fnc_cover_eval_house_exterior` (`1.10 m` shadow depth, `1.10 m / 1.50 m` wall clearance outside `"FireGeometry"` and `"Geometry"`, `bcombat_fnc_route_on_ground`, 1-ray seam filter, up to 3 finalists/house, `_kind = 2`); wall-end staging in `bcombat_fnc_cover_eval_outdoor` (walls `>= 4 m`, lazy `±2 m`, enfilade-only `_endASL`, 1-ray seam filter, up to 2 finalists/wall); Geometry-box obstructed `+8` approach fix and wall-crossing `cover_path_term` cap; refund-based `W_known = 10` finalist exposure + 3-ray `+4` corner-readiness check (Fight/Halt only) + `12`-eval/frame valve.
3. `addons/main/lib/utility.sqf` + `addons/main/lib/suppression.sqf`: `Stay`/`Continue` known-enemy check before dominance (0-ray bypass when no other threat exists), exposure offset in `bcombat_evasive_cover` cache, debug decision-note fields.
4. `addons/main/lib/task.sqf`: `1.0 m` early-cover stop in `_isArrived` and `_hopArrival` for `cornerStaging` spots.
5. `addons/main/lib/corner.sqf`: shared `bcombat_fnc_corner_unit_allowed` predicate and `[0, 0.2 s]` staggered `guardAt`.
6. One short read-only Altis geometry probe (reusing `docs/research/probes/real_ground/survey.sqf` on Sofia, Kalochori, Kavala) run first to verify `"Static"` vs `nearestTerrainObjects` house coverage, eave widths, slab heights, and solve milliseconds before locking constants.

**Explicitly left out of Step 1:**
- 6-ray unknown-direction arc scoring across all cover candidates (Step 2, the general worth-of-a-place pass).
- L-shaped house cutout snapping (requires `hop_boxes_clear` changes).
- Voluntary `position.sqf` `_slots` expansion and blind-hold relocation to corners.
- Raising `bcombat_halt_radius` toward `20 m` (separate trial after candidates work).
- Watching-corner sector queries (owned by `corner.sqf`; plugged into Step 1's readiness hook once built).
- Low-top routine, doorway hops, intact civilian vehicles, and `bcombat_corner_aim` (stays off).

### Tests

Verify with all three tiers (`hemtt check && hemtt build --no-bin`, `python3 tools/run_tests.py self-test`, and one pass of `python3 tools/run_tests.py --hc -j auto` per maintainer decision 39, with `10/10` repeats on the new live test per `tools/AGENTS.md`):

- Update `tools/test_harness/bcombat_test.VR/tests/test_settings_init.sqf` (`88` settings, `_dev = ["bcombat_dev_cover"]`).
- Add `tools/test_harness/bcombat_test.VR/tests/test_cover_corners.sqf` (verified free ground via `tools/ground_map.py --free`, registered in `initServer.sqf`, `DEFAULT_TEST_WEIGHTS`, and `shard_plan.json` via `shard-plan --write`):
  - switch-off parity (`bcombat_dev_cover = false`);
  - enterable house (`Land_i_House_Small_02_V1_F` and height-0 `Land_i_House_Small_01_V1_F`): generates exterior `_kind = 2` and interior `_kind = 1`, exterior sits outside `"Geometry"` box and passes `route_on_ground`, soldier reaches and holds the exterior corner on height-0 `Land_i_House_Small_01_V1_F`;
  - `0°` and `45°` house orientations both keep `>= 1.0 m` shadow depth, arrive within `2.2 m` of `anchor` (even when approaching along the covered wall), and receive a `corner.sqf` offer;
  - `8 m` wall approached from middle: Fight picks free end, Evade keeps middle; joined two-wall seam fails 1-ray filter (`0` bonus); crate-blocked corner gets `0` bonus;
  - low sandbag wall (`+15`) still beats blind tall corner (`+4`) at equal distance when unflanked;
  - personal and squadmate-only flanker vetoes exposed corner and picks opposite house corner or interior; unperceived, other-squad, undated, expired (`> 30 s`), and `ignoreTarget` flankers have zero effect; unmeasured finalist #5 cannot beat #1–4 (`sum(terms) == score`);
  - two squadmates at one house take opposite corners cleanly;
  - hard gates: `HOLD` waypoint clipping `P_out` withholds bonus; `PATH` lock, foreign `STOP`, `bcombat_garrisoned` never move; unflanked unlocked indoor soldier stays inside.
- Add an HC locality case in `tools/test_harness/bcombat_test.VR/tests/test_hc_locality.sqf` proving `bcombat_squad_threats_cache` clears on transfer and remote `targetKnowledge` is never read.

### The scene, the figure it must move, and harm written before the run

- **Controlled lanes first:** Add `tools/test_harness/bcombat_test.VR/bench/bench_cover_corners.sqf` (24 mirrored lanes/scene, 3 repeats: `0°` and `45°` enterable house, `8 m` mid-wall, two-man squad at one house, flanked corner with squad-known enemy) plus regression `bench_corner` (3 repeats, verifying low-wall and fence controls stay clean).
- **Primary real-ground fight scene:** `bench_teamfight_altis` (`--world Altis`, Sofia 24v24, `altis_village_24v24_w` and `_e`, 20 mirrored pairs at 60 FPS: `python3 tools/run_tests.py ab --base . --head . --head-setting bcombat_dev_cover=true --world Altis -k bench_teamfight_altis --randomize-order --order-seed 1 --repeat 10`), plus `bench_teamfight` (VR broken ground and village, 20 pairs) as an open-ground regression check.
- **Figure it must move (pre-registered):**
  - On `bench_cover_corners` (24 lanes): share of holds starting within `2.2 m` of a working corner rises to **`>= 70%`** on the enterable-house and `8 m` mid-wall lanes, with hits dealt rising (`95% CI > 0`).
  - On `bench_teamfight_altis` (Sofia, 20 pairs): **share of holds offered a corner** (`corner offer` won / holds that looked in `action_records.py`, baseline **`11%`** in `docs/plans/release_1_30.md`) rises by at least **`+8 percentage points`** (`11% → >= 19%`, `95% paired CI > 0`), with seated holds and turns with a round rising alongside it. *(Realistic ceiling before the watching corner ships: `docs/research/holds_and_places.md` showed 84% of Altis village holds have a second building screening the enemy's remembered place, so direct-line offers cannot exceed `~25–30%` until watching corners land; this disagrees with expecting town-wide corner fighting from candidate generation alone.)*
- **Harm criteria (written before the run—stop or revise if breached):**
  - *Corner safety:* `BTF_ACTEFF` open-to-knowing-enemies share at landing or `+3 s` rises `> +2 pp` (`95% CI > 0`), or hits taken during cover runs (`CLOSE.hits`) rise `> +15%` (`95% CI > 0`).
  - *Survival & mission health (20 pairs):* survivors down `> 4 pp` (`95% CI < 0`), dead per fight up `> 2.5` of 48 (`95% CI > 0`), or VR panel crossing shelf floors (attackers alive `-0.083` broken ground / `-0.14` village, defenders `-0.071` / `-0.099`, sustained stops `+0.021` / `+0.018`).
  - *Delivery & crowding:* arrival rate down `> 4 pp`, median `near2` or `tHold` slower `> 0.3 s`, or abandoned cover moves up `> +5 pp` alongside rising `< 0.6 m` close pairs.
  - *Cost & cleanliness:* `simWall < 0.98`, `fpsMean` down `> 3 fps`, `ftP99` up `> 5 ms`, Altis fresh solve up `> +2.0 ms`, or any RPT script error/warning.

---

## 8. What would close the idea

Close (or narrow) exterior house corners and wall-end staging if any of the following survives one targeted revision:

1. **Corner-staging still loses soldiers in towns.** If arrival lands cleanly at `0.8–1.4 m` inside the edge and known squad flankers are priced, yet first-8 s hold hits or deaths still rise significantly on `bench_teamfight_altis`—and adding the 6-ray unknown arc in Step 2 fails to erase the excess hits—then staging near town corners is inherently unsafe against unplaced shooters. Close corner-staging and retain only safe middle lee faces on enterable houses plus exposure scoring.
2. **Real-map building footprints defeat placement and routing.** If the Altis survey or Sofia fights show `>= 50%` of exterior house corners rejected by eaves (`"under roof"`), slabs (`"off terrain"`), `"Geometry"` box overhangs, or exterior `DoNotPlan` traps after the `1.10 m / 1.50 m` clearance rule, close bounding-box exterior house generation (ray-marching house walls in collection is too costly for the `5–7 ms` budget).
3. **No uptake even after watching corners arrive.** If Step 1 delivers soldiers cleanly to corners yet direct-line Altis offers move by `< +4 pp` (`< 15%`), hold judgement until the watching corner lands; if **with** the watching corner combined, town corner seating and hits dealt still fail to move meaningfully, close the candidate expansion.
4. **Unboundable crowding or frame cost.** If opposite-corner offers still produce severe street crowding (spiking abandoned moves) or if combined solver + `corner_guard` cost breaks `simWall >= 0.98` / `ftP99 +5 ms` despite the 16-object total cap, 1-ray seam filter, `0.25 s` group cache, and `12`-eval/frame valve.
5. **Unfixable mission regressions.** If exterior spots pull unlocked indoor mission defenders out onto streets despite `Stay` dominance and wall-crossing guards, or breach `HOLD`/`GUARD` waypoint or player-order boundaries after a second guard pass.
