# Can the soldier reach and keep the chosen cover?

[Research queue](README.md) · [Decision model](../decision_roadmap.md#1-decision-model) · [Reachable cover](../decision_roadmap.md#reachable-cover) · 15 December 2026

## Answer

**Do not ship the obstruction correction alone.** It removed credit for an approach that entered the wall’s footprint, but often left the soldier choosing a distant fallback. On the v1.26 shifted course it yielded 5 sustained successes in 72 assignments against 8 for the release. With a credible offer around the end of the same wall, the correction helped. The combined historical design achieved 64/72 and beat the correction alone on every server, including the repeat.

**A full route search during selection was unnecessary on that course.** Three depths on one object, conditional repricing and a check for room across the end (J) came close to verifying the finalist with the real hop planner (K). Both still let the release executor make its own safety checks. On moving Altis teams without the end check, only one of 41 promoted town destinations reached a hold. J and K subsequently picked no added destinations on the paired Altis streets.

**Defer a broad behaviour change.** If the coordinator proceeds after the launch work, the small J experiment is the candidate to take to a post-launch playtest. On deliberately favourable freestanding walls it reduced exposed time by 5–7 percentage points on average, but the teams made about 4 m less progress in 60 s. The effect on firing was less stable. Even confirmed turns can crowd other soldiers. There is no evidence here of a general survival improvement.

| Change | Sustained /72 | Still screened near goal /72 | Four fresh Altis choices, ms | Extra ms per four vs matched A |
| --- | ---: | ---: | ---: | ---: |
| A, release | 8 | 11 | 22.8 | — |
| B, deny obstructed credit | 5 | 8 | 27.1 | +3.7 |
| C, extra checked offers and additive credit | 50 | 52 | 76.1 | +52.1 |
| D, C with B | 64 | 64 | 77.3 | +53.3 |
| A, release in the later comparison | 13 | 17 | 22.6 | — |
| G, three estimated positions | 72 | 72 | 24.4 | +1.9 |
| J, G with a local clearance test | 71 | 71 | 25.0 | +2.5 |
| K, G with one full confirmation | 72 | 72 | 31.5 | +9.0 |

Each group of four rows comes from its own 36 missions, split equally across VR and Altis with two matched layouts per mission. A sustained success is one continuous second of independent screening within 2.2 m of the first dispatch point, starting by ten seconds. Final screening is near the goal at 14 s. Selector timings come from separate serial Altis missions. Each time is the median of four mission means. Extra cost is the median of the four within-mission differences. The cost and behaviour tests answer different questions.

[Decision trace](#one-decision-point-by-point) · [Selection costs](#what-the-search-costs) · [Live Altis](#how-often-a-real-choice-changed) · [Live VR](#where-the-smaller-change-does-affect-live-play) · [Engineering recommendation](#engineering-recommendation) · [Reproduction](probes/reachable_cover/README.md)

## Scope and prior evidence

Research branch `codex/reachable_cover_research` started at `8098148`. At intake, local and remote master were `80981489783ef70dcf991b51c2dc90b2c79fa459`. The release tag v1.26 peeled to `9ad144b48a22e056dc0c54e07a79a71dbecd2601` in both places. Both have addon tree `133bf193659827ffd7c1246c17a7eb28412e202e`. All trials used the Git build of **9ad144b**. **8098148** supplied the harness, mission helpers and benchmark analysis. The historical [launcher](probes/cover_freeze/launch.py) pins another bootstrap and gameplay. It remains intact. No experimental change to launch, ATTACK, movement, orders, perception, deadlines, posture control, cleanup or the 12 m hop limit.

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
- **Cost.** Compare the complete solve with outer timers and count work in a separate instrumented arm. Inspect individual frames, repeated and first batches, especially simultaneous town decisions. Record load and avoid unrelated work for timing. Use wall ticks and independent callback starts, simulation time for gameplay. Treat sub-tick differences cautiously. Target ≤1 ms extra per fresh solve on typical tested geometry and ≤4 ms extra for four simultaneous fresh choices, with no systematic additional missed frame or >0.1 s delay in first response. Inspect tails and hard caps separately. These are incremental research budgets motivated by the [measured peaks](performance_profile.md#concentration-in-one-frame). Recheck them on a client.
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

A/B/C/D median first comparisons came 0.201/0.265/0.234/0.201 s after stimulus, in line with the first cue. Median first commands came at 0.298/0.331/0.299/0.307 s. The four main arms had no dropped orders, active claims at cutoff or departures from sustained protection. The extra A lane had one dropped order and one exposed arrival (7/8 screened). The lighter series recorded three dropped orders in A. In each set, a repeat lane means another actor in the same mission.

Prior recognition varied. At the last pre-stimulus check, 113/324 already had knowledge 4, the rest zero. All were 4 at stimulus. For those starting at zero, A/B/C/D achieved 4/52, 3/45, 33/48 and 35/42. For those already at four, results were 4/20, 2/27, 17/24 and 29/30. This is still a recognised-opponent test. It cannot tell us what would happen without the initial report. A began with 48 native moves, 20 launches and four turns. B changed 44 A destinations within 12 m to goals beyond it. None of those 44 sustained protection in this series. Do not infer that every longer approach is invalid.

### One decision, point by point

VR rotation 2, layout 1, sites 0–3, run `b7f2c6f187ee-2`. The wall is centred at (−5.50, −1.20) m from the start. The approach test one metre before (−6.86, −2.02) is near (−5.90, −1.74), inside the wall's own horizontal Geometry box.

| Arm | What survives to compete | Movement and observation |
| --- | --- | --- |
| A | Original point 55.85 | Direct route refused, native travel timed out |
| B | Original 47.85. The distant 14.85 m point earns a 2.23 shelter refund to reach 49.09 | Native travel timed out |
| C | The checked addition at 47.12 + 8 loses locally to the original 55.85 | Same near point as A, timed out |
| D | Addition 55.12 beats the reduced 47.85 on the object and wins overall | Hop via (−3.67, −4.34) toward (−6.41, −4.58), reached (−6.56, −4.58) screened at 4.657 s and released |

The winning turn in D never reached final comparison in C. Looking only at the winner and the executor would conceal the lost alternative.

### Separating the historical bundle

Fixture `c5e8d9e`, 60 fresh missions including the 36 course missions, 12 each on concrete and stone at −20°, 0° and +20°. The angle denominator is eight per model and bearing, balanced by orientation, direction and map. Compare within each panel.

| Change relative to D | Course sustained /72 | Angles sustained /48 | Reported arrival /120 | Screened at arrival | Final at goal /120 |
| --- | ---: | ---: | ---: | ---: | ---: |
| D, checked and additive | 63 | 32 | 95 | 95/95 | 95 |
| E, allow new successes at ordinary price | 39 | 13 | 54 | 54/54 | 54 |
| F, drop the half-metre margin | 72 | 41 | 120 | 111/120 | 112 |
| H, cap combined credit at eight | 64 | 29 | 94 | 94/94 | 94 |

E changed 52 of 120 choices and lost 48 successes while gaining five. H changed 26, with two gains and four losses. It kept the original ceiling. D's independent repeat gained two and lost two on its 60 matched layouts. **The size of the incentive matters. There is little support for paying both credits.**

F's +20° concrete result was 8/8 sustained and 7/8 final against D's 2/8 sustained. On stone at +20° it was **1/8 sustained, 8/8 arrived** against D's 8/8 sustained. The seven exposed stone landings were 0.18–0.28 m short along the planned straight leg. On the course the two F soldiers exposed at arrival were 0.36 m short and subsequently gained protection. A hard half-metre test costs real successes, yet rewarding the exact endpoint without a margin can be very misleading. One sustained F success lost screening while still near its goal (VR concrete 6 site 4). No segment touches or solid crossings in this panel.

### Can we limit the work?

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

G and K spend their allowance on the first eligible elongated hard object in the ordinary collection order, centre within 12 m. The actor must be outside the long face, project within the long axis and be on the same side of its centre as the perceived contact. The actor must pass basic hop eligibility and be below 1.2 m/s. Each addition is 0.70 m beyond the end away from the contact. Keep all release filters. Require full close protection there and 0.50 m back along the horizontal wall normal toward the actor's side. Bring its landing credit to eight. On full original points of this object, discount the existing eight only where the nominal final metre meets its bare horizontal Geometry rectangle. Restore the original object winner if no new point wins locally or K's one confirmation fails. Carry the result into the original comparison. This predicts one shape of trip. The ordinary executor still tests physical feasibility for the winning destination.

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
- Street A/G/D additionally averaged 28.5/31.1/73.8 standing-clearance calls, 16.9/17.5/24.0 cheap scores and 2.5/2.25/2.125 path prices. Protection took about 2.49/2.78/4.08 ms per actor, scoring 0.31/0.39/0.53 ms. B averaged 1.625 straight probes and 2.75 box checks per actor on streets, I just 1.625 box checks. Median first-round batches on streets were 27.0/24.5/77.0 ms for A/G/D, versus 23.0/24.5/81.0 in the other 44 batches per arm. A cold outlier cannot explain the difference.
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
- S gained 16 and lost three versus G. One S success also lost screening by cutoff while still near the point (VR bearings 12 site 4). The lead was two at 0°, seven at the oblique bearings and four among the blockers. On the extended wall S's four rescues used proposal 7. The short search never proposes that offset. G sometimes promoted an addition even with a blocked corner. In the eight extended cases it chose four additions without a sustained success. K refused six local attempts for an obstacle and won none. A valid native option remained eligible.
- Excluding people from the screening ray left the same success counts for all four obstruction treatments. No torso segment touched the measured walls or crossed at a solid section. Closest observed horizontal centre distances to a parked soldier were 1.56/0.56/0.57/0.57 m for A/G/K/S. Each of G/K/S came inside 0.6 m once. These are centre distances. The measurements cannot establish capsule penetration.

### Admission, orders and travel

Fixture `36b9b13`, 48 dedicated missions. One real adapter call per actor in a common frame, passive subjects against a known contact, no ongoing firing or Halt Cover. Use the independently observed screen excluding people. Controls have four actors per server. The first window ends after 14 s.

- In 16 control missions the four treatments A/G/K/D kept all 16 useful mission Moves, all 16 came within 1.5 m of that destination and all were screened by the end. STOP and disabled PATH prevented all 32 moves. All 16 straight runs used the existing direct hop and sustained protection. Each arm saw four of each control. They do not establish Zeus or player-order safety.
- In eight protected missions A/G/K stayed 8/8 each. D sent 4/8 to other cover through the real adapter, all four reaching screening. The pure cost workload had a favourable fixed pose and orientation for such a move. D's search can therefore cost time and change an already protected decision even though the implementation of Stay has not changed.
- In 12 native-only missions A/B/D/G all handed the old point to `doMove`. For each arm the controller reported nine arrivals and three dropped orders. None of the 36 arrivals was screened at the first following sample. Two soldiers across the 48 gained sustained protection. With hops disabled the checked variants could gain no planning evidence and G used stock selection. This is a limitation on the reach of the design.
- A refusal can precede a successful detour. In primary Altis rotation 7 site 4 (`55b3337d5d65-1`), B issued native travel at 0.331 s for a point 14.83 m away. One path callback measured 16.66 m. The 10 Hz track through 7.3 s travelled about 16.02 m and deviated laterally by 2.80 m. Sustained screening started at 6.804 s and arrival was reported at 7.167 s. A blocked nominal line must not veto native travel.

### Three soldiers choosing together

Twelve missions at `36b9b13`. Four independent groups per mission, one per arm, starts at 0 and ±2.45 m across the approach. One common adapter frame, sequential admissions and immediate reservations. The leader and first follower crouched and the last follower actually stood in every group despite the same crouch request. The 90° wall and leader-first order varied together, as did the other orientation and last-follower-first order. At 14 s the contact became captive. Follow the controller through 40 s separately.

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

### Separating the remaining score effects

Fixture `9733a5c`, 124 missions. Same initial stimulus and four-way lane allocation on both maps. Each column is sustained screening by ten unless otherwise labelled.

| Change to G | Course /72 | ±20° and 0° /48 | Other models /96 | Blockers /32 | Total /248 | Final /248 | Screened at report |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| G | 72 | 42 | 86 | 9 | 209 | 212 | 212/212 |
| N, keep original approach bonus | 51 | 15 | 47 | 4 | 117 | 124 | 122/124 |
| M, 0.30 m margin | 72 | 44 | 83 | 9 | 208 | 211 | 207/211 |
| P, top up to four | 72 | 40 | 85 | 10 | 207 | 210 | 210/210 |

- Removing the conditional correction cost 94 successes and gained two. N lost on 64 servers, tied on 58 and beat G on two. One N move lost its order. For M the corresponding record was 9/107/8, for P 8/110/6. The independent G repeat gained one and lost none in 124 matched comparisons. P still changed 59 first goals. Eight extra points are not established as necessary. The obstacle correction matters **when something useful can replace the existing point**.
- M's four concrete +20° successes were actual turns to the shallow addition. Both G successes there were native moves to original destinations. All G, M and P assignments on stone at +20° sustained screening. The four M arrivals without screening, three on the course and one on stone, stopped 0.30–0.36 m short and later screened. Prefer the more conservative margin given the lack of aggregate benefit. No wall touches or solid crossings on these panels.

### Order of admission, spacing and smoke

Fixture `9733a5c`. Reversing the sequence in 12 fresh three-person missions gave 19/23/22/19 sustained outcomes and 18/22/18/17 final positions for A/G/K/S respectively, each of 36. During active movement before 14 s, 6/17/11/11 pairs came within 0.60 m, 0/4/3/2 during a hop. Across both orders G gained 12 sustained successes over A in 72 assignments but increased close pairs from 11 to 29 of 72. Eleven G actors handed off after a blocked hop, versus none in A. Six of those eleven still sustained screening. Simultaneous opportunities are not independent and good endpoints cannot reserve the way there.

At wider spacing over eight missions the corresponding sustained counts were A 7, G 18, K 15 and M 14 out of 24. Active close pairs numbered 5/7/8/8. One wall contact occurred in M, actor 1 of rotation 6 on native travel to an original point. Neither wider spacing nor a route check removes congestion. No movement claims remained at the 40 s cutoff in either repeat.

In the empty smoke control all 16 subjects had supplies and recognised the contact. Twelve had an actual smoke comparison, accepted it and released smoke. Four lacked a personal fix and pressed instead. With the 6 m wall in 8 more missions all 32 choices bounded out smoke and actually moved. A sustained screening in 5/8 and G/K/S in 8/8 each. A newly priced destination can matter in a situation permitting smoke. This control shows no direct substitution for an otherwise winning throw.

### What the shortlist hides

Fixture `9733a5c`, 16 fresh dedicated missions, four scenes × four rotations × four snapshots. Alternate the order of evaluation each run. The four subjects on a server share a clock and environment. Treat the server as the independent repeat. Record a different action or displacement over 0.15 m. All statements concern a stationary, recognised Evade comparison with the stock object caps, positive floor, bounded terrain fallback, held alternatives and unchanged building collection. The verification reference checks every addition **that already passed G's margin**. It cannot find false negatives of the estimate.

- Pricing every retained path in place of the optimistic stop and quota changed **0/64** winners. Keeping every positive original outdoor alternative as well changed two, both at the second Kavala start. The rival was 2 m away and won by 0.35. There was no engagement budget pressure on this intent.
- Keeping the other positive points and fully pricing G's list changed four of 16 barrier choices. Each chose a depth 0.50 m away. Opening the three-point expansion on all eligible objects then changed **8/16** in the deliberate two-wall control and none in the other three scenes. The control recorded one expansion in G and two under the wider budget. It demonstrates a price of the single-object limit. It does not demonstrate that the new winners would travel better.
- Full verification after those changes altered four town choices and none elsewhere. On the original capped list K also changed four town choices relative to G, twice each at the second Kavala and Sofia starts. Replacing G with K still left the earlier same-object loss in Kavala. A second round of path refunds on the existing list would miss that mechanism.

### How often a real choice changed

At `36b9b13`, 48 fresh missions, four separated town sites per mission, six western soldiers advancing toward three stationary opponents per town. Two fixed starts per town. The benchmark sets full detail, removes the danger-distance cutoff and suppresses fleeing. The mission fixes the eastern side's path. Movement, perception after the initial leader report and cover release otherwise run normally. No continuous source stream. First contact itself remains outside the comparison. There were no early western shots, seven of the 192 western teams had no observed Suppressed event, and every site remains in the analysis. A near pass is only one possible trigger. Movement in this 60 s window often made little progress toward the mission goal.

In diagnostic missions the other selector also evaluated a copy of the current situation in the same frame. Only the assigned result entered the adapter. The observer checked reservation equality. It cannot remove timing, engine query or cache-warming effects. Count a different action or horizontal destination change over 0.15 m. Adding height to the distance did not change the count. No difference in 953 A/A replays, including 478 that collected candidates.

| With comparison | Fresh searches | Other eligible replays, held option already dominant | Changed | Actual G additions selected |
| --- | ---: | ---: | ---: | ---: |
| Invulnerable, 8 missions | 447 | 547 | 33 | 13 |
| Damage, 8 missions | 285 | 75 | 17 | 7 |

All **50/732** changed searches were cover for cover. There were 35 knowledge anchors and 15 bearings. One changed search followed a hit. Two of the 30 actual A moves in discordant cases were building choices. Changes affected 38 actors in 15 missions, with just 8/343 on the first set of streets and 42/389 on the second. These are conditional opportunities. Under the treatment that actually ran on these 50 occasions, A had 5 sustained successes in 23 complete windows, G 1 in 15. The other twelve windows ended early. Actual opportunities are neither randomly paired nor independent.

Including repetitions without the extra comparison, G chose an addition on 41 of 833 fresh searches (716 matched reactive movement requests, 558 outdoor, 158 building). **One reached a controller hold.** There were 17 timeouts, 11 order replacements, eight deaths, two dropped orders and two new orders before launch. Of the 41, 39 reached an initial route probe. It refused 33 for an obstacle and six for a person in the way. Six still began a short hop, 33 began with native travel. Thirteen observation windows ended with death. Only 2/28 complete windows sustained screening near the original goal by ten. One was on a request the owner recorded as abandoned. Here the 4 Hz independent ray must be screened against *every living opponent in the lane*. It may include intervening people, and an actor may have started another task. This differs from the historical endpoint. The controller finding is independent of the ray definition.

The 41 cases represent 34 actors on 25 teams in 18 missions. Of those, 17 were on the second Kavala start and 15 on the second Sofia start. Among all 833 fresh G searches, 822 followed incoming fire, ten a hit and one a reconsideration. G's 517 other outdoor choices reached 132 arrivals or holds and sustained on 112 of 427 complete windows. Those offers occurred in different situations. The comparison gives context only.

| Actual play, eight missions per row | G−A gap closed to mission goal, m | G−A exposed share, pp | G−A west shots | G−A deaths |
| --- | ---: | ---: | ---: | ---: |
| Invulnerable, extra comparison | −3.81 | +5.3 | −2.19 | 0 |
| Invulnerable, lighter | −0.96 | +1.5 | +9.00 | 0 |
| Same treatment on both sides, extra comparison | +2.97 | −2.0 | +6.25 | 0 |
| Same treatment on both sides, lighter | +3.19 | +1.2 | −3.19 | 0 |
| Damage, extra comparison | −1.12 | +1.3 | −5.94 | −0.06 |
| Damage, lighter | +1.17 | −3.2 | +2.75 | −0.19 |

Mean within-mission differences of two six-person western teams per treatment. The A/A split uses the same labels and site rotation. Shots and deaths are counts per team. Goal progress is mean change to the last living sample per actor. Exposure is the share of living, opposed observations with at least one open line, averaged over teams. Deaths remove later opportunities. There were 111 western deaths with the extra comparison and 105 without, of 192 western actors per damage panel. During the 48 missions the reader matched 2,253 incoming requests to their actual comparison exactly once. It separated 22 hits, four reconsiderations and 25 Halt Cover requests. Across the 192 teams, the controller still classified 144 actors as moving to cover at cutoff. No general advance, fire or survival gain is established. The low success of the actual additions and the sensitivity to street set matter more here than the sign of a small casualty difference.

### What confirmation could have prevented

Fixture `9733a5c`, eight invulnerable and eight damage missions, same Altis street starts. Each ready comparison also ran the opposite choice, G or K, with the same perceived inputs and the same locally promoted point if any. A change reflects which point represents the object in the common comparison. No executive substitution occurred.

In 805 fresh searches, 50 distinct evaluations promoted a new point on its object. Of those 35 were on one of two city wall models. K refused **46/50** before dispatch, 33 for an obstacle, six for a person in the way, five for a speed cap and two for height. It changed the overall winner 39 times, all cover for cover. The other 673 replays were already dominated. The preliminary check can identify many unsuitable offers.

Yet the replacement was rarely better in these fights. Where the replay disagreed, 1/18 actual G requests and 1/21 actual K requests reached a hold and sustained protection. Three on each side had incomplete windows. Different actors actually ran the moves. Three of the 21 K replacements were building slots. In `1d9b2714c2ab-3` actor 22 K would have refused a city-wall addition. G chose it, the executor refused the direct route, and native travel reached a screened hold after 3.89 s. Conversely, in `18f5cae7989a-3` actor 32 found a real checked turn behind stone, launched and held it. Across all 20 actual requests for additions, only two received full two-leg plans, both previously clear in K. One was displaced by another order. Preserve the distinction between an extra candidate failing proof, the old fallback also failing and a viable launch getting superseded.

### Last feasibility check

The first eight undamaged confirmation missions gave 32 refusals in 35 local promotions, 22 for an obstacle. Mounting a full check on every such promotion is costly in the town timing panel. These checks cannot say how often another wall simply extends across the predicted end. Test just **one additional local clearance query** J before stopping. On the provisional new point from G, use the existing 0.40 m inflated box segment along the wall normal, from 0.40 m in front of the near face, through the end, to the addition. Keep the release winner on that object if this fails. It makes no people, terrain or turn guarantee. It changes neither the existing route planner nor the first selected task.

Compare J with K on the same live Altis situations, recording both local reasons even when a different object wins. Measure the cost including generation in the matched serial runs. Check what this shortcut gives up on the clean course and multi-object obstructions, then offer it to moving formations in a deliberately favourable VR layout with two isolated walls per lane. The latter removes the adjacency problem but keeps the mission Move, actual contacts and competing choices. Use A as control there, including an A/A order split and a repeat without the extra comparison. This is an opportunity test. It cannot estimate prevalence. Do not tune another route filter if this one fails.

### Does the end check pay for itself?

Fixture `3dd4d58`, 76 fresh geometry missions. These treatment totals compare the same layout menu. The actors occupy different physical sites even in matched pairs.

| Sustained | Course /72 | Altis models and bearings /48 | Blockers /32 | Total /152 | Final at goal | Screened at arrival | Median exposed s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| A | 13 | 7 | 3 | 23 | 29 | 28/28 | 13.91 |
| G | 72 | 39 | 9 | 120 | 122 | 120/122 | 4.32 |
| J | 71 | 39 | 9 | 119 | 120 | 120/120 | 4.32 |
| K | 72 | 42 | 7 | 121 | 123 | 123/123 | 4.32 |

- J beat A on 64 missions, tied on 11 and lost on one. A's repeat gained two and lost eight on 76 matched layouts. K changed 13 goals relative to J with six gains and four losses. No measured solid crossings. Two wall touches were in A or its repeat, both on Altis. A had five dropped orders. G/J/K had none.
- All 111 selected J additions received a complete two-leg plan in these layouts. The one J course miss was VR rotation 10 site 6 (`ab0e9575c631-4`). All three additions had failed exact protection *before* the end test. J timed out at the distant alternative. The box query vetoed 14 trial additions, all in the blocker panel. It did not solve a parked landing or supply a second route. These comparisons do not establish interchangeability with K.
- In **16 other live Altis missions** with a paired J and K evaluation there were 762 fresh searches, 448 additional replays dominated by a held choice and 67 provisional additions on an individual object. J rejected 62, every one also refused by K. K rejected an additional three for an obstacle. Two passed both. Other objects or the release fallback won in every case. **No added winner and no overall disagreement.** It is possible to avoid most bad offers here cheaply. It is much harder to offer the soldier something better. This cannot establish improved fighting on these streets.

### Cost of the bounded alternatives

At `3dd4d58` repeat the pure serial study with 12 arms rotated through all 12 positions. Use four outer-only missions per scene, then two instrumented missions each for the barrier and town. No selection timer spans a frame boundary. One of 21 attempts failed the **host** guard (`bb473ff85ecf-1`, first plain town rotation). CPU use briefly exceeded 50% during startup and averaged 20.42% for that worker. Preserve it under `timingExclusions/`. The identical replacement `5ab6651e23c3-1` passed at 6.05%. The 20 included missions saw initial one-minute load 0.29–1.79 and 4.63–7.15% busy. As before, each cell shows the median of four mission means / 95th percentile across 48 batches of four, in wall milliseconds.

| Arm | One barrier | Altis streets | 16 walls | Protected |
| --- | ---: | ---: | ---: | ---: |
| A | 6.4 / 12 | 22.6 / 31 | 25.0 / 28 | 3.2 / 4 |
| G | 9.0 / 22 | 24.4 / 27 | 27.0 / 30 | 3.1 / 4 |
| J | 9.6 / 23 | 25.0 / 28 | 28.2 / 37 | 3.0 / 5 |
| K | 15.3 / 18 | 31.5 / 41 | 27.0 / 32 | 3.0 / 5 |
| N | 8.4 / 10 | 24.4 / 30 | 27.4 / 35 | 3.1 / 7 |
| M | 9.4 / 19 | 24.4 / 29 | 27.7 / 35 | 3.3 / 7 |
| P | 8.7 / 17 | 24.5 / 28 | 27.4 / 33 | 3.0 / 7 |
| S | 28.6 / 41 | 74.7 / 91 | 60.2 / 64 | 30.3 / 43 |
| D | 25.7 / 29 | 76.8 / 103 | 59.9 / 67 | 30.5 / 44 |
| E | 25.8 / 37 | 77.0 / 101 | 59.2 / 62 | 3.1 / 6 |
| F | 25.5 / 35 | 75.9 / 114 | 58.8 / 64 | 29.4 / 43 |
| H | 26.0 / 29 | 76.5 / 116 | 58.9 / 66 | 3.4 / 7 |

- J added a paired median **3.21 ms** at the single barrier (range 2.83–4.00), **2.50** on streets (0.75–3.75) and **2.58** among 16 walls (2.17–4.25). Typical increments were 0.80, 0.63 and 0.65 ms per actor. This passes the typical budget only. There was no 40 ms next-callback interval for J. Its single-barrier tail nevertheless exceeded K's, and even in the dense layout where the guard usually prevents work, the increase could exceed the four-actor target.
- K added 8.92 ms at the barrier and 9.04 ms in town. S added 22.21 and 53.13. Peak street batches reached 34/34/45/101 ms for A/J/K/S, with 0/0/3/48 next intervals ≥40 ms. D/E/F/H also had 48/48 each. Simply shrinking the reward or removing the landing sample while still evaluating the wide set does little for collection cost. In the protected control D/F/S left on all 192 choices each. All the other arms stayed.
- Counts from the additional instrumented missions explain why the end test is comparatively cheap. Street box checks averaged 0.25/0.625/11/48.875 for G/J/K/S. J adds at most one beyond G, with no call to the full planner during selection. K and S attempted 0.375 and 8.25 plans per street subject. The execution probe on an actual winner remains payable. Early confirmation cannot safely substitute for it. The adapter and solver times omit later controller work. In the 32 town adapter missions below, 62 of 108 initial two-argument probes spanned simulation frames, up to eight frame boundaries. The 46 within one frame took 0–2 ms by the wall clock. Adding scheduled elapsed time to the selection cost would mix work and suspension.

### Four real reactions in one simulation frame

One fresh server per four reactions. Two street sets and both iteration orders. Four missions per treatment, 16 subjects. Use the same one-shot recognised adapter control as the reservation cases. All subjects begin crouched and exposed with no active command. The wall timer covers all four adapter calls including the observed comparisons, admission and brief logging into arrays. It stops before the asynchronous movement controllers. The separate callback clock starts at the same instant. These are distinct from the pure solver and from the seconds measured inside the simulation.

| Fixture and selector | Adapter ms, median (min–max) | Next callback ms, median | Command s | First 0.40 m s (observed) | Sustained / final | Screened at next sample / arrivals | Timeouts / dropped |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `36b9b13` A | 24.5 (22–27) | 31 | .135 | 1.20 (14) | 6 / 6 | 6/8 | 8 / 0 |
| G | 25.5 (25–27) | 30 | .200 | 1.22 (14) | 5 / 6 | 6/6 | 8 / 2 |
| K | 32 (26–41) | 34 | .186 | 1.27 (14) | 6 / 6 | 6/8 | 8 / 0 |
| D | 79.5 (57–100) | 81 | .134 | 1.22 (16) | 9 / 10 | 9/9 | 7 / 0 |
| `3dd4d58` A | 25.5 (23–41) | 31 | .157 | 1.26 (14) | 6 / 6 | 6/8 | 8 / 0 |
| J | 25.5 (24–27) | 31 | .133 | 1.22 (14) | 6 / 6 | 6/8 | 8 / 0 |
| K | 32.5 (28–37) | 34.5 | .139 | 1.31 (14) | 6 / 6 | 6/7 | 8 / 1 |
| S | 76.5 (69–85) | 77.5 | .123 | 1.13 (16) | 8 / 10 | 8/8 | 8 / 0 |

Use medians among issued commands and observed physical steps. The first step may follow stance changes, the controller's transition to movement or native pathfinding. The 10 Hz sample clock has limited resolution for a 0.1 s comparison. Retain actors without a step in all protection denominators. The screening results use the first 14 s. Controller status includes the follow-up to 32 s. D and S each had two building timeouts after 14 s. All 128 moves were admitted. Three missing release entries accompanied the three dropped orders. No active movement claim remained at cutoff. Of the first series 14/16 A, G and K choices each were outdoor, as were 12/16 D. Those choices alone produced 4/4/4/7 sustained successes respectively. The first set had some additional host activity on G rotation 11 (8.06% busy across all logical CPUs, adapter 25 ms) within the timing guard.

G promoted on the second Kavala and Sofia starts twice each. The four additions met a refusal at dispatch, followed by two native timeouts and two dropped moves. K restored the original choice. Conversely, **all four D additions sustained** on the first Athira and Sofia starts. In Athira the planner took a checked turn to proposal 5, 1.20 m beyond the end and 0.40 m past the face. The 67.55 score included both credits and a 1.42 refund. A's alternative at 59.98 beat the best G offer at 58.66. A/G/K timed out on both repeats there. The smaller search cannot offer that point, and the capped price alone would have been below the rival. In Sofia D's first-set addition used a straight hop and the original choice already worked. These comparisons provide a real counterexample to assuming the costlier search never matters.

J and both K series chose the same goals as their controls to within 0.01 m on every matched layout. They did not solve those timeouts. S again found a good turn on the first Athira start, this time at (−4.84, 0.40) m relative to the origin. This is the very point priced at 59.43 in the small fully priced reference, after the 1.46 refund, against 59.98 for the failed move. S topped it up to 67.43 by stacking the credits. This is a consequential counterexample to the capped design. An unrestricted increase would also dislodge useful Stay choices.

### Standard benchmark checks

The focused [stock benchmark review](../../tools/benchmark_analysis.md) used 20 scenarios, 58 trial rows per repeat, four repeats on each side of each run. The benchmark checkout and opt-in PBO maker were `36b9b13`. The separate G patch loaded once per candidate worker. No default registry, mission or main PBO edits. Main PBO SHA-256 `19c6369cca3799f9d80d20159858eece0cf5f834ca2550e5d0d02a9355339c18` throughout. Local G mod SHA-256 `70f4ce57cd72c7af4bd340f548f09d57e9f6349ab161ee7d8a57e880986c4c44`. The analyzer labels the reused local binary's source unknown. Use the recorded generator, marker and byte identities for attribution.

- Same build `ab1-b96e7c5f0a6e`, forward `ab1-d83a969a7b22`, reverse `ab1-0c1db4b9d619`. Eight fresh workers per run, one per side and repeat. Both A/B orders and the A/A have 660 comparable metric rows, 606 measured on both sides. No excluded workers or trials. Missing values remain missing. Analysis of the selective archive reproduced the original combined JSON byte for byte.
- Read G minus v1.26, equal weight by run. In both ordered movement scenarios each side reached the order in 32/32 trials per scenario with zero cover tasks. The sheltered burst also stayed protected without a cover task. Empty smoke chose and released on 16/16 per build. Open and screened smoke trials chose cover instead. One release 23.5 s into `live_move_off` was on the reverse run's stock side, with zero bCombat issues or matches. No opener mismatch in the sampled smoke cases. Keep native activity separate from bCombat admission.

| Selected measure | Release | G | Forward Δ | Reverse Δ | A/A Δ |
| --- | ---: | ---: | ---: | ---: | ---: |
| Close pass, protected share | .809 | .833 | +.011 | +.038 | +.006 |
| Live choice at 100 m, protected share | .734 | .750 | +.029 | +.003 | −.028 |
| Normal advance with damage, m per soldier | 50.92 | 57.04 | +2.58 | +9.68 | −2.73 |
| Normal advance, formation gap m | 7.96 | 8.63 | +.83 | +.50 | +1.04 |
| Red attack with damage, m per soldier | 22.06 | 15.76 | −.44 | −12.16 | −5.11 |
| Same attack, cover arrivals per soldier | .540 | .313 | −.166 | −.289 | +.064 |
| Same attack, lost share | .144 | .350 | −.192 | +.604 | −.149 |

The choice rows have 32 observations per build. Advance and attack have 16, except lost share with 15 release and 13 G measurements. Lost share changed direction between orders. Requests per soldier also changed direction and averaged .697 versus .551. Arrival counts cannot be treated as a success probability. In the live choice, mean subject shots fell from 13.38 to 12.34 and engagement share rose from .532 to .557. On normal advance the A/A repeat range for progress was −29.1 to +6.95 m. The opposite direction on attack and missing values need attention. There is no clear general improvement.

For attribution, the separate instrumented runs `ab1-84030b37ea4a` (attack) and `ab1-0277d9bc6b60` (advance) ran just that scenario with four repeats per side, stock first and a local counting build second. No expansion occurred in **284** or **187** fresh western searches respectively. The tall `Land_CncWall1_F` here is too short to count as elongated. The other pieces are low barriers. The same instrumented selector body (SHA-256 starting `203ae98ae860`) recorded four additions reaching the winner in the course positive control. The isolated monitors saw progress differences of +0.93 and −9.74 m respectively, reversing the main signs. These separate processes and extra logging cannot establish what happened in each earlier trial. They make an attribution of the original swings to better or worse new destinations especially weak. Keep the adverse result on the post-launch checklist.

### Formation observation window

One of the first 28 VR formation runs failed the shot count check (lotsAA rotation 2, `94fff331cff0-2`). The observer had recorded 1,358 firing events at the cutoff and three more arrived during cleanup, along with other late records. All 45 trailing records are in the original RPT. The reader rejected this mission. The launch stopped before the second block of four same-build missions in this condition. No records followed the cutoff in the 80 completed Altis formation runs. Keep the first VR series separate, record the cutoff index in the unscheduled final callback, label every later record `postField` and retain the original assertion. Repeat all four VR conditions on the corrected fixture, including the comparison with and without a second solve. This changes no selection or movement.

### Where the smaller change does affect live play

`7415479`, 32 valid fresh VR missions after the recording fix. Use the same team sizes, sampling, mission order, damage off and initial leader reports as the invulnerable town cases. Angle two freestanding concrete walls across a flank of the initial formation and the opposite flank ahead. This deliberately supplies opportunities while leaving arrival, combat, competition for positions and return to the mission order live. All 128 western teams received near passes.

- With the second comparison active, J and A disagreed on **222/3,080** fresh searches, across all eight missions. The larger denominator of eligible replays was 5,009. The A/A control disagreed 0 times in 4,962, including 3,272 fresh searches. An A actor can decline movement and react again while J's counterpart would already have a task. Of the 222 changes, 195 occurred on the A side, including 18 for one actor. Count first fresh decisions separately. The winner changed on 41/192 of those, 29 under A and 12 under J. At least one choice changed for 48/96 A and 23/96 J soldiers.
- J would send 162 A Press decisions and five accepted A smoke choices to cover. Another 28 A choices would switch cover. Among 27 actual J additions the alternative was Press for 15 and another cover point for 12. The paired comparison itself does not execute the alternative. Both arms actually accepted 40 smoke choices over these eight missions. Blanket smoke displacement is unsupported.
- With and without the observer's second solve, 27 actual additions were selected per condition, 54 in all by 44 actors. Of these 36 reached a hold, nine timed out, five had an order replaced, two lost the opportunity before launch and two were still open. Of 48 with complete windows, 28 sustained screening (12/23 with the observer, 16/25 without). Of the other six, two had already met the criterion. The first executor probe found 23 two-leg plans and seven straight plans. **Of 22 refusals, 13 still reached a hold**, and ten of 21 complete windows sustained protection. Some began with a short launch. Two requests had no probe. A checked hop is useful evidence but a failed one cannot rule out native travel.

| J minus A per mission, two teams per arm | Exposed share pp | Goal progress m | Shots per team | Cover arrivals per team |
| --- | ---: | ---: | ---: | ---: |
| Extra comparison | −4.9 | −4.09 | −39.63 | +0.50 |
| Lighter | −7.0 | −3.73 | −8.94 | +0.50 |
| A/A split, extra comparison | +2.0 | −0.83 | −11.81 | −0.56 |
| A/A split, lighter | +0.4 | +1.30 | −0.88 | −0.44 |

J had less exposure on five of eight missions in each series. Goal progress fell on seven and six respectively. In the lighter series A averaged 5.51 m of net gain and J 1.78 m. Requests also increased from 140 to 161, and timeouts from 23 to 35. A soldier giving up ground to find shelter can look sensible locally and still damage formation progress or suppress return fire. This is the strongest reason to demand a playtest that includes the order and the fight, alongside a direct measure of protection.

As a sensitivity check, all 16 earlier A/J missions in the superseded VR set passed their own original checks. They showed J minus A differences of −2.3 and −7.9 exposure points, −2.28 and −1.73 m progress, and **+0.94 and −0.81 shots** per team with and without the extra solve. Keep those outcomes separate from the corrected comparison. The exposure and progress directions repeated. The magnitude of the firing difference did not. Neither live formation fixture measured capsule contacts or continuous wall crossings.

### Master drift and the meaning of a timeout

Local and remote master matched `8098148` at intake and on the first recheck. During delivery origin advanced 16 commits to `2c6a12f7ed681f3546ca94390c42ba85c3c2092c`. All changes were under `docs/`. The addon, harness and historical `cover_freeze` probe trees were unchanged. The new independent reports cover [animation queues](https://github.com/cedliang/bCombat/blob/2c6a12f7ed681f3546ca94390c42ba85c3c2092c/docs/research/animation_queue.md), [formation paths](https://github.com/cedliang/bCombat/blob/2c6a12f7ed681f3546ca94390c42ba85c3c2092c/docs/research/formation_path.md) and [cover path handover](https://github.com/cedliang/bCombat/blob/2c6a12f7ed681f3546ca94390c42ba85c3c2092c/docs/research/cover_path_handover.md). They show why an intermediate stop or later movement after release cannot by itself explain a destination choice. Their older gameplay and diagnostic interventions remain separate.

The handover report prompted one retrospective check on v1.26 using [the original group observations](probes/reachable_cover/retention.py). Across the two admission orders at ±2.45 m, there were 81 timeouts in 24 missions. **28 were already screened at the first sample following the timeout**, 27 of them more than 2.2 m from the chosen point. Seven first came within screened proximity only after release, including all three still near the goal and screened at 14 s. In total 24 were screened anywhere at 14 s. None met the historical sustained-by-ten criterion. In G rotation 8, actor 4 (`ab511ef371ac-4`), the owner timed out at 10.201 s, released at 11.296 s and the actor first reached screened proximity at 13.325 s. This distinguishes useful protection away from the proposed destination, later recovery and a controller delivery. It gives no grounds for changing the interruption policy.

## Reproduction and verification

Use the [portable fixtures and exact commands](probes/reachable_cover/README.md). Experimental gameplay stayed at v1.26 and all main gameplay and shared harness sources stayed identical to `8098148`. The build, CBA, engine banner, expected mission settings, fixture source snapshot, plan and RPT are checked together. The reference engine is [2.22.154089 Stable, Linux x64](engine_builds/2.22.154089.md). Neither concurrent launch branch supplied code or results. See [master drift](#master-drift-and-the-meaning-of-a-timeout) for the later documentation changes.

The raw evidence is local to the second development host, under the primary checkout's `tmp/reachable_cover_research/`. Start at `INDEX.md`, then `catalog.csv` and `results/`. The final catalog covers 756 accepted fresh research missions (386 VR, 370 Altis), separate from the standard benchmarks and automated suite. It accounts for 3,354,136 observation records. Treat the mission as the independent unit. Regenerating the assignment and overlay bytes from the eight pins below matched every recorded design and overlay digest. Per-mission PBO timestamps can change on replay. Use the full run ID and actor/site in the examples. The original logs and benchmark archives remain outside Git.

| Fixture | Accepted fresh missions | Purpose |
| --- | ---: | --- |
| `33a24bb` | 72 | Primary and lighter reversed four-way comparison |
| `c5e8d9e` | 60 | Separate credit, margin and cap |
| `f7fda78` | 60 | Bound new generation and planning |
| `a43b3fc` | 40 | Serial original cost and diagnostic counts |
| `36b9b13` | 176 | 64 geometry, 48 admission, 48 Altis formation, 16 simultaneous town |
| `9733a5c` | 188 | 124 score, 16 corrected reference, 16 confirmation, 32 additional group and smoke |
| `3dd4d58` | 128 | 76 geometry, 16 live end checks, 16 simultaneous town, 20 matched costs |
| `7415479` | 32 | Corrected VR formation measurement |

Keep the following outside those totals.

- 94 calibration, inventory, survey and positive-control missions. Ten failed the original checks. One had the wrong exposure at a town start. Three reference pilots passed an order flag where the audit expected an origin, yielding a script error. The first parking test included reactions from stationary placeholders without IDs. The hops-off reader mistook a reverted G for an active expansion. Four geometry pilots missed a transverse ray on a short wall model. Record parked actors separately, check the effective arm, retain the geometry assertions and use the stable six-model set. The smoke and group pilots were also refined before measurement, including the far control wall check.
- All 12 superseded reference missions, including technically complete logs. The expansion counter fix and two-wall condition are described above. All 28 early VR formation records, one with the late-event failure. Keep failures, earlier successful pilots and superseded observations available separately. A bad simulated decision, missing stimulus, death, order change or timeout never triggers a replacement.
- One further timing exclusion failed the declared host guard. Its replacement is included once. No load exclusion was needed for the 32 simultaneous adapter missions (0.31–2.04 initial load, 3.62–8.06% busy).
- Benchmarks include an extra one-scenario calibration for the opt-in PBO and for its counting observer. The main stock tests and the separate uptake checks have different mod digests. Never pool their repeat estimates.

**Release verification.** HEMTT 1.22.0 check and `build --no-bin` passed, as did the harness self-test. The initial HC run `593324d5` had one failure in `test_suppression_fsm` on prompt exit and skill restoration. Five unchanged focused repeats passed (`3f608414`), then the full 67/67 passed (`58be0098`). At `3dd4d58` HEMTT, the self-test, all 55 analyzer checks and 67/67 with HC passed again (`b2961b40`). Zero skipped or harness-reported script errors. `test_hc_locality` passed. The familiar pre-mission Linux `a3_characters_f` warning and engine animation messages remain visible in the raw console logs. A further clean-tip check at `dae3a52` passed HEMTT, the harness self-test, the 55 analyzer tests, 11 reader checks and 67/67 with HC (`15694489`). The subsequent drift note and offline timeout reader use the same runtime and test sources. The default suite runs release behaviour. It does not certify any opt-in variant on HC. The 11 offline checks cover assignment, score injection, the multi-object control, deadlines, censoring and the observation boundary. The retrospective reader was run on both group panels.

## Engineering recommendation

**Keep the accepted selector for now.** The four-way result gives no reason to implement the isolated score correction. The historical bundle exceeds the measured cost budget. The most useful post-launch prototype is **J**, a bounded proposal inside the existing comparison. A useful design for a post-launch playtest exists. The evidence does not yet justify treating this as a broad improvement across normal outdoor play.

1. Start from the ordinary incoming situation. Require a useful perceived anchor, an allowed hard search and the current posture, speed and hop eligibility before considering the narrow shape of approach tested here. Leave explicit orders, occupied or reserved slots, safety, permission, locality and mission ownership hard. Exclude Contact, unanchored reactions, disabled hops, building slots and already fast movement. The experiment includes bearing-only anchors. Preserve their restrictions on smoke and engagement.
2. Before reducing the first eligible elongated object, save the original local winner. Offer up to three points 0.70 m past its far end at 0.40, 0.90 and 0.12 m beyond the lee face. Test the existing point constraints, close protection at both heights and the estimated short stop. Within that object comparison, withhold the old eight for a full original point only when its nominal last metre meets its own bare Geometry footprint. Keep the credit unchanged elsewhere. Keep a single landing credit capped at eight. Treat four versus eight as unresolved. Reproduce J at its tested price before trying the smaller top-up with this guard. Keep the current quota and ceiling when total credit is capped.
3. On a provisional addition, inspect the space across the end once. Use the old local winner on a failed screen or if no new point leads. This avoids spending additional plans on the other candidates. A box is a conservative envelope. It misses moving people and terrain details, can reject a legitimate detour and cannot distinguish a true wall end from every discontinuity. A rejected extra proposal is not evidence against the existing native offer.
4. Feed one local representative into the original scoring and pruning. Keep Stay, Continue, Press and smoke in the same utility comparison. The final winner goes through the existing admission and executor, including a fresh route decision within **12 m**, native fallback and normal release. The experiment needs no new command authority, group intent, settings or global cache. Log the distinction between losing a local promotion, declining the final move and losing a launched order.

The conditional discount matters more than the exact top-up. There is residual model and bearing sensitivity, particularly concrete at +20°. J spends its allowance even when its first eligible object offers nothing. The estimate does not check minimum hop distance, gait speed cap, complete terrain, bodies, blend or the actual turn. A solely local change can also alter which *other* object wins, whether terrain fallback runs and which alternatives receive path or engagement prices. A larger shortlist modestly changed some winners but did not establish better landings. No change to the movement controller follows from these observations.

### What would change the recommendation

Repeat the following against the accepted post-launch revision, including any eventual change to existing ATTACK travel. Rebase the **experiments** explicitly, check the source transformations, record new digests and establish a fresh same-build control. Never silently substitute a new build under the current pins.

- Repeat the shifted course in both directions and both worlds, with A/B/C/D for attribution, then A/G/J/K for the bounded design. Include the 8 m cases, both ±20° surfaces and blocked or occupied ends. Require protection by ten, final protection and screening at the owner report. Count launches, native rescues, dropped orders and wall contacts separately. A more reliable executor can change the value of every alternative, especially the distant fallback.
- Repeat both admission orders, wider spacing, protected Stay, existing Move, STOP, PATH lock, smoke and hops off. Check cancellations and returns on the new baseline. Include the same-location, late-order and waypoint tests owned by the launch work. Keep visible crowding and glancing contact separate from confirmed crossings.
- Repeat the real-town and favourable formation panels with and without the replay observer and both orderings of the standard benchmarks. Include both damage settings where appropriate. Examine goal progress, ongoing activity, orders retained, actual time under protection, separation from the formation and human-visible congestion. Require useful opportunities beyond a single layout. Time fresh and protected choices and simultaneous reactions on an idle host, including adverse frames. Confirm behaviour with the default suite and ownership transfer.
- Human check before adopting any change. Watch a stationary individual, moving team and a mission-led street advance in SP and hosted/dedicated multiplayer. Include player and Zeus reorders, a locality change and JIP. The decision is whether earlier protection is worth the observed pauses, reduced advance and possible loss of engagement in the conditions where additional choices actually appear. These research missions cannot decide that preference.

The integration and prioritisation decision stays with the maintainer and coordinator. No gameplay change is included.
