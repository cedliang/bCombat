# Movement commands and arrival

[Research queue](README.md) · Target v1.25 · Supports [movement reliability](../decision_roadmap.md#4-supporting-work)

**Untested brief.** Can the observer distinguish a move that finished short, one still waiting to start and one replaced by a different plan? Which signals remain trustworthy when the route bends?

Start with [travel and cleanup](../../addons/main/lib/task.sqf), [ownership](../../addons/main/lib/owner.sqf), [the detour fixture](../../tools/test_harness/bcombat_test.VR/bench/bench_detour.sqf) and [prior movement results](../cover_decision_implementation_plan.md).

1. Establish a straight, unobstructed control. Compare a short requested move with a longer one, then repeat beside a wall. Measure requested versus final position, time to first progress, and whether the original order persists after stopping.
2. Compare a deliberate replacement and a legitimate bend against the control. Use the existing detour fixture as a starting point. Its paired cases vary both command and engine attack state. Isolate those factors before assigning causality.
3. Capture time-aligned command, expected destination, actual displacement, readiness, claim and release. Keep observing after a reported completion or cancellation. Test whether extra logging changes the outcome.

**Stop** with a signal table, observed arrival distances and representative ambiguous traces. Report where no signal predicts completion reliably. Leave deadlines, retries and production movement unchanged.
