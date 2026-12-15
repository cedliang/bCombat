# Can the soldier reach and keep the chosen cover?

[Research queue](README.md) · [Decision model](../decision_roadmap.md#1-decision-model) · [Reachable cover](../decision_roadmap.md#reachable-cover) · 15 December 2026

## Answer

**The approach correction by itself failed.** Additional positions helped. A capped three-point estimate matched the complete planner in the clean course at substantially lower cost. Check real opportunities and counterexamples below before deciding whether this warrants production work.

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

## Resume

Design checkpoint `420a9e6`. Preflight HEMTT check, build and self-test passed. HC suite `593324d5` failed one suppression restoration test, then 5/5 focused and `58be0098` 67/67 passed unchanged. Primary and light at `33a24bb`, separation at `c5e8d9e`, bounded at `f7fda78` and timing at `a43b3fc` tabled in the primary checkout under `tmp/reachable_cover_research/`. G is the leading cost candidate. Challenges and the research PBO on a stock choice benchmark piloted. Next run the measured challenges, time four simultaneous adapters serially on the unloaded host, then compare the stock benchmarks in both directions and against A/A. No production work on `codex/reachable_cover_research`.
