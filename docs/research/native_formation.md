# Native formation behaviour

[Research queue](README.md) · In progress, 14 December 2026 · v1.25 at `527e4d9` · Supports [halt and lull](../decision_roadmap.md#p4) and [position and posture](../decision_roadmap.md#p5)

## Answer

**Allow time for native progress.** In four fully unloaded COMBAT missions, 21/24 followers paused and later resumed without a new order. After a second MOVE, the slowest gained 3 m north at 19.18 s. All regained proximity and made progress. An actor could report ready under MOVE while travelling. `formationTask` gave no discrimination.

**Check what moved.** A [formation slot](#displacing-one-member) can depend on a neighbour even when both leader queries name the group leader. In two targeted missions about 4.3 cm of motion accompanied a 25.95 m change in the slot. [The planned point](#why-the-plan-can-differ-from-the-slot) can project well beyond that slot. Use physical progress against a stable reference, slot history, current ownership and actual protection separately.

**Reissuing a correct leader destination can split formation leadership.** The [release trace](#temporary-leaders) changed the formation of other soldiers in a single maintenance pass. The [unloaded replay](#is-the-command-itself-sufficient) reproduced this on six of six treated groups. A trial of narrower recovery needs member-level checks.

These are dedicated, local AI observations in WEDGE. Confidence is high in the counterexamples. The scenes do not identify intent, an optimum delay or a formation rule for other group layouts.

## Prior evidence and decision

The [checkpoint archive](../checkpoint_roadmap_2026_12.md) records a Zeus observation of `formationTask` returning NOTHING during visible activity, and examples where a formation position was the actor's own position. Treat those as leads. Use [advance](../../tools/test_harness/bcombat_test.VR/bench/bench_advance.sqf) and [halt](../../tools/test_harness/bcombat_test.VR/bench/bench_halt_cover.sqf) as references. Measure travel and the effect of geometry directly. Separate an empty slot from a point at the actor and from an independent slot, and any displacement from forward progress. Avoid claiming an internal state or intent from appearance.

1. A member may approach, move near protection or wait for others under native control. Alternatively, proximity to a wall may be incidental or just a detour. A member may wait away from its reported slot and later resume unaided. Test stops with renewed physical progress separately from a stationary endpoint and from failure to resume.
2. The currently exposed task, unit state, plan, command and formation leader may separate these cases. Try to find counterexamples where the same reading accompanies different outcomes.
3. [The installed FSM](../../addons/main/config.cpp) remains overridden when selected actors are excluded from bCombat. Compare fully unloaded native with excluded, ordinary v1.25 and full detail. Require local, living actors, matched mission and group setup, test rays, actual movement observations and direct ownership evidence when attributing activity to the script. Hold the default formation constant.

## Common setup and measures

The [two-waypoint scene](probes/formation/probe.sqf) puts two groups in one fresh VR mission. `combat_wall_A` has walls at site 1, `combat_wall_B` at site 0. Sites [1800,4100] and [5000,4100]. At the wall site the centres of two `Land_Stone_8m_F` sections are 7.5 m left and right, 9 m behind the first waypoint, heading 0. Four west AI per site in default WEDGE. Index 0 is the leader, 1 and 2 the right and left front followers, 3 the rear right follower. No formation or group speed override.

The [passive setup](../../tools/test_harness/bcombat_test.VR/bench/helpers.sqf) uses BLUE, no damage, no fleeing and AUTOCOMBAT off. COMBAT unless stated. A stationary, unarmed east contact with AI disabled is 100 m north of the first waypoint at each site. The [observer](probes/formation/sense.sqf) never transmits the ray results. Clear the stock actors, check all units and players, roster, side, ownership, life, behaviour and movement permissions. Verify group and waypoint identity. No shots. The nearest perceived enemy, if present, must be the intended contact. Forced reveal 4 was verified on the first sample. It does not date first contact or guarantee a personal sighting. Formation can already be in motion before the waypoint.

At t = 0 order all three members to follow the leader, reveal and assign a MOVE waypoint about 26 m north of the leader, completion radius 2 m. Activate the second MOVE 35 m farther north on the first sample at or after 60 s (60.000–60.182 s in the main series). Observe for 120 s total. Use measured initial positions, the last ten seconds before restart and the second leg separately.

- Use horizontal speed below 0.3 m/s for a sampled pause. Require at least two seconds from first to last such sample, initial northward gain of at least 3 m and another 3 m north after the pause before the next order. Report delays from a standing start separately. These are physical observations. No single movement label identifies intent.
- For a restart use the last position before the second waypoint as origin. Compare displacement of 3 m in any direction with 3 m north, 20 m north and a return within 20 m of the leader after both have gained 20 m, maintained for 2 s. The last is a broad regrouping check. Compare slot distance separately, including points within 0.1 m of the actor itself. Count unresolved cases at the end of the window.
- Trace from the opposing eye to the subject's actual eye and a torso proxy at 1 m above the actor origin, 0.35 m when prone. Use the first `lineIntersectsSurfaces` hit with FIRE and GEOM, excluding the endpoints. Count protection when both lines first hit assigned walls. Report the fraction of late samples and the number meeting 80%. Distinguish other intervening people and earlier crossings. Protection is specific to the tested lines. It does not establish why the group chose a position.
- Each main arm uses two missions per site assignment. The members and simultaneous sites share a process. Their sample histories are correlated. Use the mission as the replication unit.

**Calibration.** Two 90 s native pilots allowed 30 s for restart. A (`7c90c7a7`) passed the original checks. Reject B (`ccf68b44`) despite the passing harness. At both sites the low left reference ray hit an object other than the test walls at the final check. Its identity was unknown. The corrected static check inventories and skips intervening group members on the reference rays alone. The measured actor rays still stop at the first object. Both pilots are outside the comparison. The revised window allows 60 s for restart.

## Main comparison

All 16 corrected 120 s starts passed, four fresh dedicated missions per condition, two groups per mission. 128 actor records, 73,160 actor samples. A second read of the raw samples reproduced the pause, protection, restart and regroup counts and all overlay hashes. No unexpected RPT diagnostics. Baseline host and [stock startup messages](event_delivery.md#host-change-after-the-command-experiments) as before. Each run saw one worker, maximum reported load 0.35–1.83. Arma 3 2.22.154089 Stable Linux x64, VR Regular at noon, no human players or HC. Sample every 0.2 s, 567–575 snapshots over 120 s, maximum gap 0.234 s. The buffer was flushed afterwards. Peak measured time inside a sample block was 2.01 ms. This does not rule out observer effects.

| Condition | What loaded and ran | Run IDs in order with site assignment |
| --- | --- | --- |
| Native | Neither mod. No bCombat init or danger FSM. | B `33d1ede1`, A `a1cb5e66`, A `f71607ab`, B `2812fe02` |
| Excluded | CBA 3.20.0.261124 and v1.25, danger override and init present, only civilian side allowed. West actors outside scope. | A `6395c37d`, B `8628a2d5`, B `baba0bbb`, A `3573bd30` |
| Normal | Same addons, default settings, actors in scope, 1,250 m degradation distance. All 32 west actors had a false detail cache by the end. | B `73a753ea`, A `b20fe3ee`, A `9a23427e`, B `6877ea68` |
| Detail | As normal with degradation distance −1. Contact cover remained off. | A `5e827609`, B `7042827b`, B `fbd945b4`, A `525b4f46` |

### Stops and protection

Member counts per arm, excluding the two leaders in each mission. Each approach pause requires later physical progress before the second waypoint. For the wall-only stationary column, require 2 s with both lines blocked by those walls, speed below 0.3 m/s and north gain already at least 3 m. Late protection requires both lines in at least 80% of the last ten seconds of samples, regardless of speed. Still late uses the same 80% criterion with speed below 0.3 m/s, regardless of location. No actor in the open lanes had a wall hit. The stationary and late columns are separate tests.

| Condition | Resumed after a pause /24 | Episodes | Longest s | Still late /24 | Stationary behind wall /12 | Protected late /12 | Move claim /12 wall |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Native | 21 | 36 | 9.03 | 24 | 6 | 1 | 0 |
| Excluded | 23 | 43 | 12.84 | 24 | 6 | 0 | 0 |
| Normal | 23 | 43 | 18.06 | 23 | 5 | 0 | 0 |
| Detail | 18 | 31 | 8.92 | 21 | 12 | 9 | 11 |

The fractions of correlated late samples with both lines intercepted were 47/561, 0/567, 0/567 and 473/567 respectively. In detail four more samples had exactly one of the two lines hit. No other object was credited. In the earlier approach there were also six detail samples where a different object was first on at least one line.

### Displacement and regrouping

Median north gain across the first leg in metres, then elapsed seconds from the second waypoint. Report the median time to gain 3 m north separately by scene. The final time column uses the joint 20 m progress and proximity criterion defined above. All 32 leaders and all 96 members gained 3 m on restart. One missed the 20 m criterion. All 96 ended within 20 m of their leader.

| Condition | First leg m, leader / member | Restart 3 m, leader | Member open / wall | Member range, both sites | Regroup median, members | Met /24 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Native | 25.39 / 23.23 | 3.91 | 12.38 / 10.36 | 5.08–19.18 | 21.08 | 24 |
| Excluded | 25.50 / 24.63 | 2.95 | 9.45 / 14.78 | 5.54–24.82 | 25.35 | 24 |
| Normal | 25.50 / 24.23 | 4.75 | 7.70 / 9.13 | 4.66–19.28 | 21.00 | 23 |
| Detail | 24.81 / 21.80 | 2.26 | 6.76 / 6.19 | 2.86–24.42 | 20.81 | 24 |

The first leg gained at least 20 m north at some point for all 24 native, 24 excluded, 22 normal and 24 detail followers. On restart 3 m displacement preceded 3 m north for 4, 3, 5 and 13 members respectively. In detail a wall-side gap between those times reached 13.09 s. The detail wall followers had a median 18.40 m north gain immediately before restart even though all had crossed 20 m on the way in.

In native `33d1ede1`, site 0, member 3 first reached 0.5 m/s at +18.51 s. It had reported MOVE, ready true and FORMATION PLANNED as leader separation grew from 15.15 to 34.86 m. With no further intervention it gained 3 m north by +19.18 s and 20 m by +28.45 s. The first qualifying regroup interval started at +33.14 s. A ten-second check would have missed all of this.

The site contrasts are descriptive. In native and excluded combined, long starts ended in travel without bCombat acting on the group. Direction of the open versus wall median changed between those arms. Small repeated scenes do not estimate a general treatment effect. The COMBAT observations also include changes of posture. Just before restart 23/24 native, 24/24 excluded and 24/24 normal members were prone. In detail, 21/24 crouched, two were prone and one stood. Multiple features depend on detail. The timings cannot isolate the effect of a particular pose or release.

### Contact, behaviour and placement controls

To test whether the pauses required contact, remove both the contact and the reveal. Use COMBAT and a virtual point 100 m north, 1.6 m above the ground, solely for the observer. To test the movement labels, keep the passive contact and reveal and use AWARE. Keep BLUE, both waypoints, group size, timing and site swap. Check actual behaviour on every observation. A change in behaviour may also change posture and starting motion.

**No contact.** In two native COMBAT missions (B `2ee8c20b`, A `5a6c0b29`), 9/12 members paused and then resumed on approach. Five on open ground accounted for seven episodes. Four at the wall accounted for six, including the longest at 8.50 s. Two of the six wall members had a stationary interval behind a wall after travelling 3 m. None had late protection. All twelve met the regroup criterion after restart. Time to 3 m north was 4.69–17.49 s. The pause and recovery pattern occurred without either a contact or bCombat.

**AWARE with contact.** In A `6c18be95` and B `d7f152b7`, 8/12 members resumed after a pause, all regrouped and 3 m north took 4.44–16.18 s. One of six at the wall met the late protection test. It was the standing rear member in A. Its last slot was 0.08 m away. In B the equivalent member was already beyond the wall.

All six open-ground followers returned `getUnitState` WAIT on **3,411/3,411** samples spanning both legs and their stops. On all 321 samples with horizontal speed at least 1.5 m/s they had `unitReady` true and `DoNotPlanFormation`. Of those, 194 had an empty command, 127 MOVE. Speed reached 5.05 m/s. The reported destination could be 25.27 m from the slot. At the wall the same role set had WAIT on 243/394 fast samples. None of those six remained in WAIT throughout. In the main native COMBAT series the open followers had WAIT on just 5/852 fast samples. The label is sensitive to scene and behaviour. The release [formation predicate](../../addons/main/lib/predicates.sqf) already recognises both command values with this plan mode.

All four supplemental missions passed, 18,168 actor readings. The [rear slot prediction](#testing-when-a-slot-follows-an-intermediate-member) matched across all 4,542 snapshots. None required the switch to the nominal slot.

**Placement prediction.** The first two followers tend to stop near 5 m behind the leader. Move the same wall pair forward 6 m, to 3 m behind the waypoint. Shift the fixed reference rays by the same distance. If alignment alone can provide late protection, at least some native followers should meet the two-line test even with no contact. Repeat with the contact in native and detail. Examine separate front and rear results, move claims and the return to travel. The geometry can also change routes, so a new endpoint alone cannot identify a shelter decision.

## What the motion records can and cannot tell us

All 73,160 sample rows read `formationTask` NOTHING. The group leader's own slot lay within 0.1 m throughout. No slot was empty. Every native follower was seen with ready true at or above 1.5 m/s under MOVE. In three native members a renewed pause matched the same actor's final command, task, unit state, ready bit, plan mode, both formation leader fields, stance and low-speed test continuously for 4.20–7.96 s. Use physical progress against an independent goal and a time series. These measurements separate interruptions followed by progress, settled endpoints and unresolved windows. They do not reveal whether an internal wait was deliberate.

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

**Independent boundary tests.** In each fresh mission, 16 separate groups of four. Place Q 0, 1, 3 or 7 m to the right of N. Set the distance from Q to U to the proposed boundary plus −0.25, −0.05, +0.05 or +0.25 m. A uses a lateral offset and places member 1 first. B uses a backward offset, places Q first and reverses the site order. No change to the leader or member 2. Verify actual positions within 5 mm of the prescribed offsets. Evaluate the response in the intervention frame, before any later walking, and keep the follow-up and restoration separate.

All 32 native and 32 normal placements matched within 1 cm, half on each side. Both orders also followed the predicted switch at the later reads. In the native A group 7 m off nominal and 5 cm below the threshold, the actual member moved 4.36 cm in 0.564 s while the other three positions were unchanged. **The slot jumped 25.95 m** when the margin changed sign. The regular release A mission reproduced this with 4.32 cm of motion in 0.563 s. In B, the 3 m group 5 cm below the threshold showed an 11.35 m jump in both missions. No change in the two leader queries. Native A/B `8874fc7f` / `9d1b8a28`, normal B/A `c85f3ad2` / `f1f6babd`.

The fitted switch also described the qualifying rear observations in unforced travel. In the first eight COMBAT missions 8,051 eligible group snapshots included 39 nominal choices. In the eight repeats all 8,238 eligible snapshots matched within 1 cm, including 30 nominal choices in `9a23427e`. The 2,001 excluded snapshots across the 16 missions had a different reported formation leader for the rear member or its reference. The independent WEDGE test establishes a dependence on the **relative positions** of the members. It does not justify implementing a replica of the engine calculation. The observed relationship may change with formation, spacing, group composition, terrain or engine version.

## Why the plan can differ from the slot

On the coarse traces a stationary member could have a reported slot within 5 m while its FORMATION PLANNED point was 30 m away. Some of the largest gaps matched **five times the horizontal velocity** of the leader or of the preceding member in that wing. Other points fit a reading one sample earlier. An ordinary stale slot, a different reference actor, look-ahead and chance agreement are competing explanations. Test a separate open native group with one 55 m order, using every frame. Include turns and retain mismatches.

Before examining dense results, define an eligible observation as a new FORMATION PLANNED point more than 3 m from that member's reported slot. Compare with the previous frame and require a different mode, missing previous position or change exceeding 3 cm. Require consistent leadership and usable slots for the leader, member and reference through this frame and the ten preceding frames. Compare with any of these eleven **simultaneous** slot and velocity readings, at 1 cm tolerance. Use the group leader as reference for both front members and member 1 for the rear. Compare scaling by 4, 5 or 6 seconds, the unprojected slot and substituting the member's own velocity or the group leader's. This is a descriptive test of returned coordinates. It cannot measure how far ahead the engine intends to plan.

### Every-frame check

A single open native WEDGE, same passive contact arrangement, starting at [1800,4100] with the contact 126 m north. One MOVE waypoint at a horizontal offset of [0,55], [33,44] or [−33,44] m. The [frame observer](probes/formation_plan/probe.sqf) sampled 1,200 consecutive frames over 40 s per mission, recording positions relative to that origin. None of the leaders reached its waypoint in that window. The endpoint is outside the question being tested.

In the north pilot, adding five times the reference velocity to the member's slot explained 137/171 changes. Many misses instead lay about 16.67 m along that velocity. Fit the following **empirical model** in the pilot and use it without refitting for the two turns. Test just this frame and the immediately preceding one, using a single frame for both slot and horizontal velocity. For reference speed s in m/s, project the slot along that velocity by 5 × s metres, except for 2/3 < s < 10/3, where the offset is 50/3 m. The low-speed switch was suggested by measurements around 0.6665 and 0.6670 m/s. The data do not identify an exact engine threshold.

| Native case | New point over 3 m from slot | Matched 5 × velocity, 11 frames | Matched revised, current / previous frame | Revised including short offsets |
| --- | ---: | ---: | ---: | ---: |
| North `e75782f0` | 171 | 137 | 118 / 53 | 209/232 |
| Eastward `b6c2e5c7` | 195 | 136 | 132 / 63 | 229/251 |
| Westward `ed9d8eb8` | 172 | 139 | 131 / 41 | 216/238 |

The frame column assigns each match to the smaller residual. On the two turns the revised projection matched 367/367 qualifying updates. Substituting the member's own velocity matched 0/367. Substituting the group leader's for member 1's velocity when predicting the rear matched 0/119. Across all three missions, the unchanged slot and a 4-second projection matched none of the 538 updates even with the longer lookback. Six seconds matched two. Keep the misses when lifting the 3 m filter. Only 116/183 additional changes matched. Observations are correlated changes within three missions, not 538 replications. The model does not explain an arbitrary poll or establish how often positions update between frames.

**Example.** North frame 655, 16.209 s after the order. The rear member had zero velocity, ready true, MOVE and REPLAN, at [10.37,0.68]. Slot [9.48,2.05], 1.63 m away. Member 1 velocity [0.213,5.049] m/s. Reported point [10.54,27.29], 26.61 m away. Eight of nine native followers supplied at least one frame below 0.3 m/s, less than 2 m from the slot and more than 5 m from a FORMATION PLANNED point. [The release movement check](../../addons/main/lib/movement.sqf) asks whether a pause could interfere with travel. A far point can be useful for that purpose even when the soldier has made no progress. Avoid using that distance alone as a measure of lag or a destination to reissue.

### Loaded checks

At `fbc98d2` repeat the diagonal orders with default and full-detail v1.25, retaining the same prediction, actor eligibility and timing. Check init, scope, settings and end owner history. Four further fresh 1,200-frame missions passed. The end owner logs were empty. The group had at least one changed formation leader on 181, 270, 271 and 647 frames in run order. The fit is conditional on the relevant actors having stable leadership over the eleven-frame test history. The number of qualifying changes therefore varies substantially.

| Mission | 5 × velocity | Revised match count / qualifying changes | Revised including short offsets |
| --- | ---: | ---: | ---: |
| Normal eastward `e0c5391d` | 132 | 176/176 | 222/248 |
| Detail westward `796a95a2` | 40 | 181/181 | 209/222 |
| Detail eastward `0f75da11` | 46 | 192/192 | 227/267 |
| Normal westward `7c4e8a47` | 66 | 78/78 | 101/120 |

The revised model matched all 627 qualifying changes, including 151 rear-member updates. Substituting group leader velocity for the rear matched zero. Using the member's own velocity matched zero across all 627. Adding the smaller changes lowered coverage to 759/857. Even an exact match on this subset gives no guarantee about points during transitions or a different engine version.

## Temporary leaders

The group leader never changed. Both formation leader fields sometimes pointed at a member, including the subject itself. In all four normal missions this occurred without a sampled move claim or retained owner event. Test a specific cause. The [legacy helper](../../addons/main/lib/maintenance.sqf) can reissue an order to a stationary leader. A new scripted order to one member could change the chain for others. Engine changes independent of maintenance and the effect of instrumentation are alternatives.

Use the [temporary wrapper](probes/formation_audit/probe.sqf) around the unmodified two-waypoint scene. Use [the hash-checked copy](probes/unstuck/instrument.py) of the release helper with markers immediately before each command, or bypass the body for all four members while retaining the same entry and exit observations. Sample the roster, both formation leader fields, commands, position of the actor in the roster, sampled velocity and planned distance at entry, command site and return. Check intervals, local owner, unchanged leadership of the group and restoration. Count changes inside the same frame separately from later samples.

**Result.** Four normal missions passed. Trace A `be689854`, bypass B `f5cceff8`, bypass A `4ea5b1e4`, trace B `aa54149a`. Each had 40 visits per west actor during the 120 s window. Omit eight further visits per mission during the log flush. The handler ran across a frame boundary on four traced and one bypass visit. None of those changed leadership.

- In the two traces, **8/8 leader retries** changed both formation leader fields on the same frame. All eight leaders had MOVE and LEADER PLANNED just beforehand, then DoNotPlan and a 1e9 m destination distance. The group leader stayed index 0. All 24 member redirects also changed leadership. None of the other 608 visits, including 96 short-distance branch commands, did. The fields agreed at entry and immediately before each observed command. Each time leadership changed all four actors retained MOVE.
- Read each array as the four actors' reported formation leader indices in roster order. Five times the entire sequence `[0,0,0,0] → [0,1,1,1] → [0,0,2,2] → [0,0,0,3] → [0,0,0,0]` occurred inside one frame. The 0.2 s snapshots missed the intermediate states. In `be689854` frame 1985 this happened at both sites. The other three sequences left a temporary split for about 3–6 s. In B frame 267 for instance, [0,0,2,2] persisted until frame 357.
- Both bypasses preserved [0,0,0,0] throughout 640 visits and both sampled travel histories. No change to the recovery helper binding in the ordinary normal runs, which also showed splits in 5/8 groups. This supports the [earlier recovery finding](unstuck_ablation.md). It does not attribute every change in an uninstrumented run or establish a net effect on completion time.

### Is the command itself sufficient?

Yes in this control. Two fresh **native** missions, no contact, four separate groups of four at 300 m intervals in each, WEDGE, COMBAT, BLUE. North 45 m in `b0a6bdf8`, offset [−27,36] m and reversed sites in `4be37854`. A true MOVE waypoint with radius 2 m in all eight groups. The intervention occurred 0.034 s after issue in both missions. Each leader had MOVE, ready false, LEADER PLANNED, zero recorded horizontal error between plan and goal, and 44.84–44.89 m still to go. In one control per mission only read the fields. For the other three call `doMove` on the **group leader** with this exact planned point once. Then leave it alone or have the followers individually follow the original group leader in roster or reverse order.

Each line below occurred twice. The digits are the four reported formation leader indices. The two queries agreed. First five readings in each row were taken in the same frame. The last column is an observation after the intervening interval, without continuous observation.

| Arm | Before | After repeat or sham | Follow 1 | Follow 2 | Follow 3 | +2 frames | About +8 s |
| --- | --- | --- | --- | --- | --- | --- | --- |
| No repeat | 0000 | 0000 | 0000 | 0000 | 0000 | 0000 | 0000 |
| Repeat only | 0000 | 0111 | 0111 | 0111 | 0111 | 0111 | 0111 |
| Repeat then 1, 2, 3 | 0000 | 0111 | 0022 | 0003 | 0000 | 0000 | 0000 |
| Repeat then 3, 2, 1 | 0000 | 0111 | 0110 | 0100 | 0000 | 0000 | 0000 |

The first follower in both repeat-only groups still had LEADER PLANNED under MOVE at the later read. It had FORMATION PLANNED in the two controls. No group changed its actual leader. Reasserting a correct plan can change control of several soldiers. The follow commands here are diagnostic interventions. Their observed effect supplies no evidence for issuing them routinely.

## Reproduction

Use the [isolated runner](probes/README.md), the matching release and the [startup checks](event_delivery.md#host-change-after-the-command-experiments). Check shared capacity before a batch. Every call below runs a fresh single-worker mission. Use new names in a scratch directory. Each reader expects a JSONL ledger with the same stem as the RPT. Inspect diagnostics even after a pass. Check overlay hashes only for identical files, parameters and case.

```sh
out=$(mktemp -d)
p=docs/research/probes
formation_run() {
    topic=$1
    label=$2
    mode=$3
    trial=$4
    seconds=$5
    limit=$6
    python3 "$p/run.py" "$topic" --mode "$mode" --case "$trial" --window "$seconds" \
        --timeout "$limit" --log "$out/$label.rpt" --ledger "$out/$label.jsonl" || return 1
    python3 "$p/records.py" "$out/$label.rpt" || return 1
    python3 "$p/$topic/measure.py" "$out/$label.rpt"
}
formation_run formation travel1 native combat_wall_B 120 230
formation_run formation_slots intervention1 native boundA 8 130
formation_run formation_plan dense1 native north 40 135
formation_run formation_audit audit1 normal trace_wall_A 120 240
formation_run formation_order orders1 native orderA 8 125
python3 "$p/formation/summary.py" "$out"/travel*.rpt
python3 "$p/formation_slots/geometry.py" travel "$out"/travel*.rpt
python3 "$p/formation_slots/geometry.py" intervene "$out"/intervention*.rpt
```

- [Travel](probes/formation/probe.sqf) and [sampling](probes/formation/sense.sqf) with [checks](probes/formation/measure.py) and [summaries](probes/formation/summary.py). Repeat `combat_wall_A` and `combat_wall_B` twice per arm. The four blocks used native B, excluded A, normal B, detail A, then the swapped sites in that order. Reverse the second block then the first. Keep pilot durations and supplemental controls separate. [Primary measurements](#main-comparison) use the travel SQF at `404a5ac`.
- [Perturbations](probes/formation_slots/probe.sqf) and [reader](probes/formation_slots/measure.py). Use native `slotsA` and `slotsB` (source `404a5ac`), then `offsetA` and `offsetB` (`eee239b`). Use `boundA` and `boundB` with native and repeat B and A with normal (`760227e`). The [geometry test](probes/formation_slots/geometry.py) expects ordered roster indices and uses the group leader's formation bearing, in degrees clockwise from north. It reports misses separately.
- [Every-frame reader](probes/formation_plan/measure.py). Cases `north`, `eastward`, `westward`. Initial native SQF at `760227e`. For the loaded checks at `fbc98d2` use `normal` and `detail` on the two turns. Use the later reader to compare both fitted and original predictions.
- [Maintenance](probes/formation_audit/probe.sqf) and [reader](probes/formation_audit/measure.py). Always normal. Use `trace_wall_A`, `bypass_wall_B`, `bypass_wall_A`, `trace_wall_B`. The isolated runner packs the release helper with observation points and a copy of the ordinary travel probe. Source at `760227e`, use updated reader for the time window.
- [Unloaded order test](probes/formation_order/probe.sqf) and [reader](probes/formation_order/measure.py). Run `orderA` and `orderB` separately with native at `fbc98d2`.

## Resume

The four behaviour and contact controls passed at `0efb640`. For the last comparison, use the travel command above with `--case combat_front_A` and native, then native quiet B, detail combat A and B, native quiet A, native combat B. Use the same 120 s window. Check the shifted reference rays, actual two-line protection, claims by role and travel after release. Finish with limits and a decision table. No other studies remain open.
