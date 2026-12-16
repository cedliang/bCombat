# Can a soldier stay involved from cover?

[Research queue](README.md#current-gameplay-investigations) · [Decision roadmap](../decision_roadmap.md#participation-from-cover) · [Reproduce](probes/cover_participation/README.md) · 16 December 2026 · Complete

**First test whether Halt Cover should leave a soldier where they are.** In eight independent missions per setting, the concrete wall blocked all three sampled torso points for the full 62 s in both conditions. With Halt disabled, the soldier saw the opponent from shelter for **59.16 s** on average by our corroborated sight measure. With Halt enabled, the soldier moved deeper, averaged **5.65 s** and held until the encounter ended. The move also hid both shoulders for 52.14 s. Extra protection can be worth that price. Starting in the open, the same mechanism gained about **58 s** of screening. Keep that option.

Three other findings change how to test a selector.

- **One metre mattered in the game.** From the edge, soldiers hit the opposing actor while screened in 12/12 missions. From the inner spot they did so in 0/12. Starting five metres back erased most of this advantage on the usual stop. Finishing a little farther could recover the response and expose the upper torso.
- **A useful opening can disappear before Fight or Hold checks engagement.** Restoring discarded points helped on a sloped barrier. On a level barrier the new winner gave up most of the three-point screening and often engaged anyway. The actual posture and landing explain why the clear/blind label could mislead.
- **Native AdjustL/R can change what an AI sees.** Reversing the action restored a pose but left the soldier displaced. Repetition accumulated drift and a Move could keep the adjusted gait. Treat it as movement. Do not use it as an in-place lean on an existing claim.

High confidence in those local mechanisms and failures on this build. Low confidence in their frequency or preferred trade in an ordinary mission. In the earlier J study soldiers spent less time stationary in the open and more time in long, quiet, screened waits. The older traces cannot settle what those waits were worth. J remains an unadopted candidate.

[Measurement](#what-counts-as-participation) · [Paired wall](#the-same-wall) · [Selection](#which-alternatives-survive) · [Staying](#what-the-ordinary-halt-move-bought) · [Native posture](#is-a-native-lateral-adjustment-viable) · [Earlier J trips](#what-j-bought-in-the-earlier-fights) · [Next experiment](#decision-for-the-coordinator) · [Checks](#verification-and-handoff)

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

**As an animation, yes. As a reversible stationary AI lean, no on this build.** In the neutral panel there were no opponents. Read every simulation frame, named animation, stance, eye, foot points, body position, command and destination. The server config supplied the standing and kneeling states. The matched `supportInfo` search found `getLeaning` and unit-position commands, no lean setter among those names. `getLeaning` stayed zero even while the adjusted animation was present. This does not rule out every possible engine mechanism.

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

This meets the stop condition for lateral pose work. Do not introduce an adjustment controller, compensating teleport, repeated corrective animation or bypass of permissions.

### A small walk is a different choice

At (1.65, −1.38), compare a single mission Move to marks 0.5, 1 and 1.5 m east, 12 repetitions, initiative disabled. By 2.5 s the median maximum horizontal displacements were **0, 0.43 and 0.82 m**. Median residual distances were 0.54, 0.78 and 0.93 m. The soldiers had settled slightly off the nominal start and did not walk straight east. Over 32 s zero, zero and one reached the opponent. With initiative enabled later independent walks can intervene. The metre instruction does not reliably deliver the occupied metre comparison.

A better result came from the [existing initiative walk](../../addons/main/lib/initiative.sqf#L222). A separate free start at (1.75, −2.44) approximates the normal inner landing. All 12 soldiers made one real search and launched a 1.5 m shift. Ten achieved linked responses, all 99 with a three-point screen and corroboration. Mean joint time was 12.08 of 32 s, three-point screen 27.89 s. With initiative off, all 12 stayed screened for 32 s. None registered an impact despite 115 outgoing events. At the closer inner start above, enabling initiative gave only 5/12 responders with MIDDLE and 8/12 with AUTO. The existing walk can recover participation. It can also walk into exposure or miss.

In `1a31bee3e65e-1` soldier 2 began near (1.71, −2.45). At 15.066 the real search returned (3.21, −2.42). The actor moved at 15.932–16.901, had corroborated sight from screening by 17.605, registered three successful events and finished at (2.65, −2.02). It stopped short to good effect. The [task](../../addons/main/lib/task.sqf#L2376) can end the walk on sight, proximity, readiness, loss of permission or timeout.

The genuinely held soldiers in these missions averaged 29.97 s stopped with a claim and no other task. There were 24 initiative attempt writes, all with no action. No admitted walks, no corroboration, no impacts. The [movement guard](../../addons/main/lib/initiative.sqf#L97) and [owner](../../addons/main/lib/owner.sqf#L156) keep an existing move claim exclusive. A fire task or an already busy task also changes what is available. The free soldiers began near the usual landing but arrived with a different history. **This shows a real alternative and a real exclusion. It does not establish that cancelling the claim would have improved the holder.** A later experiment could compare continuing a hold with one permitted relocation through the same owner. Never dispatch the free walking task over an existing claim.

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

## Decision for the coordinator

1. **Benchmark the sequence.** Retain first sustained protection anywhere and exposed stationary seconds. Add the distribution of torso and shoulder coverage, fresh personal seconds, their simultaneous overlap, attempts, linked responses from that overlap and exposure when the opponent actually responds. Report long gaps, including gaps still open at the end of contact, with permissions, orders, evidence age and pressure. Pair these with time to renew after a real change, progress after release, continued or replacement claims, actual formation recovery and actor-level examples. Keep alternate screen definitions, miss counts, unknowns and independent mission contrasts. Do not reward constant firing, constant exposure or fast progress by construction.
2. **Preserve working mechanisms.** The ordinary detour often gained shelter from an exposed start. A real vertical rise and return, selective engagement from an owned stop and re-engagement on a changed bearing all worked. A free soldier sometimes improved the position using the existing walking task. These examples do not justify weakening locks or replacing the executor. Mission commands and task priority come first.
3. **Smallest next experiment.** An early choice to leave can lose a working position before landing precision matters. At an eligible ordinary Halt search only, compare the winning legal destination against continuing here in the same perceived situation. Keep “stay” as a no-command alternative. Record perceived directional screening at the observed posture separately from proximity. Include recent personal evidence of using this opening, current pressure and the proposed travel cost. Test the practical difference between that evidence and just applying the destination's nominal engagement estimate here. Observer truth and verified impacts are for evaluation only. Keep the existing close-cover veto, search/retry cost, leash, reservations, priority and permission recheck at dispatch. Commit any move once through the existing task and owner. Change nothing in reactive Fight/Evade, return, queue or release policy.

   Use just the active edge, exposed BLUE and AUTO controls from `existing` and `pressure`. Compare stock Halt with the diagnostic choice to stay, keeping the rest identical. Begin with the quiet opening. Then let the opponent respond on the fixed clock. Rotate sites, reverse run order and include a same-build split and a lighter repeat. Look for retained joint seconds **and** actual use without sacrificing the exposed actors' gains, response to pressure, escape from a bad view or later orders. A trivially permanent hold or a reduction in all movement fails this comparison. If better participation comes with more incoming registrations, take that explicit trade to playtest.
4. **Then test landing and posture together.** Predict whether the opening survives ordinary stopping variation and the stance the soldier may actually use. Compare matched approaches. Include the near miss at the concrete end, the successful and harmful restored siblings, and an actor already able to respond. Consider preserving one different same-object option only when this changes a decision. Avoid a general increase in work or tighter stopping everywhere. J still deserves its bounded reachability comparison, with these outcome measures attached. There is no basis here to implement J on master.
5. **No lateral stance feature.** A future genuine step would be a movement choice. Compare against continuing the hold and a legal vertical action, release or replace the old claim through its owner if authorised, and yield to orders. Do not start a second movement controller. The animation results are enough to stop exploring this path.
6. **Human playtest.** Does the soldier look watchful during the pauses? Is the amount of visible body and time spent up believable under pressure? Does a break in contact lead to an understandable pause and return to formation? Watch the approach, repeated rises, nearby casualties, moved or lost contacts, crowding and response to player orders at normal speed. Compare terrain, multiple opponents, player-led groups, SP and hosted or HC play. Dedicated VR with damage disabled cannot price survival, fairness or the player's perception of pace.

## Verification and handoff

The gameplay PBO (`11c2aa2e07a9…`) was identical across the new missions and a separate build from a clean `e98f9f6` export. The [guide](probes/cover_participation/README.md) identifies each fixture revision. No public benchmark, harness, gameplay or default changed. This study is independent of the return and contact queue investigations. There was no human playtest.

**Observation checks.** 368 independent current missions, comprising 336 encounters with 2,976 actor assignments and 32 no-contact missions with 244 pose sequences. 68 encounters used the lighter observer. All measured missions passed setup, isolation and completion checks. No lost sample interval at the declared limits. Largest sample gaps 0.134 s full, 1.033 s light and 0.035 s neutral. Across 52,854 outgoing primary events, 38,443 matched callbacks represented 22,375 distinct projectiles. No outgoing event observed after deletion. Owner event order matters when a poll and release share a simulation time. Reading the records in order reconciled every full-trace STOP-with-claim duration with holding entries.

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

HC locality passed in all four full runs. All three auto runs failed. Results varied across groupings and focused repetitions. The K2 running check failed even on the clean executable baseline. Different grouping changes both order and load, so the passing run cannot identify the cause. Keep the [existing checks](benchmark_reliability.md#controller-observations) and all failures. The final reader change after the four-worker run records pre-placement sight and adds an offline test. The addon and harness were identical throughout.

**Handoff.** Branch `codex/cover_participation_research`, from `cfe2799`. The branch contains research only. The next decision is whether to commission the single Halt comparison above. The coordinator retains architecture and integration. Human playtest and a separate resolution of the suite variability remain open.

## Follow-up plan · displacement as a useful move

The original stop condition required a repeatable stationary posture. A small move inside a soldier's existing cover could instead help. Keep the original evidence at `b5843d9`. Test one deliberate adjustment and return against no adjustment, then test additional cycles and a longer look. Require a real settled Halt claim, no competing waypoint, a permitted unit, compatible animation and no other task at each pulse. Use a fixed mission schedule and no application of observer information. Keep every non-start, interruption and response after the return. No walking task on the claim and no parallel controller.

Begin with the measured inner and outer right cases and a mark in between. Repeat promising results against live opposition and ordinary posture. Compare simultaneous three-point and two-point screening, observation, actual outgoing and incoming responses, open stationary time and gaps, including the last ten seconds. Track displacement from the actual held position, whether the soldier stays under the same claim and progress on a later mission order. A persistent offset is a cost only to the extent that it affects those outcomes or violates permission. Report the whole encounter and the late window separately. Use at least eight independent site rotations for the main contrasts, plus lighter observation. Use the repository testing skill, opt-in VR and the original `e98f9f6` runtime throughout.

After calibration in `c8cf6e6245dc-1`, keep all three marks (requested 2.30, 2.57 and 2.65 m east), including short stops. Compare no action, one and up to three four-second adjustments over 12–48 s. Challenge with opposing permission at 10–43 s, a longer adjustment, two cycles, a live order before contact removal, left/standing variants, AUTO and the stock maintenance search. Separate sustained adjustment from a return that leaves the soldier farther out. Count issued commands, achieved posture and missed returns separately. No success threshold on displacement alone.

The first adjustments sometimes opened the view and cost screening until the return. A task could prevent a scheduled reverse. After the separate calibration in `a532a260ae03-2`, offer the reverse one second after entry instead of four in a third arm with both the four-second and stay controls. Use eight fresh missions each with the quiet and responding opponent, all three original marks and the same gates. Measure actual return eligibility, time exposed, sight, linked responses, incoming events and new-order progress. A prompt at one second does not guarantee a one-second pose. Retain every miss.
