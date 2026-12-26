# A place with an end to fight from

[Participation from cover](../decision_roadmap.md#participation-from-cover) · [Work plan](../workpad/workplan.md) · Design by the coordinator, 26 December 2026 · Base `8556bae2` · Behind `bcombat_dev_cover` · **Not built** · Revised the same day on [the count](../research/town_corners.md#was-an-end-within-reach-when-he-chose)

## Decision and scope

**Scene.** A squad has stopped in a street in contact. A rifleman stands in the open, three metres from the middle of a six-metre garden wall, and knows of an enemy up the street. Halt Cover sends him to the nearest protected spot, the middle of the wall's lee. He is safe there and can do nothing: the wall is taller than a kneeling man, the corner routine looks 2.4 m to either side for an end and finds none. Three metres to his left the wall ends, and from there he could take turns round it.

**The change.** When Halt Cover chooses a place, a place with a usable end beside it is worth more than one without, and the ends of a long object are offered as places. He still stands where the cover solver puts him, inside the lee, and the corner routine seats him when a turn is worth it. Nothing here sends him to the corner itself.

**In scope:** the cover solver when asked with the intent "hold", which today is Halt Cover alone (`bcombat_fnc_halt_try`), including the two admissions of [a halt of his own](own_halt_cover.md). **And, as a third part with its own variable, measured and not yet meant for play:** the same worth for the places the solver already has when it is asked under fire with the intent "fight". The count put most of what a new order of the places can gain there.

**Out of scope for this step:** a soldier who may not fire (the intent "evade"), new places under fire, Contact Cover and voluntary positioning, the outside walls of enterable houses, the worth of a place against several enemies, whether he goes at all (`bcombat_fnc_position_value`), and any change to the corner routine.

## Evidence before implementation

- **The new holds have no corner.** In 48 town fights the squad's date and a halt of his own brought 122 arrivals and 1,703 seconds of hold with two sampled seconds of a corner offered and no turn. The chief reasons: "no line, no end" 686 s, away from the held spot 338 s, squad stopped 214 s (Dev: Body was off), no edge 136 s ([record](own_halt_cover.md#what-the-extra-holds-delivered)).
- **The solver cannot see a corner.** `bcombat_fnc_cover_evaluate` gives a finalist 15 points if he can fire over the spot from one of his stances (5 behind full cover), and nothing otherwise. A wall end or a house corner is full cover with no line over it, so it scores as a blind place: 55 less a point a metre.
- **One spot an object.** `bcombat_fnc_cover_eval_outdoor` tries the point of the lee nearest him, two metres either side and the far end when fire runs along the wall, and keeps the best by the cheap score, which is the nearest. The two protected ends are sampled only for voluntary positioning (`_slots`). So a man opposite the middle of a long wall is sent to its middle.
- **A spot near an end is within the routine's reach.** The spots keep 1.5 m from the end of an object of 5 m or more and 0.55 m from a shorter one. The routine seats him from 2.2 m (`bcombat_corner_catchment`) and looks 2.4 m to each side.
- **Standing at the corner cost men; standing beside it did not.** The run that ended at the corner's own spot, 0.3 m inside the edge, took 0.181 hits a run against 0.058 for cover as chosen, two thirds of them from enemies other than the one hidden from ([record](corner_routine.md#why-the-aimed-run-lost)). Cover as chosen stood a metre inside the edge in the median. This design keeps him at the solver's spot. It does move him nearer an end than the middle of a face, so hits taken in the hold are the first harm to watch.
- **Cost.** One look for a corner takes 3.4 ms in the mean and 10 ms in one of twenty; the cheap test whether any line past an end could exist (`bcombat_fnc_corner_hope`) is a few rays ([record](corner_routine.md#what-it-costs-the-machine)).
- **Enterable houses give no outdoor cover.** `bcombat_fnc_cover_collect` takes only their inside positions. In a town that leaves walls, fences, sheds, rocks, trees and wrecks. Whether that is enough is the question of the count below; house corners are the step after this one.
- **Counted in 36 town fights** ([research](../research/town_corners.md#was-an-end-within-reach-when-he-chose)):
  - **At a halt there is almost nothing to choose from.** Of 923 Halt searches with an eligible place, 97% had no place with a corner among them (the chosen one had in 1%, only another in 2%); with lanes counted, 86% had neither. A search has 1.9 eligible places in the mean and 396 had one. The places failed for no edge (513 of 1,077), for standing off the terrain, which is a position inside a house (302), and for no line past the edge (114). So a new order alone does nothing for Halt Cover: it needs places with ends.
  - **Under fire there is.** Of 1,685 searches under fire with Dev: Body on, the chosen place had a corner or a lane in 18%, only another had in 29%, none in 53% (a corner alone: 5%, 11%, 84%). The nearest such place lay a median of 2.9 m farther than the chosen one, quartiles 1.4 m nearer and 7.3 m farther.
  - **The test predicts use.** Of 17 Halt arrivals at a place that passed, nine came to an active corner state; of 183 at places that did not, four.
  - **The cheap test is too strict here.** `bcombat_fnc_corner_hope` missed seven of the 19 corners offered at Halt places. The routine itself uses it to drop a threat before it looks, so the same corners are lost to holders. Noted for the routine, not repaired here; this design asks the full question of the few places it prices.
  - **Cost of looking at everything.** A look at a whole shortlist of six, corner and lane, took 8 ms in the median and over a frame in a quarter of scans. The budget below is one or two places a solve, not the shortlist.

## Proposed change

Two parts, each with a script variable so a benchmark can tell them apart, both only with `bcombat_dev_cover`.

### 1. The worth of a place with an end (`bcombat_cover_corner_worth`)

In `bcombat_fnc_cover_evaluate`, for the intent "hold" only: a finalist of hard cover that has no firing stance over it is asked whether the corner routine could be used from it against the same perceived point. If so it gains `bcombat_cover_corner_bonus`; if only a lane could be watched from it (Dev: Body on) it gains `bcombat_cover_lane_bonus`.

- **The question is one pure function in `corner.sqf`,** `bcombat_fnc_corner_place [unit, place ASL, point ASL]` → `""`, `"fight"` or `"watch"`. It asks, in this order and stopping at the first no: may this soldier use the routine at all (`bcombat_fnc_corner_allowed`, and what `bcombat_fnc_corner_judge` asks of him that will still hold when he arrives: no player as leader outside the Dev: Body admission, no COVER lock, no stance set by a mission); then `corner_find` from the place (not the cheap test `corner_hope` first: it missed seven of 19 offers in the count), and for a corner with nothing missing: within the catchment of the place, both its spots within what counts as his place there (`bcombat_corner_place`), free of other men and their claims (`corner_free`), and within his orders (`corner_in_bounds`). `"watch"` only with `bcombat_dev_body`, where the routine was refused for its line and `bcombat_fnc_corner_lanes` finds a lane from the place toward the same point. It writes nothing: no reservation, no cooldown, no note on the soldier.
- **It may not call `bcombat_fnc_corner_offer` as it stands.** For a holder that function measures against the soldier's present hold, and for a run it skips the bounds. The checks above are the ones a remote place needs.
- **Budget.** At most `bcombat_cover_corner_finalists` (2) looks a solve, taken in the order of the finalists' upper bounds, and only for a finalist that could still win with the bonus. The upper bound used for pruning becomes the larger of the firing gain and the corner bonus, so an unmeasured place cannot win and a measured one is not pruned early. The maintenance sweep goes on spreading its searches over frames as it does; the corner's own one-look-a-frame mark (`bcombat_corner_frame`) is respected and set, so a routine and a search do not both look in one frame.
- **Weight.** 8 for a corner, 5 for a lane. Eight puts a place with a corner (55 + 8) just above a low wall he can fire over at the same distance (45 + 15). The count gives no reason to change it: where another place had a corner at a halt it lay 1.7 m farther in the median, of seven cases. The weight will matter once part 2 offers ends 3 to 6 m along a wall.
- **Recorded.** The finalist's meta gets `"corner"` (`"fight"` or `"watch"`) and a term of that name, so the decision record and the funnel show why he went there. `"engage"` stays a stance and is not touched.

### 2. Ends as places (`bcombat_cover_end_spots`)

In `bcombat_fnc_cover_eval_outdoor`, for the intent "hold" only and an elongated hard object of 3 m or more: the two protected end spots are tried as well (as the voluntary branch already samples them), and the evaluator returns up to two results for the object: its best by the cheap score as now, and its best end spot if that is another point. `bcombat_fnc_cover_collect` takes both as finalists. An end spot passes every test a spot passes today: the area, the reach, reservation, occupancy, clear ground, and protection from the perceived point at 0.6 m.

Nothing is assumed about an end: where a wall goes on in the next segment the look for a corner finds no edge and the spot gets no bonus.

### 3. The worth under fire, for the places he already has (`bcombat_cover_corner_fire`)

The same question and the same term in `bcombat_fnc_cover_evaluate` for the intent "fight", which is the cover a soldier takes under fire while he may shoot. No new places: the end spots of part 2 stay with the halt.

- **Smaller, and bounded harder.** The bonus is multiplied by `bcombat_cover_corner_fire_share`, first value 0.6 (5 for a corner, 3 for a lane), because every metre more is run under fire. One look a solve, for the best blind finalist that could still win.
- **Why it is in this build though the design first left it out.** The count: three searches in ten under fire have a better place by this test among the places already found, and nine in ten of all holds begin under fire. Leaving it out would test the idea where it has least to work with.
- **Why it is not for play yet.** The run that ended at the corner's spot lost men under exactly these conditions. This part keeps him at the solver's spot, and whether that is enough is what its arm of the panel is for. It stays off in the build's defaults (`bcombat_cover_corner_fire = false`) until its arm has shown no harm.

### What does not change

- **Permissions.** Halt Cover's admission, its travel limits (3 to 10 m), its leash, the search delay of 12 s, the blacklist on arrival, the move, the hold and the way back are as they are. With hold fire the intent is "evade" and no part runs. Under fire the reaction, its throttle, the choice between running and staying, and the run itself are as they are; only the order of the places can change.
- **Knowledge.** The point is the one the search already uses: the soldier's own perceived place of the enemy.
- **Ownership and commands.** No new command, claim or state. The solver returns a place; `task_move_to_cover` moves him and the hold and the routine take over as today. Nothing to add to the command inventory beyond a line that the solver now asks the corner module a question.
- **The comparison that decides whether he goes.** `bcombat_fnc_voluntary_shelter` prices the trip as before, with no firing pose for a place whose worth is a corner. That a corner place is priced as shelter only is left open on purpose: first see whether better places alone change what the holds deliver.

### Alternatives considered

- **Send him to the corner's own spot.** Rejected: it is the aimed run, which lost men.
- **Give the bonus on the cheap test alone.** Rejected for now: nobody has counted how often `corner_hope` says yes where no corner is found. Two confirmed looks a solve cost about 7 ms in a frame that already holds a search.
- **A second search after arrival that moves him along the wall.** Rejected: two trips where one will do, and a man who shuffles.
- **House corners first.** Larger and riskier (points against a bounding box that is not the wall; porches; the routes of Arma round houses). It follows if the count says the candidates that exist seldom have an end.

## Implementation and verification

**Steps.** (1) Mechanical: the evaluator returns a list for an object; the collector takes it; nothing else changes and the suite passes. (2) `bcombat_fnc_corner_place` with its test, called by nobody. (3) The worth at a halt, behind its variable. (4) The end spots, behind theirs. (5) The worth under fire, behind its own, off.

**VR tests,** in a new `test_corner_places.sqf` or beside `test_halt_cover_guards`:

- **Should win.** A wall of six metres, the soldier opposite its middle, the enemy square on: with both parts he goes to an end spot, holds there, and the routine offers him a corner. Without them he goes to the middle and it does not.
- **Should lose.** The same with the nearer end's corner taken by a squad mate, or outside the waypoint's area, or behind an adjoining wall with no edge: he goes where he would have gone without the change. And an end farther off than the bonus is worth: the middle wins.
- **Constraint.** Hold fire: the place is the one chosen today. A player-led soldier with Dev: Body off: no bonus.
- **Lane.** Dev: Body on, a house before the enemy and an open lane past the end: `"watch"`, and the smaller bonus.
- **Switch off:** the solver's result is the same as on `master` for every case above.

**In the towns,** one build, four arms, twelve pairs a contrast, both dev switches on in all: the parts off; parts 1 and 2 (the halt); part 3 alone (under fire); all three. Written down before the fights:

- **Intended:** of holds, by how they began (halt, under fire), the share with a corner or a lane offered, sat down at, and with a turn or a look; seconds in a corner state; turns with fire a fight. For the halt arm also how many end spots were chosen and what became of them.
- **Harm, with sizes:** ground gained 10 m less, sustained stops five points more, 1.5 more dead a fight, as before; **and hits taken in a hold, per 100 seconds of hold, up by more than half,** for halt holds in the halt arm and for holds begun under fire in the fire arm. That last one is this design's own risk. For the fire arm also the run itself: metres run and hits taken on the way.
- **Cost:** the time of a search with and without, mean and the worst one in twenty, at a halt and under fire.

**What would close it.** If places with an end are chosen and the holds there still deliver no turns and no looks, the fault is after the place (the line, the lane, the routine's admission) and this stream stops until that is known. If hits in the hold rise as stated, the end spots go and the worth stays for the places the solver already had. If the fire arm shows harm, part 3 is removed and the rest stands.

## Results and handoff

**Next action** — Built on `corner_places` (`7ae17654`) and **not merged**: in 48 town fights no arm showed more fighting from cover, five of 44 chosen ends earned the credit, and the whole suite on the corrected build is outstanding. The results, tables and deviations are in this file on that branch. Two counts are running before anything is changed: why the chosen ends were refused a corner, and whether the outside corners of enterable houses would pass ([research](../research/town_corners.md)). If neither gives a supply of places, this way to more corners is closed and the branch is kept as the record.
