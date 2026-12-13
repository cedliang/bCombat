# What a stationary soldier could usefully do

[Research queue](README.md#current-gameplay-investigations) · [Decision roadmap · P4](../decision_roadmap.md#p4) · 14 December 2026 · In progress · Pinned baseline `c4c1926`

## Answer

**Provisional.** The repeatable loss so far is the second move after completion. The 6.35 m case needs a comparison with staying screened even on hold fire. Exposed members elsewhere benefited from Halt. In repeated short openings a legal alternative from here lost to a move. Sometimes the soldier still engaged from the new position. Controls are in progress.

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

## Basis for comparison

The [replay instructions and event key](probes/maintenance_decisions/README.md) give the exact launch commands, fixture revisions and analysis options. The original brief is in this file at `b37b44e`. The outcome definitions were recorded in `c0746ce` before comparison. The unit of replication is a **new mission**. Neither soldiers sharing a field nor repeated decisions by the same soldier are independent runs.

- **Verified build.** Separate clean runtime and harness at `c4c192626997d7969818e45b014b2ad421cff423`. No difference from `6d6039c` under `addons` or `tools`. Arma 3 2.22.154089 Stable Linux x64, CBA 3.20.0.261124, bCombat danger FSM, server owner 2. All scene actors and groups initially local, damage disabled. No humans or HC in the experimental missions.
- **Settings.** Unrestricted sides, Reveal and Hearing enabled, full detail (−1), cover mode 1, radius [40,25], direct hops on, default Contact Cover off, pursuit on, suppression fire on [1.5,4] s. Maintenance every 3 s plus work, base lull 6 s. Danger limit 1,250 m, −1 in the team fields. The arms change only Halt unless explicitly comparing initiative after warm-up. One worker, independent repeats, reversed order. No claims about production frequency from these arrangements.
- **Baseline checks.** HEMTT 1.22.0 check and build exited zero with the bundled wiki despite an offline update diagnostic. Harness self-test passed (108 files). Unmodified filtered run `12adaa32` passed 13/13 including HC locality. [Commands](probes/maintenance_decisions/README.md#set-up). No full suite, broad A/B or human playtest. Script diagnostics and calibration failures are separated below.

### Outcomes fixed before comparison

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

## Ordinary team lulls

Two independent fields per mission with four soldiers per side, the roles, interleaved tall and low cover, starting reveals and YELLOW permissions of `bench_lull/teams_200m_yellow`. Each traced mission gave 448 complete soldier-sweeps and 5,376 samples in 90 s. No partial decisions. A free halt needs no command, no move claim, no task and speed <0.5 m/s. STOP counts only a current move claim. ATTACK splits by absent/present move claim and includes moving or busy soldiers. These counts describe context. Permission requires further checks. Other includes MOVE and actors in tasks with no command.

| Mission | Halt | Free / STOP / ATTACK unowned + owned / other | Search / empty / offer / admitted | Rivals / affected / proven costly | Attempts (fire / burst / shift / blank) |
| --- | --- | --- | --- | --- | --- |
| `e899f65c` | On | 77 / 171 / 52 + 80 / 68 | 15 / 11 / 4 / 4 | 0 / 0 / 0, 1 uncertain | 8 (2 / 0 / 4 / 2) |
| `e566f584` | Off | 118 / 60 / 74 + 106 / 90 | Disabled | Unmeasured | 23 (4 / 1 / 9 / 9) |
| `d5723608` | Off | 61 / 136 / 82 + 63 / 106 | Disabled | Unmeasured | 16 (4 / 0 / 5 / 7) |
| `5bdd6f0f` | On | 45 / 205 / 64 + 84 / 50 | 14 / 10 / 4 / 3 | 0 / 0 / 0, 2 uncertain | 21 (6 / 0 / 5 / 10) |

| Mission | Screened idle / idle | Owned STOP idle | Primary / stationary | Stationary under owned STOP (task-free) / ATTACK | All shot events / end STOP |
| --- | --- | ---: | --- | --- | --- |
| `e899f65c` | 1,222 / 1,842 | 693 | 590 / 581 | 285 (107) / 194 | 590 / 8 |
| `e566f584` | 1,433 / 1,984 | 394 | 482 / 481 | 113 (33) / 182 | 483 / 7 |
| `6d2c34b0` off, plain | — | — | — | — | 561 / 6 |
| `d96246a0` on, plain | — | — | — | — | 477 / 11 |
| `d5723608` | 1,423 / 1,947 | 971 | 407 / 400 | 121 (24) / 116 | 408 / 5 |
| `5bdd6f0f` | 1,495 / 1,954 | 1,190 | 485 / 482 | 211 (91) / 212 | 486 / 9 |

Benchmark idle allows priority zero and requires COMBAT, perceived location within 400 m, speed <0.5 m/s and no shot for >3 s. It does not require a usable line. Crediting protection requires both heights blocked by fixture cover toward **all four** opponents. No inference about a soldier seeing all four. Idle and STOP overlap. Idle samples and shot events occur at different times. Plain endpoints reverse the first observed shot-count ordering. No estimate of benefit from mission totals.

**How far the evidence reaches.** Enabled, 48 and 49 actual group checks, 39 and 38 settled. Eight offers to eight distinct actors (four per mission), seven admissions, five holds and two abandonments. Five admissions had a stable quiet-clock veto. Two lacked seeded disposition. In `e899f65c` actor 10, even the minimum lull exceeded the 1.33 s since activity. In `5bdd6f0f` actor 6 there was no recent activity but no measured opening either. It moved 6.9 m and shot twice within 6 s. Keep both reconstructions unknown. The eighth offer lost the slot to an intervening task. The other 867 enabled decisions had no real search. The off missions had 896 unmeasured Halt geometries. No confirmed concurrent rivals or attributable losses among the tested team offers. This is a small denominator.

**Checks on the observer.** In table order, 15, 14, 14 and 15 unseeded predictions. On known checks without an admitted Halt, the exact agreements were 429/430, 434/434, 433/434 and 431/431. These include 49/51 positive predictions. All 1,465 same-frame comparisons with no intervening recorded event matched, including 24 positives. In `e899f65c` actor 8 the actual shift point differed by 0.022 m across a frame. In `d5723608` actor 15 a priority-two fire task arrived after a predicted Down opening and before initiative. Keep both discrepancies, even though the latter event explains the lost slot.

**Time and admission.** Empty results still spent 12 s. On 16 and 17 later enabled sweeps the same retry timestamp was live, speed low, movement permission present and no task or hold. Other guards could also veto. In `5bdd6f0f` two empty searches left initiative free on the very same sweep. Actor 3 under ATTACK got a Middle fire task at 5.30 s, refreshed by a reaction at 5.37 and shooting at 5.73. Actor 4 shifted at 50.41. Actor 10 instead found a 5.03 m point at 27.86. A priority-two reaction entered before dispatch. The move was refused at 27.90 and its timer stood. The owner correctly gave priority to the reaction.

In the four missions 10, 14, 9 and 15 priority-zero task requests inside the decision interval had 10, 14, 9 and 14 admissions. For 17 initiative fire or burst decisions, 14 had a full 6 s follow-up and nine saw a stationary primary shot within 1.5 m of the decision point. Three were cut short. A later shot can also come from native behaviour or a new task. In `d5723608` actors 2 and 7 both received initiative fire under ATTACK. Only actor 2 fired from there within 6 s.

Rejoin released on 8, 10, 10 and 6 sweeps. No recovery command. Three pursuit issues, all after a pre-check showing the quiet clock closed, before the command guard. In `d5723608` actor 12's sound scout issued a Move at 46.04 and expired at 66.85 with no further command from expiry. The scout, chase and reaction are separate from any preference between Halt and initiative.

**Working at a stop.** In `e899f65c` actor 4 made a blank initiative attempt at 1.47 s and was still on cooldown when Halt won at 5.11. A 4.42 m move from an already screened stop cost 1.10 s chest exposure. After holding at 8.05 it fired from STOP at 10.29 with no running task, then repeatedly. That is a possible benefit missing from the BLUE wall experiment. In the same mission actor 13 had a verified Down opening and an initiative fire task at 47.60. Stationary shots began at 48.47. Useful engagement from here exists too.

**A move that went nowhere.** Actor 9 had been firing under ATTACK up to 7.44 s. Its initiative clock was closed when Halt obtained a 4.18 m point at 8.71. The move began with `moveTo`, was given again at 11.89, occupied four further sweeps, reached only 0.13 m net displacement and spent 13.98 s chest-exposed. A fire task preempted it at 24.60. Later opening geometry was unmeasured while busy. This is an execution delay and a reason to examine continuation in a future travel study. It cannot prove a bad initial preference.

**An attempt changes the next decision.** Of ten observed sweeps across the four missions held back beyond a base lull after a blank attempt, two came in the same episode. In `e566f584` with Halt disabled, actor 13 under an incoming-fire STOP had neither opening nor burst at 27.81 s. A 6.10 s lull became 12.21. Even with no newer activity, 34.25 and 37.55 were blocked. At 40.86 it tried again and still had neither. Charging time without an action is real. The two skipped geometries remain unknown. No evidence here justifies removing the backoff.

## A short opening with no early sighting

The first 6 s opening on `02ca8dd` used a short BLUE lead-in after removing a shutter. At the first eligible sweep (0.30–0.43 s), the free, low-wall and RED actors had known targets but no dated sighting. The free actor and the one actually under ATTACK then fired. The next sweep saw a quiet-time veto. At 3.61 and 3.81 s in `f7f630e7` both started Halt moves despite that recent activity. Both were preempted by priority-one fire at 4.21 and 4.31, neither gained screening. No confirmed overlap with initiative. One of the two admissions crossed a frame after its final read, so count it as uncertain even though both reads show the quiet clock. For the free actor a later pursuit order at 9.82 preceded our replacement Move by about 2 s.

| Mission | Halt | Full sweeps | Known live agreements incl. attempts | Accepted Halt / rivals | Visible stationary shots in 6 s, free / low / ATTACK / Stop |
| --- | --- | ---: | --- | --- | --- |
| `f7f630e7` | On | 48 | 46/46 incl. 3 | 2 / 0 | 5 / 0 / 5 / 10 |
| `0f2151e4` | Off | 48 | 48/48 incl. 3 | 0 / unsearched | 7 / 0 / 6 / 6 |

In both missions the prone low-wall actor stayed screened, the external `doStop` actor stayed under STOP while shooting with both maintenance actions barred, and the RED actor really showed ATTACK. The replacement `doMove` at 12 s gave a matching plan, actual progress and a visit inside 1.5 m by 36 s for the free, low and Stop actors in both missions. The RED actor in both kept ATTACK with no confirmed matching Move or 3 m gain towards the goal. Do not count a request alone as a lost order. These are calibration trials. The timing failed to induce the intended rival.

### Longer lead-in

Give the same soldiers 8.5 s on BLUE standing with COVER locked, then enable COVER and request AUTO before YELLOW or RED. Swap the Stop lane for a wall behind the soldier. In `36be1c24` and `58a6d29b` all eight still had undated knowledge at the first sweep. The two RED actors initially had no command and reached ATTACK later. Both again lacked a matching replacement Move.

One later sweep did create the intended contest. In `36be1c24` actor 1, the low-wall soldier, could act at Middle from the same state at 3.477, after the combat checks and just before submission at 3.511. A 4 m destination passed the guards. Halt was admitted first. No initiative attempt followed. The hop started at 3.544, reached an owned STOP at 5.723 and a stationary shot from there had clear view to the attack target at 5.992 just before closure. In `58a6d29b` with Halt off the same role had a real Middle opening, an accepted initiative fire task at 3.565 and visible shots from its start at 4.731 and 5.531. Both saw ~1.83 s of screening from the initial prone interval. The delay to any useful shot was 1.26 s. **A choice changed without a demonstrated practical loss.** Both missions had 48 complete sweeps. Reconstruction agreed on 46/46 and 48/48 reached checks including 4 and 5 positive attempts. Two Halt admissions on, one rival. The other admission was after closure. The subsequent Move displaced the rear actor's live order and released the low actor's STOP for "new order". Both had a matching plan within 0.07 s, made 3 m progress within 2.68 s and visited the new goal. No hand-back command restored the old cover destination.

### Duration check

Predeclare a sensitivity check after the mixed 6 s results. Replicate the low barrier and the longer BLUE preparation in all four lanes. Give two actors 6 s and two 10 s before closure, then the same Move at 12 s. Reverse lane assignment and run order in new missions. Record all actors. Also separate actors meeting the following condition at the first sweep in [3,5) s, before knowing how the decision turns out. Require a free halt, ready within 1.5 m of the start, dated knowledge under 30 s and no earlier shot. Do not infer any rival for a disabled feature. Retain earlier reactions and missing stimuli outside that subset.

For enabled cases check the actual stationary offer, request and opening as before. Count useful shots before closure from here and from either position. Also count shots before 6 s in the long condition. Compare seconds of both-height protection from the decision to closure. Also report 6 s from the decision including any time the distant shutter screens both arms. Keep the original ≥2 s practical protection threshold. Long openings leave the shutter out for that entire interval when the sweep falls by 4 s. A delayed shot that still uses the opportunity must be distinguished from a lost short opening. Movements or clock effects after closure cannot explain the earlier decision.

## Calibration and exclusions

- Two development missions at `c0746ce` with uncommitted sampling overlays (`bb6852f4`, `236f2fb6`, digest prefixes `59ca641e41ec`, `65ea68990e0b`) showed four later orders and twelve protected members. The timer could enclose a scheduled frame. Excluded from timing and outcome tables.
- At `6821ca1`, `09036d2f` gave 4/4 second moves at 6.35 m and 0/4 at 8 m. `b224ce01` gave 12/12 sheltered and moving but four sustained returns. Some slots sampled just after departure. `482c7513` gave 442 complete sweeps, one partial, five Halt starts during the initiative clock, two holds and three abandonments. 175 stationary shots from an owned STOP. Both rays screened in 1,299/1,968 idle samples. These pilots preceded the final pre-request snapshot. Later comparisons sample every slot before the order.
- `48bd0e15` at `05fa4a7` passed its mission assertions but wrote an unquoted SQF side. The reader rejected the entire record, the second arm never ran and both arms were relaunched at `02ca8dd` using a numeric knowledge projection.

## Resume

Whole team batch complete. Reverse pair in `ready2` at `b44156f` again showed real Middle alternatives. Off `79cd6b73` fired at 4.60 and 5.40, on `f2b94d5e` admitted the move in the same frame at 3.37 and lost the opening (hold at closure, zero shots). Cost has split 1/2 so far. Keep the original 6 s threshold and distinguish any visible opportunity used at either location from an action at the start. At the same fixture run two more on/off pairs in opposite order, plain endpoints and two reversed pairs with initiative off. Compare one feature at a time, report failures to stimulate, preserve any use of the opening at the new position. Commands for `ready3` in the replay guide. Plain `ff494c8d` showed a later hold for the low barrier with no shot at closure. Plain `5280c915` had a shot with Halt off. A third enabled trace `433c970c` lost another opening. Next check `watch` at `849533b` for sensitivity, adding a mission watch released at time zero to focus the BLUE lead-in. Use `low` and `lowRev` on the duration-check commit to test whether a longer opening simply delays uptake. Cross on/off, controls with initiative disabled and plain endpoints. Keep the verified pre-order protection and departure results above. Candidate `/tmp/bcombat-maintenance-c4c1926`, detached fixture `/tmp/bcombat-maintenance-fixture`, raw logs `/tmp/bcombat-maintenance-data`. No runtime changes. Use the linked replay guide and newest report reader from the candidate root.
