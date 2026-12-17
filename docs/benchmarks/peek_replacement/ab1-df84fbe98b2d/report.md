# bCombat A/B benchmark

- Artifact manifest v1 · ab1-df84fbe98b2d · df2ee03900b7477239bafbacfba5bb2c184514cd99e1d4ea15c66de6a34ecbf1
- **base**: `Git build` (12a29dc6699dcfdd41344c7a12085734e76e3074)
- **head**: working tree (35b8490e56788a6f6b2a8d71e2f0880271d23afd + uncommitted changes)
- Benchmarks: bench_peek_return. 2 repeat(s) and 4 container(s) per build, 69 s wall clock.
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
| returning | ready | 1.00 | 1.00 | +0.00 |
| returning | admit | 1.00 | 1.00 | +0.00 |
| returning | claims | 1.11 | 1.11 | +0.00 |
| returning | prior | 0.78 | 0.33 | -0.44 |
| returning | protected | 1.00 | 1.00 | +0.00 |
| returning | stop | 0.67 | 0.33 | -0.33 |
| returning | sample | 12.00 | 12.00 | +0.00 |
| returning | lane | again×2, delayed×2, edge×2, edit×2, late×2, near×2, outside×2, same×2, single×2 | again×2, delayed×2, edge×2, edit×2, late×2, near×2, outside×2, same×2, single×2 |  |
| returning | sync | 0.00 (8/18) | 0.00 (8/18) | +0.00 |
| returning | clear | 0.00 (8/18) | 0.00 (8/18) | +0.00 |
| returning | retired | 0.00 | 0.56 | +0.56 |
| returning | entries | 5.44 | 8.00 | +2.56 |
| returning | again | 1.00 (2/18) | 1.00 (2/18) | +0.00 |
| returning | dist | 1.62 | 1.64 | +0.03 |
| returning | screen | 1.00 | 1.00 | +0.00 |
| returning | near | 1.00 | 1.00 | +0.00 |
| returning | held | 0.66 | 0.33 | -0.32 |
| returning | replays | 0.67 | 0.33 | -0.33 |
| returning | arrivals | 1.11 | 1.11 | +0.00 |
| returning | route | 0.67 | 0.56 | -0.11 |
| returning | gain | -3.60 | 4.95 | +8.55 |
| returning | turned | 0.33 | 0.56 | +0.22 |
| returning | point | 0.33 | 0.44 | +0.11 |
| returning | pointGain | 1.93 | -8.19 | -10.12 |
| returning | continued | 0.22 | 0.28 | +0.06 |
| returning | endStop | 0.00 | 0.00 | +0.00 |
| returning | endClaim | 0.00 | 0.00 | +0.00 |
| waiting | shift | 1.00 | 1.00 | +0.00 |
| waiting | planned | 1.00 | 1.00 | +0.00 |
| waiting | active | 1.00 | 1.00 | +0.00 |
| waiting | stopped | 2.00 | 2.00 | +0.00 |
| waiting | followers | 0.00 | 0.00 | +0.00 |
| waiting | ready | 1.00 | 1.00 | +0.00 |
| waiting | admit | 1.00 | 1.00 | +0.00 |
| waiting | claims | 1.11 | 1.11 | +0.00 |
| waiting | prior | 0.11 | 0.44 | +0.33 |
| waiting | protected | 1.00 | 1.00 | +0.00 |
| waiting | stop | 0.11 | 0.44 | +0.33 |
| waiting | sample | 12.00 | 12.00 | +0.00 |
| waiting | lane | again×2, delayed×2, edge×2, edit×2, late×2, near×2, outside×2, same×2, single×2 | again×2, delayed×2, edge×2, edit×2, late×2, near×2, outside×2, same×2, single×2 |  |
| waiting | sync | 1.00 (8/18) | 1.00 (8/18) | +0.00 |
| waiting | clear | 1.00 (8/18) | 1.00 (8/18) | +0.00 |
| waiting | retired | 0.00 | 0.00 | +0.00 |
| waiting | entries | 5.44 | 7.44 | +2.00 |
| waiting | again | 1.00 (2/18) | 1.00 (2/18) | +0.00 |
| waiting | dist | 1.60 | 1.61 | +0.01 |
| waiting | screen | 1.00 | 1.00 | -0.00 |
| waiting | near | 0.99 | 0.98 | -0.01 |
| waiting | held | 0.11 | 0.44 | +0.33 |
| waiting | replays | 0.11 | 0.44 | +0.33 |
| waiting | arrivals | 1.11 | 1.11 | +0.00 |
| waiting | route | 0.78 | 0.56 | -0.22 |
| waiting | gain | 12.78 | 1.88 | -10.91 |
| waiting | turned | 0.72 | 0.44 | -0.28 |
| waiting | point | 0.22 | 0.44 | +0.22 |
| waiting | pointGain | -15.08 | -4.89 | +10.20 |
| waiting | continued | 0.22 | 0.28 | +0.06 |
| waiting | endStop | 0.00 | 0.00 | +0.00 |
| waiting | endClaim | 0.00 | 0.00 | +0.00 |
