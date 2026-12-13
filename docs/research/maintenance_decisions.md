# What a stationary soldier could usefully do

[Research queue](README.md#current-gameplay-investigations) · [Decision roadmap · P4](../decision_roadmap.md#p4) · 14 December 2026 · In progress · Pinned baseline `c4c1926`

## Answer

**Testing on the P2 candidate.** Establish whether competing choices during the same maintenance sweep justify a common comparison. A narrower problem with the value of staying put, or no actionable problem, would also settle the question.

## Question and scope

After finishing a Move behind a wall, a soldier is still screened. Does another short move improve anything? When a stationary soldier can act from here, does an earlier request prevent a better outcome? Distinguish these explanations.

| Possible explanation | What would distinguish it |
| --- | --- |
| Current shelter is undervalued | A second move starts despite sustained screening here, with little gain in protection or opportunity. This can happen even with no other initiative option. |
| Call order decides between actions | Two mutually exclusive plans are independently feasible from the same state. The first consumes a resource or changes a timer. A controlled comparison shows a real cost to losing the second. |
| Waiting or moving already serves the order | No useful rival exists, the soldier is protected or active, or native travel resumes unaided. |
| A different system is responsible | A recovery command, scout, new order, owner release, event or previously queued task explains the transition before either choice. |

Keep the scope to individual soldiers, ordinary Halt Cover and initiative. Observe search, recovery and other calls where they compete. Preserve the default Contact Cover setting. No new policy, scoring weights, movement controller, production edits or changes to registered tests. Keep changes in this report, its queue row and optional reproducible fixtures under `docs/research/probes/maintenance_decisions/`.

## Prior evidence

- The [second move after an order](../plans/direct_hop_smoothness.md#a-second-move-after-an-order) occurred with both travel methods. That trace identifies a trigger. It does not measure whether moving was worthwhile.
- [Native formation](native_formation.md#stops-and-protection) shows both spontaneous resumption and useful protection from scripted behaviour. A moving slot can meet a stationary member. The loaded comparison changed several things at once.
- P2's [lull observations](https://github.com/cedliang/bCombat/blob/c4c192626997d7969818e45b014b2ad421cff423/docs/plans/perceived_evidence.md#what-happens-outside-the-isolated-corner) on an earlier candidate found more idle time with knowledge alongside less exposure. [Later measurements](https://github.com/cedliang/bCombat/blob/c4c192626997d7969818e45b014b2ad421cff423/docs/plans/perceived_evidence.md#recovery-and-uncertainty) distinguish member travel from a slot returning. Neither result quantifies missed choices.

## Reproduction plan

1. **Isolate.** Start the report branch from the master commit containing this brief. Fetch `origin/codex/perceived_evidence_impl` if necessary. Use a separate disposable checkout pinned to `c4c192626997d7969818e45b014b2ad421cff423` for gameplay and harness. Verify `git diff 6d6039c HEAD -- addons tools` is empty there before instrumentation. Pin your fixture separately. Use the [testing skill](../../.agents/skills/bcombat-testing/SKILL.md) and [test guide](../../tools/AGENTS.md). Run baseline checks, then opt-in mission instrumentation with one worker. Keep the v1.25 [replay runner](probes/README.md#reproduction) and its baseline checks intact. Do not run heavy trials alongside another timing run.
2. **Map one real sweep.** Trace `maintenance_tick` on that checkout from hand-back and scout expiry through recovery, pursuit, combat actions, halt, contact and initiative. Record eligibility at the first relevant decision, then what actually ran. Mark later alternatives unknown if the first call destroyed the evidence. Distinguish a permission, a feasible option with a real destination or opening, a task request, an accepted task and an outcome.
3. **Keep observation passive.** Never call live `*_try` functions a second time to discover eligibility. `group_halt_state` can advance an epoch, `halt_try` writes `bcombat_halt_next` before finding a spot, and `initiative_try` records an attempt before securing a task. Trace these writes in normal execution. For alternatives use copied inputs and pure checks. Validate any reconstruction on cases that reach the real check. Count unmeasured geometry as unknown. Avoid extra random draws, reservations, cooldowns or commands. Compare observed and uninstrumented controls.
4. **Reproduce the wall case.** Adapt `ordered_move_past_shelter_pass` with goals 6.35 m and 8 m behind the wall. Verify initial order, arrival and screening before classifying a second move. Compare Halt Cover on/off at identical full detail. Add an exposed start with useful nearby protection as a positive control. Keep the same hop setting in each pair. Observe the leader leaving and members following. The passive `bench_halt_cover` setup can test shelter and release but its hold-fire restriction rules out an initiative comparison.
5. **Test real overlap.** Use a permitted, active group in `bench_lull/teams_200m_yellow` or an equivalent isolated scene. Separate a free halt, a bCombat-owned cover stop, an engine ATTACK pause and a mission Stop. Include a new Move. Count cases where useful activity here and relocation are both feasible. Check whether an earlier request or refusal changes the next opportunity. If overlap is credible, vary only the competing feature in a disposable control. An on/off difference alone cannot prove a ranking error.

## Results to record

Before comparing arms, choose the observation window, practical effect and primary measure for each question. Record refs, actual RPT build, CBA, settings, roles, sampling, exact reproduction steps and observer overhead. Use [independent missions and same-build controls](benchmark_reliability.md#implications). Retain misses, failed stimuli, uncertainty and censored episodes separately.

- Count valid completed orders, second claims, opportunities with two feasible rivals, affected choices and costly switches per mission. Give denominators, including unknowns. Show one trace of each mechanism found and a case the existing behaviour gets right.
- Measure protection here, exposure during any move, time to actual benefit, useful activity and response when the leader leaves. Track member displacement against a fixed point separately from leader and slot changes. Reuse the candidate's `bench/recovery.sqf` definitions where suitable. A slot return, expiring claim or task admission alone cannot establish success.

## Stop and hand off

Recommend the smallest supported next step for the planner. Distinguish improving the stay comparison, combining a demonstrated pair of rivals, an ownership defect and leaving behaviour alone. Stop when a fresh repeat and the contrasting control support the distinction, or name the missing observation if they cannot. Do not expand into P2 fixes or P3 contact selection. Flag which decisive cases will need replay if those paths change.

## Protocol before comparison

- Research base `b37b44ea379ea867257c49a154ea3fde701d4f59`. Separate clean gameplay and harness checkout `c4c192626997d7969818e45b014b2ad421cff423`. Empty diff from `6d6039c` for `addons tools`. Linux dedicated server, local AI. One fresh mission at a time. Record the actual build from the RPT. Keep default hops on, Contact Cover off, full detail in both arms. Keep pilot observations separate. Use reversed launch order and independent repeats. Count missions as replications and give within-mission denominators.
- **Screened order.** From the scripted pass, observe 36 s. Require a readable matching initial MOVE, a reactive move and resumption of the order, a visit within 1.5 m, then ready, quiet command and screening. Record earlier interruptions, near misses and late arrivals separately. Primary cost is leaving the completed goal by ≥3 m on an actual second Halt claim with no material protection or engagement gain. Require ≥3 s prior continuous screening and ≥6 s follow-up for that classification. Count shorter histories separately. Compare against Halt disabled. Protection is the benchmark chest ray, checked against head and wall identity. A difference of ≥2 screened seconds over 6 s, or use of a new opening, merits examination. Close cover alone is not a gain by this measure.
- **Exposed group.** Observe 24 s before leader Move then 30 s. Primary gain is ≥3 s more protection per member from 10–24 s, plus latency to a 3 s screen, exposure in transit and response after departure. Distinguish an owner release from ≥3 m member displacement and sustained return (formation plan, within 3 m for 3 s). Record delays of ≥3 s, slot, leader and member displacement separately.
- **Active choice.** Start with 90 s YELLOW volleys at 200 m. Count each soldier at each real sweep, also unique soldiers and missions. A concrete relocation plus a permitted, open stationary action in the same unchanged state is the primary overlap. Trace attempted, accepted and physically realised choices separately. Keep a possible shift or burst distinct from an aimed opening. For controlled conflicts look for a lost stationary action with ≥3 s delay or loss through a finite opening, weighed against ≥2 s extra protection within 6 s. Compare only one competing feature at a time. Report both benefits and costs. No causal conclusion from changing total idle time or counting shots alone. Contrast owned and external Stop, ATTACK, free halt and a new Move. Mark interruptions and unknown geometry explicitly.

## Sweep map on the candidate

The scheduled `maintenance_tick` refreshes focus before the AI gate. For eligible locals it heals a stale inhibit, applies skills, tries rejoin on a move claim without a task and expires the scout. A release in that rejoin skips recovery and pursuit this sweep. Scout expiry itself only tidies the timer. In AI-led COMBAT the tick snapshots the move claim and nearest enemy. It checks search freedom **before** recovery, then attempts pursuit with its own guards. The leader purges reservations. Combat actions may request a throw or release a weak stance. Then Halt, opt-in Contact (successful move skips the rest) and initiative follow. Neither the cached hold flag nor an empty task slot proves current freedom.

`group_halt_state` writes the leader's settle clock and waypoint epoch. Passing the halt guards through the leash writes `bcombat_halt_next` (+12 s) **before** search. The destination-only call can return nothing or fail a travel bound. A successful initiation requests priority zero, reserves and can block an initiative action immediately. Initiative can act from an owned STOP or a silent ATTACK but cannot shift from either. It seeds disposition lazily, checks quiet time and knowledge, writes the attempt before finding an opening, then tests fire here, burst versus shift and possible RED hand-back. A blank attempt can increase backoff. End of task also resets the quiet clock. Owner and command logs plus measured outcomes must distinguish these cases.

## A second move with no new protection

The 36 s order experiment distinguishes losing a live order from leaving a **completed** one. All 32 traced actors had the specified Move with a matching planned point, a reactive claim, a prior-order hand-back, actual renewed travel toward that point, a visit inside 1.5 m and then a screened, ready stop with an empty command. No lost stimuli, unknown geometry at a second claim, censoring, scouts or recovery orders here. BLUE excludes initiative. Each mission has four soldiers at each distance. Travel is claim to hold, error is mean distance to the original goal at 36 s.

| Mission, in launch order | Halt | Completed at 6.35 / 8 m | Second moves at 6.35 / 8 m | Costly / second | Travel s | Error m, 6.35 / 8 |
| --- | --- | --- | --- | --- | --- | --- |
| `810fabf4` | On | 4 / 4 | 4 / 0 | 4/4 | 2.41 | 4.05 / 0.25 |
| `1d0081ed` | Off | 4 / 4 | 0 / 0 | — | — | 0.65 / 0.20 |
| `4ed45981` | Off, endpoints | — | 0 / 0 | — | — | All eight inside 1.5 m |
| `ddd7a724` | On, endpoints | — | 4 / 0 | — | — | Only the four at 8 m inside 1.5 m |
| `f83d2576` | Off | 4 / 4 | 0 / 0 | — | — | 0.62 / 0.31 |
| `e32708b9` | On | 4 / 4 | 4 / 0 | 4/4 | 2.55 | 4.32 / 0.27 |

Both heights hit the wall in every sample from completion onwards, including every move and all eight 6 s follow-ups. Each switch began at least 3.97 s after a verified completion, displaced the soldier ≥3 m from both claim and goal (mean maximum displacement from claim 4.68 m) and ended in a new hold. A closer obstruction was the only observed protection change. The 8 m order was a **negative** result here despite earlier reproductions. All eight enabled searches at that distance found no candidate. All eight still consumed the 12 s retry. The leader's 6 m search leash centres on where the leader actually stops, so nominal goal distance alone cannot identify an offer.

In `810fabf4` actor 0 the prior Move resumed at 11.08 s ("threat lost"), completion was verified at 21.71, the first settled check succeeded at 27.35 and search returned a 5.83 m destination. The perceived low ray met the wall 6.56 m away. `close_cover_probe` did not count it (3 m rule with terrain and house exceptions). Both independent rays hit the wall. Priority zero admitted at 27.38, the hop started at 27.48, STOP at 29.90. No missed initiative was required. In the same mission actor 1 at 8 m spent the search timer and stayed screened.

This identifies a missing comparison between current and destination protection. It does not establish equal safety against a changed bearing, posture or incoming event. The existing check for *nearby* cover has uses in arrival and travel. A global expansion of its radius would affect unrelated decisions.

## Where leaving the slot helped

Four groups per mission, 12 non-leaders, all initially exposed. At 24 s only the leader received an individual `doMove` 40 m south, as in `bench_halt_cover`. Screen is mean seconds in 10–24 with the wall blocking both independent lines. Net distances (m) use separate fixed departure points for the soldier, group leader and slot. Travel counts ≥3 m displacement at any point after the order. South counts ≥3 m net south at 54 s. A return first needs an excursion beyond 3 m, then a native formation plan within 3 m for 3 s. Walk adds ≥3 m net member displacement since excursion. A member can walk sideways into the footprint of a temporary formation, or follow for some distance and never catch up.

| Mission | Halt | Screen s | Claims / holds / releases | Travel / south | Member / leader / slot m | Away / return / walk |
| --- | --- | ---: | --- | --- | --- | --- |
| `064a1eab` | Off | 0 | 0 / 0 / 0 | 2 / 0 | 0.71 / 31.73 / 7.68 | 5 / 2 / 2 |
| `c8a26ad9` | On | 14 | 12 / 12 / 12 | 12 / 12 | 12.83 / 26.72 / 23.21 | 12 / 3 / 3 |
| `97cf8526` | On | 14 | 12 / 12 / 12 | 12 / 12 | 13.31 / 35.20 / 27.67 | 12 / 4 / 4 |
| `3c15c441` | Off | 0 | 0 / 0 / 0 | 4 / 0 | 1.25 / 34.79 / 7.62 | 5 / 4 / 4 |

Enabled soldiers spent 4.83 and 5.05 s exposed in transit on average. A 3 s continuous screen was established at 10.20 and 10.45 s. Everyone stayed screened to departure. Every hold released for "squad moving" with `doFollow anchor` (mean 1.35 and 1.42 s after the order). First measured 3 m travel averaged 4.13 and 4.00 s. Some went north first. The two endpoint controls (`6bff46e0` on, `a6c40956` off, between pairs) also had 12 and zero screened members at departure, 12 and zero advancing south. No residual STOP at 54 s.

**A real delay.** In `c8a26ad9` actor 3 claimed at 1.91 s, held at 6.48 and released at 25.24. It moved, then stayed below 0.3 m/s at 30.78–51.17 with MOVE and FORMATION PLANNED. Its north coordinate relative to the start changed from −11.73 to −11.72 m, the leader's from −0.88 to −37.69 and the slot's from −2.02 to −15.94. At 52.82 the member was at −14.97 without a new scripted issue. It never achieved sustained return. Counting the first such pause ≥3 s per member under the original leader, ten resumed ≥3 m south on each enabled run. Two per run lacked the observation by cutoff. A native pause need not be a lost order or a missing choice.

Off, all eight leaders did move, but nine of twelve members per mission finished under a different `formLeader` than the group leader. Six total counted as walks back, **none** gained 3 m south. Two pauses per off run under the original leader were censored. There were no recovery or chase issues in either arm. This fixture combines useful protection with an explicit follow on release. The off arm has no matching follow. It cannot establish a better group-Move policy.

### Change only the type of departure

Replace the leader's individual command with a MOVE waypoint at the same place and time. All 16 leaders had a matching plan and moved at least 23 m south. All groups kept their original formation leaders at the end. The shelter contrast repeated (14 versus 0 s, 12/12 versus 0/12 holds, 12/12 releases when held). Enabled travel before shelter cost 5.00 and 5.02 exposed seconds, with a sustained screen confirmed at 10.60 and 10.56 s. All 48 members travelled ≥3 m after departure. No new recovery, pursuit, task or claim explained the subsequent delays. No residual STOP.

| Mission | Halt | Member / leader / slot m | Net south ≥3 m | Time to 3 m south, successes | Away / return / walk | Resumed / observed pauses |
| --- | --- | --- | --- | --- | --- | --- |
| `8e17b94b` | On | 8.94 / 31.17 / 24.27 | 8/12 | 21.79 s | 12 / 5 / 4 | 11/12 |
| `9f08c2af` | Off | 18.26 / 24.06 / 26.05 | 11/12 | 15.36 s | 12 / 1 / 1 | 12/12 |
| `57ca97c5` | Off | 16.25 / 24.25 / 24.73 | 12/12 | 13.85 s | 12 / 0 / 0 | 12/12 |
| `53bafe2c` | On | 8.08 / 31.00 / 22.93 | 11/12 | 23.39 s | 12 / 4 / 3 | 12/12 |

The 24 enabled members took their first 3 m step in a northerly direction. They also started 6.1 m farther south. An exploratory check corrects for that advantage. At 54 s, 8 and 11 enabled members had crossed a common line 9 m south of the original formation, compared with 9 and 11 disabled. Times to cross among successes were 21.79 and 23.37 versus 22.44 and 22.21 s. The first contrast overstates a journey delay. Final separation from the leader still averaged ~19 m on versus ~10 m off, with different leader travel. The original protection gain stands. There is no basis here for adding a recovery command on a timer.

A pause can end without carrying a soldier beyond the departure point. In `8e17b94b` actor 3 went north from −6.1 to −2.1, paused 5.18 s, regained 3 m south from that pause by 38.35 s, then ended at −5.5. Actor 15 was still short after a 23 s pause when observation ended. The latter is censored. In `9f08c2af` actor 11 paused 16.40 s without a previous hold, then gained 3 m from the pause by 53.49 s. Neither release nor a formation plan guaranteed progress.

## A short opening with no early sighting

The first 6 s opening on `02ca8dd` used a short BLUE lead-in after removing a shutter. At the first eligible sweep (0.30–0.43 s), the free, low-wall and RED actors had known targets but no dated sighting. The free actor and the one actually under ATTACK then fired. The next sweep saw a quiet-time veto. At 3.61 and 3.81 s in `f7f630e7` both started Halt moves despite that recent activity. Both were preempted by priority-one fire at 4.21 and 4.31, neither gained screening. No overlap with initiative. For the free actor a later pursuit order at 9.82 preceded our replacement Move by about 2 s.

| Mission | Halt | Full sweeps | Known live agreements incl. attempts | Accepted Halt / rivals | Visible stationary shots in 6 s, free / low / ATTACK / Stop |
| --- | --- | ---: | --- | --- | --- |
| `f7f630e7` | On | 48 | 46/46 incl. 3 | 2 / 0 | 5 / 0 / 5 / 10 |
| `0f2151e4` | Off | 48 | 48/48 incl. 3 | 0 / unsearched | 7 / 0 / 6 / 6 |

In both missions the prone low-wall actor stayed screened, the external `doStop` actor stayed under STOP while shooting with both maintenance actions barred, and the RED actor really showed ATTACK. The replacement `doMove` at 12 s gave a matching plan, actual progress and a visit inside 1.5 m by 36 s for the free, low and Stop actors in both missions. The RED actor in both kept ATTACK with no confirmed matching Move or 3 m gain towards the goal. Do not count a request alone as a lost order. These are calibration trials. The timing failed to induce the intended rival.

### Longer lead-in

Give the same soldiers 8.5 s on BLUE standing with COVER locked, then enable COVER and request AUTO before YELLOW or RED. Swap the Stop lane for a wall behind the soldier. In `36be1c24` and `58a6d29b` all eight still had undated knowledge at the first sweep. The two RED actors initially had no command and reached ATTACK later. Both again lacked a matching replacement Move.

One later sweep did create the intended contest. In `36be1c24` actor 1, the low-wall soldier, could act at Middle from the same state at 3.477, after the combat checks and just before submission at 3.511. A 4 m destination passed the guards. Halt was admitted first. No initiative attempt followed. The hop started at 3.544, reached an owned STOP at 5.723 and a stationary shot from there had clear view to the attack target at 5.992 just before closure. In `58a6d29b` with Halt off the same role had a real Middle opening, an accepted initiative fire task at 3.565 and visible shots from its start at 4.731 and 5.531. Both saw ~1.83 s of screening from the initial prone interval. The delay to any useful shot was 1.26 s. **A choice changed without a demonstrated practical loss.** Both missions had 48 complete sweeps. Reconstruction agreed on 46/46 and 48/48 reached checks including 4 and 5 positive attempts. Two Halt admissions on, one rival. The other admission was after closure. The subsequent Move displaced the rear actor's live order and released the low actor's STOP for "new order". Both had a matching plan within 0.07 s, made 3 m progress within 2.68 s and visited the new goal. No hand-back command restored the old cover destination.

## Resume

Pinned checkouts verified. HEMTT 1.22.0 check and build exited zero using the bundled wiki despite the offline update diagnostic. Harness self-test passed (108 files). Targeted unmodified run `12adaa32` passed 13/13 including HC locality, zero parser script errors. The Linux pre-init `a3_characters_f` warning is allowlisted. Command from candidate root after build follows.

```sh
python3 tools/run_tests.py --no-build --hc -j 1 -k test_settings_init,test_hc_locality,test_halt_,test_cover_hold,test_initiative,test_ownership_fight,test_recovery_measurements --timeout 900 --save-log /tmp/bcombat-maintenance-data/stock.rpt
```

First sampling-only pilot `bb6852f4` on 2.22.154089 Linux x64, CBA 3.20.0.261124. All eight readable starts, four later Halt moves (all 6.35 m). The timer around a scheduled block could include a frame, so subsequent timings enclose only the unscheduled sample. Do not pool calibration with confirmation. The group pilot `236f2fb6` gave 12/12 protected members with later motion. Trace fixture `6821ca1` reproduced four second moves from eight completed orders in `09036d2f` (4/4 at 6.35, 0/4 at 8). All four screened throughout, mean 4.43 m maximum net displacement over 6 s, mean 2.47 s to hold. In `b224ce01` all twelve initially exposed members took cover, released and moved, but only four had a sustained formation return by 54 s. The group pilot sampled some slots just after their leader was commanded. The comparison samples all before the command. Add a pre-request read after the actual search to catch elapsed frames. Pilot `482c7513` on the same revision had 442 complete choices (one truncated) across the 16 actors in two 200 m fields. Five accepted Halt requests, all five inside the initiative clock gate, two holds, three abandonments. 175 primary shots from an owned STOP, and 1,299/1,968 idle samples behind fixture geometry at both heights. This rules out interpreting raw idle as a count of missed choices. The pilot lacked a final pre-request read. Wall comparison complete on `fc44d4f`. The same fixture is frozen in `/tmp/bcombat-maintenance-fixture` for group and active repeats. Individual departure comparison complete. In the first Halt-off control (`064a1eab`), only 2/12 members displaced 3 m. The leader's `doMove` gave the members no group waypoint. Some followed temporary formation leaders. Repeat with only the departure changed to a mission MOVE waypoint, no new task or order issued to individual members. Compare southward gain ≥3 m in 30 s and resumes of ≥3 m after at least 3 s still without claims. Keep the two order types separate. The first separate window pilot `48bd0e15` on `05fa4a7` passed mission assertions but logged raw side EAST outside JSON. The reader rejected the entire mission and the off run never started. Use the knowledge projection in the record and rerun both arms. In the first enabled group trace (`c8a26ad9`), 12/12 screened throughout 10–24 s, 12 releases, 12 moved, three sustained returns. Endpoint controls (`6bff46e0`, `a6c40956`) gave 12/12 versus 0/12 screened and advancing south ≥3 m after the individual leader order. Reverse pair complete. Window calibration complete at `02ca8dd` in `opening2`. Waypoint pairs complete in `route`. Calibration `b44156f` complete in `ready1`. Team fields running serially (`lull`, fixture `fc44d4f`, trace on/off, endpoints off/on, trace off/on). Next repeat the low-wall conflict in reverse order and test `watch`, which adds a mission watch during preparation, released at time zero. Preserve all earlier pilots regardless of how well the stimulus works. Give the soldiers about 8.5 s to acquire real sight on BLUE, COVER disabled and standing. Restore COVER and AUTO at the start of a 6 s permitted opening. Keep free, low and ATTACK, replace Stop with an alternate wall behind the soldier, record the same outcomes and count any failure to establish sight, freedom or an actual request. This is a deliberately aligned competition test, never a frequency estimate. To distinguish initiative from native response in a demonstrated collision, also switch off only initiative after natural warm-up, holding the Halt arm fixed. A separate controlled 6 s opening tests free YELLOW side and low shelter, a requested RED attack and an external Stop. A replacement Move at 12 s has until 36 s. Count achieved commands, opening shots and movement, including when a stimulus fails. Run `python3 -B "$p/launch.py" "$out" wall_on_trace` from the disposable root, with `p` the absolute path to [the fixture](probes/maintenance_decisions/) on the research branch and `out` a new directory. Scratch logs in `/tmp/bcombat-maintenance-data`, disposable checkout `/tmp/bcombat-maintenance-c4c1926`.
