# bCombat A/B benchmark

- Artifact manifest v1 · ab1-ef6a17df0cb3 · 6c097ca82e8700d1a53861c77c28f6916b7b87e07932b29f4df91fc8bfc9de67
- **base**: `Git build` (1b5a9fc4bde4624fe200bbdf0ecdecdfde425a5e)
- **head**: `Git build` (3ffd508d5472958ef3d60026beced0287fd9c0f5)
- Benchmarks: bench_cover_waypoint. 8 repeat(s) and 8 container(s) per build, 213 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_cover_waypoint

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| return_shelter | case | join×8, leaderFirst×8, offRoute×8, oneOfTwo×8, partnerFirst×8, pointJoin×8, pointSplit×8, sameMove×8, split×8 | join×8, leaderFirst×8, offRoute×8, oneOfTwo×8, partnerFirst×8, pointJoin×8, pointSplit×8, sameMove×8, split×8 |  |
| return_shelter | speed | 1.99 | 2.07 | +0.08 |
| return_shelter | open | 1.00 | 1.00 | +0.00 |
| return_shelter | choice | cover×72 | cover×72 |  |
| return_shelter | admitted | 1.00 | 1.00 | +0.00 |
| return_shelter | probe | 1.00 | 1.00 | +0.00 |
| return_shelter | started | 1.00 | 0.43 | -0.57 |
| return_shelter | first | hop×40, walk×32 | none×41, hop×16, walk×15 |  |
| return_shelter | alignment | 0.00 | 0.00 | +0.00 |
| return_shelter | shelter | 1.00 | 0.43 | -0.57 |
| return_shelter | screenTime | 7.51 | 3.20 | -4.31 |
| return_shelter | obeyed | 0.75 | 1.00 | +0.25 |
| return_shelter | gain | 21.06 | 30.48 | +9.42 |
| return_shelter | travelFree | 1.00 | 1.00 | +0.00 |
| return_shelter | suppression | 1.00 | 1.00 | +0.00 |
| return_shelter | stanceTag | 1.00 | 1.00 | +0.00 |
| return_shelter | afterRelease | 1.00 | 1.00 | +0.00 |
| return_shelter | returnChanged | 0.00 | 0.57 | +0.57 |
| return_shelter | attachedBefore | 0.78 | 0.78 | +0.00 |
| return_shelter | attachedAfter | 0.53 | 0.54 | +0.01 |
| return_shelter | membersAtIssue | 1.82 | 1.90 (31/72) | +0.08 |
| return_shelter | partnerOpen | 1.00 (24/72) | 1.00 (24/72) | +0.00 |
| return_shelter | partnerAdmitted | 1.00 (24/72) | 1.00 (24/72) | +0.00 |
| return_shelter | partnerFirstMove | na×48, hop×14, none×5, walk×5 | na×48, hop×14, none×6, walk×4 |  |
| return_shelter | partnerShelter | 0.71 (24/72) | 0.62 (24/72) | -0.08 |
| return_shelter | partnerGain | 11.78 (24/72) | 14.70 (24/72) | +2.92 |
| return_shelter | partnerFree | 1.00 (24/72) | 1.00 (24/72) | +0.00 |
