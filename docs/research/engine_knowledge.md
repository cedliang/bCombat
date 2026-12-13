# Engine knowledge and memory

[Research queue](README.md) · Target v1.25 · Supports [P2](../decision_roadmap.md#p2) and [P3](../decision_roadmap.md#p3)

**Pilot only.** Which observations let us distinguish personal sight, a group report, a scripted knowledge boost and a remembered position? Establish which distinctions the engine exposes reliably and which bCombat would have to record itself.

## Scope and discriminating observations

At `0d1b859` the tracked executable and harness files match `527e4d9`. The test is whether a consumer can recover the source and age of a position from one read after a change in contact. If the unit flag or sight timestamp is personal, screening one member while exposing the other should separate them even after group knowledge converges. If a script can produce the same signature, that signature alone cannot identify sight. If a reported position tracks a subject now hidden, the displaced and stationary arms should diverge toward different current positions. Distinguish a last justified fix from a current fix, and the wrapper's policy clock from native forgetting.

## Starting evidence

- [Geometry](../../addons/main/lib/geometry.sqf) combines unit and group knowledge and uses the more recent sighting or danger time in `bcombat_fnc_get_target_knowledge`. Inspect the raw fields before the wrapper combines them. A wrapper's output cannot validate its own interpretation.
- [Perception tests](../../tools/test_harness/bcombat_test.VR/tests/test_perception.sqf) already use a screened group member and check stale knowledge. Reuse the isolation technique. [Alertness tests](../../tools/test_harness/bcombat_test.VR/tests/test_alertness.sqf) show why evidence age matters.
- [Danger processing](../../addons/main/lib/fsm.sqf) and [hearing](../../addons/main/lib/hearing.sqf) can change evidence or react to it. Record the enabled settings. Distinguish the engine-only condition from a loaded mod with selected features disabled.

## First experiment

Use a stationary observer, a same-group witness and a separate control group. Keep the subject quiet. Validate which observers can see it independently of their reported knowledge. Reset the subjects or use fresh groups between conditions to avoid carrying memory across trials.

| Condition | Comparison | What to establish |
| --- | --- | --- |
| Nobody has seen the subject | Baseline before any contact | Unknown values, sentinel times and empty positions |
| Observer sees the subject directly | Compare with the unknown control | Fields and timestamps that change on a personal sighting |
| Only the witness sees the subject | Compare screened observer with witness and unrelated control | Which fields propagate within the group, when, and whether personal sight is distinguishable |
| Scripted knowledge only | Keep everyone screened and record the exact intervention | Whether the resulting fields mimic either prior condition |
| Confirmed loss of sight | Pair a stationary subject with one that changes location out of view | Whether reported positions remain fixed, drift or follow unseen changes |

Record raw `targetKnowledge`, `knowsAbout`, `getHideFrom` and the bCombat wrapper where available. Sample before the cue, around the transition and through memory expiry. Keep simulation time, source, visibility, group, locality and coordinate system explicit. Record ground truth separately for analysis. Check for an unintended witness, another cue or residual visibility before attributing an update to the engine.

## Extension and stopping rule

Repeat any apparent distinction with fresh observers and reversed roles. Check whether the distinction survives normal v1.25 settings. Only expand to group changes, `ignoreTarget`, additional APIs or locality transfer if an unresolved difference would change how a consumer interprets the evidence.

Deliver a matrix of observable fields by source, a short timeline for loss of sight and at least one counterexample to any unreliable inference. If two sources remain indistinguishable, report the ambiguity and stop. Leave policy, thresholds and gameplay changes to the implementation agent.

## Resume

A 70 m pilot had clear rays but no acquisition in seven seconds. Its runner also failed during cleanup. I recovered the diagnostic log, stopped its container, fixed cleanup and rejected the run. In the next native pilot at 34 m north, 4/4 recipients acquired. All four screened peers initially reported the group flag alone and later both flags without a sight timestamp. Two exposures were of the leader and two of the member. No sight in the unrelated controls. This motivated longer sampling and an explicit acquisition check. HEMTT 1.22.0, build and offline self-test passed. No production or registry edits.

Use [the isolated runner](probes/README.md) with `knowledge --mode native --case sight --window 170 --timeout 300`. The retained fixture extends the open interval from seven to ten seconds and adds contamination checks. Repeat with reversed roles, screened scripted interventions and normal and reveal-disabled settings. Check whether a shift just after screening behaves differently from a shift after two seconds.
