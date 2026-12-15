# bCombat A/B benchmark

- Artifact manifest v1 · ab1-a8a4a20e1b39 · 762c8dbac4220461f61681734497102a01c0f83c80843d601a1fc65cbd03c1b6
- **base**: `Git build` (3ffd508d5472958ef3d60026beced0287fd9c0f5)
- **head**: `Git build` (1b5a9fc4bde4624fe200bbdf0ecdecdfde425a5e)
- Benchmarks: bench_cover_waypoint. 8 repeat(s) and 8 container(s) per build, 345 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_cover_waypoint

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| route_returns | case | duoCover×8, join×8, leaderFirst×8, offRoute×8, partnerFirst×8, pointJoin×8, pointSplit×8, sameMove×8, split×8 | duoCover×8, join×8, leaderFirst×8, offRoute×8, partnerFirst×8, pointJoin×8, pointSplit×8, sameMove×8, split×8 |  |
| route_returns | first | none×64, walk×8 | walk×72 |  |
| route_returns | approach | 2.09 | 18.71 | +16.62 |
| route_returns | delay | 0.25 (8/72) | 0.21 | -0.04 |
| route_returns | offset | 6.38 (8/72) | 5.10 | -1.28 |
| route_returns | gain | 62.27 | 34.60 | -27.68 |
| route_returns | controlGain | 62.54 | 62.78 | +0.24 |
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
| route_returns | partnerStarts | 2.00 (24/72) | 2.00 (24/72) | +0.00 |
| route_returns | orderChanged | 0.00 | 0.00 | +0.00 |
| route_returns | pendingAfterVeto | 0.00 | 0.00 | +0.00 |
| route_returns | matches | 1.00 | 0.44 | -0.56 |
| return_shelter | case | join×8, leaderFirst×8, offRoute×8, oneOfTwo×8, partnerFirst×8, pointJoin×8, pointSplit×8, sameMove×8, split×8 | join×8, leaderFirst×8, offRoute×8, oneOfTwo×8, partnerFirst×8, pointJoin×8, pointSplit×8, sameMove×8, split×8 |  |
| return_shelter | speed | 1.87 | 1.85 | -0.01 |
| return_shelter | open | 1.00 | 1.00 | +0.00 |
| return_shelter | choice | cover×72 | cover×72 |  |
| return_shelter | admitted | 1.00 | 1.00 | +0.00 |
| return_shelter | probe | 1.00 | 1.00 | +0.00 |
| return_shelter | started | 0.43 | 1.00 | +0.57 |
| return_shelter | first | none×41, hop×19, walk×12 | hop×42, walk×30 |  |
| return_shelter | alignment | 0.00 | 0.00 | +0.00 |
| return_shelter | shelter | 0.43 | 1.00 | +0.57 |
| return_shelter | screenTime | 3.25 | 7.44 | +4.19 |
| return_shelter | obeyed | 1.00 | 0.75 | -0.25 |
| return_shelter | gain | 30.66 | 24.56 | -6.10 |
| return_shelter | travelFree | 1.00 | 1.00 | +0.00 |
| return_shelter | suppression | 1.00 | 1.00 | +0.00 |
| return_shelter | stanceTag | 1.00 | 1.00 | +0.00 |
| return_shelter | afterRelease | 1.00 | 1.00 | +0.00 |
| return_shelter | returnChanged | 0.57 | 0.00 | -0.57 |
| return_shelter | attachedBefore | 0.78 | 0.78 | +0.00 |
| return_shelter | attachedAfter | 0.54 | 0.53 | -0.01 |
| return_shelter | membersAtIssue | 1.90 (31/72) | 1.85 | -0.06 |
| return_shelter | partnerOpen | 1.00 (24/72) | 1.00 (24/72) | +0.00 |
| return_shelter | partnerAdmitted | 1.00 (24/72) | 1.00 (24/72) | +0.00 |
| return_shelter | partnerFirstMove | na×48, hop×12, none×8, walk×4 | na×48, hop×15, none×6, walk×3 |  |
| return_shelter | partnerShelter | 0.58 (24/72) | 0.58 (24/72) | +0.00 |
| return_shelter | partnerGain | 14.83 (24/72) | 16.47 (24/72) | +1.64 |
| return_shelter | partnerFree | 1.00 (24/72) | 1.00 (24/72) | +0.00 |
