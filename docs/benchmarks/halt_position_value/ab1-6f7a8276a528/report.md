# bCombat A/B benchmark

- Artifact manifest v1 · ab1-6f7a8276a528 · 1617274f64b8fe518f44b276a92d5cde04001b1063879327540bad5e4fa4d75d
- **base**: `Git build` (c9f0af4407dc9c2b3d929cb0a166561452c2ca05)
- **head**: `Git build` (c9f0af4407dc9c2b3d929cb0a166561452c2ca05)
- Benchmarks: bench_halt_cover. 6 repeat(s) and 6 container(s) per build, 215 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_halt_cover

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| halt_openings | role | auto×6, blind×6, blue×6, edge×6, opposed×6, partial×6, rise×6, turn×6 | auto×6, blind×6, blue×6, edge×6, opposed×6, partial×6, rise×6, turn×6 |  |
| halt_openings | samples | 256.33 | 256.00 | -0.33 |
| halt_openings | earlyJoint | 0.04 | 0.07 | +0.03 |
| halt_openings | firstScreen | 0.72 | 1.11 (45/48) | +0.39 |
| halt_openings | haltRequests | 1.00 | 1.25 | +0.25 |
| halt_openings | haltHolds | 0.96 | 0.81 | -0.15 |
| halt_openings | reactive | 0.02 | 0.08 | +0.06 |
| halt_openings | claimsEnd | 0.00 | 0.00 | +0.00 |
| halt_openings | progress | 17.39 | 14.91 | -2.48 |
| halt_openings | shots | 6.50 | 6.62 | +0.12 |
| halt_openings | screenHits | 1.46 | 1.46 | +0.00 |
| halt_openings | otherHits | 1.50 | 1.21 | -0.29 |
| halt_openings | joint | 0.04 | 0.06 | +0.02 |
| halt_openings | screen | 0.93 | 0.86 | -0.07 |
| halt_openings | partial | 0.06 | 0.10 | +0.04 |
| halt_openings | shoulders | 0.85 | 0.72 | -0.13 |
| halt_openings | exposed | 0.02 | 0.04 | +0.03 |
| halt_openings | stationaryOpen | 0.06 | 0.13 | +0.07 |
| halt_openings | rise | 0.03 | 0.03 | -0.00 |
