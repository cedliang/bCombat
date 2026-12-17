# bCombat A/B benchmark

- Artifact manifest v1 · ab1-afa97cc3c475 · cb47e8c4d3ca3bf76283c3f606f2b70d90ba2191610fd49c00447763622844d1
- **base**: `Git build` (12a29dc6699dcfdd41344c7a12085734e76e3074)
- **head**: working tree (35b8490e56788a6f6b2a8d71e2f0880271d23afd + uncommitted changes)
- Benchmarks: bench_peek_return. 1 repeat(s) and 2 container(s) per build, 67 s wall clock.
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
| returning | ready | 0.78 | 0.78 | +0.00 |
| returning | admit | 1.00 | 1.00 | +0.00 |
| returning | claims | 1.11 | 1.11 | +0.00 |
| returning | prior | 0.67 | 0.11 | -0.56 |
| returning | protected | 0.89 | 1.00 | +0.11 |
| returning | stop | 0.44 | 0.11 | -0.33 |
| returning | sample | 12.00 | 12.00 | +0.00 |
| returning | lane | again×1, delayed×1, edge×1, edit×1, late×1, near×1, outside×1, same×1, single×1 | again×1, delayed×1, edge×1, edit×1, late×1, near×1, outside×1, same×1, single×1 |  |
| returning | again | 1.00 (1/9) | 1.00 (1/9) | +0.00 |
| returning | dist | 6.27 | 1.63 | -4.65 |
| returning | screen | 0.89 | 1.00 | +0.11 |
| returning | near | 0.66 | 1.00 | +0.34 |
| returning | held | 0.39 | 0.10 | -0.29 |
| returning | replays | 0.67 | 0.11 | -0.56 |
| returning | arrivals | 0.78 | 1.11 | +0.33 |
| returning | route | 0.78 | 0.89 | +0.11 |
| returning | gain | -0.19 | 13.44 | +13.63 |
| returning | turned | 0.22 | 0.78 | +0.56 |
| returning | point | 0.22 | 0.11 | -0.11 |
| returning | pointGain | -0.36 | -14.94 | -14.58 |
| returning | continued | 0.11 | 0.11 | +0.00 |
| returning | endStop | 0.00 | 0.00 | +0.00 |
| returning | endClaim | 0.00 | 0.00 | +0.00 |
| waiting | shift | 1.00 | 1.00 | +0.00 |
| waiting | planned | 1.00 | 1.00 | +0.00 |
| waiting | active | 1.00 | 1.00 | +0.00 |
| waiting | stopped | 2.00 | 2.00 | +0.00 |
| waiting | followers | 0.00 | 0.00 | +0.00 |
| waiting | ready | 0.78 | 0.78 | +0.00 |
| waiting | admit | 1.00 | 1.00 | +0.00 |
| waiting | claims | 1.11 | 1.11 | +0.00 |
| waiting | prior | 0.00 | 0.22 | +0.22 |
| waiting | protected | 1.00 | 1.00 | +0.00 |
| waiting | stop | 0.00 | 0.22 | +0.22 |
| waiting | sample | 12.00 | 12.00 | +0.00 |
| waiting | lane | again×1, delayed×1, edge×1, edit×1, late×1, near×1, outside×1, same×1, single×1 | again×1, delayed×1, edge×1, edit×1, late×1, near×1, outside×1, same×1, single×1 |  |
| waiting | again | 1.00 (1/9) | 1.00 (1/9) | +0.00 |
| waiting | dist | 1.56 | 1.63 | +0.07 |
| waiting | screen | 0.99 | 1.00 | +0.01 |
| waiting | near | 0.96 | 1.00 | +0.04 |
| waiting | held | 0.00 | 0.22 | +0.22 |
| waiting | replays | 0.00 | 0.22 | +0.22 |
| waiting | arrivals | 1.11 | 1.11 | +0.00 |
| waiting | route | 0.89 | 0.89 | +0.00 |
| waiting | gain | 16.46 | 6.20 | -10.26 |
| waiting | turned | 0.89 | 0.67 | -0.22 |
| waiting | point | 0.11 | 0.11 | +0.00 |
| waiting | pointGain | -18.16 | -7.88 | +10.28 |
| waiting | continued | 0.11 | 0.11 | +0.00 |
| waiting | endStop | 0.00 | 0.00 | +0.00 |
| waiting | endClaim | 0.00 | 0.00 | +0.00 |
