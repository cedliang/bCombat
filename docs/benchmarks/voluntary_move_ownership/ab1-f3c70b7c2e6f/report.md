# bCombat A/B benchmark

- Artifact manifest v1 · ab1-f3c70b7c2e6f · d2da48930089d9d1d967db65c6888782c96f37df3b4b0f6bd26b4ece826867bd
- **base**: `Git build` (c9f0af4407dc9c2b3d929cb0a166561452c2ca05)
- **head**: `Git build` (c9f0af4407dc9c2b3d929cb0a166561452c2ca05)
- Benchmarks: bench_search_return. 2 repeat(s) and 2 container(s) per build, 217 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_search_return

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| investigation | lane | again×2, chain×2, direct×2, distinct×2, during×2, free×2, late×2, resume×2, same×2 | again×2, chain×2, direct×2, distinct×2, during×2, free×2, late×2, resume×2, same×2 |  |
| investigation | issued | 1.00 | 1.00 | +0.00 |
| investigation | initial | 1.00 | 1.00 | +0.00 |
| investigation | ready | 1.00 | 1.00 | +0.00 |
| investigation | firstHold | 0.78 | 0.78 | +0.00 |
| investigation | held | 0.78 | 0.78 | +0.00 |
| investigation | holds | 1.00 | 1.00 | +0.00 |
| investigation | replayed | 0.78 | 0.78 | +0.00 |
| investigation | follow | 0.00 | 0.00 | +0.00 |
| investigation | sweep | 0.00 | 0.00 | +0.00 |
| investigation | attack | 0.00 | 0.00 | +0.00 |
| investigation | leaderRoute | 0.00 | 0.00 | +0.00 |
| investigation | route | 0.00 | 0.00 | +0.00 |
| investigation | prior | 1.00 | 1.00 | +0.00 |
| investigation | routeGain | -25.45 | -23.02 | +2.43 |
| investigation | pointGain | 43.51 | 39.65 | -3.86 |
| investigation | turned | 0.00 | 0.00 | +0.00 |
| investigation | continued | 1.00 | 1.00 | +0.00 |
| investigation | endStop | 0.00 | 0.00 | +0.00 |
| pursuit | lane | again×2, chain×2, direct×2, distinct×2, during×2, free×2, late×2, resume×2, same×2 | again×2, chain×2, direct×2, distinct×2, during×2, free×2, late×2, resume×2, same×2 |  |
| pursuit | issued | 1.00 | 1.00 | +0.00 |
| pursuit | initial | 1.00 | 1.00 | +0.00 |
| pursuit | ready | 1.00 | 1.00 | +0.00 |
| pursuit | firstHold | 0.78 | 0.78 | +0.00 |
| pursuit | held | 0.78 | 0.78 | +0.00 |
| pursuit | holds | 1.00 | 1.00 | +0.00 |
| pursuit | replayed | 0.78 | 0.78 | +0.00 |
| pursuit | follow | 0.00 | 0.00 | +0.00 |
| pursuit | sweep | 0.00 | 0.00 | +0.00 |
| pursuit | attack | 0.00 | 0.00 | +0.00 |
| pursuit | leaderRoute | 0.00 | 0.00 | +0.00 |
| pursuit | route | 0.00 | 0.00 | +0.00 |
| pursuit | prior | 1.00 | 1.00 | +0.00 |
| pursuit | routeGain | -21.09 | -21.93 | -0.83 |
| pursuit | pointGain | 38.03 | 37.93 | -0.11 |
| pursuit | turned | 0.00 | 0.00 | +0.00 |
| pursuit | continued | 1.00 | 1.00 | +0.00 |
| pursuit | endStop | 0.00 | 0.00 | +0.00 |
| scout_member | lane | again×2, chain×2, direct×2, distinct×2, during×2, free×2, late×2, resume×2, same×2 | again×2, chain×2, direct×2, distinct×2, during×2, free×2, late×2, resume×2, same×2 |  |
| scout_member | issued | 1.00 | 1.00 | +0.00 |
| scout_member | initial | 1.00 | 1.00 | +0.00 |
| scout_member | ready | 1.00 | 1.00 | +0.00 |
| scout_member | firstHold | 0.78 | 0.78 | +0.00 |
| scout_member | held | 0.78 | 0.78 | +0.00 |
| scout_member | holds | 1.00 | 1.00 | +0.00 |
| scout_member | replayed | 0.78 | 0.78 | +0.00 |
| scout_member | follow | 0.00 | 0.00 | +0.00 |
| scout_member | sweep | 0.00 | 0.00 | +0.00 |
| scout_member | attack | 0.00 | 0.00 | +0.00 |
| scout_member | leaderRoute | 0.78 | 0.78 | +0.00 |
| scout_member | route | 0.00 | 0.00 | +0.00 |
| scout_member | prior | 1.00 | 1.00 | +0.00 |
| scout_member | routeGain | -19.83 | -18.82 | +1.01 |
| scout_member | pointGain | 33.88 | 32.46 | -1.42 |
| scout_member | turned | 0.00 | 0.00 | +0.00 |
| scout_member | continued | 1.00 | 1.00 | +0.00 |
| scout_member | endStop | 0.00 | 0.00 | +0.00 |
| pursuit_member | lane | again×2, chain×2, direct×2, distinct×2, during×2, free×2, late×2, resume×2, same×2 | again×2, chain×2, direct×2, distinct×2, during×2, free×2, late×2, resume×2, same×2 |  |
| pursuit_member | issued | 1.00 | 1.00 | +0.00 |
| pursuit_member | initial | 1.00 | 1.00 | +0.00 |
| pursuit_member | ready | 1.00 | 1.00 | +0.00 |
| pursuit_member | firstHold | 0.78 | 0.78 | +0.00 |
| pursuit_member | held | 0.78 | 0.78 | +0.00 |
| pursuit_member | holds | 1.00 | 1.00 | +0.00 |
| pursuit_member | replayed | 0.78 | 0.78 | +0.00 |
| pursuit_member | follow | 0.00 | 0.00 | +0.00 |
| pursuit_member | sweep | 0.00 | 0.00 | +0.00 |
| pursuit_member | attack | 0.00 | 0.00 | +0.00 |
| pursuit_member | leaderRoute | 0.78 | 0.78 | +0.00 |
| pursuit_member | route | 0.00 | 0.00 | +0.00 |
| pursuit_member | prior | 1.00 | 1.00 | +0.00 |
| pursuit_member | routeGain | -20.69 | -19.66 | +1.03 |
| pursuit_member | pointGain | 35.57 | 33.40 | -2.17 |
| pursuit_member | turned | 0.00 | 0.00 | +0.00 |
| pursuit_member | continued | 1.00 | 1.00 | +0.00 |
| pursuit_member | endStop | 0.00 | 0.00 | +0.00 |
| concealment | input | move×4, none×4, same×4 | move×4, none×4, same×4 |  |
| concealment | early | 0.50 | 0.50 | +0.00 |
| concealment | issued | 1.00 | 1.00 | +0.00 |
| concealment | held | 1.00 | 1.00 | +0.00 |
| concealment | tracked | 0.00 | 0.00 | +0.00 |
| concealment | attack | 0.00 | 0.00 | +0.00 |
| concealment | masked | 0.00 | 0.00 | +0.00 |
| concealment | retained | 0.00 | 0.00 | +0.00 |
| concealment | sweep | 0.00 | 0.00 | +0.00 |
| concealment | replayed | 0.33 | 0.33 | +0.00 |
| concealment | withdrew | 0.67 | 0.67 | +0.00 |
| concealment | north | 0.67 | 0.67 | +0.00 |
| concealment | private | 0.67 | 0.67 | +0.00 |
| concealment | gain | 33.98 | 33.82 | -0.16 |
| concealment | endStop | 0.00 | 0.00 | +0.00 |
