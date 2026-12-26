# Driven moves at walls: Gemini's review of the way round a corner and the ends of a run

**Unreviewed proposal.** Written by Gemini on 26 December 2026, reading `master` at `f5685622` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** Review the wall route and hop ends changes behind Dev: Body for ways a soldier could be put through or into something, and for mission compatibility.

---

## Summary for the coordinator

Ranked behavioural defects found in `review/driven_moves.diff` (`addons/main/lib/hop.sqf`, `addons/main/lib/route.sqf`) and the paired `addons/main/lib/task.sqf` route context, all active behind `bcombat_dev_body`:

1. **Uncollected obstacles outside `route_request`'s box radius let `bcombat_fnc_route_bypass` send a turning runner through solid walls.** `route_bypass` places detour corners up to the exact collection radius (`_dist / 2 + 8`) with zero margin for objects whose origins sit just beyond it, omits any turn-angle cap or outside-of-turn check, and reuses the original `_boxes` through the entire hop. Because `hop_stride_clear` checks only `_boxes` (no rays) and `hop_check` rotates forward rays onto the new leg, an uncollected wall or fence (or an inside-radius tree trunk) sitting `0.35–1.0 m` outside a corner can be crossed at `3.93 m/s`.
2. **`bcombat_fnc_hop_house_clear`'s `_past` extension skips the 2.25 m strip limit and lowers the roof check from 24 m to 1.9 m.** A run ending just outside an open doorway under open sky passes the extension right through the doorway under the lintel and ceiling, allowing a braking slide or extra stride into the house.
3. **`bcombat_fnc_hop_house_clear` leaves real surface gaps in FIRE/VIEW, thin GEOM features, cross-slopes, and multi-house overlaps.** Intermediate cross-rays test GEOM only and omit `getTerrainHeightASL` at their shoulders; longitudinal FIRE/VIEW rays are unsplit up to 9.3 m at `±0.30 m` only; downward and FIRE/VIEW checks filter exclusively for `_obj`.
4. **`bcombat_fnc_hop_stride_clear` aborts takeover hops mid-slide without settling (restoring `MOVE` over a stale spline) and truncates velocity reach to `(_from distance2D _spot) + 0.4` even when running away from `_spot` or across a wall.**
5. **Callers and dry/live checks disagree.** `hop_corner` and `hop_check` defeat the outside-to-outside box guard; takeover turns combine `_look min 0.9` with `_routeStride = false`; `route_bypass` (`0.4 m`) disagrees with `hop_probe`/`hop_check` (`1.3 m`).
6. **`bcombat_fnc_route_request`'s 3 s cache ignores changed `HOLD`/`GUARD`/`SENTRY` waypoints**, reusing bypass corners outside a tightened mission area.
7. **Partially damaged (`0 < damage < 1`) and prefix-matching damaged house variants** pass `!alive` and the model-prefix guard.

With `bcombat_dev_body` off, no behavioural change was found.

---

## 1. `route_bypass` corners near the collection boundary miss outside-radius walls and outside-of-turn obstacles

**File and function:** `addons/main/lib/route.sqf` (`bcombat_fnc_route_bypass`, `bcombat_fnc_route_request`) and `addons/main/lib/hop.sqf` (`bcombat_fnc_hop_boxes_collect`, `bcombat_fnc_hop_probe`, `bcombat_fnc_hop_stride_clear`, `bcombat_fnc_hop_check`).

**Exact condition:** `bcombat_fnc_route_request` collects `_boxes` once around `_mid = (_from + _to) / 2` with `_radius = (_from distance2D _to) / 2 + 8` using `nearestObjects` and `nearestTerrainObjects`. `bcombat_fnc_route_bypass` validates each synthetic corner `_x` (2 m outside `_obj`'s Geometry box) only with `_mid distance2D _x < _radius`, subtracting no margin for long objects whose origin sits outside `_radius` while their walls extend several metres inward. That same `_boxes` array is reused by `route_bypass`, `hop_probe` (`_request get "boxes"`), `hop_stride_clear`, `route_aim`, and `hop_check`. Additionally, `route_bypass` imposes no maximum turn angle (unlike `hop_corner`'s 75° cap) and checks only the inside corner cut (`_before -> _after` at `1.1 m`), never the outside overshoot arc of an upright `3.93 m/s` route run. Because `hop_path_clear` rays span `±0.30 m` (`±0.25 m` downward, `±0.25 m` in `hop_check`) and `hop_stride_clear` casts zero rays (testing `_boxes` only), any wall or fence centered beyond `_radius` whose surface runs `0.31–1.0 m` outside the corner or detour leg is invisible to both the dry check and `hop_stride_clear`. The same outside-of-turn gap affects trees inside `_radius`, since `bcombat_hop_terrain_box_types` omits trees.

**Engine facts relied on:** Animation movement ignores walls (`addons/main/lib/hop.sqf`, `docs/checkpoint_roadmap_2026_12.md`); upright route speed is `3.93 m/s` in `0.2 s` (`0.79 m`) engine steps with turning velocity crossings observed on 5 route turns in towns (`docs/research/movement_execution.md`, `docs/plans/hop_ends.md`); `nearestObjects` / `nearestTerrainObjects` measuring radius to object origin rather than bounding-box edge is standard Arma 3 behaviour (unverified in `AGENTS.md` section 4 or `docs/research/`).

**Concrete scenario:** In a walled yard, a soldier at `[0, -3, 0]` takes cover at `[0, 3, 0]` (`_dist = 6 m`, `_mid = [0, 0, 0]`, `_radius = 11.0 m`) behind a `Land_Net_Fence_8m_F` (`dir 0`) at `[4.0, 0, 0]` (in `_boxes`, spanning `x ≈ -0.08` to `+8.08`), with a `Land_CncWall4_F` at `[-2.5, 0, 0]` blocking the west side. `route_bypass` picks the two east corners `[10.08, -2.2]` and `[10.08, +2.2]` (`10.32 m < 11.0 m`, total `24.6 m <= 27 m`). A second wall, `Land_City_8m_F` (or `Land_Net_Fence_8m_F`, 8 m long, `dir 90`, running N–S), sits at `[10.45, -5.0, 0]` (origin `11.58 m > 11.0 m`, absent from `_boxes`), so its wall runs along `x = 10.45` from `y ≈ -9.0` to `-1.0`, `0.37 m` east of `[10.08, -2.2]` and the north leg. Both legs and the inside cut stay `>= 0.37 m` west of `x = 10.45` and pass all `±0.30 m` rays. Running Leg 1 at `3.93 m/s` on heading `~85.5°` (nearly square to the wall) and turning `85.5°` left at `[10.08, -2.2]`, `hop_stride_clear` sees nothing in `_boxes`, `hop_check` rotates its forward rays north parallel to `x = 10.45`, and carried eastward momentum puts the soldier across `x = 10.45` through the solid wall. Without `route_bypass`, the native planner routed around every object on the map rather than inventing synthetic corners outside the box query.

**Confidence:** Certain from the code that the wall is omitted from `_boxes`, admitted by `route_bypass`, and invisible to `hop_stride_clear`; likely that the upright 85° turn arc crosses `x = 10.45` in VR.

**Smallest VR test:** Place the three objects above around `[6625, 7850, 0]` with `bcombat_dev_body = true`, spawn a west rifleman at `[0, -3, 0]`, run `bcombat_fnc_route_on_path` with `[[0,-3,0],[0,3,0]]` (asserting the east bypass is returned and `[10.45, -5.0, 0]` is absent from `_boxes`), then start the route hop and sample the soldier's position every frame for crossings of `x = 10.45`.

---

## 2. `hop_house_clear`'s `_past` extension leaves the 2.25 m strip and drops the roof check to 1.9 m, allowing slides through open doorways

**File and function:** `addons/main/lib/hop.sqf` (`bcombat_fnc_hop_house_clear`, `bcombat_fnc_hop_probe`, `bcombat_fnc_hop_check`, `bcombat_fnc_hop_run_on`).

**Exact condition:** `bcombat_fnc_hop_house_clear` verifies the 2.25 m outer-strip test only on `_a` and `_b` (before extension). When `_leave == 1`, `_end` is extended along `_dir` by `_past = 0.4 m` (non-route) or `1.3 m` (route). For every sample on that extension (`_i > _samples`), the downward check lowers its top height from `24 m` to `1.9 m` and stops at `0.35 m` above terrain, while horizontal rays stay in `[0.3, 1.7] m`. Neither the 2.25 m strip limit nor the 24 m roof check applies to the extension. In `hop_check`, `_look` on the last leg is capped to `_dist - 0.15`, so `_ahead` never crosses `_to`; only the `_past` extension projects past `_to`, again using `1.9 m`.

**Engine facts relied on:** On `Land_i_House_Small_02_V1_F` raised 0.10 m, the west wall is at `x ≈ -4.02 m` against Geometry extent `-5.72 m` (strip limit `-3.47 m`) and `Door_1_rot` is at `y = -2.12` (`docs/plans/hop_ends.md`, `tools/test_harness/bcombat_test.VR/tests/test_hop_ends.sqf`); late stops carry up to `1.28 m` upright and `0.79 m` crouched (`addons/main/lib/hop.sqf`). That doorway lintels and room ceilings exceed `1.9 m` and the threshold step is below `0.30 m` on raised VR or level/uphill ground is unverified in `AGENTS.md` section 4 or `docs/research/`.

**Concrete scenario:** A `Land_i_House_Small_02_V1_F` stands at `[5600, 7850, 0.1]` (`dir 0`) with `Door_1_rot` open (`1`). A soldier runs east from `[-10, -2.12, 0]` to an open-sky spot just outside the doorway threshold (e.g., `[-4.35, -2.12, 0]`, or the outermost open-sky coordinate within `0.4–0.8 m` of the threshold). Because `0.._samples` stays outside the roof and inside `x <= -3.47`, the 24 m roof ray passes. The `_past` extension (`0.4 m` straight, `1.3 m` on a route hop — reaching `x = -3.05`, past `-3.47` and `~0.97 m` inside the room) passes under the > 1.9 m doorway lintel and ceiling and above the <= 0.30 m floor. Under a late upright stop (up to `1.28 m`), a crouched late stop (`0.79 m`), or `bcombat_fnc_hop_run_on` delaying braking by one stride against a threat to the south-west, the soldier slides through the open doorway into the house interior. The old box rule (`x0 = -6.12`) refused `_to` outright.

**Confidence:** Certain from the code that `_past` exits the 2.25 m strip and drops the downward check to `1.9 m`; likely to slide inside in VR depending on the exact eave overhang and threshold height of the chosen house model (unverified).

**Smallest VR test:** Place `Land_i_House_Small_02_V1_F` (or `Land_i_Stone_HouseSmall_V1_F`) at `[5600, 7850, 0.1]` (`dir 0`) with its door animated open, pick `_to` at the closest open-sky point outside the doorway, run `bcombat_fnc_hop_boxes_clear` with `_routeStride = true` (verifying `true` despite the 1.3 m extension reaching inside the room), and run an upright hop with a threat placed to trigger `hop_run_on`, checking whether the soldier ends past `x = -4.02`.

---

## 3. `hop_house_clear` misses FIRE/VIEW-only edges, thin house geometry, cross-slope surfaces, and adjacent-house features

**File and function:** `addons/main/lib/hop.sqf` (`bcombat_fnc_hop_house_clear`).

**Exact condition:** Four geometric gaps exist inside `bcombat_fnc_hop_house_clear`:
1. **FIRE/VIEW sampling gaps:** Cross-shoulder FIRE/VIEW rays (`±0.40 m`) run only at `_start` and `_end` (intermediate `0.35 m` samples call `bcombat_fnc_hop_ray_blocked`, which casts `"GEOM", "NONE"` only). Longitudinal FIRE/VIEW rays run only at `[-0.30, 0, +0.30]` (missing `±0.15 m` and the outer shoulder band `(0.30, 0.40]`) as a single unsplit segment up to `9.3 m` (unlike `hop_capsule_clear`'s 4 m terrain-hugging splits). Downward rays query `"GEOM", "FIRE"`, where `"FIRE"` is only a fallback when `"GEOM"` is absent. Also, `maxResults = 4` on an 8–9 m `FIRE`/`VIEW` ray can be filled by bushes alongside the wall before reaching a one-sided house face.
2. **GEOM thin-feature grid gaps:** Longitudinal GEOM rays sit `0.15 m` apart across `±0.30 m`, cross-shoulder GEOM rays sit `0.35 m` apart across `±0.40 m`, and horizontal ray heights sit `0.50 m` apart (`0.3, 0.8, 1.3, 1.7`). A vertical porch post or railing bar narrower than `0.15 m` (or `< 0.10 m` in `(0.30, 0.40]`) and shorter than `0.35 m` along-track can sit inside a dead cell; a horizontal rail, sill, or open shutter at `0.55 m`, `1.05 m`, or `1.50 m` in `(0.25, 0.40]` misses both horizontal rays and the `[-0.25, 0, +0.25]` downward rays.
3. **Lateral cross-slope bug:** Intermediate cross-shoulder GEOM rays build `_at = _p vectorAdd [0, 0, _x]` from centerline `getTerrainHeightASL _p` and offset by horizontal `_side` (`±0.40 m, z = 0`) without snapping either endpoint to `getTerrainHeightASL` (unlike the FIRE/VIEW end cross-rays, which do). On a contour hop parallel to a wall on a 25°–35° hillside (0 m/m along-path slope, passing `hop_path_clear`'s `0.45 m/m` check), the downhill `0.30 m` ray rises to `0.49–0.58 m` above local ground (missing low steps/railing bases), while the uphill `1.70 m` ray drops to `1.42–1.51 m` (missing head-height shutters/overhangs) and the uphill `0.30 m` ray can hit buried foundation underground.
4. **Multi-house `_obj`-only filter:** Both the downward check and the FIRE/VIEW check test `_obj in (_x select [2, 2])`. Where two whitelisted houses border a narrow alley and `_to` sits inside House A's strip just outside House B's widened box, House A's `0.4–1.3 m` `_past` extension can enter House B while ignoring House B's roof and FIRE/VIEW-only surfaces.

**Engine facts relied on:** `Land_i_House_Small_02_V1_F` has a low doorstep visible in FIRE and VIEW (not GEOM) near `[-4.92, -3.1]`, and 41 hops in towns returned FIRE/VIEW hits on bushes/trees (`docs/plans/hop_ends.md`, `tools/test_harness/bcombat_test.VR/tests/test_hop_ends.sqf`); secondary LOD in `lineIntersectsSurfaces` is a fallback (`docs/gameplay_modernisation_roadmap.md`, corroborated by `hop_house_clear` casting `"FIRE"`/`"VIEW"` with `"NONE"`; exact mixed-LOD fallback, exact doorstep/post dimensions, and bush hit-count >= 4 are unverified).

**Concrete scenario:** Beside `Land_i_House_Small_02_V1_F` at `[5600, 7850, 0.1]` (`dir 0`), a soldier runs north from `[-5.25, -5.0, 0]` to `[-5.25, +1.0, 0]` (or shifted so the confirmed FIRE/VIEW-only doorstep near `[-4.92, -3.1]` intrudes `0.32–0.38 m` east of the centerline). Both `_start` and `_end` are clear of `y = -3.1`, the `±0.30 m` longitudinal FIRE/VIEW rays pass west of the doorstep, and the intermediate `0.35 m` cross-rays cast GEOM only — so the hop is admitted and clips the doorstep with his east shoulder. On a gentle 0.25 m terrain dip along an 8 m wall, even a centered FIRE/VIEW-only doorstep passes under the unsplit `0.30 m` ray. On a hillside town (e.g., Kavala), a contour run along a house wall misses uphill head overhangs and downhill low steps.

**Confidence:** Certain from the code for all four ray-construction gaps; likely to produce shoulder contact on real house doorsteps/posts/shutters (exact mesh widths unverified).

**Smallest VR test:** Place `Land_i_House_Small_02_V1_F` at `[5600, 7850, 0.1]` (`dir 0`), locate the exact western X edge of the FIRE/VIEW-only doorstep near `[-4.92, -3.1]`, and call `bcombat_fnc_hop_boxes_clear` on a segment from `y = -5` to `y = +1` positioned `0.35 m` west of that edge; it returns `true` despite a `±0.40 m` FIRE/VIEW cross-ray at `y = -3.1` hitting the doorstep.

---

## 4. `hop_stride_clear` aborts takeover hops mid-slide without settling and truncates velocity reach across walls

**File and function:** `addons/main/lib/hop.sqf` (`bcombat_fnc_hop_stride_clear`, `bcombat_fnc_hop_probe`, `bcombat_fnc_hop_start`, `bcombat_fnc_hop_check`, `bcombat_fnc_hop_end`).

**Exact condition:** Two defects in `bcombat_fnc_hop_stride_clear` and its callers:
1. **Pre-hop and takeover velocity read before the hop owns movement:** In `bcombat_fnc_hop_check`, `hop_stride_clear` executes before `if (_animAt < 0) exitWith { "" }`. On a takeover hop (`"takeover" in _hop`), the soldier is in `"slide"` phase decelerating from his pre-hop engine velocity (`3.5–5.0 m/s`) while `hop_steer_stop` turns him along the curved braking path already verified by `hop_stop_ground`; both `animAt` and `runAt` are still `-1`. `hop_stride_clear` projects `velocity * 0.8` (up to `4.0 m` straight ahead) and, if any box lies on that tangent, aborts with `"blocked"`. In `bcombat_fnc_hop_end`, because `animAt < 0` and `runAt < 0`, both the brake animation and `_needsSettle` are skipped, so `MOVE` is restored immediately while the soldier is still sliding at `>= 1.2 m/s` over an unreplaced engine `MOVE`/`ATTACK` spline. The same no-settle `MOVE` restoration occurs if `hop_stride_clear` trips on a non-takeover hop started from motion or transitioning from a dive/prone animation while `runAt < 0`. At `hop_probe`, `hop_stride_clear` also runs before checking `_taken`, vetoing valid takeovers whose curved stop clears an obstacle `3–4 m` ahead.
2. **Truncated velocity projection:** `_reach = (_speed * 0.8) min ((_from distance2D _spot) + 0.4)` caps projection distance by straight-line distance to `_hop get "dest"` regardless of velocity direction or remaining route length. On a multi-leg route around a fence/wall where `_spot` lies `1.0–2.0 m` away across the barrier, `_reach` drops to `1.4–2.4 m` instead of `3.14 m` while running at `3.93 m/s`. On a straight upright run into a house recess whose wall sits `0.81–1.27 m` behind `_spot` (such as `Land_i_Shop_02_V1_F`'s `0.87 m` recess in `test_hop_ends.sqf`), `hop_stride_clear` (`_routeStride = false`, `+0.4 m` in `hop_house_clear`) stops at `_spot + 0.80 m` and `hop_check` stops at `_spot + 0.25 m`, leaving the `0.81–1.28 m` late upright stop unguarded.

**Engine facts relied on:** Restoring `MOVE` without braking settle over an active `MOVE`/`ATTACK` spline causes `1.8–6.5 m` engine snap-back teleports (`addons/main/lib/hop.sqf` comments, VR probes Dec 2026); late upright stops travel up to `1.28 m` past `_spot` (`addons/main/lib/hop.sqf`).

**Concrete scenario:** A soldier sprinting north (`4.5 m/s`) under a `doMove` takes fire and begins a takeover hop to cover at `[-5, -1, 0]` behind-left, with a `Land_CncWall4_F` placed `3.3 m` north along his old heading (well beyond his curved braking stop west). Either `hop_probe` rejects the takeover outright, or a wall grazing his sliding tangent triggers `hop_stride_clear` during `"slide"`, aborting the takeover and restoring `MOVE` immediately without settling so Arma snaps him back onto his old north spline. Separately, when routing `15 m` around a `Land_Net_Fence_8m_F` to a spot `2.1 m` across it, his `3.93 m/s` velocity check is cut from `3.14 m` to `1.4–2.5 m` whenever he is within `1–2 m` straight-line of the goal across the fence.

**Confidence:** Certain from the code for the immediate no-settle `MOVE` restore and `_reach` truncation; likely for the snap-back teleport on takeover abort.

**Smallest VR test:** Order a west rifleman north along `x = 0` at sprint speed; when passing `[0, 0, 0]` with a `Land_CncWall4_F` at `[0, 3.3, 0]`, start a takeover hop to `[-5, -1, 0]` (or place the wall at `[0, 3.3, 0]` one frame after `hop_start` while `takeover == "slide"`). Assert that `hop_check` exits `"blocked"` with `animAt == -1`, `braking == ""`, and `MOVE` re-enabled in the same frame while `vectorMagnitude velocity _u >= 1.2`.

---

## 5. Caller and dry-run / live-check mismatches bypass the outside-crossing guard and misalign `_routeStride`

**File and function:** `addons/main/lib/hop.sqf` (`bcombat_fnc_hop_boxes_clear`, `bcombat_fnc_hop_corner`, `bcombat_fnc_hop_probe`, `bcombat_fnc_hop_check`, `bcombat_fnc_hop_line_open`) and `addons/main/lib/route.sqf` (`bcombat_fnc_route_bypass`, `bcombat_fnc_route_lane_clear`, `bcombat_fnc_route_shorten`, `bcombat_fnc_route_aim`).

**Exact condition:**
1. **`hop_corner` and `hop_check` defeat `_t0 == 0 || _t1 == 1`:** `hop_boxes_clear` intends outside-to-outside crossings to keep the box. Yet when a straight outside-to-outside chord fails, `hop_probe` calls `hop_corner`, whose shortest candidate corners (`1.0, 1.75 m` lateral) land inside the house's outer strip; Leg 1 then has `_t1 == 1`, Leg 2 has `_t0 == 0`, and the cut has `_t0 == 0` or `_t1 == 1`, admitting a two-leg corner hop through the house's box. On bends `>= 28°`, `hop_probe` uses a diagonal-to-forward blend (`_switchDist = 0.65 m`, steering paused up to `0.25 s` during `blendUntil`) while `hop_check` caps Leg 0 lookahead to `_dist` with `_routeStride = false` (`0.4 m` past `_p`). Likewise, `hop_check` tests short `0.9–2.4 m` lookahead segments, so any soldier who drifts or sidesteps (via `route_aim`'s `1.1–1.7 m` man-sidestep) into a house strip always satisfies `_t0 == 0 || _t1 == 1` and keeps running inside the box where the old code braked. `route_shorten`, `route_aim`, `hop_stop_ground` (0.35–1.0 m micro-segments), and `cover_walk_goal` (native `doMove` overshoot) also pass `_hasBoxes = true, _halfWidth = 0.4` and receive `hop_house_clear`. Conversely, `hop_line_open` (launches) passes `_hasBoxes = false` and stays on the box rule.
2. **Takeover turns combine `_look min 0.9` with `_routeStride = false`:** While a takeover hop's `turned` flag is `false` (`_off > 15°`), `hop_tick` sets `"aim"` in `_hop`, triggering `hop_check`'s `_look = _look min 0.9`. Because `"route" in _hop` is `false`, `_routeStride` is `false` (`_past = 0.4 m`), cutting house lookahead to `1.3 m` even in an upright `3.93 m/s` run (where `gaitStop` asked for `2.4 m`).
3. **`route_bypass` and `route_lane_clear` use `_routeStride = false` (`0.4 m`) while `hop_probe` and `hop_check` use `true` (`1.3 m`):** A native route leg ending `0.5–1.25 m` from a house wall passes `route_bypass`'s detector (`0.4 m`), so no bypass is built; `hop_probe` or `hop_check` (`1.3 m`) then rejects or brakes the route hop as `"blocked"`.

**Engine facts relied on:** Corner blend pause and diagonal step carryover (`addons/main/lib/hop.sqf`); `test_wall_route`'s `"one"` outside-to-outside case already admitted a corner hop that braked (`docs/plans/hop_ends.md`).

**Concrete scenario:** Two concrete instances: (a) On `Land_i_House_Small_02_V1_F` at `[6625, 7850, 0.1]`, a soldier moves from `[-9, -3, 0]` to `[-2, 5, 0]` (both outside the widened box); `hop_corner` cuts inside the house's outer strip instead of letting `route_bypass` build a safe wide detour, then brakes mid-corner. (b) On `Land_i_Shop_02_V1_F` at `[5600, 7850, 0.1]`, a native route ending in the recess at `[-6.96, 3.75, 0]` (wall `0.87 m` behind) passes `route_bypass` (`_past = 0.4 m`) with no bypass, only to be braked as `"blocked"` by `hop_check` (`_past = 1.3 m`).

**Confidence:** Certain from the code (case (a) already witnessed in `docs/plans/hop_ends.md`).

**Smallest VR test:** For (a), call `bcombat_fnc_hop_probe` on `Land_i_House_Small_02_V1_F` (`[6625, 7850, 0.1]`, `dir 0`) from `[-9, -3, 0]` to `[-2, 5, 0]` with `bcombat_dev_body = true` and verify it returns a 2-leg corner plan whose vertex lies inside the house's Geometry box despite both endpoints being outside. For (b), call `bcombat_fnc_route_bypass` vs `bcombat_fnc_hop_boxes_clear(..., true)` on a leg ending at `[-6.96, 3.75, 0]` in `Land_i_Shop_02_V1_F`.

---

## 6. `route_request`'s 3-second cache ignores changed `HOLD`/`GUARD`/`SENTRY` waypoint bounds

**File and function:** `addons/main/lib/route.sqf` (`bcombat_fnc_route_request`, `bcombat_fnc_route_bypass`) and `addons/main/lib/task.sqf` (`bcombat_fnc_task_move_to_cover`).

**Exact condition:** `bcombat_fnc_route_request` returns the cached `_old` record for `3 s` whenever `_pos`, `_context`, and `_from` (`< 1 m`) match. For non-halt triggers, `_context` is `[_threatASL, _threat, []]`; for `"halt"`, `_haltArea` is captured once at task start. Neither includes the squad's current waypoint position, type, or radius (nor `bcombat_hop_house_ends`). Because `route_bypass` checks `bcombat_fnc_can_move_to_cover` on each synthetic corner only when `route_on_path` runs, a mission that adds or tightens a `HOLD`/`GUARD`/`SENTRY` waypoint within 3 s so that `_pos` remains inside the new radius while a cached bypass corner lies outside it receives the stale bypass route and runs the soldier out of his mission area.

**Engine facts relied on:** None beyond standard waypoint commands (`addWaypoint`, `setWaypointType`, `setWaypointCompletionRadius`) read by `bcombat_fnc_can_move_to_cover` (`addons/main/lib/movement.sqf`).

**Concrete scenario:** Around `Land_i_House_Small_02_V1_F` at `[6625, 7850, 0.1]`, a soldier at `[-9, -3, 0]` under incoming fire gets a cached bypass route to `[-2, 5, 0]` via a corner `> 6.2 m` from `[-5.5, 1, 0]`. Within 1 s (before a retry hop starts, having moved `< 1 m`), the mission assigns a `HOLD` waypoint at `[-5.5, 1, 0]` with radius `5.8 m`. Both `[-9, -3, 0]` and `[-2, 5, 0]` are `5.32 m <= 5.8 m` (so `task_move_to_cover`'s check on `_pos` passes), `route_request` returns the cached bypass route, and the soldier hops outside the `5.8 m` `HOLD` circle.

**Confidence:** Certain from the code.

**Smallest VR test:** Build the scene above, call `bcombat_fnc_route_request` with `[_point, _enemy, []]` and wait for the bypass answer, then add a `HOLD` waypoint at `[6619.5, 7851, 0]` with completion radius `5.8` and call `bcombat_fnc_route_request` again with the same arguments; assert that it returns the stale bypass corner outside the `5.8 m` circle.

---

## 7. Partially damaged and prefix-matching damaged house variants are not excluded by `hop_house_clear`

**File and function:** `addons/main/lib/hop.sqf` (`bcombat_fnc_hop_house_clear`).

**Exact condition:** `hop_house_clear` checks `!alive _obj` (which rejects only fully destroyed houses at `damage == 1`, not partially damaged ones with `0 < damage < 1` where individual walls/roofs can collapse while `alive` stays `true` and `buildingPos 0` stays non-zero) and matches bare model prefixes (`"i_house_small_"`, etc.), which also match any pre-damaged variant sharing those prefixes (e.g., `_dam_f`). `docs/plans/hop_ends.md` explicitly notes the prefix list does not certify variants in every state of damage.

**Engine facts relied on:** `alive` staying `true` on partially damaged buildings is standard Arma 3 behaviour (unverified in `AGENTS.md` section 4 or `docs/research/`); exact `.p3d` prefixes and partial-damage roof/rubble geometry of Altis `_dam_F` classes are unverified in this checkout.

**Concrete scenario:** An explosion damages an exterior wall and roof section of a whitelisted house (`damage` `0.5–0.9`, `alive _obj == true`), leaving an open, roof-free breach inside the 2.25 m strip; `hop_house_clear` admits a hop into the breached interior/rubble that the old box test refused.

**Confidence:** Suspicion (certain from the code that `damage _obj > 0` and `_dam_f` suffixes are not rejected; unverified in this checkout whether Arma 3's partial-damage states produce roof-free passable breaches inside 2.25 m).

**Smallest VR test:** Spawn each Altis `_dam_F` class matching the 7 prefixes and a `Land_i_House_Small_02_V1_F` with `setDamage 0.6` (or `setHitPointDamage` on a wall hitpoint), log `(getModelInfo _h) select 0`, `alive _h`, and test `bcombat_fnc_hop_boxes_clear` into any breached outer strip.

---

## Checked and found sound

- **`bcombat_dev_body` off:** Verified every hunk in `review/driven_moves.diff` and `addons/main/lib/task.sqf` (`1fe6b809`). With `bcombat_dev_body = false`, `bcombat_fnc_hop_house_clear`, `bcombat_fnc_hop_stride_clear`, and `bcombat_fnc_route_bypass` never run, `_routeStride` is unused, `_askRoute` omits `_context`, and `(_old getOrDefault ["bypass", []]) isEqualTo []` preserves old cache behaviour (while safely invalidating any prior dev-mode entry if toggled off live).
- **House rotation, off-centre model origin, and unextended strip convexity:** `_a`/`_b` (`worldToModel`) and `_lo`/`_hi` (`boundingBoxReal [_o, "Geometry"]`) share the house's model frame, so yaw rotation and off-centre origins cancel out, and the unextended segment `_from -> _to` cannot dip into the middle or cut diagonally between adjacent faces' strips.
- **Liang-Barsky clip, zero-length guard, and loop bounds:** Strictly interior endpoints yield exact `_t0 == 0` / `_t1 == 1`; `_length < 0.01` fails closed (`false`); `_extra == 0` when `_leave < 1` never divides by zero.
- **Fully destroyed houses (`damage == 1`):** `!alive _obj` rejects destroyed houses at probe time and mid-hop in `hop_check`.
- **Non-house objects, `step.sqf`, and `route_aim` wide-room check:** Walls, fences, trees, sheds, ruins, and generic buildings keep their boxes; `bcombat_fnc_step_lane` (`addons/main/lib/step.sqf`, `_hasBoxes = false`, `_half = 0.3`) and `route_aim`'s `0.9 m` check never invoke `hop_house_clear`.
- **Recursion guard:** `hop_house_clear` passes `[]` with `_hasBoxes = true` to `hop_capsule_clear`, avoiding recursion while `hop_boxes_clear` still checks every other cached box.
- **Locality, locks, perceived knowledge, and corner heights in `route_bypass`:** `route_on_path` re-checks `local _unit && { alive _unit }`; `route_bypass` checks `can_move_to_cover` at `_to` and each corner (blocking `PATH`/`MOVE`/`COVER` locks and unpermitted player squads at answer time); `bcombat_fnc_cover_path_term` uses only perceived `_threatASL`; `addons/main/lib/unit.sqf` clears `bcombat_route` on locality loss; corners snap to terrain and `hop_path_clear` rejects water, roofs, > 1.2 m leg elevation change, and > 0.45 m/m longitudinal slopes.
