# bCombat A/B benchmark

- Artifact manifest v1 · ab1-c4f26a971bfb · 9e5b61bbd57f01682408703f4a61f5e2960b8a1fb9375200cdd1a823a1fb0adb
- **base**: `Git build` (3ffd508d5472958ef3d60026beced0287fd9c0f5)
- **head**: `Git build` (23b407c0533b89c8ca6e15c3facfe11c5a8486ce)
- Benchmarks: bench_cover_launch, bench_cover_waypoint, bench_launch_reaction. 4 repeat(s) and 4 container(s) per build, 388 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_cover_launch

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| launch_move | started | 0.00 | 0.00 | +0.00 |
| launch_move | delay | na (0/16) | na (0/16) |  |
| launch_move | eastPeak | 0.00 | 0.00 | +0.00 |
| launch_move | finalEast | -24.93 | -23.88 | +1.05 |
| launch_move | physical | 1.00 | 1.00 | +0.00 |
| launch_stop | started | 0.00 | 0.00 | +0.00 |
| launch_stop | delay | na (0/16) | na (0/16) |  |
| launch_stop | eastPeak | 0.00 | 0.00 | +0.00 |
| launch_stop | finalEast | -0.00 | -0.00 | +0.00 |
| launch_stop | physical | 1.00 | 1.00 | +0.00 |
| launch_clear | started | 1.00 | 1.00 | +0.00 |
| launch_clear | delay | 0.04 | 0.04 | -0.00 |
| launch_clear | eastPeak | 14.14 | 14.25 | +0.11 |
| launch_clear | finalEast | 14.14 | 14.25 | +0.11 |
| launch_clear | physical | 1.00 | 1.00 | +0.00 |

## bench_cover_waypoint

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| route_edit | case | advance×4, delete×4, edit×4, gain×4, hold×4, replace×4, settled×4, type×4 | advance×4, delete×4, edit×4, gain×4, hold×4, replace×4, settled×4, type×4 |  |
| route_edit | first | none×32 | walk×23, none×9 |  |
| route_edit | approach | 0.01 | 13.46 | +13.45 |
| route_edit | delay | na (0/32) | 0.04 (23/32) |  |
| route_edit | offset | na (0/32) | 0.00 (23/32) |  |
| route_edit | gain | 63.58 | 25.00 | -38.57 |
| route_edit | controlGain | 62.87 | 62.19 | -0.68 |
| route_edit | started | 0.00 | 0.72 | +0.72 |
| route_edit | arrived | 0.00 | 0.72 | +0.72 |
| route_edit | replay | 0.00 | 0.59 | +0.59 |
| route_edit | control | 1.00 | 1.00 | +0.00 |
| route_edit | obeyed | 1.00 | 0.28 | -0.72 |
| route_edit | roster | 1.00 | 0.28 | -0.72 |
| route_edit | clean | 1.00 | 1.00 | +0.00 |
| route_edit | alignment | 0.72 | 0.00 | -0.72 |
| route_edit | orderChanged | 0.16 | 0.16 | +0.00 |
| route_edit | pendingAfterVeto | 0.00 | 0.00 | +0.00 |
| route_edit | matches | 1.00 | 0.28 | -0.72 |
| route_unchanged | case | append×4, index×4, radius×4, refresh×4, reuse×4, shape×4, sibling×4, steady×4 | append×4, index×4, radius×4, refresh×4, reuse×4, shape×4, sibling×4, steady×4 |  |
| route_unchanged | first | walk×32 | walk×32 |  |
| route_unchanged | approach | 18.77 | 18.74 | -0.02 |
| route_unchanged | delay | 0.06 | 0.06 | -0.00 |
| route_unchanged | offset | 0.84 | 0.81 | -0.03 |
| route_unchanged | gain | 56.77 | 59.31 | +2.54 |
| route_unchanged | controlGain | 56.44 | 56.39 | -0.04 |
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
| route_roles | first | none×20, walk×4 | walk×24 |  |
| route_roles | approach | 3.12 | 18.72 | +15.60 |
| route_roles | delay | 0.26 (4/24) | 0.07 | -0.19 |
| route_roles | offset | 6.75 (4/24) | 1.00 | -5.75 |
| route_roles | gain | 57.70 | 29.73 | -27.97 |
| route_roles | controlGain | 68.15 | 67.42 | -0.74 |
| route_roles | started | 0.17 | 1.00 | +0.83 |
| route_roles | arrived | 0.17 | 1.00 | +0.83 |
| route_roles | replay | 0.00 | 0.83 | +0.83 |
| route_roles | control | 1.00 | 1.00 | +0.00 |
| route_roles | obeyed | 0.83 | 0.33 | -0.50 |
| route_roles | roster | 0.83 | 0.50 | -0.33 |
| route_roles | clean | 1.00 | 1.00 | +0.00 |
| route_roles | alignment | 0.83 | 0.00 | -0.83 |
| route_roles | orderChanged | 0.00 | 0.00 | +0.00 |
| route_roles | pendingAfterVeto | 0.00 | 0.00 | +0.00 |
| route_roles | matches | 0.83 | 0.17 | -0.67 |
| route_returns | case | duoCover×4, join×4, leaderFirst×4, offRoute×4, partnerFirst×4, pointJoin×4, pointSplit×4, sameMove×4, split×4 | duoCover×4, join×4, leaderFirst×4, offRoute×4, partnerFirst×4, pointJoin×4, pointSplit×4, sameMove×4, split×4 |  |
| route_returns | first | none×32, walk×4 | walk×36 |  |
| route_returns | approach | 2.10 | 18.68 | +16.58 |
| route_returns | delay | 0.25 (4/36) | 0.21 | -0.04 |
| route_returns | offset | 6.50 (4/36) | 5.08 | -1.42 |
| route_returns | gain | 62.22 | 34.70 | -27.51 |
| route_returns | controlGain | 62.16 | 62.52 | +0.35 |
| route_returns | started | 0.11 | 1.00 | +0.89 |
| route_returns | arrived | 0.11 | 1.00 | +0.89 |
| route_returns | replay | 0.11 | 0.78 | +0.67 |
| route_returns | control | 1.00 | 1.00 | +0.00 |
| route_returns | obeyed | 1.00 | 0.44 | -0.56 |
| route_returns | roster | 1.00 | 0.89 | -0.11 |
| route_returns | clean | 1.00 | 1.00 | +0.00 |
| route_returns | alignment | 0.00 | 0.00 | +0.00 |
| route_returns | returnChanged | 0.89 | 0.00 | -0.89 |
| route_returns | attachedBefore | 0.78 | 0.78 | +0.00 |
| route_returns | attachedAfter | 0.22 | 0.22 | +0.00 |
| route_returns | partnerStarts | 2.00 (12/36) | 2.00 (12/36) | +0.00 |
| route_returns | orderChanged | 0.00 | 0.00 | +0.00 |
| route_returns | pendingAfterVeto | 0.00 | 0.00 | +0.00 |
| route_returns | matches | 1.00 | 0.44 | -0.56 |
| route_pending | case | delete×4, edit×4, gain×4, index×4, radius×4, steady×4, team×4, type×4 | delete×4, edit×4, gain×4, index×4, radius×4, steady×4, team×4, type×4 |  |
| route_pending | first | none×20, walk×12 | walk×32 |  |
| route_pending | approach | 7.08 | 18.73 | +11.65 |
| route_pending | delay | 0.03 (12/32) | 0.03 | -0.00 |
| route_pending | offset | 0.00 (12/32) | 0.00 | +0.00 |
| route_pending | gain | 61.42 | 33.61 | -27.82 |
| route_pending | controlGain | 61.35 | 60.56 | -0.79 |
| route_pending | started | 0.38 | 1.00 | +0.62 |
| route_pending | arrived | 0.38 | 1.00 | +0.62 |
| route_pending | replay | 0.00 | 0.50 | +0.50 |
| route_pending | control | 1.00 | 1.00 | +0.00 |
| route_pending | obeyed | 1.00 | 0.50 | -0.50 |
| route_pending | roster | 1.00 | 0.38 | -0.62 |
| route_pending | clean | 1.00 | 1.00 | +0.00 |
| route_pending | alignment | 0.62 | 0.00 | -0.62 |
| route_pending | orderChanged | 0.00 | 0.00 | +0.00 |
| route_pending | pendingAfterVeto | 0.00 | 0.00 | +0.00 |
| route_pending | matches | 1.00 | 0.38 | -0.62 |
| route_shelter | case | advance×4, append×4, edit×4, gain×4, private×4, solo×4, steady×4, team×4 | advance×4, append×4, edit×4, gain×4, private×4, solo×4, steady×4, team×4 |  |
| route_shelter | speed | 1.92 | 1.64 | -0.28 |
| route_shelter | open | 1.00 | 1.00 | +0.00 |
| route_shelter | choice | cover×32 | cover×32 |  |
| route_shelter | admitted | 1.00 | 1.00 | +0.00 |
| route_shelter | probe | 1.00 | 1.00 | +0.00 |
| route_shelter | started | 0.25 | 0.94 | +0.69 |
| route_shelter | first | none×24, hop×4, walk×4 | walk×13, hop×11, none×8 |  |
| route_shelter | alignment | 0.75 | 0.00 | -0.75 |
| route_shelter | shelter | 0.25 | 0.72 | +0.47 |
| route_shelter | screenTime | 1.95 | 5.60 | +3.65 |
| route_shelter | obeyed | 1.00 | 0.75 | -0.25 |
| route_shelter | gain | 35.96 | 26.22 | -9.73 |
| route_shelter | travelFree | 1.00 | 1.00 | +0.00 |
| route_shelter | suppression | 1.00 | 1.00 | +0.00 |
| route_shelter | stanceTag | 1.00 | 1.00 | +0.00 |
| route_shelter | afterRelease | 1.00 | 1.00 | +0.00 |
| return_shelter | case | join×4, leaderFirst×4, offRoute×4, oneOfTwo×4, partnerFirst×4, pointJoin×4, pointSplit×4, sameMove×4, split×4 | join×4, leaderFirst×4, offRoute×4, oneOfTwo×4, partnerFirst×4, pointJoin×4, pointSplit×4, sameMove×4, split×4 |  |
| return_shelter | speed | 1.36 | 0.81 | -0.55 |
| return_shelter | open | 1.00 | 1.00 | +0.00 |
| return_shelter | choice | cover×36 | cover×36 |  |
| return_shelter | admitted | 1.00 | 1.00 | +0.00 |
| return_shelter | probe | 1.00 | 1.00 | +0.00 |
| return_shelter | started | 0.44 | 1.00 | +0.56 |
| return_shelter | first | none×20, hop×13, walk×3 | hop×27, walk×9 |  |
| return_shelter | alignment | 0.00 | 0.00 | +0.00 |
| return_shelter | shelter | 0.44 | 1.00 | +0.56 |
| return_shelter | screenTime | 3.33 | 7.42 | +4.09 |
| return_shelter | obeyed | 1.00 | 0.72 | -0.28 |
| return_shelter | gain | 29.90 | 23.11 | -6.79 |
| return_shelter | travelFree | 1.00 | 1.00 | +0.00 |
| return_shelter | suppression | 1.00 | 1.00 | +0.00 |
| return_shelter | stanceTag | 1.00 | 1.00 | +0.00 |
| return_shelter | afterRelease | 1.00 | 1.00 | +0.00 |
| return_shelter | returnChanged | 0.56 | 0.00 | -0.56 |
| return_shelter | attachedBefore | 0.78 | 0.78 | +0.00 |
| return_shelter | attachedAfter | 0.56 | 0.50 | -0.06 |
| return_shelter | membersAtIssue | 2.00 (16/36) | 1.83 | -0.17 |
| return_shelter | partnerOpen | 1.00 (12/36) | 1.00 (12/36) | +0.00 |
| return_shelter | partnerAdmitted | 1.00 (12/36) | 1.00 (12/36) | +0.00 |
| return_shelter | partnerFirstMove | na×24, hop×10, none×2 | na×24, hop×10, walk×2 |  |
| return_shelter | partnerShelter | 0.83 (12/36) | 1.00 (12/36) | +0.17 |
| return_shelter | partnerGain | 12.86 (12/36) | 15.85 (12/36) | +2.99 |
| return_shelter | partnerFree | 1.00 (12/36) | 1.00 (12/36) | +0.00 |
| route_hops | case | cross×4, fallback×4, hop×4, hopClear×4, opening×4, openingClear×4 | cross×4, fallback×4, hop×4, hopClear×4, opening×4, openingClear×4 |  |
| route_hops | first | none×12, walk×7, hop×5 | walk×17, hop×7 |  |
| route_hops | approach | 6.07 | 10.19 | +4.12 |
| route_hops | delay | 0.07 (12/24) | 0.06 | -0.01 |
| route_hops | offset | 0.25 (12/24) | 0.12 | -0.12 |
| route_hops | gain | 57.82 | 32.60 | -25.22 |
| route_hops | controlGain | 60.10 | 57.04 | -3.06 |
| route_hops | forwardHop | 1.40 | 0.92 | -0.47 |
| route_hops | started | 0.50 | 1.00 | +0.50 |
| route_hops | arrived | 0.50 | 0.83 | +0.33 |
| route_hops | replay | 0.00 | 0.33 | +0.33 |
| route_hops | control | 1.00 | 1.00 | +0.00 |
| route_hops | obeyed | 1.00 | 0.67 | -0.33 |
| route_hops | roster | 1.00 | 0.67 | -0.33 |
| route_hops | clean | 1.00 | 1.00 | +0.00 |
| route_hops | alignment | 0.50 | 0.00 | -0.50 |
| route_hops | orderChanged | 0.00 | 0.00 | +0.00 |
| route_hops | pendingAfterVeto | 0.00 | 0.00 | +0.00 |
| route_hops | matches | 1.00 | 0.67 | -0.33 |

## bench_launch_reaction

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| refusal_path | offered | 0.50 | 0.50 | +0.00 |
| refusal_path | wall | 0.50 | 0.50 | +0.00 |
| refusal_path | wait | 10.25 | 10.25 | +0.00 |
| refusal_path | actualWait | 10.35 | 10.33 | -0.02 |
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
| refusal_path | denied | 0.25 | 0.22 | -0.03 |
| refusal_waypoint | offered | 0.50 | 0.50 | +0.00 |
| refusal_waypoint | wall | 0.50 | 0.50 | +0.00 |
| refusal_waypoint | wait | 10.25 | 10.25 | +0.00 |
| refusal_waypoint | actualWait | 10.33 | 10.32 | -0.01 |
| refusal_waypoint | stamp | 10.00 (16/32) | 10.00 (16/32) | +0.00 |
| refusal_waypoint | speed | 0.00 | 0.24 | +0.24 |
| refusal_waypoint | clearView | 1.00 | 1.00 | +0.00 |
| refusal_waypoint | canSmoke | 1.00 (16/32) | 0.75 (16/32) | -0.25 |
| refusal_waypoint | released | 0.38 | 0.28 | -0.09 |
| refusal_waypoint | started | 0.00 | 0.50 | +0.50 |
| refusal_waypoint | veto | 0.50 | 0.00 | -0.50 |
| refusal_waypoint | alignment | 0.50 | 0.00 | -0.50 |
| refusal_waypoint | clean | 1.00 | 0.50 | -0.50 |
| refusal_waypoint | eligible | 1.00 | 1.00 | +0.00 |
| refusal_waypoint | open | 1.00 | 1.00 | +0.00 |
| refusal_waypoint | throttled | 0.25 | 0.25 | +0.00 |
| refusal_waypoint | move | 0.38 | 0.31 | -0.06 |
| refusal_waypoint | smoke | 0.38 | 0.34 | -0.03 |
| refusal_waypoint | shelter | 0.38 | 0.31 | -0.06 |
| refusal_waypoint | denied | 0.25 | 0.22 | -0.03 |
