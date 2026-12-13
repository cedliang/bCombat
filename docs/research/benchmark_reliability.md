# Benchmark and test reliability

[Research queue](README.md) · Target v1.25 · Supports [measurement](../decision_roadmap.md#4-supporting-work)

**Untested brief.** Which differences are larger than ordinary same-build variation? Can a failure be attributed to fixture setup, engine behaviour or host contention?

Start from the [prior repeated checks](../cover_decision_implementation_plan.md) and any available raw reports. Choose one intermittent test such as [attack cover](../../tools/test_harness/bcombat_test.VR/tests/test_attack_cover.sqf) or [fire bearing](../../tools/test_harness/bcombat_test.VR/tests/test_fire_bearing.sqf), one controlled scenario and one live scenario.

- Run a small serial pilot using fresh servers. For A/A use the same pinned ref in both arms. Record scenario, trial, worker, concurrency, timings and failures, including setup and script errors.
- Separate assertion pass rates from metric distributions. Treat repeated observations within one mission as related. Report spread across independent runs, side bias and whether a single trial dominates the conclusion.
- Investigate concurrency only in an agreed idle window. Change one load parameter at a time. Avoid treating a later passing run as evidence that an earlier failure was spurious.

**Stop** with a practical recommendation for the sampled cases, a noise estimate and its limits. State what effect size the evidence could plausibly resolve. Do not extrapolate a universal repeat count or weaken assertions.
