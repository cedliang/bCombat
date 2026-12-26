# House walls as cover: Gemini's review of the merged change

**Unreviewed proposal.** Written by Gemini on 26 December 2026, reading `master` at `f5685622` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** Review the house walls change on master for behavioural defects: mission compatibility, perceived knowledge, places that are not places, cost.

---

## Summary for the coordinator

The diff in addons/main/lib/cover.sqf keeps mission locks, player orders, locality, and perceived-knowledge rules intact for soldiers locked in place or standing under a house roof, and leaves non-house evaluation untouched when disabled. Eight behavioural defects matter before or after shipping by default, ranked by impact:

1. Unroofed building positions (rooftops, balconies, terraces, ruins, non-House shelters) bypass bcombat_fnc_cover_house_roof and get pulled down to the building's ground-level exterior wall because outdoor scoring charges one-eighth the vertical penalty of indoor rooms.
2. At Halt, a newly added 1.2–2.99 m or >10 m house wall wins bcombat_fnc_find_cover_pos and is then rejected by bcombat_fnc_halt_try's 3–10 m filter with no fallback, turning valid Halt searches empty.
3. Contrary to the comment that houses displace nothing, up to four blind full-height wall finalists displace shootable obstacles from the shared four-slot fight and path budgets in bcombat_fnc_cover_evaluate (starving Contact Cover and fight intent) and the 28-slot budget in bcombat_fnc_position_moves.
4. bcombat_fnc_cover_house_spot accepts spots inside adjacent solid objects taller than 1.8 m (containers, HESCO blocks, rocks, sheds) because single-direction rays exit back-faces unhit and the downward ray starts at 1.8 m.
5. Ray 2 in bcombat_fnc_cover_house_spot re-hits the same interior wall found through an open doorway or ruin and omits the door check; oblique radial samples can step outward across a low barrier or yard fence; diagonal samples on rotated or small houses miss the box.
6. Hidden houses (hideObject / hideObjectGlobal) are not skipped in _walls, consuming the four-house cap or offering phantom walls.
7. Native arrival accepts shelter within 2.2–4.0 m of an outside wall spot while the soldier is still indoors behind the wall, leaving his reservation outside.
8. Worst-case cost reaches 145 main-thread lineIntersectsSurfaces rays and 16 nearEntities queries under fire, casting all four wall rays before cheap area, travel, water, and slope checks.

## 1. Unroofed building positions bypass the indoor guard and pull defenders outside

File and function: addons/main/lib/cover.sqf (bcombat_fnc_cover_house_roof, bcombat_fnc_cover_collect, bcombat_fnc_cover_eval_outdoor, bcombat_fnc_cover_score, bcombat_fnc_building_position_eval) and addons/main/lib/task.sqf (bcombat_fnc_task_move_to_cover).

Exact condition: bcombat_fnc_cover_collect skips exterior walls only when bcombat_fnc_cover_house_roof returns true for _unitASL. That helper casts one ray upward from 0.35 m to 32 m and tests only isKindOf "House". It does not test whether the soldier is off terrain, inside a House boundingBoxReal (unlike _insideHouse in bcombat_fnc_close_cover_probe in addons/main/lib/cover.sqf), or under a Building (unlike bcombat_fnc_hop_path_clear in addons/main/lib/hop.sqf). For any unroofed buildingPos (flat rooftop, open balcony, terrace, unfinished floor, roofless ruin) or roofed non-House Building (such as a bunker or shed not inheriting from House), bcombat_fnc_cover_house_roof returns false unless the mission also applied doStop, disableAI "PATH"/"MOVE", forceSpeed 0, or bcombat_garrisoned. The wall pass then evaluates the soldier's own building with _isBuilding = false, giving _verticalWeight = 0.5 in bcombat_fnc_cover_score instead of 4.0 for indoor buildingPos slots, plus up to +8 bcombat_cover_approach_bonus under fire. From a 3.5–6 m balcony or roof, the ground-level outside wall gains 12–21 points over a ground-floor room (up to 29 with approach bonus) and still runs when bcombat_cover_radius_building is 0 or an unanchored search sets _r2 = 0. In bcombat_fnc_task_move_to_cover, _cover select 2 == 2 disqualifies a direct hop ("off terrain" / "height") and assigns the 10 s outdoor timeout rather than the 20–30 s indoor timeout.

Concrete scenario: A mission places a defender on a HOLD waypoint (default or 25 m radius) or waypointless in COMBAT on an open balcony or rooftop buildingPos of Land_i_House_Big_01_V1_F, or inside a roofless ruin, without PATH/STOP locks. Under fire or at Halt, the ground-level exterior wall of his own house outscores lower rooms and orders him down the stairs and out of the building on a 10 s doMove, exposing him on exit. If the mission placed Land_i_House_Big_01_V1_F at height 0 on level ground, Arma fails to route him out in 4 of 8 cases and leaves him with DoNotPlan.

Engine facts: Height-0 exit failure for Land_i_House_Big_01_V1_F (4 of 8 out) and Land_i_House_Small_01_V1_F (0 of 8) is recorded in AGENTS.md section 4 and docs/research/probes/real_ground/README.md. Exact class inheritance of individual Arma bunker/shed classes relative to "House" versus "Building" is unverified from game config here.

Confidence: Certain from the code.

Smallest VR test: Spawn Land_i_House_Big_01_V1_F at +0.10 m (and separately an unroofed building with buildingPos such as Land_Unfinished_Building_01_F), place an unlocked AI rifleman on an unroofed balcony or rooftop buildingPos facing an enemy 75 m north, and call bcombat_fnc_cover_collect and bcombat_fnc_find_cover_pos. Observe cover_house_roof returning false and a ground-level _kind == 2 spot on the same house beating an indoor _kind == 1 room.

## 2. Out-of-range house walls win find_cover_pos and turn Halt searches empty

File and function: addons/main/lib/cover.sqf (bcombat_fnc_cover_collect, bcombat_fnc_cover_eval_outdoor, bcombat_fnc_find_cover_pos) and addons/main/lib/halt.sqf (bcombat_fnc_halt_try).

Exact condition: bcombat_fnc_halt_try calls bcombat_fnc_find_cover_pos with _incoming = [] (_maxTravel = 0), _area equal to the formation slot circle (bcombat_halt_radius: 8 m follower, 6 m leader), and _radius up to 15 m. Because _maxTravel is 0, bcombat_fnc_cover_eval_outdoor admits candidates from 1.2 m up to the far edge of _area (up to 16 m if the soldier stands near the slot rim). bcombat_fnc_find_cover_pos returns only the single highest-scoring finalist. bcombat_fnc_halt_try then rejects that single winner if _travel < bcombat_halt_min_travel (3 m) or _travel > bcombat_halt_max_travel (10 m), with no fallback to any runner-up, returning "" and arming the 12 s bcombat_halt_next cooldown. An exterior wall is almost always full-height hard cover (base 55). A wall 1.2–2.99 m away scores 52–53.8, beating every legal 3–10 m obstacle or room; a full wall 10.01–15 m away can similarly beat a legal 4–9 m low obstacle (base 45).

Concrete scenario: At a squad halt in a town street, a soldier stands exposed 1.5 m past the corner of an enterable house (unit_in_cover is false), 2.0 m from the spot behind its lee wall, with a valid stone wall or room 5 m away inside his 8 m slot. With walls off, Halt moves him to the 5 m cover. With walls on, the 2.0 m house wall wins find_cover_pos (53 vs at most 50), halt_try discards it for "travel", and he stays standing in the open for 12 s. This is a direct code mechanism that can contribute to the unexplained rise in empty Halt searches (18.1% to 27.0%) noted in docs/plans/house_walls.md (whether it caused the Sofia increase specifically is a suspicion, as those fight logs were not read).

Engine facts: None beyond standard SQF execution.

Confidence: Certain from the code.

Smallest VR test: Place Land_i_House_Small_02_V1_F at +0.10 m and a Land_CncWall4_F 5 m west of a settled halted soldier standing exposed 1.5 m past the house's southwest corner so the house's south-wall spot is 2.0 m away, enemy 75 m north. Call bcombat_fnc_halt_try with bcombat_cover_house_walls = false (returns "move" to the 5 m wall) versus true (find_cover_pos returns the 2.0 m house wall and halt_try returns "").

## 3. Blind house walls displace old candidates from shared finalist and positioning budgets

File and function: addons/main/lib/cover.sqf (bcombat_fnc_cover_collect, bcombat_fnc_cover_evaluate), addons/main/lib/utility.sqf (bcombat_fnc_cover_pool, bcombat_fnc_cover_choose), addons/main/lib/contact.sqf (bcombat_fnc_contact_try), and addons/main/lib/position.sqf (bcombat_fnc_position_moves).

Exact condition: Although bcombat_fnc_cover_collect appends the up to four wall finalists after _hardObjs, bushes, and defilade, bcombat_fnc_cover_evaluate pools all finalists into _options, gives the highest cheap-score finalist the first path probe (_first), sorts _order descending by optimistic ceiling _bound = _score + _gain + _len * bcombat_cover_path_shelter, and enforces two shared caps: bcombat_cover_path_finalists = 4 and bcombat_cover_fight_finalists = 4. A spot 0.85 m behind a solid full-height house wall has base 55 (up to 63 with approach bonus) and _gain = 5 in fight/hold intent, yet is almost always blind to the threat. For example, four blind house walls at 5–6 m have _bound = 57.6–58.0 (actual score 50), sorting ahead of a shootable low barrier at 9 m with _bound = 56.4 (actual score 45 - 9 + 15 = 51). The four blind walls consume all four fight checks ("blind") and leave the low barrier unmeasured (engageStatus = "budget"). In Contact Cover (_requireEngage = true in bcombat_fnc_cover_choose), every option with engage == "" is dropped, producing zero valid destinations. Likewise, in bcombat_fnc_position_moves (_slots mode), four houses append up to 28 wall slots into _slots; the function sorts by distance and checks only _budget = _n min 28 evenly spaced entries, displacing non-house obstacles and building windows.

Concrete scenario: Under Contact Cover or loose incoming fire (fight intent) in a street lined by four enterable houses 5–6 m away and a low wall 9 m away with a clear shot, the four blind house walls exhaust bcombat_cover_fight_finalists. Under Contact Cover the soldier gets no move at all; under reactive fight he picks a blind wall (50) over a firing position that would have scored 51.

Engine facts: None beyond standard SQF execution.

Confidence: Certain from the code.

Smallest VR test: Place four Land_i_House_Small_02_V1_F at +0.10 m with south walls 5–6 m from the soldier and one low Land_BagFence_Long_F 9 m away with a clear crouching shot toward an enemy 75 m north. Run bcombat_fnc_find_cover_pos with _intent = "fight" and bcombat_fnc_cover_choose with trigger "contact": with bcombat_cover_house_walls = false the bag fence gets engage = "Middle" and wins; with true the four blind house walls exhaust bcombat_cover_fight_finalists, leaving the bag fence at engageStatus = "budget" and yielding no Contact move.

## 4. cover_house_spot accepts destinations inside adjacent solid objects taller than 1.8 m

File and function: addons/main/lib/cover.sqf (bcombat_fnc_cover_house_spot, bcombat_fnc_cover_house_roof, bcombat_fnc_cover_eval_outdoor, bcombat_fnc_cover_pos_clear).

Exact condition: When a solid object taller than 1.8 m and wider than 0.90 m on both axes (such as a shipping container, HESCO barrier, tall rock, bunker, vehicle wreck, closed non-enterable shed, or a raised retaining wall/terrace > 1.8 m above terrain) stands flush against a house's lee wall so that _sample and _foot (0.85 m out) fall inside it: (1) Ray 1 from _sample + 0.90 m inward exits the enclosing object through its back-face unhit and hits _house; (2) Ray 2 from _foot + 0.60 m inward exits through the back-face unhit and hits _house; (3) bcombat_fnc_cover_house_roof casts upward from +0.35 m to +32 m (exiting a closed box's upward-facing top back-face unhit, and ignoring non-House objects anyway); (4) the downward ray from +1.8 m to +0.35 m starts and ends completely inside the >1.8 m object, crossing no surface; (5) bcombat_fnc_cover_pos_clear's two ±0.45 m crossbars at +0.60 m stay wholly inside the >0.90 m object; and (6) bcombat_fnc_cover_destination_protected casts through the back-face and hits _house as full hard cover.

Concrete scenario: In a compound or town, a shipping container (Land_Cargo20_military_green_F, ~2.59 m tall) or HESCO block abuts an enterable house's lee wall. A soldier under fire selects the spot 0.85 m off the wall, inside the container. bcombat_fnc_hop_probe refuses the hop on bcombat_fnc_hop_boxes_clear, so bcombat_fnc_task_move_to_cover falls back to native doMove/moveTo toward an unreachable interior point until the 10 s timeout expires.

Engine facts: lineIntersectsSurfaces hits only polygon faces turned toward the ray, recorded in addons/main/lib/hop.sqf (bcombat_fnc_hop_ray_blocked comment: "cast both ways: a ray finds only faces turned towards it"). Specific closed-hull GEOM mesh winding of individual container/rock models is unverified here.

Confidence: Certain from the code.

Smallest VR test: Spawn Land_i_House_Small_02_V1_F at +0.10 m and place Land_Cargo20_military_green_F 0.1 m south of its south wall's center, enemy 75 m north. Call bcombat_fnc_cover_house_spot and bcombat_fnc_cover_eval_outdoor with _wall = true; verify the returned _foot lies inside the container's Geometry boundingBoxReal.

## 5. Openings, doors, oblique samples, and corner bearings misread by cover_house_spot

File and function: addons/main/lib/cover.sqf (bcombat_fnc_cover_house_spot, bcombat_fnc_cover_eval_outdoor).

Exact condition: Three geometry defects sit in the same surface-snapping path.
First, Ray 1 casts 2.5 m inward from _sample (up to 1.65 m inside the bounding box). Through an open doorway (door swung clear, or an open shed/archway/ruin with no "door" selection) or low window, Ray 1 can hit an interior wall of _house within 1.65 m. Because _foot is placed 0.85 m along _normal from _face, Ray 2 (casting 1.0 m from _foot along -_normal) always re-hits that same interior wall at 0.85 m, defeating its commented purpose ("not a gap through which the ray found something farther inside"). Whenever _foot falls outside the roofline (a shallow vestibule/recess) or the building has no roof (a ruin or unfinished structure), bcombat_fnc_cover_house_roof also passes. In addition, Ray 1 accepts normals up to 45.5 degrees from _out (dot >= 0.7), shifting _foot up to 0.60 m laterally, and Ray 2 never checks selection names for "door" (and neither ray checks "glass" or "window" for floor-to-ceiling shopfronts).
Second, in the non-elongated branch of bcombat_fnc_cover_eval_outdoor, _ptASL = _objCenterASL + _dir2D * (_boxExit + 0.85) adds 0.85 m along an oblique ray rather than normal to the face. On a rectangular house (aspect up to 1.99:1), an oblique sample can start ~0.42 m perpendicular to the wall. If a low barrier (0.40–0.58 m tall, below the 0.60 m height of Ray 2 and cover_pos_clear) or a yard fence belonging to _house (passing _house in [_obj, _parent] on Ray 2, and unvetted by hard occlusion when _hasAnchor is false) stands 0.50–0.55 m off the wall, _sample lies on the house side while _foot jumps outward to 0.85 m on the far side of the barrier.
Third, when _dir2D exits near a box corner of a non-elongated house (for instance, a square house rotated 45 degrees to the threat, or a 12 x 7 m house at ~30 degrees), stepping 0.85 m along _dir2D puts _candASL outside both box faces (|x - _cx| > _hx and |y - _cy| > _hy). Casting axis-aligned along one chosen _side then flies parallel to the adjacent face in empty air and misses the house entirely (for a small enterable booth with _maxDim < 2.5 m using only _angles = [0], 37% of threat bearings miss; on L-shaped houses or houses with yards extending > 1.65 m past a recessed wall, Ray 1's 2.5 m reach also misses the recessed wall).

Concrete scenario: (a) A soldier near a roofless ruin or recessed open doorway gets assigned a spot directly inside the breach/opening because Ray 1 hit an interior wall and Ray 2 re-hit it. (b) Beside an angled rectangular house with a 0.50 m planter wall 0.55 m out, an oblique sample jumps over the wall and puts _foot behind it. (c) At a 45-degree rotated house whose ±30-degree flanks are blocked, the 0-degree lee sample misses the wall completely.

Engine facts: lineIntersectsSurfaces returning selection names (door_1 on Land_i_House_Small_02_V1_F) is recorded in docs/plans/house_walls.md. Whether window glass on specific Arma house classes blocks GEOM or FIRE rays is unverified in this repository.

Confidence: Certain from the code for Ray 2 re-hitting _face, missing door check on Ray 2, oblique perpendicular distance < 0.85 m, and corner-quadrant ray misses; likely in towns for open doorways/ruins and yard structures.

Smallest VR test: (a) Spawn a roofless enterable house or open-sided House with an interior wall <= 1.65 m behind an open doorway and call bcombat_fnc_cover_house_spot aimed into the opening; assert it returns [] (fails if interior wall is hit). (b) Spawn a 1.8:1 enterable house with a 0.50 m block 0.55 m off its long face and run an oblique sample in bcombat_fnc_cover_eval_outdoor. (c) Rotate Land_i_House_Small_02_V1_F 45 degrees to the threat and inspect the 0-degree sample in bcombat_fnc_cover_eval_outdoor.

## 6. Hidden houses are not filtered out of _walls

File and function: addons/main/lib/cover.sqf (bcombat_fnc_cover_collect, bcombat_fnc_cover_house_roof, bcombat_fnc_cover_house_spot).

Exact condition: bcombat_fnc_cover_collect populates _walls from _p nearObjects ["Static", _r1] checking only alive _x, isKindOf "House", and buildingPos 0, with no isObjectHidden _x guard. Neither bcombat_fnc_cover_house_roof nor bcombat_fnc_cover_house_spot checks isObjectHidden on hit objects either.

Concrete scenario: A mission uses Eden's Hide Terrain Objects module (hideObjectGlobal true) to clear a cluster of four or more map houses to build an open checkpoint or custom compound. Those hidden houses remain alive with buildingPos and fill _walls select [0, 4], displacing the real visible houses around the compound (and if hidden houses still intersect GEOM/FIRE rays, or were hidden only locally on clients while AI run on the server/HC, AI take cover behind invisible walls and treat open ground as roofed).

Engine facts: Hidden objects remaining alive and returned by object queries is consistent with docs/research/probes/movement_execution/probe_planner.sqf; whether hideObjectGlobal true disables GEOM/FIRE lineIntersectsSurfaces on a House on engine 2.22 is unverified in this repository.

Confidence: Certain from the code that isObjectHidden is unchecked; likely slot displacement in missions that hide terrain houses.

Smallest VR test: Place four Land_i_House_Small_02_V1_F at +0.10 m within 10 m of a soldier, hide all four with hideObjectGlobal true, place one visible house at 15 m, wait 0.2 s, and call bcombat_fnc_cover_collect: check whether the hidden houses displace the visible house from the four-house slice or produce non-empty spots.

## 7. Native wall arrival can stop a soldier indoors across the wall while leaving his reservation outside

File and function: addons/main/lib/cover.sqf (bcombat_fnc_cover_house_spot), addons/main/lib/suppression.sqf (bcombat_fnc_cover_dispatch), and addons/main/lib/task.sqf (bcombat_fnc_task_move_to_cover).

Exact condition: bcombat_fnc_cover_house_spot places _pos 0.85 m outside an enterable house's lee wall, leaving the interior room only ~1.1–1.5 m away across the wall. In bcombat_fnc_task_move_to_cover, _isArrived accepts arrival whenever the soldier is within 2.2 m (doMove) or 2.8–4.0 m (moveTo under ATTACK) and bcombat_fnc_unit_in_cover returns true, with no check that he is outdoors or on the same side of the wall as _pos. When native movement routes him through a door toward the back wall, he enters the 2.2–4.0 m radius while still indoors behind the wall, unit_in_cover passes via the house's front wall, doStop pins him indoors under a roof, and the group's 1.73 m reservation (bcombat_cover_blacklist_add) remains on the empty outside spot while his actual indoor spot stays unreserved.

Concrete scenario: A soldier on the threat side of an enterable shed or large house picks its far outside wall. Direct hop is blocked by the house, so native doMove/moveTo walks him through the door; 2.2–2.7 m short of _pos on the inside of the wall, he stops and holds indoors, matching the 3 ordinary and 4 dev roofed wall landings (2.17–2.71 m short with a knee/chest obstruction to _pos) recorded in docs/plans/house_walls.md.

Engine facts: Native pathing routing through doors and stopping 2.17–2.71 m short under roof is recorded in docs/plans/house_walls.md.

Confidence: Certain from the code and directly corroborated by docs/plans/house_walls.md.

Smallest VR test: Spawn Land_i_House_Small_02_V1_F at +0.10 m with Door_1 open facing a follower on the threat side, set bcombat_allow_driven_movement = false, and dispatch bcombat_fnc_task_move_to_cover to its opposite outside wall spot; check whether arrival completes with cover_house_roof true and a GEOM ray to _pos blocked by _house.

## 8. Worst-case raycast cost runs before cheap bounds checks on the main-thread under-fire path

File and function: addons/main/lib/cover.sqf (bcombat_fnc_cover_collect, bcombat_fnc_cover_eval_outdoor, bcombat_fnc_cover_house_spot, bcombat_fnc_cover_house_roof).

Exact condition: Per search under fire, bcombat_fnc_cover_collect adds 0 new spatial object queries (reusing nearObjects ["Static", _r1]) and 1 initial roof ray, then evaluates up to 4 houses. Before slicing to 4, collecting and sorting _walls is unbounded in the number of alive enterable houses inside _r1 (default 40 m, slider up to 200 m). Per house, bcombat_fnc_cover_eval_outdoor generates up to 3 samples (non-elongated), 4 samples (elongated reactive/Halt/Contact), or 7 samples (elongated >= 5 m in _slots mode for bcombat_fnc_position_moves). Each sample runs 4 lineIntersectsSurfaces rays inside bcombat_fnc_cover_house_spot BEFORE testing surfaceIsWater, surfaceNormal, _area, _maxTravel, can_move_to_cover, reservations, or occupancy. Every passing non-_slots sample then adds 1 nearEntities ["CAManBase", 2.0] query, 2 cover_pos_clear rays, and up to 3 occlusion rays (plus up to 2 terrainIntersectASL fallbacks): 9 lineIntersectsSurfaces rays and 1 nearEntities query per sample. Worst case per house under fire is 36 rays + 8 terrainIntersectASL + 4 nearEntities (elongated) or 27 rays + 6 terrainIntersectASL + 3 nearEntities (non-elongated); across 4 houses plus the initial roof check that is 145 lineIntersectsSurfaces rays, 32 terrainIntersectASL, and 16 nearEntities queries (plus up to 4 body-height rays in Contact's cover_pool; 113 rays and 0 nearEntities inside cover_eval_outdoor in _slots mode). Everything inside the 4-house loop is bounded; only the pre-sort _walls list grows with house count in _r1.

Concrete scenario: In a dense town where Halt's 6–8 m slot area excludes ~80% of raw house samples (960/1,197 in docs/research/town_corners.md) or where an MG burst triggers synchronous unscheduled Suppressed -> bcombat_fnc_evasive_cover across an 8-man squad in one frame, out-of-area and over-travel samples still pay all 4 main-thread raycasts each. docs/plans/house_walls.md already measured under-fire search time rising from 6.40/11.00 ms to 8.13/15.00 ms (mean/p95), so simultaneous reactions across a squad can stall a server/HC frame past 60–100 ms.

Engine facts: lineIntersectsSurfaces is main-thread on 2.22 (recorded in addons/main/AGENTS.md and docs/checkpoint_roadmap_2026_12.md).

Confidence: Certain from the code.

Smallest VR test: Place 4 elongated enterable houses 15–20 m from a soldier with an 8 m Halt _area that excludes all their walls, instrument diag_tickTime around bcombat_fnc_cover_collect with bcombat_cover_house_walls false versus true, and verify all 4 houses still invoke bcombat_fnc_cover_house_spot on out-of-area samples.

## Checked and found sound

- Mission locks and explicit orders: bcombat_garrisoned, disableAI "PATH"/"MOVE"/"ANIM"/"COVER", stopped, forceSpeed 0, foreign STOP, busy commands, non-combat waypoints (GET IN, SUPPORT, etc.), HOLD/GUARD/SENTRY waypoint radii, player-led Stop/Move orders, bcombat_cover_mode = 0, bcombat_allow_player_group_cover = false, and bcombat_allow_player_group_halt_cover = false are all respected via bcombat_fnc_can_move_to_cover, bcombat_fnc_cover_situation, bcombat_fnc_halt_block, bcombat_fnc_contact_valid, and task admission.
- Roofed indoor soldiers: A soldier standing directly under a House ceiling (single- or multi-story room, or covered porch) is caught by bcombat_fnc_cover_house_roof in bcombat_fnc_cover_collect and receives no outside-wall candidates.
- Locality and state ownership: The diff adds no unit/group setVariable state and issues no engine commands; all claims, cleanup, and locality-loss handling remain in existing task/owner/unit paths.
- Perceived knowledge: Wall evaluation uses only _threatASL and _hasAnchor from existing perceived-knowledge/fire-bearing helpers and never reads ground-truth enemy coordinates.
- Water and slope checks: surfaceIsWater and surfaceNormal Z < 0.70 run on the grounded _foot after bcombat_fnc_cover_house_spot, rejecting wet seabed spots beneath piers and cliffs steeper than ~45.5 degrees. (Roads are not filtered by isOnRoad anywhere in cover.sqf, matching existing roadside walls.)
- Destroyed/deleted houses and map versus editor houses: !alive houses are skipped in cover_collect, deleted houses are absent or rejected by isNull _obj, and nearObjects ["Static", _r1] finds both map-baked and editor-placed enterable houses (confirmed in docs/plans/house_walls.md and tools/test_harness/bcombat_test.VR/tests/test_house_walls.sqf).
- Direct non-house behaviour and off-switch parity: Every change in bcombat_fnc_cover_eval_outdoor (_boxExit unclamping, cover_house_spot, per-spot can_move_to_cover, soft-VIEW skip) is gated on _wall = true; with bcombat_cover_house_walls = false, _walls stays empty and collection matches pre-diff behaviour.
- Vector math and multi-entry object identity: _hx, _hy > 0.025 and _normal dot _out >= 0.7 prevent division by zero in cover_eval_outdoor and cover_house_spot (even a 90-degree pitched house safely produces empty hits); reservations use 3D position and 25 s outdoor TTL, and no downstream consumer breaks when the same house appears as both _kind 1 and _kind 2 in _finalists.
