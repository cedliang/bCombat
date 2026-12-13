# What a stationary soldier could usefully do

[Research queue](README.md#current-gameplay-investigations) · [Decision roadmap · P4](../decision_roadmap.md#p4) · 14 December 2026 · Complete · Pinned baseline `c4c1926`

## Answer

**Compare an ordinary Halt Cover destination with what the soldier can do here.** The strongest evidence comes from [a completed Move](#a-second-move-with-no-new-protection). On hold fire, eight of eight enabled soldiers moved away from their destination 6.35 m behind the wall despite uninterrupted protection. None of eight did with Halt disabled. At 8 m the actual searches returned nothing. [Exposed members](#where-leaving-the-slot-helped) gained the full 14 measured seconds of protection in both departure tests. Preserve that benefit.

There is also a [specific conflict](#an-actual-choice-between-acting-here-and-relocating). In [seven verified conflicts](#how-many-decisions-really-had-two-options) across seven controlled missions, the soldier could engage here or make an eligible move. The move took the task slot first every time. Two soldiers missed the opening entirely. Five used it from the new STOP. In the original four pairs, low-wall controls with Halt disabled all acted from here. Native activity sometimes sufficed. [Team fights](#ordinary-team-lulls) supplied just eight real offers, no confirmed conflict and three uncertain cases. These tests establish a mechanism and a cost in a constructed case. They give no field rate or general preference for acting over waiting.

An [idle check](#what-happened-after-an-idle-check) often caught useful behaviour. In 613 task-free idle checks, 107 were followed by a stationary shot within 3 s, and 263 by a quiet screened wait. On the group MOVE, 47 of 48 members gained 3 m south from a pause without another scripted issue. Some still ended short of the departure point.

For [architectural review](#architectural-review), start with the value of remaining here. Include the demonstrated stationary action when it shares the decision, once it can be valued on the same terms. Keep other maintenance actions separate. The [replacement order trials](#an-attack-can-conceal-the-order-state) gave no demonstrated owner defect. Recheck the decisive cases after P3.

## Question and scope

After finishing a Move behind a wall, a soldier is still screened. Does another short move improve anything? When a stationary soldier can act from here, does an earlier request prevent a better outcome? Distinguish these explanations.

| Possible explanation | What would distinguish it |
| --- | --- |
| Current shelter is undervalued | A second move starts despite sustained screening here, with little gain in protection or opportunity. This can happen even with no other initiative option. |
| Call order decides between actions | Two mutually exclusive plans are independently feasible from the same state. The first consumes a resource or changes a timer. A controlled comparison shows a real cost to losing the second. |
| Waiting or moving already serves the order | No useful rival exists, the soldier is protected or active, or native travel resumes unaided. |
| A different system is responsible | A recovery command, scout, new order, owner release, event or previously queued task explains the transition before either choice. |

The study covers individual soldiers, ordinary Halt Cover and initiative. It traces earlier actions that could close the decision. Contact Cover stayed at its default. The only changes are research records and opt-in mission fixtures.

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

### Sampling and observer cost

All scene coordinates are metres east and north. The wall and group controls use `BCB_prepPassive` (BLUE, COMBAT, AUTOCOMBAT disabled) with stationary, unarmed opponents. In active openings the opponents remain passive. In the team fields both sides act. At each poll take the first FIRE/GEOM intersection from each opponent's eye to the benchmark torso (1 m above the unit, 0.35 m prone) and separately to the actual eye. Require the scene wall at both heights from every opponent unless specified. Use chest exposure for travel. These physical checks cannot measure safety across other bearings or establish what the actor knew. Durations hold the last observation to the next sample, clipped to the window. A sustained condition requires consecutive observations spanning the interval. Event times use the simulation clock.

The mission buffers events and emits them after observation. The table gives the range of mission means and the largest single cost, in ms of `diag_tickTime` (roughly 1 ms resolution). A poll covers the whole scene. A decision read covers one actor at one observation point. The reads and polls run unscheduled. The enclosing sweep may span frames. These are **partial** costs. They exclude wrapper and event overhead, log output and any downstream scheduling effects.

| Traced scene | Missions | Target poll / largest gap s | Polls per mission | Poll mean / peak ms | Decision read mean / peak ms |
| --- | ---: | --- | --- | --- | --- |
| Order | 4 | 0.10 / 0.167 | 322–328 | 1.89–2.04 / 4 | 0.22–0.27 / 2 |
| Both departures | 8 | 0.20 / 0.299 | 249–258 | 2.49–2.87 / 12 | 0.21–0.27 / 2 |
| Teams | 4 | 0.25 / 0.331 | 336 | 3.86–4.52 / 21 | 0.24–0.26 / 3 |
| All opening and withdrawal trials | 32 | 0.10 / 0.200 | 312–327 | 1.14–1.67 / 3 | 0.16–0.37 / 5 |

Plain controls use the same binary, placement, stimuli, isolation checks, benchmark shot counter in active scenes, endpoint states and rolling owner log. They omit the sweep overlay, recurring polls and detailed shot listener. Their endpoints test whether the effect survives removing the observer. The order and shelter contrasts did. The active outcomes varied. The trials cannot isolate observer effects on individual timings or reproduce an identical random stream.

## Sweep map on the candidate

On the candidate, `addons/main/lib/maintenance.sqf` runs `maintenance_tick` on local units. It can initialise a missed spawn and refreshes focus before the AI gate. For eligible locals it heals a stale inhibit, applies skills, tries rejoin on a move claim without a task and expires the scout. A release in that rejoin skips recovery and pursuit this sweep. Scout expiry itself only tidies the timer. In AI-led COMBAT the tick snapshots the move claim and nearest enemy. It checks search freedom **before** recovery, then attempts pursuit with its own guards. The leader purges reservations. Combat actions may request a throw or release a weak stance. Then come `halt_try`, opt-in Contact (skipped after hand-back, a successful move skips the rest) and `initiative_try`. Neither the cached hold flag nor an empty task slot proves current freedom.

`group_halt_state` writes the leader's settle clock and waypoint epoch. Passing the halt guards through the leash writes `bcombat_halt_next` (+12 s) **before** search. The destination-only call can return nothing or fail a travel bound. A successful initiation requests priority zero, reserves and can block an initiative action immediately. Initiative can act from an owned STOP or a silent ATTACK but cannot shift from either. It seeds disposition lazily, checks quiet time and knowledge, writes the attempt before finding an opening, then tests fire here, burst versus shift and possible RED hand-back. A blank attempt can increase backoff. End of task also resets the quiet clock. In `task.sqf`, `task_set` checks AI eligibility, permission to fire and ignored targets for the stationary request. It rechecks the destination for a move. With no existing task to refresh, both must pass the owner check. These fire conditions were covered by the independent guard, target, task and grenade checks. Owner and command logs plus measured outcomes must distinguish these cases.

### What the observer can prove

The [mission overlay](probes/maintenance_decisions/observe.py) reads the pinned source. It records the actual settled check, search, timer values, pre-dispatch state, unscheduled task result, owner transitions, recovery and pursuit commands, initiative write and geometry. It never reruns a live proposal. The read-only initiative check extracts the candidate's guards and geometry, reads existing disposition, copies the attempt state, filters reservations privately and omits cache writes. Missing disposition or grenade state that could mutate on read stays unknown. No additional random draw, reservation or command. The perception read is separate from observer-only measurements of physical protection.

Three snapshots bracket recovery and pursuit, combat actions, and the real destination search. Require unchanged command and readiness, owner, cached claim, nearest ID and reconstructed action (including target, posture, direct view and burst availability), <0.3 m drift, no intervening issue, shot, task, transition or hand-back, and unchanged ownership at a request in the final snapshot's frame. Count changing or incomplete evidence as uncertain. A stationary rival needs a real legal Halt destination and a feasible opening or burst. A shift needs a measured point. Affected means the admission then precluded the stationary attempt. Score practical cost only against a repeat and a one-feature contrast.

For validation compare the last pre-Halt prediction to the real initiative write, target, opening, burst test, checked shift point and result when no Halt was admitted. Keep cross-frame mismatches. Clock and permission vetoes alone cannot validate geometry. The first read after hand-back can disagree with the later eligibility. Never infer a destination when the search was skipped.

## A second move with no new protection

Eight single-soldier groups per mission. Relative to the stone wall at (0,0), start at (1.8,2), opponent at (0,19), ordered point at (1.8,−6.35) or (1.8,−8). After checking the planned Move, trigger `BCB_closePass`, including its benchmark suppression timestamp reset. This is a scripted event.

The 36 s order experiment distinguishes losing a live order from leaving a **completed** one. All 32 traced actors had the specified Move with a matching planned point, a reactive claim, a prior-order hand-back, actual renewed travel toward that point, a visit inside 1.5 m and then a screened, ready stop with an empty command. Each mission logged seven hand-backs for “threat lost” and one for “order resumed”. Each actor gained >3 m towards the goal after hand-back. No lost stimuli, unknown geometry at a second claim, censoring, scouts or recovery orders here. BLUE excludes initiative. Each mission has four soldiers at each distance. Travel is claim to hold, error is mean distance to the original goal at 36 s.

| Mission, in launch order | Halt | Completed at 6.35 / 8 m | Second moves at 6.35 / 8 m | Costly / second | Travel s | Error m, 6.35 / 8 |
| --- | --- | --- | --- | --- | --- | --- |
| `810fabf4` | On | 4 / 4 | 4 / 0 | 4/4 | 2.41 | 4.05 / 0.25 |
| `1d0081ed` | Off | 4 / 4 | 0 / 0 | — | — | 0.65 / 0.20 |
| `4ed45981` | Off, endpoints | — | 0 / 0 | — | — | All eight inside 1.5 m |
| `ddd7a724` | On, endpoints | — | 4 / 0 | — | — | Only the four at 8 m inside 1.5 m |
| `f83d2576` | Off | 4 / 4 | 0 / 0 | — | — | 0.62 / 0.31 |
| `e32708b9` | On | 4 / 4 | 4 / 0 | 4/4 | 2.55 | 4.32 / 0.27 |

Both heights hit the wall in every sample from completion onwards, including every move and all eight 6 s follow-ups. Each switch began at least 3.97 s after a verified completion, displaced the soldier ≥3 m from both claim and goal (mean maximum displacement from claim 4.68 m) and ended in a new hold. A closer obstruction was the only observed protection change. The 8 m order was a **negative** result here despite earlier reproductions. All eight enabled searches at that distance found no candidate. All eight still consumed the 12 s retry. The leader's 6 m search leash centres on where the leader actually stops, so nominal goal distance alone cannot identify an offer.

In `810fabf4` actor 0 the prior Move resumed at 11.08 s ("threat lost"), completion was verified at 21.71, the first settled check succeeded at 27.35 s and search returned a 5.83 m destination. The perceived low ray met the wall 6.56 m away. `close_cover_probe` did not count it (3 m rule with terrain and house exceptions). Both independent rays hit the wall. Priority zero admitted at 27.38, the hop started at 27.48, STOP at 29.90. No missed initiative was required. In the same mission actor 1 at 8 m spent the search timer and stayed screened.

This identifies a missing comparison between current and destination protection. It does not establish equal safety against a changed bearing, posture or incoming event. The existing check for *nearby* cover has uses in arrival and travel. A global expansion of its radius would affect unrelated decisions.

## Where leaving the slot helped

Four LINE groups per mission, 12 non-leaders, all initially exposed. Start at east offsets 0, 5, −5 and 10. The opponent is 100 m north. Two walls sit 4 m south, at east offsets ±7.5. At 24 s only the leader received an individual `doMove` 40 m south, as in `bench_halt_cover`. Screen is mean seconds in 10–24 with the wall blocking both independent lines. Net distances (m) use separate fixed departure points for the soldier, group leader and slot. Travel counts ≥3 m displacement at any point after the order. South counts ≥3 m net south at 54 s. A return first needs an excursion beyond 3 m, then a native formation plan within 3 m for 3 s. Walk adds ≥3 m net member displacement since excursion. A member can walk sideways into the footprint of a temporary formation, or follow for some distance and never catch up.

| Mission | Halt | Screen s | Claims / holds / releases | Travel / south | Member / leader / slot m | Away / return / walk |
| --- | --- | ---: | --- | --- | --- | --- |
| `064a1eab` | Off | 0 | 0 / 0 / 0 | 2 / 0 | 0.71 / 31.73 / 7.68 | 5 / 2 / 2 |
| `c8a26ad9` | On | 14 | 12 / 12 / 12 | 12 / 12 | 12.83 / 26.72 / 23.21 | 12 / 3 / 3 |
| `97cf8526` | On | 14 | 12 / 12 / 12 | 12 / 12 | 13.31 / 35.20 / 27.67 | 12 / 4 / 4 |
| `3c15c441` | Off | 0 | 0 / 0 / 0 | 4 / 0 | 1.25 / 34.79 / 7.62 | 5 / 4 / 4 |

Enabled soldiers spent 4.83 and 5.05 s exposed in transit on average. A 3 s continuous screen was established at 10.20 and 10.45 s. Everyone stayed screened to departure. Every hold released for "squad moving" with `doFollow anchor` (mean 1.35 and 1.42 s after the order). First measured 3 m travel averaged 4.13 and 4.00 s. Four and one took ≥3 s after release. Eight per run went north first. The two endpoint controls (`6bff46e0` on, `a6c40956` off, between pairs) also had 12 and zero screened members at departure, 12 and zero advancing south. No residual STOP at 54 s.

**A real delay.** In `c8a26ad9` actor 3 claimed at 1.91 s, held at 6.48 and released at 25.24. It moved, then stayed below 0.3 m/s at 30.78–51.17 with MOVE and FORMATION PLANNED. Its north coordinate relative to the start changed from −11.73 to −11.72 m, the leader's from −0.88 to −37.69 and the slot's from −2.02 to −15.94. At 52.82 the member was at −14.97 without a new scripted issue. It never achieved sustained return. Counting the first such pause ≥3 s per member under the original leader, ten resumed ≥3 m south on each enabled run. Two per run lacked the observation by cutoff. A native pause need not be a lost order or a missing choice.

Off, all eight leaders did move, but nine of twelve members per mission finished under a different `formLeader` than the group leader. Six total counted as walks back, **none** gained 3 m south. Two pauses per off run under the original leader were censored. There were no recovery or chase issues in either arm. This fixture combines useful protection with an explicit follow on release. The off arm has no matching follow. It cannot establish a better group-Move policy.

### Change only the type of departure

Replace the leader's individual command with a MOVE waypoint at the same place and time. All 16 leaders had a matching plan and moved at least 23 m south. All groups kept their original formation leaders at the end. The shelter contrast repeated (14 versus 0 s, 12/12 versus 0/12 holds, 12/12 releases when held). Enabled travel before shelter cost 5.00 and 5.02 exposed seconds, with a sustained screen confirmed at 10.60 and 10.56 s. All 48 members travelled ≥3 m after departure. Mean release latency was 1.25 and 1.63 s. Every enabled member gained 3 m displacement within 3 s of release. No new recovery, pursuit, task or claim explained the subsequent delays. No residual STOP.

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

### What happened after an idle check

An exploratory split uses each real pre-Halt check meeting the idle test with **no** running task and one of the four command states below. Look forward 3 s, rejecting incomplete windows first. Credit a stationary primary shot within 1.5 m of the check, then ≥3 m displacement if there was no such shot. A screened wait requires every sample, including one bracketing each end, to show both lines blocked by field cover, speed <0.5 m/s and displacement ≤1.5 m. Exclude any recorded shot, task request, owner transition or recovery or pursuit issue during that wait. Other cases include exposed stillness, small movements and interruptions. There is no evidence that every quiet wait was optimal.

| State | Checks | Shot here | Travel | Screened wait | Other | Cut short |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Free | 216 | 37 | 12 | 82 | 79 | 6 |
| Owned STOP | 268 | 40 | 0 | 160 | 54 | 14 |
| ATTACK without claim | 76 | 12 | 7 | 12 | 45 | 0 |
| ATTACK with claim | 53 | 18 | 0 | 9 | 24 | 2 |
| Total | 613 | 107 | 19 | 263 | 202 | 22 |

In mission order the shot / screened-wait counts were 29 / 60, 30 / 56, 22 / 70 and 26 / 77. A single episode can contribute several checks. In `e899f65c` actor 13 contributed seven while on an incoming-fire STOP. It remained screened and slow from 18.33 to 40.80, released at 41.06 for “threat lost” and engaged later. These are observed outcomes in both arms together. A shot can follow a new task and a protected soldier can still miss an opportunity. Only the decision trace tests for a lost rival.

### What was actually available

**How far the evidence reaches.** Enabled, 48 and 49 actual group checks, 39 and 38 settled. Eight offers to eight distinct actors (four per mission), seven admissions, five holds and two abandonments. Five admissions had a stable quiet-clock veto. Two lacked seeded disposition. In `e899f65c` actor 10, even the minimum lull exceeded the 1.33 s since activity. In `5bdd6f0f` actor 6 there was no recent activity but no measured opening either. It moved 6.9 m and shot twice within 6 s. Keep both reconstructions unknown. The eighth offer lost the slot to an intervening task. The other 867 enabled decisions had no real search. The off missions had 896 unmeasured Halt geometries. No confirmed concurrent rivals or attributable losses among the tested team offers. This is a small denominator.

**Checks on the observer.** In table order, 15, 14, 14 and 15 unseeded predictions. On known checks without an admitted Halt, the exact agreements were 429/430, 434/434, 433/434 and 431/431. These include 49/51 positive predictions. All 1,465 same-frame comparisons with no intervening recorded event matched, including 24 positives. In `e899f65c` actor 8 the actual shift point differed by 0.022 m across a frame. In `d5723608` actor 15 a priority-two fire task arrived after a predicted Down opening and before initiative. Keep both discrepancies, even though the latter event explains the lost slot.

**Time and admission.** Empty results still spent 12 s. On 16 and 17 later enabled sweeps the same retry timestamp was live, speed low, movement permission present and no task or hold. Other guards could also veto. In `5bdd6f0f` two empty searches left initiative free on the very same sweep. Actor 3 under ATTACK got a Middle fire task at 5.30 s, refreshed by a reaction at 5.37 and shooting at 5.73. Actor 4 shifted at 50.41. Actor 10 instead found a 5.03 m point at 27.86. A priority-two reaction entered before dispatch. The move was refused at 27.90 and its timer stood. The owner correctly gave priority to the reaction.

In the four missions 10, 14, 9 and 15 priority-zero task requests inside the decision interval had 10, 14, 9 and 14 admissions. For 17 initiative fire or burst decisions, 14 had a full 6 s follow-up and nine saw a stationary primary shot within 1.5 m of the decision point. Three were cut short. A later shot can also come from native behaviour or a new task. In `d5723608` two soldiers received initiative fire under ATTACK with no move claim. Actor 2 (0.17 m/s) had a Middle opening to a perceived point at 21.82 and shot from there at 26.18. Actor 7 (stationary) had a direct Middle opening at 5.20 but no shot within 6 s.

Rejoin released on 8, 10, 10 and 6 sweeps. No recovery command. Three pursuit issues, all after a pre-check showing the quiet clock closed, before the command guard. In `d5723608` actor 12's sound scout issued a Move at 46.04 and expired at 66.85 with no further command from expiry. The scout, chase and reaction are separate from any preference between Halt and initiative.

**Working at a stop.** In `e899f65c` actor 4 made a blank initiative attempt at 1.47 s and was still on cooldown when Halt won at 5.11. A 4.42 m move from an already screened stop cost 1.10 s chest exposure. After holding at 8.05 it fired from STOP at 10.29 with no running task, then repeatedly. That is a possible benefit missing from the BLUE wall experiment. In the same mission actor 13 had a verified Down opening and an initiative fire task at 47.60. Stationary shots began at 48.47. Useful engagement from here exists too.

**A move that went nowhere.** Actor 9 had been firing under ATTACK up to 7.44 s. Its initiative clock was closed when Halt obtained a 4.18 m point at 8.71. The move began with `moveTo`, was given again at 11.89, occupied four further sweeps, reached only 0.13 m net displacement and spent 13.98 s chest-exposed. A fire task preempted it at 24.60. Later opening geometry was unmeasured while busy. This is an execution delay and a reason to examine continuation in a future travel study. It cannot prove a bad initial preference.

**An attempt changes the next decision.** Of ten observed sweeps across the four missions held back beyond a base lull after a blank attempt, two came in the same episode. In `e566f584` with Halt disabled, actor 13 under an incoming-fire STOP had neither opening nor burst at 27.81 s. A 6.10 s lull became 12.21. Even with no newer activity, 34.25 and 37.55 were blocked. At 40.86 it tried again and still had neither. Charging time without an action is real. The two skipped geometries remain unknown. No evidence here justifies removing the backoff.

## A short opening with undated knowledge

Use four separate lanes with the soldier at the origin of each lane, a passive opponent 120 m north and a removable wall at 116 m. Start targetless with the wall up. Let a natural sweep draw disposition, wait 3.4 s, set BLUE, remove the wall and reveal. After about 2.3 s, set YELLOW, or RED with `doTarget` in the attack lane. This begins observation. The first and attack lanes have a stone wall at (6.8,1.2), the second a low barrier at (0,5). The fourth uses the side wall and a mission `doStop` issued during BLUE. Replace the distant wall at 6 s and request a Move to (−24,−6) at 12 s. Require a matching MOVE and planned point within 1.5 m, then measure progress and arrival separately. The script does not establish human order behaviour.

The first 6 s opening with fixture `02ca8dd` used a short BLUE lead-in after removing a shutter. At the first eligible sweep (0.30–0.43 s), the free, low-wall and RED actors had known targets but no contact timestamp. The free actor and the one actually under ATTACK then fired. The next sweep saw a quiet-time veto. At 3.61 and 3.81 s in `f7f630e7` both started Halt moves despite that recent activity. Both were preempted by priority-one fire at 4.21 and 4.31, neither gained screening. No confirmed overlap with initiative. One of the two admissions crossed a frame after its final read, so count it as uncertain even though both reads show the quiet clock. For the free actor a later pursuit order at 9.82 preceded our replacement Move by about 2 s.

| Mission | Halt | Full sweeps | Known live agreements incl. attempts | Accepted Halt / rivals | Visible stationary shots in 6 s, free / low / ATTACK / Stop |
| --- | --- | ---: | --- | --- | --- |
| `f7f630e7` | On | 48 | 46/46 incl. 3 | 2 / 0 | 5 / 0 / 5 / 10 |
| `0f2151e4` | Off | 48 | 48/48 incl. 3 | 0 / unsearched | 7 / 0 / 6 / 6 |

In both missions the prone low-wall actor stayed screened, the external `doStop` actor stayed under STOP while shooting with both maintenance actions barred, and the RED actor really showed ATTACK. The replacement `doMove` at 12 s gave a matching plan, actual progress and a visit inside 1.5 m by 36 s for the side, low and Stop actors in both missions. The RED actor in both kept ATTACK with no confirmed matching Move or 3 m gain towards the goal. Do not count a request alone as a lost order. These are calibration trials. The timing failed to induce the intended rival.

### Longer lead-in

Give the same soldiers 8.5 s on BLUE standing with COVER locked, then enable COVER and request AUTO before YELLOW or RED. Swap the Stop lane for a wall 3.7 m behind the soldier with no Stop. Requesting AUTO did not guarantee an identical posture. The low actors in the traced pairs reported STAND at permission change with `unitPos` Down or Middle. In `36be1c24` and `58a6d29b` all eight still had undated knowledge at the first sweep. The two RED actors initially had no command and reached ATTACK later. Both again lacked a matching replacement Move.

### An actual choice between acting here and relocating

Four independent pairs at `b44156f`. The low barrier sits 5 m north. These soldiers had no contact timestamp at their first sweep after permissions changed. By their next sweep each was quiet and free, with fresh dated knowledge, an actual Middle opening to the enemy, and no previous shot. No reactive task, order, pursuit, recovery or release intervened between the reads. The **same** priority-zero choice always went to Halt when enabled. The real search found a hard low position with a Middle engagement option about 4 m away. The task was admitted and the later initiative check made no attempt. With only Halt disabled the equivalent live check returned a Middle opening and admitted a fire task in every pair.

Paired cells are on / off. The clock starts when fire and movement are permitted. Screen counts both heights in the 6 s after the decision, including the shutter after closure. Local screen counts only time from decision until closure. The candidate's age can come from last seen or last endangered. It does not certify a personal sighting. A clear shot needs the passive actor assigned or under attack and measured eye visibility >0.5 at the event. Credit a shot at either position, even after the initiating task ended. No inference about hits.

| Missions on / off | Order | Decision s | Hold on s | First clear shot s | Clear shots | Local screen s | Screen s | Costly / affected |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `36be1c24` / `58a6d29b` | On first | 3.48 / 3.53 | 5.72 | 5.99 / 4.73 | 1 / 2 | 0 / 0 | 3.39 / 3.47 | 0/1 |
| `f2b94d5e` / `79cd6b73` | Off first | 3.37 / 3.37 | 6.01 | — / 4.60 | 0 / 2 | 0.27 / 0.03 | 3.60 / 3.33 | 1/1 |
| `433c970c` / `07a0a2f3` | On first | 3.48 / 3.33 | 6.21 | — / 4.61 | 0 / 2 | 0.33 / 0.30 | 3.77 / 3.63 | 1/1 |
| `13adb0a4` / `11ecd149` | Off first | 3.44 / 3.35 | 5.68 | 5.94 / 5.42 | 1 / 1 | 0 / 0.60 | 3.37 / 3.86 | 0/1 |

All four switches displaced the soldier >3 m before closure, gave <2 s extra protection and cost the original position's opportunity. Chest exposure during the move up to closure was 2.18, 2.37, 2.20 and 2.17 s. By the practical threshold **two lost the entire opening**. The others fired at the new STOP, narrowly before closure, so count both as useful. Three of four first shots off occurred during the admitted fire task. In `11ecd149` the task had ended. Timing varies even in this setup. The same-build plain controls `ff494c8d` and `5280c915` show a low-wall move and zero shots versus staying and one shot. They cannot establish eligible competition.

In `f2b94d5e`, actor 1, sweep 6, frame 635, entry showed no task, claim or scout, ready with no command. Search was permitted before recovery. Neither recovery, pursuit nor combat actions intervened. Knowledge age was 0.033 s. The pre-check, post-combat and pre-request reads all found the same Middle opening to the same target even with burst unavailable. Epoch 1 was settled. Halt charged the retry and returned a 3.87 m point. The perceived low obstacle was 4.79 m away. **Both observer rays were still blocked at the current posture.** A permitted rise here could engage. The priority-zero movement task took the slot in that frame, initiative returned empty with no attempt write. The hop started at 3.402, STOP and shutter coincided at 6.006, and the replacement Move released the hold at 12.015 for "new order" with no hand-back command. The other three on cases crossed one frame before the offer but kept the same relevant state. Both outright misses had both rays blocked on request and no eligible burst. Both narrow successes had only the eye ray blocked and a burst available. The closest pair on these checks was `433c970c` / `07a0a2f3`. Both showed the same Middle option without a burst, knowledge age 0.033 s and starting points within 0.01 m of one another at the check. One moved and missed, the other stayed and fired twice. The four comparisons do not isolate posture from the other differences. A change in timing of a fraction of a second can change the measured loss. No general probability follows.

**Controls and misses.** The 12 traced missions in this series each had 48 completed decisions. In table order the four enabled actors' missions had 2, 1, 2 and 1 Halt admissions in total. One confirmed affected actor in each. The other two admissions were after closure. There were no unseeded predictions or mismatches here. The four off missions each produced the low actor's stationary task without searching for a destination.

With initiative switched off after warm-up, both features off gave a quiet, screened wait in `e67361fb` (4.58 s protected, no shot), then an unassisted shot at 3.07 s before the second check in `9fc592e6`. Halt alone gave five shots after a priority-one task in `1d723aa8`, already busy at the check, and a native shot at 2.88 before an admitted move in `4c3c09cb`. These actors did not all reach the same decision. They demonstrate that a soldier may use the opening without initiative. Neither a shot after a task nor the on/off difference by itself proves which command caused it.

All four low actors with Halt off in the original pairs received pursuit orders at 9.54–9.77 s, after closure and before our Move. They already had plans towards the old contact when the order changed. All 36 non-RED actors in the 12 traces acquired a matching replacement Move within 0.14 s, advanced 3 m within 4.64 s and visited the new goal within 17.79 s. That includes all five low actors on an owned STOP, released for "new order", and a rear actor with a live movement task in `36be1c24`, abandoned for "order replaced". All 12 RED actors reached ATTACK by the request and still showed it at 36 s, with no matching plan. This held even with both features off.

Adding a watch during preparation and releasing it before the opening failed to improve the stimulus. In `04026a61` on and `4fa2465f` off, all eight first sweeps still lacked a contact timestamp, and seven already had priority-one fire tasks. All eight actors fired. No early competitors. The sole later Halt admission came after closure in the enabled mission. With 48 full decisions each, 46/47 and 48/48 live comparisons matched. The exception was a predicted **blank** attempt for actor 2 at 34.57 s, with no actual write after an empty search across a frame. Cause unresolved. No action or opening was predicted in that discrepancy.

### Duration check

The mixed 6 s results prompted a sensitivity check. The subset and outcomes were specified before this batch. Replicate the low barrier and the longer BLUE preparation in all four lanes. Give two actors 6 s and two 10 s before closure, then the same Move at 12 s. Reverse lane assignment and run order in new missions. Record all actors. Also separate actors meeting the following condition at the first sweep in [3,5) s, before knowing how the decision turns out. Require a free halt, ready within 1.5 m of the start, dated knowledge under 30 s and no earlier shot. Do not infer any rival for a disabled feature. Retain earlier reactions and missing stimuli outside that subset.

For enabled cases check the actual stationary offer, request and opening as before. Count useful shots before closure from here and from either position. Also count shots before 6 s in the long condition. Compare seconds of both-height protection from the decision to closure. Also report 6 s from the decision including any time the distant shutter screens both arms. Keep the original ≥2 s practical protection threshold. Long openings leave the shutter out for that entire interval when the sweep falls by 4 s. A delayed shot that still uses the opportunity must be distinguished from a lost short opening. Movements or clock effects after closure cannot explain the earlier decision.

Each traced mission at `b6a48a8` had 48 complete checks. All 372 measurable comparisons without a Halt admission matched, 16 with an expected initiative attempt. There were 17 qualifying soldiers out of 32. The others include early shots, reactions and undated knowledge. The table counts soldiers using a clear opening at either position. Each split is **6 s / 10 s**, with two actors per duration. The first four missions assign 10 s to actors 0 and 3. The last four reverse that assignment. “From start” requires a stationary shot within 1.5 m in the qualifying subset. Search and admissions are for the whole mission. Every offer was admitted.

| Mission | Features | Search / admitted | Rivals / affected / costly | Uncertain offers | Used, all | Qualified | Used, qualified | From start |
| --- | --- | --- | --- | ---: | --- | --- | --- | --- |
| `98e65b22` | Both | 7 / 3 | 1 / 1 / 0 | 2 | 2 / 2 | 1 / 2 | 1 / 2 | 0 / 0 |
| `975c2a98` | Initiative | 0 / 0 | Unsearched | — | 1 / 2 | 0 / 1 | 0 / 1 | 0 / 1 |
| `5febf4d1` | Neither | 0 / 0 | Disabled | — | 2 / 2 | 1 / 2 | 1 / 2 | 1 / 2 |
| `2a4109fd` | Halt | 6 / 2 | Disabled | — | 2 / 2 | 0 / 1 | 0 / 1 | 0 / 0 |
| `921e881c` | Halt | 7 / 3 | Disabled | — | 1 / 2 | 1 / 2 | 0 / 2 | 0 / 0 |
| `99c55db5` | Neither | 0 / 0 | Disabled | — | 2 / 2 | 2 / 2 | 2 / 2 | 2 / 2 |
| `8214df9a` | Initiative | 0 / 0 | Unsearched | — | 1 / 2 | 1 / 0 | 1 / 0 | 1 / 0 |
| `4958b888` | Both | 8 / 4 | 1 / 1 / 0 | 2 | 2 / 2 | 1 / 0 | 1 / 0 | 0 / 0 |

- **Two more successes.** Actors 1 in `98e65b22` and 0 in `4958b888` each had a direct Middle action and a burst available. Both travelled ~3.95 m, spent 2.07 and 1.97 s chest-exposed during travel, then fired under owned STOP without a task at 5.82 and 5.70 s. Both spent zero seconds screened locally after the decision, 3.43 and 3.30 s screened including the shutter. Neither corresponding short initiative-only lane met the qualification. One had a reaction and the other undated knowledge. These are two affected choices without practical losses. All six verified conflicts in the YELLOW openings displaced the stationary choice. Both full losses came from the earlier pairs.
- **Uncertain even with a direct view.** In `98e65b22` actor 0 gained a burst option during the search. Actor 3 reached task admission one frame after the final read. They fired from the new positions at 6.18 and 5.78 s. The first would be late against a nominal 6 s cut. In `975c2a98` actor 0 fired from here at 4.75. They had 0.10, 0 and 0 s local protection respectively. In `4958b888` actors 1 and 3 had already fired before their offers and the final reads showed clock vetoes but admission crossed a frame. No verified long-duration rivalry. The duration comparison cannot isolate the effect of extra time on a known conflict.
- **Travel can cost the opening without initiative.** In `921e881c` actor 3 reached STOP at 5.99 and missed the short opening. With neither feature in `99c55db5` the same lane fired at 4.98. Protection was 0.17 versus 0.60 s locally, 3.56 versus 3.76 s over 6 s. The other two qualifying movers used their long openings at 6.39 and 6.29 compared with 4.55 and 3.98 s from here. Local and full-window protection was 0.80 and 0.23 versus 0.30 and 0 s. The first Halt-only mission's qualifying long mover shot at 5.85. Of five qualifying long movers over both settings, two used the opening before 6 s and all five before 10 s. The shutter cannot be used to predict a deadline in gameplay.
- **Quiet controls.** Across the two initiative-only missions the two qualifying actors took a fire task and engaged from here. Yet actor 2 in `975c2a98` and actor 0 in `8214df9a` lacked dated knowledge at both checks and stayed quiet for the short opening, screened for 4.78 and 4.98 s. With both features off, six of seven qualifying actors used the opening from their starting point without any task before closure, one after a priority-one reaction. This includes 0 and 2 in `5febf4d1` without any prior shot or task. These contrasts support accounting for activity available here even when no scripted task is required.

All 32 traced actors acquired a matching plan within 0.14 s of the new order, progressed by 3 m within 3.84 s and visited within 13.74 s. All 12 holds released for “new order”. In the plain controls between the two sets (`94fdf11e`, `d7793aee`, `d08673ca`, `e4514816`, both / initiative / initiative / both), three, zero, zero and four actors showed a Halt move in the log and all 16 ended inside the goal. One short actor with both features in the last plain mission had no shot. The traced equivalent did fire. These controls lack eligibility and line measurements.

### An ATTACK can conceal the order state

In `433c970c` actor 2 a later Halt move under ATTACK began at 9.77 and logged a hold at 11.34. At 12 s the script requested a Move west. The command still showed ATTACK in every subsequent poll, the plan still pointed well east, and at 36 s the soldier had travelled 74.5 m east while the move claim remained. On the candidate, `owner_on_command_changed` and `task_rejoin` deliberately retain responsibility for a STOP beneath ATTACK. Seeing an owned hold cannot establish physical waiting. Seeing ATTACK cannot establish that a requested Move was dropped.

To distinguish this from a release defect, repeat the RED role with identical walls and instrument group command changes. At 12 s request a Move for half the actors. Remove only the passive opponents at 16 s so the underlying command can surface. Reverse the lane assignments and compare Halt enabled and disabled. Separate orders under actual ATTACK with and without a live claim. Require a matching planned destination, 3 m progress and an approach within 1.5 m by 36 s. Credit each stage separately. Keep cases with no provable order out of any count of owner failures.

**Side wall.** Missions `60a4357a`, `15ca2f73`, `97d00f8d`, `81b6859c` (on, off, off, on) each had four actors under ATTACK at 12 and 16 s. All 16 were travelling. None had a current task or move claim when tested. Two requested Moves and two no-order controls per mission. ATTACK yielded directly to an empty command at 25.18–26.70 s. In all eight requested cases there was no command event at the request or later, no matching plan and no visit by 36 s. Even disregarding the plan, the largest gain toward the requested point was 0.70 m. The group listener did see ATTACK begin, but silence on its exit is reason to keep polling. Replacements here failed to surface in both arms without a live claim.

There was one admission in 192 checks. In `81b6859c` actor 1 had just fired at 3.27 and initiative was on cooldown. At 3.564 (frame 642) a priority-zero request for a 4.25 m move was accepted, then immediately abandoned for priority-one fire. At 3.597 Halt returned “move” with a fire task already in place. No movement started. This differs from the refusal before admission in the team trial. No verified rival in either case.

**Low barrier.** To attract a claimed hold, substitute the low barrier at (0,5) that reliably drew a hold in the YELLOW study. The RED role, timing, withdrawal and order assignments stayed the same. All seven offers were admitted.

| Mission | Halt | Holds at 12 s | Requested under ATTACK (held) / STOP | Matching plan / progress / visit | Offers / uncertain / affected / costly |
| --- | --- | ---: | --- | --- | --- |
| `467fbf7f` | On | 4 | 1 (1) / 1 | 1 / 1 / 1 | 4 / 1 / 0 / 0 |
| `e7ba7a11` | Off | 0 | 2 (0) / 0 | 0 / 0 / 0 | 0 / — / — / — |
| `a4316ce9` | Off | 0 | 2 (0) / 0 | 0 / 0 / 0 | 0 / — / — / — |
| `de6d69a5` | On | 3 | 2 (1) / 0 | 0 / 0 / 0 | 3 / 2 / 1 / 0 |

At `467fbf7f` actor 2's visible STOP, the 12.017 s order released the claim immediately. The matching MOVE appeared by 12.117, 3 m progress at 14.75, goal visit at 23.51. Actor 0 had a hold at 5.27 but ATTACK by 6.11. At the order it was moving at 2.93 m/s. No command change then. Like actor 3 without a replacement, it released for “threat lost” with `doFollow self` at about 19.1 s while still showing ATTACK. Both produced JOIN then NO CMD around 26.2.

In `de6d69a5`, two **no-order** actors still holding under ATTACK showed different exits after withdrawal. Actor 0 showed STOP again at 16.12, then released via follow at 18.78. Actor 2 went directly to an empty command and released without issuing anything at 18.85. The commanded actor 3 had a claim and was already travelling west. Its plan stayed over 538 m from the requested point. It gained 10.56 m toward the goal, passed 9.50 m wide at 17.98, released with follow at 18.85 still in ATTACK, then continued west. It ended 28.61 m from the goal. Physical approach alone would give false credit.

Across both withdrawal layouts, **0/15** requested Moves under actual ATTACK yielded a matching plan or visit by 36 s (two with claims, 13 without). There were no matching plans among 16 no-order controls. All holds had released by the end. In the other opening trials, all 80 non-RED orders yielded a matching plan, 3 m progress and a visit, including 18 owned and two external STOPs. All 16 RED orders lacked all three while ATTACK persisted. These are scripted requests to single AI leaders. The two follow issues could in principle replace an unseen order. There is no observed matching Move before either, and the same failure to surface occurred in both disabled repeats without those issues. **No demonstrated ownership defect.** A readable acceptance underneath ATTACK and a contrast where the order surfaces without the hand-back would change that assessment.

**An extra opening before the order.** In `de6d69a5`, actor 0 was free at 3.275 s and retained the same direct Middle option through the 3.308 s move request. It moved 3.95 m, spent 2.27 s chest-exposed in transit and fired on STOP at 5.81. No local screening gain before closure. This is the seventh verified conflict and another success from the new place. The disabled counterpart was already active. Actors 2 and 3 were moving at <0.2 m/s under ATTACK with apparent openings but the request crossed a frame after the last read. Both missed. So did actor 1 in `467fbf7f`, also one frame late. Exclude all three from the strict count. Conversely in `e7ba7a11` actors 0 and 3 both had direct openings and accepted fire tasks but stayed quiet, protected for 2.34 and 2.37 s after the decision until closure. A clear opening alone does not predict use.

Across the opening trials there were 38 pursuit issues. All came after the respective shutter and before the replacement order. The earlier read showed the initiative clock closed in 28 and initiative disabled in ten. The next read after the command hit the guard or remained disabled. This is evidence of changed eligibility during a sweep. No useful stationary action was established before these issues. Halt geometry without an actual search remains unknown.

### How many decisions really had two options

Across 32 four-lane opening traces (1,536 complete checks), both features were on for 576 checks. Halt actually searched 53 times and made 24 offers. All were admitted. Nine had a clear quiet-clock veto on initiative, eight were uncertain (five apparent alternatives and three clock reads) and seven had verified rivals. The other 523 lack measured Halt geometry. Halt alone had 20 searches and six admissions in 192 checks. The 768 checks with Halt disabled never searched.

All seven verified cases were free halts with no previous shot. Each had a direct Middle opening, a real low-wall destination and an accepted priority-zero move. The later initiative check never wrote an attempt. One stayed within a single frame, five crossed one frame and one crossed two before the final read. All seven had identical relevant observations through the final read, with owner and target confirmed at dispatch in that frame. The same-frame case was a complete miss. The five late successes all had a burst available alongside the direct option. The two losses did not. This is a small retrospective split with posture and timing differences. It cannot identify why one soldier finished earlier. No verified stationary rival was established under ATTACK or a STOP. No burst-only or measured shift rivalry with Halt was established.

## Calibration and exclusions

- Across BLUE traces one wall, four individual-departure and five waypoint requests failed the strict same-state check. BLUE itself bars initiative. The second movement and the shelter outcome remain observable. In `3c15c441` a final leader sweep straddled the end of observation. Exclude it from decision denominators. All 12 member endpoints were present.
- Two development missions at `c0746ce` with uncommitted sampling overlays (`bb6852f4`, `236f2fb6`, digest prefixes `59ca641e41ec`, `65ea68990e0b`) showed four later orders and twelve protected members. The timer could enclose a scheduled frame. Excluded from timing and outcome tables.
- At `6821ca1`, `09036d2f` gave 4/4 second moves at 6.35 m and 0/4 at 8 m. `b224ce01` gave 12/12 sheltered and moving but four sustained returns. Some slots sampled just after departure. `482c7513` gave 442 complete sweeps, one partial, five Halt starts during the initiative clock, two holds and three abandonments. 175 stationary shots from an owned STOP. Both rays screened in 1,299/1,968 idle samples. These pilots preceded the final pre-request snapshot. Later comparisons sample every slot before the order.
- `48bd0e15` at `05fa4a7` passed its mission assertions but wrote an unquoted SQF side. The reader rejected the entire record, the second arm never ran and both arms were relaunched at `02ca8dd` using a numeric knowledge projection.

### Verification and limits

The outcome evidence above covers **60 independent mission launches** (48 traced and 12 plain). All passed the single-probe harness check, including trial isolation. Every tracked actor remained alive and local at the recorded polls. The replay commands and fixture revisions match the headers of all 60 launches. The comparisons had 5,784 complete soldier checks and one partial. On 5,635 live comparisons with a known prediction and no admitted Halt, 5,632 matched. All 4,721 same-frame comparisons without an intervening recorded event agreed, including 47 positive predictions. Most checks were vetoes. The three exceptions are the shift, interruption and missing blank attempt above.

Rechecked the build, CBA, FSM and settings from each readable RPT. Reconstructed the overlay digests from each fixture revision against the clean runtime. SHA-256 matched all 64 pinned launches, including three trace pilots and the excluded malformed log. The two unpinned development missions are outside that check. Temporary copies with a changed engine, revision or condition, incomplete suite, lost sample or malformed row were rejected. One worker, no other bCombat Docker worker at each launch. Maximum logged one-minute load at comparison launch was 2.30 on 12 available CPUs. No claim of host exclusivity.

The harness found no script errors in the accepted missions. Raw logs contain the Linux pre-mission `a3_characters_f` warning, two stock animation warnings, missing Steam API, empty game metadata, missing `ifconfig` and the intentionally empty mission settings file. The stock HC log also has pitch and network object diagnostics. These checks do not imply warning-free engine output.

## Architectural review

1. **The minimum supported correction is local to settling.** Give staying at a completed position credit for effective protection against the perceived threat, even when the obstruction is farther away than the arrival probe accepts. Compare the actual gain of a reachable, permitted Halt position. The hold-fire example rules out a fix confined to initiative. The exposed control rules out simply suppressing Halt. The empty 8 m cases rule out deciding by nominal order depth. No evidence for changing the global close-cover radius.
2. **There is a reason to compare one pair.** At a free halt, remaining active here and moving to the offered position can compete for the same priority-zero slot. A protection-only check would miss the difference between a blocked eye at this instant and a usable permitted posture. A common utility comparison should value deliberate waiting, continuing useful native or owned activity and using that opening, with travel time, exposure, time until use and slot displacement on the same horizon. The practical thresholds here classify observations. Keep tuning separate. The observer's opponent positions and future shutter times are unavailable to the soldier. No evidence for always firing first or forcing a new task simply because the soldier stays.
3. **Keep the boundary narrow.** Preserve orders and mission locks, formation bounds, the settle epoch, interruption priority and the current owner with its hold and release rules. A real search or attempted initiative spends time even on failure. Preserve that distinction from comparing an option, and check permission again at dispatch. A changed situation or rejected task needs a separate reason. Do not combine burst, shift, hand-back, pursuit, recovery or opt-in Contact Cover based on these trials. No measured pair here justifies changing their relative ranking, shortening a cooldown or adding a timer to restart movement.
4. **Separate ownership and execution.** A task stuck in travel, a moving slot, a delayed native return, and a concealed command need their own evidence. To attribute an order failure to bCombat, show a received order or matching plan and the specific later issue or retained claim preventing progress, with the contrast succeeding. The replacement under a visible STOP is a positive test to keep.

### Recheck before design or adoption

- If the accepted P2 build differs under the measured perception, permission, search or movement paths, repeat both depths with the pass and resumed order, the exposed groups with both departures, the team fields and the controlled short and long openings. Revalidate dated evidence, target, clocks, visibility, eligibility and actual travel. Keep the travel method fixed within each pair. If changing the executor, repeat the wall and exposure controls with each method.
- After P3, replay the decisive pairs before selecting a design. Reconfirm the free opportunity, the useful late arrivals and the outright misses, native use without either feature, quiet waits, external and owned STOP, the stalled ATTACK, replacement orders and the reaction that intervened at dispatch. A change in earlier attention or task timing can remove the original choice. Repeat the team check for unforced overlap. If only the screened order remains, limit the correction to staying.
- A later implementation would need the same non-tied winner in every proposal order, commitment and interruption checks, and review of actual protection, time to engagement, task churn, progress and formation return. These dedicated-server fixtures do not settle human orders, perceived fairness, other terrains, damage, performance at scale, SP, hosted play, HC transfer, Zeus or JIP.
