# bCombat A/B benchmark

- Artifact manifest v1 · ab1-7fafbc6aca05 · 97e83d0fda74c794a3cd6cc38a795dce40129e5112262c4f48a303a31ff05f3e
- **base**: `Git build` (7bde7bfdfd2d5e95b1862b217be6cb19ce0d8eed)
- **head**: `Git build` (7bde7bfdfd2d5e95b1862b217be6cb19ce0d8eed)
- Benchmarks: bench_launch_reaction, bench_launch_repeat. 4 repeat(s) and 5 container(s) per build, 238 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_launch_reaction

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| refusal_path | initialSearch | 0.00 | 0.00 | +0.00 |
| refusal_path | initialIssue | 0.00 | 0.00 | +0.00 |
| refusal_path | searches | 0.75 | 0.75 | +0.00 |
| refusal_path | issued | 0.38 | 0.38 | +0.00 |
| refusal_path | method | none×20, hop×12 | none×20, hop×12 |  |
| refusal_path | progress | 7.08 | 7.08 | -0.00 |
| refusal_path | moved | 0.38 | 0.38 | +0.00 |
| refusal_path | offered | 0.50 | 0.50 | +0.00 |
| refusal_path | wall | 0.50 | 0.50 | +0.00 |
| refusal_path | wait | 10.25 | 10.25 | +0.00 |
| refusal_path | actualWait | 10.34 | 10.33 | -0.01 |
| refusal_path | stamp | 10.00 (16/32) | 10.00 (16/32) | +0.00 |
| refusal_path | speed | 0.00 | 0.00 | +0.00 |
| refusal_path | clearView | 1.00 | 1.00 | +0.00 |
| refusal_path | canSmoke | 1.00 (16/32) | 1.00 (16/32) | +0.00 |
| refusal_path | released | 0.38 | 0.38 | +0.00 |
| refusal_path | started | 0.00 | 0.00 | +0.00 |
| refusal_path | veto | 0.50 | 0.50 | +0.00 |
| refusal_path | alignment | 0.00 | 0.00 | +0.00 |
| refusal_path | clean | 1.00 | 1.00 | +0.00 |
| refusal_path | eligible | 1.00 | 1.00 | +0.00 |
| refusal_path | open | 1.00 | 1.00 | +0.00 |
| refusal_path | throttled | 0.25 | 0.25 | +0.00 |
| refusal_path | move | 0.38 | 0.38 | +0.00 |
| refusal_path | smoke | 0.38 | 0.38 | +0.00 |
| refusal_path | shelter | 0.38 | 0.38 | +0.00 |
| refusal_path | denied | 0.25 | 0.31 | +0.06 |
| refusal_waypoint | initialSearch | 0.00 | 0.00 | +0.00 |
| refusal_waypoint | initialIssue | 0.00 | 0.00 | +0.00 |
| refusal_waypoint | searches | 0.75 | 0.75 | +0.00 |
| refusal_waypoint | issued | 0.38 | 0.38 | +0.00 |
| refusal_waypoint | method | none×20, hop×12 | none×20, hop×12 |  |
| refusal_waypoint | progress | 7.09 | 7.09 | -0.01 |
| refusal_waypoint | moved | 0.38 | 0.38 | +0.00 |
| refusal_waypoint | offered | 0.50 | 0.50 | +0.00 |
| refusal_waypoint | wall | 0.50 | 0.50 | +0.00 |
| refusal_waypoint | wait | 10.25 | 10.25 | +0.00 |
| refusal_waypoint | actualWait | 10.33 | 10.35 | +0.02 |
| refusal_waypoint | stamp | 10.00 (16/32) | 10.00 (16/32) | +0.00 |
| refusal_waypoint | speed | 0.00 | 0.00 | +0.00 |
| refusal_waypoint | clearView | 1.00 | 1.00 | +0.00 |
| refusal_waypoint | canSmoke | 1.00 (16/32) | 1.00 (16/32) | +0.00 |
| refusal_waypoint | released | 0.38 | 0.38 | +0.00 |
| refusal_waypoint | started | 0.00 | 0.00 | +0.00 |
| refusal_waypoint | veto | 0.50 | 0.50 | +0.00 |
| refusal_waypoint | alignment | 0.50 | 0.50 | +0.00 |
| refusal_waypoint | clean | 1.00 | 1.00 | +0.00 |
| refusal_waypoint | eligible | 1.00 | 1.00 | +0.00 |
| refusal_waypoint | open | 1.00 | 1.00 | +0.00 |
| refusal_waypoint | throttled | 0.25 | 0.25 | +0.00 |
| refusal_waypoint | move | 0.38 | 0.38 | +0.00 |
| refusal_waypoint | smoke | 0.38 | 0.38 | +0.00 |
| refusal_waypoint | shelter | 0.38 | 0.38 | +0.00 |
| refusal_waypoint | denied | 0.34 | 0.28 | -0.06 |
| refusal_budget | initialSearch | 0.50 | 0.50 | +0.00 |
| refusal_budget | initialIssue | 0.00 | 0.00 | +0.00 |
| refusal_budget | searches | 0.50 | 0.50 | +0.00 |
| refusal_budget | issued | 0.25 | 0.25 | +0.00 |
| refusal_budget | method | none×24, hop×8 | none×24, hop×8 |  |
| refusal_budget | progress | 4.75 | 4.75 | +0.00 |
| refusal_budget | moved | 0.25 | 0.25 | +0.00 |
| refusal_budget | offered | 0.50 | 0.50 | +0.00 |
| refusal_budget | wall | 0.50 | 0.50 | +0.00 |
| refusal_budget | wait | 0.98 | 0.98 | +0.00 |
| refusal_budget | actualWait | 1.02 | 1.02 | +0.00 |
| refusal_budget | stamp | 10.00 (16/32) | 10.00 (16/32) | +0.00 |
| refusal_budget | speed | 0.00 | 0.00 | +0.00 |
| refusal_budget | clearView | 1.00 | 1.00 | +0.00 |
| refusal_budget | canSmoke | 1.00 (16/32) | 1.00 (16/32) | +0.00 |
| refusal_budget | released | 0.25 | 0.25 | +0.00 |
| refusal_budget | started | 0.00 | 0.00 | +0.00 |
| refusal_budget | veto | 0.50 | 0.50 | +0.00 |
| refusal_budget | alignment | 0.00 | 0.00 | +0.00 |
| refusal_budget | clean | 0.91 | 0.91 | +0.00 |
| refusal_budget | eligible | 1.00 | 1.00 | +0.00 |
| refusal_budget | open | 1.00 | 1.00 | +0.00 |
| refusal_budget | throttled | 0.50 | 0.50 | +0.00 |
| refusal_budget | move | 0.25 | 0.25 | +0.00 |
| refusal_budget | smoke | 0.25 | 0.25 | +0.00 |
| refusal_budget | shelter | 0.25 | 0.25 | +0.00 |
| refusal_budget | denied | 0.16 | 0.22 | +0.06 |

## bench_launch_repeat

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| repeat_engagement | role | conflict×12, lift×12, stable×12 | conflict×12, lift×12, stable×12 |  |
| repeat_engagement | searches | 1.00 | 1.00 | +0.00 |
| repeat_engagement | admitted | 1.00 | 1.00 | +0.00 |
| repeat_engagement | starts | 0.33 | 0.33 | +0.00 |
| repeat_engagement | gain | 2.35 | 2.35 | -0.00 |
| repeat_engagement | progress | 0.33 | 0.33 | +0.00 |
| repeat_engagement | shelter | 0.33 | 0.33 | +0.00 |
| repeat_engagement | screen | 2.58 | 2.58 | +0.01 |
| repeat_engagement | advance | 62.69 | 66.38 | +3.69 |
| repeat_engagement | plan | 1.00 | 1.00 | +0.00 |
| repeat_engagement | obeyed | 1.00 | 1.00 | +0.00 |
| repeat_engagement | replay | 0.33 | 0.33 | +0.00 |
| repeat_engagement | useful | 1.11 | 1.59 | +0.48 |
| repeat_engagement | afterCut | na (0/36) | na (0/36) |  |
| repeat_engagement | firstShot | 0.92 (25/36) | 1.60 (25/36) | +0.68 |
| repeat_engagement | cues | 16.00 | 16.00 | +0.00 |
| repeat_engagement | openers | 16.00 | 16.00 | +0.00 |
| repeat_engagement | early | 0.00 | 0.00 | +0.00 |
| repeat_engagement | refusals | 0.67 | 0.67 | +0.00 |
| repeat_engagement | shots | 3.56 | 3.31 | -0.25 |
| repeat_engagement | displaced | 0.00 | 0.00 | +0.00 |
| repeat_engagement | cutShot | 0.00 | 0.00 | +0.00 |
| repeat_engagement | level | 43.50 | 43.86 | +0.36 |
| renewed_route | role | edit×12, pointSplit×12, split×12 | edit×12, pointSplit×12, split×12 |  |
| renewed_route | searches | 0.33 | 0.33 | +0.00 |
| renewed_route | admitted | 0.33 | 0.33 | +0.00 |
| renewed_route | starts | 0.33 | 0.33 | +0.00 |
| renewed_route | gain | 2.39 | 2.39 | -0.00 |
| renewed_route | progress | 0.33 | 0.33 | +0.00 |
| renewed_route | shelter | 0.33 | 0.33 | +0.00 |
| renewed_route | screen | 5.04 | 5.16 | +0.12 |
| renewed_route | advance | 47.99 | 47.96 | -0.04 |
| renewed_route | plan | 0.89 | 0.89 | +0.00 |
| renewed_route | obeyed | 0.89 | 0.89 | +0.00 |
| renewed_route | replay | 0.22 | 0.22 | +0.00 |
| renewed_route | wait | 4.00 | 4.00 | +0.00 |
| renewed_route | requestedAt | 4.39 | 4.40 | +0.01 |
| renewed_route | shared | 0.11 | 0.11 | +0.00 |
| renewed_route | turnClean | 1.00 | 1.00 | +0.00 |
| renewed_route | stanceTag | 0.97 | 0.97 | +0.00 |
| renewed_route | suppressed | 0.97 | 0.97 | +0.00 |
| renewed_route | oldPlan | 0.44 | 0.44 | +0.00 |
| renewed_route | firstTurn | 0.00 | 0.00 | +0.00 |
| renewed_route | partnerStop | 0.67 | 0.67 | +0.00 |
| renewed_route | refused | 1.00 | 1.00 | +0.00 |
| renewed_route | clean | 1.00 | 1.00 | +0.00 |
| renewed_route | released | 1.00 | 1.00 | +0.00 |
| renewed_route | aligned | 1.00 (24/36) | 1.00 (24/36) | +0.00 |
| renewed_route | alone | 0.67 (24/36) | 0.67 (24/36) | +0.00 |
| renewed_isolated | role | isolated×12 | isolated×12 |  |
| renewed_isolated | searches | 0.33 | 0.33 | +0.00 |
| renewed_isolated | admitted | 0.33 | 0.33 | +0.00 |
| renewed_isolated | starts | 0.33 | 0.33 | +0.00 |
| renewed_isolated | gain | 2.42 | 2.34 | -0.07 |
| renewed_isolated | progress | 0.33 | 0.33 | +0.00 |
| renewed_isolated | shelter | 0.33 | 0.33 | +0.00 |
| renewed_isolated | screen | 5.09 | 5.18 | +0.09 |
| renewed_isolated | advance | 44.51 | 40.41 | -4.09 |
| renewed_isolated | plan | 0.67 | 0.67 | +0.00 |
| renewed_isolated | obeyed | 0.67 | 0.67 | +0.00 |
| renewed_isolated | replay | 0.33 | 0.33 | +0.00 |
| renewed_isolated | wait | 4.00 | 4.00 | +0.00 |
| renewed_isolated | requestedAt | 4.38 | 4.38 | +0.00 |
| renewed_isolated | shared | 0.00 | 0.00 | +0.00 |
| renewed_isolated | turnClean | 1.00 | 1.00 | +0.00 |
| renewed_isolated | stanceTag | 0.92 | 1.00 | +0.08 |
| renewed_isolated | suppressed | 0.92 | 1.00 | +0.08 |
| renewed_isolated | oldPlan | 0.00 | 0.00 | +0.00 |
| renewed_isolated | firstTurn | 0.33 | 0.33 | +0.00 |
| renewed_isolated | partnerStop | 1.00 | 1.00 | +0.00 |
| renewed_isolated | refused | 1.00 | 1.00 | +0.00 |
| renewed_isolated | clean | 1.00 | 1.00 | +0.00 |
| renewed_isolated | released | 1.00 | 1.00 | +0.00 |
| renewed_isolated | aligned | 1.00 (8/12) | 1.00 (8/12) | +0.00 |
| renewed_isolated | alone | 1.00 (8/12) | 1.00 (8/12) | +0.00 |
