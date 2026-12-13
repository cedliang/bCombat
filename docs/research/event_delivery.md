# Engine event delivery and locality

[Research queue](README.md) · Target v1.25 · Supports [deferred engine integration](../decision_roadmap.md#5-deferred-opportunities)

**Untested brief.** Which events can reliably inform the machine that owns the affected AI? Start with a single event family. The [existing multiplayer hearing test](../../tools/test_harness/bcombat_test.VR/tests/test_mp_hearing.sqf) exercises the current relay. It cannot establish native delivery on its own.

- First compare native `Fired` and `FiredMan` notifications for the same simulation event on dedicated server and Headless Client. Observe the [existing relay](../../addons/main/lib/event_handlers.sqf) separately. Reverse ownership and repeat with different observer distances. Confirm the event at its source even when the receiver reports nothing.
- If the assignment continues, prioritise one outstanding dependency at a time. Candidates include `KnowsAboutChanged`, `CommandChanged`, `UnitKilled` and `AmmoExplodedNear`. Verify attachment scope, callback arguments, duplication and when the corresponding state becomes readable. Avoid assuming that a callback grants the same evidence as the danger queue.
- Record source and receiver identities, ownership, per-machine sequence numbers, actual callback counts and missing trials. Establish clock comparability before reporting cross-machine latency.

**Stop** per family with a delivery matrix and a recommendation on whether an implementation trial is justified. A dedicated server and HC cannot establish hosted or human-client delivery. Keep the relay and FSM in place.
