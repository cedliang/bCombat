# Performance in busy frames

[Research queue](README.md) · Target v1.25 · Supports [cost measurement](../decision_roadmap.md#4-supporting-work)

**Untested brief.** Is frame cost dominated by frequently repeated cheap work, rare expensive searches or several systems running together?

Start with [sheltered bursts and open movement](../../tools/test_harness/bcombat_test.VR/bench/bench_evasive_cover.sqf). Inspect [utility](../../addons/main/lib/utility.sqf), [cover evaluation](../../addons/main/lib/cover.sqf) and [maintenance](../../addons/main/lib/maintenance.sqf) before adding probes.

1. Compare a control with measurement disabled against the same scene with low-overhead counters. Quantify observer cost. Keep logging outside the sampled interval where possible.
2. Separate event count, work per event and total work per frame. Split snapshot, collection and evaluation before exploring other systems. Avoid adding nested timings twice. Record how often checks were skipped.
3. Vary entity count or geometry independently. Report the host, simulation load, sample size, median and tail costs where supported. Distinguish VR fixtures from actual terrain. Defer timings if other agents are loading the host.

**Stop** with the most consequential measured cost, its scaling and a candidate experiment that could falsify the explanation. If instrumentation dominates, report that limit. Leave caching, scheduling and optimisation to later work.
