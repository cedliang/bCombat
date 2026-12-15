# Name of the behaviour or architectural change

[Link the relevant roadmap item](../decision_roadmap.md#3-work-programme) · State and date · Base `<ref>` · Work `<branch or ref>`

## Decision and scope

Describe one observable problem and the outcome that would justify a change. State what stays unchanged. Name any decision that genuinely needs maintainer input.

## Evidence before implementation

- **Confirmed** — Reproduction, entry points, relevant tests and behaviour already present at the base ref.
- **Hypothesis** — What could explain the problem and what observation would rule it out.
- **Verify** — Any uncertain engine behaviour, the probe and the result when available.

## Proposed change

Describe the trigger, perceived evidence and eligible alternatives, including carrying on. Separate mandatory constraints from preferences. Explain how scores compare, tie and change with commitment. Name the budget, invalidation rules and fallback when relevant.

| Situation | Expected result | Reason |
| --- | --- | --- |
| Representative case | | |
| Change one input | | |
| Preserve an existing order or other invariant | | |

Name the command issuer, claims and state changed. Explain interruption, restoration, hand-back and locality transfer. Link the relevant [ownership entry](../command_ownership.md) if affected. Record important rejected alternatives and why.

## Implementation and verification

| Step | Functions or files | Check and expected outcome |
| --- | --- | --- |
| Characterise existing behaviour | | |
| Mechanical preparation, if needed | | |
| Behaviour change | | |

Identify a regression case, a controlled comparison and what to watch in play. Follow the [test guide](../../tools/AGENTS.md). State which outcome would lead to revising or abandoning the change.

## Results and handoff

Summarise what actually changed, deviations and decisions. For [behavioural comparisons](../../tools/benchmark_analysis.md#standard-behaviour-review), give build and scenario revisions, commands, repeats, decisive values with measured/emitted counts, variation and exclusions. Include the result itself even when linking a local report. Distinguish automated results and failures, human observations and remaining checks.

**Next action** — Last verified ref, outstanding work and how to resume. Replace this line on completion with the merge or release ref, shipped defaults and remaining limitations.
