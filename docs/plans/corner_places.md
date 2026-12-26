# A place with an end to fight from

[Participation from cover](../decision_roadmap.md#participation-from-cover) · [Work plan](../workpad/workplan.md) · Design by the coordinator, 26 December 2026 · Base `8556bae2` · Behind `bcombat_dev_cover` · **Built and measured, locality check open** · Revised the same day on [the count](../research/town_corners.md#was-an-end-within-reach-when-he-chose)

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

### Before the first fight

Worktree base `701fc6ce`. Use one addon with both dev switches on. Compare
the same town and slot with the three parts off (base), worth and end spots
at a halt (halt), reactive worth alone (fire), and both treatments (all).
Use slots 1, 3, 4 and 6 at Sofia, Neochori and Kavala, 150 s each, twelve
pairs per contrast. No common random seed. The town experiment is the
behaviour comparison for this build.

- Seek more holds with an offer, a seat, a turn or a lane look, more active
  seconds and more turns with fire per fight. Follow Halt and reactive trips
  separately. Follow new end places from the solver through issue, arrival and
  those same outcomes. Treat a stay under fire that begins a hold as a
  separate route into cover and include it in the overall under-fire risk.
- Declare harm on 10 m less attacker progress, five points more sustained
  stops or 1.5 more dead per fight. Use the 95% Student interval on the
  twelve paired differences (11 degrees of freedom). Establish harm only
  beyond the line on the whole interval. Exclude that size only on the
  safe side throughout. Otherwise leave it unresolved.
- For Halt holds in halt against base and holds begun under fire in fire
  against base, test a rise of more than half in hits per 100 hold seconds.
  Include all the hold, including turns and time out of contact. Pool hits
  over seconds to allow a fight with no time at risk. Form the treatment
  rate less 1.5 times the base rate. Use a paired delete-one-fight-pair
  jackknife standard error and the same Student multiplier on this contrast
  against zero. Also check all against base. Sparse hits limit this test.
- For fire also compare metres actually travelled and hits from movement
  order to close, per ordered trip and per fight. Report paired intervals
  against zero. The design gives no minimum size for these two changes.
  Report search and individual look time in milliseconds, mean and 95th
  percentile, on the same fights.

### Implementation

The only production callers of the outdoor evaluator are the hard and
soft branches of `cover_collect`. Its return is now a list of
`[score, [AGL position, object, type, meta]]`. In the mechanical step
that was an empty list for a refusal and a singleton for success. Both
branches append the list and update the best cheap score. Voluntary
positioning still takes its raw slots on the way through. This step was
built and checked separately. The exact patch is left locally in
`.hemttout/places/list.patch` because later steps overlap its hunks.

1. **The recognition test.** Only the new function after `corner_offer`
   changes in the corner module. `corner_free` actually maintains the
   group's blacklist. Use the same occupancy test with a read-only
   argument to the blacklist filter, including where the soldier thinks
   an enemy is. The holder's area is measured from the hypothetical
   destination. A player's follower needs Body, permission to move and
   no cover lock. Leave the check for his own STOP to arrival. Use
   `corner_find` directly. A lane requires a line refusal within reach,
   an offer toward the lane, cover from the original point and no
   squadmate watching it. This projects geometry only. The actual
   routine still decides from current sightings and may refuse.
2. **Halt worth.** Carry the maximum possible gain through the upper
   bound sort and the first route's revised bound. Keep the actual
   stance gain separate. After route and stance work, inspect hard
   finalists with no firing stance (blind or blocked), in that order
   of bounds, skipping unaffordable gains and respecting ties. No
   credit for unmeasured stances. The detail check is outside the
   pure question since it caches a result. The first look charges
   the shared frame. Only the second within that unscheduled solve
   can supply its own frame number. The score, `corner` term and
   `corner` kind describe the winner. No stance is invented.
3. **Halt places.** Keep the original candidates in order. Append the
   exact protected insets on both axes as applicable, matching any
   point already sampled. Keep the old cheap winner and the best
   different eligible end if the best end differs. Only that additional
   finalist carries `endSpot`. Apply the old filters as well as Halt's
   3–10 m and type limits and destination permission to the extra end
   and to eligibility for a Halt bonus. Halt itself keeps its final
   checks. With hold fire its intent is evade.
4. **Under fire.** The code also gives Contact the intent `fight`.
   Exclude it by the existing requirement for an engagement stance.
   Only loose fire with a credible point can give the reactive intent
   `fight`. A hit or the current reconsideration with unknown pass
   distance gives `evade`. Keep the comparison against staying, pressing
   and smoke unaltered by deferring the extra pricing until a cover move
   wins. Leave a smoke fallback alone. Spend the one look on the first
   blind **challenger** that could win. Inspecting the incumbent alone
   could never change the destination. The trade-off is that an
   incumbent with an unrecognised end can be displaced. Round 0.6 of
   the awards to 5 and 3. Neither exceeds the existing maximum stance
   gain on full or low cover, so the earlier reactive pruning bound
   still holds.

Defaults behind Dev Cover are worth and ends on, reactive worth off.
The intended destination stays the solver's protected spot. Aimed runs
remain independently off as shipped. No command, claim, release,
reservation policy or movement controller changed. The corner's
cheap line test remains as before for the eventual holder.

### Checks and limits of the build

The mechanical build passed checks, self-test and all 35 selected cover,
Halt positioning and voluntary positioning tests before ranking changed
(run `d8d7bcab`). The new VR ground at (6625, 7850), radius 45 m, passed
the ground check. The case checks a short move and arrival, without
grading a planned route or waiting for ATTACK. The radius covers the
stationary enemy too. Giving that enemy another 45 m of movement would
go outside the map check. His fixed position passed separately at 1 m.

The new test failed against an exported addon from `701fc6ce` because
the solver chose the middle (run `879b2ec1`). On the branch the first
adjoining-wall assertion compared exact coordinates across a delay.
Comparing the two solvers in the same frame on that ground passed.
The final isolated test passed (`0ab724de`), including an actual cover
task given the selected destination, arrival and an offer. The baseline
checks the middle by solver result. The player and waypoint guards use
temporary predicate or waypoint answers. The under-fire comparison
supplies two fixed hard finalists on the actual ground to isolate the
choice. A nine-point travel disadvantage tests pruning. No 3–10 m Halt
pair can differ by nine metres of horizontal travel alone.

**The full suite was not green.** In `5f046b0b`, 125 passed, 18 failed,
none skipped, zero script diagnostics. The read-only guard had mistakenly
also been applied to the write in `bcombat_fnc_cover_blacklist_release`.
That left reservations behind. Restored the original release function
before any town fight. All 18 affected tests ran once more, individually
on that corrected build, in their original server or headless-client
mode (`f932e44c`, logs in `.hemttout/places/alone`). The isolated
dispatch initially left the selection field empty, so the ground map
mistook it for a full suite. Corrected only that field in those 18
local history entries, preserving the originals in
`.hemttout/places/isolated-original.jsonl`. All the reservation
failures cleared. Seventeen tests passed and one failed with a different
assertion. No script diagnostics. The one-suite limit leaves the full
corrected suite outstanding.

The isolated passes were `test_corner_handover`, `test_cover_launch`,
`test_cover_launch_waypoints`, `test_initiative`, `test_hc_cover_launch`,
`test_successive_cover`, `test_hc_cover_convention`, `test_cover_convention`,
`test_edge_response`, `test_halt_player_squad`, `test_smoke_decision`,
`test_cover_followers`, `test_phase2_cover_stance`, `test_task_invariants`,
`test_evasive_cover`, `test_corner_find` and `test_hop_silent_handler`.

In `test_hc_locality.sqf` at the hop transfer, the flag recording an
active hop on the last local poll remained false. The result was
`remote`, the expected outcome in `bcombat_fnc_hop_tick` in `hop.sqf`.
The receiving client reported MOVE and PATH on, speed −1 and no hop
record. The check polls after requesting transfer and could miss a
last local sample. This explanation is unconfirmed. No change to the
hop or its test. See `.hemttout/places/alone/test_hc_locality.rpt`.

### Results in the three towns

[Run it and read the logs](../research/probes/town_corners/README.md#pricing-a-place-beside-an-end).
All 48 fights passed on the corrected build, 12 per arm. The question
is whether the new ranking and the extra places produce more useful
holds. **Neither treatment established that.** A few recognised
places did produce turns. Very few of the added end spots received
any corner credit in the first place.

#### By origin of the hold

Count all new holds and all their time. A stay under fire can start
a hold without a trip. A trip can arrive without starting a hold.
Shares in parentheses are percentages of holds in that row. An offer
includes a lane. A look is one kind of turn. Active seconds cover
seat, hold, out, look, fire, back and fix. The last three columns count
events, including multiple turns in one hold. Only the last column is
per fight.

| Arm | Origin | Trips | Arrived | Holds | Offered (%) | Sat (%) | Turned (%) | Looked (%) | Active s | Turns | Looks | Firing turns / fight |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| base | halt | 261 | 132 | 132 | 19 (14.39) | 14 (10.61) | 13 (9.85) | 11 (8.33) | 263.9 | 27 | 17 | 0.42 |
| halt | halt | 248 | 138 | 138 | 18 (13.04) | 11 (7.97) | 10 (7.25) | 6 (4.35) | 180.7 | 14 | 7 | 0.25 |
| fire | halt | 247 | 123 | 123 | 15 (12.20) | 8 (6.50) | 8 (6.50) | 5 (4.07) | 251.3 | 20 | 11 | 0.08 |
| all | halt | 220 | 114 | 114 | 9 (7.89) | 6 (5.26) | 6 (5.26) | 5 (4.39) | 182.9 | 16 | 9 | 0.17 |
| base | under fire | 776 | 405 | 429 | 87 (20.28) | 56 (13.05) | 51 (11.89) | 27 (6.29) | 854.7 | 77 | 33 | 1.75 |
| halt | under fire | 798 | 404 | 431 | 102 (23.67) | 49 (11.37) | 41 (9.51) | 23 (5.34) | 697.5 | 61 | 28 | 1.75 |
| fire | under fire | 853 | 446 | 466 | 90 (19.31) | 48 (10.30) | 41 (8.80) | 22 (4.72) | 757.0 | 66 | 29 | 1.50 |
| all | under fire | 859 | 411 | 439 | 85 (19.36) | 56 (12.76) | 47 (10.71) | 23 (5.24) | 820.4 | 69 | 30 | 1.92 |

Paired changes against base. The first four columns are differences
in pooled shares in points. The last two are changes per fight.
Intervals use the twelve matched fights. Each of these intervals
includes zero.

| Arm | Origin | Offered | Sat | Turned | Looked | Active s | Firing turns |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| halt | halt | −1.35 [−10.68, 7.98] | −2.64 [−9.95, 4.68] | −2.60 [−9.98, 4.78] | −3.99 [−10.95, 2.98] | −6.93 [−29.57, 15.71] | −0.17 [−0.62, 0.29] |
| fire | under fire | −0.97 [−11.34, 9.41] | −2.75 [−10.70, 5.19] | −3.09 [−10.71, 4.53] | −1.57 [−5.70, 2.56] | −8.14 [−59.59, 43.30] | −0.25 [−1.74, 1.24] |
| all | halt | −6.50 [−16.01, 3.01] | −5.34 [−13.21, 2.53] | −4.59 [−12.75, 3.58] | −3.95 [−10.82, 2.93] | −6.75 [−33.47, 19.98] | −0.25 [−0.86, 0.36] |
| all | under fire | −0.92 [−8.98, 7.14] | −0.30 [−7.78, 7.19] | −1.18 [−8.42, 6.05] | −1.05 [−4.91, 2.80] | −2.86 [−49.71, 43.99] | 0.17 [−1.01, 1.34] |

When the origin is limited to a trip under fire, the change in
holds with a turn in fire against base is −2.38 [−8.64, 3.87] points.
Restricting it further to the actual fight intent gives −1.32 [−12.27, 9.63] points.
There are few opportunities to change the ranking of all the moves.
Only 301 of the 853 reactive choices in fire had fight intent.

| Arm | Origin | Trips | Arrived | Holds | Offered (%) | Sat (%) | Turned (%) | Looked (%) | Active s | Turns | Looks | Firing turns / fight |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| base | reactive | 776 | 405 | 377 | 69 (18.30) | 46 (12.20) | 42 (11.14) | 25 (6.63) | 675.1 | 63 | 30 | 1.33 |
| halt | reactive | 798 | 404 | 379 | 89 (23.48) | 40 (10.55) | 34 (8.97) | 21 (5.54) | 613.2 | 52 | 26 | 1.33 |
| fire | reactive | 853 | 446 | 411 | 77 (18.73) | 41 (9.98) | 36 (8.76) | 18 (4.38) | 654.2 | 59 | 24 | 1.50 |
| all | reactive | 859 | 411 | 379 | 77 (20.32) | 49 (12.93) | 43 (11.35) | 21 (5.54) | 751.4 | 62 | 27 | 1.75 |
| base | fight | 276 | 152 | 143 | 32 (22.38) | 21 (14.69) | 20 (13.99) | 13 (9.09) | 378.4 | 33 | 16 | 0.67 |
| halt | fight | 261 | 141 | 130 | 29 (22.31) | 18 (13.85) | 14 (10.77) | 8 (6.15) | 306.7 | 23 | 11 | 0.67 |
| fire | fight | 301 | 164 | 150 | 34 (22.67) | 21 (14.00) | 19 (12.67) | 9 (6.00) | 311.0 | 32 | 12 | 0.83 |
| all | fight | 257 | 134 | 126 | 34 (26.98) | 24 (19.05) | 21 (16.67) | 12 (9.52) | 382.4 | 31 | 15 | 0.67 |
| base | stay | 0 | 0 | 52 | 18 (34.62) | 10 (19.23) | 9 (17.31) | 2 (3.85) | 179.6 | 14 | 3 | 0.42 |
| halt | stay | 0 | 0 | 52 | 13 (25.00) | 9 (17.31) | 7 (13.46) | 2 (3.85) | 84.4 | 9 | 2 | 0.42 |
| fire | stay | 0 | 0 | 55 | 13 (23.64) | 7 (12.73) | 5 (9.09) | 4 (7.27) | 102.8 | 7 | 5 | 0.00 |
| all | stay | 0 | 0 | 60 | 8 (13.33) | 7 (11.67) | 4 (6.67) | 2 (3.33) | 69.1 | 7 | 3 | 0.17 |

Reactive includes both fight and evade moves. Stay counts only the
holds begun in place. The primary under-fire row combines reactive and stay.

#### From an end spot to a turn

An end here is the additional finalist, excluding the old best even
if that was already near an end. “Priced” means the selected place was
awarded the corner or lane term. The rows overlap.

| Arm | Population | Solver picks | Issued | Started | Arrived | Holds | Offered | Seated | Turns | Looks | Firing turns | Active s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| halt | end | 30 | 21 | 17 | 15 | 15 | 2 | 2 | 2 | 2 | 0 | 22.6 |
| all | end | 14 | 8 | 7 | 6 | 6 | 1 | 1 | 2 | 2 | 0 | 22.4 |
| halt | priced halt | 27 | 16 | 15 | 12 | 12 | 9 | 6 | 7 | 5 | 1 | 109.5 |
| all | priced halt | 21 | 10 | 8 | 8 | 8 | 5 | 3 | 6 | 4 | 0 | 70.9 |
| fire | priced fire | 10 | 10 | 8 | 5 | 5 | 5 | 4 | 6 | 1 | 2 | 75.3 |
| all | priced fire | 24 | 24 | 19 | 14 | 13 | 10 | 9 | 11 | 6 | 3 | 141.5 |

Of 30 extra ends picked in halt, three had earned the term (one direct
corner and two watches). Of 14 in all, two had (one each). A place can
win on the old score, path or firing stance even without a usable end.
Ten of the 44 searches that selected an extra end made no look at all.
Another 29 made one or two looks, all negative. These logs do not
identify the place behind each negative answer. A winning end without
a bonus may never have been tested.

Of 29 trips to extra ends in both arms combined, 21 arrived. Three
holds got offers, all lanes, producing four looks and no firing turn.
One of these three holds was at a place with corner credit. No hit was
recorded on those trips or in their 300.2 seconds of hold. This sample
is too small to establish safety.

Under fire, 34 choices received the term over fire and all together.
Eighteen started holds and twelve of those holds gave turns. These
places were chosen in different fights under different conditions.
There is no observation of the same trip to the place it displaced.

#### Fight costs and harm

Means per fight and paired changes against base with 95% intervals.
Gain is attacker progress in metres. Stops are attacker sustained
stops in percent, with differences in points. Deaths include both
sides.

| Measure | Base | Halt | Fire | All | Halt − base | Fire − base | All − base |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| alive | 20.75 | 20.08 | 21.00 | 20.00 | −0.67 [−1.66, 0.32] | 0.25 [−1.38, 1.88] | −0.75 [−2.31, 0.81] |
| dead | 9.83 | 10.50 | 9.42 | 11.17 | 0.67 [−1.51, 2.84] | −0.42 [−2.01, 1.17] | 1.33 [−0.75, 3.42] |
| gain | 48.62 | 46.27 | 46.19 | 45.84 | −2.34 [−11.76, 7.08] | −2.42 [−11.41, 6.56] | −2.77 [−8.29, 2.74] |
| stops | 30.17 | 30.58 | 30.42 | 31.58 | 0.42 [−2.52, 3.35] | 0.25 [−2.83, 3.33] | 1.42 [−3.33, 6.16] |

No interval establishes a harm of the declared size. In halt the
10 m loss and 1.5 more dead remain unresolved. In fire the 10 m
loss remains unresolved. All excludes the 10 m loss but leaves both
five more stop points and 1.5 more dead unresolved. The remaining
contrasts exclude those sizes. Two fights in the same arm, town and
orientation differed by up to 34.2 m, 14 stop points and seven deaths
on separate measures.

**Hits in a hold.** Count Hit events over 0.01 before the response,
including lethal hits while still linked. The last column compares
with the declared 50% increase, in hits per 100 s. A positive lower
endpoint would establish that harm. All four primary comparisons
remain unresolved. In particular there were just five hits on Halt
holds in base. Reactive counts only holds reached by travel under fire.

| Arm | Origin | Hits | Hold s | Per 100 s | Change from base | Less 1.5 × base |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| base | halt | 5 | 2172.5 | 0.23 | – | – |
| halt | halt | 4 | 2173.0 | 0.18 | −0.05 [−0.44, 0.35] | −0.16 [−0.67, 0.35] |
| all | halt | 1 | 1626.1 | 0.06 | −0.17 [−0.52, 0.18] | −0.28 [−0.77, 0.21] |
| base | under fire | 46 | 5884.0 | 0.78 | – | – |
| fire | under fire | 57 | 6003.2 | 0.95 | 0.17 [−0.55, 0.89] | −0.22 [−1.17, 0.72] |
| all | under fire | 48 | 5505.7 | 0.87 | 0.09 [−0.56, 0.74] | −0.30 [−1.15, 0.55] |
| base | reactive | 31 | 5083.9 | 0.61 | – | – |
| fire | reactive | 45 | 5230.5 | 0.86 | 0.25 [−0.30, 0.80] | −0.05 [−0.75, 0.64] |
| all | reactive | 36 | 4759.3 | 0.76 | 0.15 [−0.41, 0.70] | −0.16 [−0.80, 0.48] |

**On the way under fire.** Count from the first movement order
through action close, including unsuccessful trips. Metres are summed
horizontal displacement each frame. The last column gives the action
record's own hits, which omit lethal hits and can include the wait
before the first order.

| Arm | Ordered trips | Total m | m / trip | Way hits | Way hits / 100 trips | Action hits |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| base | 731 | 10579.8 | 14.47 | 386 | 52.80 | 297 |
| halt | 755 | 10593.9 | 14.03 | 425 | 56.29 | 344 |
| fire | 810 | 10675.6 | 13.18 | 380 | 46.91 | 305 |
| all | 810 | 10953.2 | 13.52 | 418 | 51.60 | 315 |

For fire against base, travel changed by −1.29 [−2.76, 0.17] m per
ordered trip and hits by −5.89 [−18.51, 6.73] per 100 ordered trips.
The corresponding changes in total metres and hits per fight were
7.98 [−156.39, 172.36] and −0.50 [−7.95, 6.95]. Neither increase nor reduction
is established. A short goal need not be a short route. In all, Sofia
slot 1, action `2:10` began 3.95 m away. After two movement orders he was over
21 m away before a hop back to the goal. The frame sum was 50.8 m, against about
47.7 m across the matching one-second position samples.

#### Time of the search

Each entry is calls / mean ms / 95th percentile ms. Halt includes
the close-cover veto. Reactive includes the comparison with the other
responses when collection ran. Fight is its eligible intent subset.
One look is a whole call of the new function, including any lane
work. The clocks can report zero for sub-millisecond work.

| Arm | Halt search | Reactive search | Fight search | Halt look | Fight look |
| --- | ---: | ---: | ---: | ---: | ---: |
| base | 712 / 1.68 / 4.0 | 1096 / 6.24 / 12.0 | 439 / 6.80 / 12.0 | – | – |
| halt | 702 / 3.31 / 12.0 | 1159 / 6.50 / 12.0 | 452 / 7.03 / 12.0 | 346 / 2.81 / 10.0 | – |
| fire | 728 / 1.69 / 5.0 | 1219 / 6.96 / 13.0 | 527 / 7.84 / 14.0 | – | 116 / 3.06 / 12.0 |
| all | 695 / 2.51 / 9.0 | 1256 / 6.74 / 13.0 | 484 / 7.99 / 16.0 | 265 / 2.07 / 9.0 | 122 / 3.47 / 11.0 |

Across 849 actual calls, a look cost **2.71 ms on average, 10.0 ms
at the 95th percentile**, with a 48 ms maximum. The 611 Halt calls
cost 2.49 / 10.0 ms and the 238 reactive calls 3.27 / 12.0 ms. No solve
exceeded the two and one limits. Fights ran at 50.9–58.9 mean frames
per second and all had a rounded simulation / wall ratio of 1.00.
These are elapsed times on shared hardware. Timing, logging, engine
load and the mix of searches all contribute. They do not isolate
processor time spent in the new code.

#### Audit and handoff

Static check and unbinarised build passed on the corrected code
using the bundled reference. All five harness self-test stages passed.
The 43 probe reader and runner tests passed. The mechanical patch
applies independently to the clean index.

The 48 logs are in `.hemttout/places/towns`. The reader checks one
addon digest and the switches at both ends of each run. All issued
places with end metadata or a bonus matched a pick for the same
soldier and time. An independent count of the action lines matched
the reader's seats, turns and firing turns in every arm. The earlier
Halt probe now takes its private outdoor evaluator from the same
revision as its private collector. The earlier two working-build
panels disable the new parts so a private replay cannot spend a
live corner frame. Prior logs are unchanged.

- Addon SHA-256 `d0708043320ac5a27b1633ee6d3fd5b99a6c97bcdbdfab5d5a700a06bbaaf250`
- Logs SHA-256 `0ab7b7107ebfe02672c46fabea8ad9261acef4558405962c6aebbb56d35c3459`

**Beside the task.** In base, Sofia slot 6, hold 60, soldier 27,
`corner.sqf` in `bcombat_fnc_corner_tick_wait` opened seat action
`2:119` at 148.966 s. The routine ended and the action closed
“called off, hold over”. A transition to seat then came without a
current hold on that same frame. The step precedes the state write
in that function. Check for a synchronous release during the step
before trusting the following state and hush calls. This cause
is unconfirmed. The reader requires that exact cancellation and
release sequence to accept an unlinked seat. It counts no seat
or time for it. No change to that function.

**Recommendation.** Keep reactive worth off. No stated harm was
established, but neither the increase in hits during a hold nor
the loss of ground is excluded for the fire arm. The four looks
from the added ends keep the literal zero-use stopping condition
from being met. Their low yield and lack of fire give no reason
to increase the bonus. First distinguish an extra end never checked
from one checked and refused, then check whether his arrival still
offers the edge against the point he actually faces. In particular
compare the full answer with the routine's cheap filter before
spending more rays. No human playtest is claimed. The separate
locality failure still needs the coordinator's review.

### Follow-up count

See [refused ends and the outside of enterable houses](../research/town_corners.md#refused-ends-and-the-outside-of-enterable-houses)
for the saved answers, a separate sample of first refusals and the
additional places available without changing a destination or a weight.

### The coordinator's decision, 26 December 2026

**Not merged; the branch is kept.** The code of this plan is on `corner_places` (pushed, `7ae17654` and the count `3ec08165`), on the maintainer's word that its findings may be of use soon. This file, the research and the probe are on `master`; nothing under `addons/` is.

- **No gain shown.** In 48 town fights no arm had more fighting from cover, and no harm of the stated sizes was established. The whole suite on the corrected build was not run.
- **Why ends fail.** Fifteen of twenty refused ends had another solid surface within a metre: a wall goes on in its next piece. A larger bonus would reach few more.
- **Why the worth under fire did little.** Of 137 moves under fire with another usable place, 98 were made with the intent to hide and not to fight, where the term does not apply; of the other 39 the one look went to a matching place six times. In the saved panel the bonus was enough where it was earned: 15 of 15 corners and 19 of 25 lanes won.
- **Houses.** A place at the outside of an enterable house passes the solver's own tests in 77% of searches under fire and 16% at a halt. The maintainer has decided that such walls are cover by default ([work plan, decision 40](../workpad/workplan.md#what-is-decided-and-what-is-open)); that is built on a branch of its own, `house_walls`, without anything of this plan. The worth of a corner is tried again on top of it once house places exist.
