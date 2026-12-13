# Pending event experiments

**Untested designs.** No observations have been collected for either family. These files are outside the runner's top-level SQF glob. Review one family at a time after the [current investigation](../../../event_delivery.md#resume). Move its three files into the parent events directory before use. The readers import the adjacent journal module. Add the corresponding switch cases to `events/probe.sqf` before its default. Use separate fresh missions with `--mode native --hc --window 4 --timeout 220`. Check RPT errors, journals, controls, negative windows and actual callback signatures before accepting any trial. Repeat only after calibration.

```sqf
case "loss";
case "lossReverse": { ["losses", "loss.sqf"] };
case "effectPilot";
case "effect";
case "effectReverse";
case "effectDefault": { ["effect", "effects.sqf"] };
```

Use `loss.py` for the first pair of cases and `effect.py` for the remaining cases. Promote validated material into the event report and remove superseded drafts on completion. These are research probes only.

## Group loss

**Question.** Does the group owner see `UnitKilled` once, even for a leader? Would both peers process the same observation? The [danger path](../../../../../addons/main/lib/fsm.sqf) distinguishes DeadBodyGroup from other causes. A group membership change is a different observable from a particular survivor perceiving a body.

[Scene](loss.sqf) and [observers](losses.sqf). One new three-member group per test, no opposition. Require three live group members on both machines and the specified member's leader status before the owner uses `setDamage 1` once. No simulated combat, attribution requirement or modifications to the casualty handler. Cross the affected role with ownership. The reverse condition changes order and swaps which site is used for each role/owner cell. Independent observers on both peers use a group UnitKilled, the subject's object Killed and a mission EntityKilled, with a changed-state sampler on every frame. Capture group and unit identities, argument types, locality, life state, group membership, live counts and current leader inside each callback. Read directly on return, after the observation window and one second later. Require the administrative change from three to two live original actors and that the chosen subject is dead on both machines. Do not require synchronous death, a particular leader or membership behaviour in the verdict.

## Nearby effect notifications

**Question.** Can an actor's owner detect this event directly if another machine is running the simulation that produces it? [The current hearing path](../../../../../addons/main/lib/event_handlers.sqf) listens to an originating object's Explode event and has a separate relay. The [earlier proposal](../../../../checkpoint_roadmap_2026_12.md) also considered AmmoExplodedNear as an alternative to the danger event for individual actors. A callback at the point of origin might still require distribution to affected owners.

[Scene](effects.sqf) and [observers](effect.sqf). Reuse the synthetic VR effect in [the MP hearing test](../../../../../tools/test_harness/bcombat_test.VR/tests/test_mp_hearing.sqf), without calling the mod's handler, attributing it to a shooter or sending a manual relay. The process creating the virtual object must confirm its own locality and see one Explode with matching object. This is the independent positive control. On both machines, attach a separate AmmoExplodedNear and Explosion to each of three stationary AI. Two are equidistant on opposite sides, one owned by each machine. One distant control belongs to the effect's originator. Alternate the originating machine, use both VR sites and swap the near actors' positions on reversal. Start with the stock listener's damage protection, then compare with default damage handling. No search for a radius or effect strength.

Record callback type signatures, affected member index, whether the event object is present, local and identical to the originating token, and actor state when observed. Record the same actor state immediately after the request on the creator and at later checks on both machines. Count each receiver separately. No inference from a damage indication to perception, cause or a bus receipt.
