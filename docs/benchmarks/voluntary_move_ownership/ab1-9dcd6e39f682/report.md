# bCombat A/B benchmark

- Artifact manifest v1 · ab1-9dcd6e39f682 · 14de4425da8db3eb633fa32d14245920560ffa19ae0c248e99e430cb26b74042
- **base**: `Git build` (c9f0af4407dc9c2b3d929cb0a166561452c2ca05)
- **head**: working tree (8d1159899fcad42587bb774d337c2f4cb260ede0)
- Benchmarks: bench_search_return. 3 repeat(s) and 3 container(s) per build, 218 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_search_return

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| investigation | lane | again×3, chain×3, direct×3, distinct×3, during×3, free×3, late×3, resume×3, same×3 | again×3, chain×3, direct×3, distinct×3, during×3, free×3, late×3, resume×3, same×3 |  |
| investigation | issued | 1.00 | 1.00 | +0.00 |
| investigation | initial | 1.00 | 1.00 | +0.00 |
| investigation | ready | 1.00 | 1.00 | +0.00 |
| investigation | firstHold | 0.78 | 0.78 | +0.00 |
| investigation | held | 0.78 | 0.78 | +0.00 |
| investigation | holds | 1.00 | 1.00 | +0.00 |
| investigation | replayed | 0.78 | 0.44 | -0.33 |
| investigation | follow | 0.00 | 0.33 | +0.33 |
| investigation | sweep | 0.00 | 0.22 | +0.22 |
| investigation | attack | 0.00 | 0.00 | +0.00 |
| investigation | leaderRoute | 0.00 | 0.56 | +0.56 |
| investigation | route | 0.00 | 0.56 | +0.56 |
| investigation | prior | 1.00 | 0.44 | -0.56 |
| investigation | routeGain | -23.90 | 3.29 | +27.19 |
| investigation | pointGain | 41.91 | 10.01 | -31.90 |
| investigation | turned | 0.00 | 0.56 | +0.56 |
| investigation | continued | 1.00 | 0.44 | -0.56 |
| investigation | endStop | 0.00 | 0.00 | +0.00 |
| pursuit | lane | again×3, chain×3, direct×3, distinct×3, during×3, free×3, late×3, resume×3, same×3 | again×3, chain×3, direct×3, distinct×3, during×3, free×3, late×3, resume×3, same×3 |  |
| pursuit | issued | 1.00 | 1.00 | +0.00 |
| pursuit | initial | 1.00 | 1.00 | +0.00 |
| pursuit | ready | 1.00 | 1.00 | +0.00 |
| pursuit | firstHold | 0.78 | 0.78 | +0.00 |
| pursuit | held | 0.78 | 0.78 | +0.00 |
| pursuit | holds | 1.00 | 1.00 | +0.00 |
| pursuit | replayed | 0.78 | 0.44 | -0.33 |
| pursuit | follow | 0.00 | 0.33 | +0.33 |
| pursuit | sweep | 0.00 | 0.22 | +0.22 |
| pursuit | attack | 0.00 | 0.00 | +0.00 |
| pursuit | leaderRoute | 0.00 | 0.56 | +0.56 |
| pursuit | route | 0.00 | 0.56 | +0.56 |
| pursuit | prior | 1.00 | 0.44 | -0.56 |
| pursuit | routeGain | -19.61 | 6.19 | +25.80 |
| pursuit | pointGain | 34.67 | 6.93 | -27.74 |
| pursuit | turned | 0.00 | 0.56 | +0.56 |
| pursuit | continued | 1.00 | 0.44 | -0.56 |
| pursuit | endStop | 0.00 | 0.00 | +0.00 |
| scout_member | lane | again×3, chain×3, direct×3, distinct×3, during×3, free×3, late×3, resume×3, same×3 | again×3, chain×3, direct×3, distinct×3, during×3, free×3, late×3, resume×3, same×3 |  |
| scout_member | issued | 1.00 | 1.00 | +0.00 |
| scout_member | initial | 1.00 | 1.00 | +0.00 |
| scout_member | ready | 1.00 | 1.00 | +0.00 |
| scout_member | firstHold | 0.78 | 0.78 | +0.00 |
| scout_member | held | 0.78 | 0.78 | +0.00 |
| scout_member | holds | 1.00 | 1.00 | +0.00 |
| scout_member | replayed | 0.78 | 0.44 | -0.33 |
| scout_member | follow | 0.00 | 0.33 | +0.33 |
| scout_member | sweep | 0.00 | 0.22 | +0.22 |
| scout_member | attack | 0.00 | 0.00 | +0.00 |
| scout_member | leaderRoute | 0.78 | 0.78 | +0.00 |
| scout_member | route | 0.00 | 0.56 | +0.56 |
| scout_member | prior | 1.00 | 0.44 | -0.56 |
| scout_member | routeGain | -18.79 | 1.93 | +20.71 |
| scout_member | pointGain | 32.91 | 6.48 | -26.43 |
| scout_member | turned | 0.00 | 0.56 | +0.56 |
| scout_member | continued | 1.00 | 0.44 | -0.56 |
| scout_member | endStop | 0.00 | 0.00 | +0.00 |
| pursuit_member | lane | again×3, chain×3, direct×3, distinct×3, during×3, free×3, late×3, resume×3, same×3 | again×3, chain×3, direct×3, distinct×3, during×3, free×3, late×3, resume×3, same×3 |  |
| pursuit_member | issued | 1.00 | 1.00 | +0.00 |
| pursuit_member | initial | 1.00 | 1.00 | +0.00 |
| pursuit_member | ready | 1.00 | 1.00 | +0.00 |
| pursuit_member | firstHold | 0.78 | 0.78 | +0.00 |
| pursuit_member | held | 0.78 | 0.78 | +0.00 |
| pursuit_member | holds | 1.00 | 1.00 | +0.00 |
| pursuit_member | replayed | 0.78 | 0.44 | -0.33 |
| pursuit_member | follow | 0.00 | 0.33 | +0.33 |
| pursuit_member | sweep | 0.00 | 0.22 | +0.22 |
| pursuit_member | attack | 0.00 | 0.00 | +0.00 |
| pursuit_member | leaderRoute | 0.78 | 0.78 | +0.00 |
| pursuit_member | route | 0.00 | 0.56 | +0.56 |
| pursuit_member | prior | 1.00 | 0.44 | -0.56 |
| pursuit_member | routeGain | -18.80 | 4.79 | +23.60 |
| pursuit_member | pointGain | 32.42 | 3.45 | -28.97 |
| pursuit_member | turned | 0.00 | 0.56 | +0.56 |
| pursuit_member | continued | 1.00 | 0.44 | -0.56 |
| pursuit_member | endStop | 0.00 | 0.00 | +0.00 |
| concealment | input | move×6, none×6, same×6 | move×6, none×6, same×6 |  |
| concealment | early | 0.50 | 0.50 | +0.00 |
| concealment | issued | 1.00 | 1.00 | +0.00 |
| concealment | held | 1.00 | 1.00 | +0.00 |
| concealment | tracked | 0.00 | 1.00 | +1.00 |
| concealment | attack | 0.00 | 0.00 | +0.00 |
| concealment | masked | 0.00 | 0.00 | +0.00 |
| concealment | retained | 0.00 | 0.33 | +0.33 |
| concealment | sweep | 0.00 | 0.33 | +0.33 |
| concealment | replayed | 0.33 | 0.33 | +0.00 |
| concealment | withdrew | 0.67 | 0.67 | +0.00 |
| concealment | north | 0.67 | 0.33 | -0.33 |
| concealment | private | 0.67 | 0.67 | +0.00 |
| concealment | gain | 33.91 | 27.01 | -6.90 |
| concealment | endStop | 0.00 | 0.00 | +0.00 |
