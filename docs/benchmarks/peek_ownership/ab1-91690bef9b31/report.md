# bCombat A/B benchmark

- Artifact manifest v1 · ab1-91690bef9b31 · bbee752ce19a5382b63e2e879d7121bb4ec7c0e4d9e6827246eceae752449e0a
- **base**: `Git build` (12a29dc6699dcfdd41344c7a12085734e76e3074)
- **head**: `Git build` (12a29dc6699dcfdd41344c7a12085734e76e3074)
- Benchmarks: bench_peek_return. 3 repeat(s) and 3 container(s) per build, 218 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_peek_return

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| returning | shift | 1.00 | 1.00 | +0.00 |
| returning | planned | 1.00 | 1.00 | +0.00 |
| returning | active | 1.00 | 1.00 | +0.00 |
| returning | stopped | 2.00 | 2.00 | +0.00 |
| returning | followers | 2.00 | 2.00 | +0.00 |
| returning | attached | 1.11 | 1.11 | +0.00 |
| returning | ready | 1.00 | 1.00 | +0.00 |
| returning | admit | 1.00 | 1.00 | +0.00 |
| returning | claims | 1.11 | 1.07 | -0.04 |
| returning | prior | 0.78 | 0.74 | -0.04 |
| returning | protected | 1.00 | 0.96 | -0.04 |
| returning | stop | 0.67 | 0.63 | -0.04 |
| returning | sample | 12.00 | 12.00 | +0.00 |
| returning | lane | again×3, delayed×3, edge×3, edit×3, late×3, near×3, outside×3, same×3, single×3 | again×3, delayed×3, edge×3, edit×3, late×3, near×3, outside×3, same×3, single×3 |  |
| returning | sync | 0.00 (12/27) | 0.00 (12/27) | +0.00 |
| returning | clear | 0.00 (12/27) | 0.00 (12/27) | +0.00 |
| returning | distAtTurn | 1.46 | 1.96 | +0.50 |
| returning | shelterAtTurn | 1.00 | 0.96 | -0.04 |
| returning | resumed | 0.40 (15/27) | 0.40 (15/27) | +0.00 |
| returning | closest | 34.59 (15/27) | 35.15 (15/27) | +0.56 |
| returning | retired | 0.00 | 0.00 | +0.00 |
| returning | entries | 5.44 | 5.33 | -0.11 |
| returning | again | 1.00 (3/27) | 1.00 (3/27) | +0.00 |
| returning | dist | 1.63 | 2.13 | +0.50 |
| returning | screen | 1.00 | 0.96 | -0.04 |
| returning | near | 1.00 | 0.96 | -0.03 |
| returning | held | 0.65 | 0.62 | -0.03 |
| returning | replays | 0.67 | 0.63 | -0.04 |
| returning | arrivals | 1.11 | 1.07 | -0.04 |
| returning | route | 0.67 | 0.67 | +0.00 |
| returning | gain | -1.65 | -1.62 | +0.02 |
| returning | turned | 0.33 | 0.33 | +0.00 |
| returning | point | 0.33 | 0.33 | +0.00 |
| returning | pointGain | -0.02 | -0.12 | -0.09 |
| returning | continued | 0.26 | 0.26 | +0.00 |
| returning | endStop | 0.00 | 0.00 | +0.00 |
| returning | endClaim | 0.00 | 0.00 | +0.00 |
| waiting | shift | 1.00 | 1.00 | +0.00 |
| waiting | planned | 1.00 | 1.00 | +0.00 |
| waiting | active | 1.00 | 1.00 | +0.00 |
| waiting | stopped | 2.00 | 2.00 | +0.00 |
| waiting | followers | 0.00 | 0.00 | +0.00 |
| waiting | attached | 0.00 | 0.00 | +0.00 |
| waiting | ready | 1.00 | 1.00 | +0.00 |
| waiting | admit | 1.00 | 1.00 | +0.00 |
| waiting | claims | 1.11 | 1.11 | +0.00 |
| waiting | prior | 0.11 | 0.11 | +0.00 |
| waiting | protected | 1.00 | 1.00 | +0.00 |
| waiting | stop | 0.11 | 0.11 | +0.00 |
| waiting | sample | 12.00 | 12.00 | +0.00 |
| waiting | lane | again×3, delayed×3, edge×3, edit×3, late×3, near×3, outside×3, same×3, single×3 | again×3, delayed×3, edge×3, edit×3, late×3, near×3, outside×3, same×3, single×3 |  |
| waiting | sync | 1.00 (12/27) | 1.00 (12/27) | +0.00 |
| waiting | clear | 1.00 (12/27) | 1.00 (12/27) | +0.00 |
| waiting | distAtTurn | 1.45 | 1.45 | -0.00 |
| waiting | shelterAtTurn | 1.00 | 1.00 | +0.00 |
| waiting | resumed | 0.40 (15/27) | 0.40 (15/27) | +0.00 |
| waiting | closest | 34.74 (15/27) | 33.70 (15/27) | -1.04 |
| waiting | retired | 0.00 | 0.00 | +0.00 |
| waiting | entries | 5.44 | 5.44 | +0.00 |
| waiting | again | 1.00 (3/27) | 1.00 (3/27) | +0.00 |
| waiting | dist | 1.61 | 1.60 | -0.01 |
| waiting | screen | 1.00 | 1.00 | +0.00 |
| waiting | near | 1.00 | 0.99 | -0.00 |
| waiting | held | 0.11 | 0.11 | +0.00 |
| waiting | replays | 0.11 | 0.11 | +0.00 |
| waiting | arrivals | 1.11 | 1.11 | +0.00 |
| waiting | route | 0.78 | 0.78 | +0.00 |
| waiting | gain | 15.50 | 13.88 | -1.62 |
| waiting | turned | 0.78 | 0.78 | +0.00 |
| waiting | point | 0.22 | 0.22 | +0.00 |
| waiting | pointGain | -16.67 | -15.11 | +1.56 |
| waiting | continued | 0.11 | 0.11 | +0.00 |
| waiting | endStop | 0.00 | 0.00 | +0.00 |
| waiting | endClaim | 0.00 | 0.00 | +0.00 |
