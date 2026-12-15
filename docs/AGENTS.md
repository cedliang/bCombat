# bCombat planning and documentation

Start with the [project charter and workflow](../AGENTS.md). The [decision roadmap](decision_roadmap.md) is the **only active roadmap**. Read its opening, the decision model and the relevant item. Follow a linked plan if one exists. Check the current code before relying on a past diagnosis. Consult an archive only for a specific question.

## Where information belongs

| Question | Authoritative place |
| --- | --- |
| What is in scope and how do we work? | [Root guide](../AGENTS.md), [addon invariants](../addons/main/AGENTS.md) and [test guide](../tools/AGENTS.md) |
| Which decision needs improving next, and why? | [Decision roadmap](decision_roadmap.md). Keep priority, current state, expected outcome, dependencies, scope and the evidence needed to proceed. |
| What have we learned about the engine, performance or design alternatives? | [Research queue and workflow](research/README.md). Each investigation keeps its brief, reproducible evidence and conclusions in one report. |
| What did we decide, implement and observe for this change? | One record under `docs/plans/` for substantial work. Use the [template](plans/_template.md). Older records such as the [v1.25 cover plan](cover_decision_implementation_plan.md) stay at their original paths. |
| Who issues a command, owns the state and gives it back? | [Command inventory](command_ownership.md). Update the relevant entry alongside changes to issuers, claims, overrides, release or locality cleanup. |
| What do players and mission makers need to know? | [README](../readme.md), [setting descriptions](../addons/main/config.sqf) and [changelog](../changelog.txt). Put player-visible changes under Unreleased until the release pass. |

## Choose the smallest useful record

- **Documentation, tooling or purely mechanical work** can usually use the change description and normal verification. A roadmap entry is unnecessary unless it changes priorities or a design decision.
- **Independent research** follows the [research workflow](research/README.md), including across sessions. Use the assigned report for the handoff. Leave the roadmap and production code alone. If a finding motivates implementation, cite it from the relevant plan when that work starts.
- **A contained behavioural fix** still needs a short plan before coding. Record the failure, intended change, ownership and verification in the discussion, PR or an existing related plan. Add the regression test. Promote it to a file if the work grows or the next agent needs a handoff.
- **A roadmap implementation, new behaviour spanning modules or a multi-session change** gets one named plan before coding. Copy [`plans/_template.md`](plans/_template.md) to `docs/plans/<descriptive_name>.md`. Use a stable name such as `smoke_and_cover.md`. Link it from the relevant roadmap item and link back. Reuse the record through review, corrective work, playtest and release. Omit irrelevant sections.

For an unlisted request, say where it fits or describe the gap. A legitimate mission regression can take priority immediately. Do not invent a roadmap code, a dependency or a separate approval step to proceed with authorised work.

## From proposal to release

1. **Audit.** Record the starting ref. Reproduce the issue or identify a measurable question. Read the entry points, guards, existing tests and changelog. Check for work already landed. Distinguish observations in code, observations in play, hypotheses and engine claims that still need verification. Use probes where a design depends on an uncertain engine fact.
2. **Design.** Describe the choice in a concrete scene, including the current action. Identify hard permissions, scored preferences, evidence, costs and the executor. Explain who owns any change and how it ends. Name the smallest experiment that could disprove the idea. Record unresolved maintainer choices only where they affect a real decision.
3. **Implement in reviewable steps.** Isolate characterisation and mechanical extraction from behaviour changes. For each step give the relevant functions, expected effect and check. Keep plans current when evidence changes the design. Preserve the reason an alternative was rejected if a future agent might repeat it. Keep a short handoff with the last verified state and next action when interrupted.
4. **Verify and review.** Follow the [testing skill](../.agents/skills/bcombat-testing/SKILL.md) and [test guide](../tools/AGENTS.md). For behaviour changes, [analyse the A/B results](../tools/benchmark_analysis.md#standard-behaviour-review) and record the decisive comparisons and their limits in the plan. Keep actual playtest observations and outstanding checks separate. Review the change against its stated goal, including fallback paths, command ownership and costs. Separate an implementation failure from a limitation in the evidence.
5. **Close.** Replace the handoff with what shipped, deviations, remaining limits and release or merge reference. Update the command inventory and player-facing docs where relevant. Compress the roadmap item to a short outcome, any real open work and a link to the record. Refresh the baseline and next recommendation. If an idea is deferred or dropped, give the reason and what evidence could change it. Leave the implementation record at its linked path.

## Coordinating parallel work

The maintainer designates the [project coordinator](coordinator.md). The coordinator's [workpad](workpad/README.md) connects open questions across assignments. The roadmap, plans and research reports remain the project records. Contributors work independently through branch delivery. The coordinator [oversees every integration into master](coordinator.md#who-integrates-into-master).

When assignments overlap, name one owner for the behavioural decision and its implementation record. The coordinator keeps the roadmap current and reconciles evidence at integration. Agree on the starting ref, observable outcome, preserved behaviour, permitted files and stopping point in the existing plan or research brief. Two changes can conflict through a command, cooldown, assumption or benchmark even if they edit different files.

- **Implementation** stays with one writer across the affected modules. Delegate independent measurements, review or bounded mechanical work with a specific interface. Keep competing policy decisions together. If a result invalidates the premise, record the counterexample and revise the plan before expanding scope.
- **Isolation** is explicit. Check `git worktree list` and `git status --short --branch`. Give each concurrent writer a distinct branch and worktree based on a named commit. A separate conversation or subagent can share the same checkout. Pin the executable and fixtures separately when studying an unmerged branch. Coordinate timing runs on shared hosts.
- **Handoff** belongs in the plan or report. Leave the last verified revision, results including failures, what changed in the reasoning, open decisions and the next bounded step. Persistent runs can continue through the agreed checks. Stop at a human playtest, a genuinely unresolved design choice or the stated end of the assignment.
- **Integration** starts by comparing the accepted base with the one studied. Replay affected cases, reconcile the roadmap with the branch record and verify the combined build when gameplay or harness changes overlap. Keep a playtest candidate fixed while collecting observations. The root guide's commit, push and merge rules still apply.

## Keep the roadmap small

- The opening table records priority and state. Use **Proposed**, **Next**, **Planned**, **In progress**, **Awaiting playtest**, **Merged** or **Released** as applicable. Skip states that add no information. A plan on a branch describes that branch. Only claim a merge or release with a corresponding ref. Record experimental defaults separately from completion.
- Give new work a stable identifier. Reorder the table without renumbering items or breaking anchors. A code belongs in documentation only. Prefer function names and file links over line numbers. Pin the ref for historical results.
- Update the relevant paragraph in place. Keep detailed algorithms, traces, benchmark tables, commit lists and dated progress in the plan. Replace obsolete instructions and clearly label a superseded approach if it matters to the reasoning.
- Aim for roughly 4,000–6,000 words or fewer. If history starts obscuring the next decision, shorten completed entries first. At a change of architectural direction, carry forward only live work, explicit deferrals and unresolved decisions. Preserve the old file in place, mark it historical and update all active entry points together.

## Historical references

The [December checkpoint](checkpoint_roadmap_2026_12.md) retains the engine probes, failed approaches and release history through 1.25. The [tactical](tactical_roadmap.md), [refactor](refactor_roadmap.md) and [gameplay modernisation](gameplay_modernisation_roadmap.md) roadmaps preserve earlier design rationale. Keep their paths and historical evidence intact. Do not resume their queues, copy old line references into new plans or maintain parallel status tables. Current instructions govern naming, testing and release checks.
