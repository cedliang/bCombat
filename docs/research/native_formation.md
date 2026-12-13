# Native formation behaviour

[Research queue](README.md) · Target v1.25 · Supports [P4](../decision_roadmap.md#p4) and [P5](../decision_roadmap.md#p5)

**Untested brief.** Which useful positioning and recovery behaviours already occur under engine control? Can we observe them reliably enough to avoid competing with them?

Use the [advance](../../tools/test_harness/bcombat_test.VR/bench/bench_advance.sqf) and [halt](../../tools/test_harness/bcombat_test.VR/bench/bench_halt_cover.sqf) scenes as references. The [checkpoint archive](../checkpoint_roadmap_2026_12.md) records a Zeus observation where `formationTask` returned `NOTHING` during visible native activity. Test independent observations before relying on that field.

- Distinguish a genuinely unloaded mod from a loaded mod with selected units excluded. The latter still loads the [danger FSM configuration](../../addons/main/config.cpp). Verify the actual configuration and label each arm precisely.
- Start with the same small group approaching a halt on clear ground and near simple geometry. Compare leader and member displacement, formation slots, stops, rejoin delay and independent protection observations. Separate deliberate waiting from lack of progress.
- Expand to a second group size or movement mode only if it could change the interpretation. Keep mission settings matched across arms.

**Stop** with a list of behaviours observed in each configuration and what can identify them. If a genuinely native control is unavailable, leave attribution open. Do not change global formation settings.
