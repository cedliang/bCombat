# Native formation behaviour

[Research queue](README.md) · In progress, 14 December 2026 · v1.25 at `527e4d9` · Supports [halt and lull](../decision_roadmap.md#p4) and [position and posture](../decision_roadmap.md#p5)

**In calibration.** Which useful positioning and recovery behaviours already occur under engine control? Can a local observer identify them reliably enough to avoid competing with them?

## Prior evidence and decision

The [checkpoint archive](../checkpoint_roadmap_2026_12.md) records a Zeus observation of `formationTask` returning NOTHING during visible activity, and examples where a formation position was the actor's own position. Treat those as leads. Use [advance](../../tools/test_harness/bcombat_test.VR/bench/bench_advance.sqf) and [halt](../../tools/test_harness/bcombat_test.VR/bench/bench_halt_cover.sqf) as references. Measure travel and the effect of geometry directly. Separate an empty slot from a point at the actor and from an independent slot, and any displacement from forward progress. Avoid claiming an internal state or intent from appearance.

1. A member may approach, move near protection or wait for others under native control. Alternatively, proximity to a wall may be incidental or just a detour. A member may wait away from its reported slot and later resume unaided. Test stops with renewed physical progress separately from a stationary endpoint and from failure to resume.
2. The currently exposed task, unit state, plan, command and formation leader may separate these cases. Try to find counterexamples where the same reading accompanies different outcomes.
3. [The installed FSM](../../addons/main/config.cpp) remains overridden when selected actors are excluded from bCombat. Compare fully unloaded native with excluded, ordinary v1.25 and full detail. Require local, living actors, matched mission and group setup, test rays, actual movement observations and direct ownership evidence when attributing activity to the script. Hold the default formation constant.

## Plan

Use two sites, a clear approach and two simple walls, in the same fresh VR mission. Counterbalance the sites. Four soldiers per group and a passive contact in each lane. Order the group to an initial MOVE waypoint, let it settle, issue another waypoint 35 m north and measure release. Record non-arrivals. Check posture and body and eye interception by the actual walls separately from other objects. Use a fixed cadence and buffered observations. Change threat or movement mode only to distinguish live interpretations. Stop with an account of what was observed and what could identify it. Leave policy and formation settings unchanged.

## What to measure

The two-waypoint series uses `combat_wall_A` (site 1 has walls) or `combat_wall_B` (site 0 has walls) at sites [1800, 4100] and [5000, 4100]. A default WEDGE of four west AI per site, assigned a MOVE waypoint about 26 m ahead. A second MOVE waypoint 35 m farther north replaces that order on the first sample after 60 s. Keep each full observation to 120 s. The group can be forming up before the first order. Use actual coordinates when measuring gain. Do not treat the reveal as proof of initial contact time. Evaluate the first approach, a fixed final ten seconds before the next order, and the second leg separately.

- Use horizontal speed below 0.3 m/s for a sampled pause. Require at least two seconds from first to last such sample, initial northward gain of at least 3 m and another 3 m north after the pause before the next order. Report delays from a standing start separately. These are physical observations. No single movement label identifies intent.
- For a restart use the last position before the second waypoint as origin. Compare displacement of 3 m in any direction with 3 m north, 20 m north and a return within 20 m of the leader after both have gained 20 m, maintained for 2 s. The last is a broad regrouping check. Compare slot distance separately, including points within 0.1 m of the actor itself. Count unresolved cases at the end of the window.
- Observe the first object between the opposing observer and each subject's eye and torso proxy. Count protection when both lines hit an assigned wall. Report the fraction of late samples and the number meeting 80%. Distinguish other intervening people and earlier crossings. Protection is specific to the tested lines. It does not establish why the group chose a position.
- Compare fixed arms in both site arrangements. Use at least two missions per site assignment per main arm where feasible. The members and simultaneous sites share a process. Record contrasts as repeated observations and avoid treating their sample histories as independent draws.

## Displacing one member

The initial traces suggest the rear slot can follow an intermediate member. A delayed response to the group leader or a changing formation direction could give a similar trace. Try one controlled intervention per group in a separate mission. Predict that moving index 0 moves the first two slots and moving index 1 moves index 3's slot even if both leader queries name 0. Add a fifth member for a left-side prediction, index 2 moving index 4's slot. Reversing the intervention and moving other members are controls. Test signed offsets before and after the intervention in a single frame, then on the next observation and after restoration. Separate a self point from motion of another actor's slot.

Pre-test prediction from the corrected native site B traces. In the group leader's formation axes, with forward positive, the first two slots track the leader at (±5, −5) m. The rear right slot appears to be relative to the **actual** first right member at (5, −5 + 0.66 max(0, 5 − |d − 10|)) m, where d is that member's fore-aft distance behind the leader. This fit also applies in the first excluded and normal logs if both members report leader 0. It predicts a 1.32 m departure from a rigid offset for a member moving from 5 m to 13 m behind. Test against independent interventions and subsequent unassisted travel before using this observation. No assumption that the engine uses this expression.

**Counterexample.** In two fresh native missions at `404a5ac` the group was already at rest, with no contact or waypoint. Eleven groups of 4 or 5, 50 local west soldiers per mission, 300 m between sites, WEDGE, BLUE, COMBAT, 8 s to settle. In `slotsA` (`3c6c8125`) use [4, 8] m. In `slotsB` (`8a33013e`) reverse both sites and vector. For each size move just one actor, once per index across groups, plus a zero move of index 1 in another group. Measure all actors before and after `setPosATL` within the same frame. Read again two frames later, about 0.47 s after that, immediately after reset in that frame, then after two more frames. Check the applied vector, unmoved actors, reset and leader identity independently.

- In 4/4 leader shifts both front slots moved the full vector. Rear slot changes were 0–1.37 m, consistent with the predicted fore-aft adjustment. Shams left the slots unchanged.
- In **all six** direct shifts of a front member with a rear neighbour, the rear slot instead matched (±10, −10) m relative to the group leader within 1 cm. The shift of the rear slot was just 0.032–0.175 m. The original prediction missed by 7.61–9.08 m. The exception persisted through the held observation and reversed immediately on restoration. Both leader fields named 0 throughout all 600 actor readings. Neither a moving leader alone nor a fixed relation to the member explains every case.
- The same-frame slot and plan also differed. For example after shifting the leader in the four-member A group, member 1's slot moved from [4.89, −4.88] to [8.89, 3.12] m, while its `DoNotPlan` point stayed at [4.89, −4.88]. By the held observation it planned the new point. At reset the slot was already back while the plan still named the displaced point.

## Reproduction

Use the [isolated runner](probes/README.md) at the pinned baseline, one fresh dedicated process per invocation. Choose unused paths outside Git. The reader expects a matching JSONL ledger beside each RPT. Review warnings separately.

```sh
out=$(mktemp -d)
p=docs/research/probes
python3 "$p/run.py" formation --mode native --case combat_wall_B --window 120 --timeout 230 \
  --log "$out/nativeB.rpt" --ledger "$out/nativeB.jsonl"
python3 "$p/records.py" "$out/nativeB.rpt"
python3 "$p/formation/measure.py" "$out/nativeB.rpt"
python3 "$p/formation/summary.py" "$out/nativeB.rpt"
```

## Resume

Checkout `0daffa2` plus the [probe](probes/formation/probe.sqf), [observer](probes/formation/sense.sqf) and [reader](probes/formation/measure.py). Short native pilot `7c90c7a7` passed the original checks. In the reversed site pilot `ccf68b44`, the final low reference ray returned another obstruction in both lanes. Reject. Keep real actor rays unchanged. For reference points only, inventory intervening group members and require the remaining static rays to match. Extend the window after the second order from 30 to 60 s to distinguish delay from non-arrival. The new reversed native mission `33d1ede1` passed. A rear member gained 3 m after 19.18 s and 31.6 m by the end. Compare other arms and isolate which group member's movement influences the rear slot.

The first excluded A (`6395c37d`), normal B (`73a753ea`) and detail A (`5e827609`) also passed. In detail A the two front followers received scripted halt moves and both lines hit walls throughout the late interval. The rear member timed out once and made another attempt. These are calibration missions, suitable for the common 120 s series if the fixture remains identical.

The swapped site repeats at `404a5ac` also passed. Native A `a1cb5e66`, excluded B `8628a2d5`, normal A `b20fe3ee` and detail B `7042827b`. Both detail runs protected the two front members at the wall. In normal A the clear group's four positions stayed fixed between 36.20 and 59.916 s while the leader's formation bearing went from 103.482 to 34.303 degrees. Rear slot distance fell from 18.44 m to 10.84 m. In the other lane the predicted rear position failed for 39 samples after temporary subgroups. Run the [intervention](probes/formation_slots/probe.sqf) extension with `formation_slots --mode native --case offsetA --window 8 --timeout 130` and reversed `offsetB` to separate size, direction and step count. Compare with the [geometry reader](probes/formation_slots/geometry.py). Independently repeat both site assignments in reverse arm order. Check whether the temporary subgroups follow scripted orders. Separate the COMBAT setting from the presence of the contact before drawing conclusions about native delays.
