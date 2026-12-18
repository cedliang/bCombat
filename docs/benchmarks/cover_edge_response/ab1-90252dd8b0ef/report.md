# bCombat A/B benchmark

- Artifact manifest v1 · ab1-90252dd8b0ef · d8fa1e5d8e80c37c02f8295b331b31f57675dba091040f79565fac2c966be2d4
- **base**: `Git build` (4cae5aac4619d933f51a03c428afc8882ebe1bdf)
- **head**: `Git build` (fc2d8fd4ab3f74ce18585d5794b0ace69c0e5083)
- Benchmarks: bench_edge_response. 5 repeat(s) and 5 container(s) per build, 235 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_edge_response

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| edge_encounter | role | deep×5, inner×5, innerDuel×5, left×5, leftDuel×5, near×5, nearDuel×5, outer×5, outerDuel×5 | deep×5, inner×5, innerDuel×5, left×5, leftDuel×5, near×5, nearDuel×5, outer×5, outerDuel×5 |  |
| edge_encounter | samples | 182.60 | 181.80 | -0.80 |
| edge_encounter | acquired | 1.00 | 1.00 | +0.00 |
| edge_encounter | choices | 0.00 | 0.44 | +0.44 |
| edge_encounter | steps | 0.00 | 0.44 | +0.44 |
| edge_encounter | responded | 0.00 | 0.31 | +0.31 |
| edge_encounter | obeyed | 1.00 | 1.00 | +0.00 |
| edge_encounter | claimed | 0.00 | 0.00 | +0.00 |
| edge_encounter | stopEnd | 0.00 | 0.00 | +0.00 |
| edge_encounter | arrival | 4.61 (43/45) | 4.69 (43/45) | +0.08 |
| edge_encounter | first | na (0/45) | 19.54 (14/45) |  |
| edge_encounter | obey | 3.89 | 3.99 | +0.11 |
| edge_encounter | stopDrift | na (0/45) | na (0/45) |  |
| edge_encounter | shots | 5.31 | 10.91 | +5.60 |
| edge_encounter | links | 1.91 | 3.69 | +1.78 |
| edge_encounter | heldLinks | 0.00 | 1.58 | +1.58 |
| edge_encounter | protectedLinks | 0.00 | 1.58 | +1.58 |
| edge_encounter | fullLinks | 0.00 | 0.00 | +0.00 |
| edge_encounter | seenLinks | 0.00 | 1.58 | +1.58 |
| edge_encounter | opposition | 1.20 | 4.47 | +3.27 |
| edge_encounter | incoming | 0.07 | 0.29 | +0.22 |
| edge_encounter | full | 0.95 | 0.74 | -0.21 |
| edge_encounter | partial | 0.95 | 0.93 | -0.01 |
| edge_encounter | both | 0.94 | 0.64 | -0.30 |
| edge_encounter | joint | 0.00 | 0.00 | +0.00 |
| edge_encounter | usable | 0.00 | 0.14 | +0.14 |
| edge_encounter | open | 0.05 | 0.06 | +0.01 |
| edge_encounter | stillOpen | 0.05 | 0.06 | +0.01 |
| edge_encounter | exposed | 0.05 | 0.06 | +0.01 |
| edge_encounter | holding | 0.90 | 0.90 | -0.01 |
| edge_encounter | walking | 0.00 | 0.03 | +0.03 |
| edge_encounter | drift | 0.00 | 0.00 | +0.00 |
