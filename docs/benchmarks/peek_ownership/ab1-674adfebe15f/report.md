# bCombat A/B benchmark

- Artifact manifest v1 · ab1-674adfebe15f · d78b3f273ca0124f66b8c771f20233bfc6baeb0f677c1f0de5a6189629f5072c
- **base**: `Git build` (12a29dc6699dcfdd41344c7a12085734e76e3074)
- **head**: working tree (f63b35fe346b6d167b96e4e39837ecd2cf7ef9d3)
- Benchmarks: bench_peek_return. 3 repeat(s) and 3 container(s) per build, 153 s wall clock.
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
| returning | claims | 1.11 | 1.11 | +0.00 |
| returning | prior | 0.78 | 0.44 | -0.33 |
| returning | protected | 1.00 | 1.00 | +0.00 |
| returning | stop | 0.67 | 0.44 | -0.22 |
| returning | sample | 12.00 | 12.00 | +0.00 |
| returning | lane | again×3, delayed×3, edge×3, edit×3, late×3, near×3, outside×3, same×3, single×3 | again×3, delayed×3, edge×3, edit×3, late×3, near×3, outside×3, same×3, single×3 |  |
| returning | sync | 0.00 (12/27) | 0.00 (12/27) | +0.00 |
| returning | clear | 0.00 (12/27) | 0.00 (12/27) | +0.00 |
| returning | distAtTurn | 1.44 | 1.43 | -0.01 |
| returning | shelterAtTurn | 1.00 | 1.00 | +0.00 |
| returning | resumed | 0.40 (15/27) | 1.00 (15/27) | +0.60 |
| returning | closest | 34.96 (15/27) | 25.98 (15/27) | -8.98 |
| returning | retired | 0.00 | 0.56 | +0.56 |
| returning | entries | 5.44 | 8.00 | +2.56 |
| returning | again | 1.00 (3/27) | 1.00 (3/27) | +0.00 |
| returning | dist | 1.60 | 1.60 | -0.01 |
| returning | screen | 1.00 | 1.00 | +0.00 |
| returning | near | 1.00 | 1.00 | -0.00 |
| returning | held | 0.65 | 0.44 | -0.21 |
| returning | replays | 0.67 | 0.44 | -0.22 |
| returning | arrivals | 1.11 | 1.11 | +0.00 |
| returning | route | 0.63 | 0.56 | -0.07 |
| returning | gain | -3.41 | -1.30 | +2.12 |
| returning | turned | 0.33 | 0.44 | +0.11 |
| returning | point | 0.37 | 0.44 | +0.07 |
| returning | pointGain | 1.72 | -1.90 | -3.62 |
| returning | continued | 0.30 | 0.26 | -0.04 |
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
| waiting | prior | 0.11 | 0.44 | +0.33 |
| waiting | protected | 1.00 | 1.00 | +0.00 |
| waiting | stop | 0.11 | 0.44 | +0.33 |
| waiting | sample | 12.00 | 12.00 | +0.00 |
| waiting | lane | again×3, delayed×3, edge×3, edit×3, late×3, near×3, outside×3, same×3, single×3 | again×3, delayed×3, edge×3, edit×3, late×3, near×3, outside×3, same×3, single×3 |  |
| waiting | sync | 1.00 (12/27) | 1.00 (12/27) | +0.00 |
| waiting | clear | 1.00 (12/27) | 1.00 (12/27) | +0.00 |
| waiting | distAtTurn | 1.43 | 1.44 | +0.01 |
| waiting | shelterAtTurn | 1.00 | 1.00 | +0.00 |
| waiting | resumed | 0.40 (15/27) | 1.00 (15/27) | +0.60 |
| waiting | closest | 33.44 (15/27) | 26.35 (15/27) | -7.09 |
| waiting | retired | 0.00 | 0.00 | +0.00 |
| waiting | entries | 5.44 | 7.44 | +2.00 |
| waiting | again | 1.00 (3/27) | 1.00 (3/27) | +0.00 |
| waiting | dist | 1.59 | 1.60 | +0.01 |
| waiting | screen | 1.00 | 1.00 | +0.00 |
| waiting | near | 1.00 | 1.00 | -0.00 |
| waiting | held | 0.11 | 0.44 | +0.33 |
| waiting | replays | 0.11 | 0.44 | +0.33 |
| waiting | arrivals | 1.11 | 1.11 | +0.00 |
| waiting | route | 0.78 | 0.59 | -0.19 |
| waiting | gain | 17.08 | 2.70 | -14.38 |
| waiting | turned | 0.78 | 0.44 | -0.33 |
| waiting | point | 0.22 | 0.41 | +0.19 |
| waiting | pointGain | -17.96 | -4.90 | +13.06 |
| waiting | continued | 0.19 | 0.22 | +0.04 |
| waiting | endStop | 0.00 | 0.00 | +0.00 |
| waiting | endClaim | 0.00 | 0.00 | +0.00 |
