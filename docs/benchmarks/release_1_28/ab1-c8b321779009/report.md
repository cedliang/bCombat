# bCombat A/B benchmark

- Artifact manifest v1 · ab1-c8b321779009 · 0409a74405687560ea4215a40f3cbc3f089ec0fa20686dcefd529539ebf04177
- **base**: `Git build` (f8f392bf0f7dd39b87c5b8b9029f9457563395e2)
- **head**: `Git build` (400184ac760fb2e7581f9611fd1192c190904652)
- Benchmarks: bench_lean. 1 repeat(s) and 4 container(s) per build, 110 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_lean

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| lean_settled | role | left200×1, left235×1, left235Duel×1, right200×1, right200Duel×1, right225×1, right235×1, right235Duel×1, right245×1 | left200×1, left235×1, left235Duel×1, right200×1, right200Duel×1, right225×1, right235×1, right235Duel×1, right245×1 |  |
| lean_settled | samples | 232.00 | 235.00 | +3.00 |
| lean_settled | acquired | 1.00 | 1.00 | +0.00 |
| lean_settled | leans | 0.11 | 0.78 | +0.67 |
| lean_settled | restores | 0.11 | 0.78 | +0.67 |
| lean_settled | struckLooks | 0.00 | 0.33 | +0.33 |
| lean_settled | struckLeans | 0.00 | 0.22 | +0.22 |
| lean_settled | edgeSteps | 0.00 | 0.00 | +0.00 |
| lean_settled | responded | 0.11 | 0.67 | +0.56 |
| lean_settled | obeyed | 1.00 | 1.00 | +0.00 |
| lean_settled | orderLeaned | 0.00 | 0.00 | +0.00 |
| lean_settled | shiftX | -0.02 | 0.04 | +0.07 |
| lean_settled | shiftY | 0.00 | -0.02 | -0.02 |
| lean_settled | arrival | 0.03 | 0.03 | -0.00 |
| lean_settled | first | 2.32 (1/9) | 2.20 (6/9) | -0.12 |
| lean_settled | obey | 3.82 | 3.78 | -0.04 |
| lean_settled | shots | 16.78 | 14.67 | -2.11 |
| lean_settled | leanShots | 2.00 | 12.00 | +10.00 |
| lean_settled | wallShots | 14.78 | 0.56 | -14.22 |
| lean_settled | links | 1.33 | 8.44 | +7.11 |
| lean_settled | heldLinks | 1.33 | 8.44 | +7.11 |
| lean_settled | protectedLinks | 1.33 | 8.44 | +7.11 |
| lean_settled | fullLinks | 0.78 | 2.56 | +1.78 |
| lean_settled | seenLinks | 1.33 | 7.22 | +5.89 |
| lean_settled | opposition | 1.22 | 7.11 | +5.89 |
| lean_settled | incoming | 0.00 | 0.11 | +0.11 |
| lean_settled | oppChecks | 45.11 | 36.11 | -9.00 |
| lean_settled | opp | 26.33 | 2.44 | -23.89 |
| lean_settled | oppEpisodes | 0.67 | 0.67 | +0.00 |
| lean_settled | oppFresh | 8.56 | 2.44 | -6.11 |
| lean_settled | oppEligible | 8.56 | 2.22 | -6.33 |
| lean_settled | eligible | 8.56 | 2.22 | -6.33 |
| lean_settled | full | 0.98 | 0.81 | -0.17 |
| lean_settled | partial | 1.00 | 1.00 | +0.00 |
| lean_settled | joint | 0.02 | 0.05 | +0.04 |
| lean_settled | usable | 0.04 | 0.24 | +0.20 |
| lean_settled | open | 0.00 | 0.00 | +0.00 |
| lean_settled | stillOpen | 0.00 | 0.00 | +0.00 |
| lean_settled | exposed | 0.00 | 0.00 | +0.00 |
| lean_settled | holding | 1.00 | 1.00 | +0.00 |
| lean_settled | leaned | 0.04 | 0.24 | +0.20 |
| lean_settled | seenLeaned | 0.04 | 0.23 | +0.19 |
| lean_settled | drift | 0.00 | 0.00 | +0.00 |
| lean_settled_lead | role | left200×1, left235×1, left235Duel×1, right200×1, right200Duel×1, right225×1, right235×1, right235Duel×1, right245×1 | left200×1, left235×1, left235Duel×1, right200×1, right200Duel×1, right225×1, right235×1, right235Duel×1, right245×1 |  |
| lean_settled_lead | samples | 232.00 | 228.00 | -4.00 |
| lean_settled_lead | acquired | 0.00 | 0.00 | +0.00 |
| lean_settled_lead | leans | 0.78 | 0.78 | +0.00 |
| lean_settled_lead | restores | 0.78 | 0.78 | +0.00 |
| lean_settled_lead | struckLooks | 0.00 | 0.00 | +0.00 |
| lean_settled_lead | struckLeans | 0.00 | 0.00 | +0.00 |
| lean_settled_lead | edgeSteps | 0.00 | 0.00 | +0.00 |
| lean_settled_lead | responded | 0.67 | 0.67 | +0.00 |
| lean_settled_lead | obeyed | 1.00 | 1.00 | +0.00 |
| lean_settled_lead | orderLeaned | 0.00 | 0.00 | +0.00 |
| lean_settled_lead | shiftX | 0.04 | 0.04 | +0.00 |
| lean_settled_lead | shiftY | -0.02 | -0.02 | +0.00 |
| lean_settled_lead | arrival | 0.01 | 0.01 | +0.00 |
| lean_settled_lead | first | 3.96 (6/9) | 3.80 (6/9) | -0.16 |
| lean_settled_lead | obey | 3.90 | 3.82 | -0.08 |
| lean_settled_lead | shots | 12.33 | 11.89 | -0.44 |
| lean_settled_lead | leanShots | 11.44 | 11.11 | -0.33 |
| lean_settled_lead | wallShots | 0.00 | 0.00 | +0.00 |
| lean_settled_lead | links | 6.22 | 6.22 | +0.00 |
| lean_settled_lead | heldLinks | 6.22 | 6.22 | +0.00 |
| lean_settled_lead | protectedLinks | 6.22 | 6.22 | +0.00 |
| lean_settled_lead | fullLinks | 1.67 | 1.89 | +0.22 |
| lean_settled_lead | seenLinks | 6.00 | 5.56 | -0.44 |
| lean_settled_lead | opposition | 5.22 | 3.56 | -1.67 |
| lean_settled_lead | incoming | 0.11 | 0.00 | -0.11 |
| lean_settled_lead | oppChecks | 37.33 | 36.89 | -0.44 |
| lean_settled_lead | opp | 4.67 | 4.56 | -0.11 |
| lean_settled_lead | oppEpisodes | 0.67 | 0.67 | +0.00 |
| lean_settled_lead | oppFresh | 4.67 | 4.56 | -0.11 |
| lean_settled_lead | oppEligible | 4.11 | 4.00 | -0.11 |
| lean_settled_lead | eligible | 4.11 | 4.00 | -0.11 |
| lean_settled_lead | full | 0.83 | 0.83 | -0.00 |
| lean_settled_lead | partial | 1.00 | 1.00 | +0.00 |
| lean_settled_lead | joint | 0.05 | 0.04 | -0.01 |
| lean_settled_lead | usable | 0.22 | 0.21 | -0.01 |
| lean_settled_lead | open | 0.00 | 0.00 | +0.00 |
| lean_settled_lead | stillOpen | 0.00 | 0.00 | +0.00 |
| lean_settled_lead | exposed | 0.00 | 0.00 | +0.00 |
| lean_settled_lead | holding | 1.00 | 1.00 | +0.00 |
| lean_settled_lead | leaned | 0.22 | 0.23 | +0.01 |
| lean_settled_lead | seenLeaned | 0.21 | 0.20 | -0.01 |
| lean_settled_lead | drift | 0.00 | 0.00 | +0.00 |
| lean_encounter | role | deep×1, inner×1, innerDuel×1, left×1, leftDuel×1, near×1, nearDuel×1, outerLeft×1, outerRight×1 | deep×1, inner×1, innerDuel×1, left×1, leftDuel×1, near×1, nearDuel×1, outerLeft×1, outerRight×1 |  |
| lean_encounter | samples | 181.00 | 181.00 | +0.00 |
| lean_encounter | acquired | 1.00 | 1.00 | +0.00 |
| lean_encounter | leans | 0.00 | 0.00 | +0.00 |
| lean_encounter | restores | 0.00 | 0.00 | +0.00 |
| lean_encounter | struckLooks | 0.00 | 0.00 | +0.00 |
| lean_encounter | struckLeans | 0.00 | 0.00 | +0.00 |
| lean_encounter | edgeSteps | 0.44 | 0.56 | +0.11 |
| lean_encounter | responded | 0.44 | 0.33 | -0.11 |
| lean_encounter | obeyed | 1.00 | 1.00 | +0.00 |
| lean_encounter | orderLeaned | 0.00 | 0.00 | +0.00 |
| lean_encounter | shiftX | 0.52 | 0.62 | +0.10 |
| lean_encounter | shiftY | 0.18 | 0.25 | +0.07 |
| lean_encounter | arrival | 4.36 | 4.53 | +0.17 |
| lean_encounter | first | 19.37 (4/9) | 18.47 (3/9) | -0.90 |
| lean_encounter | obey | 3.75 | 4.30 | +0.55 |
| lean_encounter | shots | 11.00 | 11.00 | +0.00 |
| lean_encounter | leanShots | 0.00 | 0.00 | +0.00 |
| lean_encounter | wallShots | 0.00 | 0.00 | +0.00 |
| lean_encounter | links | 5.00 | 3.44 | -1.56 |
| lean_encounter | heldLinks | 3.33 | 1.44 | -1.89 |
| lean_encounter | protectedLinks | 3.33 | 1.44 | -1.89 |
| lean_encounter | fullLinks | 1.33 | 0.44 | -0.89 |
| lean_encounter | seenLinks | 3.33 | 1.11 | -2.22 |
| lean_encounter | opposition | 1.78 | 6.00 | +4.22 |
| lean_encounter | incoming | 0.11 | 0.44 | +0.33 |
| lean_encounter | oppChecks | 33.11 | 34.00 | +0.89 |
| lean_encounter | opp | 0.00 | 0.00 | +0.00 |
| lean_encounter | oppEpisodes | 0.00 | 0.00 | +0.00 |
| lean_encounter | oppFresh | 0.00 | 0.00 | +0.00 |
| lean_encounter | oppEligible | 0.00 | 0.00 | +0.00 |
| lean_encounter | eligible | 0.00 | 0.00 | +0.00 |
| lean_encounter | full | 0.71 | 0.71 | -0.01 |
| lean_encounter | partial | 0.95 | 0.95 | +0.00 |
| lean_encounter | joint | 0.05 | 0.03 | -0.03 |
| lean_encounter | usable | 0.19 | 0.15 | -0.04 |
| lean_encounter | open | 0.04 | 0.04 | -0.00 |
| lean_encounter | stillOpen | 0.04 | 0.04 | -0.00 |
| lean_encounter | exposed | 0.04 | 0.04 | -0.00 |
| lean_encounter | holding | 0.95 | 0.95 | +0.00 |
| lean_encounter | leaned | 0.00 | 0.00 | +0.00 |
| lean_encounter | seenLeaned | 0.00 | 0.00 | +0.00 |
| lean_encounter | drift | 0.00 | 0.00 | +0.00 |
| lean_crossing | role | l150×1, l150Duel×1, l235×1, r150×1, r170Near×1, r190×1, r190Duel×1, r235×1, rDeep×1 | l150×1, l150Duel×1, l235×1, r150×1, r170Near×1, r190×1, r190Duel×1, r235×1, rDeep×1 |  |
| lean_crossing | samples | 706.00 | 701.00 | -5.00 |
| lean_crossing | acquired | 0.67 | 0.56 | -0.11 |
| lean_crossing | leans | 0.00 | 0.00 | +0.00 |
| lean_crossing | restores | 0.00 | 0.00 | +0.00 |
| lean_crossing | struckLooks | 0.00 | 0.22 | +0.22 |
| lean_crossing | struckLeans | 0.00 | 0.00 | +0.00 |
| lean_crossing | edgeSteps | 0.00 | 0.00 | +0.00 |
| lean_crossing | responded | 0.33 | 0.33 | +0.00 |
| lean_crossing | obeyed | 1.00 | 1.00 | +0.00 |
| lean_crossing | orderLeaned | 0.00 | 0.00 | +0.00 |
| lean_crossing | shiftX | -0.05 | 0.02 | +0.06 |
| lean_crossing | shiftY | 0.05 | 0.04 | -0.01 |
| lean_crossing | arrival | 0.01 | 0.01 | +0.01 |
| lean_crossing | first | 24.05 (3/9) | 23.71 (3/9) | -0.34 |
| lean_crossing | obey | 4.04 | 3.89 | -0.15 |
| lean_crossing | shots | 56.00 | 56.56 | +0.56 |
| lean_crossing | leanShots | 0.00 | 0.00 | +0.00 |
| lean_crossing | wallShots | 3.67 | 4.11 | +0.44 |
| lean_crossing | links | 38.78 | 38.44 | -0.33 |
| lean_crossing | heldLinks | 36.00 | 37.33 | +1.33 |
| lean_crossing | protectedLinks | 3.89 | 5.00 | +1.11 |
| lean_crossing | fullLinks | 2.56 | 3.44 | +0.89 |
| lean_crossing | seenLinks | 3.22 | 4.00 | +0.78 |
| lean_crossing | opposition | 3.78 | 1.78 | -2.00 |
| lean_crossing | incoming | 0.22 | 0.11 | -0.11 |
| lean_crossing | oppChecks | 85.89 | 86.56 | +0.67 |
| lean_crossing | opp | 6.56 | 4.22 | -2.33 |
| lean_crossing | oppEpisodes | 0.78 | 0.67 | -0.11 |
| lean_crossing | oppFresh | 0.00 | 0.00 | +0.00 |
| lean_crossing | oppEligible | 0.00 | 0.00 | +0.00 |
| lean_crossing | eligible | 0.00 | 0.00 | +0.00 |
| lean_crossing | full | 0.67 | 0.65 | -0.02 |
| lean_crossing | partial | 0.69 | 0.67 | -0.01 |
| lean_crossing | joint | 0.01 | 0.02 | +0.00 |
| lean_crossing | usable | 0.02 | 0.03 | +0.01 |
| lean_crossing | open | 0.29 | 0.30 | +0.01 |
| lean_crossing | stillOpen | 0.29 | 0.30 | +0.01 |
| lean_crossing | exposed | 0.32 | 0.34 | +0.02 |
| lean_crossing | holding | 0.61 | 0.61 | +0.01 |
| lean_crossing | leaned | 0.00 | 0.00 | +0.00 |
| lean_crossing | seenLeaned | 0.00 | 0.00 | +0.00 |
| lean_crossing | drift | 0.00 | 0.00 | +0.00 |
