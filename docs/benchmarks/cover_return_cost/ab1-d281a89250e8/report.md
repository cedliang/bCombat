# bCombat A/B benchmark

- Artifact manifest v1 · ab1-d281a89250e8 · 470ebf262cc03f79d8c2f1c26899535ea90181a5e14a8d0c1c3d1919e096f7fa
- **base**: `Git build` (1b5a9fc4bde4624fe200bbdf0ecdecdfde425a5e)
- **head**: `Git build` (1b5a9fc4bde4624fe200bbdf0ecdecdfde425a5e)
- Benchmarks: bench_cover_waypoint. 8 repeat(s) and 8 container(s) per build, 345 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_cover_waypoint

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| route_returns | case | duoCover×8, join×8, leaderFirst×8, offRoute×8, partnerFirst×8, pointJoin×8, pointSplit×8, sameMove×8, split×8 | duoCover×8, join×8, leaderFirst×8, offRoute×8, partnerFirst×8, pointJoin×8, pointSplit×8, sameMove×8, split×8 |  |
| route_returns | first | walk×72 | walk×72 |  |
| route_returns | approach | 18.71 | 18.70 | -0.01 |
| route_returns | delay | 0.22 | 0.22 | -0.00 |
| route_returns | offset | 5.35 | 5.24 | -0.11 |
| route_returns | gain | 34.99 | 34.47 | -0.52 |
| route_returns | controlGain | 62.98 | 62.50 | -0.47 |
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
| route_returns | partnerStarts | 2.00 (24/72) | 2.00 (24/72) | +0.00 |
| route_returns | orderChanged | 0.00 | 0.00 | +0.00 |
| route_returns | pendingAfterVeto | 0.00 | 0.00 | +0.00 |
| route_returns | matches | 0.44 | 0.44 | +0.00 |
| return_shelter | case | join×8, leaderFirst×8, offRoute×8, oneOfTwo×8, partnerFirst×8, pointJoin×8, pointSplit×8, sameMove×8, split×8 | join×8, leaderFirst×8, offRoute×8, oneOfTwo×8, partnerFirst×8, pointJoin×8, pointSplit×8, sameMove×8, split×8 |  |
| return_shelter | speed | 1.16 | 1.81 | +0.65 |
| return_shelter | open | 1.00 | 1.00 | +0.00 |
| return_shelter | choice | cover×72 | cover×72 |  |
| return_shelter | admitted | 1.00 | 1.00 | +0.00 |
| return_shelter | probe | 1.00 | 1.00 | +0.00 |
| return_shelter | started | 1.00 | 1.00 | +0.00 |
| return_shelter | first | hop×52, walk×20 | hop×39, walk×33 |  |
| return_shelter | alignment | 0.00 | 0.00 | +0.00 |
| return_shelter | shelter | 1.00 | 1.00 | +0.00 |
| return_shelter | screenTime | 7.34 | 7.54 | +0.20 |
| return_shelter | obeyed | 0.74 | 0.72 | -0.01 |
| return_shelter | gain | 23.52 | 22.15 | -1.38 |
| return_shelter | travelFree | 1.00 | 1.00 | +0.00 |
| return_shelter | suppression | 1.00 | 1.00 | +0.00 |
| return_shelter | stanceTag | 1.00 | 1.00 | +0.00 |
| return_shelter | afterRelease | 1.00 | 1.00 | +0.00 |
| return_shelter | returnChanged | 0.00 | 0.00 | +0.00 |
| return_shelter | attachedBefore | 0.78 | 0.78 | +0.00 |
| return_shelter | attachedAfter | 0.51 | 0.50 | -0.01 |
| return_shelter | membersAtIssue | 1.79 | 1.82 | +0.03 |
| return_shelter | partnerOpen | 1.00 (24/72) | 1.00 (24/72) | +0.00 |
| return_shelter | partnerAdmitted | 1.00 (24/72) | 1.00 (24/72) | +0.00 |
| return_shelter | partnerFirstMove | na×48, hop×12, walk×7, none×5 | na×48, hop×10, none×9, walk×5 |  |
| return_shelter | partnerShelter | 0.75 (24/72) | 0.58 (24/72) | -0.17 |
| return_shelter | partnerGain | 15.92 (24/72) | 13.19 (24/72) | -2.73 |
| return_shelter | partnerFree | 1.00 (24/72) | 1.00 (24/72) | +0.00 |
