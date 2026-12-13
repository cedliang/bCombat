# What a stationary soldier could usefully do

[Research queue](README.md#current-gameplay-investigations) · [Decision roadmap · P4](../decision_roadmap.md#p4) · 14 December 2026 · Ready · Intended baseline `c4c1926`

## Answer

**Untested on the P2 candidate.** Establish whether competing choices during the same maintenance sweep justify a common comparison. A narrower problem with the value of staying put, or no actionable problem, would also settle the question.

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

**Next action** — Pin the candidate, map the writes and calibrate the wall and exposed controls. No trials have run under this brief.
