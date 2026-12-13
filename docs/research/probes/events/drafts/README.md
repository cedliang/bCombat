# Pending event experiments

**Untested designs.** No observations have been collected for this family. These files are outside the runner's top-level SQF glob. Review this family after the [current investigation](../../../event_delivery.md#resume). Move its three files into the parent events directory before use. The readers import the adjacent journal module. Add the corresponding switch cases to `events/probe.sqf` before its default. Use separate fresh missions with `--mode native --hc --window 4 --timeout 220`. Check RPT errors, journals, controls, negative windows and actual callback signatures before accepting any trial. Repeat only after calibration.

```sqf
case "effectPilot";
case "effect";
case "effectReverse";
case "effectDefault": { ["effect", "effects.sqf"] };
```

Use `effect.py` for these cases. Promote validated material into the event report and remove superseded drafts on completion. These are research probes only.

## Nearby effect notifications

**Question.** Can an actor's owner detect this event directly if another machine is running the simulation that produces it? [The current hearing path](../../../../../addons/main/lib/event_handlers.sqf) listens to an originating object's Explode event and has a separate relay. The [earlier proposal](../../../../checkpoint_roadmap_2026_12.md) also considered AmmoExplodedNear as an alternative to the danger event for individual actors. A callback at the point of origin might still require distribution to affected owners.

[Scene](effects.sqf) and [observers](effect.sqf). Reuse the synthetic VR effect in [the MP hearing test](../../../../../tools/test_harness/bcombat_test.VR/tests/test_mp_hearing.sqf), without calling the mod's handler, attributing it to a shooter or sending a manual relay. The process creating the virtual object must confirm its own locality and see one Explode with matching object. This is the independent positive control. On both machines, attach a separate AmmoExplodedNear and Explosion to each of three stationary AI. Two are equidistant on opposite sides, one owned by each machine. One distant control belongs to the effect's originator. Alternate the originating machine, use both VR sites and swap the near actors' positions on reversal. Start with the stock listener's damage protection, then compare with default damage handling. No search for a radius or effect strength.

Record callback type signatures, affected member index, whether the event object is present, local and identical to the originating token, and actor state when observed. Record the same actor state immediately after the request on the creator and at later checks on both machines. Count each receiver separately. No inference from a damage indication to perception, cause or a bus receipt.
