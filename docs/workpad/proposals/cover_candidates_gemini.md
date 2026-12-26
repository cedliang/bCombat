# Places to take cover on real ground: Gemini's design

**Unreviewed proposal.** Written by Gemini (neon, xhigh) on 26 December 2026, reading `master` at `bcd22aca` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** How the cover choice makes its candidates today, which kinds of place in a town never become one, designs for the outside of houses and the ends of walls, what must be scored differently, cost, missions, stages.

---

## Summary for the coordinator

**Recommendation.** Soldiers in Altis towns rarely use the corner routine because `addons/main/lib/cover.sqf` never offers the places towns are made of: enterable houses are explicitly excluded from outdoor collection, boxy non-enterable structures sample only behind their centre, and long walls keep spots in the middle and reduce every object to one candidate before finalist scoring. Do **not** fix this by reviving `bcombat_corner_aim` (moving the cover destination to the routine's `0.35 m` firing anchor), which tripled hits taken from other enemies (`docs/plans/corner_routine.md`). Instead, generate **corner-staging spots** on the outside of houses and the ends of long walls, set **`1.25 m` laterally inside the shadow edge** and `1.0 m` off the lee face. That keeps `~51°` of flank screening while waiting (avoiding the aimed-run death trap) yet lands within `bcombat_corner_catchment` (`2.2 m`), so `addons/main/lib/corner.sqf` steps him to the edge only when a turn is safe and worthwhile. Retain up to two spots per house exterior and long wall into finalists, and build behind `bcombat_dev_cover` in strict order: (0) read-only Altis geometry/cost probe, (1) exposure scoring (known squad threats + 6-ray unknown arc), (2) exterior house and wall-end candidates, (3) a 4-ray corner-readiness bonus for Fight/Halt only.

**Where I disagree with `docs/workpad/workplan.md`.** First, the seating design still calls for aiming the cover destination at the routine's anchor; `docs/plans/corner_routine.md` already refuted landing `0.35 m` inside an edge. Second, the proposed next round puts look-for-information ahead of exposure and omits town candidate generation altogether; looking more often from places where only 11% of Altis holds have an edge cannot reach the squad-in-town goal.

**Three things most likely to go wrong:**
1. **Dying at corners again** if exterior corners or corner bonuses ship before exposure scoring or leak into heavy-fire Evade choices.
2. **Real-map geometry mismatches** — L-shaped house bounding boxes, roof eaves tripping `hop.sqf`'s `"under roof"` refusal, raised slabs tripping `"off terrain"`, and joined wall seams mistaken for open ends.
3. **100-soldier cost and crowding** — simultaneous town solves spiking frames, tripled seated holds amplifying `bcombat_fnc_corner_guard`'s 5 Hz ray load, and squadmates colliding on shared approaches around one house corner.

---

## 1. How candidates are made today

Cover selection runs synchronously through `addons/main/lib/utility.sqf` (`bcombat_fnc_cover_situation`, `bcombat_fnc_cover_held`, `bcombat_fnc_cover_pool`, `bcombat_fnc_cover_choose`) and `addons/main/lib/cover.sqf` (`bcombat_fnc_find_cover_pos`, `bcombat_fnc_cover_collect`, `bcombat_fnc_building_position_eval`, `bcombat_fnc_cover_eval_outdoor`, `bcombat_fnc_cover_find_defilade`, `bcombat_fnc_cover_evaluate`). Callers are reactive cover (`bcombat_fnc_evasive_cover` in `addons/main/lib/suppression.sqf`), Halt Cover (`bcombat_fnc_halt_try` in `addons/main/lib/halt.sqf`), experimental Contact Cover (`bcombat_fnc_contact_try` in `addons/main/lib/contact.sqf`), and voluntary positioning (`bcombat_fnc_position_moves` in `addons/main/lib/position.sqf`, which bypasses cheap scoring and per-object reduction via raw `_slots` mode).

| Step | Function & file | Bounds & caps | Spots per object | Thrown away early, and why |
| --- | --- | --- | --- | --- |
| **0. Pre-collection gates & radii** | `bcombat_fnc_evasive_cover` (`suppression.sqf`), `bcombat_fnc_cover_pool` & `bcombat_fnc_cover_choose` (`utility.sqf`), `bcombat_fnc_halt_try` (`halt.sqf`) | Defaults `bcombat_cover_radius = [40, 25]` m (`config.sqf`: outdoor, building). Incoming motion (`>= 1.5 m/s`): capped to `14 + 26 * drive` m. Incoming without anchor: `<= 5 m` outdoor, **`0 m` buildings**. Halt: `min(gap + leash, 10) + 5` (max `15 m`), leash `8 m` member / `6 m` leader (`bcombat_halt_radius`). Contact: `15 m` search, `3–10 m` travel. | Held options: `Stay` (1), `Continue` (1 if planned dest `1.2–8 m`, or `<= 10 m` on own contact leg). | 1 s protected `Stay`/`Continue` cache (`suppression.sqf`); `Stay`/`Continue >= bcombat_fnc_cover_move_bound` (`63` Evade drive 0, up to `74` Fight drive 1) skips collection entirely; destination requests vetoed immediately by `bcombat_fnc_unit_in_cover` (`close_cover_probe` at `0.60 m`, hit `<= 3 m` or inside a `House` bbox). |
| **1. Enterable houses (interior only)** | `bcombat_fnc_cover_collect`, `bcombat_fnc_building_position_eval` (`cover.sqf`) | `nearestObjects ["House", _r2]` where `alive` and `buildingPos 0 != [0,0,0]`. Capped at **nearest 4 houses**. | All `_building buildingPos -1` (raw `_slots` mode samples up to 6). Retains **best 1**, plus **best `"low"` slot** if best was `"full"` (**max 2 finalists/house**, 8 total). | Outside `_area` (`HOLD`/`SENTRY`/`GUARD` or halt slot leash); `< 1.2 m` or `> _maxTravel`; reserved (`< 1.73 m` 3D); occupied (`< 1.5 m` 3D); fails `0.85 m` protection (`close_cover_probe` when `_maxTravel > 0`, else full `is_hard_occluded`); `score <= 0`. Vertical penalty is `4.0 * deltaZ` (vs `0.5` outdoors) and no `+8` approach bonus. |
| **2. Outdoor hard objects** | `bcombat_fnc_cover_collect`, `bcombat_fnc_cover_eval_outdoor` (`cover.sqf`) | Deduplicated union (`pushBackUnique`) within `_r1`: `nearestTerrainObjects` (`ROCK, ROCKS, WALL, FENCE, TREE, SMALL TREE, HIDE`, `damage < 1`); `nearObjects ["Static"]` (alive, **explicitly excludes enterable `House`**); `nearestObjects ["LandVehicle","Air"]` (`!alive`, wrecks only); `nearObjects ["ThingX"]` (excl. weapon holders). Sorted by 3D `distanceSqr` to unit, capped at **nearest 16 objects** (`_slots` mode: 4 nearest + 12 stepped). | **Elongated** (`maxDim >= 2 m`, aspect `>= 2`): lee offset `hy + 0.85 m`, `_endMargin = 0.55 m` (`< 5 m`) or **`1.5 m` (`>= 5 m`)**; up to **4 spots** (`_anchorX`, `_anchorX ± 2 m` if `>= 3 m`, plus `_endASL` off far end if anchored; `_slots` mode adds centre + both ends on `>= 5 m`). **Non-elongated**: **1** (`< 2.5 m`) or **3** (`>= 2.5 m`: `0°, ±30°` behind centre, `_boxExit` clamped to `[0.25, 8.0] + 0.85 m`). **Reduces to 1 winner per object** (max 16 finalists). | **Before spot generation:** `FireGeometry` (fallback visual) bbox dim `<= 0.05 m`, `_bottomClearance > 0.6 m`, `_exposedHeight < 0.65 m` or `>= 30 m`, thin elongated `< 0.12 m`, small non-elongated `< 0.30 × 0.45 m`, `\bush\` model when unanchored. **Per spot:** water, `surfaceNormal Z < 0.70`, outside `_area`, `< 1.2 m` 2D or `> _maxTravel` 3D, reserved, occupied, fails `cover_pos_clear` (2 × 0.9 m GEOM rays at `+0.60 m`), fails `0.60 m` hard occlusion (soft VIEW fallback skipped when `_maxTravel > 0`), `score <= 0`. **Reduction discards all non-winning slots on the same object** before route/engage checks. |
| **3. Soft bushes** | `bcombat_fnc_cover_collect` (`cover.sqf`) | Only when `_maxTravel == 0`, `_hasAnchor`, and `_bestScore < 18`. `nearestTerrainObjects ["BUSH", _r1 min 20]`, capped at **6 bushes**. | 1–3 spots; **1 winner/bush**. | Skipped on all incoming reactions (`_maxTravel > 0`) and whenever any hard cover scored `>= 18`. |
| **4. Terrain defilade** | `bcombat_fnc_cover_find_defilade` (`cover.sqf`) | Only when `!_obstaclesOnly`, `_hasAnchor`, and `_bestScore < 30`. | **8 fixed radial samples** away from threat: `[0, ±45, ±90]` at `9 m min _r1`, `[0, ±60]` at `14 m min _r1`. **Max 1 finalist**. | Skipped if `< 4 m`, `> _maxTravel`, fails `terrainIntersectASL` at `0.60 m`, water, `surfaceNormal Z < 0.75`, `_area`, reserved, occupied, `cover_pos_clear`, `score <= 0`. |
| **5. Finalist pricing & selection** | `bcombat_fnc_cover_evaluate` (`cover.sqf`), `bcombat_fnc_cover_choose` (`utility.sqf`) | Cheap score: `base (18/45/55) + bonus (0/8/10) - travel - 1.5*max(0, travel-14)[incoming] + direction - vertical - slot`. Optimistic upper bound orders finalists. Budgets: **4 route checks** (`bcombat_cover_path_finalists`, up to 6 FIRE rays each, skipped `< 3 m`, `+0.6/m` sheltered) and **4 engage checks** (`bcombat_cover_fight_finalists`, Fight/Hold only, 2D lane-blocker filter + up to 2 stances × [1 FIRE + 1 VIEW], `+15` low / `+5` full). | All finalists enter; early exit when `bound < _best`. Unmeasured keep `0` bonus. | Contact Cover drops finalists without a clear `engage` stance (`utility.sqf:505`). Smoke enters only after cover selection (`bcombat_fnc_cover_smoke_option`). |
| **6. Post-choice corner aim** | `bcombat_fnc_corner_aim` (`corner.sqf`), called in `bcombat_fnc_task_set` (`task.sqf:338`) | **Off (`bcombat_corner_aim = false`).** When enabled: 1 soldier/frame, `3 m` catchment, skips `kind == 1` (buildings), contact, and voluntary position moves. | Rewrites winning destination to corner anchor (`0.35 m` inside edge, `1.3–1.9 m` standoff). | Bypassed comparison and exposure scoring completely; disabled after costing men in fights (`docs/plans/corner_routine.md`). |

---

## 2. Town places that never become candidates

Ranked by how often they occur in semi-dense towns, grounded in `docs/research/holds_and_places.md` (Altis village, 2,025/2,138 holds) and `docs/research/probes/real_ground/README.md` (Sofia, Kalochori, Kavala).

1. **Ends, openings, and gateways of long walls and compound-wall chains (missed or discarded before finalists).**
   - *Frequency:* Walls and fences account for **54% of Altis holds** (`1,089 / 2,025`) and **51% of measured cover ends** (`255 / 496`, `holds_and_places.md`). In Sofia, Kalochori, and Kavala, **34–49%** of chosen covers had no edge within `1.6 m` (`real_ground/README.md`).
   - *Why missed:* On walls `>= 5 m`, `bcombat_fnc_cover_eval_outdoor` generates only `_anchorX` and `_anchorX ± 2 m` (`cover.sqf:667–674`), never sampling the ends when approaching near the middle; `_endMargin = 1.5 m` sets spots back; one-point-per-object reduction drops the end whenever the middle is closer; and small clutter (`ThingX`, poles, wire fences) steals slots in the 16-object cap before dimension filtering, pushing out the end segment of a multi-wall chain.
   - *What it needs:* Explicit end-staging spots on walls `>= 3 m`, keeping up to 2 spots (middle + end-staging) per long wall into finalists, a seam check so joined wall segments are not mistaken for free ends, and pre-cap dimension filtering of tiny clutter.

2. **Outside corners and exterior lee faces of enterable houses.**
   - *Frequency:* Houses already account for **19% of Altis holds** (`391 / 2,025`) and **12% of cover ends** (`61 / 496`, `holds_and_places.md`) despite having zero exterior candidates; `real_ground/README.md` records **7–19%** of chosen town covers inside buildings and **21–28%** under a roof (**43–50%** of next covers toward the enemy). In any Altis street, enterable houses are the single most abundant tall, fightable corner geometry.
   - *Why missed:* `bcombat_fnc_cover_collect` explicitly bans them from `_hardObjs` (`!(_x isKindOf "House") || { ((_x buildingPos 0) select 0) == 0 }`, `cover.sqf:1059`) and omits `"HOUSE"` from `nearestTerrainObjects` (`cover.sqf:1054`). They only enter `bcombat_fnc_building_position_eval` for interior `buildingPos` slots (capped at 4 within `25 m`, `0 m` when unanchored under fire).
   - *What it needs:* A geometry-only exterior sampler (lee face + two silhouette corner-staging spots + inward wall-snap ray) competing in the same finalist pool as interior slots.

3. **Exterior corners of non-enterable buildings, sheds, kiosks, ruins, bunkers, and large containers.**
   - *Frequency:* Containers (`54 / 2,025`, 2.7%) plus non-enterable static structures/other objects (`134 / 2,025`, 6.6%) in `holds_and_places.md`, where **62 of 109** measured Altis corners had a second face `>= 1.5 m` deep.
   - *Why missed:* Most have aspect ratio `< 2.0`, so they fall into the non-elongated radial branch (`cover.sqf:698–733`), which only probes `[0°, ±30°]` behind the object's centre — missing the flanking corners — and clamps `_boxExit` to `8.0 m` (`cover.sqf:727`), placing points *inside* structures wider than `16 m`. Also `nearestTerrainObjects` at `cover.sqf:1054` omits map terrain types (`BUILDING, RUIN, BUNKER, CHURCH, CHAPEL, FUELSTATION, BUSSTOP, VIEW-TOWER, FORTRESS`) that `bcombat_hop_terrain_box_types` (`hop.sqf:145–151`) explicitly tracks (**unverified** which Altis map buildings lack `Static` class inheritance and therefore miss `nearObjects ["Static"]`; check in Stage 0).
   - *What it needs:* Route all tall boxy structures (`_maxDim >= 3.5 m`, `_minDim >= 1.5 m`, `_exposedHeight >= 1.4 m`) through the exterior-house generator (removing the `8 m` clamp) and add structural terrain types to collection.

4. **Inner L-corners, recessed porches, wall-to-house junctions, and alley mouths.**
   - *Frequency:* Not separately counted in existing logs (**unverified** prevalence); `holds_and_places.md` shows **82–85%** of town holds are behind standing-height cover and **84%** have secondary buildings/walls screening the primary threat, typical of walled yards and L-shaped Altis houses (`Land_i_House_Big_01_V1_F`, shops, villas).
   - *Why missed:* `boundingBoxReal` wraps an L-shape in its outer rectangle, pushing candidates out onto the street instead of into the recessed wall/porch; single-object generation never identifies alley mouths or wall-house joins.
   - *What it needs:* Inward `FIRE` ray-snapping onto actual house walls (pulling candidates into L-recesses when clear of roof/slabs) and unknown-arc scoring that naturally rewards recessed angles and alleys once candidates land there.

5. **Intact parked civilian vehicles (unoccupied, stationary).**
   - *Frequency:* Vehicles and wrecks make up **9.5% of Altis holds** (`192 / 2,025`) and **15.5% of cover ends** (`77 / 496`, `holds_and_places.md`, from map wrecks).
   - *Why missed:* `cover_collect:1065` collects only `!alive _x`.
   - *What it needs:* **Keep excluded for now.** Intact cars can be driven away by players/AI, explode on hits, and `holds_and_places.md` confirms shots pass underneath a car's clearance (`0.30 m`). Wrecks (`!alive` or `HIDE`) already qualify.

6. **Low barriers (`< 0.65 m`), crumbled wall ends, and roadside ditches/berms beside mediocre cover.**
   - *Frequency:* Low tops are **8–9%** of Altis holds (`holds_and_places.md`) and **12–17%** of chosen town covers can be fired over (`real_ground/README.md`).
   - *Why missed:* Objects `< 0.65 m` are rejected (`cover.sqf:635`), and `bcombat_fnc_cover_find_defilade` runs only when `_bestScore < 30` (`cover.sqf:1113`).
   - *What it needs:* Keep the `0.65 m` minimum so soldiers are not lured into prone-blind holds (where ordinary holds are prone without a line 59% of the time, `workplan.md`), and leave low-top shooting to the future low-top routine rather than distorting corner candidates.

7. **Enterable houses beyond the nearest 4 (or 25–40 m away).**
   - *Frequency:* Dense town blocks (Kavala, Sofia) often place 4 tiny sheds or rear houses within `25 m`, capping out a better house `15–30 m` away (`cover.sqf:1010`).
   - *What it needs:* Decouple exterior house candidates (outdoor radius `_r1`, separate 4–6 house quota) from interior `buildingPos` entry (keep nearest 4 within `_r2`, since walking >25 m into a house takes >20 s).

---

## 3. Design for the outside of houses

### Which structures qualify (no object names)

Collect nearby houses and large boxy structures in a dedicated exterior-structure pass inside `bcombat_fnc_cover_collect` (within `_r1 min _maxTravel` when `_maxTravel > 0`, else `_r1`):
- All `alive` `House` objects returned by `nearestObjects [_p, ["House"], _r1]` (both enterable and non-enterable!), plus any object from `nearObjects ["Static", _r1]` or structural `nearestTerrainObjects` (`"BUILDING", "RUIN", "BUNKER", "CHURCH", "CHAPEL", "FUELSTATION", "BUSSTOP"`) whose `boundingBoxReal [_obj, "FireGeometry"]` (fallback `boundingBoxReal _obj`, as in `cover.sqf:608–624`) has `_maxDim >= 3.5 m`, `_minDim >= 1.5 m`, `_exposedHeight >= 1.4 m`, and is not a `\bush\` model.
- Check `_bottomClearance <= 0.6 m` against the terrain under the candidate spot (not only at object centre, fixing false rejections of houses built into steep Altis hillsides where `cover.sqf:631–635` checks `_cx, _cy`).
- Sort by 2D distance to the bounding box's nearest surface (approximately `(unit distance2D center) - 0.5 * maxDim`, so a `16 m` house `3 m` away is not outranked by a `3 m` shack `6 m` away!) and cap at the **nearest 4 structures** (expanding to 6 only when fewer than 12 non-house outdoor objects exist).

### Where the spots are, and how they are found without object names

Take the horizontal footprint of the `FireGeometry` bounding box as 4 world corners $C_0..C_3$ via `modelToWorldWorld` (engine commands already used in `cover.sqf:629–630`). Let $\hat{f}$ be the 2D unit vector from the box centre toward `_threatASL` (or toward `_unitASL` when `!_hasAnchor`). Each of the 4 box edges $e_k$ has an outward horizontal unit normal $\hat{n}_k$ (away from the box centre).

1. **Identify lee faces and silhouette corners (pure vector geometry):**
   - Edge $e_k$ is a **lee face** if $\hat{n}_k \cdot \hat{f} < -0.21$ (`> ~12°` away from threat). A rectangle always has either **1 lee face** (square-on) or **2 lee faces** (diagonal).
   - The **two silhouette corners** $C_L, C_R$ are the two ends of the lee side(s) bordering the non-lee (lit or grazing) faces:
     - With 1 lee face: its left and right endpoints.
     - With 2 lee faces meeting at the rear apex: the outer endpoint of each lee face (NOT the rear apex!).
2. **Generate at most 3 exterior spots per house (deduplicated at `1.2 m`):**
   - **Safe lee spot (1):** On the lee face nearest `_unitASL`, project `_unitASL` onto the edge, clamp `1.5 m` inside both endpoints (or midpoint if edge `< 3 m`), and offset outward by `d_wall = 1.0 m` along $\hat{n}_{\text{lee}}$.
   - **Left and right corner-staging spots (up to 2):** At each silhouette corner $C$ and its attached lee face (inward unit tangent $\hat{u}_{\text{in}}$ along the face away from $C$, outward normal $\hat{n}_{\text{lee}}$), let $\hat{s}_{\text{in}}$ be the unit vector perpendicular to $\hat{f}$ pointing into the building's shadow ($\hat{u}_{\text{in}} \cdot \hat{s}_{\text{in}} > 0$). Skip the corner if $\hat{u}_{\text{in}} \cdot \hat{s}_{\text{in}} < 0.35$ (face steeper than `~70°` to threat, where the other lee face is nearly square-on).
     - To keep a **consistent lateral shadow depth $d_{\text{shadow}} = 1.25\text{ m}$** at **wall clearance $d_{\text{wall}} = 1.0\text{ m}$** across all house orientations (preventing a 45°-rotated house from placing the soldier only `0.17 m` inside the shadow edge!):
       $$t = \frac{d_{\text{shadow}} - d_{\text{wall}} (\hat{n}_{\text{lee}} \cdot \hat{s}_{\text{in}})}{\hat{u}_{\text{in}} \cdot \hat{s}_{\text{in}}}$$
       Clamp $t$ to $[0.6,\ L_{\text{face}} - 0.6]$ (if $L_{\text{face}} < 1.2$, use midpoint). Candidate is $C + t\,\hat{u}_{\text{in}} + d_{\text{wall}}\,\hat{n}_{\text{lee}}$, with Z set to `getTerrainHeightASL`.
     - Check at `0°` (square-on): $t = 1.25\text{ m}$, `1.0 m` off wall, `~0.95 m` from `corner.sqf`'s anchor (`0.35 m` inside, `1.3 m` standoff), flank protection angle `51°`.
     - Check at `45°` (diagonal): $t = 2.77\text{ m}$ along the slanted face, `1.0 m` off wall, `1.25 m` laterally inside shadow, `~1.28 m` from `corner.sqf`'s anchor — well inside `bcombat_corner_catchment = 2.2 m`!
   - **Tag** corner-staging candidates with `[side ("L"/"R"), approxEdgeASL]` in lightweight metadata so Stage 3's corner-readiness check needs zero scanning.
3. **Ray-snap for L-shaped houses, porches, and eaves (no class names):**
   - After cheap zero-ray filters (water, `surfaceNormal Z >= 0.70`, `_area`, travel `1.2 m.._maxTravel`, reserved, occupied), cast the normal `0.60 m` protection `FIRE` ray (`bcombat_fnc_cover_destination_protected`).
   - If that ray hits `_obj` at `<= 1.6 m`, the wall is right there — **no snap ray needed**!
   - If it misses `_obj` (or hits `> 1.6 m` away, as in an L-shape cutout or porch recess), cast **1 inward `FIRE` ray** along $-\hat{n}_{\text{lee}}$ from `cand + 0.9 m` up to `min(6 m, 0.6 * dim)`: if it hits `_obj` at distance `d > 1.5 m`, snap the spot inward to `hitPos + 1.0 * n_lee` (terrain Z) and re-check `0.60 m` protection; if it misses `_obj`, discard (empty AABB cutout).
   - Verify `cover_pos_clear` (2 GEOM rays), `1.35 m` height, and `+8` approach (only if the 1 m approach point does not fall inside `_obj`'s Geometry box, `reachable_cover.md`).
   - **Note on overhangs & slabs:** Setting `d_wall = 1.0 m` clears typical roof eaves so spots stay outdoors (`not under roof`, required by `hop.sqf:279–289` and `route.sqf:54–59`) and on terrain (`abs(z - terrainZ) <= 0.35`, required by `hop.sqf:275` and `step.sqf:139`). Typical Altis eave widths and porch slab footprints are **unverified** and must be checked in Stage 0.

### Ray cost per house

- Per house: at most 3 spots (typically 2–2.5 after `1.2 m` deduplication and zero-ray filters).
- Per surviving spot: `2` GEOM (`cover_pos_clear`) + `1–2` FIRE (protection) + `1` FIRE (`+8` approach, incoming only) + `0–1` FIRE (conditional L-shape snap) = **`4–6` rays/spot → `8–15` rays per house** (fewer than an elongated wall's 4 slots today!).

### How inside positions and outside positions compete

- **Same finalist pool, same `bcombat_fnc_cover_score` units, same exposure and engagement stage.**
- Each house can contribute up to **2 interior finalists** (best overall + best `"low"` window, as today in `cover.sqf:1042`) AND up to **2 exterior finalists** (best safe lee + best corner-staging if `>= 1.0 m` apart).
- Why they balance naturally without class hacks:
  - **Under incoming fire (`_maxTravel > 0`), single/narrow threat direction:** Exterior gets `+8` sheltered approach (interior gets `0`), shorter travel, `0.5 * deltaZ` (vs `4.0 * deltaZ` for upper floors), and direct hop delivery in `2–5 s` (vs `17–22 s` for Arma's `doMove` through house doors, `bench_doorway` in `workplan.md` / `real_ground/README.md`). Exterior wins cleanly.
  - **Under crossfire (known threats on two+ flanks) or rear fire:** Exterior pays `-8` to `-14` pts in exposure (`E_known` + `E_arc`), while a ground-floor interior room pays `0` (`360°` walls) — interior wins when the street is untenable.
  - **Calm Fight / Halt (`_maxTravel == 0`):** The `+8` approach bonus is off for both; a ground-floor interior window with direct LOS (`+15` Fight engage, `0` exposure) competes directly with an exterior corner-staging spot (`+6` corner-readiness, `-1.5` arc), letting soldiers split between windows and outside corners naturally.
  - *Check in Stage 2:* If reactive soldiers still pick slow 20 s interior entries too often under moderate flanking, add a small `-4 pt` indoor-entry delay penalty under incoming fire only (reflecting measured `bench_doorway` entry time), never blocking indoor entry when flanked.

---

## 4. Design for the ends of walls and fences

### Candidate generation changes (`bcombat_fnc_cover_eval_outdoor`)

1. **Clean up object selection before the 16-object cap (`cover_collect:1051–1075`):** Pre-filter `ThingX` and tiny terrain objects using zero-ray `boundingBoxReal` checks (`_exposedHeight >= 0.65`, `_minDim >= 0.12`) before truncating `_hardList`. Reduce the non-house outdoor cap from 16 to **12** when 4 exterior houses are evaluated, keeping total outdoor objects evaluated at `16`.
2. **Generate both middle and end-staging spots on elongated walls (`_maxDim >= 3.0 m`):**
   - **Middle/safe spot:** Keep `_anchorX` (clamped `1.5 m` in on `>= 5 m` walls, `0.65 m` on `3–4.9 m` walls). Only evaluate the squad-sharing offsets `_anchorX ± 2.0 m` if `_anchorX` is reserved or occupied — saving `~7–10` rays per uncrowded wall.
   - **End-staging spots (up to 2, on walls `>= 4.0 m`):** Place each `t` inward from the wall's left/right bounding-box end using the same slant-aware shadow formula ($d_{\text{shadow}} = 1.25\text{ m}$, $d_{\text{wall}} = 0.85\text{ m}$, clamped to `[0.6, halfLen]`). Deduplicate against `_anchorX` at `1.0 m`. Tag with `[side, approxEdgeASL]`.
   - **Restrict `_endASL` (`cover.sqf:677–682`):** Only generate the off-the-short-end spot when incoming fire runs within `45°` of the wall's long axis (true enfilade); otherwise it wastes rays on a narrow exposed point.
   - **Retain up to 2 spots per elongated wall into `_finalists`:** best middle/safe spot + best tagged end-staging spot (if `>= 1.0 m` apart). This solves *both* halves of the same-object reduction bug noted in `docs/research/reachable_cover.md` and `docs/workpad/proposals/exposure_term_gemini.md`: approaching near an exposed end still preserves the safe middle, and approaching near the blind middle still preserves the fightable end.
3. **Real-map walls vs fences (no class names):**
   - Wire/chainlink fences fail `FIRE` occlusion automatically (`bench_corner.sqf` / `corner_routine.md`), slatted wooden fences fail `1.1 m` / `1.35 m` or leak exposure rays, and crumbled/sloping stone-wall ends (`workplan.md` Q10) fail `1.1 m` kneeling protection at the end-staging check and fall back to the intact wall middle.
   - **Joined wall seams (`Land_City_8m_F` chains, `reachable_cover.md` where 62 of 67 Altis end promotions hit adjacent obstacles):** Detected at the finalist corner-readiness check (1 GEOM step-out ray + 1 FIRE line ray from `0.45 m` past the end), costing zero extra rays during collection. A seam receives `0` corner bonus and loses to the wall middle.

### When an end is better than the middle, and when it is worse

| Condition | Better spot | Why |
| --- | --- | --- |
| **Tall solid wall (`>= 1.35 m`), Fight/Halt/Voluntary intent, free edge with clear sightline, unflanked** | **End-staging** | Middle is 100% blind (`holds_and_places.md`). End-staging (`1.25 m` inside) retains `~51°` flank cover while putting him inside `bcombat_corner_catchment` (`2.2 m`) so `corner.sqf` fights (`+50%` hits dealt, `corner_routine.md`). |
| **Low wall (`0.65–1.1 m`) with clear over-the-top shot (`+15` Fight engage)** | **Middle** | Already shoots over the top without sacrificing horizontal arc (`bench_corner` low-wall control). Corner routine requires `1.1 m` kneeling cover anyway (`corner.sqf:55`). |
| **Heavy fire / hit / close pass (`intent == "evade"`) or known flanker on the open side** | **Middle** | Survival outranks fighting (`bcombat_fnc_cover_reactive_intent`). Middle screens `±65°..±78°`; known flanker penalises the open end and zeros corner bonus. |
| **Joined wall seam, crate/bush blocking step-out, or building across street blocking sightline** | **Middle (or nearer)** | Corner-hope check returns `0`; moving to a dead end loses arc and adds travel for zero firing value. |
| **Short wall (`< 3.5 m`)** | **Middle (is both)** | Centre is `<= 1.75 m` from both ends (already inside `2.2 m` catchment) with maximum symmetric arc. |
| **Multiple squadmates on one long wall** | **Middle + both ends** | `1.73 m` spatial reservations (`cover_is_reserved`) and corner-room reservations (`bcombat_fnc_corner_reserve`) spread soldiers naturally along the wall without a squad planner. |

---

## 5. What must be scored differently, and build order

### Three finalist scoring additions

All three run in `bcombat_fnc_cover_evaluate` (`addons/main/lib/cover.sqf`) on bounded finalists only, leaving cheap collection free of multi-threat and sightline scans.

#### 1. Exposure at the place (known squad threats + unknown arc)

To avoid the pruning bug identified in both `exposure_term_codex.md` and `exposure_term_gemini.md` — where penalising only 4 measured finalists lets unmeasured finalist #5 win with `0` penalty — use the **refund formulation** (`exposure_term_gemini.md` §3.1): deduct maximum exposure `M = W_known (if other threats exist) + W_arc` up front (`exposurePrior = -M`), then refund non-negative `knownShelter` and `arcShelter` on up to **4 measured cover finalists** (plus `Stay`/`Continue` when needed), pruning once `S_pre <= _bestMeasured`. Net effect is strictly in `[-M, 0]`, `terms` always sum to `score`, and `bcombat_fnc_cover_move_bound` stays sound.

- **Known squad threats (`E_known`, cap `W_known = 12` pts):**
  - Read living local squadmates (`bcombat_fnc_squad_eyes` in `blind_hold.sqf`) using `_unit targets [true, 0]` (never `targets [true, R]` until Probe 1 confirms it does not filter by true distance) and each member's `targetKnowledge`, cached machine-locally on `group _unit` for `0.25 s` (cleared in `bcombat_fnc_on_unit_local`).
  - Date each enemy by the youngest living local squadmate's `lastSeen` (`blind_hold.sqf`'s agreed squad-clock rule); drop undated reports (dead spotter / scripted `reveal` with no sight, preventing 360 s ghosts, `holds_and_places.md`), `ignoreTarget` (`select 7`), non-hostile perceived side, and fixes failing `bcombat_fnc_anchor_from_knowledge` or older than `45 s`. *(Charter note: checking `alive _e` matches existing `bcombat_fnc_perceived_contact` in `geometry.sqf:103`; strictly, it reads ground-truth life of unseen enemies, so keep it aligned with the repo's existing rule or drop it if the maintainer tightens `perceived_contact`.)*
  - Exclude the primary threat (by identity on knowledge anchor, or `12°` azimuth on fire bearing). Weight by distance (`1.0` to `120 m`, fading to `0.25` at `350 m`), age (`1.0` for `0–10 s` to tolerate Arma's 20 s sight-retest lag beyond `50 m`, fading to `0` at `45 s`), and angular error (`error / dist`). Cluster within `12°` azimuth (cap **4 clusters**), cast **1 `FIRE` ray** (`bcombat_fnc_is_hard_occluded`) per cluster at the spot's actual shelter height (`0.60` low, `0.85` building, `0.95` full kneeling, `1.35` mission-locked `UP`, `0.30` prone), and combine with diminishing returns: $E_{\text{known}} = -12 \cdot (1 - 0.35^{\sum w_i})$.
- **Unknown-direction arc (`E_arc`, cap `W_arc = 7` pts):**
  - Cast **6 short (`8 m`) `FIRE` rays** at `±25°` (weight `0.25` each), `±55°` (`0.17`), `±90°` (`0.08`) around the threat bearing, with slope-adjusted endpoint $z_{\text{end}} = \max(z_{\text{probe}},\ \text{terrainZ} + h_{\text{shelter}})$ so uniform uphill slopes stay open while reverse-slope crests block (`exposure_term_gemini.md` §2.2; **unverified** on Altis ridges — test in Stage 0). Discount a sector's unknown weight where a known enemy already falls in that sector (`exposure_term_codex.md` §3) so one flanker is not double-charged.
- **Why `12 / 7` pts (reconciling Codex's `2.5 / 1.5` and Gemini's `18 / 10`):**
  - Codex's `2.5 / 1.5` is too small once house corners and a `+6` corner bonus enter: a known flanker (`-2.0`) would fail to overturn even a `3 m` distance gap or corner bonus. Gemini's `18 / 10` risks pulling a soldier `10–12 m` across open ground under fire. At `12 / 7`: one fresh close flanker costs **`-7.8` pts** (defeating any corner bonus and justifying a `5–7 m` move to the opposite house corner, while `> 14 m` incoming travel at `-2.5/m` still blocks long open sprints), and arc difference between `1.25 m` corner-staging (`~-1.8`) and wall middle (`~-1.1`) is only `0.7` pts (vs `-4.1` for a raw `0.35 m` edge and `-7.0` for a narrow tree/pole).
- **Score `Stay` / `Continue` for known flankers:** Before `cover_choose` skips collection on `Stay` dominance, check `_threats`: if empty, zero rays and full `Stay` (`75 - 7 = 68 >= 63` Evade bound) still skips collection; if a known flanker sees `Stay`, it drops below the bound and lets a flanked holder relocate. Update `bcombat_evasive_cover` cache (`suppression.sqf:176–188`) with the cached exposure offset.

#### 2. Corner-readiness (whether a routine would work there)

Today `bcombat_fnc_cover_spot_engage_stance` tests only shooting *over* cover, so every tall house corner and blind brick wall scores `0`. Add a bounded **4-ray corner-hope check** (budget **3 finalists/solve**, descending by post-exposure bound) on finalists that:
- have `_intent in ["fight", "hold"]` (NEVER `"evade"`),
- failed direct `engage_stance` (low walls with a clear over-the-top shot keep `+15`),
- were tagged as outdoor corner-staging candidates (`kind == 2`, on terrain, not under roof),
- are for a soldier eligible for the routine (`call bcombat_fnc_corner_allowed`, `!is_player_led`, and not flanked by `E_known`), and
- whose peek-out point `P_out` (`0.45 m` past `approxEdgeASL` along the open side) lies inside `_area` and passes 2D `bcombat_fnc_cover_lane_blocked` (0 rays).

**The check (3–5 rays):** (1) `1` `GEOM` ray at `0.8 m` from staging spot to `P_out` (catches crates, posts, and joined wall seams); (2) `1` `FIRE` ray from `P_out + 0.82 m` (kneeling muzzle) to primary threat + `1` `checkVisibility` from `P_out + 1.05 m` (kneeling eye). If blocked by a distant building (`84%` of Altis holds, `holds_and_places.md`), try **1** secondary target: the freshest squad-viewed enemy from `E_known` (`+2` rays max).

- **Score:** **`+6` pts** (`bcombat_cover_corner_bonus = 6`) for a clear line to the primary threat, **`+3` pts** for a clear line to a secondary squad-viewed enemy only, **`0`** otherwise. Update `bcombat_fnc_cover_move_bound` (`utility.sqf:442`) full-cover ceiling from `+5` (`15 - 10`) to `max(5, bcombat_cover_corner_bonus)` (`+6`).
- **Why this works:** A fightable corner-staging spot (`55 + 6 - 1.8 = 59.2`) beats a blind wall middle (`55 - 1.1 = 53.9`) by `+5.3` pts (justifying `4–5 m` travel, or `8–10 m` behind a wall), ties cleanly with an unflanked low firing wall (`45 + 15 - 1.1 = 58.9`), and loses decisively to a safe middle (`53.9`) whenever flanked (`-7.8` and bonus zeroed → `45.4`) or when the sightline is blocked (`53.2`).

#### 3. The way there (approach and route truthfulness)

- **Remove false `+8` approach credit through walls (`cover.sqf:806–813`):** Withhold `+8` if the `1 m` nominal approach point lies inside the cover object's own unexpanded horizontal `Geometry` box (proved in `docs/research/reachable_cover.md`, where removing obstructed credit alongside valid alternatives raised sustained screening from `8/72` to `64/72`).
- **Keep `cover_path_term` honest around houses:** If a single `GEOM` ray (`0.8 m` high) from `_unitASL` to `_candASL` hits the cover object itself (the soldier is on the *lit* side of the house and must run around a corner), cap `cover_path_term` shelter credit to `0` so running around a building is not falsely rewarded as a "sheltered straight line through the house".
- **No `calculatePath` during selection** (`AGENTS.md` §4: 2–20 frames async; `reachable_cover.md`: full planner confirmation cost `9 ms/4 actors` with no live gain). Keep `task_move_to_cover` + `route.sqf` as the sole path executor.
- **Keep destination at `1.25 m` staging, never `0.35 m` anchor:** Re-enabling `bcombat_corner_aim` is unnecessary and harmful; once seated via `corner.sqf` from `~1 m` away (`~1.2 s` driven step), the soldier enters the `0.35 m` anchor only for an active, permitted, unflanked turn.

### Build order (so no step alone makes soldiers die at corners)

1. **Stage 0 (Probe & instrumentation, zero behaviour change):** Altis geometry audit + observer attribution of hits by primary / squad-known / unknown shooter + routine funnel metrics.
2. **Stage 1 (Exposure term on existing candidates):** Ship `E_known` + `E_arc` first. Verifies that exposure reduces flank hits without slowing arrival or cutting kills.
3. **Stage 2 (Safe candidate expansion, corner bonus = `0`):** Ship exterior houses + long-wall ends + obstructed-approach fix + clutter pre-filter. Because candidates land at safe `1.25 m` staging depth *and* exposure is already active, corner uptake rises safely without dying in holds.
4. **Stage 3 (Corner-readiness bonus `+6`):** Ship the 4-ray corner-hope check gated by Fight/Halt and `E_known`. Now soldiers actively prefer fightable corners over blind middles and dead seams.
5. **Stage 4 (Voluntary / blind-hold town repositioning):** Feed exterior house and wall-end staging spots into `cover_collect`'s `_slots` mode (`position.sqf` and future blind-hold reassessment) so calm/blind squads in towns fan out to corners without waiting for incoming fire.

*(This disagrees with `docs/workpad/workplan.md`'s ordering, which puts look-for-information ahead of exposure and omits Stage 2's candidate generation entirely. Running Stage 0 → 1 → 2 → 3 gives every squad in a town safe, reachable corners before adding information-seeking peeks on top.)*

---

## 6. Cost: rays per decision and a 100-soldier server

### Ray budget per fresh reactive Fight decision (Altis town)

| Phase | Today (`cover.sqf` on Altis streets) | Proposed design | Delta |
| --- | ---: | ---: | ---: |
| Interior houses (4 houses × ~3 valid slots) | `~24` FIRE | `~24` FIRE | `0` |
| Exterior houses (4 houses × ~2.5 valid spots × `4–6` rays) | `0` | `~40–50` (GEOM + FIRE) | `+45` |
| Outdoor non-house objects (`16` today → `12` with exterior houses; lazy wall neighbours) | `~115–145` (GEOM + FIRE) | `~70–95` (lazy `±2 m` saves `~30–40`) | `-45` |
| Finalist path (`4 × 6` max) + direct engage (`4 × 4` max) | `15–40` (typical `20`) | `15–40` (typical `20`) | `0` |
| Finalist exposure (`<= 4` finalists × `[0–4 known + 6 arc]`) | `0` | `12–40` (typical `18–24`) | `+20` |
| Finalist corner-readiness (`<= 3` Fight finalists × `3–5` rays) | `0` | `0–15` (typical `4–9`) | `+6` |
| **Total fresh Fight solve** | **`~125–180` rays (`5–7 ms`)** | **`~150–210` rays (`~6.5–8.5 ms`)** | **`~+25` rays (`~+1–2 ms`)** |

Baseline timing figures are grounded in `docs/research/probes/real_ground/README.md` (`5–7 ms` median on Sofia/Kalochori/Kavala) and `docs/research/reachable_cover.md` (`22.8 ms` per 4 fresh Altis street solves = `5.7 ms/solve`, averaging `56.6` protection + `28.5 × 2` standing-clear + `2.5 × ~5` path rays). Proposed timing is an estimate (**unverified** until Stage 0/1 profiling).

### Keeping a 100-soldier server inside frame budget

At 30 FPS (`33.3 ms`/frame), 100 soldiers cannot all run `8 ms` solves simultaneously. Four layered controls keep frame times flat:

1. **Existing cheap shields stay intact:** `bcombat_fnc_is_in_detail_range` (`predicates.sqf:45`, default `1250 m`), the `1 s` protected `Stay`/`Continue` cache (`suppression.sqf:167–189`, `1` ray), `Stay` dominance when no other squad threats exist (`0` collection rays), and the `1 s` per-soldier cover search throttle (`utility.sqf:310`).
2. **`0.25 s` machine-local squad-threat cache on `group _unit`:** When an ambush hits an 8–12 man squad in one burst, `targets [true, 0]` and the living-member `targetKnowledge` loop run once per group per `0.25 s` instead of once per soldier.
3. **Per-frame machine-local budget valves:**
   - **Voluntary / Halt / Maintenance** searches (not time-critical): admit at most **2 full solves per `diag_frameNo`** (mirroring `bcombat_corner_frame` in `corner.sqf:277`).
   - **Reactive incoming fire** (must stay synchronous so soldiers never freeze under fire): cap total finalist exposure + corner-readiness evaluations across all soldiers on the machine at **`12` finalist evaluations per `diag_frameNo`** (`~3–4 ms` max extra work in any single frame). Soldiers 1–3 in a burst get full 4-finalist scoring; soldier 4 degrades to 2 finalists (or `E_known` only); soldiers 5+ still get their immediate synchronous cover decision on cheap + path + engage scores (`exposureStatus = "frame_budget"`).
4. **Watch the downstream `corner_guard` load at 100 soldiers:** `docs/plans/corner_routine.md` measured `bcombat_fnc_corner_guard` (`corner.sqf:372`, 5 Hz per seated soldier, up to 8 enemies × 2 rays) at `5.9 ms/s` across 48 men (`28 ms/s` peak with 10 seated). If town candidates triple seated soldiers to `25–30` on a 100-soldier server, `corner_guard` alone could reach `~75–90 ms/s` (`~2.5–3 ms`/frame at 30 FPS). Mitigation alongside Stage 2: stagger initial `guardAt` across `[0, 0.2 s]` and let `bcombat_fnc_corner_viewers` reuse the `0.25 s` group threat list instead of calling `targets` + `targetKnowledge` per soldier 5 times a second.

---

## 7. What changes for missions

- **Garrisons (locked defenders):** No change to any soldier guarded by `bcombat_fnc_can_reposition` (`predicates.sqf:205–221`) — `disableAI "PATH"`, `disableAI "MOVE"`, `disableAI "ANIM"`, `stopped _unit`, foreign `doStop`, `forceSpeed 0`, or `bcombat_garrisoned` *(note: `predicates.sqf` reads `bcombat_garrisoned`; external framework setters were not read)*. All hard gates still run before `cover_collect`, at `cover_dispatch`, and every frame in `corner_judge`.
- **Unlocked soldiers placed inside buildings (Eden/Zeus without `PATH`/`doStop`):** Today an indoor soldier stays inside (`Stay = 75` via `insideHouse` in `cover.sqf:115–123`). Once exterior corners exist, an outdoor spot `4 m` outside his wall could compete if he is flanked. Two protections keep him sensible: (1) un-flanked indoor `Stay` (`75`, `0` exposure) still dominates; (2) our obstructed-approach check withholds the outdoor `+8` bonus whenever the straight line to the exterior spot cuts through the house wall he is inside, so he exits his building onto the street only when his room is genuinely compromised and the exterior spot is genuinely better.
- **Buildings a mission placed (scripted, Eden, Zeus, or modded):** Because exterior generation uses only `boundingBoxReal ["FireGeometry"]` and `FIRE`/`GEOM` rays (no class names), every vanilla, DLC, CUP/RHS, or mission-placed building works automatically. Crucially, `docs/research/probes/real_ground/README.md` (`AGENTS.md` §4) recorded that `Land_i_House_Small_01_V1_F` and `Land_i_House_Big_01_V1_F` placed at height `0` on flat ground give Arma AI **no route in or out** (`0/8` and `3/8`). Exterior house cover turns those impassable mission-placed houses into usable fighting cover instead of `DoNotPlan` traps, and likewise avoids broken attempts to enter houses with script-locked doors. Checking `_bottomClearance` at the candidate spot rather than the house centre also fixes sloped mission placements.
- **`HOLD`, `GUARD`, and `SENTRY` waypoint areas:** `bcombat_fnc_leash_area` (`movement.sqf:223–244`) and `bcombat_fnc_can_move_to_cover` (`movement.sqf:482–514`) already clip every destination to the waypoint radius (`waypointCompletionRadius`, fallback `40 m`). One new guard is required: in Stage 3's corner-readiness check, verify `P_out inArea _area` before granting the `+6` bonus so soldiers on a tight `HOLD`/`GUARD` perimeter do not pay extra points to walk to a house corner whose peek-out spot lies outside their permitted area (where `bcombat_fnc_corner_in_bounds` at `corner.sqf:252` would refuse any turn).
- **Player-led squads:** `bcombat_fnc_corner_judge` (`corner.sqf:976`) ends the corner routine for player-led squads, and Driven Movement may be turned off. Therefore, gate the `+6` corner-readiness bonus on `!([_unit] call bcombat_fnc_is_player_led) && { call bcombat_fnc_corner_allowed }` so player subordinates still benefit from exterior house cover and exposure scoring without paying for a routine they cannot run.

---

## 8. Tests, benchmark measures and stages behind a dev switch

Everything stays behind the single existing dev feature **`bcombat_dev_cover`** (`addons/main/config.sqf:981–988`, off by default, dissolved before release per `AGENTS.md` §3). Isolate sub-parts for A/B testing with script variables (`bcombat_cover_exposure`, `bcombat_cover_house_exterior`, `bcombat_cover_wall_ends`, `bcombat_cover_corner_bonus`), adding zero new CBA settings. Every test, variable, and log prefix below uses plain behaviour names with no roadmap codes.

### Stages

| Stage | Scope & script toggles | Behaviour change | Gate to proceed |
| --- | --- | --- | --- |
| **Stage 0: Altis audit & probes** | Read-only probe over Sofia, Kalochori, Kavala, Athira (house eave overhangs, slab heights, L-shape snap hits, slope bottom clearance, `Static` vs `nearestTerrainObjects` coverage of map buildings, ray/ms cost); VR probe for `targets [true, R]` distance semantics; observer v4+ hit attribution (primary / squad-known / unknown) + routine funnel summary in `teamfight_analysis.py`. | **None.** | Engine facts verified; Altis baseline corner-reach (`~11%`), eave/slab refusal rates, and baseline solve ms recorded. |
| **Stage 1: Exposure scoring** | `bcombat_dev_cover = true`, `bcombat_cover_exposure = 2` (test `1` known-only vs `2` known+arc). Adds `bcombat_fnc_squad_threats` (`0.25 s` group cache), refund-based `E_known` + `E_arc` in `cover_evaluate`, `Stay` check in `cover_choose`, cache update in `suppression.sqf`, locality clear in `unit.sqf`, `12`-eval/frame valve. | Existing candidates only. | VR suite green + HC locality green; flank hits drop on `bench_cover_exposure` and `bench_close_fight`; no arrival slowdown `> 0.3 s`, no travel-hit rise `> 15%`, `ftP99` within `+5 ms`. |
| **Stage 2: Exterior houses & wall ends** | Add `bcombat_cover_house_exterior = true`, `bcombat_cover_wall_ends = true` (`bcombat_cover_corner_bonus = 0`). Exterior house sampler (safe lee + slant-adjusted `1.25 m` corner-staging + conditional L-snap), long-wall end-staging (2 finalists/object), clutter pre-cap filter, obstructed-approach `+8` fix, `corner_viewers` group-cache reuse. | New town candidates, still scored purely on protection/travel/exposure. | VR suite green; corner offers/seats rise on Altis town scenes with **no rise** in first-8 s hold hits or doorway timeouts; `simWall >= 0.98`. |
| **Stage 3: Corner-readiness bonus** | Add `bcombat_cover_corner_bonus = 6`. Bounded 4-ray corner-hope check (budget 3/solve) on Fight/Halt/Voluntary for routine-eligible soldiers, zeroed when flanked or out of waypoint area; update `cover_move_bound`. | Soldiers actively prefer fightable corners over blind middles and dead seams. | Altis town corner-reach rises substantially (`11%` → target `>= 30%`) with higher hits dealt/hold, lower blind-hold time, no rise in hold deaths or crowding, and playtest approval on Altis. |
| **Stage 4: Voluntary & blind-hold town spread** | Expose exterior house + wall-end staging slots to `_slots` project mode (`position.sqf` and blind-hold reassessment). | Calm/blind town squads relocate to unused corners. | Separate A/B coin + Altis town squad playtest showing squad corner participation without losing orders or formation cohesion. |

### VR tests (run across all three verification tiers, plus 10× repeats for new live fixtures)

- **New `test_cover_exposure.sqf` (+ HC case in `test_hc_locality.sqf`):** Switch-off parity; own and squadmate-only flanker reversals; charter vetoes (unperceived enemy, other-squad enemy, dead/captive/incapacitated witness, expired/undated report, `ignoreTarget`); bushes/wire/soldiers give 0 arc credit; mission-locked `UP` uses `1.35 m`; unmeasured finalist #5 never beats #1–4; `sum(terms) == score`; flanked `Stay` relocates while safe `Stay` skips collection; HC transfer drops group threat cache.
- **New `test_cover_town_candidates.sqf`:** Enterable house yields both interior `buildingPos` and exterior lee/corner-staging spots; `0°` and `45°` house orientations both preserve `>= 1.0 m` lateral shadow depth; L-shaped house snaps onto real wall; `> 16 m` non-enterable structure does not place spots inside itself; `8 m` wall approached from centre keeps both middle and end-staging; joined two-wall seam gets `0` corner bonus; crate-blocked corner gets `0` bonus; Evade intent, flanked corner, player-led soldier, Driven Movement off, and tight `HOLD` waypoint clipping `P_out` all get `0` corner bonus; garrisoned (`PATH`/`doStop`/`bcombat_garrisoned`) soldiers never move; un-flanked unlocked indoor soldier stays inside.
- **Extend `test_cover_decide.sqf` & `test_settings_init.sqf`:** Synthetic budget/pruning/tie cases for exposure refund + corner-readiness ceiling (`cover_move_bound`); verify no new CBA settings added.

### Benchmark scenes and measures

- **Controlled lanes:** New `bench_cover_exposure` (mirrored flank lanes: known flanker, unknown flanker, unflanked vs flanked low wall, 4-man burst solve cost) + existing `bench_corner` and `bench_doorway` (regression controls).
- **Fights (`--base . --head . --head-setting bcombat_dev_cover=true`):** `bench_close_fight` (20 mirrored pairs), `bench_teamfight` (broken ground & village, 20 pairs), `bench_teamfight_altis`, plus a new semi-dense Altis town squad scene (`bench_town_corners`: two 8–12 man squads fighting across 2–3 blocks in Kavala and Sofia) and a 100-soldier 30 FPS cost stress run.
- **Measures to report together (decision + body delivery + harm):**
  - *Corner funnel:* share of holds starting within `2.2 m` of a working corner, share of living squad members seated during a fight, `offers → seats → turns → turns with round`, time from hold start to first round.
  - *Safety (guarding against the `bcombat_corner_aim` failure):* hits taken in first 8 s of hold split by shooter knowledge (primary / other squad-known / unknown), `BTF_ACTEFF` open-to-knowing-enemies share at arrival and `+3 s`, hits taken during runs (`action_records.py`), and total casualties both sides.
  - *Effectiveness & mission health:* hits dealt per hold, blind-hold fraction (`blindSt`), arrival rate and `near2`/`tHold` latency, interior vs exterior house share and doorway timeouts, close-pair crowding (`< 0.6 m`), sustained stops, ground gained, and edited-order compliance.
  - *Cost:* mean/p95/p99 fresh solve `ms`, rays/solve, frame-budget degradation count, `corner_guard` `ms/s`, `fpsMean`, `ftP99`, `simWall >= 0.98`, zero RPT script errors or warnings.

### Engine facts relied on (status in repository)

- **Recorded in repository:** `targetKnowledge` group sharing (0.1 m, instant, no sight time, no error ageing, 360 s expiry, heard shot sets sight time within `~50 m`, remote machine returns different record, `targetsQuery` keeps dead members' dates) — `docs/research/holds_and_places.md` & `docs/workpad/workplan.md`. Sight retest rule beyond `50 m` (`dt + 10 * moved >= 20`) — `AGENTS.md` §4 & `docs/research/sight_retest.md`. `Land_i_House_Small_01_V1_F` and `Land_i_House_Big_01_V1_F` impassable at height `0` on flat ground — `AGENTS.md` §4 & `docs/research/probes/real_ground/README.md`. `calculatePath` async 2–20 frames; no navmesh API — `AGENTS.md` §4. Ray normal accuracy on houses/walls vs fences/rocks/trees — `docs/research/holds_and_places.md`. `doMove` stops `0.5–1.0 m` short; `moveTo` ignores `< 1 m`; doorway entry takes `17–22 s` on houses (`6 s` sheds) — `docs/workpad/workplan.md` & `docs/plans/corner_routine.md`. `boundingBoxReal ["FireGeometry"]`, `modelToWorldWorld`, `lineIntersectsSurfaces` (`"FIRE"`, `"GEOM"`), `checkVisibility` — `addons/main/lib/cover.sqf`, `geometry.sqf`, `hop.sqf`.
- **Unverified (to check in Stage 0 probes):** Whether `targets [true, R]` filters by true or perceived distance (mitigated by passing `0`); which Altis map buildings lack `Static` class inheritance and require `nearestTerrainObjects`; typical Altis roof eave overhang widths and raised porch slab footprints relative to `d_wall = 1.0 m` and `hop.sqf`'s `"under roof"` / `"off terrain"` checks; slope-adjusted `8 m` arc ray false-block rate on rocky Altis ridges; `boundingBoxReal ["FireGeometry"]` fidelity on L-shaped Altis house classes; exact wall-clock cost of the proposed budget on a 100-soldier server.
