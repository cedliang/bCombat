# Voluntary positioning

[Decision model](../decision_roadmap.md#1-decision-model) · Independent prototype from [combined playtest](fluidity_cover_playtest.md) at 3266f6e4a77155116ed4f8096ba2c5508d8e30fd · codex/voluntary_positioning_kestrel

## Before editing

The parent calls pursuit before combat maintenance, Halt, Contact and initiative. The held comparison in position.sqf can only see the original formation circle, low hard cover within 10 m, two legs and a six-second travel clock. Its inputs already discarded distant low walls with a nonpositive reactive score. In the supplied undamaged sample only one transfer completed in 200 incoming holds. The geometry follow-up found more offers around the body. The question is whether soldiers actually arrive, see and contribute under fire.

## Plan

* Compare the quiet options before any voluntary issue. Keep immediate safety, order hand-back, pressure response, selective native attack and the player path outside. Include a reason to wait, a reason to resume, shooting, opening the current pose or edge, and re-establishing contact. Use the same terms in both colours. Keep the existing switch and slot boundaries for a moving formation. Only an enabled Halt can supply a new long detour for a free, settled soldier.
* Keep a dated, local personal observation independent of the one-use pursuit token. Sample it before or during shelter. Never use a forecast as a fire cue. Age it over estimated travel. Retain the original witnessed obligation, deadline and a fixed area. Value the remaining observation and body screen together, pay for travel, exposure, delay and reversal separately. Test a near exposed alternative against a longer screened one and repeat with a reduced radius.
* Reuse the existing geometry, movement claim, fire, peek and rejoin owners. Bound object and ray work, recheck the order and evidence at launch and preserve the prior STOP until then. Trace the winner, refusal, body and later orders. Lose the extra freedom on edits, locks, locality loss or an intervening priority task.
* Test an assertive version in VR, then pair the final build with the exact parent and same-build controls. Include a working angle, blind hold, free start, shutter, pressure, edited duty, ordinary opposed damage and the original stride and fence controls. Run HEMTT, self-test, repeats, dedicated and HC. More issues without effective participation or loss of real orders calls for revision. Leave human judgement of pacing and exposure open.

## What to play

This is the **kestrel playtest**, enabled at ordinary defaults. See the [combined parent](fluidity_cover_playtest.md), [movement](movement_fluidity.md), [first transfer prototype](successive_cover.md), [perception evidence](perceived_evidence.md) and [command ownership](../command_ownership.md). The first question is how often a previously silent rifleman does something useful. The second is whether you would prefer him to remain behind the wall.

* Give an AI-led group in COMBAT no waypoint. Let the soldiers see opposition before they get behind a high wall. Put a low receiver near a gap 25–35 m along it, and another 15 m away across open ground. Compare a free rifleman, an incoming-fire hold, a working position and a bare end. Close the new lane, resume fire and issue a personal Move during the next crossing. Repeat in both colours.
* Repeat the parent's moving squad, including a leader pause and a 90° edit. Check the last two soldiers and any private order after leaving a hold. Compare ground-level motion, actual body protection at the shot and a casualty-producing fight in a town.
* Keep **Reactive Cover Under Fire**, **Halt Cover**, **Initiative in Lulls** and **Direct Cover Hops** enabled. **Contact Cover is off**. A moving formation gains no new pre-fire cover trip from that switch. An idle soldier at a settled halt with no waypoint can still look for a firing angle. An owned hold can transfer independently. Reactive cover, pursuit and the old short peek each keep their own permissions. Set the object and building radii to 12 and 0 to remove the long trips. Turning off initiative also removes ordinary looks, bursts and shifts. Use separate launches of the exact parent for a clean control.

## The decision

[Maintenance](../../addons/main/lib/maintenance.sqf) resolves order and safety cleanup first. No new action on the hand-back pass. The player path keeps its own opt-in Halt. A grenade can preempt through the registry. For local AI in detail, [voluntary.sqf](../../addons/main/lib/voluntary.sqf) builds one synchronous decision using the current focus, order, personal and defensive clocks, projected point, posture, recent activity, suppression, disposition and alertness. Halt, Contact and [initiative](../../addons/main/lib/initiative.sqf) contribute proposals. Pursuit competes for the same movement. No dice gate on that ranking. The same comparison runs in YELLOW and RED. Mission targeting ranges, eligibility for the original RED leader hand-back and an actual native ATTACK remain permissions.

Continue and recover enter first. An active MOVE adds progress. A working eye and muzzle, actual protected torso points and recent fire support staying. Ordinary fire, a burst, a rise, optional lean or edge, short peek, protected trip, pursuit and native re-engagement enter when executable. Existing task and burst ownership, individual and group fire permissions, contact locks, eligible unit settings, cooldowns and pressure still exclude actions. Strict greater-than keeps the earlier tie. Only the winner reaches the existing owner. Debug level 30 logs offers, winner and actual admission. Owner events tell whether travel started and ended. Geometry costs a retry interval even on a miss. An ordinary fruitless initiative check can still back off. A missed opening does not consume a look.

**Remaining boundaries.** The fast incoming, hit and smoke comparison, throw, physical fire and safety checks, recovery of stuck units without enemies, campaign orders, selective ATTACK handling and expiry review remain separate. Formation renewal can still act after choosing to keep advancing. Original short Halt supplies one local finalist. Contact still gathers its specialised moving-slot pool, current-pose and lane filters, with the same focus and independent retry. These collectors can prune before the common comparison. The existing lower-level entry points remain available to player Halt and isolated tests. A struck muzzle considers only an opening. The common comparison does not select a different enemy or own every engine action.

### Evidence and travel

The local observation slot stores one corroborated personal sample with actor, group, original time, perceived ASL point and error. It can persist during a hold or temporary PATH lock even when pursuit is disabled. No memory slot re-arms pursuit. An existing sample beats a drifting estimate. The older personal-knowledge path remains available when no matching sample exists. A report can inform defence and permitted suppression. An incoming bearing alone cannot earn a voluntary angle. The current engine contact still has to be known, hostile, credible and not ignored. Memory alone cannot resurrect a forgotten actor. Forecasts do not call reveal or force fire. The existing peek and fire executors still need their own actual checks.

[Position search](../../addons/main/lib/position.sqf) uses a fixed area centred at the original waypointless departure, with a hard 80 m ceiling and separate configured per-trip limits. Reuse the voluntary origin for 45 seconds across release. The original small formation area remains on active MOVE duties. Distinct personal returns, Contact holds, fixed posts, pending or departed STOPs, current ATTACK and changed duties do not get wider authority. Transfers carry the original anchor, private or shared route classification, minimum, cap, quiet period and leader gap. There is no normal trip-count ceiling. Require a later observation of the same opponent after an issued trip. Penalise returning near either end within 25 seconds. The cross-release record remembers only the most recent trip, while the owner keeps the current episode. An emergency claim can start a different episode. Continuous pressure can still prevent any voluntary action.

* Search up to 16 hard objects, keeping four neighbours and sampling through the outermost. Include up to four buildings and six slots each. Preserve individual outdoor slots before the reactive positive-score filter. Alternate near and far through at most 28 slots, measuring up to ten qualifying routes. Check reservations, obstruction, friendly lane, a short landing, full projected eye and muzzle, estimated torso heights, floor change and route exposure. If no screened slot qualifies, a waypointless soldier under light pressure can look laterally for the first gap on each side. Sample in 3 m steps up to 18 times each side and refine twice. A reachable-looking screened spot immediately back from that exposed edge is required. There is no promised retreat or navmesh proof. Objects, bounds processing and raycasts still cost main-thread time. Scheduled maintenance yields between soldiers after two wide searches in one frame. This is not a hard frame-time guarantee.
* Compare a 24 s opportunity. Arrival time starts at one second plus metres divided by 3.5, with penalties for vertical change, indoor travel and a blocked straight line. Discount the remaining angle value by sight age through arrival over 30 seconds. Middle and Up can earn 34 and 30 before discount. The remaining screen earns 3 plus twice the projected torso count. Deduct 1.5 plus 0.06 per metre and at least 1.1 per exposed metre, increasing with suppression. No positive shelter refund. A short-landing miss costs 4, reversal 35, bare edge 6. A live route may gain or lose 0.3 per metre of actual goal progress. Radius affects admission and the sample pool, with no score term. These are playtest weights. The opening, current activity and duty terms are estimates on the same scale, without calibrated hit probabilities.
* A free wide choice requires both Halt and initiative, an idle ready actor, no active waypoint, a settled group, combat permissions and an available movement owner. It enters the ordinary Halt task with a tagged proposal. A held transfer uses the position trigger. Both recheck before first issue. Existing travel can take a single clear straight hop up to 40 m, a launch, native path or a finishing snap. A native leg gets six seconds plus half a second per metre subject to the inherited cap. Departure beyond the area or substantial divergence can end travel. A close protected landing or a verified edge must still exist on arrival. A new hold can briefly favour a real posture check. It cannot refresh the sighting or the old hold.
* A widening leader gap or live return duty can compete after the minimum. A quiet threat-loss release with a still-known enemy on an eligible unordered hold gets one synchronous comparison in that sweep. With no action the original reason stands. Orders, grenade danger, distance, deadline and other mandatory release causes bypass it. Suppression may preempt. The original owner still handles a buried STOP, delayed release, reservations and hand-back. As on the parent, a mission disabling exactly the feature already temporarily disabled by a hop cannot be distinguished at restore. Longer clear strides widen that interval.

## Experiments and corrections

These are exploratory automated observations. Working-tree pilots used evolving fixtures. Keep them separate from the pinned comparison.

| Run | Observation and decision |
| --- | --- |
| ab1-8fa64fa943f7 | First YELLOW pair. The 31 m sheltered option beat a 16 m exposed shortcut. Two other long trips timed out and the free soldier never tried. Fresh sight across all roles rose from 3/9 to 6/9 while mean chest exposure rose from 30% to 38%. |
| ab1-a4d57c51e019 | Free starts chose distant cover in both colours. Reduced reach barred it. One native leg moved roughly 25 m in the wrong direction before cancellation. Another overshot the receiver. Two scenarios shared a worker in this pilot. |
| ab1-2aa57179ff73 | Early opposed instrumentation recorded 11 choices and four new transfer holds across four 4v4 fights with damage. Return fire interrupted travel. This observer predated the claim hook. |
| ab1-1484c08049aa and ab1-6973d40593c3 | An initial and final guarded hop helped some trips. A projected lane survived a 23 cm miss yet a real standing look failed. Tried a brief landing incentive, a perceived-point arrival watch and slower ETA. |
| ab1-2a53cbb92e7b | A bare wall could now yield hits after a 27–28 m crossing. Both held successes exposed the torso. The free start missed. |
| ab1-68393d1015f9 | A single cleared straight stride reached the far side in 12/12 sheltered, shortcut and free assignments in four mission pairs. Protected hits still varied. Retained it over the native middle leg when the whole lane clears. |
| ab1-bc836723dd91 | At ccf0036 the common score discouraged Contact Cover so much the enabled pilot made zero requests in nine assignments, versus ten parent requests. Only 8/18 sheltered, shortcut and free starts reached the far side. Original short blind sight fell from 17/18 to 8/18. A short exposed shift repeatedly beat real shelter 9 to 6 without paying exposure. Live opposed trips reached 13 holds from 22 claims. Four gained protected sight at the destination. |
| ab1-0f20d1d24ed8 | Observer-only ccf0036 against itself. In the crouch pilot, even with an open torso, carrying on scored 18 while a screened destination reached about 15–16. Travel and the extra pilot cost both priced interruption. Retain a smaller readiness-dependent price for leaving formation, and charge short shifts for exposure and an open landing. Keep the working-angle control. |

## Delivery pins and methods

Gameplay **3186befb5faed133c94a35bfc69d0063d87eea42**. The separate fixture commit is **f739f6f570e4e93b1a1fd0a576b815dec54102c0**. The common mission tree is `3410be52f55a135348e2f2ed186d0a5ccd2b575d`. The optional observer lost one trailing blank line at 251d84f after packing. Use the gameplay pin for an exact rerun. No change to the parent, master, roadmap or workpad.

| Item | SHA-256 |
| --- | --- |
| Parent PBO | `4ffeca520a40f50da554319f332d176fd6e591e4b5cc9e22e5ab7650518752c5` |
| Candidate PBO | `3e15d289403ed8f8a8729a62a7d2c8ef1ff267525207566fabe28e3bc7bed1ea` |
| Mission source | `9983fbe0b2a2b8f23be1b79640362a3b3af0315f8a4c9fd02beefe30bb88a8a7` |

HEMTT 1.22.0, dedicated Arma 3 2.22.154089, CBA 3.20.0.261124. Compare [original and extended fences](../../tools/test_harness/bcombat_test.VR/bench/bench_successive_cover.sqf), [damage-enabled teams](../../tools/test_harness/bcombat_test.VR/bench/bench_lull.sqf) and [independent observer](../../tools/test_harness/bcombat_test.VR/bench/position_trace.sqf). The independent teamfight harness was unavailable locally and on origin. No large-battle claim.

```sh
B=3266f6e4a77155116ed4f8096ba2c5508d8e30fd
C=3186befb5faed133c94a35bfc69d0063d87eea42
families=bench_successive_cover,bench_stride,bench_lull,bench_prefire,bench_attack
scenes=wall_yellow,wall_red,wall_open,wall_limited,fence_yellow,fence_red,opposed_yellow,opposed_red,stride_pause,crouch_off,crouch_on,attack_red_damage
hemtt check
hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 tools/run_tests.py --hc -j auto
python3 tools/run_tests.py --no-build -k test_voluntary_positioning,test_successive_cover --repeat 10 --timeout 500
python3 tools/run_tests.py --no-build -k test_attack_cover --repeat 3 --timeout 500
python3 tools/run_tests.py --no-build --hc -j 9
python3 tools/run_tests.py ab --base "$B" --head "$B" -k "$families" --scenario "$scenes" --repeat 1 -j 24
python3 tools/run_tests.py ab --base "$B" --head "$C" -k "$families" --scenario "$scenes" --repeat 3 -j 72
R=.hemttout/test/ab
python3 tools/analyze_benchmarks.py "$R/ab1-5d5ec022cf3b" --noise "$R/ab1-9c039f348dbb"
python3 tools/run_tests.py --no-build --hc -j 10
```

Substitute the new run IDs. The requested job counts give each scenario repeat a fresh mission on each build. Shared admission limits still controlled actual starts. A/A ran on the parent with the identical source tree from ccf0036. The ignored evidence directory includes raw logs, per-assignment and per-mission data, an offline reader and a reproduction script. All numbers are exploratory. Repeats measure variation across these missions only. Actors and samples within a mission are clustered. No human observations.

### Corrections and retained failures

* The early HC run 11318d03 passed 80/86. Four wrong release labels came from forcing a voluntary resume after ordinary threat loss. Restore the original decision when there is no eligible winner. The corrected cases passed the focused run, alongside an earlier missed HC launch and absent native engagement. The new free-start test then failed a launch veto once, followed by 10/10 unchanged copies.
* A setup check tied physical obstruction to a stale engine timestamp. It failed three isolated trials and was the sole failure in e87bb042, 86/87. Wait for measured physical occlusion independently. This passed 5/5. Preserve the earlier sample until corroboration. The regression also checks that a newer drifting estimate cannot refresh that sample, plus horizon invariance and a live edit during travel.
* At ccf0036 both positioning tests passed 10/10. Full HC 855a3453 passed 84/87. The angled standalone hop had no room to blend, native engagement did not appear and HC expiry returned with the correct MOVE but insufficient body progress. Isolated hop passed 3/3, engagement passed, HC progress failed again. Unchanged full 5213aac6 passed 86/87 including locality, with the interrupted ATTACK move still 3.1 m from the prior goal against a required margin greater than 6 m. The pass of another fixture cannot clear these observations.
* At 3186bef HEMTT check, build and self-test passed. Both [free](../../tools/test_harness/bcombat_test.VR/tests/test_voluntary_positioning.sqf) and [held](../../tools/test_harness/bcombat_test.VR/tests/test_successive_cover.sqf) tests passed 10/10 each in 366d387b. The first full run 08c147e7 passed 85/87. A stalled ATTACK did not take Halt and the HC expiry transfer returned with the correct MOVE but still 59.29 m from the goal against a required distance under 49 m. Full repeat 751abd80 passed 86/87 including HC. After a cancellation the ATTACK soldier continued until 1.5 m from his previous goal. The last full run 933ac6ea, after the benchmark workers exited, passed **87/87** including HC locality on the same PBO. No RPT script errors or warnings. The allowlisted Linux engine boot message about a3_characters_f and animation warnings are also present on the parent.
* The separate ATTACK test 30c9f9fb passed 1/3. Two 16 m movement attempts timed out with 11.9 and 15.0 m remaining. In 5ea26246 the parent passed locality twice but failed the ATTACK running precondition twice. Isolating only expiry transfer gave 3/3 on the parent and 2/3 here, with one return still 56.41 m away. This fixture disables initiative and Halt and uses BLUE. The ATTACK fixture disables initiative. The failures differ, remain unexplained and could include regressions. No change to these assertions or to ATTACK cleanup. Repeat interruption and locality testing before considering integration.

## Matched gameplay review

**ab1-5d5ec022cf3b** ran 36 fresh mission pairs, 210 trials per build. **ab1-9c039f348dbb** ran 12 parent pairs, 70 trials per side. Five families, 12 scenarios, no fixture failures, exclusions or script diagnostics. The [analyzer](../../tools/benchmark_analysis.md) verified digests, 395/395 comparable metrics and compatible A/A controls, 394 measured on both sides. One same-build repeat gives a sense of variation only. Each arrow below runs from the exact parent to the candidate.

### Can he fight again?

The wall appeared after natural sight of a stationary opponent. The fixture staged the cover and openings. The enemy held fire and damage was off. Count every assigned soldier, including those who never held. A protected hit requires a linked bullet, a clear ray and an owned position with at least two of three torso points screened at the shot.

| Controlled scene | Result |
| --- | --- |
| 18 long-wall assignments across both modes | Fresh sight 2 → 17. Any hit 1 → 12. Protected hit 0 → 11. All 16 issued trips started, landed and recorded protected sight at the new hold. The parent reached the far side once without a transfer. Parent A/A recorded 1 → 0 fresh views in six starts. |
| 12 held and six free within those 18 | Both held lanes reached the distant gap every time. All six shortcut tests took the sheltered 31 m route over an exposed alternative about 16 m away. Free sight 2 → 5, with four long trips and four protected hits here. One recovered without a tagged trip and one never recovered. |
| Cost of the long route | Stationary time without fresh sight or additional shots fell from 89.84% to 49.69%. Mean longest such interval fell from 40.4 to 13.6 s. Exposed chest samples rose from 2.55% to 12.00%. A separate bare wall gave sight on 0 → 8/9 starts, zero protected hits and 0 → 62.86% exposure. |
| Working and lost contact | No tagged departure on either build in six working lanes. All six hit on both builds, 5 → 4 with protection. Twelve contact removals across the two fence families produced no transfer or final STOP. When pressure returned, three of six candidate soldiers were already moving, three still held and three eventually hit from cover. |
| First short fence and closing angles | Original short, single and second lanes lost sight recoveries, 16 → 11/18, and linked hits, 114 → 51, despite 1 → 4 actors with a protected hit. On the six longer second lanes sight improved 4 → 6 and protected hits 0 → 5. Across all 12 second lanes three soldiers on each build claimed at least two trips. In wall_yellow pair 2 the candidate started a third just before recording ended. Its arrival is unknown. |
| Settings | At 12 m object reach and zero buildings, none of nine long assignments reached the distant barrier. Eight found a nearby exposed angle. Two later deadline flags were new Halt requests after interruption and release in pair 3. The original deadline did not roll over on a transfer. The VR test checks zero, shorter admission, unchanged value at 35 and 40 m, recent personal evidence through a PATH lock, a moving order edit and locality cleanup. |

### What survived opposition?

Two independent 4v4 encounters per 75 s mission with damage, leaders given 1.5 knowledge at about 165 m. Three missions per colour and build. The observer checked the nearest known opponent roughly twice per second. A quiet blind sample requires a recent personal point, no sight, a still, lightly suppressed soldier, no task, empty command or STOP, and two seconds since fire or suppression. This approximates opportunity. It cannot prove all permissions or identify the attack focus. Searches are direct evidence that the respective permission checks admitted work. The first two rows count soldiers. Subsequent rows count events with distinct soldiers in parentheses.

| Stage | Parent | Candidate |
| --- | ---: | ---: |
| Assigned with personal evidence | 90/96 | 92/96 |
| At least one quiet blind sample | 45 | 45 |
| Incoming-fire holds | 82 | 81 |
| Searches | 22 (11) | 69 (29) |
| Search with a destination | 4 (3) | 39 (23) |
| Requested position | 0 | 24 (18) |
| Claimed and issued | 0 | 22 (17) |
| Body displaced over 1.5 m | 0 | 18 (17) |
| Within 2 m | 0 | 15 (14) |
| New hold | 0 | 10 (10) |
| Fresh view within 3 m, including in transit | 0 | 11 (11) |
| New hold, fresh view and two screened torso points together | 0 | 3 (3) |

Of 24 winners, 15 came from holds and nine were free. Thirteen used a stored sample and 11 used the engine personal point. No reported point won a trip. Other position offers lost five times each to recovery and continuing, three times to a rise and once each to fire and chase. A position beat Halt and chase once each. Halt also lost to continuing nine times, fire twice and suppression twice. Two chase wins yielded one recorded issue. The original squad counter gave three orders across the parent missions.

Of the 14 requests without a new hold, eight were interrupted by fire, four lost the opening or duty, one failed its launch check and one was still in progress. Events are matched in RPT order. An issue and interruption at 9.094 s in YELLOW pair 2 share a timestamp. Grouping by time alone missed that claim. Eleven direct hops reached seven holds and eleven native moves reached three. Two held and one free trip produced protected sight there, at 4.5, 14.2 and 10.3 m respectively. **No live claim exceeded 17 m.** The staged long route proves capability. Its ordinary frequency remains unknown.

Mean fractions below weight each assigned soldier once, using living frames. The raw harness also reports pooled living samples. Protected means at least one frame with a fresh view and two screened torso points, including native activity. The final column counts candidate positioning events.

| Mission, 16 assigned per side of the comparison | Idle with knowledge | Exposed | Survived | Ever protected | Issues / starts / holds / useful |
| --- | --- | --- | --- | --- | --- |
| YELLOW 1 | 41.8 → 28.8% | 48.8 → 61.3% | 14 → 13 | 4 → 11 | 7 / 5 / 4 / 1 |
| YELLOW 2 | 41.4 → 37.4% | 52.9 → 53.3% | 12 → 13 | 7 → 8 | 5 / 3 / 2 / 1 |
| YELLOW 3 | 37.5 → 33.5% | 57.3 → 59.0% | 12 → 14 | 4 → 8 | 5 / 5 / 2 / 0 |
| RED 1 | 29.8 → 47.2% | 58.9 → 49.2% | 9 → 11 | 13 → 3 | 0 / 0 / 0 / 0 |
| RED 2 | 34.3 → 32.2% | 54.4 → 69.3% | 12 → 12 | 9 → 10 | 2 / 2 / 1 / 0 |
| RED 3 | 37.5 → 34.8% | 64.3 → 55.1% | 13 → 12 | 7 → 8 | 3 / 3 / 1 / 1 |

* Across 96 assignments, idle fell from 37.05% to 35.66%, exposure rose from 56.10% to 57.87%, and survivors were 72 → 75. Last living samples counted 2,055 → 2,439 shots. More soldiers ever saw from protection, 44 → 48, and fired during an interval ending with protected sight, 18 → 22. The share of time in protected sight **fell** from 1.225% to 1.055%. There is no basis for promising survival, marksmanship or a general reduction in inactivity.
* YELLOW idle 40.24% → 33.25%, mean longest interval 17.1 → 12.9 s. RED idle 33.85% → 38.08%, longest 13.1 → 16.9 s. RED pair 1 accounts for the direction of the pooled change. Parent A/A idle 42.47% → 44.28% in YELLOW and 42.91% → 32.62% in RED. An observed A/A swing is not an error bound.
* Twelve soldiers on each build were over 20 m from the leader at least once. No repeated or reversed recorded positioning claim within 2.5 m and 25 seconds. These counts exclude native path turns, reactive recrossings and peeks. Aggregate search wall time rose from 12 to 98 ms across all live missions. Peak 1 → 3 ms for a single position search. This excludes other decision work and has coarse clock resolution. In a separate fixed-point probe, ten searches past 40 nearer objects cost 2–3 ms each, checked 18 slots and priced two distant exposed trips negatively. A Cargo HQ supplied six of 13 slots. Actual building navigation, large battles and client frame pacing are open.

### Orders and other costs

* Thirty personal Move, edited waypoint and route controls kept the intended plan on each build, without a final STOP. Edits caught six candidate moves in flight and personal orders caught four. Mean gain 49.93 → 50.61 m, minimum 22.27 → 15.41 m. The stride control kept all 12 edited plans. Four moving together 20.56% → 21.20% (A/A 24.72% → 23.60%), east progress 34.05 → 36.44 m. Three of 72 soldiers per build advanced less than 5 m east. Brief interruptions in the rounded tracks rose from 68 to 79. Motion quality needs eyes on the ground.
* Contact Cover off produced zero pre-fire starts in nine assignments per build. Enabled starts 6 → 10 across nine assignments, holds 2 → 4, releases 9 → 9. Progress fell from 6.38 to 4.68 m. A separate instrumented comparison ab1-e6109eebefd0 against ccf0036 confirms the repricing could win in all three trials. Only one became a hold.
* In the separate RED ATTACK damage benchmark, west advanced 27.70 → 22.45 m. All three repeats were down by 2.95–7.15 m (A/A +1.75 m). West cover moves per soldier fell from 0.890 to 0.472 and arrivals from 0.612 to 0.278. West survivors fell from 32 to 28. An earlier candidate moved further in that comparison. Losing short responses and voluntarily leaving an adequate screen are serious costs. Compare the parent before adopting any of this.

## Handoff

Playtest only. The design can break the blind hold, including a free start, and allows choices that previously lost to call order. The long hop and the fallback to a bare end are the two highest-risk experiments. Look for an awkward straight run, a soldier standing in the open to shoot and a failure to recognise a new order. Prioritise RED, short walls, missing receivers, a second shutter, a mid-stride lock and a private order on hand-back. Try ordinary town terrain, player-led control, SP, hosted multiplayer, dedicated plus HC, Zeus and JIP. No human acceptance or recommendation to integrate.

On dev2 under `/home/ced/.codex/worktrees/voluntary_positioning_kestrel/bCombat/tmp/voluntary_positioning_kestrel/`, use `bCombat-voluntary-positioning-3186bef.zip`, `playtest/PLAYTEST.md`, `playtest/replay.html`, `bCombat-voluntary-evidence-3186bef.zip` and `SHA256SUMS`. The standalone viewer has parent controls, individual actors, time scrubbing and bookmarks for successes and misses. Read the evidence README for definitions, assignment and journey tables, analyzer and replay commands, all run IDs and retained adverse logs. Keep the gameplay pin for reproduction. The delivery tip adds the observer whitespace cleanup and this record.
