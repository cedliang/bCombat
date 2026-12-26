# Taking cover against the outside of a house

[Participation from cover](../decision_roadmap.md#participation-from-cover) · 26 December 2026 · Base `e170db78`

## Decision and scope

The maintainer wants both a room and the lee of the same house in the
ordinary directional cover search. Enable this by default, independently
of Driven Movement and both dev switches. Use `bcombat_cover_house_walls`
only for the comparison. No change to the user's settings.

## Evidence before implementation

The [town count](../research/town_corners.md#refused-ends-and-the-outside-of-enterable-houses)
found a possible outdoor place at an enterable house in 77% of searches
under fire and 16% at Halt. Of 380 reactive places with a possible
corner or lane, 267 had an obstruction straight ahead on the approach.
Those were hypothetical box samples from a separate build. This base
still gives an enterable house only its inside positions. Its outdoor
evaluator keeps one best result. Keep that interface and the existing
scores. No extra end samples or corner pricing.

## Proposed change

Append the nearest four enterable houses in outdoor reach after the
ordinary candidates. Preserve the four indoor houses, the 16 obstacles,
fallbacks, order and tie rule. Use real wall surfaces at body height,
a stand-off of 0.85 m and clear ground outside roof, steps and openings.
Use the same perceived point, budget for route and stance comparisons,
waypoint area and leash. Continue to compare staying, continuing a
move, pressing and smoke wherever the caller does today.

| Situation | Expected result | Reason |
| --- | --- | --- |
| Open to incoming fire with a short trip to the outside wall | Take it and hold | Hard screen nearby |
| Halt in contact | Same, inside the slot leash | The same solver supplies the destination |
| Room better or only the room in bounds | Room can win | Both compete on their ordinary scores |
| Order, lock or garrison | Leave the soldier alone | All current guards stand |

No action state or command. The existing local cover task owns the
claim, hop or native movement, stop, hold and release. Retain its
interruptions and hand-back on every exit. Do not divert a soldier
already sheltered indoors to a new outdoor choice against his orders.

## Implementation and verification

Verify the base failure and surface assumptions in VR. Exercise the
incoming reaction with and without Driven Movement, Halt, the inside
winner, rejected samples, mission constraints and the off comparison.
Run the static checks, build, harness checks, focused test and full
suite including locality. Recheck a suite failure alone.

### Town comparison fixed before the fights

One working build, off and on, both dev switches off. If time permits
repeat with both dev switches on. Twelve pairs per comparison, matching
Sofia, Neochori and Kavala by slots 1, 3, 4 and 6, 150 s per fight.
Use the existing contact clock. Measure where the chosen trips go by
trigger, mean horizontal metres to the destination, searches without a
place, contact time moving, still in the open and holding. Look for more
successful shelter and fewer empty searches. Check search milliseconds
(mean and 95th percentile) at Halt and under fire and report frame rates.

Before the fights the VR test showed that a lone leader can arrive and
immediately hand back for lack of an anchor. Count starts at 0.5 m
progress toward the goal, arrivals on an arrived action close and holds
separately. Include
every trip with a movement order in exposure to hits en route. Include
every second of hold, including outside contact. Count hits over 0.01
including lethal hits. Inspect starts without arrival and time spent
still over ten consecutive seconds, by cause. Follow each started
failure for any such stop below 0.5 m/s after progress, including the
brake starting within two seconds of closure. Stop observing at death,
new cover order, hold or the end of the fight. Compare all cover travel
together and distinguish driven and native movement in delivery.

Harm against off, with 95% paired intervals, is any of the following.

- Arrival share of started trips more than five percentage points lower.
- Hits per 100 ordered trips more than 25% higher.
- Hits per 100 seconds of hold more than 50% higher.
- Attacker ground gained at least 10 m lower, sustained stops at least
  five points higher, or at least 1.5 more dead per fight on both sides.

Use paired fight differences and a Student interval with 11 degrees of
freedom. For pooled rates use the paired delete-one jackknife and the
same multiplier. For relative harm test on less 1.25 or 1.5 times off
against zero. Require the interval to clear the line to call harm.
An interval spanning it leaves harm unresolved. Report long stops as
counts, with no extra threshold on the difference. Inspect failures
before proposing travel changes. A geometric opportunity cannot
establish that the soldier will get there or fight better.

## Results and handoff

### As built

- `cover_collect` reuses the static-object pass that used to discard
  enterable houses. Sort these separately by distance to the search
  start. Evaluate up to four after the existing hard obstacles, bushes
  and terrain. This costs extra geometry but never takes a slot from
  another object or suppresses an old fallback. The indoor pass still
  uses its own radius and its own four houses. No changed score, pursuit
  rule, task, command or release. The existing order breaks ties.
- `cover_eval_outdoor` keeps its original return and gains a trailing
  optional wall flag. Only these new samples use the full box exit
  instead of clipping it at 8 m, which could start the ray indoors.
  Use the dominant normalised box coordinate to pick the face. Cast
  square to it at 0.90 m up, at most 2.5 m. Require the house itself,
  a face pointing out within about 45 degrees, and no door selection.
  Step 0.85 m along the horizontal face normal and ground the result.
  Recheck the house within one metre at 0.60 m against fire geometry.
  An opening, a roof overhead or a solid step above 0.35 m vetoes the
  place. Movement permissions, leash, clearance, reservations and
  protection apply at the corrected foot. No soft fallback for a wall.
  Against an unknown direction retain the existing hard-object rule.
- Skip this additional pass for a soldier already under a house roof.
  This conservative choice includes porches. It avoids drawing an
  indoor guard out by this path. A room can still be chosen through
  the existing indoor path. Contact and voluntary slots share the new
  geometry and retain their own admission checks. The reactive intents
  in this build are `fight` and `evade`. Halt can ask with `hold` or
  `evade` depending on fire permission.
- No list-return preparation was needed. The cover module changes are
  behavioural. Registration, weight and the generated shard plan are
  mechanical. The test, comparison and documentation stand separately.

### Controlled test

`test_house_walls` uses `Land_i_House_Small_02_V1_F` raised 10 cm on VR.
The south face was 3.74 m south of the origin. The west door reported
the selection `door_1` when shut. The focused test rejected it shut
and open, a second house overhead and a block raised as a half-metre
step. It checked both position types, the interior winner, the old
result with walls off, all three intents, raw voluntary slots, PATH
and MOVE, a garrison, a simulated player leader without permission,
a narrow and wider HOLD area and an indoor soldier.

The final fixture against archived base `e170db78` failed just the
assertion that the outside wall must compete with the room. On the
working build, a scripted one-metre bullet pass sent a follower into
a protected outdoor hold in 2.03 s by direct hop, 1.90 s by native
order with Driven Movement disabled. A halted leader took 1.99 s.
Each chose the point 5.2 m away. In fixture development a reactive
leader without orders arrived by both methods and released for
“nothing to return to”. The existing return rule in
`bcombat_fnc_cover_take_order` explains this. The follower fixture
gives him an anchor. No change to that rule.

### The ordinary game

[Reproduction and definitions](../research/probes/town_corners/README.md#outside-house-walls).
Both dev switches off. Shares and distances pool the 12 fights per
arm. Changes are on less off with paired 95% intervals, in percentage
points for shares. Trips here are chosen cover actions, including
refusals before order. Empty searches exclude the already-covered
veto. The four contact rows partition 55,101 and 56,459 soldier-seconds.

| Measure | Off | On | Change [95% interval] |
| --- | ---: | ---: | ---: |
| Under fire, wall % | 0/840 | 169/859 (19.67) | +19.67 [14.89, 24.46] |
| Halt, wall % | 0/134 | 9/126 (7.14) | +7.14 [−0.19, 14.48] |
| Under fire, goal m | 9.19 | 9.89 | +0.71 [0.10, 1.32] |
| Halt, goal m | 5.11 | 5.34 | +0.23 [−0.26, 0.71] |
| Under fire, empty % | 118/1,212 (9.74) | 107/1,196 (8.95) | −0.79 [−4.59, 3.01] |
| Halt, empty % | 57/315 (18.10) | 92/341 (26.98) | +8.88 [1.82, 15.95] |
| Moving % | 33.63 | 33.29 | −0.35 [−1.37, 0.69] |
| Still open % | 48.22 | 46.96 | −1.26 [−4.58, 2.07] |
| Still close % | 7.26 | 7.37 | +0.10 [−1.49, 1.70] |
| In a hold % | 10.88 | 12.38 | +1.50 [−2.04, 5.03] |
| Arrived % of starts | 476/745 (63.89) | 511/774 (66.02) | +2.13 [−1.61, 5.87] |
| Hits per 100 orders | 477/946 (50.42) | 418/946 (44.19) | −6.24 [−20.82, 8.35] |
| Hits per 100 hold s | 47/6,072 (0.77) | 32/7,111 (0.45) | −0.32 [−0.72, 0.08] |
| Soldiers with long stops per fight | 3.00 | 3.42 | +0.42 [−1.29, 2.12] |
| Attackers alive | 20.00 | 20.00 | 0 [−1.88, 1.88] |
| Dead on both sides | 10.50 | 9.50 | −1.00 [−3.91, 1.91] |
| Attacker gain m | 51.74 | 46.63 | −5.12 [−16.83, 6.60] |
| Sustained stops % | 30.50 | 32.08 | +1.58 [−1.39, 4.56] |
| Frames/s | 55.99 | 55.26 | −0.73 [−1.83, 0.36] |

The five-point arrival loss is excluded overall. The relative harm
contrasts were −18.84 [−35.29, −2.40] hits per 100 orders and −0.71
[−1.30, −0.13] per 100 hold seconds. Both exclude the stated rises.
The five-point sustained-stop rise is excluded. Neither the ground
nor death line is settled. No line was crossed on its interval.
The arrival change under fire alone was +1.93 [−2.90, 6.75] points.
Halt alone at +4.49 [−10.85, 19.83] leaves a large loss possible.

The wall was used often under fire. The chosen trip lengthened.
Room choices fell from 226 to 142. The shift in open or holding
time is inconclusive. More Halt searches came up empty, against the
intended result. No old candidate is removed for a given search.
These pairs match layouts. Who was still looking, and from where,
could change after the first move. Sofia alone accounted for 26 of
the 35 extra empty searches (29/102 to 55/140). The wall never ranked
first at Halt there. It did so 11 times in Neochori and three in Kavala.

### Delivery with both dev switches off

| Wall trip | Chosen | Ordered | Started | Arrived | Held | Median s to arrival | Long stops |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Under fire | 169 | 162 | 145 | 72 | 67 | 6.19 | 11 |
| Halt | 9 | 9 | 8 | 8 | 8 | 3.53 | 0 |
| Driven only | 40 | 40 | 36 | 28 | 27 | 4.02 | 1 |
| Native only | 56 | 56 | 46 | 14 | 14 | 7.71 | 4 |
| Driven first, also native | 39 | 39 | 38 | 20 | 18 | 7.99 | 3 |
| Native first, also driven | 36 | 36 | 33 | 18 | 16 | 7.01 | 3 |
| No order | 7 | 0 | 0 | 0 | 0 | — | 0 |
| Straight approach clear | 56 | 54 | 52 | 42 | 41 | 4.29 | 2 |
| Obstructed | 122 | 117 | 101 | 38 | 34 | 7.73 | 9 |

The three splits overlap. Arma takes the harder trips. The contrast
between methods is descriptive. Of 80 arrivals, 75 tested protected
at the height of the soldier's stance, four did not and one lacked a
reading. Three actual arrivals had a roof overhead. A close enough
native stop need not be on the assigned foot. The 75 resulting holds
ran 1,086 seconds without a recorded hit. There were 77 hits on the
171 ordered wall trips.

Of 73 starts without arrival, 53 timed out, 14 died, three remained
open at the end, two met an order under attack and one had the order
replaced. At timeout the median distance still to go was 4.64 m.
Only two were inside 2.2 m. The evidence points to routes around
obstacles more than to braking in the last metre. No small travel
repair was demonstrated.

Across all cover trips 36 soldiers had 41 long stops off, 41 soldiers
had 43 on. Count a soldier once per fight, and once per cause even
when causes overlap. Timeout accounted for 31 / 35 soldiers, dropped
order 3 / 2, replacement 2 / 3, dragged off by attack 1 / 0 and
order under attack 0 / 1. The 11 wall stops comprised ten timeouts
and one order under attack. A stop can continue after release and
need not be a stuck movement controller.

### Search cost

Milliseconds per real request, mean / 95th percentile. Halt includes
the early veto. Under fire includes comparison with the alternatives
when a search ran. The changes in mean cost weight each fight equally.

| Both dev switches | Trigger | Off | On | Paired mean change [95% interval] |
| --- | --- | ---: | ---: | ---: |
| Off | Halt | 1.57 / 4.00 | 1.63 / 4.00 | +0.12 [−0.14, 0.38] |
| Off | Under fire | 6.40 / 11.00 | 8.13 / 15.00 | +1.86 [1.46, 2.27] |
| On | Halt | 1.78 / 4.01 | 2.07 / 5.00 | +0.28 [0.07, 0.50] |
| On | Under fire | 7.44 / 12.01 | 8.94 / 15.00 | +1.68 [1.13, 2.23] |

Without the veto the corresponding Halt means off / on are 1.93 /
1.94 ms in ordinary play and 2.14 / 2.50 ms with the dev switches.
With ordinary behaviour the fight means ranged from 54.5 to 58.8
frames/s off and 53.5 to 59.2 on. With both dev switches they ranged
from 51.6 to 56.1 and 49.9 to 55.8. All simulation / wall ratios
rounded to 1.00. The two distributions of work can differ between
fights. The timers include any scheduling delay inside a request.

### Both dev switches on

Another 12 pairs, 55,727 and 56,806 contact soldier-seconds.

| Measure | Off | On | Change [95% interval] |
| --- | ---: | ---: | ---: |
| Under fire, wall % | 0/698 | 147/768 (19.14) | +19.14 [13.90, 24.38] |
| Halt, wall % | 0/234 | 20/209 (9.57) | +9.57 [3.90, 15.24] |
| Under fire, goal m | 9.67 | 9.91 | +0.24 [−0.47, 0.95] |
| Halt, goal m | 5.29 | 5.24 | −0.05 [−0.39, 0.29] |
| Under fire, empty % | 120/992 (12.10) | 106/1,143 (9.27) | −2.82 [−8.08, 2.44] |
| Halt, empty % | 108/528 (20.45) | 105/504 (20.83) | +0.38 [−4.63, 5.39] |
| Moving % | 32.99 | 32.24 | −0.74 [−3.51, 2.02] |
| Still open % | 44.65 | 45.59 | +0.94 [−3.89, 5.77] |
| Still close % | 8.53 | 8.60 | +0.07 [−2.90, 3.04] |
| In a hold % | 13.84 | 13.57 | −0.26 [−3.86, 3.33] |
| Arrived % of starts | 471/717 (65.69) | 510/751 (67.91) | +2.22 [−4.49, 8.93] |
| Hits per 100 orders | 383/904 (42.37) | 341/949 (35.93) | −6.44 [−13.92, 1.05] |
| Hits per 100 hold s | 74/8,016 (0.92) | 63/7,894 (0.80) | −0.13 [−0.75, 0.50] |
| Soldiers with long stops per fight | 3.58 | 2.75 | −0.83 [−2.67, 1.00] |
| Attackers alive | 20.83 | 21.25 | +0.42 [−1.05, 1.89] |
| Dead on both sides | 9.00 | 9.17 | +0.17 [−2.02, 2.35] |
| Attacker gain m | 44.09 | 49.97 | +5.88 [−2.10, 13.85] |
| Sustained stops % | 31.08 | 31.58 | +0.50 [−3.43, 4.43] |
| Frames/s | 54.07 | 53.63 | −0.44 [−1.63, 0.74] |

The relative contrasts were −17.03 [−25.93, −8.13] hits per 100
orders and −0.59 [−1.40, 0.22] per 100 hold seconds. The arrival,
travel hit, ground and stop lines are excluded by the primary
measures. Hold hits and deaths remain unresolved. No harm line
was met. The arrival change under fire was +0.49 [−7.55, 8.52]
points and at Halt +11.35 [2.92, 19.79]. Neither this Halt result
nor the extra empty searches with both switches off recurred
clearly in the other comparison.

| Wall trip | Chosen | Ordered | Started | Arrived among starts | Held | Median s to arrival | Long stops |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Under fire | 147 | 139 | 114 | 67 | 64 | 6.11 | 10 |
| Halt | 20 | 20 | 15 | 12 | 12 | 3.28 | 0 |
| Driven only | 46 | 46 | 42 | 37 | 35 | 4.48 | 0 |
| Native only | 57 | 57 | 36 | 14 | 14 | 7.50 | 4 |
| Driven first, also native | 28 | 28 | 27 | 13 | 12 | 8.48 | 4 |
| Native first, also driven | 28 | 28 | 24 | 15 | 15 | 10.04 | 2 |
| No order | 8 | 0 | 0 | 0 | 0 | — | 0 |
| Straight approach clear | 56 | 54 | 45 | 41 | 42 | 4.44 | 1 |
| Obstructed | 111 | 105 | 84 | 38 | 34 | 8.32 | 9 |

One more native trip arrived without recorded half-metre progress.
Count its hold and exclude it from both sides of the arrival fraction.
Of 80 arrivals, 77 tested protected. The 76 holds ran 913 seconds with
no recorded hit. There were 79 hits on the 159 ordered wall trips.

Of 50 starts without arrival, 31 timed out (median 6.34 m left, none
within 2.2 m), eight died, five were open at the end, three had an order
replaced, and one each had an order under attack, a dropped move or a
stop by another order. Across all trips 43 soldiers had 46 long stops
off and 33 had 36 on. By cause, timeouts affected 33 / 29 soldiers,
order replacement 6 / 4, death after a long stop 3 / 0, dragged off by
attack 2 / 0, dropped order 1 / 0, open at the end 0 / 1. Nine wall
stops followed timeouts and one followed an order replacement.

### The ordered point and where he ended

The first comparison showed three wall arrivals under overhead
geometry. In the second, also sample the same house overhead on the
way and recheck the assigned point at action closure. **None of 159
ordered wall destinations had a roof overhead on recheck.** At 0.2 s
intervals, 24 trips passed under the same roof (18 failures and six
arrivals). All involved native movement. Four arrivals ended there
with a knee or chest obstruction to the goal, 2.17–2.71 m short.
Two were at metal sheds and two at large houses. A roof can include
eaves or a porch. These observations do not identify a door crossing
or guarantee an exclusively outdoor route.

This distinction matters in `bcombat_fnc_task_move_to_cover`. Its
arrival check accepts shelter close to the goal and can accept a
completed or stopped `moveTo` within 2.8 m. Exclude every roofed wall
landing from successes as a sensitivity check. The overall arrival
change becomes +1.74 [−1.89, 5.37] points with ordinary behaviour
and +1.69 [−5.17, 8.55] with the dev switches. The latter leaves a
five-point loss possible. Changing the owner's stopping rule would
not route a man around the house. Keep the ordinary movement policy
and inspect these paths before attempting a travel change.

### Checks and handoff

The default is on. House walls took about one in five reactive choices
in each comparison. Clear approaches delivered far more often than
obstructed approaches. This is a real source of cover, with additional
search cost and a large remaining route problem. There is no evidence
here for changing the score or for extending the last stride. The first
place to watch in play is a short trip in a street with the wall beyond
a door or a corner. Check which side of the wall Arma stops on.

Twelve pairs have little power for deaths, rare hits, or differences
within a town. Repeated trips by the same soldier share ground and
opponents. The unit of uncertainty is the matched fight, and a
difference between clear and obstructed routes is not a comparison of
movement methods on identical trips. The intervals are individual
intervals across many measures. Neither set of fights establishes an
improvement in fighting from cover, a safe route to every wall, or the
experience in a player-led squad. No human playtest.

All 48 fights passed the mission and script checks. The comparison
reader and an independent recount agreed on contact time, travel and
hold exposure, long stops and harm contrasts. The saved logs in
`.hemttout/walls/towns` have these SHA-256 digests, concatenating off
then on in file-name order within each pair of arms.

- Addon `92e0265d4a17d8e000cf9e3b2e0ea7dea2aaf54e4b0922c55d17c25f4ed8bd26`
- Ordinary `d7717490bf467d1070613111ac317a2019a2286e3e3e28f408a5e13fc6316b25`
- Both dev switches `4f6d1d8d6dc1dc63b35b84f079f3c343ade0786b195de507d5b677e0f0867e77`

The static check, unbinarised build, five-part harness self-test and
focused VR test passed. The ground check cleared both positions with
16 m of room on the available map of 133 tests. The three new reader
tests passed. Of 53 tests discovered across the town probe, 52 passed.
The earlier `test_houses.py` check of the private question expects
`corner_place` in the working addon. That function belongs to the
unmerged experiment and is absent on this base. Left that check alone.

The full suite ran once with the client and automatic scheduling.
**142 passed, one failed, none skipped, zero script errors.** The
house test and all client tests including locality passed. In
`test_moving_start` the crouched 135-degree run strayed 0.31 m,
over its 0.30 m limit. The one isolated run passed at 0.08 m.
This case directly exercises a hop that takes over a moving soldier.
No house search change was indicated. The original suite verdict
remains a failure. The saved reports in `.hemttout/walls` are
`baseline.rpt` (archived base), `focused.rpt`, `suite.rpt` and
`moving_start.rpt`. The same directory holds the text summaries
`regular.txt` and `dev.txt`.

**Next action.** On `master` (`b431ca76`). Next: [the way to a wall
when the straight line is blocked](wall_route.md), starting with the sheltered stops
short of a wall at sheds and large houses, on the existing movement
task before changing arrival; then the worth of a corner on these
places as a separate arm.

## The coordinator's review and gate, 26 December 2026

**Built in 31 minutes of 100. Merged on the maintainer's word, 26 December 2026** (`b431ca76`): it changes what a soldier does by default, with every switch off. Not played.

**Read.** The change is in `cover.sqf` alone: enterable houses that the collection used to leave to their rooms are kept in a list of their own, the nearest four are passed through the existing outdoor evaluator after everything else, and a spot is kept only where a ray square to the house's side meets real wall of that house, away from a door, with nothing overhead and nothing at his feet. The scores, the reservations, the leash, the permissions and the executor are the existing ones. With `bcombat_cover_house_walls` false the collection is as before. A soldier under a roof gets no outside candidates.

**Gate.** `master` merged into the branch (one conflict in the town runner, both panels kept; the house observer's test now skips where its copied function is absent). The suite once on that tip: 143 of 143, `test_hc_locality` passed, no script errors. After the later merge of the second-host tool into `master`, which changes the harness and not the mod, `master` merged again, `hemtt check` and the self-test pass; the suite was not run a third time. The builder's own suite had failed `test_moving_start` by a centimetre and passed it alone.

**Reading of the figures** (the builder's, 12 pairs for each comparison):

- **It is used.** With both dev switches off a fifth of the cover moves under fire go to a house wall (169 of 859) and rooms are chosen less (226 to 142). At a halt it is rare (9 of 126).
- **Getting there is the weak part, as expected.** Of 145 wall trips started under fire 72 arrived. By driven movement alone 28 of 36, by Arma's order alone 14 of 46; with a clear straight approach 42 of 52, obstructed 38 of 101. Those that failed were a median of 4.6 m short when the time ran out, so the fault is the way round, not the last step. Arrivals over all cover trips did not fall (63.9% to 66.0%, +2.1 [−1.6, 5.9]).
- **Once there it holds.** 75 holds at a wall ran 1,086 s without a recorded hit. Hits per 100 s of any hold 0.77 to 0.45 (−0.32 [−0.72, 0.08]).
- **No harm line crossed; two not settled.** Attacker ground −5.1 m [−16.8, 6.6] against a line of 10, deaths −1.0 [−3.9, 1.9] against 1.5 more.
- **Cost.** A search under fire 6.4 to 8.1 ms in the mean and 11 to 15 ms at the 95th percentile. Frame rate 56.0 to 55.3, not established.
- **Not explained.** More halt searches came up empty (18.1% to 27.0%, +8.9 [1.8, 16.0]). No candidate is removed for a given search and most of the rise is in one town where no wall ranked first, so it reads as fights that went differently; it is not shown to be that.
- **No visible change in where time is spent:** still in the open 48.2% to 47.0%, in a hold 10.9% to 12.4%, both inside their intervals.

**Open after a merge:** the way to a wall when the straight line is blocked (by the maintainer's word a matter to fix from here, with driven movement first); the corner worth of [a place with an end](corner_places.md) tried on these places as a separate arm; play.
