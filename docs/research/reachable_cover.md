# Can the soldier reach and keep the chosen cover?

[Research queue](README.md) · [Decision model](../decision_roadmap.md#1-decision-model) · [Reachable cover](../decision_roadmap.md#reachable-cover) · 15 December 2026

## Answer

**The approach correction by itself failed.** Additional positions helped. A capped three-point estimate matched the complete planner in the clean course at substantially lower cost. That estimate failed in moving formations on Altis. Only one of 41 actual requests for an added point ended in arrival or hold. Check whether early confirmation helps before taking the next step.

## Scope and prior evidence

At intake, local and remote master were `80981489783ef70dcf991b51c2dc90b2c79fa459`. The release tag v1.26 peeled to `9ad144b48a22e056dc0c54e07a79a71dbecd2601` in both places. Both have addon tree `133bf193659827ffd7c1246c17a7eb28412e202e`. Use the Git build of **9ad144b** throughout. Use **8098148** for the harness, mission helpers and benchmark analysis. The historical [launcher](probes/cover_freeze/launch.py) pins another bootstrap and gameplay. Preserve it. Keep launch, ATTACK, movement, orders, perception, deadlines, posture, cleanup and the 12 m hop limit unchanged.

[Earlier shifted walls](cover_freeze.md#does-the-short-turn-still-work-on-the-new-layouts) gave 12/72, 48/72 and 65/72 sustained successes on `5354485`. The missing comparison is ordinary proposals with only the obstruction correction. The [spread experiment](cover_freeze.md#can-changing-a-single-proposal-keep-both-good-angles) found a useful second depth but missed concrete at +20°. The [group result](cover_freeze.md#combining-route-choice-with-the-perception-candidate) on `c4c1926` was a concealed start with a passive partner. It does not establish a benefit for several soldiers choosing together. Keep [first recognition](cover_freeze.md#confirmation-on-the-playtested-build) separate. The selector sources match `5354485` in cover, utility and hop. The surrounding release includes changed evidence, formation and return logic. Do not pool results.

## Audit before measurement

1. [Incoming reactions](../../addons/main/lib/suppression.sqf) go through the opener, adapter, checks for a running task or explicit order, [snapshot](../../addons/main/lib/utility.sqf), compatible reuse and held alternatives. A precise perceived fix or acceptable bearing can anchor defensive geometry. A bearing cannot grant engagement or smoke. A press with no alternative can return an empty string. Stay or a protected nearby destination earns 20 commitment points. The held bound is consulted in both protected cache reuse and fresh selection.
2. [Collection and scoring](../../addons/main/lib/cover.sqf) take up to four houses and 16 nearest hard objects. An elongated object can offer a clamped lee point, up to two separated neighbours and an end point. Size, height, slope, water, area, distance, reservation, occupancy and standing space constrain the set. Anchored incoming points must pass close hard protection at 0.60 m, with 1.35 m distinguishing full from low. One metre back toward the soldier on the nominal line, a single protected 0.60 m sample earns **+8**. It tests neither occupancy nor access there. The point or its approach can be inside the very object blocking the ray. The bonus was intended to allow for a short stop.
3. The strict positive maximum in `cover_eval_outdoor` discards other points **on the same object** before route, engagement and overall comparison. Cheap terms already price travel, an incoming surcharge beyond 14 m, direction, height change and slot separation. The cheap best also gates terrain fallback below 30. The later straight shelter refund can still pay up to 0.6 per metre through an obstacle. It measures a different stretch from landing protection. The best cheap route goes first, optimistic bounds order the rest. Four path and four engagement measurements can miss a rival. An unmeasured point still competes. Equal totals retain enumeration order.
4. Stacking +8 for clearance can pay twice and break the earlier ceiling. For a stationary Evade comparison, a low Stay at 65 beats the old ceiling of 63 but a new full point could reach 71 before travel. Raise the ceiling for additive arms and carry the signed term before later pruning. Check protected cases, a single capped credit and a small reference retaining same-object alternatives. Keep the default opt-in Contact walk outside this experiment even though it has a positive travel limit.
5. Smoke can enter after the other alternatives under its own bound. The [adapter](../../addons/main/lib/suppression.sqf) revalidates orders, permission, resources, vacancy and reservation before admission. The [task](../../addons/main/lib/task.sqf) checks again and the [owner](../../addons/main/lib/owner.sqf) records the request, claim, actual method, hold and release. [Hop probes](../../addons/main/lib/hop.sqf) check eligibility, terrain, bodies, boxes, rays, corner cut and blend. A valid dry run grants no command. A short launch toward a longer trip can hand off to native travel. Native moves can detour, lose the order, time out or finish with a snap. Ordinary anchored arrival can pass within 1 m without protection or within 2.2 m with low protection. ATTACK has additional completion rules. Solo arrival need not produce a hold. [Rejoining](../plans/perceived_evidence.md#cover-release-and-the-group-route) depends on the actual order and anchor. Preserve every executor and observe the outcome independently.

## Design fixed before the pilot

The false credit alone may select the wrong old point. Alternatively the solver may never offer a workable landing, may offer one that needs proof of access to beat another object, or may gain mostly from a better endpoint even without proof. The executor could also fail irrespective of selection.

| Arm | Added points | Clearance and score |
| --- | --- | --- |
| A | None | Released choice |
| B | None | Withhold only the obstructed +8, keeping the point eligible |
| C | Eight as in `endTurn` | Retain added full hard points only on checked success, credit every qualifying success +8 |
| D | As C | Also apply B to the original points |

Apply to anchored reactive searches with a positive travel limit on eligible elongated hard objects centred within 12 m. For B and D, require **an existing full hard point with positive approach credit, straight-only 12 m refusal for obstacle or low obstacle and failed 0.40 m box clearance over the final nominal metre**. A box-only version is a different treatment. For C and D allow corners on the first two full hard points of the last four additions per object. Require close protection 0.50 m back along the final leg at both heights. The initial factorial preserves historical geometry. Keep the upper bound sound in competition with held options. Do not alter permissions to ensure a winner.

- **Start small.** One fresh dedicated VR server, then a mirror and Altis calibration. Check engine, CBA, settings, source and mounted bytes, placement, recognition, stimulus, contacts, quotas, score sums, response and timing. Use the historical nine sites. Fit the four alternatives at two matched layouts plus a same-build A control per server, rotating site roles and mirroring travel. Aim for each of 36 combinations per map from the earlier course, 18 servers per map. Retain placement failures, missed stimuli, rejections, deaths, late and unfinished cases separately. Re-run broken fixtures, never censor a poor outcome.
- **Primary outcome.** One uninterrupted second of independent torso screening within 2.2 m of the first dispatch probe point, starting by simulation second 10 from stimulus. Count all assignments, including no move. Use the historical 10 Hz frame clock, 14 s observation and 11 s close stimulus. Check the first choice, admission, actual order and route, first physical progress, exposure, controller outcome, protection there and at the end, departure, release, timeouts and wall intersections separately. Compare B−A, D−C, C−A and D−B on the same layouts. Summarise paired differences per fresh mission. A lane or repeated call is not an independent server.
- **Decision threshold.** A gain of 15 percentage points in this deliberately difficult course, consistent direction on both maps and outside observed A/A differences, merits a challenge. Prefer the smaller design if it is within 10 points of the best repeatable result without a new safety, order, final protection or serious responsiveness problem. These are engineering screens for this study. They cannot establish statistical equivalence or an ordinary gameplay improvement.
- **Challenge.** Separate credit, new points, margin and route proof only where the contrasts could change the decision. Compare complementary depths, an inexpensive proxy, a bounded shortlist and a small exhaustive reference. Test other walls and bearings including concrete +20°, straight and obstructed approaches, occupied corners and reservations, concurrent reactions, no useful turn, a legitimate detour, hops off, protected or moving soldiers and smoke. Measure opportunity and actual effects in live moving groups and residential Altis separately from the constructed geometry. Do not infer indoor reachability.
- **Cost.** Compare the complete solve with outer timers and count work in a separate instrumented arm. Inspect individual frames, repeated and first batches, especially simultaneous town decisions. Record load and avoid unrelated work for timing. Use wall ticks and independent callback starts, simulation time for gameplay. Treat sub-tick differences cautiously. Target ≤1 ms extra per fresh solve on typical tested geometry and ≤4 ms extra for four simultaneous fresh choices, with no systematic additional missed frame or >0.1 s delay in first response. Inspect tails and hard caps separately. These are incremental research budgets motivated by the [measured peaks](performance_profile.md#concentration-in-one-frame), not a guarantee of client performance.
- **Stop** after a supported small correction, a repeatable bounded alternative, a counterexample showing the benefit is too narrow or expensive, or an identified measurement limit. Do not tune offsets indefinitely. Repeat decisive panels on the post-launch baseline before adoption.

## The missing fourth arm

Fixture `33a24bb` on both maps, Linux dedicated Arma 3 2.22.154089 Stable x64, CBA 3.20.0.261124, one server owner, no HC. The observer uses the historical clock and sweep, the v1.26 benchmark listener and a second observation at the actual owner transition. The independent repeat removes point diagnostics and inner timers, runs A through the untouched outdoor function, reverses lane assignment and launches Altis first. Six servers at a time for the first series, nine for the repeat. Compare outcomes within series. The repeat changes several aspects of observation and timing together.

| Choice | VR + Altis sustained | Final at goal | Timeouts | Median exposed s | Median s to 0.4 m | Lighter repeat sustained / final |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| A | 5 + 3 = 8/72 | 11 | 61 | 13.91 | 2.13 | 13 / 16 |
| B | 2 + 3 = 5/72 | 8 | 64 | 13.91 | 2.32 | 8 / 11 |
| C | 25 + 25 = 50/72 | 52 | 19 | 4.42 | 1.83 | 54 / 55 |
| D | 32 + 32 = 64/72 | 64 | 8 | 4.12 | 1.82 | 64 / 64 |

- On every primary assignment the first comparison was incoming with a knowledge anchor. Cover won, was admitted and matched the first dispatch point. All 36 servers completed. D beat A on 34 and tied on two. It beat B on **all 36**, and again on all 36 lighter servers. D−C was less consistent, 10 better, 25 tied and one worse, then 9/24/3. The effect of the correction depends on what is available to replace the point.
- B removed 78 bonuses. In all 78 the final segment met the contributing object's own **unexpanded** horizontal Geometry box and that same object screened the approach ray. A box is an approximation. B changed the selected point by over 0.15 m in 48/72 comparisons with A. It sent 68/72 to ordinary native travel. The eight-point adjustment alone did not help. Among A and its same-build control on one matched layout per mission, the repeat gained seven successes and lost one. The same check for D in the lighter repeat gained and lost none. Small differences between A and B cannot establish harm.
- D's 64 successes were all completed turns to added points, 42 at index 4 and 22 at index 6, each 0.70 m beyond the end. All 48 closer layouts succeeded. At 8 m, 16/24 did. The other eight took native travel to the far screen and timed out. In 39 successes both +8 credits applied. The lighter repeat had one segment touching the barrier on A (Altis 10 site 7, native), no solid crossings and two C arrivals without screening at the owner entry. The main comparison had neither wall flag. No claim of whole-body safety.
- The close source fired toward the original mark. Less return activity is a real trade-off in this fixture. A had 481 non-throw events across 44 responding soldiers, D 90 across eight. A soldier behind the wall has a different opportunity. Damage was off.

For A, 680 outdoor points became 371 priced points after 263 exposure, 20 space and 26 travel rejections. The positive floor removed another 86 and same-object reduction removed 125, leaving 160 cover alternatives across the 72 decisions. For D, 1,256 became 688 after 523 exposure, 20 space and 25 travel rejections. Of these 181 failed the route or margin requirement, 87 fell at the floor and 260 lost in reduction. The same 160 alternatives reached final comparison. D made 425 trial plans and allowed a corner on 140. The value of the later comparison depends on which representative survives.

A/B/C/D median first comparisons came 0.201/0.265/0.234/0.201 s after stimulus, in line with the first cue. Median first commands came at 0.298/0.331/0.299/0.307 s. The primary series had no lost orders, active claims at cutoff or departures from sustained protection. The light A repeat series had three dropped orders. A began with 48 native moves, 20 launches and four turns. B changed 44 A destinations within 12 m to goals beyond it. None of those 44 sustained protection in this series. Do not infer that every longer approach is invalid.

### Next separation

Fixture `c5e8d9e`, 60 fresh missions including the 36 course missions, 12 each on concrete and stone at −20°, 0° and +20°. The angle denominator is eight per model and bearing, balanced by orientation, direction and map. Compare within each panel.

| Change relative to D | Course sustained /72 | Angles sustained /48 | Reported arrival /120 | Screened at arrival | Final at goal /120 |
| --- | ---: | ---: | ---: | ---: | ---: |
| D, checked and additive | 63 | 32 | 95 | 95/95 | 95 |
| E, allow new successes at ordinary price | 39 | 13 | 54 | 54/54 | 54 |
| F, drop the half-metre margin | 72 | 41 | 120 | 111/120 | 112 |
| H, cap combined credit at eight | 64 | 29 | 94 | 94/94 | 94 |

E changed 52 of 120 choices and lost 48 successes while gaining five. H changed 26, with two gains and four losses. It kept the original ceiling. D's independent repeat gained two and lost two on its 60 matched layouts. **The size of the incentive matters. There is little support for paying both credits.**

F's +20° concrete result was 8/8 sustained and 7/8 final against D's 2/8 sustained. On stone at +20° it was **1/8 sustained, 8/8 arrived** against D's 8/8 sustained. The seven exposed stone landings were 0.18–0.28 m short along the planned straight leg. On the course the two F soldiers exposed at arrival were 0.36 m short and subsequently gained protection. A hard half-metre test costs real successes, yet rewarding the exact endpoint without a margin can be very misleading. No segment touches or solid crossings in this panel.

### Smaller search to challenge next

Compare the historical spread replacement (S), B with only the final box test (I), and two approaches that use the two winning depths from the course plus the complementary depth from [spread](cover_freeze.md#can-changing-a-single-proposal-keep-both-good-angles). G considers a single wall, estimates the last half metre perpendicular to the long face with at most eight points of combined credit, and restores the original local winner if no new point wins there. K also checks that finalist with the actual planner and final-leg margin before comparison with other objects. Both are limited to slow, hop-eligible actors approaching the long face. Test them on the same layouts before moving to blockers or live scenes.

### Three additional points on one object

At `f7fda78` each of I, G, K and S saw the same 120 layouts as the separation panel in 60 new missions. Use these as within-panel comparisons.

| Arm | Sustained course /72 | Sustained angles /48 | Final /120 | Screened at arrival | First-task timeouts |
| --- | ---: | ---: | ---: | ---: | ---: |
| I, box only | 4 | 7 | 12 | 12/12 | 108 |
| G, wall normal | 72 | 40 | 112 | 111/112 | 8 |
| K, confirm one | 72 | 40 | 112 | 112/112 | 8 |
| S, historical spread | 72 | 40 | 113 | 113/113 | 7 |

G and K used **zero and one additional full route plan** respectively when a new point led on that object. They matched on all 120 first goals at 0.15 m resolution. S changed 38 relative to G with no change in sustained success. Every success in G or K used a full turn checked again by the ordinary executor. G's one exposed arrival was 0.52 m short (VR course 8 site 4). That soldier later gained and retained screening. No segment touch or solid crossing in this panel. All three new depths mattered. Of 112 G successes, 52 were 0.12 m past the far face, 36 at 0.40 m and 24 at 0.90 m. All eight concrete +20° cases failed the estimate and reverted to the existing choice.

The estimate is local. Use the first eligible elongated hard object by the normal collection order, centre within 12 m, with the actor projected along its length and the perceived contact and actor on the approach side. The actor must pass basic hop eligibility and be below 1.2 m/s. Each addition is 0.70 m beyond the end away from the contact. Keep all release filters. Require full close protection there and 0.50 m back along the horizontal wall normal toward the actor's side. Bring its landing credit to eight. On full original points of this object, discount the existing eight only where the nominal final metre meets its bare horizontal Geometry rectangle. Restore the original object winner if no new point wins locally or K's one confirmation fails. Carry the result into the original comparison. This predicts one shape of trip. The ordinary executor still tests physical feasibility for the winning destination.

### Serial cost protocol

Keep host and game version fixed. Run one fresh server per scene, order and meter. Accept timing only at starting one-minute load ≤2.5, ≤16% non-idle across all 12 logical CPUs during the dispatch window and a single observed harness slot. Record 2 s samples and check unrelated work beforehand. These guards cannot detect brief interference. Use `diag_tickTime` and callback intervals independently. Omit packing, startup and log flush. Do not sum nested times.

Each of 12 rounds rotates seven treatments through the same four subjects and fresh synchronous solves, one treatment per active frame and one idle callback between batches. Reverse the sequence for rotations 3 and 4. Each solve includes situation, held alternatives, collection where due and final comparison. No dispatch, cooldown or cache hit in this workload. A uses release functions without the selector wrappers in the outer-only runs. Use separate diagnostic missions to count operations and time nested phases. Compare the [16-wall arrangement](performance_profile.md#geometry-at-a-fixed-number-of-actors), the known 6 m barrier, a protected position, open ground and two sets of four outdoor streets. Street selection used fixed grids and visibility first, then proximity to walls and buildings in Neochori, Athira, Kavala and Sofia. A calibration at Kavala changed from prone and screened to crouched and exposed. Exclude it. Use a fixed crouch in the pure cost measurements, with Halt disabled to prevent maintenance changing the experiment.

### What the search costs

Fixture `a43b3fc`, 40 fresh servers. After the maintainer restarted unrelated jobs the host was idle before measurement. An i5-11400 with 12 logical CPUs, Linux, one server at a time. Observed initial load 0.45–0.96, 4.8–6.4% busy across CPUs, one harness slot. In the table each cell is **milliseconds per four fresh solves**, median of four mission means / nearest-rank 95th percentile of 48 batches. These are different summaries. Each mission contributes 12 batches per arm. The cost includes even the cases where a guard rules out the change.

| Arm | One barrier | Altis streets | 16 walls | Protected | Empty |
| --- | ---: | ---: | ---: | ---: | ---: |
| A | 5.7 / 17 | 22.8 / 32 | 25.4 / 31 | 3.1 / 5 | 2.9 / 4 |
| B | 7.8 / 17 | 27.1 / 31 | 50.7 / 59 | 3.0 / 6 | 3.0 / 7 |
| C | 26.0 / 33 | 76.1 / 105 | 58.5 / 61 | 29.1 / 35 | 2.8 / 4 |
| D | 26.4 / 39 | 77.3 / 101 | 59.8 / 66 | 29.8 / 42 | 2.5 / 4 |
| I | 7.5 / 17 | 24.6 / 31 | 30.4 / 33 | 3.1 / 7 | 2.7 / 4 |
| G | 9.6 / 19 | 24.4 / 28 | 26.7 / 29 | 3.1 / 8 | 3.2 / 7 |
| K | 16.2 / 28 | 33.3 / 40 | 27.7 / 34 | 3.0 / 4 | 3.5 / 7 |

- Pair **within** mission before taking differences. G−A medians were +2.67 ms at the barrier (range +2.42 to +5.00), +0.67 on streets (−0.33 to +3.08) and +1.17 among 16 walls (+0.08 to +2.25). K added 10.46, 9.33 and 2.37 respectively, D added 20.71, 53.29 and 34.17. The 4 ms target is plausible only as a typical difference. Street peaks for A/G/K/D were 33/34/43/104 ms. The next frame callback started at least 40 ms later on 0/0/3/48 of 48 batches respectively. C also did so on all 48. B added 24.71 ms in the 16-wall case, all 48 callbacks late by this criterion. Even I added 4.83 there.
- In the separate metered street runs, D added 42 points per actor on average, G 2.625. A/G/D averaged 56.6/61.1/95.6 destination protection calls, 0/0/8.625 plan attempts, 0/0/1.625 corner calls, 0/0.25/52.9 box checks and 0/0/142.6 hop ray checks. D spent about 0.24 ms on setup and generation, 11.40 on trial plans **within** 21.13 on collection, then 0.46 in final evaluation per actor. K confirmed only 0.375 per actor there. At the simple barrier K made one extra plan costing about 2.11 ms, G checked 2.5 short stops without one. In the dense scene B attempted 12 straight plans with 270 hop ray checks per actor. G expanded none. Instrumentation itself raised the dense A batch from 25.4 to 32.1 ms and D from 59.8 to 74.3. Treat the millisecond ticks and nested timers as cost attribution only.
- C and D turned a protected Stay into another move on **192/192** solves each across four unmetered missions. The raised bound correctly allowed the search, which then paid enough to dislodge the soldier. A/B/I/G/K stayed on every solve. All arms pressed in empty terrain. The new travel incentive affects the decision to leave, even with unchanged permissions.

## Challenges chosen after the four-way test

- Take A, G, K and S into six additional material or shape controls, face 90° or 270°, both directions on both maps. Use 0° and a second bearing (−15° on 90°, +15° on 270°). Include a short low barrier and a broad irregular object. Use the historical lane checks and widen the collision sweep for thick objects. Separately put a person in the turn or near the landing, add a return wall, or extend both ends. Check a second screening ray excluding people. Compare even if there is no useful choice. Keep the >12 m native option.
- Use a small reference with the same perceived snapshot. Remove just the path quota and optimistic early exit, then the one-point reduction. Separately compare G and K, all estimated points on one and on every eligible object within the object cap, then verify every such addition. This prices a bounded set of offers. No planner establishes an optimal path.
- Exercise simultaneous real admissions and ownership against a recognised contact, with one adapter stimulus per actor and no actual shots. Observe the first 14 s separately, then withdraw the threat for longer checks. Include occupied routes, three group members sharing an object, protected Stay, a mission Move into shelter, STOP, disabled PATH, straight travel and native travel with hops off. Vary call order. Time four simultaneous fresh town reactions on a quiet host, reversing arm order in the second half and balancing both directions of subject iteration.
- In four Altis towns use the advance benchmark's mission order and one initial leader report on each side. Keep the subsequent perception and combat live. Compare G with A during 60 s of formation movement, in invulnerable and damage-enabled missions. Count how often the same situation yields a different winner by making an extra, read-only comparison before application. Repeat without the extra work and with A on both sides. Retain missing stimuli, deaths, unfinished moves and all four sites. Check the stock benchmarks separately for smoke, orders, actual activity and damage. None of these tests estimates prevalence across all player missions.

### Transfer to other models, bearings and obstructions

Fixture `36b9b13`, 64 fresh missions split equally across maps. All 576 assignments including the A repeats had 110 source events and a selected point matching the first dispatch probe. All three challenge panels used the same 14 s clock as the course. Six model controls include `Land_Mil_WallBig_4m_F`, `Land_HBarrier_5_F`, `Land_Wall_IndCnc_4_F`, `Land_Stone_8m_F`, `Land_HBarrier_3_F` and `Land_HBarrierWall4_F`. Keep the two oblique bearings together here because they are paired with different faces.

| Sustained by ten | A | G | K | S |
| --- | ---: | ---: | ---: | ---: |
| Six models at 0°, /48 | 9 | 44 | 46 | 46 |
| Same models at ±15°, /48 | 10 | 38 | 38 | 45 |
| Person near turn, /8 | 0 | 7 | 6 | 8 |
| Person on landing, /8 | 0 | 0 | 0 | 0 |
| Perpendicular return wall, /8 | 0 | 1 | 0 | 0 |
| Both ends extended, /8 | 1 | 0 | 0 | 4 |
| All, /128 | **20** | **90** | **90** | **103** |
| At goal at cutoff, /128 | 27 | 93 | 92 | 102 |
| First-task timeouts, /128 | 104 | 35 | 36 | 25 |

- G beat A on 46 servers, tied on 17 and lost on one. The extra A gained none and lost four on its 64 matched layouts. On the thick, irregular H-barrier wall, G generated no extra points and both A and G scored 15/16. On the thin industrial concrete wall they scored 0/16 and 16/16. G and K had six gains and six losses relative to one another, including the effects of different physical sites. No evidence here for mandatory confirmation.
- S gained 16 and lost three versus G. The lead was two at 0°, seven at the oblique bearings and four among the blockers. On the extended wall S's four rescues used proposal 7. The short search never proposes that offset. G sometimes promoted an addition even with a blocked corner. In the eight extended cases it chose four additions without a sustained success. K refused six local attempts for an obstacle and won none. A valid native option remained eligible.
- Excluding people from the screening ray left the same success counts for all four obstruction treatments. No torso segment touched the measured walls or crossed at a solid section. Closest observed horizontal centre distances to a parked soldier were 1.56/0.56/0.57/0.57 m for A/G/K/S. Each of G/K/S came inside 0.6 m once. These are centre distances. The measurements cannot establish capsule penetration.

### Admission, orders and travel

Fixture `36b9b13`, 48 dedicated missions. One real adapter call per actor in a common frame, passive subjects against a known contact, no ongoing firing or Halt Cover. Use the independently observed screen excluding people. Controls have four actors per server. The first window ends after 14 s.

- In 16 control missions the four treatments A/G/K/D kept all 16 useful mission Moves, all 16 came within 1.5 m of that destination and all were screened by the end. STOP and disabled PATH prevented all 32 moves. All 16 straight runs used the existing direct hop and sustained protection. Each arm saw four of each control. They do not establish Zeus or player-order safety.
- In eight protected missions A/G/K stayed 8/8 each. D sent 4/8 to other cover through the real adapter, all four reaching screening. The pure cost workload had a favourable fixed pose and orientation for such a move. D's search can therefore cost time and change an already protected decision even though the implementation of Stay has not changed.
- In 12 native-only missions A/B/D/G all handed the old point to `doMove`. For each arm the controller reported nine arrivals and three dropped orders. None of the 36 arrivals was screened at the first following sample. Two soldiers across the 48 gained sustained protection. With hops disabled the checked variants could gain no planning evidence and G used stock selection. This is a limitation on the reach of the design.
- A refusal can precede a successful detour. In primary Altis rotation 7 site 4 (`55b3337d5d65-1`), B issued native travel at 0.331 s for a point 14.83 m away. One path callback measured 16.66 m. The 10 Hz track through 7.3 s travelled about 16.02 m and deviated laterally by 2.80 m. Sustained screening started at 6.804 s and arrival was reported at 7.167 s. A blocked nominal line must not veto native travel.

### Three soldiers choosing together

Twelve missions at `36b9b13`. Four independent groups per mission, one per arm, starts at 0 and ±2.45 m across the approach. One common adapter frame, sequential admissions and immediate reservations. The leader and first follower crouched and the last follower actually stood in every group despite the same crouch request. The first site orientation and leader-first order varied together, as did the other orientation and last-follower-first order. At 14 s the contact became captive. Follow the controller through 40 s separately.

| 36 assignments per arm | Sustained | Final near goal at 14 s | Screened anywhere at 14 s | Arrived or held | Screened at next sample / arrivals | Timeouts / dropped | Median exposed s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| A | 15 | 15 | 20 | 21 | 11/21 | 12 / 3 | 9.57 |
| G | 23 | 25 | 28 | 26 | 22/26 | 9 / 1 | 8.46 |
| K | 25 | 21 | 24 | 27 | 22/27 | 9 / 0 | 7.72 |
| S | 21 | 20 | 20 | 25 | 16/25 | 8 / 3 | 8.37 |

All 144 moves were admitted. G was better than A in eight missions, tied twice and lost twice. A/G/K/S rejected 48/111/111/222 point instances for reservations. No pair of selected endpoints was closer than 1.73 m. That says little about sharing the approach. At 14 s 12/15/14/12 actors still had a movement claim. None retained one at 40 s. S had one measured segment contact with the fixture wall, on an original point reached by native movement (rotation 2 actor 7). This observer cannot resolve penetration.

G and K each began nine direct hops with two-leg plans. The 10 Hz traces put 5/12/15/9 of 36 distinct pairs per treatment inside 0.60 m during someone’s active approach before 14 s. Of those, 0/1/3/1 came that close during an active hop. In `ce9daf191354-1` K actors 6 and 7 were about 0.16 m apart at 2.417 s during a hop. The owner recorded native continuation after a block at 2.682 s, then arrival at 5.505 s. The trace does not identify the cause of the block. An extra dry check before dispatch does not prevent moving actors from meeting later.

### A final test of the cheap estimate

On the first bounded panel there were 28 G successes with only 0.12 m passing, four with only 0.40 m and 24 with only 0.90 m. Taking a single depth would therefore deny some useful choices before scoring. In 56 of its 112 successes the best original point on that object at its undiscounted price matched or exceeded the adjusted winner. On the challenges S led G by 13/128, just beyond the original 10-point screen. In 11 of 16 discordant pairs favouring S there was no qualifying G estimate. These findings motivate one further comparison.

Keep G and change one component at a time. N leaves the original approach credits alone. P tops up to four instead of eight, retaining an existing higher approach credit. M samples 0.30 m back instead of 0.50 m, just beyond the exposed 0.18–0.28 m stone failures. First use the two 20° panels, the original course and the next material/bearing cases on both maps. Check arrivals and departures in addition to the score. Do not tune further against these layouts. Measure S directly alongside G and M before interpreting the 10-point difference. A smaller credit, shorter margin or dropped penalty has to preserve real screening across surfaces to be preferable. Revisit the simpler choice on live opportunities if this evidence changes the recommendation.

Two further controls matter to the recommendation. Reverse the subject order on the same 12 group rotations and separately widen the spacing from ±2.45 to ±3.50 m. Count distinct pairs in the active 14 s window separately from rejoining. Exercise smoke at a scripted benchmark pass with and without a nearby barrier. The pilot with a 22 m wall bounded out smoke, so remove that distant object in both cases.

The first 48 advance missions also warrant one specific follow-up. G selected 41 additions in actual play. The executor refused a complete direct route in all 39 cases with an initial probe, although it sometimes launched a first leg. Test G against K on the same street designs. Record the locally promoted point and K's reason *before* dispatch as well as the executor's own probe. This can distinguish an avoidable estimation error from a route lost between the comparison and execution. Leave the launch code alone.

The original 12 reference missions at `36b9b13` were set aside after review found that even the expanded budget reset the remaining count to zero. G and K deliberately expand at most one object and are unaffected. Decrement the remaining reference budget on each expansion and require a two-object control to demonstrate both expansions. Repeat all reference scenes on the corrected fixture.

## Resume

Design recorded in `420a9e6`. HEMTT, self-test, HC rerun 67/67 after a transient suppression failure, 5/5 focused unchanged. In the primary checkout `tmp/reachable_cover_research/`, primary/light, separation, bounded, timing, stress, admissions and field are complete. Raw references in `reference/` are invalidated, run the corrected four including refPair into `referenceFixed/`. The focused A/A then both A/B orders run via the pinned `36b9b13` checkout in `abStudy/`. Next run the final score and admission controls and live G/K. Time townBurst at `36b9b13` and A/G/M/S on the corrected fixture only with the host idle. Keep logs and scripts, review all contrary results and publish research only on `codex/reachable_cover_research`.
