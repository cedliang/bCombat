# bCombat A/B benchmark

- Artifact manifest v1 · ab1-c56f9209c36d · 44a1e74b240dcb042742c7217e99be400e49251b1d57e180a7c1e8ae2c485cdd
- **base**: `Git build` (80981489783ef70dcf991b51c2dc90b2c79fa459)
- **head**: `Git build` (23b407c0533b89c8ca6e15c3facfe11c5a8486ce)
- Benchmarks: bench_cover_waypoint. 4 repeat(s) and 4 container(s) per build, 142 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_cover_waypoint

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| route_edit | case | advance×4, delete×4, edit×4, gain×4, hold×4, replace×4, settled×4, type×4 | advance×4, delete×4, edit×4, gain×4, hold×4, replace×4, settled×4, type×4 |  |
| route_edit | first | walk×28, none×4 | walk×24, none×8 |  |
| route_edit | approach | 16.31 | 14.03 | -2.27 |
| route_edit | delay | 0.06 (28/32) | 0.03 (24/32) | -0.03 |
| route_edit | offset | 0.89 (28/32) | 0.00 (24/32) | -0.89 |
| route_edit | gain | 61.83 | 23.39 | -38.44 |
| route_edit | controlGain | 61.93 | 63.01 | +1.08 |
| route_edit | started | 0.88 | 0.75 | -0.12 |
| route_edit | arrived | 0.88 | 0.75 | -0.12 |
| route_edit | replay | 0.12 | 0.62 | +0.50 |
| route_edit | control | 1.00 | 1.00 | +0.00 |
| route_edit | obeyed | 1.00 | 0.25 | -0.75 |
| route_edit | roster | 0.88 | 0.25 | -0.62 |
| route_edit | clean | 1.00 | 1.00 | +0.00 |
| route_edit | alignment | 0.00 | 0.00 | +0.00 |
| route_edit | orderChanged | 0.00 | 0.12 | +0.12 |
| route_edit | pendingAfterVeto | 0.00 | 0.00 | +0.00 |
| route_edit | matches | 0.88 | 0.25 | -0.62 |
| route_roles | case | acting×4, isolated×4, private×4, sameTeam×4, solo×4, team×4 | acting×4, isolated×4, private×4, sameTeam×4, solo×4, team×4 |  |
| route_roles | first | walk×24 | walk×24 |  |
| route_roles | approach | 18.64 | 18.73 | +0.08 |
| route_roles | delay | 0.07 | 0.07 | -0.00 |
| route_roles | offset | 1.17 | 1.12 | -0.04 |
| route_roles | gain | 30.30 | 30.29 | -0.01 |
| route_roles | controlGain | 68.14 | 67.76 | -0.38 |
| route_roles | started | 1.00 | 1.00 | +0.00 |
| route_roles | arrived | 1.00 | 1.00 | +0.00 |
| route_roles | replay | 0.50 | 0.83 | +0.33 |
| route_roles | control | 1.00 | 1.00 | +0.00 |
| route_roles | obeyed | 0.17 | 0.33 | +0.17 |
| route_roles | roster | 0.50 | 0.50 | +0.00 |
| route_roles | clean | 1.00 | 1.00 | +0.00 |
| route_roles | alignment | 0.00 | 0.00 | +0.00 |
| route_roles | orderChanged | 0.00 | 0.00 | +0.00 |
| route_roles | pendingAfterVeto | 0.00 | 0.00 | +0.00 |
| route_roles | matches | 0.17 | 0.17 | +0.00 |
| route_returns | case | duoCover×4, join×4, leaderFirst×4, offRoute×4, partnerFirst×4, pointJoin×4, pointSplit×4, sameMove×4, split×4 | duoCover×4, join×4, leaderFirst×4, offRoute×4, partnerFirst×4, pointJoin×4, pointSplit×4, sameMove×4, split×4 |  |
| route_returns | first | walk×36 | walk×36 |  |
| route_returns | approach | 18.70 | 18.71 | +0.01 |
| route_returns | delay | 0.22 | 0.21 | -0.00 |
| route_returns | offset | 5.25 | 5.25 | +0.00 |
| route_returns | gain | 32.79 | 34.70 | +1.92 |
| route_returns | controlGain | 62.70 | 62.65 | -0.04 |
| route_returns | started | 1.00 | 1.00 | +0.00 |
| route_returns | arrived | 1.00 | 1.00 | +0.00 |
| route_returns | replay | 0.56 | 0.78 | +0.22 |
| route_returns | control | 1.00 | 1.00 | +0.00 |
| route_returns | obeyed | 0.44 | 0.44 | +0.00 |
| route_returns | roster | 0.67 | 0.89 | +0.22 |
| route_returns | clean | 1.00 | 1.00 | +0.00 |
| route_returns | alignment | 0.00 | 0.00 | +0.00 |
| route_returns | returnChanged | 0.00 | 0.00 | +0.00 |
| route_returns | attachedBefore | 0.78 | 0.78 | +0.00 |
| route_returns | attachedAfter | 0.22 | 0.22 | +0.00 |
| route_returns | partnerStarts | 2.00 (12/36) | 2.00 (12/36) | +0.00 |
| route_returns | orderChanged | 0.00 | 0.00 | +0.00 |
| route_returns | pendingAfterVeto | 0.00 | 0.00 | +0.00 |
| route_returns | matches | 0.33 | 0.44 | +0.11 |
| route_pending | case | delete×4, edit×4, gain×4, index×4, radius×4, steady×4, team×4, type×4 | delete×4, edit×4, gain×4, index×4, radius×4, steady×4, team×4, type×4 |  |
| route_pending | first | walk×32 | walk×32 |  |
| route_pending | approach | 18.72 | 18.72 | -0.00 |
| route_pending | delay | 0.03 | 0.03 | +0.00 |
| route_pending | offset | 0.00 | 0.00 | +0.00 |
| route_pending | gain | 35.26 | 33.73 | -1.54 |
| route_pending | controlGain | 61.59 | 61.26 | -0.33 |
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
