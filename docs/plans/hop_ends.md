# Room for a body at the ends of a run

[Reachable cover](../decision_roadmap.md#reachable-cover) · 27 December 2026 · Base `f4abdeb3`

## Decision and scope

A man can start beside a house wall and run to cover at another.
An enclosing Geometry box can forbid the move even on clear ground.
Find which objects do this before changing the test. Keep conservative
boxes wherever a wall can be invisible to a ray. Keep the movement
owner, arrival, orders, steering, live brake and hand-back.

## Evidence before implementation

The [route comparison](wall_route.md) recorded two flags per shortened
reply, without the object, depth or actual surfaces. Re-reading the on
arm gave 1,124 outdoor replies with an intersection, including retries.
289 had only the start in a widened rectangle, 350 only the goal and
243 both. At exterior house destinations the numbers were 103, 87 and
57 of 332. Of 122 outdoor timeouts, 82 had an intersection in the first
shortened reply and 63 an end in a rectangle. At house walls it was
21 of 29 among 31 timeouts. A route reply by itself says nothing about
which hop was refused or where its runner braked.

Use one new observation on the unmodified base with both dev switches
on, the same three towns and four slots. Inspect the ends at the time
of the actual refusal and the live block. Keep a separate count of
refusals for other reasons. A short clear ray alone cannot establish
free ground. Look for a positive return on the same object as well as
room for the body.

### What really lies at the ends

Twelve 150 s fights in Sofia, Neochori and Kavala, slots 1, 3, 4, 6.
The mission sampled each top-level hop probe refusal, including launch
attempts, and each live check that returned “blocked”. A repeat probe
counts again. The start is where he stands when checked, including at
a brake. The goal is the hop destination. Recollect the nearby boxes
and use the actual box test at both feet, with 0.4 m for a regular
probe and 0.25 m for a route start or live brake. An off-route check
uses 0.4 m. A route may only be checking the first strides. A goal in
a box need not be what stopped him on that frame.

| Events | Start only | Goal only | Both | Neither | Total |
| --- | ---: | ---: | ---: | ---: | ---: |
| All refusals and blocks | 1,148 | 689 | 989 | 1,230 | 4,056 |
| Obstacle, off the route or blocked | 845 | 377 | 772 | 542 | 2,536 |

The second row comprises 2,126 obstacle refusals, 161 off-route
refusals and 249 blocks. It leaves out wounds, stance, distance,
occupancy and other guards. On these 2,536 events there were 3,107
end/object pairs. Overlapping objects count separately.

At an end cast 0.35 m each way along and across the leg, in both
directions at 0.3, 0.8, 1.3 and 1.7 m above terrain, in GEOM, FIRE
and VIEW. Read the actual object's returns. Drop five rays at centre
and offsets of 0.25 m. Run the existing kneeling and standing
capsules on the central 0.6 m with boxes omitted. A return through
the body, a failed capsule or ground more than 0.35 m up counts as
tight. This can include a neighbour. Report a roof or a raised
endpoint separately where otherwise clear. Of the rest require
positive returns on the object in GEOM and FIRE in a fan of eight
rays at 0.65 m out to 3.5 m. Otherwise mark uncertain. Always keep
a clear-looking wall or fence uncertain. “Free” means evidence of
room at his feet, without certifying any approach.

| Kind | Start | Goal | Free (%) | Tight | Roof/floor | Uncertain | Median box x × y × z, m | Median depth, m |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Enterable house or shop | 557 | 419 | 697 (71%) | 134 | 4 | 141 | 13.92 × 13.98 × 11.51 | 0.93 |
| Tree or bush | 889 | 525 | 364 (26%) | 189 | 0 | 861 | 8.14 × 7.16 × 8.64 | 0.81 |
| Shed or garage | 181 | 70 | 119 (47%) | 44 | 11 | 77 | 14.67 × 6.60 × 6.61 | 0.27 |
| Unfinished building | 56 | 24 | 59 (74%) | 10 | 1 | 10 | 16.97 × 20.34 × 10.16 | 1.39 |
| Damaged building | 23 | 34 | 18 (32%) | 34 | 0 | 5 | 10.03 × 16.24 × 11.33 | 1.85 |
| Wall | 29 | 166 | 0 | 180 | 0 | 15 | 7.99 × 0.52 × 2.27 | 0.13 |
| Gate or fence | 17 | 0 | 0 | 11 | 0 | 6 | 5.89 × 0.84 × 3.19 | 0.27 |
| Other | 43 | 74 | 16 (14%) | 80 | 0 | 21 | 1.95 × 0.80 × 0.82 | 0.26 |

No rocks observed. The gate was `Land_Stone_Gate_F`. Unclassed terrain
objects use their mesh names. Depth is distance to the nearest side of
the widened box in model space. The [reader](../research/probes/town_corners/ends.py)
exports the class, mesh, dimensions, depth, individual ray and capsule
results for every overlap including the other refusals. Across all
4,257 overlaps, houses had room in 895 of 1,385. Trees had room in
406 of 1,770 with 1,083 uncertain.

For the geometric events the house split was **383/557 starts** and
**314/419 goals** free. Take just the first house observation per
action and end and it is 64/83 and 65/72. Of the 100 tight house
goals, 86 were on room trips. The outdoor house observations had
684 free of 794, with 48 tight. The more obvious solver issue is the
156 tight wall-object goals. These numbers count attempts. Repeated
asks on the same bad goal can dominate a class.

The house capsules both fitted in 852/976. In the cross and longitudinal
tests 93 house overlaps gave a return in all three layers, ten more in
FIRE and VIEW alone. In the radial test GEOM saw the house 936 times
and FIRE 835. One common free overlap was `Land_i_House_Big_01_V2_F`
(123). Another was `Land_u_House_Small_02_V1_F` (72). The two ficus
meshes alone accounted for 1,207 overlaps. Under a tree the rectangle
includes the crown and a negative return often has no nearby trunk
to confirm it. No shed or unfinished building gave a body return in
the short cross and longitudinal tests. Their clear fractions alone
are insufficient reason to change their guard.

## Proposed change, before implementation

Test real surfaces at **either** end only for the surveyed families
of enterable Altis houses and shops. In VR, for example, the west
wall of `Land_i_House_Small_02_V1_F` is about 4.02 m from its origin
against a Geometry extent of 5.72 m. A man 0.85 m off it is still
inside the box. Leave the box solid for every other object, including
sheds, trees, thin walls and fences. No separate exit step. The same
test can serve both ends. A real obstruction vetoes the move and
leaves it to the ordinary fallback. No change to the solver.

Use the existing rectangle clip in the common hop box check. Only
a clipped portion touching an end may be reconsidered. Keep it in
a shallow strip along one side. Test the whole portion for a body,
including both directions and the layers that saw what GEOM missed,
cross sections, downward checks and overhead cover. Keep the same
test on the original probe, route and live heading. Retain clearance
in the middle of a path and refuse to cut right through a house.
All the other checks, commands, steering, interruption, locality,
speed and braking stay. Dev: Body plus `bcombat_hop_house_ends`
controls this comparison. No new setting.

### Comparison set before the fights

Use the same four slots and three towns, both dev switches and route
repair on in both arms, 150 s per fight. Compare driven starts newly
possible, arrivals per started trip overall, blocked and to exterior
walls, seconds from first order to arrival and men stationary at
expiry. Report rooms separately. A start is an ordered move with
0.5 m progress towards the goal. Use paired 95% intervals as in the
route study. For means use Student with eleven degrees of freedom,
for pooled ratios a paired delete-one jackknife with the same multiplier.

**No sampled passage through an object is acceptable.** Inspect each
case by object. Other harm lines are more than 20% more hits per
100 ordered trips, one second more exposure per sampled start, one
more man per fight with a stop over ten seconds on a failed trip,
10 m less ground, 1.5 more dead per fight or one fewer frame/s.
Compare the on hit rate against 1.2 times off. Count harm only on
a whole interval, and report unresolved crossings. Measure the new
test's mean, 95th percentile and maximum cost.

## Implementation and verification

[hop.sqf](../../addons/main/lib/hop.sqf) alone in the addon.
`bcombat_hop_house_ends` defaults true. In `bcombat_fnc_hop_boxes_clear`
the existing clip gives the interval inside each body-height box.
Both switches must be on. Only a cached hop lane of half-width 0.25
or 0.4 m with a hit at an end can ask `bcombat_fnc_hop_house_clear`.
The separate short step, a route's extra turning room and a chord
through a rectangle with both ends outside retain the old test.
Clearing one house continues to the next object.

The object must be a live enterable house in the small house, big
house, stone house or shop model families observed on Altis. Match
the intact and unfinished-interior variants of these meshes by prefix.
Do not extend that to a generic building, a construction site, an
addon room, a damaged building or a shed. The entire leg must stay
on the outer side of a line 2.25 m in from the same face. Test up to
8 m of overlap. Otherwise leave the rectangle in force.

The ordinary upright GEOM capsule runs with an empty box list to
avoid calling the exception recursively. Its two-sided rays still
see the world. Cross the shoulders at four heights at intervals of
at most 0.35 m, with three downward samples for roofs and low solid
features. FIRE and VIEW also test the two cross sections at the ends
and three longitudinal lines at all four heights, in both directions,
against this object. The real leg needs open sky. Extra stopping
ground needs full body clearance, not clearance over a high eave.
These checks are additional to the same live tests for men, terrain
and obstacles. A negative ray on an arbitrary mesh is never enough.
The family list limits the inference from the town and VR evidence.
It does not certify every variant in every state of damage.

**Room to stop.** The first version checked only to the end. A
runner finishing a planned turn past steps touched the wall with
the side of his body. A uniform 0.4 m extra was still short. A
uniform 0.8–0.85 m with sky above the whole extension rejected a
clear recess. A vertical survey of the shop found a wall 0.87 m
beyond the chosen place and an eave almost 8 m up just 0.55 m
beyond it. With those lengths the rejected straight move could
take a detour, brake and hand over to an engine walk that entered
the building. The alternative with a lower check beyond the goal
still saw a shoulder touch at the end of the turn.

Full legs now have the ordinary 0.4 m solid margin. The route probe
and route watch both test the longer 1.3 m stopping ground already
used for the upright run, since they see only the next strides of a
turning move. The probe and watch call the same function with the
same allowance for the movement they test. There is no change to
when an animation brakes or how the task handles a refusal. The
[command inventory](../command_ownership.md) records the admission
condition. No new issuer or change to release.

### VR evidence

[The fixture](../../tools/test_harness/bcombat_test.VR/tests/test_hop_ends.sqf)
uses two raised houses, `Land_i_House_Small_02_V1_F` and
`Land_i_House_Big_01_V1_F`, and a raised `Land_i_Shop_02_V1_F`.
In each case the building is 10 cm up. A separate ray survey found
the door, glazing and west porch supports. The first “along”
fixture began on a low doorstep visible in FIRE and VIEW. That
line is now an explicit refusal. The run starts on the clear side.

For the forced approaches, first refuse the unsafe line in place,
then put the house out of the way, still in the collection. Once the
soldier is moving, return the house to its place in front of him.
Only the fixture moves the object. The actual live watch must stop
the running soldier. A dry refusal alone would not demonstrate that.

| Focused test | Result | s | Travelled m | Samples |
| --- | --- | ---: | ---: | ---: |
| Along the wall past the window | Arrived | 2.19 | 4.18 | 21 |
| To another wall of the same house | Arrived by route | 6.87 | 22.11 | 41 |
| To the opposite house | Arrived | 3.22 | 6.37 | 27 |
| Past two doorsteps | Arrived by route | 4.38 | 12.12 | 29 |
| Into the shop recess | Arrived | 2.29 | 4.73 | 21 |
| Along the porch | Arrived | 3.45 | 6.37 | 27 |
| Square to the wall | Braked | 2.70 | 5.02 | 24 |
| Shallow angle | Braked | 1.50 | 1.33 | 18 |
| Corner | Braked | 2.59 | 4.61 | 25 |
| Open doorway | Braked | 2.16 | 3.44 | 22 |
| Porch post | Braked | 2.33 | 3.85 | 22 |
| Window | Braked | 2.53 | 4.61 | 24 |
| Into the inset wall | Braked | 2.79 | 5.02 | 24 |

Zero contacts in 325 changes of position. Every frame through the
brake, test the chord since the previous sample and 0.25 m either
side of the new centre on both horizontal axes, at four heights
in GEOM, FIRE and VIEW in both directions. This is independent of
the rectangle decision. The task's ordinary 2 m arrival applies
with no threat point. The longest trip reached the far side in
22.11 m for a straight distance of only 5.7 m. The repair does
not make the route short.

A thin concrete wall, a man, PATH, MOVE and a player group without
permission still prevent the move. Either switch off restores the
box refusal. The development logs in `.hemttout/ends` are `first.rpt`,
`stride.rpt`, `margin.rpt`, `step.rpt` and `eave.rpt`. These failed
while establishing the stopping rule above. The focused pass is
`route_stop.rpt`. The surface surveys are `map.rpt` and `landing.rpt`.

### Failed passage gate and additional guard

The first full pair failed the absolute safety line. In Sofia slot 6
with the change on, hop 14 of action `2:23` crossed
`wired_fence_8m_f.p3d` while braking. At choice the man was running
at 3.58 m/s, motion 30° off the line, in an upright diagonal run.
An 8 m launch started. The old probe also admitted it. At the third
change of position his centre passed through the fence. It was
already braking as blocked. A fresh map replay found the two GEOM
faces at 0.20 and 0.45 m along that chord at three heights, and the
local coordinate across the fence went from −0.20 to +0.18 m.
The rectangle was never exempt. A check along the new heading
does not bound the stride he is already taking.

The off arm also had three thin centre-plane crossings with GEOM
hits. Neochori slot 6 hop 27 was `city_8m_f.p3d`. Sofia slot 6
hops 38 and 81 were `city2_4m_f.p3d` and
`concrete_smallwall_8m_f.p3d`. The latter was only knee high at
that point. Count even an entry that has not yet left the far face.
There was a GEOM contact against `i_house_big_01_v2_f.p3d` in
Neochori slot 1 hop 48 in the off arm. The on arm had no GEOM
house contacts. The damaged `stone_8md_f.p3d` also returned FIRE
and VIEW in Sofia slot 1 on hops 30, 49, 51 and 66 on, and slot 3
on 30 and 76 off, without a GEOM hit. Some of these sit beyond the
end of its shortened Geometry box. One return off was a basketball
court. Sight-only foliage and weapon returns are in the raw logs.

This first build gave 594/849 → 623/886 arrivals, walls 81/137 →
110/148 (+15.20 points [2.55, 27.85]). There were 97 newly admitted
hops in 84 trips. Even a favourable wall result cannot pass a failed
safety line. Keep the observations and the full tables separately
under `.hemttout/ends` in `towns`, `comparison.txt` and `verify.rpt`.
Addon `aa12111a9f540151f1c1df2859a3d35593f192ee4d2807b6af9075e185a58885`.

**Before the correction.** Keep the same comparison switch and harm
lines. Before admission, at actual launch and in the live watch, also
test the space a moving soldier can carry on through in the direction
of his velocity. Keep the rectangle for thin obstacles. Do not change
the way he is told to turn or stop. Add a fence beside a clear line to
VR. Compare the corrected build in its own matched pair, never pooling
the two builds or reusing earlier controls.

### Carried motion

The thin-only velocity check caught the fence case in VR, but a
different timing of the turn past the two doorsteps still let the
shoulder touch a house. That failed run is `carry.rpt`. So use the
*same* full-leg box check across all the cached obstacles on this
extra line, including its house clearance. Thin objects always keep
the original rectangle. The body can be heading one way and still
travelling another.

`bcombat_fnc_hop_stride_clear` checks the horizontal velocity from
the ordinary moving threshold, 1.2 m/s. Project four 0.2 s steps to
cover the interval to the next check, the blend and the stop. Limit
the projection to the remaining straight distance plus 0.4 m. Check
in the probe, again after the scheduler handoff before claiming the
move, and in the running watch after the order check. A veto means
the existing obstacle or blocked result. No separate steering,
braking, timer, plan or command. This is an additional admission
condition under the same switch and is part of the treatment in
the final pair.

The new VR control puts the end of a net fence 0.7 m beside the
planned lane. A measured-speed input of 3.58 m/s along that lane
passes. At 30° to the lane the projected stride hits the rectangle.
The velocity is an input to a test, never imposed on a soldier.

The final focused run is `projected.rpt`. All six travel cases and
seven forced stops passed with zero sampled contact, including the
turn that failed the thin-only check. In table order the travel
times were 2.10, 7.20, 2.94, 4.59, 2.39 and 3.42 s. The forced
stops took 2.50, 1.64, 2.60, 1.83, 1.90, 2.53 and 2.30 s.

### Reading the safety line

The final VR run measured 308 changes of position with no contact.
The fence check supplies a velocity vector to the clearance function
and leaves the soldier's speed alone. The moving wall cases separately
exercise the live stop. A control chord through `Land_CncWall4_F`
registered GEOM, FIRE, VIEW and a centre-plane crossing (`sensor.rpt`).
This is a positive control for this fixture. It cannot establish ray
coverage across every face of that class.

In both arms trace each hop through the final frame of braking before
release, sampling changes of position over 1 mm. Test the centre chord
in both directions at 0.30, 0.8, 1.3 and 1.7 m, in GEOM, FIRE and
VIEW. Independently check the middle plane of every thin rectangle
at body height up to 1.25 m thick and at least 1.5 m long in the
collection. Check every flag by mesh. A GEOM or thin-plane crossing
is a veto even if the animation was already braking. Do not equate
a sight line through leaves or a weapon with walking through a wall.
The map replay uses rounded world positions. It cannot overturn an
observed live crossing. This is sampled centre movement, not every
point of his limbs and equipment. It does not cover Arma's walking
after hand-back.

In the first enabled arm's Kavala slot 6 a hold review and hold
sample appeared 0.02 s after the action recorder ended. The generic
reader rejects a machine record outside the window. The local probe
reader discards these two kinds only within the normal 0.5 s flush
interval after END on this pair. The shared reader is unchanged.

## Final comparison

Twenty-four 150 s fights on a single corrected addon. Both dev
switches and the checked route around a footprint on, varying only
`bcombat_hop_house_ends`. Pair by town and slot. These are different
fights from the failed safety check. No filtering by outcome. The
additional carried-motion guard is part of the repair, so the pair
cannot estimate the effect of that guard separately.

### Passage

| Arm | Hops | Changed positions | Driven metres | GEOM entries | Also crossed a thin middle plane |
| --- | ---: | ---: | ---: | ---: | ---: |
| Box | 677 | 9,515 | 5,334 | 3 | 2 |
| Surface | 801 | 10,899 | 5,996 | **0** | **0** |

All three control hits happened while braking as blocked. On the
empty map, the recorded chords again hit the same GEOM surfaces.

| Town, slot, hop | Object | What was seen |
| --- | --- | --- |
| Kavala 1, 27 | `Land_Stone_Gate_F` | Centre entered one face, without crossing the middle plane |
| Neochori 3, 34 | `wired_fence_8m_f.p3d` | Centre passed the far side of the narrow box |
| Sofia 1, 38 | `wall_tin_4_2.p3d` | Centre passed the middle plane and ended that step within the box |

On the enabled arm 41 hops had at least one return in FIRE or
VIEW. The objects were ficus bushes and trees, oleander, palms,
rifles, a court surface and a damaged stone wall. In Sofia slot 6,
hop 43 had a low return on `bc_court_f.p3d`, which has a point
Geometry box. Hop 54 had a low return on `stone_8md_f.p3d`, where
the damaged wall's solid section ends at local x −1.96 and the
observed chord runs from x −1.35 to −0.81 in the gap. Neither gave
a GEOM hit. These findings clear the **sampled** veto on this run.
They are no guarantee against a rare collision, especially in a
turn with an animation still blending.

### Which journeys changed

The mission matched each accepted plan by identity at hop start.
It replayed the dry request with the original box and without the
new velocity guard. Same supplied route points. A different planner
might never have supplied those points. These are paired **requests**,
not a second simulation of the same fight.

| Delivery | Box | Surface |
| --- | ---: | ---: |
| Ordered trips | 1,059 | 1,158 |
| Trips with a driven leg | 571 (53.9%) | 642 (55.4%) |
| Hops arriving under their own controller | 351/677 | 337/801 |
| Hops ending blocked | 253/677 | 404/801 |
| Still running at the end | 12 | 15 |
| Outdoor timeouts stationary | 61/115 (53.0%) | 85/139 (61.2%) |
| Distinct men stationary at outdoor expiry per fight | 4.42 | 5.75 |

The driven share moved +1.52 points [−4.15, 7.20]. One off-arm hop
had no current action id. Include it in the passage and hop counts
only. Stationary means horizontal speed under 0.5 m/s at expiry,
before cleanup. Stationary timeouts changed +8.11 points [−1.16,
17.38] or +2.00 per fight [−0.27, 4.27]. The change in distinct men
was +1.33 [−0.59, 3.26]. These differ from the much longer stops
in the harm lines.

Of 801 surface hops, **88** had a refusal in the original probe.
79 were obstacle, seven off the route, one a man and one no room
to blend. The last two are uncertain because the probe can span
frames or choose a different first leg. Of the 88, 49 had route
points. 39 arrived, 40 blocked, three ended on orders, two were
wounded, two died and two were still running. These were 81
distinct trips. Of 79 that progressed, **63 eventually arrived**,
including 28/34 wall trips. Two were legs on trips to a room.
A hop's block does not end the cover task.

### Did more trips arrive?

Differences are surface minus box with paired 95% intervals. Seconds
are from first movement order to arrival on successful starts.

| Destination or approach | Box | Surface | Arrival change, points | Seconds off → on | Seconds change |
| --- | ---: | ---: | ---: | ---: | ---: |
| All | 583/852 | 641/950 | −0.95 [−4.60, 2.69] | 7.08 → 6.95 | −0.13 [−0.79, 0.53] |
| Blocked | 258/482 | 261/519 | −3.24 [−6.62, 0.15] | 9.79 → 9.59 | −0.20 [−1.32, 0.93] |
| Exterior house walls | 99/148 | 103/148 | +2.70 [−6.45, 11.86] | 6.59 → 6.37 | −0.22 [−1.40, 0.96] |
| Blocked to walls | 50/89 | 43/83 | −4.37 [−17.49, 8.74] | 7.90 → 8.15 | +0.25 [−0.91, 1.40] |
| Rooms | 75/157 | 76/171 | −3.33 [−14.98, 8.33] | 16.95 → 15.23 | −1.71 [−4.07, 0.64] |

| Town | All off → on | Blocked off → on | Walls off → on | Rooms off → on |
| --- | ---: | ---: | ---: | ---: |
| Sofia | 252/347 → 292/393 | 112/193 → 118/202 | 26/42 → 21/37 | 18/41 → 18/42 |
| Neochori | 219/326 → 210/334 | 102/187 → 92/192 | 43/63 → 39/61 | 38/67 → 41/74 |
| Kavala | 112/179 → 139/223 | 44/102 → 51/125 | 30/43 → 43/50 | 19/49 → 17/55 |

The wall rate rose markedly in Kavala and fell in the other two
places. Neither the overall nor blocked share shows improvement.
The earlier loss of 12 points on rooms did not recur at that size
on the mean, but it remains within the interval. This comparison
changes a different part of travel. It cannot decide whether the
earlier loss was chance.

### Harm and cost

| Measure | Box | Surface | Change | Line | Result |
| --- | ---: | ---: | ---: | --- | --- |
| Solid passage or entry | 3 | 0 | — | Any on | None seen |
| Hits per 100 orders | 39.47 | 32.47 | −7.00 [−16.66, 2.66] | +20% relative | Excluded |
| Exposed s per sampled start | 1.93 | 2.22 | +0.29 [−0.08, 0.66] | +1 s | Excluded overall |
| Distinct men with long stops per fight | 3.33 | 4.00 | +0.67 [−0.56, 1.89] | +1 | Unresolved |
| Attacker ground, m | 45.66 | 45.57 | −0.09 [−9.86, 9.68] | −10 | Narrowly excluded |
| Dead per fight | 9.92 | 9.00 | −0.92 [−3.21, 1.37] | +1.5 | Excluded |
| Frames/s | 54.89 | 54.20 | −0.69 [−2.15, 0.77] | −1 | Unresolved |

Hits were 418/1,059 and 376/1,158. Against 1.2 times off, the
change was −14.90 [−25.63, −4.17] per 100. The exposure sample
covered 846 and 944 starts respectively. Test screening at 1.2 m
against the original perceived point from order through closure,
including failures. On blocked approaches alone exposure rose from
2.47 to 3.05 s (+0.58 [0.06, 1.10]). A second of extra exposure
there remains possible. At exterior house walls it moved from 2.15
to 1.93 s (−0.22 [−0.81, 0.37]). Long stops use the earlier wall
study's rule after failed starts.

| Same-frame calls on | Calls | Mean ms | 95th percentile ms | Maximum ms |
| --- | ---: | ---: | ---: | ---: |
| House test including early exits | 35,399 | 0.245 | 2.00 | 6.00 |
| Of those, accepted | 4,571 | 1.615 | 3.00 | 6.00 |
| Carried motion including nested house checks | 26,480 | 0.194 | 1.01 | 6.00 |

There were 318 velocity vetoes, including repeat checks. Exclude
542 calls spanning frames from timings because they include suspension.
The clock resolves roughly a millisecond. Do not add the nested
costs. Neither helper ran with the variable off. The town observer
itself adds work in both arms.

## Checks and handoff

Static check, unbinarized build and all six harness self-test stages
passed. The final addon hash below is also the one from the test
build. Ground at 5600,7850 passed at a radius of 46 m against 136
other tests. Eight had no ground on the saved map. Of 62 local
reader tests, 61 passed and one existing test skipped for the absent
corner-place evaluator. The old route comparison reproduced byte
for byte.

**Suite.** One full run with clients, 144/145 passed, no skips,
zero script errors. Locality and the new VR test passed. The old
`test_wall_route` failed its one-corner case. The new check allowed
the short two-leg hop, which braked and handed over. He arrived but
never took the planned route. That fixture required the planned
route and equated entry into the zero-width enclosing box with
passage through the wall.

Changed the fixture after the suite. Preserve all three original
tests on the original box rule and add the same one-corner run with
the new test, requiring driven motion, arrival and no actual centre
passage. The single isolated run with a client passed. Original
routes took 4.25, 5.75 and 5.32 s. The surface case took 4.87 s,
with a hand-back after a block, 1.94 m short at arrival. No change
to the addon after the suite. No second suite. Logs are `suite.rpt`
and `wall_route.rpt` under `.hemttout/ends`.

**Separate finding.** In the final surface Sofia slot 6, action
`2:138` was closed twice. The independent wall record shows hold 72
beginning at 152.872 s. The first close is “arrived, holding” at
152.87 s. The flush closed the same action as “open at end” at
152.89 s with identical movement fields, 142 opens and 143 closes.
In [action.sqf](../../addons/main/lib/action.sqf)
`bcombat_fnc_action_flush` iterates a snapshot which can contain
a move closed during the loop. Keep the witnessed arrival once.
The probe reader accepts this correction only with the independent
hold, matching fields, timing and exact surplus in the final count.
The raw logs, shared action reader and recorder are unchanged.

[Reproduction instructions](../research/probes/town_corners/README.md#a-hop-end-inside-a-rectangle).
The new work used 12 diagnostic fights, 24 on the failed safety
build and a separate 24 after the repair. All completed. The maps
used to verify flagged chords had no fight. Hash the complete log
files in file name order within each arm.

| Evidence | SHA-256 |
| --- | --- |
| Diagnostic logs | `74596e3289efc6e1204882e7dc4b1d97c4c2d6b76f02dc45b542c78bab621194` |
| Diagnostic addon | `70b0b4e428fb6bac90c3fc5f2b32d7dd68b035ab8828750d471dbad1a58a1f03` |
| Final addon | `f522e232f7f150faa39603d968d88f65a7cb60cef8a59c896cce765292e627ab` |
| Box logs | `74845e91209c9b4b34f0dc4d2bbfc009ab36993e3a10eeddbbb25c5c3f83d80f` |
| Surface logs | `50b267490af00dd30f076d82ca1b834f4e875788633862038e1dbe28c63a55e7` |

**Decision for review.** Keep experimental. The observed house
overlaps include genuine free ground and the repair got soldiers
there without a sampled solid crossing on the final build. But
more hops ended blocked, no general gain in arrival rate follows,
and the sample cannot exclude a cost in frames or long stops. No
human playtest. The correction protects against the earlier fence
case by design, but these are new fights. They cannot reproduce
each man's exact animation history.

**Next action.** Measure the first refusal after a new admission.
Separate a new obstruction on the actual stride from an old turn
that could never clear, and from the extra stopping margin taking
a clear path away near the goal. The difference between 39 direct
hop arrivals and 63 eventual trip arrivals matters. For the solver,
carry the 156 tight wall-object goals separately from the free
ground beside a house. Do not widen the exception to trees or
thin barriers.

## The coordinator's review, gate and decision, 26 December 2026

**Merged to `master` behind `bcombat_dev_body`** under the standing word for finished work behind a dev switch. Built in 57 minutes of 120.

**Read.** The change is in `hop.sqf` alone. `bcombat_fnc_hop_house_clear` is asked only from the shared rectangle test, only with Dev: Body and `bcombat_hop_house_ends`, only for a leg that begins or ends inside the rectangle of a surveyed kind of enterable house and only in its outer strip; it must find nothing of that house along the whole stretch at four heights in three geometries, both ways, across the shoulders, overhead and underfoot. Walls, fences, trees and every other object keep the rectangle. The same function serves the dry run and the running hop. `bcombat_fnc_hop_stride_clear` projects the velocity he already has and is asked before admission, at the start and while running, under the same switch. With the switch or the variable off the added parameter is unused and the three new checks are skipped.

**Gate.** `master` merged into the branch (the shard plan written again), `hemtt check` and the self-test clean, and the suite once on the merged tip by the coordinator: 145 of 146, `test_hc_locality` passed, no script errors. `test_wall_route` failed its two-corner case: the first hop stalled, the soldier went on by Arma's order and a second hop, so the route was not the one first checked and the fixture's rectangle test counted his way as a passage. That case runs with `bcombat_hop_house_ends` off, on the code of `master`. Run alone once it passed with one hop of 23 m in 6.1 s. Written down: the fixture is sensitive to a stalled first hop.

**What it is worth.**
- **Part 1 settles what the ends are.** Inside an enterable house's rectangle 71% of the ends were free ground; at walls none; at trees most could not be decided. So the real-surface test is for houses only.
- **Safety is better with it than without.** Sampled passages of a driven soldier's centre through an object: 3 in the arm without it (a stone gate, a wire fence, a tin wall, all while braking), none in 10,899 movements with it. An earlier form without the stride check put a man through a fence and was withdrawn.
- **It does not move the totals.** 88 driven starts admitted that the rectangle refused, 39 arrived by that hop, 40 were blocked on the way. Arrivals −1.0 points [−4.6, +2.7]; soldiers with long stops +0.67 a fight [−0.56, +1.89]; hits per 100 orders −7.0 [−16.7, +2.7]. Rooms did not repeat the fall of the last comparison (−3.3 [−15.0, +8.3]).

**Two things beyond this build.**
1. **The carried stride is a fault of the driven move as such.** The three passages were in the arm that differs from `master` only by this build being off, so a driven soldier on `master` can be carried through a thin object while he brakes. Whether that also happens with the dev switches off, as released, is not counted yet. The stride check that prevents it is at present behind this build's variable. To do: count it in released behaviour; if it happens there, propose the check as the mod's normal behaviour.
2. **Three builds on getting there have each worked on their own cases and left arrivals near 65% of started trips.** What remains is mostly not the driven move: soldiers standing still on Arma's own order when the time runs out, trips into rooms for which the planner gives no way, and deaths on the way. The next step on this line is decided with the maintainer after play.

## Driven strides in released behaviour

**Yes.** With both dev switches off, the centre of a driven soldier
hit thin objects on three hops in 5,800 m. He entered a city wall,
went through the end of a wire fence and crossed the middle plane
of a stone wall. The existing stride check would have braked earlier
only at the stone wall. I would keep the safety problem open and
test a narrower guard before making this one normal behaviour.

### Count

Twelve new 150 s fights on `7e7d82e3`, four per town, slots 1, 3, 4
and 6. Both switches read off, driven movement and steady travel on
at both ends of every fight. This is the current build with released
settings. The other rows reuse the earlier pairs with both dev
switches on. Each comparison row also covers twelve fights.

| Run | Hops | Changed positions | Driven m | GEOM | Thin plane | Hops with either per 1,000 m [95%] |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Sofia | 293 | 4,956 | 2,865 | 3 | 1 | |
| Neochori | 252 | 3,392 | 1,877 | 2 | 0 | |
| Kavala | 168 | 2,053 | 1,058 | 1 | 0 | |
| **Released settings** | **713** | **10,401** | **5,800** | **6** | **1** | **1.034 [0.380, 2.252]** |
| Earlier first box | 672 | 10,691 | 5,992 | 4 | 3 | 0.668 [0.182, 1.709] |
| Earlier first surface, without stride check | 727 | 11,082 | 6,167 | 1 | 1 | 0.162 [0.004, 0.903] |
| Earlier final box | 677 | 9,515 | 5,334 | 3 | 2 | 0.562 [0.116, 1.644] |
| Earlier final surface, with stride check | 801 | 10,899 | 5,996 | 0 | 0 | 0 [0, 0.615] |

Count a hop once, even when one step hits two objects or more than
one layer. All plane crossings also hit GEOM. The first box row
includes the previously reported low house contact alongside its
three thin crossings. At released settings the **three thin contacts**
alone give **0.517 [0.107, 1.512]** per 1,000 m. The single middle-plane
crossing gives 0.172 [0.004, 0.961]. Use the same thin dimensions
as above, at most 1.25 m across and at least 1.5 m long.

The intervals are equal-tailed exact Poisson intervals on the observed
distance. They assume independent events at a constant rate. Repeated
routes and fights on the same ground can cluster contacts. Five of
the twelve fights had a contact, four of them with one each. Nine
hops were still open at the end. Count their observed movement only.
The older arms differ in more than the stride check. Zero in the
final surface arm does not establish prevention.

### Each contact

All six were already braking. Four brakes followed an obstruction
and two an arrival. No admission would have been refused. Speed is
horizontal m/s and angle is the absolute difference between velocity
and the active leg between vertices. Read each pair at brake onset
and at the first observed contact. The delay is to that sample,
which can be later than the actual intersection.

| Town, slot, hop | Object | Move and reason for braking | m/s and degrees at brake → contact | Delay s | First stride veto |
| --- | --- | --- | --- | ---: | --- |
| Kavala 6, 1 | `city2_4m_f.p3d` | Straight, arrived | 3.93, 2.3° → 0.23, 2.4° | 0.592 | None |
| Neochori 3, 45 | `wired_fence_8m_f.p3d` | Route turning on leg 2, blocked by forward ray | 3.93, 13.8° → 3.93, 20.2° | 0.194 | None |
| Neochori 6, 39 | `Land_i_House_Big_01_V2_F` | Route turning on leg 3, arrived | 3.40, 44.6° → 3.40, 10.6° | 0.362 | Same frame, against a bench |
| Sofia 4, 25 | `stone_8m_f.p3d` and `stone_pillar_f.p3d` | Route turning on leg 3, blocked by wall box | 3.93, 23.7° → 3.93, 57.3° | 0.139 | Wall, 0.271 s earlier |
| Sofia 6, 10 | `b_ficusc1s_f.p3d` | Route turning on leg 1, blocked by bush box | 2.77, 69.7° → 3.50, 35.6° | 0.349 | Bush, same frame |
| Sofia 6, 30 | `Land_i_Addon_04_V1_F` | Route turning on leg 2, blocked by building box | 3.83, 49.3° → 3.83, 15.2° | 0.337 | Building, 0.191 s earlier on leg 1 |

In all five route cases velocity was 33.5–34.1° away from the
direction he faced when the brake began. By contact the two agreed
within 0.1°. The forward ray branch does not identify the object
that tripped it. At the fence the body turned from a velocity bearing
of 49.7° towards his facing of 83.7° during braking. Neither the last
projection along the old velocity nor any earlier one vetoed it.

**What the centre touched.** Recasting on empty ground with the
logged world coordinates lost the short Kavala movement to rounding.
Matching both endpoints in object coordinates recovered the 4.7 cm
step. The last centimetre entered the face. Recasting this way
returned GEOM on all seven objects.

- At the fence, the segment met two faces about 0.31 and 0.46 m
  along a 0.79 m step at 0.30, 0.50 and 0.80 m height. It passed
  the middle plane at local x 4.16 m, 8 cm beyond the box end of
  4.08 m. The plane test alone misses the clipped end.
- At the stone wall the local coordinate across it went from −0.67
  to +0.06 m, ending inside the box. The pillar at its end was
  touched on the same step. This does not show a full exit.
- The big house returned up to 0.80 m, the bush to 0.50 m and the
  smaller building to 1.30 m. These count as contacts. They do
  not establish a run through a whole building. A further 28 hops
  returned only FIRE or VIEW on vegetation, weapons and a damaged
  wall. Both chords at that wall were beyond its solid section.

### What the stride check would cost

Replay the actual `bcombat_fnc_hop_stride_clear` at each disabled
gate with the current velocity and cached boxes. Keep the house
exception off. At 1.2 m/s and above the check projects up
to 0.8 s along velocity, capped at the remaining direct distance
plus 0.4 m. It uses a 0.4 m half width. The observer never acts on
the result. All 713 launches matched their dry plan. The running
watch reached the gate 24,035 times.

| First veto on hops without a recorded passage | Hops / 707 | Share | Actually arrived | Actually blocked |
| --- | ---: | ---: | ---: | ---: |
| Dry probe | 2 | 0.3% | 0 | 1 |
| Launch only | 0 | 0 | 0 | 0 |
| Running, before any actual brake | 234 | 33.1% | 82 | 146 |
| Same frame as actual brake | 55 | 7.8% | 6 | 49 |
| Clear throughout | 416 | 58.8% | 239 | 116 |

The two dry refusals also failed at launch and on the run. Counting
each hop once, 291/707 (41.2%) had a veto. In all, **236/707
(33.4%)** would be refused or braked sooner, including 221 of 565
planned routes. Of 327 clean hop arrivals, 82 (25.1%) would be
interrupted earlier. Another six would brake at the same time but
as blocked instead of arrived. The other 49 simultaneous vetoes
already braked as blocked. These are hop outcomes. A soldier may
still get to his cover after hand-back.

**Decision for review.** The check buys braking time on two of
six contacts, 0.410 and 0.528 s before the sampled hits. It gives
no earlier brake at the fence or the city wall. A veto does not
prove prevention, and a projected block on a clean hop does not
prove a lost trip. Before widening the default, test the arc
between carried velocity and the new facing on turns, and count
how many of the clean route arrivals survive. Retain a separate
case for the last few centimetres of a straight stop.

[Reproduction](../research/probes/town_corners/README.md#driven-strides-with-both-dev-switches-off).
Twelve fights passed, plus an open-lane observation and two empty
map replays. No change to the addon or tests. The static check
passed. Of 62 reader tests, 61 passed and the existing test of
the absent corner-place evaluator skipped.

| Evidence | SHA-256 |
| --- | --- |
| Addon | `66ec23120569c021e784b2827844f26192fb5038b906a27da82f6c1f400467d6` |
| Released settings logs in file name order | `3dcc54dfc3b9f32709806e75e48ec97e3206e48772f2aa37399bcbf66f26e5aa` |
| Object-coordinate replay | `13cf9779c7fd7a79679823e9857207ff1bcab9951b851df9741a85348314c671` |

### The coordinator's reading of the count, 26 December 2026

On `master` as research (Codex's second session, 16 of 40 minutes, no mod change; reader tests run by the coordinator).

- **It happens as released.** With both dev switches off, six contacts of a driven soldier's centre with solid geometry in twelve fights and 5,800 driven metres, about one in every two fights of 24 against 24. Three were thin barriers; one crossed a barrier's middle plane (the end of a wire fence). All six came while the hop was already braking, five of them in a turn, with his velocity about 34° off his new facing when the braking began. The depths are small: the city wall entry was a centimetre.
- **The stride check as built is not the answer yet.** Replayed on these six it would have braked earlier in two and missed the fence and the city wall. Replayed on the 707 clean hops it would have refused two and braked 234 sooner, among them 82 of the 327 that arrived. So it catches a third of the cases and interrupts a quarter of clean arrivals. That also explains why the house-end test, which gained 15 points of wall arrivals in its first form, gained nothing once the check was added.
- **So:** the check is not proposed as normal behaviour. It is on `master` behind Dev: Body under the house-end variable, where it costs driven moves; it is to be given a variable of its own and reworked to test the path through the turn, from the carried velocity to the new facing, with a separate case for the straight stop. Target: every turning case of this count braked before contact in replay, and clean arrivals interrupted in under one in twenty. The fault itself is small and is recorded as one of released Driven Movement; the repair stays behind Dev: Body until it is cheap.

## Replaying a carried turn

**Decision to test.** Keep the existing watch, steering, stop and
release. Compare projecting the old velocity with following the
heading through a turn at the actual step limit. Treat the straight
stop separately. Before any fight require an admission refusal or a
brake earlier than the existing brake for all five released turns
and the three final box contacts, with at most 16 of the 327 clean
arrivals interrupted earlier and nearly no new admission refusals.
A new reason to stop on the frame that already started braking buys
no time.

**Conditional comparison.** Only after the replay clears both gates,
compare the current projection and its replacement with both dev
switches and the house exception on, paired by town and slot.
Require zero sampled passages. Measure starts, hop blocks, arrivals
overall and at walls, and cost per call. Check paired 95% intervals
for a five-point fall in arrivals, a fifth more hits per 100 orders,
one more soldier with a long stop per fight, 10 m less ground,
1.5 more dead or one frame a second less.

### Result of the replay gate

**Stop before changing the addon or running the town pair.** The
straight projection's first warnings can be made much more selective,
but even keeping every one gives an earlier brake in only two of the
five released turns. The better prediction of the next step below
cannot be evaluated at the missing earlier frames. These logs cannot
certify the two targets together. This leaves open what another check
could do on a complete recording.

I counted every change of position in the original observer but saved
the endpoints only when a layer returned a hit. The running check
saved its first veto and the total number of calls. Its answer was
never fed back into the hop. The older box run predates even that
measurement. Re-read the original logs, including the teamfight
samples. Those snapshots are roughly 1.2 s apart, about six moving
steps. They lack the instantaneous velocity vector, steering aim
and obstacle collection at each watch.

| Saved evidence | Released | Earlier final box |
| --- | ---: | ---: |
| Hops | 713 | 677 |
| Changes counted | 10,401 | 9,515 |
| Changes with both positions, even counting FIRE and VIEW | 49 | 42 |
| Hops with any such positions | 34 | 29 |
| Calls of the running stride test observed | 24,035 | — |
| First running vetoes with motion | 295 | — |

Of the 327 clean arrivals, **313 have no saved hop chord**. Even a
perfect replay of the other 14 could not tell whether a new guard
interrupts at most 16. Of the 295 first vetoes, 291 were on clean
hops and four on contacts. Two of the latter were on the brake frame
itself. The two clean admission refusals also had later running
vetoes. Count them at admission only.

### Shape of the step

Recast the ten touched objects on an empty map. All matched at both
ends and returned GEOM. Count the stone wall and its pillar once.
On the five released turns the displacement after the brake follows
the **new facing in a discrete step**. Project from the start of the
contact chord. Use the brake velocity bearing, halfway from velocity
to facing, or the facing reached by turning up to 170°/s for 0.2 s.
The last is the moving step limit of 34°. The hop's smaller turns
during starting and blending stay as they are.

| Direction used on that chord | Median endpoint error at observed length | Same object hit, by hop |
| --- | ---: | ---: |
| Incoming velocity at brake | 451 mm | 2/5 |
| Half the turn | 229 mm | 4/5 |
| Capped turn to facing | 1 mm | 5/5 |

At the observed lengths the largest error for the last choice was
2.8 mm. Using brake speed × 0.2 s instead gave errors below 5 mm
on four turns and 143 mm on the accelerating bush case. The angle
fit uses the facing **already requested at brake time**. This is
a check of the shape, with the recorded start of each chord. It
does not give advance warning.

| Town, slot, hop | Contact step m | Bearing | What can be replayed before braking |
| --- | ---: | ---: | --- |
| Neochori 3, 45 | 0.786 | 83.7° | Fence, no earlier velocity veto in 106 checks |
| Neochori 6, 39 | 0.679 | 299.1° | House, bench veto on arrival frame |
| Sofia 4, 25 | 0.785 | 204.1° | Wall and pillar, veto 0.271 s early |
| Sofia 6, 10 | 0.698 | 124.0° | Bush, veto on existing block frame |
| Sofia 6, 30 | 0.769 | 267.1° | Building, veto 0.191 s early |
| Earlier box Kavala 1, 27 | 0.587 | 175.9° | Gate, no pre-brake motion recorded |
| Earlier box Neochori 3, 34 | 0.739 | 180.8° | Fence, no pre-brake motion recorded |
| Earlier box Sofia 1, 38 | 0.783 | 270.6° | Tin wall, no pre-brake motion recorded |

**Why extrapolating the last turn is risky.** For the two earlier
warnings only, work back one 0.2 s step per change of velocity to
estimate a possible origin. Try a step along the then facing followed
by the nominal 0.85 m upright stop, or two full steps. At the stone
wall continuing the last turn finds the wall. At the smaller building
the preceding turn was 18.9° left and the next one 34° right. Holding
course or continuing left misses even the 0.25 m widened box at
both lengths. Only the right turn finds the box, and only the
longer reach finds the surface. The then aim is missing. Choosing
right from the contact trace would give the prediction knowledge of
the outcome.

**Straight stop.** Leave it alone on this evidence. The last 47 mm
of travel in Kavala slot 6 entered the wall by about a centimetre.
The contact speed of 0.23 m/s is well below the 1.2 m/s threshold
and the stop was already 0.592 s old. In the straight VR case below
the same projection takes away a clean landing. There is no measured
earlier cue here that distinguishes those stops.

### Cost on clean hops

Filter only the first earlier watch warning on each released hop.
Compare the same recorded frame for every row. The two clean
admission refusals are separate. Yaw is the unsigned difference
between velocity and facing. The vertex angle uses the direction
from his feet to the active vertex, which can differ from the aim
of a route.

| First warning retained | Turning contacts / 5 | Clean hops / 707 | Clean arrivals / 327 |
| --- | ---: | ---: | ---: |
| All | 2 | 234 | 82 (25.1%) |
| Yaw at least 1° | 2 | 117 | 45 (13.8%) |
| Yaw at least 17° | 2 | 62 | 26 (8.0%) |
| Vertex angle at least 34° | 2 | 45 | 15 (4.6%) |
| Yaw at least 17° and vertex angle at least 34° | 2 | 35 | 11 (3.4%) |

This is the trade-off supported by the traces. Every row misses at
least three turns. The last two rows clear the numerical cost line
only for the first warnings examined. A later check can still veto
the same hop, and a changed sweep can find a new object. Neither
cost is available from these logs.

| First box named by the old projection | Earlier on clean hops | Of those, arrived |
| --- | ---: | ---: |
| Buildings and sheds | 104 | 23 |
| Walls, posts and fences | 41 | 30 |
| Trees and shrubs | 48 | 9 |
| Other | 41 | 20 |

Group by mesh. The object is the first blocking box in cache order.
The soldier's clearance from the wall, which side he ran on and
whether it was his own cover were absent from the veto record.
An object name cannot settle these questions.

### Non-combat check and handoff

The [probe](../research/probes/town_corners/README.md#replay-of-a-carried-turn)
now has an optional full recording. It retains each displacement,
the poses of both admission gates, every running observation,
velocity, facing, step clock, vertex, live aim, stance animation,
braking, the path and a launch snapshot of the boxes. The reader
checks continuity and distance against the independent passage
totals. No mission observation issues a movement command. The
separate VR fixture launches two ordinary hops.

A trial in the observer alone takes one 0.2 s step on the facing,
then the hop's stopping distance after at most 34° towards its aim.
It checks both legs against the normal 0.25 m watch rectangles,
only while moving with at least 1° of turn. The old check runs in
parallel for comparison. Neither answer controls the soldier.

- A fence beside a clear lane at 3.932 m/s and 33.97° cleared the old
  projection. The trial detected the turn into the fence and allowed
  the turn away. This was a geometry input, with no soldier driven
  at a fence.
- Around a raised house, 23.842 m in 46 changes, 81 checks, arrived
  without an early veto. At ten moving turns the median direction
  error on the next displacement fell from 8.72° using velocity
  to 0.007° using facing.
- Straight to a concrete wall, 7.878 m in 25 changes, 30 checks,
  arrived. The old answer vetoed 0.353 s before his actual brake.
  The spot was 0.790 m from the wall box. Extending the projection
  0.4 m beyond the spot and widening the box by another 0.4 m
  produced a 10 mm overlap. His centre settled 0.613 m from the
  box. Here the two allowances alone explain the false alarm.
  The trial stayed clear. Neither live hop had a passage.

**Next action.** A new baseline with full observations needs a
separate decision because it requires new fights before the gate
can be judged. Keep the historical chords as surface fixtures and
measure earlier decisions on the new contacts. Do not substitute
the trial for the existing safety check on this evidence. No
`bcombat_hop_stride_check` variable, steering, ownership, test
mission or addon change. No new fights, paired outcomes, timing
claim or harm verdict.

| Evidence | SHA-256 |
| --- | --- |
| Empty map | `ffe82534af8b254cd36f1fc74a226ae4abf952fb905ed8ec44f4a3d11d604399` |
| VR with fence | `734143e76a8aff14319bb3255ee232a0615cf60a7096053cabf122ade8f33a3f` |

The inputs are the released settings logs and final box logs
identified above. The addon on the two maps is the released
settings build above.

**Checks.** Static check, unbinarized build and all six self-test
stages passed. The three new reader cases passed alone. Of 65 reader
tests, 64 passed and the existing test of the absent corner-place
evaluator skipped. The empty-map replay and the isolated VR probe
passed. The unchanged addon built from `f5685622` passed 145 of 146
in the full suite with clients, no skips or script errors. Locality,
`test_hop_ends` and `test_wall_route` passed. The latter took the
two-corner route in 6.275 s. Its rectangle case accumulates checks
across hand-back to the engine and compares the *latest* driven
route with the initial way. A stall can change both assertions.

The failure was `test_corner_permission`, lane “sent”. The fixture
had no `acted` stamp for the move it issues on observing “wait”.
The hold ran out after six turns. Run once alone it passed, zero
script errors. Logs in `.hemttout/turn` are `suite.rpt` and
`permission.rpt`. No fixture changes.

## The requested facing, with complete traces

Start with two 150 s slots per town, one each way, in released
settings and with both dev switches, the house exception and the
old velocity check enabled. This is six fights per configuration,
about 150 clean arrivals each at the earlier rate. Keep every
position and check. Evaluate the trial before the existing steering
command, on the proposed direction including the movement offset.
One 0.2 s step followed by the nominal stop along the requested
direction is the primary test. Compare turning again towards the
aim during the stop and the previous watch-only trial. Leave the
straight stop alone. No new admission test.

Keep the safety and cost gates and conditional paired comparison
above. A warning buys a step only if a movement intervenes before
or on the existing brake frame. Separate vetoes on the same step,
even if they precede the steering command. Count an earlier
interruption against a clean arrival even if it saves less than a
step. Use the historical chords to check shape when contacts are
scarce. Do not use a successful chord fit to erase a miss in a
complete recording.

### Decision after recording

**Proceed on the historical safety proxy**, with the limitation
below. Twelve recordings on the unchanged addon. No fresh solid
contacts. The requested replay fallback therefore applies. The
old motion at admission refused 1/304 released hops (it later
blocked) and none of the 401 dev launches. Keep this protection,
including the earlier failed diagonal fence launch. Use the new
test only on a correction to a run already playing.

| Replay | Released | Both dev features, old guard active |
| --- | ---: | ---: |
| Hops / changed positions | 304 / 4,384 | 401 / 5,194 |
| Metres / open hops at end | 2,432 / 6 | 2,842 / 11 |
| Requests to turn / running checks | 5,408 / 9,768 | 7,593 / 11,777 |
| Clean arrivals | 155 | 166 |
| Interrupted by old projection sooner | 33 | 0 |
| Earlier watch-only trial | 18 | 18 |
| Stop on proposed heading | 3 | 0 |
| Stop turning again towards current aim | 0 | 0 |
| Also look both ways on every moving turn after animation starts | 19 | 5 |
| **Also look both ways at a bend** | **5 (3.2%)** | **1 (0.6%)** |

The dev sample is conditional on the old guard. Already braked
hops cannot say what else would have arrived. Look both ways
means test the two limiting headings for the stop, ±34° from
the requested direction, as well as straight on. Apply it when
the active vertex is more than a full step of turn from the
incoming velocity. The direction of the turn can reverse as a
route changes leg, as in the smaller building case above. This
choice followed looking at the recording. It needs a fresh pair.

Before the facing command the observer tested the actual cached
boxes for the requested direction and continuing towards the aim.
Recast the two limits on an empty map at those same positions.
Of 1,087 and 1,226 moving requests with at least 1° of change,
5 and 1 respectively gave a different answer on at least one
of the two reference directions. Use the live answer for the
straight part. The static replay cannot restore a moved object.

All five historical turns hit a box on the proposed stride at the
recorded brake. Work back a further step as above. Four hit the
projected stride and stop straight ahead. The exception was Sofia
slot 6 hop 30. At its earlier warning the vertex was 69° off
velocity, so the two limits apply. The right limit hits the box.
Thus the sweep reaches 5/5 at the reconstructed earlier step.
The three earlier box chords still lack prior poses. This tests
reach, not a claim that every soldier actually asked for a turn
on that earlier step. The fresh recordings have no such event to
establish actual timing. The paired run must still show zero
passages on the new guard.

**Implementation choice.** Use one boolean. With Dev: Body and
`bcombat_hop_stride_check` on, check at steering even if house
ends are off. Keep the original moving admission and launch tests
when either option is on. With just house ends on, keep the old
running velocity test for the comparison and for the safety of
that option. Before giving an unsafe heading, request the existing
ordered checks immediately and brake as blocked through their
normal exit. No new issuer, speed, steering rule, stance or stop.

### What the body actually did

For each correction to an established run at 1.2 m/s or more and
at least 1° from incoming velocity, take the first subsequent change
of position over 1 cm. Drop the prediction if another heading was
given before the change. Include the movement offset of a diagonal.
This gave 966 released and 1,165 dev steps. Median angular error
using the requested direction was 0.024° and 0.021° respectively,
against 12.74° and 15.78° using velocity. At the 95th percentile
the requested direction missed by 0.075° and 0.074°. Step length
divided by incoming speed had median 0.20 s and 95th percentile
0.293 s in both. The direction is much better known than distance
while his gait is changing.

In the selected replay, 15/304 released hops and 15/401 dev hops
would get a full step of warning before the existing brake. A
further 22 and 9 get a warning on an earlier frame of the same
step. All six interrupted arrivals in the two recordings were in
the first category. Of the controls that disagreed with static
replay, five requests belonged to one released arrival, outside the
widening condition, and the other to a blocked dev hop. These
measurements concern the *observed* paths. An earlier brake can
change the rest of the trip.

### Changes and VR

In `hop.sqf`, `bcombat_fnc_hop_turn_clear` reads the velocity,
proposed bearing, active vertex, stop distance and cached boxes.
The speed threshold is the existing 1.2 m/s. Leave changes under
1° to the existing watch. Use the 0.25 m watch width on each
segment. A veto in `bcombat_fnc_hop_steer` withholds the command,
marks this hop and wakes `bcombat_fnc_hop_check` on that frame.
The latter still checks eligibility, replacement orders, forced
walk and deadline first. Hand-back is unchanged. With Dev: Body
off neither new check runs. There is no setting or second controller.

The extended `test_hop_ends` passed alone. It uses the measured
3.932 m/s wire approach with the unsafe heading at 33.97°, the
opposite turn, a shallow correction with a vertex ahead and beside
him, and the steering gate under four switch combinations. Only
the fixture supplies the velocity, without driving him into wire.
On the live runs around a raised small house and straight to the
concrete wall he arrived in 7.152 and 2.788 s respectively, 44
and 25 changed positions, no surface contacts. The route test's
straight dry probe said “too far” as expected. The actual route
covered 23.917 m.

### Matched town comparison

One working build. Both dev features, the route detour and house
ends on in both arms. The **velocity** arm sets the stride variable
false. The **turn** arm sets it true. Four 150 s fights per town
per arm, slots 1, 3, 4 and 6. Use the same paired intervals as
above, deleting one matched slot at a time for pooled rates and
using the twelve differences for means. These are different fights
from the recording. No outcome was dropped.

| Measure | Velocity | Turn | Turn minus velocity [95%] |
| --- | ---: | ---: | ---: |
| Driven starts | 812 | 706 | −8.83 a fight [−17.41, −0.25] |
| Orders using at least one hop | 639/1,113 | 582/1,077 | −3.37 points [−9.04, 2.30] |
| Hop itself arrived | 346/812 (42.61%) | 373/706 (52.83%) | +10.22 points [5.90, 14.55] |
| Hop braked as blocked | 410/812 (50.49%) | 275/706 (38.95%) | −11.54 points [−16.23, −6.86] |
| Started trip arrived | 611/891 (68.57%) | 598/876 (68.26%) | −0.31 points [−5.51, 4.89] |
| Outdoor | 541/736 (73.51%) | 528/691 (76.41%) | +2.91 points [−1.15, 6.96] |
| At exterior house walls | 101/146 (69.18%) | 107/152 (70.39%) | +1.22 points [−5.73, 8.16] |
| At those walls, approach blocked | 57/94 (60.64%) | 68/99 (68.69%) | +8.05 points [−2.81, 18.91] |
| Rooms | 70/155 (45.16%) | 70/185 (37.84%) | −7.32 points [−18.37, 3.73] |
| Seconds from first order to arrival | 6.86 | 6.81 | −0.05 [−0.78, 0.68] |
| Seconds exposed on the way | 1.95 | 1.87 | −0.09 [−0.37, 0.19] |

The blocked share fell in ten pairs. The count is at the first
brake request. On release 405 and 271 still ended as blocked.
An intervening order or a fight ending can change the result.
The old watch itself vetoed 274 times. The new check vetoed 93
times. The other reasons to brake remain. There were 173 extra
hop starts beyond one per driven trip in the old arm and 124 in
the new one. Hop arrivals per fight changed by +2.25 [−2.05,
6.55]. Better completion per hop does not establish that more
men got to cover. There were also 30 more started room trips
with exactly the same number of arrivals.

**Passage.** Two old-arm hops contacted GEOM in 11,060 changes
of position over 6,152 m. Both were braking as blocked. Neochori
slot 4 hop 63 entered a low concrete wall, then crossed its middle
plane and touched the pillar at its end. Sofia slot 6 hop 82
entered the small house. All three objects returned GEOM again
on the empty map. The turn arm had **zero** GEOM contacts or thin
middle-plane crossings in 10,454 changes over 5,840 m, including
braking. Its 41 hops with FIRE or VIEW only touched foliage,
weapons and the gap beyond the solid end of the damaged stone
wall. This clears the sampled veto. Even under a constant Poisson
rate, the one-sided 95% upper bound is 0.513 contacts per 1,000 m.
No evidence here covers every limb or the walk after hand-back.

| Harm measure | Velocity | Turn | Paired change [95%] | Against the line |
| --- | ---: | ---: | ---: | --- |
| Hits on the way per 100 orders | 402/1,113 (36.12) | 397/1,077 (36.86) | +0.74 [−8.52, 10.00] | +20% unresolved |
| Soldiers with a long stop per fight | 4.75 | 3.33 | −1.42 [−3.52, 0.69] | +1 excluded |
| Ground gained, m | 45.925 | 48.342 | +2.417 [−10.037, 14.870] | −10 unresolved |
| Dead per fight | 9.58 | 9.00 | −0.58 [−2.55, 1.38] | +1.5 excluded |
| Sustained stops, % | 29.58 | 28.25 | −1.33 [−4.49, 1.82] | +5 points excluded |
| Frames/s | 53.43 | 53.21 | −0.22 [−1.57, 1.13] | −1 unresolved |

No harm line was crossed by a whole interval. A five-point fall
in arrivals remains possible overall and at walls. Turn minus
1.2 times velocity for hits per 100 orders was −6.48 [−17.05,
4.09]. At Sofia slot 1 in the velocity arm, hold 11 began at
27.61 s. Two hit callbacks at that time still named the incoming
trip, which closed at 27.63 s. The reader credits them once, in
the live hold, requiring the same soldier, trip and arrival
window. Counting both as travel instead gives −6.70 [−17.22,
3.83] against the same line. Raw logs unchanged.

**Cost.** The old running projection took 0.218 ms per call,
95th percentile 1.01 ms, maximum 10.00 ms over 24,979 calls.
The new guard took 0.517 ms, 2.00 ms and 19.00 ms over 2,916 calls.
The individual call is dearer. The measured total per fight fell
from 454 to 126 ms, −329 [−452, −205] ms. All those calls stayed
within one frame. Both include any nested house test. Common
probe and launch checks took 0.032 and 0.029 ms on average,
excluding 11 and 23 calls spanning frames. The timing clock
resolves about a millisecond. This is time inside the checks.
The fight frame rate includes every observer and the rest of
the simulation.

**Recommendation.** Keep behind Dev: Body. The new running check
reduces blocks per hop and clears the sampled safety gate, with
no demonstrated gain in overall trip arrivals. Retain the velocity
watch as the fallback for house ends alone. There is no conclusive
overall winner to justify removing that protection. The next
useful observation is whether a first hop followed by another
controller was ever going to arrive, including the room trips.
No human playtest.

[Run and reader instructions](../research/probes/town_corners/README.md#checking-a-heading-before-it-is-given).
The branch began at `b8a561ba`. The recordings used its addon and
the extended observer. The matched comparison used the new addon
in both arms. The two directions of the recording were slots 1
and 3. Concatenate raw fight files in filename order per arm.

| Evidence | SHA-256 |
| --- | --- |
| Recording addon | `66ec23120569c021e784b2827844f26192fb5038b906a27da82f6c1f400467d6` |
| Released recording | `eca7209018f9cc2760fdfbd5037499a70036bff6c0ed1da1e97e736e9a1e09af` |
| Dev recording | `b8c4b607b363db56a4bc837870e371d08a9b952009a0ea1974b07e99b814861b` |
| Earlier turn recast | `b99782bc61e0366af8e642f0d5a1bc315639e303d651b762de97526c66a07708` |
| Stopping directions on empty ground | `ff8123b42eaa8288e68868d2042b8defd68e8abb4909bc9a88ed6bf380ea663f` |
| Paired addon | `4547a0d98be177a455623c8a45bffca16e0b03aa99fe7130c0111d29b587fb6d` |
| Velocity arm | `3caa858461fae63265bffa73a45f0fcbc86c85f30961d04ee2cb64b7c057ec5a` |
| Turn arm | `8d05f872f234999ea49ac7973252216a0de1e0ff527f5d256e7624cb30c74c6e` |
| Paired contacts on empty ground | `e748e885445a00dcb28b3be9db5c73c2ef1df051fb3e6d9d59a13689a3c88d25` |

**Verification and handoff.** Static check, unbinarized build and all
six self-test stages passed. The extended VR test passed alone.
The single full suite with clients passed 146/146, no skips and
no script errors or script warnings. Locality, the wall-route and
corner-permission fixtures passed. The two stock animation-loop
warnings still appear at engine startup. No isolated reruns.
The two live additions in the suite arrived in 7.024 and 2.962 s
without contact. The nine turn-reader tests passed alone. Of the
71 local reader tests, 70 passed and one skipped for the absent
corner-place evaluator. The previous final box and surface report
reproduced byte for byte. All 36 fights and three empty-map runs
passed. The addon digest in the suite matches the paired build.
No human playtest or integration.

## The coordinator's review of the step before a heading, 26 December 2026

**Merged behind Dev: Body under the standing word.** One variable, `bcombat_hop_stride_check`, on with the switch.

- **Read:** the whole change to `hop.sqf`. Every new path asks for `bcombat_dev_body`. The check refuses a correction of heading or leaves the running watch to brake; it steers, turns and stops him no differently and admits nothing the other checks refuse. With the variable off and the house-end test on, the earlier watch on his carried velocity runs as before.
- **Gate:** `master` merged in, `hemtt check` clean, and the suite once on the merged tip, on the second host because the queue here was full: 146 passed, none failed, no script errors, the locality test passed. The builder's own suite on its tip was 146 of 146 too.
- **What it shows.** In 24 paired town fights with both dev switches on, the earlier watch had two contacts with solid things in 6,152 driven metres and this one none in 5,840. A driven move itself arrived in 53% against 43%, and was braked as blocked in 39% against 50%. The check costs less in all: 126 ms a fight against 454.
- **What it does not show.** Trips to cover that arrive are unchanged, 68.3% against 68.6% [−5.5, +4.9]. No contact in 5,840 m bounds the rate at about one in 2,000 m, no better. Safety on the five turning contacts of the released count rests on a reconstruction of the step before the brake, since those logs did not keep it.
- **Left as it is:** four driven moves in ten are still braked as blocked, 271 of 706, and this check accounts for 93 of them. What stops the rest is the next question of this line, and the recorder built here answers it without another build.
- **Not yet played.**
