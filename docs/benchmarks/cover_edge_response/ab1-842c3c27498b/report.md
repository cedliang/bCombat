# bCombat A/B benchmark

- Artifact manifest v1 · ab1-842c3c27498b · 848dd315f1bd899bfd17e77fb57c8e34e24c8d0ca67e70a7a6a395f897591699
- **base**: `Git build` (4cae5aac4619d933f51a03c428afc8882ebe1bdf)
- **head**: `Git build` (4cae5aac4619d933f51a03c428afc8882ebe1bdf)
- Benchmarks: bench_edge_response. 5 repeat(s) and 5 container(s) per build, 688 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_edge_response

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| edge_encounter | role | deep×5, inner×5, innerDuel×5, left×5, leftDuel×5, near×5, nearDuel×5, outer×5, outerDuel×5 | deep×5, inner×5, innerDuel×5, left×5, leftDuel×5, near×5, nearDuel×5, outer×5, outerDuel×5 |  |
| edge_encounter | samples | 180.00 | 181.60 | +1.60 |
| edge_encounter | acquired | 1.00 | 1.00 | +0.00 |
| edge_encounter | choices | 0.00 | 0.00 | +0.00 |
| edge_encounter | steps | 0.00 | 0.00 | +0.00 |
| edge_encounter | responded | 0.00 | 0.00 | +0.00 |
| edge_encounter | obeyed | 1.00 | 1.00 | +0.00 |
| edge_encounter | claimed | 0.00 | 0.00 | +0.00 |
| edge_encounter | stopEnd | 0.00 | 0.00 | +0.00 |
| edge_encounter | arrival | 5.76 (43/45) | 5.24 (44/45) | -0.52 |
| edge_encounter | first | na (0/45) | na (0/45) |  |
| edge_encounter | obey | 3.97 | 3.80 | -0.16 |
| edge_encounter | stopDrift | na (0/45) | na (0/45) |  |
| edge_encounter | shots | 6.64 | 5.69 | -0.96 |
| edge_encounter | links | 2.69 | 2.18 | -0.51 |
| edge_encounter | heldLinks | 0.00 | 0.00 | +0.00 |
| edge_encounter | protectedLinks | 0.00 | 0.00 | +0.00 |
| edge_encounter | fullLinks | 0.00 | 0.00 | +0.00 |
| edge_encounter | seenLinks | 0.00 | 0.00 | +0.00 |
| edge_encounter | opposition | 2.07 | 1.04 | -1.02 |
| edge_encounter | incoming | 0.20 | 0.09 | -0.11 |
| edge_encounter | full | 0.91 | 0.93 | +0.03 |
| edge_encounter | partial | 0.91 | 0.93 | +0.03 |
| edge_encounter | both | 0.90 | 0.93 | +0.03 |
| edge_encounter | joint | 0.00 | 0.00 | +0.00 |
| edge_encounter | usable | 0.00 | 0.00 | +0.00 |
| edge_encounter | open | 0.09 | 0.06 | -0.03 |
| edge_encounter | stillOpen | 0.08 | 0.06 | -0.02 |
| edge_encounter | exposed | 0.09 | 0.07 | -0.03 |
| edge_encounter | holding | 0.86 | 0.90 | +0.04 |
| edge_encounter | walking | 0.00 | 0.00 | +0.00 |
| edge_encounter | drift | 0.00 | 0.00 | +0.00 |
