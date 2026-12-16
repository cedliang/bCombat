# Can a soldier stay involved from cover?

[Research queue](README.md#current-gameplay-investigations) · [Decision roadmap](../decision_roadmap.md#participation-from-cover) · [Reproduce](probes/cover_participation/README.md) · 16 December 2026 · Complete

**[Coordinator brief](probes/cover_participation/HANDOFF.md) · Preserve a useful position before trying to recover one.** At an existing hold the ordinary standing peek remains the reference. A higher kneel could offer more shelter, but ending it with the initiating task often cut off the benefit. In the [timing comparison](#how-long-did-it-take-to-use-the-opening), 27/32 actors regained sight during a longer task and none responded in the pose. When the pose outlasted the task, 14/32 gave a linked response from shelter before a later return check. Eight of 16 opposed returns then found a busy actor. The [timed step](#the-animated-step-after-an-actual-approach) occasionally worked and sometimes travelled four metres. Read the [independent study comparison](#what-the-independent-investigation-changes) alongside these results.

**Before a detour, first test whether Halt Cover should leave the soldier where they are.** In eight independent missions per setting, the concrete wall blocked all three sampled torso points for the full 62 s in both conditions. With Halt disabled, the soldier saw the opponent from shelter for **59.16 s** on average by our corroborated sight measure. With Halt enabled, the soldier moved deeper, averaged **5.65 s** and held until the encounter ended. The move also hid both shoulders for 52.14 s. Extra protection can be worth that price. Starting in the open, the same mechanism gained about **58 s** of screening. Keep that option.

Three other findings change how to test a selector.

- **One metre mattered in the game.** From the edge, soldiers hit the opposing actor while screened in 12/12 missions. From the inner spot they did so in 0/12. Starting five metres back erased most of this advantage on the usual stop. Finishing a little farther could recover the response and expose the upper torso.
- **A useful opening can disappear before Fight or Hold checks engagement.** Restoring discarded points helped on a sloped barrier. On a level barrier the new winner gave up most of the three-point screening and often engaged anyway. The actual posture and landing explain why the clear/blind label could mislead.
- **A small displacement can be the benefit.** At a marginal stop, one native adjustment and a requested return gave 10/12 soldiers a response with all three torso points screened, versus 0/12 staying. With up to three attempts, none retained even two points in the final ten seconds. Farther inside, staying adjusted worked. At the ordinary wall stops the animation achieved nothing. [Test one permitted adjustment at an actual opening](#does-displacement-actually-matter) before considering repetition.

High confidence in those local mechanisms and failures on this build. Low confidence in their frequency or preferred trade in an ordinary mission. In the earlier J study soldiers spent less time stationary in the open and more time in long, quiet, screened waits. The older traces cannot settle what those waits were worth. J remains an unadopted candidate.

[Measurement](#what-counts-as-participation) · [Paired wall](#the-same-wall) · [Selection](#which-alternatives-survive) · [Staying](#what-the-ordinary-halt-move-bought) · [Native posture](#is-a-native-lateral-adjustment-viable) · [Displacement](#does-displacement-actually-matter) · [Earlier J trips](#what-j-bought-in-the-earlier-fights) · [Next experiment](#decision-for-the-coordinator) · [Checks](#verification-and-handoff)

## What counts as participation

A soldier can be quietly observing, returning to shelter between opportunities, pinned by an order, blind behind a wall, or finished with the encounter. Track these separately on **one clock per soldier**. Keep every assigned soldier and all observation time, including failed starts. A single score would hide the cost of changing the balance.

| Question | Measurement used here | What can still fool it |
| --- | --- | --- |
| What actually screened this soldier? | At the observed pose, first obstruction from the opposing eye to animated pelvis, spine2 and spine3. Credit the named wall only. Report all three, two or more, both shoulders with all three, and other obstructions separately. | Geometry samples are directional. Other trajectories, changes of pose, penetration and exposed limbs matter. Even all three can coincide with an incoming impact. |
| How soon, how long, and stationary where? | First sample and onset of ≥1 s of observed screening anywhere along the trip. Report never reached. Record seconds with zero torso obstructions while speed <0.3 m/s, and corresponding screened time. | An assigned point, claim, arrival log or STOP can precede the actual stop. A single ray at 0.6 m can hide an exposed upper body. |
| What did the soldier know **then**? | Separate the production [personal sight fix](../../addons/main/lib/geometry.sqf#L131), fixes whose estimated position also lies within 2 m horizontally of the actual actor, and those with a simultaneous eye-to-eye or eye-to-aim VIEW reading >0.5. **Joint** seconds require this last condition and a three-point screen in the same sample. | Group knowledge, danger time, a clear ray alone or an accurate remembered point can all mislead. The 2 m and view checks are observer diagnostics. A failed check leaves observation unconfirmed. |
| Was an opening used? | Log outgoing primary events, the screen and fix in that event, and distinct events subsequently linked to an impact on the assigned opponent. Also report those with corroborated sight at issue, responses issued under an owned STOP, near passes and incoming registrations. | Firing into a wall earns no verified response. A miss may still be useful. One projectile can generate multiple callbacks. An impact demonstrates contact, never damage or survival here. |
| Did participation lapse and return? | While the opponent exists, time each gap with neither corroboration nor such a response. Separately follow a ≥2 s sight loss after previous sight through a newly dated corroboration, a missing interval or cutoff. Record responses inside it. After a change require a new sight timestamp and time the next linked response independently. | An unobserved opening, an obscured opponent, orders or a quiet opponent can explain silence. A gap from time zero is different from losing sight. Treat contact deletion as an end. |
| What did the move cost the mission? | Log goal, stop, along and across error, physical pose, task, claim, releases, new plan, actual gain and visit. For groups measure leader, member and slot separately, including a sustained return. | A plan can be immediate with little progress. A slot can come to the soldier. A later claim or unfinished window is part of the record. |

Use both a fixed encounter window and smaller intervals around the change. Include combat mode, PATH, MOVE, stance orders, task availability and observed opposing activity with those intervals. Keep shots after a change distinguishable from shots issued earlier which arrive later. Evaluate what the soldier could reasonably have known at the decision. **None of the observer's true coordinates, visibility checks, event links or outcomes are inputs to the decision.**

### Why add an observer?

The [stock intent benchmark](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_intents.sqf) already measures first protection anywhere at 0.6 m. It samples an engagement possibility once a second at two nominal heights. The trial totals for protection, engagement, firing and idleness cannot establish their intersection or sequence. The live benchmark starts with a mutual reveal. I replayed its archived results and used natural acquisition in all new gameplay trials.

The repository analyzer reproduced the archived **A/G** review, including its A/A and reversed ordering, byte for byte in the Markdown report. In `live_choice_100m`, 32 rows per side, protection was 0.7338 → 0.7500 (A/A −0.02813). Hypothetical engagement was 0.5316 → 0.5575 with opposite signs across run orders (A/A −0.04375). The review identifies reused binary bytes but lacks the source identity of one arm in each run. This is useful variation context. **J was a different experiment.**

The [earlier formation traces](#what-j-bought-in-the-earlier-fights) allow intervals, event brackets, proximity, travel and releases. They have no personal clock or event-time geometry. The [path handover study](cover_path_handover.md#priority-for-coordinator-review) also found that reaching a point could buy uneven protection. The new fixture adds a small isolated VR lane, independent pose and knowledge readings, event linkage and a controlled encounter clock. Repeated lanes share a mission. Different rotations use fresh servers.

### Calibration and limits

All new gameplay is `e98f9f6` on Arma 3 **2.22.154089** Linux x64 dedicated, CBA 3.20.0.261124. `cfe2799` changes documentation only relative to that executable. The earlier build and this one both advertise 1.26. Keep their hashes separate. The [replay guide](probes/cover_participation/README.md) gives fixture revisions, assignments, observations and exact cutoffs. No production change or new default. No J port.

- Start in separate groups 3.05 km between lanes. Immobilise both actors and prohibit fire during natural acquisition. The usual wall is introduced at time zero after eight seconds. The cold conditions start with it already present. No mission reveal, commanded gaze or assigned target. Ordinary personal confirmation remains enabled. bCombat runs full detail. The fixed opponent normally stays on hold fire. The measured soldier normally gets YELLOW. Nominal combat posture, no damage, no fleeing and usually disabled AUTOCOMBAT keep a repeatable scene. The later two-sided challenge also restores AUTOCOMBAT on one actor.
- The survey verified that the server returns distinct moving torso landmarks in HitPoints and shoulder points in Memory. In neutral kneeling the sampled torso heights were about 0.41, 0.71 and 0.86 m. Standing, 0.84, 1.14 and 1.30. Keep the legacy ray and 0.6 m screen as sensitivities. Large low and tilted obstacles test specific ambiguities. These arrangements do not estimate map frequency.
- The initial plan looked for a repeatable two-second joint change in ten seconds or repeatable use of a missed opening. Keep the full 22 s, its last ten seconds, missed offers, contrary examples and longer panels. Report assignment counts within independent **mission** repetitions. For duplicated roles average within the mission before comparing. Rotation matching balances locations and execution order. It does not share random seeds. The ranges and sign counts in the archive describe these repetitions only.
- Sample at 10 Hz and at outgoing events. The lighter observer samples at 1 Hz and omits event-time views, repeated pricing and most hooks. Empty event fields there mean unknown. Times integrate each observation up to the next, clipped to the window. Break at gaps over 0.25 s (light 1.25 s). Durations near a transition have roughly one sample of uncertainty per boundary. Use simulation time throughout.

## The same wall

### Begin with the positions occupied

The opponent starts about 75 m north. Local coordinates are east and north relative to the obstacle centre. At a concrete wall (`Land_CncWall4_F`), compare kneeling at (1.65, −1.38) with (2.65, −1.38). Actual resting east coordinates were about 1.61 and 2.61. At a raised `Land_HBarrier_3_F`, tilted 12° and lifted 0.06 m to make a repeatable lip, compare standing at x = −0.40 and +0.80, y = −1.80. PATH remains locked in this calibration. The exposed and BLUE controls share the clock.

| Occupied at start, 12 missions × 22 s | Screen s | Joint s | Outgoing events | Linked impacts | With screen and corroboration at issue |
| --- | ---: | ---: | ---: | ---: | ---: |
| Concrete inner | 22 | 0 | 109 | 0 | 0 |
| Concrete outer | 22 | 21.92 | 466 | 286 | 286 |
| Independent outer duplicate | 22 | 21.92 | 474 | 262 | 259 |
| Outer, BLUE | 22 | 14.67 | 0 | 0 | 0 |
| Raised, higher side | 22 | 0 | 112 | 0 | 0 |
| Raised, lower side | 22 | 14.62 | 466 | 284 | 203 |
| Raised, centre | 22 | 22 | 120 | 0 | 0 |
| Open | 0 | 0 | 457 | 278 | 0 |

Means for time, totals for events. At both walls the better position produced an impact in every mission. Eight independent cold missions kept both splits. Eight lighter missions preserved the concrete result. At the duplicated outer position the within-mission difference in joint time ranged from −0.33 to +0.30 s and impacts from −9 to +5. A setting of BLUE can produce useful observation and correct silence.

**Three failures of simple measures.** Behind the inner concrete wall, a qualifying personal fix still occupied 7.02 s on average, all without corroboration. The raised centre showed both screening and corroboration for the entire window yet no linked impact. In the open the observer confirmed sight for only 15.61 s and missed corroboration at 76 of 278 successful events. Keep the raw fix, joint observation, actual activity and registered response as distinct columns. A strict joint measure alone would discard real activity.

**Can the opponent still respond?** In eight two-sided missions both actors could respond for 14 s, then the opponent went quiet. The concrete outer actor received 16 distinct registrations in 7/8 missions during the exchange, its duplicate nine in 5/8, the open control 22 in 7/8, and inner zero. Opposing events were 209, 165, 135 and 97 respectively. The three-point screen remained almost continuous at the edge. Requiring both shoulders too would erase all of its joint time in the stationary panel. Different amounts of return fire, posture and opponent behaviour prevent any conversion to a survival probability. In the next eight seconds no opponent issued a shot. The outer actors still made six verified responses across the eight trials and their duplicates made 26. The opponent remained present. Silence by itself cannot say whether the encounter is over.

### Approach the same marks

I compared three treatments, starting with a single mission `doMove` from (2.15, −6.38) at the concrete wall and (0.2, −6.80) at the raised object. The second assigned a destination inside one real [Halt](../../addons/main/lib/halt.sqf#L48) call from the same starts. The third omitted the optional early-success test on the first direct hop. Both Halt arms keep admission, actual travel, STOP, the task owner and release. The one-call [nomination](probes/cover_participation/opportunities.sqf) checks a personal fix, perceived anchor, area, occupancy, reservations, standing room and close protection. This bypasses point selection and deliberately accepts some theoretically blind marks. It cannot establish what an unconstrained search would choose.

| Assignment | Missions | Median actual x, y at 12 s | Screen s | Joint s | Impacts with screen / all |
| --- | ---: | --- | ---: | ---: | ---: |
| Move to concrete outer | 8 | 2.71, −2.07 | 1.34 | 0 | 0 / 135 |
| Halt to concrete inner | 12 | 1.75, −2.44 | 22 | 0 | 0 / 0 |
| Halt to concrete outer | 12 | 2.54, −2.44 | 22 | 0 | 2 / 2 |
| Paired ordinary outer stop | 12 | 2.54, −2.44 | 22 | 0 | 1 / 1 |
| Paired outer, early test omitted | 12 | 2.66, −1.28 | 2.09 | 0 | 0 / 238 |
| Move to raised higher side | 8 | 0.54, −3.06 | 22 | 17.57 | 167 / 167 |
| Halt to raised higher side | 12 | −0.27, −2.85 | 22 | 0.29 | 1 / 1 |
| Halt to raised lower side | 12 | 0.68, −2.85 | 22 | 9.80 | 129 / 129 |
| Same lower goal, AUTO | 8 | 0.66, −2.87 | 22 | 0 | 0 / 0 |
| Paired ordinary lower stop | 12 | 0.68, −2.85 | 22 | 10.16 | 140 / 140 |
| Paired lower, early test omitted | 12 | 0.79, −1.70 | 22 | 3.58 | 42 / 42 |

All 22 seconds count. The actor on the apparently successful Move to the higher side was on the **other side of centre** at 12 s. Travel success must be measured at the soldier. The ordinary Halt edge screened everyone but only two actors got one linked impact each, neither with simultaneous corroboration. In the lighter observer it was one actor in eight. Contrast that with the fixed actors.

The [arrival predicate](../../addons/main/lib/task.sqf#L1742) accepts proximity within 1 m or within 2.2 m with close cover on these direct approaches. Braking and animation also matter. On the concrete approach the usual outer hold was a median 1.067 m short along the line. Omitting the test took it 0.105 m past. It kept at least two torso points screened for the full window and delivered 18.48 s of joint time under that looser definition. Every impact then came with fewer than three screened. The same intervention **lost** screened responses on the raised side. At a similar lower landing with AUTO all eight crouched at 12 s. All twelve in the UP treatment stood. A permitted posture and an achieved posture are different measurements.

**Hold the goal fixed and vary the last bearing.** In each of eight missions every lane aimed for (2.65, −1.38) from the same depth, y = −6.38. Report every actor's actual position at 12 s, even if fire had preempted the move. “Joint use” counts soldiers with a linked response during simultaneous three-point screening and corroboration. The last column drops the corroboration requirement to expose the disagreement.

| Start x | Median x, y at 12 s | Reached hold /8 | Joint s | Joint s with ≥2 points | Joint use /8 | Impacts with three points / all |
| ---: | --- | ---: | ---: | ---: | ---: | ---: |
| 1.65 | 2.417, −2.500 | 8 | 0 | 0 | 0 | 1 / 1 |
| 2.15 | 2.537, −2.440 | 8 | 0 | 0 | 0 | 1 / 1 |
| 2.35 | 2.580, −2.427 | 8 | 1.78 | 1.78 | 1 | 16 / 16 |
| 2.55 | 2.623, −2.422 | 8 | 1.70 | 1.76 | 1 | 21 / 21 |
| 2.65 | 2.614, −2.419 | 8 | 0 | 0 | 0 | 10 / 10 |
| 2.75 | 2.665, −2.421 | 8 | 8.48 | 8.50 | 8 | 82 / 82 |
| 2.95 | 2.767, −3.596 | 1 | 0.05 | 20.40 | 0 | 0 / 141 |
| 3.15 | 2.694, −1.853 | 5 | 0 | 11.19 | 0 | 0 / 138 |

The median landings from the 2.15 and 2.75 starts were about 13 cm apart. Both stopped about a metre short. Only the latter reliably combined shelter, observation and response. Of its 82 linked events, 80 were issued under the actual hold. The two outer starts lost seven and three first moves to fire preemption. Bearing changes the view during approach as well as the landing. These measurements give no universal centimetre tolerance.

### Contact, order and formation changes

**One blind stop that became useful.** In `e13bdc29d6c9-1`, soldier 1, the actual STOP began at 1.934 s near (2.537, −2.443). No corroboration or linked event through 22 s. At 22 s the contact jumped to (−18, 70), still obscured. At 29 s it moved to (+8, 70). The next new corroboration was 0.10 s later and the first linked shot 1.337 s later. No new cover walk. The new line also lost the three-point screen. The opponent disappeared at 38 s, the hold released at 38.129 and a 43 s replacement order led to a visit 8.302 s later.

- All 12 outer actors had corroboration immediately before the wall appeared. All lost it at placement, regained it on the second change and had a linked response. Median delay to the successful event was 1.32 s. Of 113 linked events then, 87 kept at least two torso points screened, zero kept three. Fast re-engagement can coincide with losing shelter. The jumps are deliberate scene changes. They do not simulate gradual tracking.
- For the 72 Halt assignments in these 12 missions, all released after deletion for “threat lost”, median 1.50 s, range 0.10–1.60. All showed a matching new plan, ≥3 m gain and a visit within 1.5 m of the new goal. With the Move at 34 s during live contact, all 48 assignments in eight missions instead held a claim at issue and released for “new order”. All progressed and visited. The outer actors took a median 7.25 s to gain 3 m versus 3.70 s with the later order. The unobstructed actors also took longer under contact. Only 6/12 of the later-order open controls visited by cutoff despite 12/12 plans and gains. End windows differ. Do not infer lost orders from non-visits.
- Check a changed view on the **same** contact too. A second obstacle at the far end closed sight at 22 s and reopened at 29. Even the open control with initiative on kept 6.04 s of fresh fixes over that seven-second closure, with zero corroboration and one linked outgoing event across eight missions. A distant obstruction receives no credit as the soldier's wall. The [vertical test](#vertical-initiative) separates a real rise from the assigned height.

**A real follower.** Eight independent missions per timing, four detours and two controls per mission. One local leader per follower. Leader PATH opens with a group MOVE waypoint to the south. The two controls keep PATH off until then, one behind concrete without the detour and one without an obstacle. The leader does not fire. Follow until 66 s. A return requires the same formation leader, a FORMATION PLANNED destination and ≤3 m actual slot error for ≥3 s. Progress is separately ≥3 m net toward the mission waypoint at any poll.

| Waypoint | Detours released | Median first formation plan | Median progress | Sustained slot, detours | No detour | Open |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| After deletion, order 26 s | 32/32 before order | Already present at first poll | 11.64 s | 24/32 | 6/8 | 4/8 |
| Still present, order 18 s | 32/32 for squad moving | 0.30 s | 11.92 s | 16/32 | 4/8 | 7/8 |

All detour actors and controls gained 3 m. Median member gains by cutoff were 34.73 and 34.03 m after detours. Final slot errors were 1.26 and 3.49 m. The 32 releases on the live order took a median 0.13 s, with six later than one second and the latest after 4.10 s. No detour claim remained at cutoff. The earlier order leaves more time but initially competes with a live encounter. A prompt release and plan did not guarantee a tight return. This small departure test does not assess the separate return-integrity investigation.

## Which alternatives survive?

[Outdoor evaluation](../../addons/main/lib/cover.sqf#L501) generates points, filters and keeps one by the cheap price. [Collection](../../addons/main/lib/cover.sqf#L844) and [evaluation](../../addons/main/lib/cover.sqf#L987) then price travel and engagement with budgets and bounds. The [incoming choice](../../addons/main/lib/utility.sqf#L414) can also choose Press, continuing without a new cover move. Halt makes a destination search with no equivalent alternative for continuing here after its nearby-cover veto. The [older exhaustive result](reachable_cover.md#what-the-shortlist-hides) was stationary Evade. It found two changes in 64 when retaining other original points. It could say little about a later engagement reward.

**At the concrete end, the useful mark never appeared.** In all 52 full-trace searches of this control, the priced points were near x = 1.18 and −0.82, y = −1.36. A point out at x = 3.53 failed the area test. The generator keeps 1.5 m in from long ends. Neither the fixed outer mark nor its narrow neighbourhood was available. Increasing a later quota cannot recover it. Even at the assigned outer mark the nominal engagement test returned no stance. Actual eye and body offsets matter.

**On one raised object, a different failure.** The [research overlay](probes/cover_participation/shortlist.py) records the generated points inside a checked copy. It preserves existing guards, order, fallback and positive floor. Restore only discarded positive points on this obstacle. Compare the retained and widened pools with stock limits, with all terms evaluated, then with only one of route or engagement added to the cheap score. Use fresh copies within the same frame, alternate evaluation order, and require agreement with the assigned decision and the actual request. Only the two normally budgeted arms run. This is a diagnosis of existing points. J creates additional alternatives and is a separate experiment.

Trigger Hold with the real Halt call. For Fight and Evade pass nominal 6 m and 1 m inputs through the [reaction adapter](../../addons/main/lib/suppression.sqf#L117) on a real personal fix. These are scripted decision inputs. No near pass occurred at dispatch, no smoke evidence was supplied and no extra knowledge was granted. In all 468 full records the chosen action was movement, the logged request agreed and the ordinary executor ran. Fight arrival can release immediately. The concrete control used Hold. The other 416 searches were assigned to one of the two arms on the raised or low obstacles.

| Same-frame searches, 52 missions × 9 | Searches | Change on fully pricing retained | Change on restoring siblings | Change with route only | Change with engagement only |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hold, including concrete control | 260 | 0 | 168 | 0 | 168 |
| Fight | 176 | 0 | 136 | 0 | 136 |
| Evade | 32 | 0 | 0 | 0 | 0 |

Once the other points were restored, the same winners emerged with normal budgets, full evaluation or only engagement added to the initial price. Extra points increased route evaluations from 468 to 1,168 and engagement evaluations from 436 to 1,136 in these diagnostic comparisons. These counts cannot establish a frame budget. Deliberately choosing near-ties prevents estimating prevalence.

For example, `6e8630833630-1` at the steeper bearing left the negative-x candidate on 44.58 for Hold, including 3.07 route credit. A positive-x point on 29.75 got no route credit but 15 for engagement and narrowly won at 44.75. In Fight the first also earned the 8-point approach bonus, keeping the sibling out. In `446ab1eb056d-1`, on the sloped object at the central bearing, an initial 40.11 became 43.09 after the route term. Another point about 1.17 m away, discarded at 29.99, became **48.05** with 3.06 route and 15 engagement. The price explains why the lost point was interesting. The following approaches establish what it delivered.

### Send real soldiers

Each row uses 12 missions per contrast over 22 s. The first two have two assignments per arm per mission. Counts below are **actors with at least one linked response**, first anywhere and then with three torso points screened at issue. Times are means. Each arrow goes from one representative to restored siblings.

| Scene and intent | Any | With screen | Screen s | Joint s |
| --- | ---: | ---: | ---: | ---: |
| Sloped UP, Hold, 24 per arm | 0 → 24 | 0 → 16 | 22 → 15.85 | 10.45 → 6.32 |
| Sloped UP, Fight, 24 | 1 → 24 | 1 → 21 | 22 → 19.69 | 10.79 → 8.14 |
| Sloped AUTO, Hold, 12 | 0 → 7 | 0 → 7 | 22 → 22 | 0 → 3.78 |
| Sloped AUTO, Fight, 12 | 2 → 9 | 0 → 9 | 20.77 → 21.56 | 0.14 → 5.47 |
| Level raised, Hold, 12 | 12 → 12 | 12 → 6 | 21.07 → 4.21 | 9.41 → 1.49 |
| Level raised, Fight, 12 | 12 → 12 | 12 → 1 | 21.06 → 1.36 | 10.32 → 0.90 |
| Level low, Hold, 12 | 12 → 12 | 0 → 0 | 0 → 0 | 0 → 0 |
| Level low, Fight, 12 | 12 → 12 | 0 → 0 | 0 → 0 | 0 → 0 |

- On the slope, under UP, mean screened impacts improved in 10/12 Hold and 11/12 Fight missions, tying in the rest. Despite that, joint time often **fell**. Under AUTO all 35 and 54 linked events at the wider Hold and Fight points respectively had screening and corroboration. Neither of the two stock Fight responders registered a screened impact. With fixed MIDDLE no winner changed, yet one wider-assignment Fight soldier got five linked events. The higher blind control had no Hold successes. Even with unchanged Evade winners the high control gave one versus four successful actors in eight. Assignment alone cannot attribute a single outcome.
- On the level raised barrier with opponent offset 24 m east, the original “blind” representatives still worked. Widening increased mean impacts from 9.00 to 15.08 under Hold and 7.92 to 16.75 under Fight. Three-point **screened** impacts fell from 8.92 to 2.50 and 7.75 to 0.08. When two blocked torso points sufficed, both arms kept about 21 s and joint time favoured the wider points. At 30 m east the approach term kept Fight on its original point. On the level low fence at 30 m east even two-point screening fell from 20.02 to 4.88 s for Hold. Fight retained about 19.6 s either way. The geometry definition can reverse a recommendation.
- Fire preempted **44** first moves across the two level-object panels including the steeper bearings. Eight of twelve widened Hold trips on the level raised barrier at 24 m were among them. Keep these in the comparison. A response en route and use of the assigned endpoint are different claims. No sampled STOP with a movement claim admitted a walking shift.

### Vertical initiative

**A rise that worked.** In `02b6480da78c-1` soldier 2 held the wider point at 2.032 s around (0.90, −2.85). Initiative chose fire at 11.876. Peek state began at 12.009, standing at 12.608, and the first corroborated screened sight at 13.213. From 15.644 through 20.045 seven issued events linked to impacts, all screened and corroborated under the owned STOP. Peek state ended at 20.81. The soldier was crouched again at cutoff. Its original-list counterpart had no joint time or impact. Five other wider Hold assignments got no impact. The rise demonstrates a real sequence, without establishing that a point always affords it.

On a horizontal barrier lowered 0.20 m, compare eight missions with [initiative](../../addons/main/lib/initiative.sqf#L130) enabled to eight with it disabled. This toggles the feature as a whole. The AUTO holder stood with the peek state in 8/8 versus 0/8, averaging 6.30 versus zero seconds in that combination. Four versus zero actors achieved an impact in the first 22 s. All 19 linked events retained two points and none retained three. Three-point screen fell from 22 to 15.54 s. Fixed MIDDLE could show a peek marker yet never stand or get an impact. Fixed UP used the opening in 8/8, with little three-point protection.

When the shutter reopened, **none** of the eight AUTO holders on that barrier renewed corroborated sight or registered an impact in the next nine seconds. At the shorter obstacle five of eight AUTO actors renewed and four registered an impact. Even the open control renewed by the strict test in only one case while six reached the opponent. Time the commanded state, actual vertical change, new information, useful response and return separately. Preserve the existing vertical path through the [fire task](../../addons/main/lib/task.sqf#L1255), subject to [stance permission](../../addons/main/lib/cover.sqf#L1115).

## What the ordinary Halt move bought

These runs use the [normal maintenance sweep](../../addons/main/lib/maintenance.sqf#L179). No nominated point, direct trigger or seeded halt epoch. Compare Halt enabled and disabled in separate missions with the same site rotation. Change only that setting. All other reactions, including initiative and responses to incoming events, remain available. Consequently the disabled arm is free to leave. The fixed control has PATH disabled.

[Halt](../../addons/main/lib/halt.sqf#L48) needs a settled squad, free task and movement, quiet pressure, fresh perceived threat and a permitted, leashed destination. The initial [close-cover probe](../../addons/main/lib/cover.sqf#L104) normally requires an object within 3 m, with special treatment for terrain and interiors. Once outside that definition, **continuing at a useful screened position has no price against the surviving destination**. A permitted search also spends its retry. This extends the [earlier completed-Move finding](maintenance_decisions.md#a-second-move-with-no-new-protection) to a soldier who is actually participating.

### Already active, already screened, or exposed?

Eight missions per setting, wall present from spawn. Scheduled 62 s encounter, opponent present but prohibited from returning fire, deletion, then a Move at 68 s. Means below include every assignment through actual deletion (62.000–62.031 s). The mirrored exposed roles contribute equally within each mission.

| Start | Halt | First moves by Halt | Screen s | Both shoulders too s | Joint s | Still exposed s | Screened impacts per soldier |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Concrete (2.83, −6.35), MIDDLE | On | 8/8 | 62 | 52.14 | 5.65 | 0 | 6.63 |
| Same | Off | 0/8 | 62 | 0 | 59.16 | 0 | 54.50 |
| Same, PATH disabled | On | 0/8 | 62 | 0 | 47.19 | 0 | 48.75 |
| Same, PATH disabled | Off | 0/8 | 62 | 0 | 58.11 | 0 | 53.50 |
| Exposed beside stone, BLUE | On | 16/16 | 58.07 | 58.07 | 0 | 3.34 | 0 |
| Same | Off | 0/16 | 0 | 0 | 0 | 62 | 0 |

Each enabled actor at the active edge had already made **3–10** verified responses before the Halt request. All eight held and all eight released for threat loss. The longest gap with neither corroborated sight nor a linked response averaged 52.52 s enabled versus 2.86 s disabled. Across rotations the joint difference ranged from −59.09 to −46.71 s, screened impacts from −59 to −37. Before requiring a clear VIEW ray, the screen and a fresh accurate fix coincided for 7.31 s enabled and 59.19 s disabled.

All eight enabled actors lost corroboration for at least two seconds after actual sight, with no renewal before deletion. None in the disabled arm lost it for that long **after acquisition**. Just before the clock started only 2/8 enabled and 4/8 disabled already had corroboration. The fixed controls also show meaningful same-build variation even without a move.

All active-edge actors visited the next order within 20 s, median 11.95 versus 6.90 s, from different starting distances. The exposed actors gained a sustained screen at 3.80–4.21 s with Halt, never without. Their silence was required.

**Two missions at the same site.** In `184acada3763-2`, actor 2 had three confirmed impacts by the request at 2.765 s. The soldier left (2.79, −6.36) and held near (1.58, −2.58) at 4.766. The last 59.09 s of contact had no corroboration or verified response. The hold ended at 63.93, after removal. The next plan appeared in 0.10 s. In `64f8f6ecfd5b-2` actor 2 stayed for all 62 s with 62 linked impacts, then also followed the order. The release worked in the first mission. The earlier decision **to go** cost most of the encounter.

**Other starting conditions**

- Behind stone in BLUE at x = ±1.8, y = −6.35 or −8 the existing wall gave no initial view and no Halt moves. With acquisition before introduction of the wall, all 16 nearer actors made a Halt move through continuous screening, none of the 16 farther did. The active edge showed 2.99 versus 21.92 joint seconds in that 22 s opening, 4 versus 21 screened impacts per actor. In seconds 12–22 the joint means were zero versus ten. When the contact moved, all eight who stayed lost corroboration and renewed it about seven seconds later on the second change. None of the eight who moved deeper did. Staying could then expose the edge. In that panel only five of eight disabled edge actors subsequently visited the new goal by cutoff.
- Behind the sloped lip over 62 s, enabling Halt gave **more** screen (62 versus 49.46 s) but fewer screened impacts (24.75 versus 38.38). One disabled actor missed the later visit. A blanket preference for remaining still could leave an actor exposed.

### Let the opponent respond

Twelve independent missions each way, blocked return fire until 12 s, permitted from 12–34 s, blocked again until deletion at 44 s. Keep misses and opponents who never fired. The table covers the middle 22 s. All arrows go from **Halt disabled to enabled**. Times are means. Events are totals over the twelve missions.

| Start | Joint s | Both shoulders too s | Screened outgoing impacts | Opposing events | Received impacts |
| --- | ---: | ---: | ---: | ---: | ---: |
| Active edge, MIDDLE | 8.46 → 1.20 | 13.18 → 20.69 | 100 → 13 | 132 → 22 | 2 → 0 |
| Same, AUTO | 0.12 → 0 | 5.10 → 21.94 | 7 → 0 | 134 → 0 | 8 → 0 |
| AUTO with AUTOCOMBAT restored | 0.25 → 0 | 7.73 → 18.33 | 15 → 0 | 174 → 1 | 13 → 0 |
| Same edge, MIDDLE, PATH disabled | 17.52 → 18.07 | 0 → 0 | 151 → 159 | 284 → 339 | 15 → 25 |
| Exposed by stone, BLUE | 0 → 0 | 9.60 → 21.99 | 0 → 0 | 97 → 0 | 19 → 0 |
| No obstacle | 0 → 0 | 0 → 0 | 0 → 0 | 374 → 386 | 50 → 55 |

At the active edge, 12/12 versus 3/12 soldiers had linked impacts during the exchange. With Halt disabled all twelve eventually requested **reactive** cover. With it enabled the first request was Halt in ten and reactive in two. Eight had already requested movement before the opposing side could fire. At nine Halt searches a request was logged at the same simulation time. At each the wall intercepted the close-cover test about 5.85 m away, beyond the usual range. The existing full-distance engagement estimate at the current base position found **no stance**. Yet each soldier had corroborated sight, three-point screening and at least two verified screened events in the preceding three seconds. The tenth request followed the check 0.033 s later. Retain it separately. Merely giving the present position the destination's nominal stance test would miss the active case.

The mirrored left start had no joint time or linked response in either arm. Side and actual registration matter. At the PATH-locked controls **37 of 40** received impacts still had three-point screening in the impact callback. None had both shoulders screened too. This is strong reason to keep opposing activity, body coverage and actual registrations together. Opponents often went silent or never engaged after the move. The difference in incoming counts cannot identify protection per equally aimed event. The two-received versus zero contrast at the active edge is particularly small against control variation. AUTO and exposed actors show how much a defensive move might buy.

The lull did not automatically restore the earlier opening. The active-edge actors averaged 0.05 and zero joint seconds over the next ten seconds, despite no new opposing shots. The opponent was still there. One run with Halt disabled, `0de3e06c62d7-2`, had a registered incoming hit, a reactive request at 17.626 s and release at 19.456 s. The soldier can stay behind the obstruction even after the claim ends. The [viewer](probes/cover_participation/README.md#read-the-archive) plots the same rotation with and without Halt.

## Is a native lateral adjustment viable?

**Yes, as a candidate for a small move inside an owned hold.** The tested pair of actions restored the neutral animation with a change of position. The evidence covers scripted AdjustL/R and named movement states. The original comparison used ordinary unit stances. The [subsequent AI tests](#which-player-controls-can-ai-actually-use) separate Q/E input names from the vertical action states. In the neutral panel there were no opponents. Read every simulation frame, named animation, stance, eye, foot points, body position, command and destination. The server config supplied the standing and kneeling states. The matched `supportInfo` search found `getLeaning` and unit-position commands, no lean setter among those names. `getLeaning` stayed zero even while the adjusted animation was present. This does not rule out every possible engine mechanism.

### The animation moves the soldier

Eight missions with a stationary actor of each type plus neutral and vertical controls. Medians in metres, east positive for the north-facing actors. The first three columns compare a settled interval with neutral. “Base” is horizontal displacement of `getPosASL`. The last column comes from four separate no-order missions.

| Requested | Eye east relative to foot midpoint | World eye east | Foot midpoint east | Peak base on entry | Base after reverse | Base after three cycles |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Stand left | −0.428 | −0.671 | −0.244 | 0.488 | 0.398 | 1.195 |
| Stand right | +0.280 | +0.616 | +0.336 | 0.557 | 0.455 | 1.365 |
| Kneel left | −0.287 | −0.503 | −0.216 | 0.273 | 0.223 | 0.668 |
| Kneel right | +0.418 | +0.418 | 0.000 | 0.216 | 0.177 | 0.530 |

- `playActionNow` reached the named adjustment in 32/32, median about 0.6 s. The opposite action restored the named neutral in 32/32. In separate missions `Stop` restored 0/16, consistent with the adjusted action table. Explicit `playMoveNow` selection and return reached neutral in 16/16 with similar translation. Neutral actors stayed put. A vertical `setUnitPos` control raised the eye about 0.48 m and left about 0.004 m after return, 0.013 m after three cycles.
- The displacement survived disabled PATH and an external `doStop`, 16 lateral assignments each. The test mission itself issued those animations. This demonstrates that the locks did not prevent displacement. It supplies **no permission** to move a mission-owned soldier.
- A Move during a second adjusted pose produced actual travel and a 12 m goal visit within 1.5 m for all 32, all showing adjusted locomotion and still adjusted at cutoff. Median time to gain just 0.4 m north was 7.06/9.72 s standing left/right and 6.85/7.10 s kneeling, against 0.65/0.83 s for standing/kneeling controls. With the reverse completed before the Move (another eight missions), the four adjusted medians were 0.60–0.93 s and all visited. A later order cannot count on that advance warning.

### What could the AI actually use?

A fixed 12 s mission pulse and, where still compatible, a single opposite pulse at 18 s. No forced gaze, walking assignment, loop or state repair. Require a neutral kneeling animation, physical stop and no current task. Require actual bCombat movement ownership and STOP in the held cases. Keep skipped pulses. A neutral same-point control receives none.

In 12 full missions, the marginal right hold gained 3.59 s of joint observation out of six, the left 4.44 s. Nine and ten respectively achieved a newly dated corroboration and >2 s joint time. The same-right neutral and deeper adjusted controls got zero. Farther out, the adjustment gave 4.75 s of sight but only 0.31 s of screening and no overlap. **No outgoing events at all from the four adjusted held roles during those six seconds.** The marginal cases returned to a mostly blind position, still displaced about 0.18–0.22 m. At the outer mark 87 impacts came in the eight seconds after the return command, all with just two torso points screened. This was no restoration of the original shelter.

On the free actors, 11/12 entry pulses and only 2/12 returns were issued. At the return check nine were busy and one moving. The free neutral comparison had nine impacts during the six seconds versus one in the assigned arm. The animation moved the soldier under a PATH lock or mission STOP with `can_reposition` false on all 24 checks. Neither produced corroboration. On the holders `can_reposition` could be true while the independent ownership gate blocked a walk. With a new order at 13.5 s instead of a reverse, all 32 adjusted holders released for “new order” and visited. Median 3 m progress took 9.59 s for the marginal right actor versus 3.77 s for the neutral same-point hold. Ownership released promptly. The animation still mattered.

That six-second observation justified treating this action as movement. The decision to stop at `b5843d9` was too broad. The short test missed two possibilities. A longer adjustment could be useful in its own right, and a return could **leave the soldier in a better place**.

### Does displacement actually matter?

**Judge the resulting position, including the time it takes to get there.** Small displacement was useful, immaterial or harmful depending on the initial stop. An unchanged claim and even a restored neutral animation failed to distinguish those outcomes. These are new observations on `e98f9f6`. See the [follow-up replay](probes/cover_participation/README.md#follow-up-on-displacement) and its `positions.html`.

**Comparison.** Approach the same concrete wall from (2.15, −6.38) after an eight-second opportunity for unassisted sight. Nominate three legal right-hand marks at x = 2.30, 2.57 and 2.65, y = −1.38. Retain ordinary admission, movement, short stops, initiative and release. At 12 s compare staying, one `playActionNow` AdjustR with AdjustL due at 16 s, and up to three such cycles ten seconds apart. Each [fixed mission prompt](probes/cover_participation/offset.sqf) checks for a real stationary bCombat Halt with owned STOP, completed waypoint, movement permission, no other task and a compatible animation. Skip any unavailable action, including a return. No walks, forced restores, retries or use of the observer's findings to choose a side. The experiment measures what happens when the mission supplies the direction. Whether an AI can identify that opportunity from perceived information remains open.

For each row below there were 12 separate missions, one soldier per arm in each. The interval is 12–48 s. “Screen” and “joint” use the three torso points. “Two” accepts at least two. “Open” counts only stationary time with zero torso points blocked. Responses count soldiers with at least one linked outgoing event, first with all three points screened, then with at least two. “In” counts all distinct incoming registrations across those soldiers. The quiet opponent was on BLUE. At this mark there were no opposing primary events in the quiet trials, though the viewer includes 14 other opposing events. In the second set the opponent had permission to respond from 10 to 43 s.

| Middle mark | Screen s | Two s | Joint s | Open s | Responders from shelter, 3 / ≥2 | In |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Quiet, stay | 36.00 | 36.00 | 0 | 0 | 0 / 0 | 0 |
| Quiet, once | 26.70 | 29.75 | **25.56** | 0 | **10 / 11** | 0 |
| Quiet, up to three | 6.23 | 8.65 | 5.78 | 20.81 | 7 / 7 | 0 |
| Opposed, stay | 36.00 | 36.00 | 0 | 0 | 0 / 0 | 0 |
| Opposed, once | 16.16 | 24.93 | 12.54 | 0 | 6 / 9 | 43 |
| Opposed, up to three | 12.87 | 15.70 | 2.16 | 4.11 | 3 / 5 | 69 |

**A return can improve a stop.** At the quiet middle mark, all three groups spent the full 36 s on an owned STOP. Staying yielded no responses. One adjustment gave 368 linked events, 321 from three-point screening, 315 also with corroborated sight. All 321 came after the return, from the ten soldiers who stopped near (2.474, −2.435), then returned to neutral near (2.638, −2.50). A soldier starting farther forward at (2.527, −1.849) returned to x = 2.692 and had 22 links with only two points screened. One busy soldier missed the reverse and had 25 with fewer than two. Of the ten pairs with the same starting animation and stops within 0.10 m of the stay control, nine had a three-point response. The mean longest gap without sight or response fell from 36 to 2.48 s. The outer mark produced 12/12 responders with the same assignment, zero with all three points screened and six with at least two.

**The cost of getting there.** At the middle mark, even two points were screened for just 0.47 s of the initial four seconds on average. Time with three torso points plus both shoulders screened fell from 33.43 s staying to 0.18 s with one attempt.

**When another adjustment hurt.** In `16019828e968-10` all three started near x = 2.474. The soldier who stopped after one return made 31 linked responses, all screened. The other adjusted soldier regained neutral at 16.527 s, 0.176 m from the starting stop, then made five screened responses at 17.226–20.397 s. At 26.502 s the soldier was back in the neutral pose, now 0.352 m away at x = 2.801. From the second return command until the next adjustment at 32 s all three torso points were open. Eight more responses occurred in that interval. The third return at 36.525 s put the soldier 0.529 m away. The final ten seconds were spent motionless in the open. The claim never changed.

Only five of twelve repeated assignments completed all three cycles. Of 36 offers, 28 entries and 25 reverses ran. **Across all twelve**, during the last ten seconds none retained even two points of screening, though all still responded. They averaged 9.18 s stationary with zero points screened. With one attempt, the corresponding means were 9.18 s with at least two points screened and zero stationary with all open. Median final displacement was only 0.39 versus 0.18 m. The loss is visible both within an individual and when retaining interrupted sequences.

**When staying adjusted worked.** A second set issued a new Move at 32 s while the contact remained until 36 s. In `81c2df1f6f91-1` the inner soldier entered the adjusted pose at 12.710 s and stayed in it. The first of 15 linked responses before the order came at 20.080 s, over eight seconds after the command. Across eight inner soldiers all 114 links occurred while adjusted with all three points screened and corroborated sight. The first links were at 20.08–22.59 s, outside the original six-second test. Inner controls and those given a four-second return had none. At the middle and outer marks the same sustained adjustment produced 86 and 101 links, **none** with even two points screened. In an independent 24-second adjustment (`offsetLong`), all eight inner actors responded while adjusted, 113 of 122 links from three-point screening. Two cycles there also produced 74 screened links after returning, but only one with simultaneous corroboration. Do not infer fresh sight from an impact.

**Opposition and interruption.** At the middle mark the opponent produced 0, 459 and 400 primary events in the stay, once and repeated arms. Of the 43 and 69 incoming registrations, 5 and 8 occurred despite three-point screening at impact. Nine of twelve single reverses ran. In `a3853b7010d0-1` a fire task blocked the reverse, the soldier remained adjusted, and 16 outgoing links coincided with fewer than two points screened. There were ten incoming registrations, one before the return was due. For repeated assignments, only 20/36 entries ran, 18 were seen in the requested animation and eight reverses ran. Misses included loss of Halt. No repair competed with a task. These are different exchanges, with damage disabled. The numbers cannot establish survival or the value of exposure.

### Would a shorter adjustment help?

Eight new missions per condition compared a return offered one second after entry with the four-second return and staying. These are scheduled commands. The animation takes time. At the middle mark every stay control kept the screen and had zero linked responses.

| Middle mark, 12–48 s | Reverses completed | Two s | Joint s | Any response | From 3 / ≥2 points | Incoming | Longest gap, mean s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Quiet, 1 s | 8/8 | 35.10 | 17.24 | 8/8 | 4 / 8 | 0 | 7.71 |
| Quiet, 4 s | 6/8 | 24.93 | 19.55 | 8/8 | 5 / 6 | 0 | 3.36 |
| Opposed, 1 s | 8/8 | 35.09 | 13.93 | 7/8 | 4 / 7 | 18 | 10.71 |
| Opposed, 4 s | 4/8 | 17.62 | 9.30 | 8/8 | 3 / 4 | 27 | 3.94 |

The earlier return encountered fewer task conflicts and preserved more two-point screening. The longest gap without sight or response was longer on average. Across the three marks, 23/24 opposed short returns completed versus 12/24 longer ones. At the inner mark the short action earned no responses. At the outer mark neither timing gave a three-point response under opposition, although a stay control did once. The three marks within each mission share a process.

**Match actual stops.** In the quiet timing set the two adjusted soldiers started within 0.10 m of one another in only three missions. In the other five one was about 0.59 m farther forward. The one-second arm had four of those forward stops and the four-second arm had one. In the opposed set six pairs started within 0.10 m. In `c6dfc40e363f-2` both began near (2.474, −2.434). The short arm returned, gained 28.61 joint seconds and had 14 screened links and three incoming. The longer arm missed its reverse and had zero joint seconds and five incoming. In rotation 3 both returned, with 31.02 versus 31.61 joint seconds and nine versus 19 screened links. Timing alone cannot select the right action.

**Transfer and permission.**

- With AUTO at the nominated middle mark one cycle gave five of eight soldiers a three-point response. Repetition gave eight of eight at some time, but only 9.00 s of at least two-point screening versus 24.92 s with one. At the standing mark one cycle gave eight of eight a two-point response and none a three-point response. At both left marks a single adjustment gave zero responders. A useful right-hand example cannot establish symmetry.
- With the **ordinary search** (`offsetStock`), the concrete wall stops were at x = 1.28–1.40. All eight one-cycle and all eight three-cycle actors completed the assignments. None gained joint time or a linked response. The AUTO sloped barrier also yielded none. Standing on the slope, seven of eight unadjusted soldiers already had screened responses. Only two single entries ran and all eight assigned soldiers responded. The other six are evidence against attributing that outcome to the animation.
- In the live-order set all 72 released for “new order” and visited within 1.5 m. Across the three marks, median times to gain 3 m were 7.00, 4.30 and 4.09 s for stay, return offered and left adjusted. The delay seen when interrupted only 1.5 s after entry did not generalise to this later order. **All 24 soldiers given no return used an adjusted gait and were still adjusted at cutoff.** Both soldiers whose return was blocked did too. Across all follow-up panels every soldier visited, including all 142 adjusted just before the order. None retained a claim at cutoff. Whether the continuing gait looks wrong requires playtest. An owned hold allows the question to be considered. It cannot override a subsequent order or grant authority over a mission stop.

### A small walk is a different choice

At (1.65, −1.38), compare a single mission Move to marks 0.5, 1 and 1.5 m east, 12 repetitions, initiative disabled. By 2.5 s the median maximum horizontal displacements were **0, 0.43 and 0.82 m**. Median residual distances were 0.54, 0.78 and 0.93 m. The soldiers had settled slightly off the nominal start and did not walk straight east. Over 32 s zero, zero and one reached the opponent. With initiative enabled later independent walks can intervene. The metre instruction does not reliably deliver the occupied metre comparison.

A better result came from the [existing initiative walk](../../addons/main/lib/initiative.sqf#L222). A separate free start at (1.75, −2.44) approximates the normal inner landing. All 12 soldiers made one real search and launched a 1.5 m shift. Ten achieved linked responses, all 99 with a three-point screen and corroboration. Mean joint time was 12.08 of 32 s, three-point screen 27.89 s. With initiative off, all 12 stayed screened for 32 s. None registered an impact despite 115 outgoing events. At the closer inner start above, enabling initiative gave only 5/12 responders with MIDDLE and 8/12 with AUTO. The existing walk can recover participation. It can also walk into exposure or miss.

In `1a31bee3e65e-1` soldier 2 began near (1.71, −2.45). At 15.066 the real search returned (3.21, −2.42). The actor moved at 15.932–16.901, had corroborated sight from screening by 17.605, registered three successful events and finished at (2.65, −2.02). It stopped short to good effect. The [task](../../addons/main/lib/task.sqf#L2376) can end the walk on sight, proximity, readiness, loss of permission or timeout.

The genuinely held soldiers in these missions averaged 29.97 s stopped with a claim and no other task. There were 24 initiative attempt writes, all with no action. No admitted walks, no corroboration, no impacts. The [movement guard](../../addons/main/lib/initiative.sqf#L97) and [owner](../../addons/main/lib/owner.sqf#L156) keep an existing move claim exclusive. A fire task or an already busy task also changes what is available. The free soldiers began near the usual landing but arrived with a different history. **This shows a real alternative and a real exclusion. It does not establish that cancelling the claim would have improved the holder.** A later experiment could compare continuing a hold with one permitted relocation through the same owner. Never dispatch the free walking task over an existing claim.

## Playing around cover once a soldier is holding

**A higher kneel worked only in some circumstances.** The [subsequent task experiment](#can-the-existing-task-use-the-high-kneel) changes the recommendation from the scheduled trials below. See the [replay guide](probes/cover_participation/README.md#posture-and-recognition-during-a-hold) and its five illustrated comparisons in `holds.html`. The ordinary standing peek already works in places. The intermediate height sometimes kept more shelter, and the soldier could use it for real responses. A short right adjustment can rescue a near miss at the end of a wall. It cannot reliably rescue a position well inside the wall. Both behaviours need a way to finish or yield. These are decisions about an existing bCombat hold. Preserve an already productive position before asking how to recover from a poor stop.

### Which player controls can AI actually use?

The [input bindings](https://community.bistudio.com/wiki/inputAction/actions) distinguish Q/E and their toggles from Ctrl+W/S. [Input state](https://wiki.arma3.io/commands/inputAction.html) and [lean factor](https://wiki.arma3.io/commands/getLeaning.html) can be read. An animation request uses a different interface. The following results concern local server AI, with **no simulated keyboard, player avatar or client control**.

**Q/E.** The stock tables for standing and kneeling include numeric lean rotation and shift fields. There was no corresponding on-foot action mapping for `LeanLeft`, `LeanRight` or their two toggle names. The matching command search in the server's 3,084 entries found no per-unit setter. In four independent missions, passing those names to `playActionNow` produced **zero lean, zero peak horizontal change of eye relative to feet and zero change in settled eye height** during the offer for all 32 assignments. The lateral and full-height controls moved. There was no positive control for procedural lean itself. A named lateral adjustment still read zero lean. This test can reject that route to commanding Q/E. It cannot validate a player's lean on a dedicated server or exclude every possible engine mechanism. Keep Q/E out of the executable choices unless someone can demonstrate a controllable AI route with a positive lean read.

**Ctrl+W/S.** The stock `AdjustF` and `AdjustB` actions enter the up and down variants of the standing and kneeling states. In eight fresh missions all 32 reached the requested pose and recovered neutral after the opposite action. Direct named states via `playMoveNow` also worked in 16/16. No need to force an animation. Medians from [per-frame traces](probes/cover_participation/pose.sqf) follow. Movement time is from the order to 3 m progress. The interrupted order came 1.1 s after a second request. The last column uses separate missions after a completed return.

| Start and requested change | Eye height change | Horizontal base change after one return | After three returns | Interrupted | Already returned |
| --- | ---: | ---: | ---: | ---: | ---: |
| Kneel up | +21.0 cm | 1.4 cm | 4.1 cm | 9.26 s | 1.67 s |
| Kneel down | −29.4 cm | 4.6 cm | 13.9 cm | 2.62 s | 1.67 s |
| Stand up | +11.2 cm | 5.1 cm | 15.4 cm | 9.89 s | 1.33 s |
| Stand down | −18.3 cm | 4.0 cm | 11.9 cm | 9.93 s | 1.35 s |

The ordinary rise from kneeling raised the eye 48.1 cm. Neutral kneeling and standing controls made 3 m in 1.73 and 1.30 s. All 32 interrupted fine assignments reached the destination and were still adjusted at cutoff. The commands also reached their requested states under disabled PATH and mission STOP, 16 each. This is evidence that the **mission** can animate a restricted actor. A mod must still respect movement, animation and stance permissions. Four further no-order missions supplied the repeated drift column.

### A useful height is specific to the obstruction

Eight separate approaches per condition at x = 0 on the same level barrier (`Land_HBarrier_3_F`). Centimetres denote vertical object offset from default placement. Within each group the three assigned actors share one mission clock. The mission nominated a destination, required ordinary admission and a real stationary Halt claim, then offered one change at 8 s and one return at 22 s. No assignment overrode an active task. The table uses the common 14 s **before** that return. A response must link to the opposing actor. The three-point and two-point columns count soldiers, with at least the indicated screening at the outgoing event. Joint time uses all three plus contemporaneous corroborated personal sight. Incoming counts distinct registrations across all eight. Damage was disabled.

| Obstacle and start | Assigned option | Joint s | Any response | Three | Two | Incoming |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| −23 cm, kneel | Stay | 0 | 0 | 0 | 0 | 0 |
| Same | Fine up | 6.04 | 7 | 7 | 7 | 0 |
| Same | Stand | 0 | 7 | 0 | 7 | 0 |
| Same, opposition | Stay | 0 | 0 | 0 | 0 | 0 |
| Same, opposition | Fine up | 5.16 | 5 | 5 | 5 | 2 |
| Same, opposition | Stand | 0 | 5 | 0 | 5 | 7 |
| −17 cm, kneel | Fine up | 5.25 | 0 | 0 | 0 | 0 |
| Same | Stand | 0 | 8 | 0 | 8 | 0 |
| +8 cm, standing | Stay | 9.61 | 0 | 0 | 0 | 0 |
| Same | Fine up | 11.37 | 8 | 8 | 8 | 0 |

**Follow one approach.** In `24475adcc0ea-1` the three soldiers at −23 cm all stopped within 1 mm of each other in local coordinates. The stationary control stayed blind. The ordinary rise first showed corroborated sight at 12.413 s and a linked event at 13.708 s. All nine links retained two points. The high kneel gained corroboration at 15.110 s, with the first linked event at 18.380 s. Its four links retained three points. The ordinary rise was useful sooner. The fine rise preserved more of the torso. At −17 cm six of eight fine rises in an independent forecast panel gained at least two joint seconds and none achieved a linked response. Simply watching can have value.

**Let existing initiative compete.** At −23 cm on AUTO, seven of eight fine assignments achieved a three-point response versus none in two ordinary control roles. Each control role still had five of eight respond with two points screened. Six centimetres higher, all eight fine assignments missed while the ordinary controls had four and six responders. Do not replace ordinary rises across the board. At −29 cm there were fewer settled holds. Only one of eight AUTO fine offers ran there. At the low barriers in four exploratory lowering missions only one of twelve kneeling fine-down offers ran. Standing fine-down removed almost all joint time at the tested heights and yielded no response. Its possible use as a temporary retreat from an exposed stance is unpriced.

**Staying can already work.** At the unraised standing control, staying and the fine-up assignment both gave eight of eight three-point responders. There were 94 versus 45 screened links. One of the eight fine requests was skipped. A higher eye has no inherent benefit.

### Can the soldier recognise the opening?

**Often for the last known bearing. The harder problem is deciding whether to act on that memory.** The [read-only forecast](probes/cover_participation/opening.sqf) receives only the soldier. It runs before the [assigned intervention](probes/cover_participation/fine.sqf). It obtains the [initiative target](../../addons/main/lib/initiative.sqf#L73), requires a personal sight timestamp less than 30 s old and uses the [perceived anchor](../../addons/main/lib/geometry.sqf#L70). It reads no opponent coordinates, lane identity, nominated destination or event outcome. Current knowledge can drift away from the last sighting. The test deliberately logs possible openings even when evidence or permission would be insufficient for a production action.

From a neutral kneel, rotate the measured eye and torso changes into the soldier's heading. Compare the current body, high kneel, standing, sustained right adjustment and the residual position after a right adjustment and return. Use the mean of the upper and lower torso changes for the intermediate sample. The estimates cover one model and loadout. No left-side extrapolation. Record three nested tests.

1. Is VIEW to the perceived point above 0.5 from the predicted eye?
2. Do the nearby five metres of geometry also screen all three predicted torso samples?
3. Is VIEW also clear 10 cm below the predicted eye? This is a diagnostic for clearance at the opening. The distance is a hypothesis chosen before the measured comparisons. It has no status as a general threshold.

The result columns below use the **assigned** alternative only. A positive outcome requires at least two seconds of joint observation and one linked response from three-point screening in the same offer window. Keep each measure separately too. Requiring corroboration at the instant of response is a further check in the data. An opening can still be valuable for information alone.

**Right side of the concrete wall.** Eight missions per row, three marks and two active treatments in each, plus a stay control at each mark. All 48 active offers per row entered. One treatment offered a reverse after one second. The other held until 22 s. The first column of predictions counts an eye opening alone. The last two geometry tests agreed on the tested lateral assignments. The early interval lasted 14 seconds and the later interval ten. Compare within a row or against its same-clock change of contact.

| Offer and actual contact | Clear eye / 48 | Predicted opening / 48 | Both outcomes among positives | Both among negatives | Median horizontal error of perceived point |
| --- | ---: | ---: | ---: | ---: | ---: |
| 8 s, stationary | 40 | 13 | 13/13 | 0/35 | 0.28 m |
| 8 s, moved unseen at 6 s | 40 | 13 | 0/13 | 0/35 | 18.69 m |
| 12 s, stationary | 40 | 11 | 11/11 | 0/37 | 0.29 m |
| 12 s, opposing permission from 10 s | 40 | 13 | 11/13 | 0/35 | 0.27 m |
| 12 s, moved unseen at 6 s | 40 | 14 | 0/14 | 0/34 | 18.69 m |

**Follow the same wall.** In `fe2d2fd93594-2` the three inner actors landed within 2 mm horizontally of one another. The sustained adjustment gave 8.80 joint seconds and two screened links. Returning promptly left just 0.17 joint seconds and no link. At the middle mark, the soldiers again stopped within 2 mm. The prompt return gave 8.23 joint seconds and nine screened links. Staying adjusted gave three links with fewer than two points screened. Both untouched controls had zero joint time and no links. The useful action changed across about 21 cm of starting position. Under opposition the sustained inner action produced five combined outcomes in eight and ten incoming registrations. The middle early return gave six in eight and one incoming. Different attention and geometry prevent a survival comparison.

**What the extra test bought.** The existing [nominal stance estimate](../../addons/main/lib/cover.sqf#L1129) found no opening at the actual start for any of the 13 early concrete positives. It does not evaluate these translated positions. In a separate comparison of actual vertical changes on this wall (`readCross`), the forecast proposed three protected standing openings among 48 vertical assignments. None achieved both outcomes. The simple straight translation can mislead even on the original obstacle. Under the two-point criterion six outer short returns in eight worked at 12 s, though none met the three-point test. Do not silently discard that trade.

On the **level barrier**, the ordinary estimate returned Up for the two key heights in the fixed kneeling experiment. In the independent `readHeight` comparison, eye plus torso predicted all 16 high-kneel opening cases at −23 and −17 cm. The extra clearance test retained all eight at −23 cm and rejected all eight at −17 cm. The combined outcomes were eight and zero. Under AUTO the same split retained seven successes and one miss, with no combined outcomes among the eight rejected. A test that discards the higher barrier as worthless would also lose useful observation. Seven of those eight AUTO high kneels gained at least two joint seconds.

**Ordinary search is the important check.** No nominated point or seeded Halt epoch in `readStock`. At the two concrete starts the search stopped around x = 1.28–1.57. The forecast rejected all 32 lateral assignments and none worked. On the level barrier, seven of eight high kneels were predicted useful by the extra clearance check. Only three of the seven achieved both outcomes. The one rejected actor also succeeded. On this ordinary barrier, the simpler eye-and-torso test would have retained all eight, including all four successes. The two unmodified controls had seven and five two-point responders in eight and no three-point responses. This is evidence for investigating the intermediate stance on ordinary holds. The 10 cm threshold is too brittle for adoption.

**Personal precision and timing.** In both 8 s concrete panels every personal report passed the existing [precision predicate](../../addons/main/lib/geometry.sqf#L116), with a median reported error around 0.036 m. None passed the one-second personal sight check. The observation system measured the large actual error above **offline**. The two tests had opposite outcomes despite similar ages, approximately 7.3 s. Requiring the one-second fix discards all 13 useful early cases. Accepting the looser gate admits all 13 failed cases too. In `976943ca7de5-1` the middle early return had a positive forecast, zero joint time and zero responses before 22 s. After the contact appeared at a different bearing at 23 s, a new sighting arrived at 23.122 and the first linked response at 26.122. None of the four subsequent links retained a three-point screen. A useful new observation can make the old cover assessment obsolete.

### Can the action end cleanly?

Of 600 issued entries across the new encounter panels, all reached the target pose. Only 490 reverse commands ran and all 490 returned to the starting animation by contact removal. Of the skipped returns, 108 coincided with a fire task and two lacked the required Halt. In the −23 cm opposed comparison six of eight fine returns were blocked by a fire task. All six later showed at least half a second stationary in the same pose under STOP with the claim and no task. In `b8cd07f41f5e-3` this interval started 2.305 s after the missed return. Those samples do not establish full permission. No second return attempt ran.

In eight more opposed missions, delaying the single reverse to 27 s, after opposing permission ended at 25 s, gave 12 completed returns in 19 issued entries versus ten in 19 with the 22 s check. At −23 cm the counts were three versus two in eight. Continued participation during a missed return was real. In the ten seconds after 22 s these groups recorded 40 and 39 screened links. The later order still inherited an adjusted gait in five and six cases. A different fixed delay cannot guarantee cleanup.

Across all 1,080 encounter assignments, 1,075 gained 3 m and 1,060 visited within 1.5 m of the replacement destination. All 78 still adjusted before the order travelled adjusted, visited and finished adjusted. All 20 missed visits were at the lowest mark in their panels without an observed Halt at the offer. No claim remained at cutoff. This does not remove the neutral interruption delay or establish that the continuing gait looks acceptable.

### Options for the coordinator

| Situation recognised from the soldier's evidence | Option worth comparing | What would rule it out or limit it |
| --- | --- | --- |
| Already observing, contributing, awaiting a change or appropriately silent | Continue the hold without a new command | A new bearing, loss of useful sight or real pressure can change the value. Recheck the actual body. |
| Low obstruction, kneeling, ordinary rise gives away more shelter | Compare one high kneel with the current posture and ordinary rise | A marginal view can support observation alone. A task can preempt the return. Preserve explicit stance orders. |
| A standing soldier almost clears an obstruction | One higher standing stance | Existing normal standing may already suffice. Check subsequent gait and drift. |
| Near a full-height end | Compare one early return with a sustained lateral adjustment and staying | The two adjusted poses and the transient exposure have different costs. Confirm the actual landing. No blind repetition. |
| Too deep for either | Keep shelter or consider a separately authorised new position | Never launch a walking shift over an existing movement claim. A free soldier already has an initiative walk. |
| Pressure or contact changes, a new task or a new order | Yield to the owner and reassess from new permitted evidence | A credible remembered direction alone cannot establish a current opening. Do not restore over a new owner. |

**Where it belongs.** During the neutral test the raised kneel still reported CROUCH and unitPos Middle. The [coarse stance reader](../../addons/main/lib/movement.sqf#L15) cannot distinguish that pose from ordinary kneeling. [Peek updates](../../addons/main/lib/task.sqf#L350), [task cleanup](../../addons/main/lib/task.sqf#L852) and [stance restoration](../../addons/main/lib/suppression.sqf#L1529) already determine when a rise should end. A prototype would need to track which action that owner actually issued, confirm the specific animation and account for its real height. Check suppression, preemption, changes of locality, stance orders and disabled AI features at entry and on exit. Do not restore across an ownership change.

**The follow-up tested** one opt-in high kneel inside a real firing peek, with continuing and standing controls. The [task and timing results](#can-the-existing-task-use-the-high-kneel) show why recognising an opening and returning cleanly are insufficient on their own.

For lateral use, first demonstrate a need at a real near-edge stop. The same clearance test is a poor justification for exposing an actor who has only an old bearing. Consider a limited information-gathering action whose cost is acceptable even if the contact has moved. Reassess on new personal evidence before a further commitment. Preserve existing movement authority and revalidate the reservation if occupancy changes. Leave the price of a brief look, visible gait, patience in silence, crowding and exposure under real damage to human playtest.

## What J bought in the earlier fights

I reproduced the [formation comparison](reachable_cover.md#where-the-smaller-change-does-affect-live-play) from the original corrected `openVerified` RPTs. The catalog has 756 measured missions. These 32 are the corrected VR formation comparison and its A/A. A is release `9ad144b`. J tries three depths on one object with conditional repricing and a local clearance test across the end. Harness `8098148`. Eight independent missions per row, two western teams of six per selector arm per mission. The four teams share a clock. Keep the version with a second solve separate from the lighter series. These earlier scenes started with leader reports, unlike the new natural-acquisition lanes. I did not port or redeploy J.

Use all 60 seconds, including failed requests and soldiers who never arrived. “Screen” here is the [old observer](probes/reachable_cover/street.sqf), one 1.0 m ray (0.35 prone) obstructed from **each** living eastern opponent. Another actor can obstruct this ray. Stationary means sampled speed below 0.3 m/s. Quiet seconds belong to uninterrupted observed stretches of screened stationary time without a non-throw firing event for at least 10 s. A soldier can contribute several stretches, irrespective of task or position. A shot counts as bracketed only if the enclosing two samples both show screening. Maximum gap 0.270 s.

| Mission means, second minus first | Progress m | Exposed s | Exposed still s | Screened still s | Quiet s | Shots per soldier |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| J − A, lighter | −3.73 | −4.22 | −2.56 | +3.67 | +3.33 | −1.49 |
| A/A, lighter | +1.30 | +0.26 | +1.06 | −0.09 | −0.39 | −0.15 |
| J − A, second solve | −4.09 | −2.91 | −3.17 | +2.44 | +2.58 | −6.60 |
| A/A, second solve | −0.83 | +1.21 | +2.02 | −1.56 | −1.93 | −1.97 |

**Less standing exposed, more long screened waits.** Both can be valuable under pressure. In the lighter series the extra quiet time ranged from −4.36 to +17.12 s per mission, with five increases. With the second solve, −13.32 to +9.04 s, six increases. A/A spans −8.06 to +7.15 and −4.66 to +4.69. The directions of the means deserve attention. The individual missions overlap substantially. These are descriptive contrasts in a favourable arrangement with damage disabled.

| Per 96 assigned soldiers | First sustained screen anywhere | By 10 s | Median onset among successes | ≥10 s quiet | Quiet with opposing, teammate and near-pass events | Any bracketed shot |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| A lighter | 74 | 31 | 11.01 s | 48 | 47 | 9 |
| J lighter | 76 | 36 | 10.15 s | 56 | 55 | 9 |
| A second solve | 79 | 36 | 10.50 s | 44 | 43 | 11 |
| J second solve | 78 | 35 | 10.38 s | 48 | 46 | 9 |

First sustained screen spans at least one second of polls, regardless of destination. The by-ten column uses its **start**. Quiet with events requires all three event types **inside the same stretch**, including a Suppressed event on that soldier. Pressure was often still present. The history cannot tell whether the soldier had a safe opportunity. In J, 16/71 lighter quiet stretches and 13/59 with the second solve still reached the last poll. A later shot was observed for 26 and 18 stretches respectively. The final sample cannot close an unfinished wait.

**Which choices changed?** Across the 54 actual J additions, 36 reached holding. Nine timed out, five had an order replaced, two lost the opportunity before launch and two were still open in the [original accounting](reachable_cover.md#where-the-smaller-change-does-affect-live-play). In the second-solve series, the alternative to 15 of J's 27 actual additions was Press. Nine reached holding, five had ≥10 observed seconds there, four of those screened in ≥90% of hold samples. None of the five fired a bracketed shot. Of the 12 replacing another cover point, seven reached holding and six had ≥10 observed seconds. All six met that screen threshold and just one had bracketed shots. In the lighter series 20/27 reached holding. Of 17 with ≥10 observed seconds, 13 met the threshold and four were screened in ≤10% of samples. None of the 17 fired a bracketed shot. Short or still-open holds remain in the data. The other selector's choice on a shared snapshot cannot tell us what the other trip would have delivered.

**Progress after release.** Of the lighter A and J holds, 50/88 and 58/96 had recorded releases before supersession or cutoff. For 37 and 42 of these there were ten further seconds of observation. Eleven and six gained at least 3 m toward the order from the first post-release sample within ten seconds. With the second solve the corresponding gains were 9/35 and 5/42. A new claim appeared in 11/37 and 18/42 lighter windows and 12/35 and 17/42 with the second solve. These are selected, possibly overlapping windows in an ongoing fight. They do not isolate the release code. Among 240 distinct teammate pairs per arm, the polls put centres inside 0.6 m during someone's active cover travel for 8 and 13 lighter pairs and 12 and 19 with the second solve. There is no continuous collision record. A formation gap scalar cannot say whether the soldier or the slot moved.

### Three histories behind the averages

- **A new detour instead of Press.** `96a3273a086e-3`, soldier 5. Fight requested the addition at 2.224. A corner hop reached a crouched STOP at 4.581. All 127 polls during this hold were screened. The observer recorded 51 near passes, 135 opposing shots and 50 teammate shots. Release at 36.370 led to another request at 38.825, a second hold at 41.574 and no personal shot in 60 s. The clock shows sustained pressure and sustained screening. The soldier's view is unknown.
- **A replacement for another destination.** `96a3273a086e-7`, soldier 31. A blocked hop handed off at 2.43, then holding began at 7.029. All but one of 156 hold polls were screened. All 40 outgoing events between 12.47 and 35.92 were bracketed. There was still a 13.71 s quiet interval between them. Release came at 45.910 and a new move was still open at 60. The two actors aimed for mirrored points near (±4.06, −9.25). Their crouched stops were near (+3.76, −9.25) and (−3.57, −9.29). Opponents, orientation, group and timing differ. These records cannot establish a causal effect of 19 cm or a single clear shot.
- **Help arrived after the hold.** `7af653b80fb2-4`, soldier 22. Native travel to the same end produced a hold at 7.160 near (+3.16, −8.90). Only 5 of 128 hold polls were screened. There were 70 near passes and no response recorded. After release at 39.198 the first sustained screen began at 41.781. At cutoff the soldier was screened, still and over 26 m from the current slot. Crediting the controller for the endpoint would hide the long exposed pause.

**Interpretation.** J had previously succeeded in 71/72 deliberately constructed course assignments but selected no additions in the paired [Altis transfer check](reachable_cover.md#does-the-end-check-pay-for-itself). Keep the formation results conditional on this favourable course. The reduction in exposed pauses is real in the sample. Little changed in how many soldiers found any sustained screen. Prolonged quiet accounted for much of the added time. The logs lack animated body samples, dated personal updates, event-time geometry, impact linkage and a controlled end or new order. Even a bracketed shot could have gone into the obstacle. Conversely, a quiet observer may be contributing. There is too little evidence to say whether the extra detour justified the slower advance.

## Tests on actual stops

The final 128 missions use the earlier [joint measurement](#what-counts-as-participation). Each mission contains nine rotating assignments in separate lanes. The actor had eight seconds to acquire the opponent normally before the obstacle appeared. No reveal, supplied target, steering from a measured outcome or guaranteed sighting. The new actors start on AUTO. In a nominated lane the mission supplies one candidate for a real Halt request. Permission, movement, landing, STOP and task activity remain observable outcomes. Ordinary-search lanes also leave the timing and destination to the addon. A missed hold stays in the comparison.

The mission supplies the lateral action as a diagnostic. It never launches an initiative walk over an existing movement claim. The vertical experiment hooks the stock task inside the mission only. Holding requires its movement claim, an active hold and Halt epoch, actual STOP, locality and no current cover travel. The [permission check](probes/cover_participation/held.sqf) also tests waypoint completion, posture, motion and AI feature locks. The [design and clock](probes/cover_participation/decision_design.py) distinguish passive (BLUE, zero opposing primary shots) from opposed (YELLOW at 10 s, fire disabled at 25 s). The former still had 241 non-primary events, 240 during a throw task. The usual removal and replacement move are at 32 and 36 s. Early order panels change those times. The cutoff is 56 s. These are no-damage scenarios on VR terrain.

## Can the existing task use the high kneel?

**It can restore the pose under the original owner. Short returns usually preceded renewed personal sight.** The earlier scheduled 8–22 s treatment allowed a soldier to keep looking after the normal task ended. Here one substitution occurs only when the [existing task](../../addons/main/lib/task.sqf#L350) would ask a real kneeling AUTO holder to stand. All later opportunities are ordinary. The control continues normally. The fine arm requests one high kneel when admissible. The conditional arm also requires the [perceived forecast](probes/cover_participation/opening.sqf) to block all three torso probes locally and clear the estimated view from the predicted eye and 10 cm lower. The latter two arms still require the correct pose, task and personal anchor. None gets extra information.

At the −23 cm barrier the fixed comparison is 8 s to removal at 32 s. Each row has eight independent missions per arm. Read each pair as two counts out of eight. The left count is actors with any link, the right count is actors with a link while screened at all three points. Later ordinary actions count. The adjacent column gives mean seconds screened at three points. A rise can help even with two points screened.

| Approach | Ordinary | Seconds | One high kneel | Seconds | Conditional | Seconds |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Nominated | 8 · 0 | 15.18 | 0 · 0 | 20.68 | 1 · 0 | 19.79 |
| Ordinary search | 8 · 0 | 16.02 | 1 · 0 | 20.60 | 3 · 0 | 19.17 |
| Nominated, opponent can respond | 8 · 0 | 14.26 | 2 · 0 | 20.03 | 2 · 0 | 20.02 |

- **Read an actual sequence.** In `4ae8d39e5663-1` actors 3 and 4 both had an offer at 8.97 s. Actor 3 stood, could see geometrically at 9.80, registered fresh personal sight around 12.63 and made eight links, with two points screened. Actor 4 had geometric view by 9.30 and the high pose by 9.50. The task ended at 12.46 and neutral returned at 13.13. No fresh view or linked response followed. Across the eight nominated high kneels the mean time in that exact pose was 3.11 s. Geometric view was available for those 3.11 s. The simultaneous fresh sight measure was zero.
- **The counterexamples matter.** In the opposed middle row the ordinary arm received four linked opposing events versus zero in each alternative. Withholding just the first ordinary rise in `ownerBase` gave eight responders against seven ordinary. The existing task could ask again. This is a short delay control, never a ban on participation. At the 6 cm taller setting in `ownerWall` the condition retained standing 8/8 and all eight responded. Only three responded when offered the fine rise regardless. On the lower setting, some actors never reached a matching hold. Keep all assignments.
- **A precise memory can be badly wrong.** The opponent changed position unseen at 6 s and again at 23 s. In `ownerTurn` the existing task still makes its usual geometric checks to `aimPos`. In `ownerHidden` just its two peek checks used the perceived anchor instead. Other engine and stock task code was unchanged. All 16 conditional middle offers across both panels passed the opening and precision checks, with no fresh fix and roughly 18.7 m actual error. None got a linked response in the high pose. Later activity after another change does not validate the original prediction. The sensitivity panel does not certify perception throughout the addon.

### Exit and interruption

A [task pause](../../addons/main/lib/task.sqf#L759) can carry a speed limit of zero. The first pilot tried to restore while that limit was active and vetoed the return. The final mission hook remembers the marker and task identity, runs [ordinary cleanup](../../addons/main/lib/task.sqf#L852) synchronously and then checks the original hold, permissions and actual pose. It never overrides a newly issued order. Record the end of the task, the reverse command and the observed return separately.

In the six full ordinary-duration panels without imposed locks or live replacement orders, all **164 issued high kneels** reached the pose and returned to the exact neutral animation. Median observed delay from reverse to neutral was 0.63 s, maximum 0.84 s rounded up. In 163/164 the speed cap changed from zero to unrestricted at cleanup. These are actors clustered in 48 missions. None produced a linked response in the high pose during the trial.

- With PATH, MOVE or ANIM disabled before entry, none of 36 step and 36 height assignments issued the experimental action. Eight height assignments never reached the hook. With restrictions applied mid-trial, all 13 rises already issued skipped the reverse. Five still produced protected links in the retained high pose. All 13 subsequently travelled and finished adjusted. That is a useful duration clue and a cost of interruption. Do not manufacture a lock to prolong the pose.
- In eight live-order missions the 28 rises already issued all ceded authority. Every one travelled adjusted, visited within 1.5 m and was still adjusted at 56 s. At the middle setting the mean seconds from order to gaining 3 m were **9.72 ordinary, 15.06 fine, 16.40 conditional**. This compares whole assignments including normal task delay. It does not attribute the full difference to animation alone.
- Ordering a change 0.16 s after the movement offer cancelled the brake on all 24 active steps across four missions. All 36 actors including controls visited. Mean times to gain 3 m were 4.26 s staying, 5.17 s short and 4.79 s long.

### How long did it take to use the opening?

**A high kneel could restore observation during a task. The protected responses arrived after the task.** The timing comparison kept the −23 cm barrier. In each of eight missions per condition it included both a nominated and an ordinary-search landing, plus a second ordinary control at the nominated mark. Compare all assignments on the common clock from 8 s to the single later check at 22 s. These are 32 assignments per main arm in **16 independent missions**. The ordinary-search opportunity arose about three seconds later, leaving less time before the check.

1. Retain the ordinary standing peek, or substitute the high kneel with normal cleanup as before.
2. In a third arm, request a pause until eight seconds from the offer. Keep the task’s hard end, checks and normal cleanup. Its hard end was earlier in 8/32. Cancel the extension on loss of the hold at the next task check.
3. In the fourth, let the task finish normally and leave the pose in place if the normal return would otherwise be authorised. At 22 s the mission offers the original holder one conditional return. No additional controller, new movement claim, forced gaze or retry. These are [diagnostics](probes/cover_participation/duration.sqf). No fixed time is proposed for the addon.

| Outcome before 22 s | Ordinary | Normal return | Longer task | Later return |
| --- | ---: | ---: | ---: | ---: |
| Actual high-kneel sight renewed | — | 0/32 | 27/32 | 26/32 |
| Actors with a linked response in any pose | 25/32 | 0/32 | 0/32 | 14/32 |
| Actors with a three-point linked response | 0/32 | 0/32 | 0/32 | 14/32 |
| Linked events with both sight and a three-point screen | 0 | 0 | 0 | 49 |
| Opposing links received | 2 | 0 | 4 | 6 |

First renewed sight in the longer task took 5.56–6.29 s from the offer among those with a fix. None of these actors issued a primary event during the comparison window. Deferring the reverse gave 6/8 protected responders on nominated passive approaches, 4/8 opposed, and **2/8 each** on the ordinary searches. In the two nominated ordinary controls the any-response counts were 5 and 6 passive, 7 and 5 opposed. Their three-point counts were all zero. Among 16 nominated comparisons, 12 later-return starts were matched to the ordinary actor on pose, observed stop and position within 10 cm. There were 10/16 such matches after ordinary search. The timing treatments also differ in how long the task retains its other controls. This cannot isolate a universal minimum view duration, prove a cause in the engine or establish that waiting longer is preferable.

**Follow actors 1–3 in `2d6c8b2bc70f-1`.** Actor 1 left the high pose at task cleanup and was back at neutral by 13.20 s without renewed sight. Actor 2 entered at 9.71 s, gained a fresh view around 15.00 and returned at 17.71 without a linked event in the high pose. Actor 3 also entered at 9.71. The task ended at 12.44, the first renewed sight followed at about 15.01 and the first linked response at 18.94. Six links had simultaneous sight and screening. The later check ran at 22.01 and neutral was back at 22.71. On the same clock actor 8, after ordinary search, gained 4.10 s of screened observation in the high pose but no linked response before the check.

**The later check can miss.** All 16 passive actors returned. In the opposed set eight returned and eight were busy. Those eight kept the adjusted gait through the order and cutoff. Extending observation to contact removal at 32 s gives 6/8 and 4/8 opposed actors with protected high-kneel responses on the two approaches. Some of the benefit followed a missed return. There were links in both directions even with the torso screened. No claim about survivability follows.

In four further missions a move arrived at 14 s. All eight extended pauses were revoked, all eight deferred-arm actors skipped the reverse, and all 36 actors visited the destination. The eight longer-task and eight later-return actors still travelled adjusted. Mean time to gain 3 m was 13.81 and 12.42 s respectively against 10.61 s in the ordinary arm. The normal-return fine arm was quicker at 8.50 s, with four of eight already returned before the order. The cost depends on where the new order falls.

## The animated step after an actual approach

On the concrete wall compare staying with one guarded crouched rightward animation at 12 s. The two arms check whether they can brake after 0.30 or 0.35 s. This tests the other study’s mechanism. It is a different animation from AdjustR. The holder keeps the original STOP. The mission checks the current hold and permission, clearance along 1.6 m, occupancy and reservation, saves and restores PATH and MOVE, and issues no walking task. A brake requires the same hold, no task, permission to animate and the actual moving pose. Direction and timing come from the mission. The normal search and two nominated marks give different starts for that action. The opponent can respond from 10–25 s in the opposed set.

Each cell covers 8 missions. Counts are actors with any linked response, then actors with one screened at three torso points. The common interval runs from the offer to removal at 32 s. Staying gave zero on both counts in every row with almost 20 s screened. A linked response can occur after a later action.

| Approach | Passive 0.30 s | Passive 0.35 s | Opposed 0.30 s | Opposed 0.35 s |
| --- | ---: | ---: | ---: | ---: |
| Ordinary search | 2 · 0 | 0 · 0 | 0 · 0 | 0 · 0 |
| Nominated x = 1.48 | 2 · 2 | 1 · 1 | 0 · 0 | 1 · 1 |
| Nominated x = 1.65 | 6 · 0 | 7 · 0 | 5 · 0 | 6 · 0 |

**One mission shows all three outcomes.** In `40f54bb26483-2` all three 0.35 s actors still had claimed stops at 15 s. Actor 6 went from x = 1.27 to 2.33 m, remained screened and never responded. Actor 3 went from 1.61 to 2.68 m. The first linked event left at 13.751 s. All 21 had fresh sight, three points screened and a hold. Joint time was 16.62 s. Actor 0 went from 1.75 to 2.81 m and produced 16 links, none screened at all three points. He spent 19.09 s stationary with all torso points open. All three later visited the replacement destination within 7.5 s. Actor 3 was the only success by that measure among the eight passive 0.35 s assignments from that mark. X alone cannot explain the result.

**The shorter deadline can miss the start.** In `40f54bb26483-3` actor 0 was kneeling at 12.023 s. At the 12.355 s brake check the moving animation had yet to appear. It started before the 12.4 s sample. The actor crossed x = 2.88 m by 13.0 s and settled near x = 5.32 m at 14 s. The original hold lasted until 33.476 s. This is a material loss of shelter even though the claim and AI features look correct.

Across the two panels and an additional sweep at nominated x = 1.36, 1.42 and 1.52 m, all 72 longer checks issued brakes. Ten had peak travel around 0.4 m and 62 around 1.1 m. The 72 shorter checks split 25, 42 and **five around four metres**, all five with a missed brake. These are peaks along the wall rounded to a tenth over the first 2.5 s, clipped at replacement or release. The sweep gave no three-point responders at the first two marks and two short and one long at the last. The long result there was **one** screened link out of 82 links. Under opposition, a fresh cover request can change the three-second endpoint. In `19678c35aa71-3` actor 7 reached x = 2.81, then received a new request at 13.069 and returned behind the wall at 14.570.

Treat the timed step as evidence about relocation. The actor has no dependable short step length here. The check does not reserve a new footprint or exclude a new restriction during the save/restore interval. At the 0.30 s setting the actor can travel past the space checked. No recommendation to give this mechanism authority over an existing hold.

## What the independent investigation changes

I checked the [independent branch at 2ac6e9b](https://github.com/cedliang/bCombat/blob/2ac6e9b33b4cdcf71bd7aa8f84ea2d97dfe6eec6/docs/research/cover_participation.md) against its archived inputs and RPTs. Both branches used the same report and probe paths. Read them as separate studies. [Offline recount](probes/cover_participation/second_read.py) verified all 384 listed files, parsed all 64 missions, matched the gameplay PBO in all 61 modded runs and kept the three native controls separate. Two calibration inputs differed in observer and launcher. Two lighter selector missions used a different overlay. Neither supplies the primary comparison.

**Keep its challenge to the benchmark.** A screen at the first poll is weak evidence. At time zero in the older `9ad144b` openVerified archive the ray was blocked for 487/512 rear actors and 0/256 front actors. Only 21 rear blocks lasted a second from zero. The [old probe](../../tools/test_harness/bcombat_test.VR/bench/helpers.sqf#L74) allowed people to block the ray and recorded no blocker identity. Dropping the first five seconds moved J minus A exposed stationary time from −2.56 to −2.62 s without a second solve and from −3.17 to −3.07 s with one. That keeps the direction. Later interference and the value of the extra waiting remain unresolved. For the second solve use the archived summary’s approximately −4.09 m progress difference. The −1.25 m in the other report does not match that table.

**Treat its displacement result as a motion control.** On that study’s own clock from 3 to 14 s, all 115 clear events from the timed step had a movement claim. All 115 had its low, torso and head screening flags off. On average the soldier spent 10.13 of 11 seconds stationary with all three points open. Six identical endpoints at x = 2.752 m establish repeatability from that setup. Five actors subsequently moved at least 2 m, one ended only 0.72 m away. Its short movement order had nine clear torso-screened events from two of six actors. That arm surrendered the claim first. These are geometry and clearance checks at issue, with no verified impact link.

The [other fixture](https://github.com/cedliang/bCombat/blob/2ac6e9b33b4cdcf71bd7aa8f84ea2d97dfe6eec6/docs/research/probes/cover_participation/scene_posture_combat.sqf#L115-L195) seats actors, supplies knowledge through `reveal`, installs a claim and disables ordinary Halt. The at-rest and matched approach scenes also provide knowledge. Those controls help explain the engine’s movement. They cannot establish when an unassisted soldier would recognise or use the position. The live runs here supply no such cue.

**Keep J as a hypothesis.** In its six current detailed A/J missions, averaging the archived actor table gives about +2.01 s of torso screening and +0.035 s of simultaneous screened view. Two missions lost screening time. The overlay’s 13 added candidates won and were requested, 12 recorded a hold and nine spent positive time holding before removal. On a common 0–46 s window, zero clear events met its low-screen criterion. With its single torso point the counts are one versus six, five of the six from one actor. Four same-build missions gave four versus zero at the equivalent fixed sites. The observer’s screening against all contacts and view against the first are asymmetric. A geometric view alone cannot establish personal sight. Those six missions do not decide J. No rebase, changes to a historical pin or new selector implementation were needed.

Find `comparison/` and `recount/` under `handoff/` in the archive. The recount’s `missions.csv` separates the other study’s full clock from the fixed 46 s check. `combat_events.csv` preserves event-time flags, `combat.csv` the outcomes by lane, `teams.csv` the per-actor counts, `additions.csv` the matched requests and holds and `legacy.csv` the sensitivity to excluding the opening seconds. The independent study’s one torso point differs from our three moving landmarks. Do not pool those counts.

## Decision for the coordinator

1. **Benchmark the sequence.** Retain first sustained protection anywhere and exposed stationary seconds. Add the distribution of torso and shoulder coverage, fresh personal seconds, their simultaneous overlap, attempts, linked responses from that overlap and exposure when the opponent actually responds. Report long gaps, including gaps still open at the end of contact, with permissions, orders, evidence age and pressure. Pair these with time to renew after a real change, progress after release, continued or replacement claims, actual formation recovery and actor-level examples. Keep alternate screen definitions, miss counts, unknowns and independent mission contrasts. Do not reward constant firing, constant exposure or fast progress by construction.
2. **Preserve working mechanisms.** The ordinary detour often gained shelter from an exposed start. A real vertical rise and return, selective engagement from an owned stop and re-engagement on a changed bearing all worked. A free soldier sometimes improved the position using the existing walking task. These examples do not justify weakening locks or replacing the executor. Mission commands and task priority come first.
3. **Smallest experiment before moving.** An early choice to leave can lose a working position before landing precision matters. At an eligible ordinary Halt search only, compare the winning legal destination against continuing here in the same perceived situation. Keep “stay” as a no-command alternative. Record perceived directional screening at the observed posture separately from proximity. Include recent personal evidence of using this opening, current pressure and the proposed travel cost. Test the practical difference between that evidence and just applying the destination's nominal engagement estimate here. Observer truth and verified impacts are for evaluation only. Keep the existing close-cover veto, search/retry cost, leash, reservations, priority and permission recheck at dispatch. Commit any move once through the existing task and owner. Change nothing in reactive Fight/Evade, return, queue or release policy.

   Use just the active edge, exposed BLUE and AUTO controls from `existing` and `pressure`. Compare stock Halt with the diagnostic choice to stay, keeping the rest identical. Begin with the quiet opening. Then let the opponent respond on the fixed clock. Rotate sites, reverse run order and include a same-build split and a lighter repeat. Look for retained joint seconds **and** actual use without sacrificing the exposed actors' gains, response to pressure, escape from a bad view or later orders. A trivially permanent hold or a reduction in all movement fails this comparison. If better participation comes with more incoming registrations, take that explicit trade to playtest.
4. **Then test landing and posture together.** Predict whether the opening survives ordinary stopping variation and the stance the soldier may actually use. Compare matched approaches. Include the near miss at the concrete end, the successful and harmful restored siblings, and an actor already able to respond. Consider preserving one different same-object option only when this changes a decision. Avoid a general increase in work or tighter stopping everywhere. J still deserves its bounded reachability comparison, with these outcome measures attached. There is no basis here to implement J on master.
5. **Already holding.** Preserve ordinary peeking. If testing a fine alternative, ask whether the current holder can retain observation through normal task completion and acknowledge the outstanding pose at existing transitions. Compare ordinary peeking and continuing at the −23 cm barrier, with the −17 cm negative control, a hidden change, pressure and mid-rise orders. Measure joint sight before response, task ownership, failed cleanup and time to obey. Stop if the gain depends on missed exits or unacceptable delay. No separate controller. See the [brief](probes/cover_participation/HANDOFF.md). Q/E remains unproven.
6. **Human playtest.** Does the soldier look watchful during the pauses? Is the amount of visible body and time spent up believable under pressure? Does a break in contact lead to an understandable pause and return to formation? Watch the approach, repeated rises, adjusted gait after a new order, nearby casualties, moved or lost contacts, crowding and response to player orders at normal speed. Compare terrain, multiple opponents, player-led groups, SP and hosted or HC play. Dedicated VR with damage disabled cannot price survival, fairness or the player's perception of pace.

## Verification and handoff

The gameplay PBO (`11c2aa2e07a9…`) was identical across the new missions and a separate build from a clean `e98f9f6` export. The [guide](probes/cover_participation/README.md) identifies each fixture revision. No public benchmark, harness, gameplay or default changed. This study is independent of the return and contact queue investigations. There was no human playtest.

**Original observation checks at `b5843d9`.** 368 independent current missions, comprising 336 encounters with 2,976 actor assignments and 32 no-contact missions with 244 pose sequences. 68 encounters used the lighter observer. All measured missions passed setup, isolation and completion checks. No lost sample interval at the declared limits. Largest sample gaps 0.134 s full, 1.033 s light and 0.035 s neutral. Across 52,854 outgoing primary events, 38,443 matched callbacks represented 22,375 distinct projectiles. No outgoing event observed after deletion. Owner event order matters when a poll and release share a simulation time. Reading the records in order reconciled every full-trace STOP-with-claim duration with holding entries.

- Reducing observation retained the direction of the key contrasts. In eight lighter AUTO missions, restored versus original points gave 6 versus 0 responders for Hold and 7 versus 0 for Fight. Under UP on the slope each intent went from 0/16 to 16/16 responders in the lighter duplicate lanes. The level raised Fight screen fell from 20.99 to 2.00 s. Four lighter automatic-maintenance pairs gave 5.76 versus 21.75 joint seconds for the active edge in 22 s. With the opposing permission change, the enabled and disabled means were 3.25 versus 13.23 joint seconds. The near free walk had three responders in four versus none with initiative off. Light estimates differ in magnitude. Multiple actions can fit between polls.
- At 10 Hz tightening fix age from one second to 0.5 s changed joint duration by over 0.1 s in only 30/2,364 full encounter assignments. Changing body landmarks mattered far more here. For example, widened level raised Fight gives 0.90 joint seconds with three torso points, 14.26 with two and 14.13 with the old ray. The mean logged cost per full observation of all lanes was 1.26 ms. This excludes event hooks and extra solves. Overlapping batches, engine timing and the recording itself can affect results. The lighter observer still includes polling and event recording.
- Keep the 39 pilots out of all denominators. In `1b6999bce9df-1` a copied callback argument broke the shared handoff despite the mission verdict. Preserving the original references and changing only the optional test restored 8/8 holds in `981b3d074654-2`. The first formation pilot `497502448a76-1` got no detour admissions. Placement relative to the actual slot mattered. The later measurements use the corrected layout.

**Reproducibility.** The investigation plan began at `b0e2930`. Design updates accompanied each new fixture pin. Final offline readers at `d16ffc0` reproduced all 27 output files byte for byte, including the eight illustrated comparisons. The ignored archive is `tmp/cover_participation_research/` in the main checkout. Start at `INDEX.md` and `SHA256SUMS`. The original reachable-cover collection was on a separate host. I read it in place and copied a verified subset, including the original index, catalog, tables, analyzer inputs and corrected logs. All 296 present entries matched its original manifest. No earlier pin or remote file changed.

**Repository checks.** HEMTT 1.22.0 check and build with `--no-bin` passed, using the bundled wiki where Git was unavailable. Harness self-test, 55 analyzer tests and 10 offline reader tests passed. No fresh standard A/B was commissioned. There was no change in gameplay to compare, and its initial reveals would defeat the acquisition control. The [harness parser](../../tools/run_tests.py#L197) reported zero script errors or warnings. The raw research logs retain Linux pre-mission notices, including the allowlisted `a3_characters_f` message, stock animation loops, offline Steam, absent ifconfig and empty CBA file. No timeout or skipped measured research mission.

| Unmodified integration suite | Result | Evidence |
| --- | --- | --- |
| `7f45fb7`, HC auto `f38d5788` | 69/70 | [Attack cover](../../tools/test_harness/bcombat_test.VR/tests/test_attack_cover.sqf#L220) “K2 the moveTo should get the soldier running” |
| Evasive cover, ownership rules and attack cover `5f84fc0c`, then attack alone `8cf731bb` | 2/3, 0/1 | K2 and “K3 halt cover should move the stalled attacker”, then “K2 the cover moveTo must not run on” with 0.9 m left |
| `7f45fb7`, HC auto `e12f5a61` | 68/70 | Same K2 running check and [“LOF-02b task_fire should start owned suppression while memory is fresh”](../../tools/test_harness/bcombat_test.VR/tests/test_lof_safety.sqf#L698) |
| Clean `e98f9f6` export, HC auto `1d82d371` | 69/70 | Same K2 running check. In separate focused runs `1f8115e1` and `f18ccdbf` each affected test passed 3/3 |
| `fe4b9f5`, HC four workers `2621ee26` | **70/70** | No skips, zero script errors |

HC locality passed in all four full runs. All three original auto runs failed. Results varied across groupings and focused repetitions. The K2 running check failed even on the clean executable baseline. Different grouping changes both order and load, so the passing run cannot identify the cause. Keep the [existing checks](benchmark_reliability.md#controller-observations) and all failures. The final reader change after the four-worker run records pre-placement sight and adds an offline test. The addon and harness were identical throughout.

**Displacement follow-up.** At fixture pins `a5bbdc7` and `8790256`, 92 more fresh missions passed on the same executable, 80 full and 12 light. The 828 assignments included 924 scheduled cycles. Of 790 entries issued, 788 were observed in the requested animation. All 645 reverses issued were followed by a matching neutral sample. The comparisons retain all vetoes and all 24 assignments with no return scheduled. The two pilots are separate. The second pilot used a temporary schedule under the old panel name. Neither supplies outcome evidence.

- The largest gap was 0.134 s full and 1.033 s light. Mean recorded cost per full poll of nine lanes was 1.11 ms. No missing observation interval or disagreement between full claim durations and owner records. Of 19,116 outgoing primary events, 7,884 linked to an impact. The sample included 577 incoming links. These events share soldiers and missions.
- For the quiet middle mark, one attempt versus up to three gave 19.90 versus 7.20 joint seconds in rotations 1–6 and 31.22 versus 4.37 in 7–12. Four light missions gave 22.25 versus 9.50 s. Four light opposed missions gave 17.75 versus 1.25 s, with three versus four soldiers responding anywhere. Timing, site and landing variation matter. The later short-return comparison had no light repeat.
- The [follow-up replay](probes/cover_participation/README.md#follow-up-on-displacement) uses a separate `displacement/INDEX.md` and `SHA256SUMS` under the archive. Two complete replays at `514edc4` agreed byte for byte on all 11 files. The original 27 outputs and 1,764 manifest entries still matched. HEMTT check and build with the bundled wiki, harness self-test, 55 analyzer tests and 13 offline tests passed. Full HC auto `c8f566db` passed **70/70** including locality with zero skips or script errors. This additional run leaves the earlier variability unexplained.

**Posture and recognition follow-up.** The [guide](probes/cover_participation/README.md#posture-and-recognition-during-a-hold) identifies the measured fixtures at `4f3a96f`, `28d8247`, `b0f58f0` and `48c23e6`. All 152 fresh missions used the same `e98f9f6` gameplay PBO and passed. There were 32 neutral missions with 332 actors and 120 encounters with 1,080 assignments. The eight excluded pilots include an exact-decimal mismatch in `22c672a0ff42-1`. Changing input construction to integer centimetres fixed the sweep in `76121cac87f9-2`. Both remain separate from measured outcomes.

- No missing interval. Maximum gaps were 0.035 s in the per-frame traces, 0.137 s full and 1.033 s light. No nonzero lean reading in either the quiet or contact observations. A brief action between contact polls could be missed. There were 13,760 primary outgoing events with 5,300 linked responses and 175 incoming registrations. No survival inference.
- Four light repetitions at −23 cm gave three of four responders for the high kneel and three for standing, none for staying. The fine rise at −17 cm again gave zero. Event-time geometry is unavailable in the light runs. At −23 cm, the panels without and with the forecast gave seven and eight three-point fine responders in eight, and seven each with AUTO. Only five of the eight original fixed high-kneel assignments started within 10 cm of their corresponding stay controls in the same pose and on a hold. The paired table preserves those differences. There were overlapping batches with up to 16 observed workers. The mean full poll of nine lanes cost 1.03 ms. The mean single forecast was 0.24 ms with coarse clock quantisation. Neither is a frame budget or a production cost estimate.
- The 648 read assignments supplied 632 complete forecasts and 16 incompatible poses. Count one outcome per assigned actor, never five hypothetical successes. Neither the obstacle choices, heights, rightward examples nor scheduled action times are an estimate of frequency on terrain. No players, clients or actual keyboard inputs were exercised by the probes. The scheduled tests did not isolate a free AI’s fine positioning without a hold or demonstrate that a decision would be due at that instant.
- Reader `f323d5f` regenerated all 13 files twice identically. Both earlier replays still matched, including all 27 original outputs and 11 displacement outputs. HEMTT check and build with the bundled wiki, harness self-test, 55 analyzer tests and 17 reader tests passed. Full HC auto `ba934287` passed **70/70** with locality, no skips and no script errors. Start at `fine/INDEX.md` and `fine/SHA256SUMS` inside the same ignored archive.

### Final ownership and timing checks

The [final replay guide](probes/cover_participation/README.md#steps-real-peeks-and-timing) covers 104 missions at `fbf6354` and 24 at `2123c10`. The runtime was still `e98f9f6`, Arma 3 2.22.154089, Linux dedicated, CBA 3.20.0.261124. Eleven additional calibration missions, including the early cleanup failure, remain separate. No new selector, change to default behaviour or integration. Use `handoff/INDEX.md` in the main ignored archive and the five linked examples in `handoff/results/decisions.html`.

- **Observation and sampling.** There were 116 full and 12 lighter runs. Maximum poll gaps were 0.134 s and 1.033 s. No interval exceeded the reader’s limit. Full nine-actor polling averaged 0.97 ms. Up to 16 workers overlapped. Poll times may miss a transition. Instantaneous event geometry is absent in the lighter runs. Four lighter step repetitions gave four near and zero ordinary responders on the longer setting. Four lighter timing repetitions gave four nominated and two ordinary-search high-kneel responders on the later return, none on the longer task. Compare the full runs’ six and two out of eight. The benefit varies. Do not extrapolate a frequency to real terrain.
- **Completeness.** The reader kept 1,152 assignments, 12,106 primary outgoing events with 3,487 links, and 57 incoming registrations. All 128 measured missions passed the harness and isolation checks. No claim remained at cutoff. There were 1,123 destination visits and 1,149 gains of 3 m. All 29 missed visits were low-barrier assignments without an issued experimental action. Three actors visited without gaining 3 m. All 69 actors adjusted just before the order also travelled and finished adjusted. New order tests do not establish group or player-led formation recovery.
- **Reproduction.** Reader `9fe01c5` replayed ten result files and six independent recounts twice with matching hashes. Earlier outputs matched all 27, 11 and 13 files respectively. The benchmark analyzer reproduced the original combined report byte for byte. HEMTT check and build, harness self-test, 55 analyzer tests and 24 offline reader tests passed. The full unmodified HC suite passed 70/70 at reader `9f9edcc` (`cde961fd`). At `9fe01c5` the first full run (`bbb43969`) passed 69/70 with one [search lifetime](../../tools/test_harness/bcombat_test.VR/tests/test_evidence.sqf#L72) failure. It returned a position where that assertion expected an empty result. The assertion covers several ages and does not log which failed. Eight independent focused runs (`f2b71c6d`) and the complete unchanged repeat (`9eb10415`, 70/70) passed. All three full runs passed HC locality with no skips or reported script errors or warnings. The intermittent failure remains unexplained. None of these suites loads the opt-in missions.

**Delivery.** [Coordinator brief](probes/cover_participation/HANDOFF.md) on `codex/cover_participation_research`, from `cfe2799`. Production, roadmap, workpad, ongoing investigations and all earlier research pins remain untouched. The coordinator retains architectural and integration responsibility.
