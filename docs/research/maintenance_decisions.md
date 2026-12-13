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

## Resume

Pinned checkouts verified. HEMTT 1.22.0 check and build exited zero using the bundled wiki despite the offline update diagnostic. Harness self-test passed (108 files). Targeted unmodified run `12adaa32` passed 13/13 including HC locality, zero parser script errors. The Linux pre-init `a3_characters_f` warning is allowlisted. Command from candidate root after build follows.

```sh
python3 tools/run_tests.py --no-build --hc -j 1 -k test_settings_init,test_hc_locality,test_halt_,test_cover_hold,test_initiative,test_ownership_fight,test_recovery_measurements --timeout 900 --save-log /tmp/bcombat-maintenance-data/stock.rpt
```

First sampling-only pilot `bb6852f4` on 2.22.154089 Linux x64, CBA 3.20.0.261124. All eight readable starts, four later Halt moves (all 6.35 m). The timer around a scheduled block could include a frame, so subsequent timings enclose only the unscheduled sample. Do not pool calibration with confirmation. The group pilot `236f2fb6` gave 12/12 protected members with later motion. Trace fixture `6821ca1` reproduced four second moves from eight completed orders in `09036d2f` (4/4 at 6.35, 0/4 at 8). All four screened throughout, mean 4.43 m maximum net displacement over 6 s, mean 2.47 s to hold. In `b224ce01` all twelve initially exposed members took cover, released and moved, but only four had a sustained formation return by 54 s. The group pilot sampled some slots just after their leader was commanded. The comparison samples all before the command. Add a pre-request read after the actual search to catch elapsed frames. Pilot `482c7513` on the same revision had 442 complete choices (one truncated) across the 16 actors in two 200 m fields. Five accepted Halt requests, all five inside the initiative clock gate, two holds, three abandonments. 175 primary shots from an owned STOP, and 1,299/1,968 idle samples behind fixture geometry at both heights. This rules out interpreting raw idle as a count of missed choices. The pilot lacked a final pre-request read. Wall comparison complete on `fc44d4f`. The same fixture is frozen in `/tmp/bcombat-maintenance-fixture` for group and active repeats. Group in progress. The first separate window pilot `48bd0e15` on `05fa4a7` passed mission assertions but logged raw side EAST outside JSON. The reader rejected the entire mission and the off run never started. Use the knowledge projection in the record and rerun both arms. A separate controlled 6 s opening tests free YELLOW side and low shelter, a requested RED attack and an external Stop. A replacement Move at 12 s has until 36 s. Count achieved commands, opening shots and movement, including when a stimulus fails. Run `python3 -B "$p/launch.py" "$out" wall_on_trace` from the disposable root, with `p` the absolute path to [the fixture](probes/maintenance_decisions/) on the research branch and `out` a new directory. Scratch logs in `/tmp/bcombat-maintenance-data`, disposable checkout `/tmp/bcombat-maintenance-c4c1926`.
