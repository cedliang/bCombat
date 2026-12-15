# Which part of reachable cover earns its cost?

[Coordinator desk](README.md) · 15 December 2026 · Draft research brief · Unassigned

**Decision.** Should we pursue a change to the existing approach score, pay for extra outdoor destinations and route checks, or leave selection alone? Use this comparison alongside the [contact experiment](../plans/contact_responses.md#first-experiment) to choose the next implementation. Neither launch worker owns this study.

## The missing comparison

An exposed soldier sees a nearby wall. The point behind it looks protected even a metre short. The last metre of the straight approach may run through the wall. A point around the end might work better, and a longer native detour can also be valid.

The [outdoor evaluator](../../addons/main/lib/cover.sqf) still rewards a protected approach and retains one point per object. The earlier [turnCourse study](../research/cover_freeze.md#does-the-short-turn-still-work-on-the-new-layouts) tested three combinations on `5354485`. Each result counts at least a second of continuous screening near the chosen point beginning within ten seconds.

| Destinations and route evaluation | Current approach bonus | Withhold bonus on a blocked final metre |
| --- | ---: | ---: |
| Existing choices | 12/72 | **Untested in this panel** |
| Extra wall-end points, checked short turns, landing margin and accessibility credit | 48/72 | 65/72 |

In the archived `lanes.csv`, 64 of the 65 successes in the combined arm had both `addedChoice` and `nearBend`. Those soldiers chose an additional point with a checked turn. This does not tell us which existing alternative would have won without those proposals. Corner checks alone cost a median 4 ms per actor in this panel. Measure the cost of detecting an obstruction too.

## Smallest useful study

1. **Pin the release.** Use gameplay `9ad144b` and record the new fixture and runner separately. The [historical replay](../research/probes/cover_freeze/README.md) pins gameplay and harness at `5354485` for the original wall panel. Preserve it. Use isolated mission variants on the release and the [research workflow](../research/README.md). Keep production files, default registry, launch policy, 12 m hop limit and recovery unchanged.
2. **Compare all four cells.** Keep the obstruction definition identical across the right column. Withhold only the existing eight points on a qualifying original destination. Keep the destination eligible. The bottom row bundles several changes. If it wins, that alone cannot establish how much each part contributes. Check actual scores, the winner on each object and the overall choice including continuing. Record the first divergence through permission, method, travel, protection and release.
3. **Challenge the result.** Start with mirrored approaches to the original wall and an already recognised contact. Include [concrete at +20° and a second wall model](../research/cover_freeze.md#what-happens-at-a-different-angle), an occupied turn, a valid detour and a soldier already screened. Retain hops-off controls. If the advantage survives, check how often the decision actually changes in ordinary encounters and measure simultaneous requests in a town before proposing adoption.
4. **Decide and stop.** Set the meaningful benefit and cost budget before collecting comparisons. Count independent missions, retain refusals and misses, and report sustained and final protection, first physical response, lost orders, collisions, elapsed decision time and frame cost. If the score correction alone captures the practical gain, pursue that smaller change first. If the extra search earns a repeatable advantage, scope a bounded comparison inside the [existing decision model](../decision_roadmap.md#reachable-cover). If neither helps beyond the constructed scene, defer. Recheck decisive cases on the accepted launch baseline before adoption.

Use a separate quiet host or wait for the ongoing timing runs to finish. If commissioned, move the working brief and results to a research report with a portable fixture. Keep any implementation and integration decision separate.
