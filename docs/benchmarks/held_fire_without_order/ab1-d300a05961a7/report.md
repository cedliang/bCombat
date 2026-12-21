# bCombat A/B benchmark

- Artifact manifest v1 · ab1-d300a05961a7 · 6111f4d06a0b550301801d6d6871c549403500812623c4c64ef273b5366a562a
- **base**: `Git build` (bfc8925549afc45dcf47fe78cf2be40b8fa2f892)
- **head**: `Git build` (1a9150845229f49762040ab9bca76372d791c327)
- Benchmarks: bench_fire_pause_ownership. 6 repeat(s) and 6 container(s) per build, 90 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_fire_pause_ownership

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| steady | heldEnd | 1.00 | 1.00 | +0.00 |
| steady | zeroEnd | 0.00 | 0.00 | +0.00 |
| steady | exposedStill | 0.00 | 0.00 | +0.00 |
| steady | acquired | 1.00 | 1.00 | +0.00 |
| steady | settled | 1.00 | 1.00 | +0.00 |
| steady | sight | 1.00 | 1.00 | +0.00 |
| steady | mg | 0.00 | 0.00 | +0.00 |
| steady | attackStart | 0.00 | 0.00 | +0.00 |
| steady | admitted | 1.00 | 1.00 | +0.00 |
| steady | active | 1.00 | 1.00 | +0.00 |
| steady | direct | 1.00 | 1.00 | +0.00 |
| steady | timed | 0.00 | 1.00 | +1.00 |
| steady | paused | 1.00 | 0.00 | -1.00 |
| steady | overwatch | 0.00 | 0.00 | +0.00 |
| steady | held | 1.00 | 1.00 | +0.00 |
| steady | attackSeen | 0.00 | 0.00 | +0.00 |
| steady | originalPause | 1.00 | 0.00 | -1.00 |
| steady | laterPause | 0.06 | 0.00 | -0.06 |
| steady | free | 1.00 | 1.00 | +0.00 |
| steady | drift | 0.00 | 0.00 | +0.00 |
| steady | shots | 23.56 | 23.61 | +0.06 |
| steady | links | 13.44 | 13.00 | -0.44 |
| steady | walkingLinks | 0.00 | 0.00 | +0.00 |
| steady | displace3 | na (0/18) | na (0/18) |  |
| steady | moving | na (0/18) | na (0/18) |  |
| steady | firstEnded | 4.19 | 4.38 | +0.19 |
