# Legacy movement recovery

[Research queue](README.md) · Target v1.25 · Supports [mission compatibility](../decision_roadmap.md#4-supporting-work)

**Untested brief.** Does `bcombat_fnc_unstuck_unit` restore movement more often than it interrupts intentional pauses or valid orders?

Inspect [maintenance](../../addons/main/lib/maintenance.sqf), [task invariants](../../tools/test_harness/bcombat_test.VR/tests/test_task_invariants.sqf) and [ordered movement scenarios](../../tools/test_harness/bcombat_test.VR/bench/bench_evasive_cover.sqf). Account for the existing one-tick exception immediately after a cover release.

1. Observe first. Count invocations, actual command changes and subsequent progress. Include ordinary pauses, a recent hand-back and a reproducibly stalled movement. If the helper never intervenes, the scene cannot test its effect.
2. In an isolated fixture only, compare unchanged behaviour with the helper bypassed. Restore the original binding on cleanup and use fresh missions between arms. Keep other recovery, pursuit, orders and mission settings identical.
3. Compare completion of the original order, delay, replans, command loss and lasting stalls. Report how many trials actually reached the relevant branch. Use same-build repeats to assess noise.

**Stop** when the evidence distinguishes a useful recovery, a harmful interruption or insufficient coverage. Preserve a minimal reproduction of either effect. Do not remove the helper or change its policy during research.
