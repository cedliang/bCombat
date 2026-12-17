# bCombat A/B benchmark

- Artifact manifest v1 · ab1-f36569be5e98 · 138dfdfb70e887e014dcd1663fb81fd63271141c1f5508cb1118b62bec755f13
- **base**: `Git build` (c93e7d57950c39461da03436af4fa19300122dcc)
- **head**: `Git build` (c9f0af4407dc9c2b3d929cb0a166561452c2ca05)
- Benchmarks: bench_halt_cover. 6 repeat(s) and 6 container(s) per build, 138 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_halt_cover

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| halt_openings | role | auto×6, blind×6, blue×6, edge×6, opposed×6, partial×6, rise×6, turn×6 | auto×6, blind×6, blue×6, edge×6, opposed×6, partial×6, rise×6, turn×6 |  |
| halt_openings | samples | 258.00 | 256.83 | -1.17 |
| halt_openings | earlyJoint | 0.27 | 0.07 | -0.20 |
| halt_openings | firstScreen | 0.72 | 1.23 | +0.52 |
| halt_openings | haltRequests | 0.71 | 1.00 | +0.29 |
| halt_openings | haltHolds | 0.67 | 0.92 | +0.25 |
| halt_openings | reactive | 0.21 | 0.02 | -0.19 |
| halt_openings | claimsEnd | 0.00 | 0.00 | +0.00 |
| halt_openings | progress | 17.11 | 17.70 | +0.59 |
| halt_openings | shots | 17.54 | 8.62 | -8.92 |
| halt_openings | screenHits | 7.08 | 1.75 | -5.33 |
| halt_openings | otherHits | 2.00 | 1.96 | -0.04 |
| halt_openings | joint | 0.22 | 0.05 | -0.17 |
| halt_openings | screen | 0.91 | 0.90 | -0.00 |
| halt_openings | partial | 0.07 | 0.06 | -0.01 |
| halt_openings | shoulders | 0.60 | 0.79 | +0.20 |
| halt_openings | exposed | 0.03 | 0.04 | +0.01 |
| halt_openings | stationaryOpen | 0.08 | 0.08 | -0.01 |
| halt_openings | rise | 0.04 | 0.03 | -0.01 |
