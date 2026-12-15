# bCombat A/B benchmark

- Artifact manifest v1 · ab1-96be3a1d5efa · 3537eee8d640492e046c660d9a8b8ae89ea60296d4229434a245d33d030cac69
- **base**: `Git build` (91575ab67064155fbb65504af39040bf87a86842)
- **head**: `Git build` (7bde7bfdfd2d5e95b1862b217be6cb19ce0d8eed)
- Benchmarks: bench_launch_reaction, bench_launch_repeat. 4 repeat(s) and 5 container(s) per build, 239 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_launch_reaction

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| refusal_path | initialSearch | 0.00 | 0.00 | +0.00 |
| refusal_path | initialIssue | 0.00 | 0.00 | +0.00 |
| refusal_path | searches | 1.00 | 0.75 | -0.25 |
| refusal_path | issued | 0.50 | 0.38 | -0.12 |
| refusal_path | method | hop×16, none×16 | none×20, hop×12 |  |
| refusal_path | progress | 9.38 | 7.08 | -2.30 |
| refusal_path | moved | 0.50 | 0.38 | -0.12 |
| refusal_path | offered | 0.50 | 0.50 | +0.00 |
| refusal_path | wall | 0.50 | 0.50 | +0.00 |
| refusal_path | wait | 10.25 | 10.25 | +0.00 |
| refusal_path | actualWait | 10.32 | 10.35 | +0.03 |
| refusal_path | stamp | na (0/32) | 10.00 (16/32) |  |
| refusal_path | speed | 0.00 | 0.00 | +0.00 |
| refusal_path | clearView | 1.00 | 1.00 | +0.00 |
| refusal_path | canSmoke | 1.00 (16/32) | 1.00 (16/32) | +0.00 |
| refusal_path | released | 0.50 | 0.38 | -0.12 |
| refusal_path | started | 0.00 | 0.00 | +0.00 |
| refusal_path | veto | 0.50 | 0.50 | +0.00 |
| refusal_path | alignment | 0.00 | 0.00 | +0.00 |
| refusal_path | clean | 1.00 | 1.00 | +0.00 |
| refusal_path | eligible | 1.00 | 1.00 | +0.00 |
| refusal_path | open | 1.00 | 1.00 | +0.00 |
| refusal_path | throttled | 0.00 | 0.25 | +0.25 |
| refusal_path | move | 0.50 | 0.38 | -0.12 |
| refusal_path | smoke | 0.50 | 0.38 | -0.12 |
| refusal_path | shelter | 0.50 | 0.38 | -0.12 |
| refusal_path | denied | 0.38 | 0.28 | -0.09 |
| refusal_waypoint | initialSearch | 0.00 | 0.00 | +0.00 |
| refusal_waypoint | initialIssue | 0.00 | 0.00 | +0.00 |
| refusal_waypoint | searches | 1.00 | 0.75 | -0.25 |
| refusal_waypoint | issued | 0.50 | 0.38 | -0.12 |
| refusal_waypoint | method | hop×16, none×16 | none×20, hop×12 |  |
| refusal_waypoint | progress | 9.38 | 7.07 | -2.31 |
| refusal_waypoint | moved | 0.50 | 0.38 | -0.12 |
| refusal_waypoint | offered | 0.50 | 0.50 | +0.00 |
| refusal_waypoint | wall | 0.50 | 0.50 | +0.00 |
| refusal_waypoint | wait | 10.25 | 10.25 | +0.00 |
| refusal_waypoint | actualWait | 10.32 | 10.31 | -0.01 |
| refusal_waypoint | stamp | na (0/32) | 10.00 (16/32) |  |
| refusal_waypoint | speed | 0.00 | 0.00 | +0.00 |
| refusal_waypoint | clearView | 1.00 | 1.00 | +0.00 |
| refusal_waypoint | canSmoke | 1.00 (16/32) | 1.00 (16/32) | +0.00 |
| refusal_waypoint | released | 0.50 | 0.38 | -0.12 |
| refusal_waypoint | started | 0.00 | 0.00 | +0.00 |
| refusal_waypoint | veto | 0.50 | 0.50 | +0.00 |
| refusal_waypoint | alignment | 0.50 | 0.50 | +0.00 |
| refusal_waypoint | clean | 1.00 | 1.00 | +0.00 |
| refusal_waypoint | eligible | 1.00 | 1.00 | +0.00 |
| refusal_waypoint | open | 1.00 | 1.00 | +0.00 |
| refusal_waypoint | throttled | 0.00 | 0.25 | +0.25 |
| refusal_waypoint | move | 0.50 | 0.38 | -0.12 |
| refusal_waypoint | smoke | 0.50 | 0.38 | -0.12 |
| refusal_waypoint | shelter | 0.50 | 0.38 | -0.12 |
| refusal_waypoint | denied | 0.34 | 0.31 | -0.03 |
| refusal_budget | initialSearch | 0.50 | 0.50 | +0.00 |
| refusal_budget | initialIssue | 0.00 | 0.00 | +0.00 |
| refusal_budget | searches | 0.75 | 0.50 | -0.25 |
| refusal_budget | issued | 0.38 | 0.25 | -0.12 |
| refusal_budget | method | none×20, hop×12 | none×24, hop×8 |  |
| refusal_budget | progress | 7.08 | 4.75 | -2.33 |
| refusal_budget | moved | 0.38 | 0.25 | -0.12 |
| refusal_budget | offered | 0.50 | 0.50 | +0.00 |
| refusal_budget | wall | 0.50 | 0.50 | +0.00 |
| refusal_budget | wait | 0.98 | 0.98 | +0.00 |
| refusal_budget | actualWait | 1.02 | 1.02 | -0.00 |
| refusal_budget | stamp | 0.00 (16/32) | 10.00 (16/32) | +10.00 |
| refusal_budget | speed | 0.00 | 0.00 | +0.00 |
| refusal_budget | clearView | 1.00 | 1.00 | +0.00 |
| refusal_budget | canSmoke | 1.00 (16/32) | 1.00 (16/32) | +0.00 |
| refusal_budget | released | 0.38 | 0.25 | -0.12 |
| refusal_budget | started | 0.00 | 0.00 | +0.00 |
| refusal_budget | veto | 0.50 | 0.50 | +0.00 |
| refusal_budget | alignment | 0.00 | 0.00 | +0.00 |
| refusal_budget | clean | 0.94 | 0.94 | +0.00 |
| refusal_budget | eligible | 1.00 | 1.00 | +0.00 |
| refusal_budget | open | 1.00 | 1.00 | +0.00 |
| refusal_budget | throttled | 0.25 | 0.50 | +0.25 |
| refusal_budget | move | 0.38 | 0.25 | -0.12 |
| refusal_budget | smoke | 0.38 | 0.25 | -0.12 |
| refusal_budget | shelter | 0.38 | 0.25 | -0.12 |
| refusal_budget | denied | 0.34 | 0.22 | -0.12 |

## bench_launch_repeat

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| repeat_engagement | role | conflict×12, lift×12, stable×12 | conflict×12, lift×12, stable×12 |  |
| repeat_engagement | searches | 4.00 | 1.00 | -3.00 |
| repeat_engagement | admitted | 4.00 | 1.00 | -3.00 |
| repeat_engagement | starts | 0.67 | 0.33 | -0.33 |
| repeat_engagement | gain | 4.64 | 2.31 | -2.32 |
| repeat_engagement | progress | 0.67 | 0.33 | -0.33 |
| repeat_engagement | shelter | 0.67 | 0.33 | -0.33 |
| repeat_engagement | screen | 4.33 | 2.59 | -1.74 |
| repeat_engagement | advance | 57.21 | 63.53 | +6.32 |
| repeat_engagement | plan | 1.00 | 1.00 | +0.00 |
| repeat_engagement | obeyed | 1.00 | 1.00 | +0.00 |
| repeat_engagement | replay | 0.67 | 0.33 | -0.33 |
| repeat_engagement | useful | 1.77 | 1.58 | -0.19 |
| repeat_engagement | afterCut | 2.25 (5/36) | na (0/36) |  |
| repeat_engagement | firstShot | 1.17 (20/36) | 1.60 (25/36) | +0.43 |
| repeat_engagement | cues | 16.00 | 16.00 | +0.00 |
| repeat_engagement | openers | 16.00 | 16.00 | +0.00 |
| repeat_engagement | early | 0.00 | 0.00 | +0.00 |
| repeat_engagement | refusals | 3.33 | 0.67 | -2.67 |
| repeat_engagement | shots | 1.89 | 3.53 | +1.64 |
| repeat_engagement | displaced | 1.17 | 0.00 | -1.17 |
| repeat_engagement | cutShot | 0.31 | 0.00 | -0.31 |
| repeat_engagement | level | 45.00 | 43.86 | -1.14 |
| renewed_route | role | edit×12, pointSplit×12, split×12 | edit×12, pointSplit×12, split×12 |  |
| renewed_route | searches | 0.67 | 0.33 | -0.33 |
| renewed_route | admitted | 0.67 | 0.33 | -0.33 |
| renewed_route | starts | 0.67 | 0.33 | -0.33 |
| renewed_route | gain | 4.70 | 2.37 | -2.33 |
| renewed_route | progress | 0.67 | 0.33 | -0.33 |
| renewed_route | shelter | 0.67 | 0.33 | -0.33 |
| renewed_route | screen | 11.19 | 5.08 | -6.12 |
| renewed_route | advance | 44.42 | 44.83 | +0.41 |
| renewed_route | plan | 0.78 | 0.89 | +0.11 |
| renewed_route | obeyed | 0.78 | 0.89 | +0.11 |
| renewed_route | replay | 0.44 | 0.22 | -0.22 |
| renewed_route | wait | 4.00 | 4.00 | +0.00 |
| renewed_route | requestedAt | 4.40 | 4.39 | -0.01 |
| renewed_route | shared | 0.22 | 0.11 | -0.11 |
| renewed_route | turnClean | 1.00 | 1.00 | +0.00 |
| renewed_route | stanceTag | 1.00 | 1.00 | +0.00 |
| renewed_route | suppressed | 1.00 | 1.00 | +0.00 |
| renewed_route | oldPlan | 0.56 | 0.44 | -0.11 |
| renewed_route | firstTurn | 0.00 | 0.00 | +0.00 |
| renewed_route | partnerStop | 0.67 | 0.67 | +0.00 |
| renewed_route | refused | 1.00 | 1.00 | +0.00 |
| renewed_route | clean | 1.00 | 1.00 | +0.00 |
| renewed_route | released | 1.00 | 1.00 | +0.00 |
| renewed_route | aligned | 1.00 (24/36) | 1.00 (24/36) | +0.00 |
| renewed_route | alone | 0.67 (24/36) | 0.67 (24/36) | +0.00 |
| renewed_isolated | role | isolated×12 | isolated×12 |  |
| renewed_isolated | searches | 0.67 | 0.33 | -0.33 |
| renewed_isolated | admitted | 0.67 | 0.33 | -0.33 |
| renewed_isolated | starts | 0.67 | 0.33 | -0.33 |
| renewed_isolated | gain | 4.74 | 2.38 | -2.36 |
| renewed_isolated | progress | 0.67 | 0.33 | -0.33 |
| renewed_isolated | shelter | 0.67 | 0.33 | -0.33 |
| renewed_isolated | screen | 11.21 | 4.99 | -6.21 |
| renewed_isolated | advance | 38.32 | 44.84 | +6.53 |
| renewed_isolated | plan | 0.33 | 0.67 | +0.33 |
| renewed_isolated | obeyed | 0.33 | 0.67 | +0.33 |
| renewed_isolated | replay | 0.67 | 0.33 | -0.33 |
| renewed_isolated | wait | 4.00 | 4.00 | +0.00 |
| renewed_isolated | requestedAt | 4.39 | 4.38 | -0.00 |
| renewed_isolated | shared | 0.00 | 0.00 | +0.00 |
| renewed_isolated | turnClean | 1.00 | 1.00 | +0.00 |
| renewed_isolated | stanceTag | 1.00 | 1.00 | +0.00 |
| renewed_isolated | suppressed | 1.00 | 1.00 | +0.00 |
| renewed_isolated | oldPlan | 0.00 | 0.00 | +0.00 |
| renewed_isolated | firstTurn | 0.67 | 0.33 | -0.33 |
| renewed_isolated | partnerStop | 1.00 | 1.00 | +0.00 |
| renewed_isolated | refused | 1.00 | 1.00 | +0.00 |
| renewed_isolated | clean | 1.00 | 1.00 | +0.00 |
| renewed_isolated | released | 1.00 | 1.00 | +0.00 |
| renewed_isolated | aligned | 1.00 (8/12) | 1.00 (8/12) | +0.00 |
| renewed_isolated | alone | 1.00 (8/12) | 1.00 (8/12) | +0.00 |
