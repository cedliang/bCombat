# bCombat A/B benchmark

- Artifact manifest v1 · ab1-9b3b152c4935 · 38778a4e1ba65101304a2674a6de4b95cf6c7e1c5af63484d5403924b6ac07e1
- **base**: `Git build` (23b407c0533b89c8ca6e15c3facfe11c5a8486ce)
- **head**: `Git build` (23b407c0533b89c8ca6e15c3facfe11c5a8486ce)
- Benchmarks: bench_cover_launch, bench_cover_waypoint, bench_launch_reaction. 4 repeat(s) and 4 container(s) per build, 389 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_cover_launch

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| launch_move | started | 0.00 | 0.00 | +0.00 |
| launch_move | delay | na (0/16) | na (0/16) |  |
| launch_move | eastPeak | 0.00 | 0.00 | +0.00 |
| launch_move | finalEast | -24.50 | -24.45 | +0.05 |
| launch_move | physical | 1.00 | 1.00 | +0.00 |
| launch_stop | started | 0.00 | 0.00 | +0.00 |
| launch_stop | delay | na (0/16) | na (0/16) |  |
| launch_stop | eastPeak | 0.00 | 0.00 | +0.00 |
| launch_stop | finalEast | -0.00 | -0.00 | +0.00 |
| launch_stop | physical | 1.00 | 1.00 | +0.00 |
| launch_clear | started | 1.00 | 1.00 | +0.00 |
| launch_clear | delay | 0.04 | 0.04 | +0.00 |
| launch_clear | eastPeak | 14.18 | 14.20 | +0.02 |
| launch_clear | finalEast | 14.18 | 14.20 | +0.02 |
| launch_clear | physical | 1.00 | 1.00 | +0.00 |

## bench_cover_waypoint

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| route_edit | case | advance×4, delete×4, edit×4, gain×4, hold×4, replace×4, settled×4, type×4 | advance×4, delete×4, edit×4, gain×4, hold×4, replace×4, settled×4, type×4 |  |
| route_edit | first | walk×24, none×8 | walk×24, none×8 |  |
| route_edit | approach | 14.03 | 14.01 | -0.03 |
| route_edit | delay | 0.03 (24/32) | 0.03 (24/32) | -0.00 |
| route_edit | offset | 0.00 (24/32) | 0.00 (24/32) | +0.00 |
| route_edit | gain | 23.30 | 23.54 | +0.23 |
| route_edit | controlGain | 63.73 | 62.13 | -1.60 |
| route_edit | started | 0.75 | 0.75 | +0.00 |
| route_edit | arrived | 0.75 | 0.75 | +0.00 |
| route_edit | replay | 0.62 | 0.62 | +0.00 |
| route_edit | control | 1.00 | 1.00 | +0.00 |
| route_edit | obeyed | 0.25 | 0.25 | +0.00 |
| route_edit | roster | 0.25 | 0.25 | +0.00 |
| route_edit | clean | 1.00 | 1.00 | +0.00 |
| route_edit | alignment | 0.00 | 0.00 | +0.00 |
| route_edit | orderChanged | 0.12 | 0.12 | +0.00 |
| route_edit | pendingAfterVeto | 0.00 | 0.00 | +0.00 |
| route_edit | matches | 0.25 | 0.25 | +0.00 |
| route_unchanged | case | append×4, index×4, radius×4, refresh×4, reuse×4, shape×4, sibling×4, steady×4 | append×4, index×4, radius×4, refresh×4, reuse×4, shape×4, sibling×4, steady×4 |  |
| route_unchanged | first | walk×32 | walk×32 |  |
| route_unchanged | approach | 18.69 | 18.73 | +0.04 |
| route_unchanged | delay | 0.06 | 0.06 | +0.00 |
| route_unchanged | offset | 0.81 | 0.81 | +0.00 |
| route_unchanged | gain | 57.19 | 58.01 | +0.82 |
| route_unchanged | controlGain | 57.06 | 56.98 | -0.09 |
| route_unchanged | started | 1.00 | 1.00 | +0.00 |
| route_unchanged | arrived | 1.00 | 1.00 | +0.00 |
| route_unchanged | replay | 0.00 | 0.00 | +0.00 |
| route_unchanged | control | 1.00 | 1.00 | +0.00 |
| route_unchanged | obeyed | 1.00 | 1.00 | +0.00 |
| route_unchanged | roster | 1.00 | 1.00 | +0.00 |
| route_unchanged | clean | 1.00 | 1.00 | +0.00 |
| route_unchanged | alignment | 0.00 | 0.00 | +0.00 |
| route_unchanged | orderChanged | 0.00 | 0.00 | +0.00 |
| route_unchanged | pendingAfterVeto | 0.00 | 0.00 | +0.00 |
| route_unchanged | matches | 1.00 | 1.00 | +0.00 |
| route_roles | case | acting×4, isolated×4, private×4, sameTeam×4, solo×4, team×4 | acting×4, isolated×4, private×4, sameTeam×4, solo×4, team×4 |  |
| route_roles | first | walk×24 | walk×24 |  |
| route_roles | approach | 18.72 | 18.70 | -0.02 |
| route_roles | delay | 0.07 | 0.07 | -0.00 |
| route_roles | offset | 1.17 | 1.12 | -0.04 |
| route_roles | gain | 30.19 | 29.68 | -0.51 |
| route_roles | controlGain | 67.76 | 68.31 | +0.55 |
| route_roles | started | 1.00 | 1.00 | +0.00 |
| route_roles | arrived | 1.00 | 1.00 | +0.00 |
| route_roles | replay | 0.83 | 0.83 | +0.00 |
| route_roles | control | 1.00 | 1.00 | +0.00 |
| route_roles | obeyed | 0.33 | 0.33 | +0.00 |
| route_roles | roster | 0.50 | 0.50 | +0.00 |
| route_roles | clean | 1.00 | 1.00 | +0.00 |
| route_roles | alignment | 0.00 | 0.00 | +0.00 |
| route_roles | orderChanged | 0.00 | 0.00 | +0.00 |
| route_roles | pendingAfterVeto | 0.00 | 0.00 | +0.00 |
| route_roles | matches | 0.17 | 0.17 | +0.00 |
| route_returns | case | duoCover×4, join×4, leaderFirst×4, offRoute×4, partnerFirst×4, pointJoin×4, pointSplit×4, sameMove×4, split×4 | duoCover×4, join×4, leaderFirst×4, offRoute×4, partnerFirst×4, pointJoin×4, pointSplit×4, sameMove×4, split×4 |  |
| route_returns | first | walk×36 | walk×36 |  |
| route_returns | approach | 18.72 | 18.71 | -0.01 |
| route_returns | delay | 0.21 | 0.22 | +0.01 |
| route_returns | offset | 5.11 | 5.25 | +0.14 |
| route_returns | gain | 34.80 | 34.63 | -0.16 |
| route_returns | controlGain | 62.28 | 62.00 | -0.28 |
| route_returns | started | 1.00 | 1.00 | +0.00 |
| route_returns | arrived | 1.00 | 1.00 | +0.00 |
| route_returns | replay | 0.78 | 0.78 | +0.00 |
| route_returns | control | 1.00 | 1.00 | +0.00 |
| route_returns | obeyed | 0.44 | 0.44 | +0.00 |
| route_returns | roster | 0.89 | 0.89 | +0.00 |
| route_returns | clean | 1.00 | 1.00 | +0.00 |
| route_returns | alignment | 0.00 | 0.00 | +0.00 |
| route_returns | returnChanged | 0.00 | 0.00 | +0.00 |
| route_returns | attachedBefore | 0.78 | 0.78 | +0.00 |
| route_returns | attachedAfter | 0.22 | 0.22 | +0.00 |
| route_returns | partnerStarts | 2.00 (12/36) | 2.00 (12/36) | +0.00 |
| route_returns | orderChanged | 0.00 | 0.00 | +0.00 |
| route_returns | pendingAfterVeto | 0.00 | 0.00 | +0.00 |
| route_returns | matches | 0.44 | 0.44 | +0.00 |
| route_pending | case | delete×4, edit×4, gain×4, index×4, radius×4, steady×4, team×4, type×4 | delete×4, edit×4, gain×4, index×4, radius×4, steady×4, team×4, type×4 |  |
| route_pending | first | walk×32 | walk×32 |  |
| route_pending | approach | 18.71 | 18.73 | +0.01 |
| route_pending | delay | 0.03 | 0.03 | -0.00 |
| route_pending | offset | 0.03 | 0.00 | -0.03 |
| route_pending | gain | 35.18 | 34.96 | -0.22 |
| route_pending | controlGain | 61.44 | 62.11 | +0.67 |
| route_pending | started | 1.00 | 1.00 | +0.00 |
| route_pending | arrived | 1.00 | 1.00 | +0.00 |
| route_pending | replay | 0.50 | 0.50 | +0.00 |
| route_pending | control | 1.00 | 1.00 | +0.00 |
| route_pending | obeyed | 0.50 | 0.50 | +0.00 |
| route_pending | roster | 0.38 | 0.38 | +0.00 |
| route_pending | clean | 1.00 | 1.00 | +0.00 |
| route_pending | alignment | 0.00 | 0.00 | +0.00 |
| route_pending | orderChanged | 0.00 | 0.00 | +0.00 |
| route_pending | pendingAfterVeto | 0.00 | 0.00 | +0.00 |
| route_pending | matches | 0.38 | 0.38 | +0.00 |
| route_shelter | case | advance×4, append×4, edit×4, gain×4, private×4, solo×4, steady×4, team×4 | advance×4, append×4, edit×4, gain×4, private×4, solo×4, steady×4, team×4 |  |
| route_shelter | speed | 1.93 | 1.52 | -0.41 |
| route_shelter | open | 1.00 | 1.00 | +0.00 |
| route_shelter | choice | cover×32 | cover×32 |  |
| route_shelter | admitted | 1.00 | 1.00 | +0.00 |
| route_shelter | probe | 1.00 | 1.00 | +0.00 |
| route_shelter | started | 1.00 | 1.00 | +0.00 |
| route_shelter | first | walk×13, hop×12, none×7 | walk×13, hop×12, none×7 |  |
| route_shelter | alignment | 0.00 | 0.00 | +0.00 |
| route_shelter | shelter | 0.78 | 0.78 | +0.00 |
| route_shelter | screenTime | 6.14 | 5.89 | -0.25 |
| route_shelter | obeyed | 0.72 | 0.75 | +0.03 |
| route_shelter | gain | 25.43 | 24.13 | -1.30 |
| route_shelter | travelFree | 1.00 | 1.00 | +0.00 |
| route_shelter | suppression | 1.00 | 1.00 | +0.00 |
| route_shelter | stanceTag | 1.00 | 1.00 | +0.00 |
| route_shelter | afterRelease | 1.00 | 1.00 | +0.00 |
| return_shelter | case | join×4, leaderFirst×4, offRoute×4, oneOfTwo×4, partnerFirst×4, pointJoin×4, pointSplit×4, sameMove×4, split×4 | join×4, leaderFirst×4, offRoute×4, oneOfTwo×4, partnerFirst×4, pointJoin×4, pointSplit×4, sameMove×4, split×4 |  |
| return_shelter | speed | 1.83 | 1.48 | -0.35 |
| return_shelter | open | 1.00 | 1.00 | +0.00 |
| return_shelter | choice | cover×36 | cover×36 |  |
| return_shelter | admitted | 1.00 | 1.00 | +0.00 |
| return_shelter | probe | 1.00 | 1.00 | +0.00 |
| return_shelter | started | 1.00 | 1.00 | +0.00 |
| return_shelter | first | hop×20, walk×16 | hop×23, walk×13 |  |
| return_shelter | alignment | 0.00 | 0.00 | +0.00 |
| return_shelter | shelter | 1.00 | 1.00 | +0.00 |
| return_shelter | screenTime | 7.48 | 7.58 | +0.11 |
| return_shelter | obeyed | 0.67 | 0.75 | +0.08 |
| return_shelter | gain | 19.68 | 21.56 | +1.88 |
| return_shelter | travelFree | 1.00 | 1.00 | +0.00 |
| return_shelter | suppression | 1.00 | 1.00 | +0.00 |
| return_shelter | stanceTag | 1.00 | 1.00 | +0.00 |
| return_shelter | afterRelease | 1.00 | 1.00 | +0.00 |
| return_shelter | returnChanged | 0.00 | 0.00 | +0.00 |
| return_shelter | attachedBefore | 0.78 | 0.78 | +0.00 |
| return_shelter | attachedAfter | 0.44 | 0.53 | +0.08 |
| return_shelter | membersAtIssue | 1.78 | 1.83 | +0.06 |
| return_shelter | partnerOpen | 1.00 (12/36) | 1.00 (12/36) | +0.00 |
| return_shelter | partnerAdmitted | 1.00 (12/36) | 1.00 (12/36) | +0.00 |
| return_shelter | partnerFirstMove | na×24, hop×4, none×4, walk×4 | na×24, hop×9, walk×2, none×1 |  |
| return_shelter | partnerShelter | 0.67 (12/36) | 0.75 (12/36) | +0.08 |
| return_shelter | partnerGain | 13.99 (12/36) | 17.54 (12/36) | +3.55 |
| return_shelter | partnerFree | 1.00 (12/36) | 1.00 (12/36) | +0.00 |
| route_hops | case | cross×4, fallback×4, hop×4, hopClear×4, opening×4, openingClear×4 | cross×4, fallback×4, hop×4, hopClear×4, opening×4, openingClear×4 |  |
| route_hops | first | walk×16, hop×8 | walk×14, hop×9, none×1 |  |
| route_hops | approach | 10.33 | 8.78 | -1.55 |
| route_hops | delay | 0.06 | 0.06 (23/24) | -0.00 |
| route_hops | offset | 0.04 | 0.00 (23/24) | -0.04 |
| route_hops | gain | 40.39 | 42.81 | +2.42 |
| route_hops | controlGain | 58.05 | 57.18 | -0.87 |
| route_hops | forwardHop | 1.15 | 1.21 | +0.05 |
| route_hops | started | 1.00 | 0.96 | -0.04 |
| route_hops | arrived | 0.83 | 0.75 | -0.08 |
| route_hops | replay | 0.33 | 0.25 | -0.08 |
| route_hops | control | 1.00 | 1.00 | +0.00 |
| route_hops | obeyed | 0.67 | 0.75 | +0.08 |
| route_hops | roster | 0.67 | 0.75 | +0.08 |
| route_hops | clean | 1.00 | 1.00 | +0.00 |
| route_hops | alignment | 0.00 | 0.00 | +0.00 |
| route_hops | orderChanged | 0.00 | 0.04 | +0.04 |
| route_hops | pendingAfterVeto | 0.00 | 0.00 | +0.00 |
| route_hops | matches | 0.67 | 0.75 | +0.08 |

## bench_launch_reaction

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| refusal_path | offered | 0.50 | 0.50 | +0.00 |
| refusal_path | wall | 0.50 | 0.50 | +0.00 |
| refusal_path | wait | 10.25 | 10.25 | +0.00 |
| refusal_path | actualWait | 10.32 | 10.34 | +0.02 |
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
| refusal_waypoint | offered | 0.50 | 0.50 | +0.00 |
| refusal_waypoint | wall | 0.50 | 0.50 | +0.00 |
| refusal_waypoint | wait | 10.25 | 10.25 | +0.00 |
| refusal_waypoint | actualWait | 10.32 | 10.34 | +0.02 |
| refusal_waypoint | stamp | 10.00 (16/32) | 10.00 (16/32) | +0.00 |
| refusal_waypoint | speed | 0.33 | 0.50 | +0.17 |
| refusal_waypoint | clearView | 1.00 | 1.00 | +0.00 |
| refusal_waypoint | canSmoke | 0.69 (16/32) | 0.75 (16/32) | +0.06 |
| refusal_waypoint | released | 0.25 | 0.31 | +0.06 |
| refusal_waypoint | started | 0.50 | 0.50 | +0.00 |
| refusal_waypoint | veto | 0.00 | 0.00 | +0.00 |
| refusal_waypoint | alignment | 0.00 | 0.00 | +0.00 |
| refusal_waypoint | clean | 0.50 | 0.50 | +0.00 |
| refusal_waypoint | eligible | 1.00 | 1.00 | +0.00 |
| refusal_waypoint | open | 1.00 | 1.00 | +0.00 |
| refusal_waypoint | throttled | 0.25 | 0.25 | +0.00 |
| refusal_waypoint | move | 0.34 | 0.31 | -0.03 |
| refusal_waypoint | smoke | 0.28 | 0.31 | +0.03 |
| refusal_waypoint | shelter | 0.34 | 0.31 | -0.03 |
| refusal_waypoint | denied | 0.25 | 0.28 | +0.03 |
