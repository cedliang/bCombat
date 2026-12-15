# bCombat A/B benchmark

- Artifact manifest v1 · ab1-b4080df6d0ce · 41e110dc0d689f171186db2092b965990cc378a85a85cb436168a6e19c4793d8
- **base**: `Git build` (3ffd508d5472958ef3d60026beced0287fd9c0f5)
- **head**: `Git build` (1b5a9fc4bde4624fe200bbdf0ecdecdfde425a5e)
- Benchmarks: bench_cover_waypoint. 8 repeat(s) and 8 container(s) per build, 213 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_cover_waypoint

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| return_shelter | case | join×8, leaderFirst×8, offRoute×8, oneOfTwo×8, partnerFirst×8, pointJoin×8, pointSplit×8, sameMove×8, split×8 | join×8, leaderFirst×8, offRoute×8, oneOfTwo×8, partnerFirst×8, pointJoin×8, pointSplit×8, sameMove×8, split×8 |  |
| return_shelter | speed | 2.02 | 1.77 | -0.25 |
| return_shelter | open | 1.00 | 1.00 | +0.00 |
| return_shelter | choice | cover×72 | cover×72 |  |
| return_shelter | admitted | 1.00 | 1.00 | +0.00 |
| return_shelter | probe | 1.00 | 1.00 | +0.00 |
| return_shelter | started | 0.43 | 1.00 | +0.57 |
| return_shelter | first | none×41, hop×20, walk×11 | hop×42, walk×30 |  |
| return_shelter | alignment | 0.00 | 0.00 | +0.00 |
| return_shelter | shelter | 0.43 | 1.00 | +0.57 |
| return_shelter | screenTime | 3.19 | 7.41 | +4.22 |
| return_shelter | obeyed | 1.00 | 0.76 | -0.24 |
| return_shelter | gain | 29.97 | 22.28 | -7.69 |
| return_shelter | travelFree | 1.00 | 1.00 | +0.00 |
| return_shelter | suppression | 1.00 | 1.00 | +0.00 |
| return_shelter | stanceTag | 1.00 | 1.00 | +0.00 |
| return_shelter | afterRelease | 1.00 | 1.00 | +0.00 |
| return_shelter | returnChanged | 0.57 | 0.00 | -0.57 |
| return_shelter | attachedBefore | 0.78 | 0.78 | +0.00 |
| return_shelter | attachedAfter | 0.54 | 0.54 | +0.00 |
| return_shelter | membersAtIssue | 1.97 (31/72) | 1.83 | -0.13 |
| return_shelter | partnerOpen | 1.00 (24/72) | 1.00 (24/72) | +0.00 |
| return_shelter | partnerAdmitted | 1.00 (24/72) | 1.00 (24/72) | +0.00 |
| return_shelter | partnerFirstMove | na×48, hop×15, none×7, walk×2 | na×48, hop×12, none×8, walk×4 |  |
| return_shelter | partnerShelter | 0.58 (24/72) | 0.62 (24/72) | +0.04 |
| return_shelter | partnerGain | 13.31 (24/72) | 13.44 (24/72) | +0.12 |
| return_shelter | partnerFree | 1.00 (24/72) | 1.00 (24/72) | +0.00 |
