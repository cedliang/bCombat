# bCombat A/B benchmark

- Artifact manifest v1 · ab1-6795d08afda2 · 2adaea5e50fcd59e0578794af23af85c3e96e041887aabe00f51f6c89268e475
- **base**: `Git build` (1b5a9fc4bde4624fe200bbdf0ecdecdfde425a5e)
- **head**: `Git build` (3ffd508d5472958ef3d60026beced0287fd9c0f5)
- Benchmarks: bench_cover_waypoint. 8 repeat(s) and 8 container(s) per build, 344 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_cover_waypoint

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| route_returns | case | duoCover×8, join×8, leaderFirst×8, offRoute×8, partnerFirst×8, pointJoin×8, pointSplit×8, sameMove×8, split×8 | duoCover×8, join×8, leaderFirst×8, offRoute×8, partnerFirst×8, pointJoin×8, pointSplit×8, sameMove×8, split×8 |  |
| route_returns | first | walk×72 | none×64, walk×8 |  |
| route_returns | approach | 18.72 | 2.09 | -16.63 |
| route_returns | delay | 0.22 | 0.25 (8/72) | +0.04 |
| route_returns | offset | 5.35 | 6.62 (8/72) | +1.28 |
| route_returns | gain | 34.04 | 62.14 | +28.10 |
| route_returns | controlGain | 62.29 | 62.64 | +0.35 |
| route_returns | started | 1.00 | 0.11 | -0.89 |
| route_returns | arrived | 1.00 | 0.11 | -0.89 |
| route_returns | replay | 0.78 | 0.11 | -0.67 |
| route_returns | control | 1.00 | 1.00 | +0.00 |
| route_returns | obeyed | 0.44 | 1.00 | +0.56 |
| route_returns | roster | 0.89 | 1.00 | +0.11 |
| route_returns | clean | 1.00 | 1.00 | +0.00 |
| route_returns | alignment | 0.00 | 0.00 | +0.00 |
| route_returns | returnChanged | 0.00 | 0.89 | +0.89 |
| route_returns | attachedBefore | 0.78 | 0.78 | +0.00 |
| route_returns | attachedAfter | 0.22 | 0.22 | +0.00 |
| route_returns | partnerStarts | 2.00 (24/72) | 2.00 (24/72) | +0.00 |
| route_returns | orderChanged | 0.00 | 0.00 | +0.00 |
| route_returns | pendingAfterVeto | 0.00 | 0.00 | +0.00 |
| route_returns | matches | 0.44 | 1.00 | +0.56 |
| return_shelter | case | join×8, leaderFirst×8, offRoute×8, oneOfTwo×8, partnerFirst×8, pointJoin×8, pointSplit×8, sameMove×8, split×8 | join×8, leaderFirst×8, offRoute×8, oneOfTwo×8, partnerFirst×8, pointJoin×8, pointSplit×8, sameMove×8, split×8 |  |
| return_shelter | speed | 2.15 | 1.97 | -0.18 |
| return_shelter | open | 1.00 | 1.00 | +0.00 |
| return_shelter | choice | cover×72 | cover×72 |  |
| return_shelter | admitted | 1.00 | 1.00 | +0.00 |
| return_shelter | probe | 1.00 | 1.00 | +0.00 |
| return_shelter | started | 1.00 | 0.42 | -0.58 |
| return_shelter | first | hop×36, walk×36 | none×42, hop×20, walk×10 |  |
| return_shelter | alignment | 0.00 | 0.00 | +0.00 |
| return_shelter | shelter | 1.00 | 0.40 | -0.60 |
| return_shelter | screenTime | 7.41 | 3.05 | -4.36 |
| return_shelter | obeyed | 0.72 | 1.00 | +0.28 |
| return_shelter | gain | 22.82 | 30.21 | +7.39 |
| return_shelter | travelFree | 1.00 | 1.00 | +0.00 |
| return_shelter | suppression | 1.00 | 1.00 | +0.00 |
| return_shelter | stanceTag | 1.00 | 1.00 | +0.00 |
| return_shelter | afterRelease | 1.00 | 1.00 | +0.00 |
| return_shelter | returnChanged | 0.00 | 0.58 | +0.58 |
| return_shelter | attachedBefore | 0.78 | 0.78 | +0.00 |
| return_shelter | attachedAfter | 0.49 | 0.53 | +0.04 |
| return_shelter | membersAtIssue | 1.81 | 1.97 (30/72) | +0.16 |
| return_shelter | partnerOpen | 1.00 (24/72) | 1.00 (24/72) | +0.00 |
| return_shelter | partnerAdmitted | 1.00 (24/72) | 1.00 (24/72) | +0.00 |
| return_shelter | partnerFirstMove | na×48, hop×12, none×6, walk×6 | na×48, hop×15, none×6, walk×3 |  |
| return_shelter | partnerShelter | 0.58 (24/72) | 0.62 (24/72) | +0.04 |
| return_shelter | partnerGain | 16.85 (24/72) | 14.54 (24/72) | -2.31 |
| return_shelter | partnerFree | 1.00 (24/72) | 1.00 (24/72) | +0.00 |
