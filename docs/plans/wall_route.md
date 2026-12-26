# Getting round an obstacle on the way to cover

[Reachable cover](../decision_roadmap.md#reachable-cover) · 27 December 2026 · Base `2a8a9f59`

## Decision and scope

A soldier who has chosen a place in shelter needs a way to it. The
[house wall comparison](house_walls.md) showed him getting there in
42 of 52 starts with a clear approach but only 38 of 101 obstructed
starts. Diagnose the whole trip before deciding what to change.
Keep the authority, physical clearances, turn rate, braking, locality,
fallback and hand-back of the ordinary cover task.

## Evidence before implementation

### What the existing movement does

The first probe can offer a short straight run or one bend. Both legs
together must fit 12 m and 1.35 times straight, the turn within 75°.
Only five bends passing the cheap checks get full inspection. An incoming
reaction refused for distance, obstacle or low obstacle can ask for the
whole route before it orders any movement. A squad without a leader
can also ask then. A launch buys the first 8, 6 or 4 m. A snap can finish
a stalled or threatened walk within 8 m. The native walk can ask again
when it makes no progress. Up to four route hops can take over during
that walk. Rooms ordinarily use the engine. A launch on the way to one
can still run outdoors.

The hidden planner can give a much longer, sharper way. The limit is
twice straight plus 15 m on a request up to 60 m away. Shortening checks
up to 32 shortcuts. Consecutive native points survive without any lane
check. The hop checks its start and watches the way ahead during motion.
An answer can therefore arrive promptly and still lead to a brake.
See [route answers](route_answers.md), [the silent handler](hop_wait_deadline.md)
and [the landing study](landing_of_hops.md).

The native phase gets **ten seconds outdoors**, with eight more once
for moveTo. A wounded soldier still gaining ground can get more.
Indoor travel gets 20–30 s, voluntary positioning six plus half the
straight metres, subject to its episode. An initial driven leg has its
own clock. A later hop can run past the native deadline. The solver's
four path measurements sample shelter along the straight chord. They
never ask a planner for the distance. Earlier [reachable cover tests](../research/reachable_cover.md#answer)
found a penalty alone could buy a distant fallback.

### Saved fights

A start means a movement order and at least 0.5 m nearer the spot.
Use the same action close as in the wall study. With the default
switches and walls enabled the 263 nonarrivals split as follows.
Blocked here means an obstruction on a knee or chest ray to the
destination. The old observer only cast these for wall trips.

| Destination | Starts | Failed | Timeout | Death | Fight ended | Other exits | Native only at timeout | Route hop then blocked at least once, timed out |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Wall, blocked | 101 | 63 | 48 | 10 | 2 | 3 | 20 | 28 |
| Wall, clear | 52 | 10 | 5 | 4 | 1 | 0 | 3 | 2 |
| Room | 107 | 58 | 30 | 10 | 8 | 10 | 29 | 0 |
| Other, approach unknown | 514 | 132 | 92 | 15 | 4 | 21 | 52 | 33 |
| Total | 774 | 263 | 175 | 39 | 15 | 34 | 104 | 63 |

Of the 53 timed-out wall trips, 30 had a driven route and all 30
recorded at least one handover after a block. The other 23 travelled
only by native order. This is already evidence against assuming no
route was requested. Across the other three sets of twelve fights,
the corresponding starts / failures / timeouts were 745 / 269 / 160
without walls, 751 / 241 / 148 with both dev switches and walls, and
717 / 246 / 153 with both dev switches without walls.

The first movement note suppresses several refusals including “too
far”. No record tells whether an unanswered request was ever made.
Do not impute these fields or a straight approach for a room. The
fresh sample below supplies separate counts.

### One observation run on the unmodified base

Six 150 s fights with ordinary settings, slots 1 and 3 in Sofia,
Neochori and Kavala. Only the mission recorded extra information.
The solver, hop and route calls ran once each. The observer counted
the existing bend filters, recorded request identity and inspected
the current lane again on a brake. A native PathCalculated event
records an answer from Arma. Multiple answers indicate planning
activity but do not prove why he stopped.

The first three numeric columns concern every trip. The remaining
columns concern failures only, so the last four can overlap. “Way”
means a polyline returned at least once, including an immediate clear
lane. “Brake” is a handover after a block.

| Place and straight chord | Starts | Arrive | Fail | Timed out | Native only | Asked | Way | Ran a route | Brake |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Wall blocked | 51 | 26 | 25 | 17 | 10 | 25 | 23 | 15 | 12 |
| Wall clear | 26 | 22 | 4 | 2 | 1 | 4 | 3 | 2 | 1 |
| Room blocked | 66 | 34 | 32 | 24 | 31 | 32 | 1 | 1 | 1 |
| Room clear | 3 | 1 | 2 | 0 | 1 | 2 | 1 | 1 | 1 |
| Other blocked | 107 | 59 | 48 | 24 | 32 | 48 | 29 | 15 | 11 |
| Other clear | 146 | 127 | 19 | 9 | 11 | 18 | 16 | 6 | 5 |
| Total | 399 | 269 | 130 | 76 | 86 | 129 | 73 | 40 | 31 |

**First probe.** Of 96 outdoor failures, 43 were too far, 37 met an
obstacle, ten were under a roof, two wounded, one each height, man,
busy animation and accepted. None returned low obstacle or destination
first. The 29 wall failures split 17 too far, ten obstacle, one man,
one wounded. The first 37 obstacle refusals sampled 1,336 bends. Of
these 164 exceeded 12 m, 354 more exceeded stretch, 112 more were too
sharp. All 706 left failed the cheap leg checks before the expensive
cut test. These are candidate counts. No single angle change admits
a blocked leg. Outdoor launches tried on 46 failures found three
plans. Rooms bypass the ordinary first hop. Two failed room trips
recorded a successful later probe. On the 130 failures, 86 travelled
only by native order, 24 native then driven, 14 driven then native,
six driven only. Of the 54 solely native failures outdoors, 33
timed out, ten died, four lost the move order, three had their order
replaced, three fights ended and one opening or duty was lost.
Thirty-two more solely native failures were going to rooms.
Of the 11 at exterior walls, ten timed out and one died.

**Planner versus body.** The 96 failed outdoor trips partition into
57 whose first returned way intersects a 0.25 m widened footprint,
14 with a clear first way, 17 with no way and an off-terrain refusal,
six with a long way round, one whose planner vanished and one without
a request. Of 202 returned ways including retries, none came later
than 0.4 s. Median delay 0.05 s, maximum 0.286 s. Twenty-one individual
requests lost their planner, so counting requests as trips would
overstate this loss. The median way was 14.98 m against 9.97 m straight,
median ratio 1.41. Of these ways 121 bent more than 75° and 162 crossed
at least one widened footprint. The footprint is a conservative bound,
not a claim that every such leg crosses solid masonry.

On the 52 outdoor timeouts, 38 first ways crossed a footprint (25 on
the very first leg), three did not and 11 never got points. Thirty-three
trips had an obstacle refusal at the route probe site. On review,
two of those calls repeated the direct probe with an empty answer.
They tried bends, which a probe with route points never does.
Of the 31 left, 12 also braked at a box on the way, and five others
only braked. So **36/52 (69%)** encountered at least one of the two,
one fewer than in the initial count on which the repair was chosen.
At walls alone it is still 13 + 8 − 6 = **15/19**.
An obstacle at the probe can also reflect the approach to the first
aim point. A blocked route is not certain failure. On outdoor trips
with a first way, 74/131 with an intersection arrived against 90/104
without one. This association includes the difficulty of the ground.

**At the limit.** Read speed, velocity towards the destination and
progress in the preceding second on expiry of the outdoor budget.
Rooms use the closing sample, which can already reflect hand-back.
Still means below 0.5 m/s horizontally. Closing means moving towards
the goal and at least 0.5 m nearer over the last second. The next
columns use the whole observed trip since the first order. The last
two can overlap and are read at closure.

| Timeouts | N | Still | Closing | Other | Median speed m/s | Travelled m | Left m | Still s | Screen at 0.6 m | Roof |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Wall | 19 | 11 | 8 | 0 | 0 | 12.53 | 5.21 | 5.97 | 8 | 8 |
| All outdoors | 52 | 33 | 11 | 8 | 0 | 12.50 | 8.54 | 6.21 | 18 | 19 |
| All trips | 76 | 48 | 14 | 14 | 0 | 16.62 | 6.86 | 7.12 | 35 | 34 |

The 11 closing outdoors had median speed 1.38 m/s with 1.35 m/s
towards the goal. Six were moving away at a median 2.16 m/s, two
others moving without sustained closure. The 33 still outdoors were
on MOVE (26) or ATTACK (7). Eleven of the 33 already had a close screen, 11 a roof, five
both. Across the outdoor timeouts, of 345.2 s still, 141.8 were on
an attack order, 65.8 within one second of a native plan answer,
127.4 within two seconds of suppression, 20.5 with a hop active and
6.1 with a route pending. These clocks overlap. On 22 trips Arma
reported at least two plans. The longest continuous stop on an outdoor
timeout was a median 4.06 s (quartiles 1.97 and 5.82). Three exceeded
ten seconds during the trip itself. We cannot distinguish every cause
of a stationary animation.

**The other side.** Reflect the first bent route across its chord
and ask for a clear lane on every reflected leg. One failed trip had
such a way with a lateral displacement of at least a metre. It had
8.32 m exposed against 4.88 on the original path at standing height
against the same perceived point. Zero demonstrated wrong-side choices.
This narrow test cannot rule out an asymmetric screened way. The
failure counts do not support attributing a loss to choosing sides.

**Where most trips are lost.** Timeouts lead with 76/130 (58%),
followed by death (23/130, 18%). Orders, interruptions and the end
of observation account for the remaining 31. Among the timeouts the
largest actionable group is an outdoor route refused or braked on
geometry (36/76, 47%), then indoor destinations (24/76, 32%),
then the other outdoor timeouts (16/76, 21%). No lost answer or
deadline problem of comparable size is apparent.

## Proposed change, before implementation

Repair the way, behind Dev: Body and `bcombat_route_bypass`. For an
ordinary outdoor cover request, if the shortened native answer cuts a
footprint, try a way past one or two corners of that object. Allow an
ordinary planned route's length and turn, using the existing follower.
Check the full legs and bends for room with the hop's own tests. Keep
the destination, use only the supplied threat point when comparing
ways, and keep the original answer as fallback. Bound the work to one
object and a few full tests. No changes to room, contact or voluntary
travel, shot choice, speed, steering, live collision checks, orders,
locks, ownership, release or the outside time limit.

A longer deadline might help the 11 still closing outdoors. It would
also leave many more men stopped. A different choice has little support
here. Only nine of 73 blocked outdoor failures had a clear scored
challenger within five points in the captured comparisons. This test
cannot see every unscored alternative. An extra handover alone still
gives the native order the same blocked route. No change to Dev: Cover.

### Comparison set before the fights

Use one build with both dev switches on, twelve matched off / on pairs
in the three towns, slots 1, 3, 4, 6, 150 s. Seek more arrivals per
start overall, on obstructed approaches and at house walls. Compare
seconds from the first half metre of progress to arrival, and seconds
exposed to the original perceived point en route. Use the same sample
for both arms. Report the number of trips that actually used a repair.

Harm is more than 20% more hits per 100 ordered trips, one more
soldier a fight stopping over ten seconds on a failed trip, 10 m less
attacker ground, 1.5 more dead per fight, five points more sustained
stops or a loss of one frame per second. Use paired 95% Student
intervals with 11 degrees of freedom. For pooled rates and times use
a paired delete-one jackknife with the same multiplier and compare
on less 1.2 times off for hit harm. Require the whole interval beyond
a line for harm. A straddled line remains unresolved.

## Implementation and verification

The outdoor cover task passes the perceived point and threat it
already has to the route request, plus the Halt area at launch where
applicable. A leader's area would otherwise move with him. No slot
means no repair on a Halt. The request cache distinguishes the extra
context. A promoted contact uses its updated threat on the next
request. No new request is made for the sake of finding a detour.

After ordinary shortening and before accepting the length, test up to
six legs against the same 0.25 m half-width as the live watch. Try the
first intersecting footprint in collection order on the first such leg.
Use its Geometry box in model space and allow 2 m on both axes beyond
each corner for the turn. Place the feet at terrain height. Stay inside
the original box query radius. Recheck cover permission for the goal
and each new bend, and the original Halt area for each bend. Take one
corner or two adjacent ones, up to 60 m
total and within the usual stretch. Check at most the three shortest
survivors of the footprint checks, using the full upright hop tests
on every leg and a capsule across each cut. Price length less the
ordinary shelter credit of 0.6 per screened metre against the original
point. Without a point use length alone. No change to the cover score.

An empty result keeps the planner's way. A successful result goes through
the usual route admission, first-stride probe, steering and live watch.
The two-leg hop is unchanged. No change to turn speed, animation, clean-up
or command sites. The [command inventory](../command_ownership.md)
names the extra source of points. An answer missing the goal by over
2.5 m still fails before this check. A clear immediate lane never needs
one. A footprint containing either end can defeat all the detours.

### VR

In [the test](../../tools/test_harness/bcombat_test.VR/tests/test_wall_route.sqf)
a raised `Land_i_House_Small_02_V1_F` and a `Land_Net_Fence_8m_F` each
cut the straight line. Give the route callback a reproducible crossing
pair of points, then separately send a soldier on the real incoming-fire
cover task. He starts on the threat side. The goal is fixed to test the
journey independently of the solver. The live house trips must use the
checked bends. An ordinary clear native plan around the fence is fine.

| Live case | Straight m | Driven route m, rounded | Order to arrival s | Left m |
| --- | ---: | ---: | ---: | ---: |
| One house corner | 10.63 | 14 | 4.16 | 0.88 |
| Two house corners | 11 | 23 | 6.17 | 0.94 |
| Fence | 13 | 17 | 5.22 | 0.38 |

All three arrived in the focused test, without entering the footprint
on the sampled way. PATH, MOVE, a player group without permission,
a HOLD area short of the goal and a mission stop prevent the trip.
A man on the spot and a slot too small for the bends prevent repair.
Either switch off leaves the supplied crossing answer unchanged.

Two earlier fixture assertions failed. A single wide bend already
clears this fence. And the moving test can refresh the first point at
launch 1.4 mm above its earlier height. Compare the bends and destination
exactly, leaving that starting sample out. Both runs reached all three
spots. Logs under `.hemttout/route` are `fixture.rpt`, `focused.rpt`
and `final.rpt` in order.

## Town results

All 24 fights passed. One working build, both dev switches on, only
`bcombat_route_bypass` changed. Off is the comparison within this
build. The earlier ordinary runs above are evidence for the diagnosis,
not control fights for this change. Match on town, orientation and slot.
Differences are on minus off with paired 95% intervals. Percentages use
pooled counts. “Blocked” is still the pair of rays at selection. The
planner can start later from another spot, and the widened Geometry
test can reject a line those rays accept.

| Arrivals / starts | Off | On | Change, points |
| --- | ---: | ---: | ---: |
| All | 607/923 (65.8%) | 586/894 (65.5%) | −0.22 [−6.12, 5.69] |
| Blocked | 269/532 (50.6%) | 252/510 (49.4%) | −1.15 [−8.66, 6.36] |
| Clear | 338/391 (86.4%) | 334/384 (87.0%) | +0.53 [−3.24, 4.31] |
| Outdoor blocked | 192/379 (50.7%) | 190/348 (54.6%) | +3.94 [−7.09, 14.96] |
| Wall | 94/157 (59.9%) | 102/148 (68.9%) | +9.05 [−6.32, 24.41] |
| Wall blocked | 58/109 (53.2%) | 58/98 (59.2%) | +5.97 [−10.94, 22.89] |
| Room | 97/175 (55.4%) | 78/180 (43.3%) | −12.10 [−19.61, −4.59] |

Wall arrival rates rose on average but arrivals at obstructed walls
numbered 58 in either arm. The between-town variation is large.

| Town | All off → on | Blocked off → on | Walls off → on | Repaired and started, arrived / started |
| --- | ---: | ---: | ---: | ---: |
| Sofia | 261/374 → 225/334 | 110/205 → 90/184 | 22/43 → 26/52 | 13/13 |
| Neochori | 235/358 → 229/340 | 104/205 → 95/180 | 48/74 → 44/52 | 19/19 |
| Kavala | 111/191 → 132/220 | 55/122 → 67/146 | 24/40 → 32/44 | 10/10 |

### What the repair reached

There were 1,471 checks in 602 distinct trips. In 61 replies for
53 trips there was a way. In 46 trips the hop started with those
exact points. Of the 46, three fights ended before the soldier made
0.5 m of progress, and one order was replaced. **42/42 who made that
progress arrived**, 23 with a one-bend repair, 19 with two. Of these
42, 24 started with an obstructed chord, including 13 going to an
exterior wall. Another four reached walls with a clear initial chord.
The last leg was driven for 39, native for three. Some men needed
the fallback or a second route. The success of these selected trips
does not establish how many would have arrived anyway.

There is little room for a detour if the start or goal itself fails
the 0.4 m leg clearance. Count the original shortened replies on
outdoor trips, including retries and requests outside the change.
Here “crosses” means the 0.25 m test on up to six legs. An end can
fail the clearance on **any** object in the original collection.

| Original replies | All | Crosses | Start alone fails | Goal alone fails | Both fail | Both free among crossings |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Outdoor off | 1,566 | 1,194 | 295 | 365 | 273 | 261 |
| Outdoor on | 1,488 | 1,124 | 289 | 350 | 243 | 242 |
| Wall off | 412 | 325 | 104 | 49 | 43 | 129 |
| Wall on | 382 | 332 | 103 | 87 | 57 | 85 |

This is also visible counting each failed start once. Of 122 outdoor
timeouts with the repair on, 82 had an intersection in the first
shortened reply, 63 of them with an end already inside a widened box.
At walls it was 21 of 29 among 31 timeouts. These may be legal places
near solid walls. An enclosing rectangle also includes recesses and
porches. No inference that the soldier is inside masonry follows.

### Time and exposure

Means in seconds. Arrival times include successful starts only. Exposure
counts time from first order on all sampled starts including failures,
sampled about every 0.1 s to closure while alive. Test a hard screen at
1.2 m to the trip's original perceived point. There were 917 of 923
starts with a point off and 886 of 894 on. A screen can change on the
way. The count does not know who can actually fire at the soldier.

| Clock | Off | On | Change |
| --- | ---: | ---: | ---: |
| First progress to arrival | 4.69 | 4.16 | −0.53 [−1.00, −0.07] |
| Same, blocked | 6.62 | 5.88 | −0.73 [−1.36, −0.11] |
| Same, walls | 4.84 | 4.51 | −0.34 [−1.60, 0.93] |
| First order to arrival | 7.34 | 7.13 | −0.20 [−1.02, 0.61] |
| Same, blocked | 9.74 | 9.71 | −0.03 [−1.25, 1.20] |
| Same, walls | 7.07 | 6.99 | −0.08 [−1.20, 1.05] |
| Exposed | 1.96 | 2.39 | +0.43 [−0.06, 0.92] |
| Exposed, blocked | 2.56 | 3.32 | +0.76 [0.09, 1.43] |
| Exposed, outdoor blocked | 2.34 | 2.82 | +0.47 [−0.04, 0.99] |
| Exposed, walls | 2.12 | 2.37 | +0.25 [−0.83, 1.32] |

Progress starts when he is 0.5 m nearer, which can be late in a
detour. That clock got shorter. The order clock shows no clear
shortening. Fewer arrivals at rooms, often long journeys, can shift
the mean even though no room trip received a repair. Exposure on
obstructed approaches rose. The change is less clear when rooms are
excluded. These are whole fights and subgroup results are exploratory.
The same soldiers do not face the same choices in both arms.

### Harm and cost

| Per fight unless marked | Off | On | Change | Harm line | Judgement |
| --- | ---: | ---: | ---: | ---: | --- |
| Hits per 100 orders | 35.01 | 40.83 | +5.82 [−4.30, 15.95] | +20% relative | unresolved |
| Men stopping over 10 s | 3.75 | 4.08 | +0.33 [−1.06, 1.72] | +1 | unresolved |
| Ground, m | 49.10 | 45.08 | −4.03 [−14.55, 6.50] | −10 | unresolved |
| Dead, both sides | 9.42 | 10.00 | +0.58 [−1.26, 2.43] | +1.5 | unresolved |
| Sustained stops, % | 31.50 | 32.67 | +1.17 [−2.24, 4.57] | +5 points | excluded |
| Frames/s | 57.37 | 57.69 | +0.33 [−0.08, 0.73] | −1 | excluded |
| Attackers alive | 20.08 | 20.50 | +0.42 [−1.03, 1.86] | — | — |

The hit counts were 404/1,154 and 463/1,134. Against 1.2 times the
off rate the paired interval is −1.18 [−12.15, 9.79] hits per 100.
Keep the two orders still open when observation ended, one per arm,
in that denominator. Neither had made the first half metre. For one
arrival, independently rounded clocks differ by a centisecond in the
wrong direction. Count zero seconds from progress there. Long stops
use the wall study's rule, counting each man once per fight after a
failed start, including the last brake after closure.

The new check alone took mean 0.75 ms, 95th percentile 3.00 ms,
maximum 9.00 ms in the route callback. This includes quick refusals.
The original shortening cost is separate. No harm threshold was
crossed on a whole interval. Twelve pairs leave meaningful costs
possible, particularly under fire.

## Checks and handoff

The [observer and reader](../research/probes/town_corners/README.md#following-the-way-to-cover)
reproduce the counts and can export each failed start. The four earlier
arms gave 1,019 rows under `.hemttout/route/saved.csv`. The six new
ordinary fights gave 130 in `observe.csv` in the same directory. The
new logs are under `.hemttout/route/towns`. Hash the logs in file name
order within each arm.

| Run | SHA-256 |
| --- | --- |
| Unmodified observation addon | `bb3403706e49a1172d79d2797a8f1a90c37e7259f5bc75818a6267334f33b69f` |
| Observation logs | `1cf5936ca17ef52e3bf0e27a447410879f61ddbe316b4901d6f53457e996191f` |
| Comparison addon | `70b0b4e428fb6bac90c3fc5f2b32d7dd68b035ab8828750d471dbad1a58a1f03` |
| Off logs | `aa8099c7ac697122ffe65089640e2ea3aa6e5248026ca1a2ef1e528caa2a6150` |
| On logs | `57cb284b59a50b87c8e49322441f84e7ce1f83bd4f3322200ffa3033bd182c97` |

Static check, unbinarized build, all six harness self-test stages and
the focused route test passed. The reader tests passed 56, with one
existing skip for the absent corner-place evaluator. The full suite
passed 143/144 with no skips or script errors. Locality and the new
test passed, the three journeys taking 4.01, 5.80 and 5.29 s in that
mission. In `test_corner_orders` the “returns” fixture left position
before it sat or took a turn. It was on ATTACK. The test passed alone
once with two turns. See `suite.rpt` and `corner_orders.rpt` in the
same directory. The failure was on a separate shard from the new test.
No change to that fixture.

The ground checker without an explicit log passes no host filter to
the history reader which expects one. Left untouched. With the saved
suite log, the fixture's 38 m radius passed against 134 other tests.
Nine had no observed ground. No human playtest or multiplayer order
trial beyond the automated suite.

**Decision for review.** Keep this behind Dev: Body. It delivered the
specific house trips in VR and some journeys in towns. It did not
establish a general increase in arrivals. The increase in exposure on
blocked trips and the loss of room arrivals warrant particular care.
There were no repairs on room trips. A change in which men go indoors
or what happens to them later in the fight could affect that result.

**Next action.** [Room at the ends](hop_ends.md). At the first failing end, record which object contains
it, how far inside the widened footprint it lies, and what the full
body rays and downward checks meet. Distinguish an enclosing rectangle
over free ground from a genuinely occupied spot. Where the destination
itself cannot take the body, compare reachable alternatives in the
solver before spending more time on turns. Do not relax the live brake.

## The coordinator's review, gate and decision, 26 December 2026

**Merged to `master` behind `bcombat_dev_body`** under the standing word for finished work behind a dev switch. Built in 37 minutes of 120.

**Read.** The change is `bcombat_fnc_route_bypass` in `route.sqf` and the request's context in the cover move. It is asked only with Dev: Body and Driven Movement on, for outdoor cover, not for a Contact or position move. A way is taken only when every leg passes `bcombat_fnc_hop_path_clear` and every turn the capsule test, so nothing the hop refuses today is run. Rooms and all other trips ask the planner as before. With the switch off the request is the old one.

**Gate.** The builder's suite after its last edit: 143 of 144, `test_hc_locality` passed, no script errors; `test_corner_orders` failed its returns fixture and passed alone. `master` had no change under `addons/` or `tools/` since the branch was cut. `hemtt check` clean and the reader tests run by the coordinator on the merged tip.

**What it is worth.** On the trips it reaches it works: 42 of 42 that made progress arrived, 24 of them with the straight line blocked, and the VR cases take 4.2, 6.2 and 5.2 s. It reaches few: 46 trips in twelve fights, of about 900 starts. Arrivals over all do not move (−0.2 points [−6.1, 5.7]), exposure on blocked trips rises by 0.76 s [0.09, 1.43] because a way round is longer, and no harm line is established either way. The fall in room arrivals (−12.1 points [−19.6, −4.6]) is not the repair's doing by the code, which rooms never reach; it is carried as an observation into the next measure. Kept on behind Dev: Body: a soldier who goes round the house and arrives is what is wanted, and the idea is not closed by the lack of a gain in the totals.

**The diagnosis is the larger result.** Where a driven move is refused or brakes, it is mostly not the way but the ends: the hop tests ground against each object's bounding rectangle, widened, and a cover spot 0.85 m from a wall, or a soldier who starts beside one, often lies inside it. Of 122 outdoor timeouts with the repair on, 82 had a way that crossed a footprint and in 63 of those an end was already inside one; at walls 21 of 29. So driven movement, the means meant to deliver soldiers to walls and corners, is refused at exactly those places, the trip falls to Arma's order, and at the time limit 33 of 52 stand still. Rooms are a separate matter: the planner gave a way in 1 of 32 failed room trips. **Next:** at the ends, test what is really there instead of the rectangle, without loosening what brakes a running hop.

## A change of area, 27 December 2026

In [the two-bend case](../../tools/test_harness/bcombat_test.VR/tests/test_wall_route.sqf)
the mission reduces a HOLD radius from 30 to 11.5 m. The goal is 11 m
away. Only the second bend lies outside. At `016e02a2` the cache
returned the old answer, a prepared retry reached the launch callback
and the running hop still held MOVE two seconds after the edit.

Only a successful Dev Body bypass now marks bends in its answer.
Reuse and the unscheduled launch check them against the live order.
Both a first hop and a retry pass that launch before taking control.
The running hop checks only the remaining bends on its ordinary
0.08 s guard, after checking for a replacement order. The same case
now rejects reuse and launch, then on an edit during travel brakes
with `outside waypoint` and restores MOVE. Native route points,
the original Halt slot and the destination checks are unchanged.

The first live fixture let a fresh waypoint issue a MOVE during the
run in three of ten copies. The order quite properly won. Starting
under a settled cover STOP isolates the radius edit. The same final
fixture failed on the original addon and passed 10/10 after repair.
See [the shared suite result](own_halt_cover.md#order-and-cleanup-review-27-december-2026).
