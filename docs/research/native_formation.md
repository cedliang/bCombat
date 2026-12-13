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

## What the motion records can and cannot tell us

- In native `33d1ede1`, site 0 member 1 spent 5.96 s of an 8.15 s pause with the same observed fields as the endpoint. Prone, sampled speed below 0.3 m/s, empty command, ready, REPLAN, FORMATION PLANNED, both leader fields 0 and formationTask NOTHING. The member later gained another 3 m north before any new waypoint. Distances still differed. A single pose or command would miss the distinction.
- In native `f71607ab`, the wall site's rear member was stationary behind the wall from 24.22 to 66.67 s relative to the first order. At the end of the first leg its slot was only 0.23 m away. Both measured lines were intercepted and the sight time still had a negative sentinel despite group reveal. Its second leg reached 3 m displacement at 9.07 s and 3 m north at 14.31 s. This shows incidental alignment is possible. The trace cannot establish deliberate shelter selection.
- In normal `b20fe3ee`, site 0, **all four reported positions stayed fixed** from 36.20 to 59.916 s. Leader formation bearing changed from 103.48 to 34.30 degrees. The rear slot shifted 8.03 m, reducing both slot distance and plan distance from 18.44 to 10.84 m. Leader separation remained 24.14 m. Measuring improvement against a moving reference can credit progress to a stationary member.
- In normal `9a23427e`, site 0, member 3 stood 10.48 m beyond the first waypoint and 20.07 m from its reported slot before restart. It gained only 13.65 m north in the second leg, finishing 0.76 m from its slot and 15.51 m from the leader. Keep the missed threshold. Interpreting this case as a failure to rejoin would be misleading.

### Scripted moves and release

All 32 full-detail west actors set the halt retry timestamp at least once. [The setter](../../addons/main/lib/halt.sqf) runs after the admission checks, before the search. No claims at the clear site or on leaders. At the wall, 11 of 12 members issued 13 logged halt moves. Two rear moves timed out and released, then tried again. All eight front members met the late two-line threshold, as did one rear member. The latter was still for only 75% of late samples. Keep protection and stationarity separate. In one retry the hold and release appeared at the same recorded time, 0.83 s **after** the second waypoint.

At the first sample of the new order, ten claims had STOP and DoNotPlan, one had MOVE and LEADER PLANNED. All eleven showed `stopped` false, both formation queries naming themselves and their own point within 0.1 m. Each logged a release with `doFollow anchor` and reason `squad moving` 0.60–0.83 s after the new order. Time from that release to 3 m north ranged from 2.61 to 10.31 s in the front and 15.96 to 23.75 s in the rear. In `525b4f46` the rear was already moving under the group again at +2.53 s, displaced 3 m by +11.58 s, gained 3 m north only at +24.42 s and finished 37.36 m farther north. The wall and route can affect physical progress after release. The log does not establish why a particular path was taken.

## Displacing one member

The initial traces suggest the rear slot can follow an intermediate member. A delayed response to the group leader or a changing formation direction could give a similar trace. Try one controlled intervention per group in a separate mission. Predict that moving index 0 moves the first two slots and moving index 1 moves index 3's slot even if both leader queries name 0. Add a fifth member for a left-side prediction, index 2 moving index 4's slot. Reversing the intervention and moving other members are controls. Test signed offsets before and after the intervention in a single frame, then on the next observation and after restoration. Separate a self point from motion of another actor's slot.

Pre-test prediction from the corrected native site B traces. In the group leader's formation axes, with forward positive, the first two slots track the leader at (±5, −5) m. The rear right slot appears to be relative to the **actual** first right member at (5, −5 + 0.66 max(0, 5 − |d − 10|)) m, where d is that member's fore-aft distance behind the leader. This fit also applies in the first excluded and normal logs if both members report leader 0. It predicts a 1.32 m departure from a rigid offset for a member moving from 5 m to 13 m behind. Test against independent interventions and subsequent unassisted travel before using this observation. No assumption that the engine uses this expression.

**Counterexample.** In two fresh native missions at `404a5ac` the group was already at rest, with no contact or waypoint. Eleven groups of 4 or 5, 50 local west soldiers per mission, 300 m between sites, WEDGE, BLUE, COMBAT, 8 s to settle. In `slotsA` (`3c6c8125`) use [4, 8] m. In `slotsB` (`8a33013e`) reverse both sites and vector. For each size move just one actor, once per index across groups, plus a zero move of index 1 in another group. Measure all actors before and after `setPosATL` within the same frame. Read again two frames later, about 0.47 s after that, immediately after reset in that frame, then after two more frames. Check the applied vector, unmoved actors, reset and leader identity independently.

- In 4/4 leader shifts both front slots moved the full vector. Rear slot changes were 0–1.37 m, consistent with the predicted fore-aft adjustment. Shams left the slots unchanged.
- In **all six** direct shifts of a front member with a rear neighbour, the rear slot instead matched (±10, −10) m relative to the group leader within 1 cm. The shift of the rear slot was just 0.032–0.175 m. The original prediction missed by 7.61–9.08 m. The exception persisted through the held observation and reversed immediately on restoration. Both leader fields named 0 throughout all 600 actor readings. Neither a moving leader alone nor a fixed relation to the member explains every case.
- The same-frame slot and plan also differed. For example after shifting the leader in the four-member A group, member 1's slot moved from [4.89, −4.88] to [8.89, 3.12] m, while its `DoNotPlan` point stayed at [4.89, −4.88]. By the held observation it planned the new point. At reset the slot was already back while the plan still named the displaced point.

### Testing when a slot follows an intermediate member

Two further native runs at `eee239b` (`54af64ce`, `2b64fd26`) used 16 independent four-member groups in a mission and displaced only the first right member. For a stationary rear member initially near its nominal position, every lateral displacement of ±0.5, 1.5, 3 and 4 m moved the rear slot equally. Forward and backward displacements of those sizes followed the fore-aft adjustment, including only 1.39 m of rear slot motion for 4 m backward. Every displacement of 6 m or more among the tested offsets instead gave the nominal leader-based slot. Four smaller increments totalling [4, 8] or [−4, −8] m in one frame had the same result as one jump. One sham in each mission. All initial responses were visible in the intervention frame.

**Second prediction, before the two-actor test.** Let N be the nominal rear position from the group leader, U the unadjusted rear position from member 1, and Q the actual rear member. The first eight travel missions and four perturbations suggest a switch to N when distance(Q,U) > 2 × distance(Q,N) + 5 m. Otherwise use the adjusted member prediction. Exclude split leadership. The largest observed left side minus twice the nominal distance in the adjusted set was 4.795 m, the smallest in the nominal set 5.244 m. This is a fitted hypothesis. Test values on both sides of the proposed boundary while independently moving Q. Use both lateral and longitudinal differences between Q and U, and reverse application order. A simple fixed displacement threshold predicts no return to member tracking at distances above 6 m.

## Why the plan can differ from the slot

On the coarse traces a stationary member could have a reported slot within 5 m while its FORMATION PLANNED point was 30 m away. Some of the largest gaps matched **five times the horizontal velocity** of the leader or of the preceding member in that wing. Other points fit a reading one sample earlier. An ordinary stale slot, a different reference actor, look-ahead and chance agreement are competing explanations. Test a separate open native group with one 55 m order, using every frame. Include turns and retain mismatches.

Before examining dense results, define an eligible observation as a new FORMATION PLANNED point more than 3 m from that member's reported slot. Compare with the previous frame and require a different mode, missing previous position or change exceeding 3 cm. Require consistent leadership and usable slots for the leader, member and reference through this frame and the ten preceding frames. Compare with any of these eleven **simultaneous** slot and velocity readings, at 1 cm tolerance. Use the group leader as reference for both front members and member 1 for the rear. Compare scaling by 4, 5 or 6 seconds, the unprojected slot and substituting the member's own velocity or the group leader's. This is a descriptive test of returned coordinates. It cannot measure how far ahead the engine intends to plan.

## Temporary leaders

The group leader never changed. Both formation leader fields sometimes pointed at a member, including the subject itself. In all four normal missions this occurred without a sampled move claim or retained owner event. Test a specific cause. The [legacy helper](../../addons/main/lib/maintenance.sqf) can reissue an order to a stationary leader. A new scripted order to one member could change the chain for others. Engine changes independent of maintenance and the effect of instrumentation are alternatives.

Use the [temporary wrapper](probes/formation_audit/probe.sqf) around the unmodified two-waypoint scene. Use [the hash-checked copy](probes/unstuck/instrument.py) of the release helper with markers immediately before each command, or bypass the body for all four members while retaining the same entry and exit observations. Sample the roster, both formation leader fields, commands, position of the actor in the roster, sampled velocity and planned distance at entry, command site and return. Check intervals, local owner, unchanged leadership of the group and restoration. Count changes inside the same frame separately from later samples.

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

The primary 16/16 120 s COMBAT missions are complete. Source at `404a5ac` and `eee239b` with unchanged SQF including the first four corrected trials run from `0daffa2` plus the same overlay. Raw checks agree across 73,160 actor readings. Native, excluded, normal, detail gave late wall interception in 1, 0, 0 and 9 of 12 members respectively. Short native pilot `7c90c7a7` used the original checks. Reject `ccf68b44` for a failed low static reference. Neither is pooled. The slot and offset tests above passed.

Next use `formation_slots --mode native --case boundA --window 8 --timeout 130` and `boundB`, then the [geometry reader](probes/formation_slots/geometry.py) in `intervene` mode to test the new boundary. Run [the dense probe](probes/formation_plan/probe.sqf) with `formation_plan --mode native --case north --window 40 --timeout 135` and a rotated direction. For [the maintenance check](probes/formation_audit/measure.py), run `formation_audit --mode normal --case trace_wall_A --window 120 --timeout 240`, bypass and swap. Test quiet and AWARE against the main native setup. The three new controls have been checked offline only.
