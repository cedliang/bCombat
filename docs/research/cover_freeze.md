# Why a soldier can stand exposed after a cover order

[Research queue](README.md) · 14–15 December 2026 · Master `5354485` · [Isolated mission patch](probes/cover_freeze/README.md)

**Release update · 15 December 2026.** The [confirmation on the playtested build](#confirmation-on-the-playtested-build) isolates the contribution of two early knowledge writes. Both are gone in v1.26. Keep Confirm Visible Contacts enabled. The original study below uses “master” for `5354485` and “candidate” for `c4c1926`. Its diagnostic toggles, code references, recommendations and run totals belong to those revisions.

## Answer

**On first contact, bCombat can give Arma full knowledge of the opponent just before asking it to move.** The order is valid. The engine can take a long diversion or stop partway through a good route. While the cover task is active, bCombat asks for upright travel and usually holds targeting off. The result can be an exposed soldier who neither moves, turns nor shoots. Further near passes raise the suppression counters while he stays in the open.

In the [closest VR reproduction](#suddenly-under-fire-with-no-prior-engagement), 79 of 81 soldiers had a live halt with Enhanced Threat Reveal enabled and none did with it disabled. Both groups chose cover and issued native moves. The [Altis repeat](#repeating-first-contact-on-altis) gave 79 of 81 against one, yet only 26 of the latter group finished protected at their chosen point. [Holding the goal fixed](#knowledge-or-attention-at-the-same-destination) separated the early knowledge boost from gaze commands and the choice of destination. Hearing can get there before the first near pass. Suppressing further boosts only once the task is moving misses the critical window.

**The counters are poor release signals.** One soldier resumed after the last pass at bCombat suppression 93. Another resumed at 100 with three seconds of incoming fire left. Across [216 mid-route halts](#what-if-the-firing-stops-altogether-after-a-step), the mod counter rose in 214. By four seconds, 12/68 soldiers had made progress toward cover with no further fire and 15/70 with continuous fire. [Ending the task](#what-actually-changed-when-the-task-let-go) could restore a visible response while the soldier remained stuck. In the [same contact with bCombat suppression held at zero](#holding-the-counters-apart-in-the-same-surprise-encounter), all nine still stopped but now crouched or went prone. With early boosts removed and the **engine** meter reset to 1 every 100 ms, all nine reached shelter.

**For sudden contact, try the [separate perception build](#does-the-separate-perception-build-already-help) first.** With **Confirm Visible Contacts** on, it had zero live halts in 81 VR trials. Of those soldiers, 77 reached the chosen screen by ten seconds and 49 were still protected there at the end. It preserves responses to incoming events while leaving more of the initial acquisition to Arma. The [subordinate comparison](#does-the-result-hold-for-a-subordinate) also found pauses without an early boost.

**For an opponent the soldier already recognises, change the choice of cover.** In 72 varied approaches, asking whether a short turn would actually deliver the soldier to a protected point raised [sustained screening from 12 to 65](#does-the-short-turn-still-work-on-the-new-layouts) within the normal movement limit. [Trying two depths around the same wall end](#can-changing-a-single-proposal-keep-both-good-angles) made the result less sensitive to the direction of incoming fire. On the [perception candidate with paired soldiers and solos](#combining-route-choice-with-the-perception-candidate), checking the turn and removing a bonus for an obstructed approach raised sustained screening from 12/27 to 26/27. [One later check](#can-a-checked-hop-take-over-a-stalled-leg) also recovered some genuinely stopped soldiers while fire continued. It did little where [the route itself was blocked](#can-a-longer-trip-salvage-those-misses). Neither experiment is a release patch.

The [brief individual behaviour change](#a-brief-change-at-native-dispatch) showed how much the first calculation matters. It also produced [wall intersections](#close-contact-and-the-cost-of-a-false-success) and [persistent CARELESS after an ownership transfer](#an-unsafe-window-during-multiplayer-handoff). Keep that intervention out of gameplay.

These are results for the tested Arma 3 server and bCombat revisions. They establish multiple ways to produce the symptom and to prevent it in specific scenes. They cannot reveal the exact native code or prove which mechanism occurred in every player observation. The [recorded Altis house](#a-different-case-from-the-original-play-session) is a separate navigation problem.

| If you are investigating… | Start with |
| --- | --- |
| Choosing what to try | [Recommendations by symptom](#which-change-is-worth-trying-first), [what earlier work had tested](#prior-evidence-and-current-code) |
| A particular soldier in a mission | [Read the live trace](#distinguishing-the-cases-on-a-live-soldier), [compare the 14 m timeout](#a-trace-that-matches-the-complaint), [replay the console interventions](#replaying-the-live-console-commands) |
| A pause that seems to end with the burst | [Interrupt only after a halt](#stopping-close-fire-only-when-the-soldier-actually-freezes), [follow the task release](#what-actually-changed-when-the-task-let-go), [separate the suppression meters](#holding-the-counters-apart-in-the-same-surprise-encounter) |
| An unexpected fight | [Find the first knowledge write](#which-event-got-there-first), [compare subordinates](#does-the-result-hold-for-a-subordinate), [let the AI start the encounter](#does-this-need-a-scripted-close-burst) |
| A known opponent | [Isolate the formation state machine](#how-much-does-the-native-formation-state-machine-explain), [test a short turn](#turning-within-the-normal-limit), [move the obstacle](#changing-the-obstacle-layout), [change the angle](#what-happens-at-a-different-angle), [test recovery after stopping](#can-a-soldier-already-at-rest-be-rescued) |
| Risks and generality | [New orders](#acting-on-the-first-path-risks-losing-a-new-order), [locality](#an-unsafe-window-during-multiplayer-handoff), [damage](#damage-and-time-to-react), [mission benchmarks](#does-this-explain-ordinary-fights), [legs that actually paused](#which-legs-actually-paused), [excluded runs](#what-was-excluded) |

### A quick check on this build

In a copy of the original scene, start with the soldier standing and the opponent out of sight. Start a [read-only capture](probes/cover_freeze/README.md#capture-the-whole-pause) on the AI owner. Compare two fresh runs with **bCombat → Awareness & Hearing → Enhanced Threat Reveal** on and off from before contact. Confirm the setting in the trace. Use the same approach, cover and initial directions. Repeating the comparison matters more than the order of the two runs.

Check whether the soldier already knew the opponent when the first cover move began. Compare time spent upright and exposed, progress toward the requested point, eventual protection and ability to respond. Turning the setting off mid-halt will not undo an earlier boost. On this revision it changes several sources of information and attention. This is a diagnostic switch. Leave normal suppression and Direct Cover Hops unchanged for that check.

### Distinguishing the cases on a live soldier

The [console capture](probes/cover_freeze/README.md#capture-the-whole-pause) records on the AI owner and leaves the orders alone. Start before contact. It runs for 15 seconds and extends through the first observed building move. Read the order history alongside movement. Identify which of these happened **first**.

| Observation | What to check next |
| --- | --- |
| No new cover request or no moving record | The soldier may have chosen to stay, lost permission, or been interrupted before travel. A native path workaround has no demonstrated role here. |
| Active direct hop | The animation owns this leg. Check clearance, launch, handoff and cancellation before looking at native steering. |
| Live `doMove`, little speed or yaw change, metres left barely change | Check the pressure, stance and targeting locks, the first path and the time since the last incoming event. `BUSY` can last through the pause. |
| `moveTo` under `ATTACK`, sometimes `WAIT` | Check for earlier movement away from cover, `given again` and later gains. The [squad comparisons](#does-this-explain-ordinary-fights) found this even with the early knowledge writes blocked. |
| Speed high but distance increases | A diversion or a detour. Check solid geometry, later callbacks and whether the soldier comes back. |
| Steady gains up to timeout | Check the length of the actual route, injury, speed cap and the outdoor or building allowance. |
| A replacement order, an engine attack, a lock or a release | Follow the current owner. The last cover record alone can be stale. A retry can actively fight a new order. |

### A trace that matches the complaint

VR, `detail task`, rotation 1, lane 4. One soldier, a 14 m goal behind a wall, a separate panel across the direct route. To hold the destination and trigger fixed, the fixture submits a **hit-labelled task** directly. The incoming passes are live engine events. There was no physical wound. Time starts at the stimulus.

| Time (s) | What the server observed |
| --- | --- |
| 0.00, 0.10 | One cover request, then one `doMove`. |
| 1.44, 2.70 | The first path ended 10.51 m from the goal. The next had nine points and ended 0.71 m from it. |
| 3.10–7.92 | Standing, exposed, speed zero, heading 86°, 11.02 m to go. `MOVE`, `BUSY`, `LEADER PLANNED` at the requested point, live cover owner, zero return shots. The mod's suppression rose from 50 to 92. |
| 7.95 | Last recorded near pass. The opponent remained in place. |
| 8.22, 8.51 | Turn, then movement at 1.38 m/s. bCombat suppression 93, engine suppression about 0.98. No new path callback or cover order. |
| 10.15 | Abandoned as timed out, released to follow self. |

This is a close timing match. It cannot identify the engine code that released movement or prove that ending the burst caused the release. A filter looking only for `DELAY`, a bad destination or a missing path would miss this soldier. So would a test measuring only time to the first step. The [unit state reference](https://wiki.arma3.io/commands/getUnitState.html) describes `BUSY` in terms of a valid plan. Foot movement needs its own measurement.

### A different case from the original play session

The console record for **one 15 m hit move** included the destination. On stock Altis the displayed point is 0.034 m from position 2, counting from zero, of a small house (`Land_d_House_Small_01_V1_F`). This is a plausible building assignment. It was a different order from the recorded 14 m timeout. The start, approach, props, enemy and door states were unavailable. Only the point and approximate distance could be replayed.

In the [quiet site test](probes/cover_freeze/README.md#recorded-altis-point), one soldier at a time approached from 15 m away, every 45°. All eight straight lines met solid geometry. Without an enemy, CBA or bCombat, the engine reported the requested destination on all eight and got within 2.2 m on **none in ten seconds**, with either the recorded height or zero height.

Repeating with 32 s to travel, **all eight** got within 2.2 m horizontally at the recorded height, first doing so at 18.61–31.93 s. Six of eight did so at zero height, in 22.93–31.13 s. The others got within 2.45 and 2.82 m. Their longest MOVE stops below 0.3 m/s ranged from 2.1 to 5.5 s across the two runs. They turned or changed stance. The longest steady upright interval outside that radius was only 1.3 s. This could explain a long building approach with a changing state. It is weak evidence for a motionless, straight-ahead freeze. The 2.2 m radius alone does not establish entry, protection or a bCombat arrival.

When the engine was given the **exact building position** in a fresh 32 s test it got within the horizontal threshold in seven of eight approaches, first doing so after 18.93–29.71 s. A brief individual behaviour change through the first path or one second gave eight of eight, taking 9.60–25.10 s. Rounding the displayed coordinate is an inadequate explanation for the long waits.

With full bCombat, an explicit building task to that slot and no opponent, five approaches logged arrival after 19.60–24.19 s. Three timed out at 20.67, 21.40 and 25.61 s. They got as close as 2.56–2.84 m and travelled roughly 25–37 m before giving up, summing successive horizontal positions at 10 Hz. With the brief individual change, six logged arrival and two timed out. Fifteen of these sixteen actors started prone and the group was set to COMBAT. The longest steady upright stop in either group was 0.70 s. These are eight directions per condition in one environment. There was no measurement of wall contact at the house. In particular a fast arrival cannot certify a safe entry. The [owner trace](probes/cover_freeze/trace.sqf) correctly followed the longer task in both missions.

## Question and scope

Which parts of the stall happen inside Arma, which parts does current bCombat amplify, and can the soldier actually reach shelter sooner? Compare unloaded Arma with full-detail bCombat. Separate a delayed first step, a mid-route pause, a diversion, a takeover and a timeout. Track both the intended order and the physical result. Keep mission authority, group behaviour, obstacle avoidance and the ability to resume the fight in view.

## Prior evidence and current code

The [archived investigation under C3](../checkpoint_roadmap_2026_12.md) proposed a COMBAT formation hold plus a lower-level movement hold. Its formation edits and live observations motivate separate tests. The engine source is unavailable. A callback, state label or successful override cannot locate a particular C++ branch. Bohemia [described planning around areas under fire separately from suppression](https://dev.arma3.com/post/sitrep-00094) during development. That history suggests a control to try, without specifying the algorithm in this build.

The live debugging thread used the name **Advanced Developer Console** and called the change of destination “Poke B”. It is particularly useful for distinguishing the symptoms. One recorded hit move asked for 14 m and released about ten seconds later. With automatic combat disabled a soldier could still stall in AWARE, including a `DELAY` observation. A new lateral destination sometimes broke the hold. Repeating the old point did not reliably help. With targeting available, the soldier could rotate and fire instead of going to the destination. Sustained CARELESS sometimes produced a walk. Those are player observations on earlier builds, separate from the server trials below.

Three details in the earlier investigations affect what is worth trying again.

- The earlier engine comparison set both the individual and the group to CARELESS. The later playable prototype at `1e08fba` used the individual alone but disabled AUTOCOMBAT and kept the change through travel. The new comparison can end before the first step while leaving the group and AUTOCOMBAT alone.
- An earlier recovery experiment replaced the intended destination with a short move, then left the control on the short order. The CARELESS arm also received a new order for the original point. Reaching the original shelter under that comparison cannot isolate a behaviour change. This study includes a matching retry without a behaviour change.
- The earlier work also tested letting the soldier fire during a stalled move, then aborting and retrying in a lull. The latter looked promising in short tests. The subsequent playtest and damage scenarios raised concerns about abandoning valid moves. In the prototype at `0f28b76`, the DELAY branch could end a task even without a recent cue. The present interruption tests measure movement, firing and the effect of releasing a task separately.

The earlier work did compare a known opponent with an unknown one. It also tried omitting repeated reveals or suppressing the helper during movement. Those tests weigh against the idea that every bullet restarts the same timer. They leave open the exact time and content of the **first** information, the helper's separate gaze commands, and what happens when the soldier has already identified the opponent without a scripted boost.

The [direct hop work](../plans/direct_hop_smoothness.md) subsequently changed the common case. On the tested build Direct Cover Hops is on by default. The [movement study](movement_semantics.md) also found that a command, its planned point and progress can disagree. The old release and the current game code have different defaults and travel choices.

- [The hit handler](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/event_handlers.sqf) can request evasive cover with trigger `hit`. Near passes arrive through `Suppressed`. The [danger queue](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/fsm.sqf) skips legacy cause 9. An increasing counter does not establish repeated move requests.
- On a new [incoming window](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/suppression.sqf) the mod can call [Enhanced Threat Reveal](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/geometry.sqf) **before** deciding how to react. The same helper can also run through [hearing](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/hearing.sqf) and danger. A filter that starts when the soldier is moving can miss this earlier information. The [CQB check](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/cqb.sqf) has its own reveal under the same setting.
- [Task admission](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/task.sqf) generally asks for a weak upright posture on moves over 4 m. For a reactive move the owner saves and disables targeting features and clears watch. In the [suppression posture resolver](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/suppression.sqf), `bcombat_fnc_stance_set` uses the cover owner's `moveStance` before the normal pressure postures. It can request Up again while the soldier is stationary. It also suppresses redundant writes. A hop keeps its own stance.
- [The hop planner](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/hop.sqf) can take a whole clear outdoor move, including a validated corner, up to 12 m total. If a long route cannot run whole, **incoming fire** can still get a checked 8, 6 or 4 m launch with at least 4 m left. **Hit** skips that launch. The final snap requires coming within 8 m and meeting the timing and progress tests. A soldier held 11 m away never qualifies.
- For ordinary outdoor native travel the [cover task](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/task.sqf) generally has 10 s before timeout. The native order is normally `doMove`. Engine `ATTACK` can use `moveTo` with separate budgets and bounded reassertion. A building slot gets 20 s plus up to 10 random seconds. “Moving” in the [owner record](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/owner.sqf) means an action was issued. It says nothing about foot speed.
- At timeout the owner can stop its order, restore targeting, yield stance, watch the perceived threat and rejoin. A `doFollow self` release line can coincide with a whole set of changes. An immediate turn or shot then does not establish that the original move resumed.
- [Eligibility](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/predicates.sqf) also matters. For instance, overall or leg damage of 0.5 or more disallows a hop. The hit *reason*, actual injury, a mission lock and an obstructed route are different things.

## Reproduction

[Arma 3 2.22.154089 Stable, Linux x64](engine_builds/README.md), dedicated server, all subjects local except in the handoff tests, one server at a time. The loaded build reports 1.25, with CBA 3.20.0.261124. The exact gameplay revision is `5354485a49bb023f5f463afc5d61984abb235bfb`. The research fixtures are the accompanying patch. The [replay instructions and case key](probes/cover_freeze/README.md) include the commands, controls and rejection rules. The [rotation table](probes/cover_freeze/README.md#recorded-rotations) gives the repetitions for every case. All interventions run in disposable missions or a temporary test addon. The unloaded comparison omits both CBA and bCombat.

Most trials start upright at rest with one known opponent 20 m away, a screen at the far end and optional obstruction 6 m into the route. The normal eight-second stimulus stays aimed beside the start while the soldier can move away. We check actual delivery, near events and incidental impacts. Nine separated lanes share each 14 s mission. Directions alternate and treatments rotate across sites. The main comparisons use nine fresh servers per panel per map. The sites include open patches on Altis. They do not reproduce a specific saved game. Samples and lanes in one mission share a clock and simulation load.

**Shelter by ten seconds** means within 2.2 m of the fixed point and screened from the source in the same sample. A separate measure uses the first point chosen by the solver. Timing starts at the stimulus. The ten-second cut does not move when the task starts a later leg. Count an in-game timeout as a failed move. Check final screening separately. The ray is a torso proxy. It cannot verify the whole body or other sightlines.

## Results

### Does the native suppression meter explain it?

The unloaded `isolate` panel varied the contact and the meter on the same 14 m open route in six fresh VR missions. Targeting was disabled to approximate reactive travel. There was no mod to assign a travel stance.

| Contact at issue | Engine meter or feature | Shelter by 10 s |
| --- | --- | ---: |
| Opponent removed before the order | Natural | 6/6 |
| Opponent removed before the order | Set to one every tick for 8 s | 6/6 |
| Silent opponent, no scripted reveal | Natural | 6/6 |
| Silent opponent, revealed | Natural, zero measured | 0/6 |
| Silent opponent, revealed | Set to one every tick for 8 s | 0/6 |
| Hostile passes, revealed | Natural | 0/6 |
| Hostile passes, revealed | Zero at every 100 ms sample for 8 s | 0/6 |
| Hostile passes, revealed | SUPPRESSION disabled, reading −1 | 0/6 |
| Captive source left neutral | Natural, no received near event | 6/6 |

All three active hostile rows recorded 480 near events apiece. Resetting a value on a clock leaves time for changes between samples. The disabled-feature arm is an independent control. The captive emitted all 480 requested events, but the observer received no near-event callbacks. That is an emission control only. In two of six silent unrevealed starts `knowsAbout` already read 4. Treat the contrast as a change in the reveal intervention, never as proof that a particular knowledge scalar governs movement.

The meter alone was insufficient to prevent travel. A known silent threat could be enough to make the soldier take a poor route. None of these 54 lanes met the two-second quiet **upright** criterion. The evidence here is about travel failure. The next comparison isolates what makes a stopped soldier *look* frozen.

### What bCombat contributes

VR `pressure`, nine rotations per row. Hops were deliberately disabled, and the task received a fixed hit reason. The middle columns are median cumulative seconds exposed more than 2.2 m from shelter at less than 0.5 m/s in the first eight seconds. The upright column is the standing subset. The next column counts subjects with a continuous upright pause of at least two seconds, within 0.4 m and 20° of the start of that pause, with no shots or hop.

| Route and change | Slow (s) | Upright (s) | Quiet upright pause | Returned fire by 8 s | Shelter by 10 s |
| --- | ---: | ---: | ---: | ---: | ---: |
| 14 m, normal travel | 1.9 | 1.9 | 3/9 | 0/9 | 0/9 |
| Hold bCombat pressure at zero | 2.7 | 1.6 | 0/9 | 0/9 | 0/9 |
| Suppress further travel stance decisions | 2.1 | 1.6 | 0/9 | 0/9 | 0/9 |
| Travel crouched | 2.8 | 1.0 | 0/9 | 0/9 | 0/9 |
| Keep targeting | 6.8 | 6.4 | 0/9 | 9/9 | 0/9 |
| Keep targeting and suppress further stance decisions | 7.2 | 2.8 | 0/9 | 9/9 | 0/9 |
| 7 m, normal travel | 6.8 | 6.4 | 6/9 | 0/9 | 1/9 |
| Hold bCombat pressure at zero | 6.6 | 2.2 | 0/9 | 0/9 | 0/9 |
| Travel crouched | 6.2 | 1.0 | 0/9 | 0/9 | 2/9 |

The pressure control bypasses accumulation. Every sample in that arm read zero on the mod counter. Native reactions were still available. The change can affect other mod decisions too. Removing only the later posture output leaves the initial weak Up in place. On the nine normal 14 m moves the stance resolver returned Up 12 times during travel, in addition to any initial task writes. The older description of a command every 100 ms does not describe this run.

The visibly frozen pose is sensitive to bCombat. Failed travel survives removing the counter, the extra stance requests or the targeting locks. One can even eliminate every quiet pause by letting the soldier shoot and still spend most of the burst exposed. Conversely, a soldier can move a considerable distance in the wrong direction. On the normal 14 m arm one went more than 27 m from the goal.

The obstructed `upright` comparison strengthens this distinction. With hops off, four of six stock soldiers had the quiet upright pause and one reached shelter. Suppressing later stance output, holding Middle, or resetting weak stance to AUTO at native dispatch produced no such pauses and **0/6 arrivals for each**. With AUTO, all six still spent at least two continuous seconds at very low speed during MOVE. Stopping accumulation gave 2/6 arrivals. Keeping targeting gave 1/6. Combining targeting with removal of further posture output gave 0/6.

### Did the firing gap release the soldier?

In VR `detail gaps` we gave 27 soldiers each a five-, eight- or eleven-second burst with a wall across the route. At each cutoff, look only at soldiers still exposed, at rest for the previous second and more than 2.2 m from the goal. Look forward two seconds for 0.8 m displacement in **any** direction, and separately for 0.8 m progress toward cover. The same person can qualify at both times.

| Check | Burst ends now | Burst continues |
| --- | --- | --- |
| At 5 s | 0/8 moved, 0/8 gained | 0/15 moved, 0/15 gained |
| At 8 s | 2/8 moved, 0/8 gained | 5/11 moved, 2/11 gained |

All 23 at the first check and 18 of 19 at the second had a near event in the preceding two seconds. As soldiers leave the starting area, an ongoing burst can miss them entirely. An order can also be running out of time at the second check. This controlled comparison does not reproduce a dependable release on silence. The opening trace shows how compelling the timing can look on an individual soldier.

We repeated the three burst lengths in unloaded Arma with targeting disabled and a repeated weak upright request for eleven seconds. At five seconds 0/10 who stopped receiving the burst progressed 0.8 m within two seconds, against 1/20 with it continuing. At eight seconds the comparison was 2/7 against 2/9. Across the 54 subjects 30 met the visible two-second pause criterion. This version has no bCombat pressure accumulator or cover timeout. The targeting and posture controls intentionally reproduce part of the mod's travel policy.

### Stopping close fire only when the soldier actually freezes

The more specific player observation was a stationary soldier with no time to engage, then direct continuous fire at close range, no turn, no shooting and no movement until a break. The next test aimed the stream at the original position from 15 m with damage disabled. The comparison **started during the halt**. Once a soldier stood exposed in an active native move for a full second, quiet within 0.4 m and 20° and still receiving fire, the source either took a three-second break or kept going. The assignment was fixed by lane before the mission. The soldier received no intervention.

In `contactBreak` the AI chose a move for incoming fire in all 81 encounters. It chose a point about 7.39 m away in 36, and 14.79 m away in 45. A panel crossed the straight route. All 81 used `doMove`. In `taskBreak` the hit-labelled task received the fixed 14 m goal in all 81. The subjects registered impacts but no damaging Hit callback. A total of **74 and 59** respectively qualified for the comparison within seven seconds. Each had five or six distinct near or impact times in the previous 0.6 s. Nobody had fired back. In the next 0.2–2 s, all interrupted lanes recorded zero further cues, against 17–19 on the continuing lanes. No task released or regained both targeting features within those two seconds.

The split below was made after inspecting the data. Before a first step the soldier was within 3 cm of the start. After a step the soldier had travelled at least 0.8 m. Each cell counts soldiers who displaced 0.8 m within two seconds of the check. The second count requires that much progress towards the actual goal.

| When the halt was detected | Interrupted | Continuing |
| --- | --- | --- |
| AI choice, before first step | 20/23 moved, 15/23 gained | 12/14 moved, 11/14 gained |
| AI choice, after first step | 0/20 moved or gained | 0/17 moved or gained |
| Fixed task, before first step | 1/20 moved, 0/20 gained | 1/13 moved and gained |
| Fixed task, after first step | 0/16 moved or gained | 0/10 moved or gained |

An **immediate** start, defined more generously as moving 0.2 m at over 0.5 m/s within half a second, also failed to separate these conditions. For AI choice before the first step that was 15/23 on interruption and 7/14 on continuation. Across both types after the first step it was 0/36 and 0/27. Four of those 36 turned more than 20° in two seconds, all in the fixed task. None of the 27 did. A smaller effect on orientation remains plausible.

This accounts for an important part of the observation. An interruption during initial waiting can be followed almost immediately by movement, yet continuing often produces the same result. A step can lead into a much longer halt later. Only 2/81 of the AI choices were screened at their chosen points by ten seconds. The selected groups differ in size, goal and timing. These numbers cannot rule out a response to silence under different geometry, orders, damage, human control or longer gaps.

### What if the firing stops altogether after a step?

The three-second test could intervene during startup, or resume just as the soldier was about to move. Looking through the **last tick before resumption** in the earlier comparisons gave a reason to check for a delayed effect. Among the 135 marked after a step with the normal deadline, 18/75 with a break and 5/60 without had moved 0.2 m at over 0.5 m/s by that tick. Only **3/75 and 3/60** had gained 0.8 m toward cover. These are exploratory counts across scenes, including the [surprise comparisons](#suddenly-under-fire-with-no-prior-engagement) and the normal deadlines below.

We repeated the test from scratch, waiting until the soldier had moved at least 0.8 m from the start, then stood exposed and quiet on the same order for a second. In `suddenStop` the two sides started unaware behind screens. In `contactStop` the fixture gave full knowledge at contact. In both cases the soldier chose cover. Keep the opponent in place. Per mission three lanes continued, three interrupted for 30 ticks and three ended the stream for good, **only on detecting that halt** by tick 60. Each scene ran on nine fresh VR and nine fresh Altis servers. The observer and stimulus followed the frame clock after the initial tick. The [scheduled attempts](#what-was-excluded) are separate.

All 324 soldiers requested cover for incoming fire and issued `doMove`. The observer found **216 mid-route halts** across all 36 missions, three to nine in each. The other 108 never had an intervention. Displacement on detection was 0.82–4.59 m. The bCombat suppression reading **rose during 214 of those 216 still intervals**. At the mark 170 showed BUSY, 44 REPLAN and two PLANNING. Each had five or six distinct incoming cue times in the last 0.6 s.

| Assigned stream | Halted / assigned | Started by 4 s | Moved 0.8 m by 4 s | Gained 0.8 m by 4 s | Gained before release | Timed out |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Continue | 70/108 | 23 | 19 | **15** | 36 | 70 |
| Three-second break | 78/108 | 31 | 24 | **20** | 38 | 72 |
| Stop | 68/108 | 19 | 17 | **12** | 31 | 68 |

Time starts at the halt. Outcomes after the first column of counts apply to those who halted. A start means 0.2 m displacement and speed over 0.5 m/s. A gain is measured toward the original chosen goal. All 216 still had a moving owner at four seconds. None displaced 0.8 m in the first two seconds. Two in the brief interruption arm met the smaller start threshold then. The first observed gain was just beyond that window, at 2.007 s.

The interventions separated the counters. From 0.2 to 4 s after the mark, the continuing group had 38 distinct cue times each, the short interruption had 7–10 and the stop had none. At four seconds median bCombat suppression was 100, 89 and 78.5 respectively. Median native readings were 1.049, 1.000 and 0.553. With silence, the native reading could fall substantially while the mod counter was still high.

**36 soldiers regained ground under continuing fire.** In every one the mod reading was higher than at the halt, reaching 100 in 31. No recorded cue interval around those gains exceeded 0.135 s. All 36 timed out. Only one of the 216 marked soldiers had sustained screening at the chosen goal by ten seconds. Across all 108 assignments per arm, including those never interrupted, that outcome occurred five times with continuation, seven with a break and zero with a stop.

In the surprise setup alone, progress within four seconds was 10/41, 12/39 and 9/40 in table order. With full knowledge at contact it was 5/29, 8/39 and 3/28. The numbers allow smaller timing effects and differences between scenes. Ending fire was neither necessary for progress nor a reliable way to restart a frozen soldier.

### What actually changed when the task let go?

In `finishContact` and `finishTask` we repeated the close interruption test and independently shortened the travel deadline in four of nine lanes. The first ordinary task poll after the halt expired the current leg. It then ran the usual cleanup. Of 162 subjects, 125 qualified. All 59 early releases occurred within 0.23 s. Nobody using the normal deadline released in the next two seconds.

| At the detected halt | Fired within 2 s | Turned over 20° | Moved 0.8 m | Gained 0.8 m |
| --- | ---: | ---: | ---: | ---: |
| Normal deadline, burst continues | 0/28 | 9/28 | 4/28 | 3/28 |
| Normal deadline, burst pauses | 0/38 | 10/38 | 9/38 | 7/38 |
| End task, burst continues | 21/30 | 21/30 | 2/30 | 2/30 |
| End task, burst pauses | 29/29 | 28/29 | 1/29 | 1/29 |

The contrast was particularly clear **after a first step**. All 31 early releases fired within two seconds, including all 16 still under fire. All 31 on the original deadline remained silent. None of the 62 moved 0.8 m. Across the full comparison, both targeting features were observed enabled in 57/59 early releases and 0/66 controls. Samples can miss brief changes. Neither the additional break nor a forced timeout got a qualifying soldier to the chosen screened point by ten seconds.

The striking reversal from standing still to reacting can be a result of the owner releasing a whole set of restrictions. This separates the impact of release from a break in the incoming stream. We cannot assign the effect to any single cleanup command. Ending the task early would also abandon many moves before the soldier reached cover.

### How much does the native formation state machine explain?

The earlier report linked the freeze to the COMBAT branch of Arma's Formation state machine. To test that separately, I inspected the seeded 2.22 `characters_f.pbo` configuration and made [derived test types](probes/cover_freeze/formation.py). Each used the same soldier base. The unchanged subclass controls for inheritance itself. The server checked the state inventory, transition targets and seven selected properties before accepting a type. No global replacement. The following are VR `machine` and `machineBend`, six trials of each route, fixed 14 m hit-labelled moves with hops off. A broad stop counts at least two continuous seconds below 0.3 m/s during MOVE, before the final 2.2 m, regardless of pose, firing or turning. Both pause measures use the first eight seconds.

| Formation change | Quiet upright pauses | Broad stops | Shelter, open | Shelter, barrier |
| --- | ---: | ---: | ---: | ---: |
| Stock | 4/12 | 8/12 | 0/6 | 0/6 |
| Unchanged subclass | 6/12 | 7/12 | 1/6 | 1/6 |
| Route all three `Cover_reached` links to `Clean_up` | 0/12 | 4/12 | 0/6 | 0/6 |
| Skip `formationProvideCover` on entry | 0/12 | 6/12 | 0/6 | 3/6 |
| Skip `formationHideInCover` on entry | 4/12 | 7/12 | 0/6 | 1/6 |
| Skip both entry actions | 0/12 | 2/12 | 0/6 | 0/6 |
| Send the leader through the member's search path | 5/12 | 9/12 | 0/6 | 0/6 |
| Route the earlier COMBAT transition to `Excluded` | 0/12 | 2/12 | 6/6 | 0/6 |
| Earlier change plus the three `Clean_up` links | 0/12 | 0/12 | 6/6 | 3/6 |

**Removing the pose and completing the move give different answers.** All 12 `Clean_up` moves timed out. One diverged to 35.3 m from its goal. The combined change produced no broad stops, yet a soldier ended up as far as 46.6 m from the goal during the run. `Excluded` still calls a native function and enters a path search. The result cannot identify which internal condition made the difference.

A second comparison, `machineCue`, separated danger from formation. On the open route, a soldier with `fsmDanger` set to the stock `"-"` reached shelter 0/6 times. With an empty `fsmFormation` it was 6/6, and with both changes also 6/6. Briefly disabling FSM at dispatch worked 6/6. On the blocked approach in `machineCueBend`, the corresponding four results were **1/6, 2/6, 2/6 and 0/6**. Briefly changing individual behaviour at dispatch got 6/6 there, with either danger setting. Across all 216 lanes of the four panels `formationTask` always read `NOTHING`, including during the pauses. This command cannot reveal those internal transitions in this test.

These edits are diagnostic. They affect far more than an individual cover move, and we have no evidence that general formation travel, reloading or support for neighbouring soldiers would survive them unchanged.

### What if the order starts on the first incoming event?

The previous formation work used a different sequence. Here both sides are outside bCombat's allowed sides. CBA and the mod are loaded. The subject starts in AWARE. At the first actual `Suppressed` event the observer disables targeting, clears watch and issues one native order. There is no travel stance or speed command. All 162 subjects were already in COMBAT at that event, about 0.03 s after the stimulus began.

Without a scripted reveal, **all 54 subjects on each of the 5 m and 14 m routes** reached shelter by ten seconds. Eight on the short route had a broad stop, including three of six stock soldiers. A trial that measures any delay as a failure will give a different result from one measuring arrival. Fifteen of the 54 on the long route already had nonzero `knowsAbout` in the first sample. All 54 had some knowledge during the burst.

With a strength-four reveal just before the first pass, the 14 m stock soldiers went from 6/6 arrivals to **0/6**. Five of the six had a broad stop. All six stayed close enough to receive all 90 near events. An unchanged subclass got 1/6. The three-link change to `Clean_up` and the removal of both entry actions each got 0/6. Bypassing the earlier COMBAT transition, removing the formation FSM, holding AWARE with AUTOCOMBAT disabled or changing individual behaviour until the first callback each gave 6/6. There were no two-second quiet upright pauses on either 14 m panel.

This separates the reported behaviour mode from what the engine was told about the threat. It also helps explain why two probes with apparently identical COMBAT orders can disagree. The earlier investigation's exact sites, units and local Zeus session were unavailable for replay.

### Does it matter *when* Arma learns of the threat?

Unloaded VR `notice`, six rotations. The opponent stopped being captive in the same frame as the order. Each soldier got one 14 m move and the same burst at the start. A scripted `reveal` can add information without changing the displayed knowledge value. All 54 soldiers reached `knowsAbout` 4 during the first eight seconds.

| Scripted reveal relative to the order | First callback (median s) | Shelter by 10 s |
| --- | ---: | ---: |
| None | 0.27 | 6/6 |
| Strength 1 just before | 0.23 | 6/6 |
| Strength 2 just before | 0.95 | 0/6 |
| Strength 4 just before | 0.90 | 0/6 |
| Strength 4 just after, same frame | 0.97 | 0/6 |
| Strength 4 at next observation, about 0.1 s | 0.23 | 6/6 |
| Strength 4 after 0.5, 1 or 2 s | 0.25–0.28 | 18/18 |

In the strength 1 and 2 arms the very first sample already read 4 every time. The paths diverged anyway. In the 36 successes the last reported point on the first path was 0.71 m from the goal. In all 18 failures it was 11.77–27.61 m away. The 100 ms result here describes a specific opening frame. It is a poor basis for a universal delay on reveal or a cap on knowledge.

Two further panels help interpret this result. The first `targetKnowledge` read in `noticeBend` and `lateNotice` still classified the previously captive opponent as **CIV in 12/12 strength 1 cases**, against **EAST in 12/12 strength 2 cases**. All 24 read 4 on the scalar. Side recognition is one observable difference. There may be others. The barrier gave 1/6 arrivals with immediate full reveal and 6/6 with the next-tick reveal. Waiting 1.5 s to issue the open move, while the burst was already under way, gave 0/6 with a full reveal at contact, 0/6 when revealed immediately after the order and 5/6 one tick later. All six without scripted reveal arrived. These comparisons still share the initial captive transition. They cannot show that limiting a reveal solves a fight against an already recognised enemy.

### Suddenly under fire, with no prior engagement

This is the closest controlled match to the reported start. In VR `suddenOn` and `suddenOff`, the enemies were hostile throughout. Two opaque screens separated them before contact. Neither knew about the other and neither received a scripted reveal from the fixture. At the instant the screens disappeared, a close stream started 15 m away. As in `contactBreak`, the observer interrupted it in preassigned lanes **only after** detecting a real one-second halt. The exposed soldier had to choose a response. All 162 requested cover for incoming fire and used `doMove`. Median time from contact to the first move record was 0.30 s on and 0.33 s off.

| Enhanced Threat Reveal | Live halt detected during fire | Quiet upright pause ≥2 s in first 8 s | Screened at chosen goal by 10 s | At that goal and screened at the end | Timed out |
| --- | ---: | ---: | ---: | ---: | ---: |
| On, default | 79/81 | 77/81 | 4/81 | 10/81 | 74/81 |
| Off | 0/81 | 0/81 | 77/81 | 51/81 | 0/81 |

The difference held in **all nine rotations**. With reveal on, each mission had eight or nine halts and zero to two arrivals by ten seconds. With it off there were zero halts and eight or nine arrivals. The two-second pauses survived requiring an unbroken MOVE with the cover owner active, with median longest intervals of 4.20 s on and 0.50 s off. The tight and loose definitions below gave 76 and 79 pauses on, zero and zero off. These are nine shared-clock replications per setting in a deliberately difficult scene.

The first sample showing `knowsAbout` 4 came at 0.10–0.13 s with the setting on, **before** the move in all 81. With it off the same reading came at 1.30–1.70 s, **after** the move in all 81. All 81 off cases had an earlier observation with a new sight timestamp and EAST classification while both `targetKnowledge` flags were false and the scalar still zero. The engine could register sight before these other fields changed. See the earlier [knowledge study](engine_knowledge.md).

The halt comparison is informative before the stimulus changes. Later outcomes include the interruptions. Among soldiers marked before the first step, 18/24 moved 0.8 m within two seconds of a break, as did 18/21 under continued fire. After a step **0/20 and 0/14** did. Those 34 were all BUSY, still had the cover order, and showed no turn over 20° in the next two seconds. The continuation group registered 18 more cue times each. The interrupted group registered none.

One potential explanation is that changing knowledge changes the **destination**. The closer wall won 67/81 times with the setting off and 36/81 on. Another is that the setting affects both gaze and knowledge through multiple callers. Even among the farther choices the split was 14/14 arriving off and 3/45 on, but those are different selections. The following controls address both concerns.

**Did they eventually move while the stream continued?** Of the 21 uninterrupted cases marked at the start, all 21 gained at least 0.8 m towards their marked goal before owner release. Their median wait from the mark was 0.60 s. Of the 14 marked partway, five later displaced 0.8 m and four made that much progress before release. Those four took 2.71–5.81 s from the mark. Their bCombat suppression at the mark was 72, 73, 75 or 81. At the progress sample it was **100 in all four**. Each timed out.

For all 25 soldiers making progress on a live order, no gap in distinct near or impact timestamps exceeded 0.134 s from the last event at or before the mark to the next event after that progress. That directly tests whether those recoveries needed a break. It leaves open what would have helped the others.

**How long did the protection last?** With the setting off, all 81 logged arrival and finished within 2.2 m of the chosen point. Only 51 had at least one uninterrupted second of screened samples beginning by ten seconds. They were the same 51 still screened at the end. With the setting on, only four passed this one-second test.

The other 30 soldiers in the off condition all chose the nearby wall. Their median longest screened interval there was only 0.30 s. None exceeded 0.71 s. In 26 of the 30 the first sample at or after release already showed exposure. Counting only the first screened sample would call 26 of these 30 successful. All 14 who went farther had sustained protection. For the nearer choice it was 5/31 going east and 32/36 going west. The wall kept the same orientation when the direction of travel reversed. These are conditional comparisons. The soldier picked the point and could turn to fight. They suggest investigating the approach and where the soldier comes to rest.

#### Repeating first contact on Altis

Nine further missions per condition, with the same surprise and interruption rules on the nine [outdoor sites](probes/cover_freeze/sites.sqf). Every soldier issued `doMove`. A live halt required a second of stillness while the active soldier was upright, exposed, quiet and receiving incoming cues. The two-second measure uses the first eight seconds of the encounter. Sustained screening requires an uninterrupted second beginning by ten seconds.

| Enhanced Threat Reveal | Live halt | Quiet upright pause ≥2 s | Screened by 10 s | Sustained | Screened at goal at end | Timed out |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| On | 79/81 | 68/81 | 4/81 | 3/81 | 10/81 | 69/81 |
| Off | 1/81 | 0/81 | 41/81 | 25/81 | 26/81 | 1/81 |

Every on mission had eight or nine live halts. The sole halt with the setting off occurred before the first step. That soldier made progress within two seconds. With it on, the first full knowledge **sample** came at 0.10–0.13 s, before the move in 69 of 81. With it off it came at 1.30–1.63 s, after every move. A poll can lag the actual write, as the next experiment shows.

With the setting on, **72 of the 79** were marked at the start. Of those, 32/40 moved at least 0.8 m within two seconds of a break and 25/32 did so without one. Of the seven marked after a step, 0/4 moved with the break and 0/3 without it. These are mostly initial waits. The smaller number of mid-route stops here makes the VR comparison more informative for those.

With the setting off, **all 81 finished within 2.2 m** of the selected point. The task logged 51 arrivals, 29 dropped orders and one timeout. At the nearer wall, 0/37 eastbound and 19/36 westbound had sustained screening. Six of eight going farther held protection. The improvement in movement transferred to Altis more reliably than the protection on arrival.

### Knowledge or attention, at the same destination

The `suddenFixed` lanes never interrupted the eleven-second burst. The soldier chose to seek cover. A mission wrapper held the outdoor destination at the same protected point 14 m away, through the normal dispatch checks. Another wrapper isolated five commands in the [reveal helper](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/geometry.sqf). It could leave `glanceAt` and `doWatch` available, permit the two forms of `reveal`, do both, or do neither. Hearing, the incoming handler, the danger queue, native senses and the separate CQB loop kept running.

**First contact replay.** In rotation 1, lane 0 the helper boosted the soldier from zero to four in the contact frame. The movement order came at 0.30 s. The first path ended 12.51 m from the requested point. By 2.64 s another ended only 0.71 m away. From 2.70 to 8.01 s the soldier stayed upright, exposed and BUSY, 13 m short. The mod counter rose from 60 to 100. At 8.11 s the soldier moved again **with the counter at 100 and the stream still arriving**. Near events continued until 10.95 s. The task timed out at 10.38 s.

In lane 6 of that mission the helper skipped boosts in the first half second, with gaze unchanged. The order came at 0.17 s. The first path ended 0.71 m from the goal at 0.37 s. The next eligible boost came at 0.74 s. Both soldiers then had a full knowledge reading well before the first step. This one went around the wall, started a final snap at 5.84 s, reached screened proximity at 8.01 s and recorded arrival at 8.61 s. The source kept firing at the start after the soldier moved clear. The comparison holds the goal and stimulus fixed. The precise order times, route and subsequent received pressure still depend on the encounter.

Across all nine rotations each arm made nine native moves for incoming fire. All started from rest. The 14 m goal, source, wall and orientation within the lane were held fixed by construction. Rotation changes the site and reverses travel. Counts below are out of nine per row. The final column repeats the intervention with ordinary cover selection in `suddenSignal`.

| Helper intervention | Fixed goal, quiet pause ≥2 s | Fixed, screened by 10 s | Fixed, screened at end | Chosen goal, screened by 10 s |
| --- | ---: | ---: | ---: | ---: |
| All commands | 9 | 1 | 2 | 0 |
| Knowledge only | 9 | 1 | 1 | 0 |
| Gaze only | 0 | 9 | 9 | 8 |
| Neither | 0 | 9 | 8 | 9 |
| Boost only when increasing the scalar | 9 | 0 | 1 | 0 |
| Skip boosts during the move | 9 | 0 | 1 | 1 |
| Skip boosts for the first 0.5 s | 0 | 9 | 9 | 8 |
| Neither, scripted full reveal at contact | 9 | 0 | 3 | 0 |
| All, plus brief individual CARELESS | 4 | 6 | 9 | 6 |

**A single write was enough.** In the fifth row the helper made exactly one knowledge write per soldier, from zero to four at contact. In the sixth, three to eleven writes were allowed per soldier, the first always before the order. The seventh allowed 28–42 writes each, starting 0.53–0.74 s after contact. Two of those nine first boosts preceded the first path callback. None preceded the order. Each arrived. In the free-choice repetition the one delay arm that paused had already had a boost before travel. These tests point to the sequence around dispatch. They give little support to a timer restarted by each `reveal`.

The median distance from the first path endpoint to the reference was 10.51 m with all commands or knowledge alone, 0.71 m with gaze alone, neither or the half-second delay. The frame observer registered no wall segment contacts or solid crossings on either panel. The brief behaviour intervention also yielded a median 0.71 m first error, yet four soldiers still paused. The first path is evidence about one part of the problem. A useful path does not guarantee immediate movement.

**Same fixed goal on Altis.** Another nine missions gave all nine quiet pauses with all commands, seven with only the knowledge boost, none with only gaze and none with neither. Screened by ten seconds was 0, 0, 8 and 9 respectively. Median first path error was 11.91 m in the first two arms and effectively zero in the last two. In all 18 of the first two cases the observer inside the helper recorded a boost at contact before travel. A sampler polling the knowledge scalar at 10 Hz would have missed that sequence in three of them because travel began before the next sample.

Skipping during travel still gave eight pauses and one screened in time. Delaying for half a second gave one pause and eight screened in time. In the sole failure the boost came at 0.566 s, travel at 1.369 s and the first path at 2.903 s, ending 11.97 m from the goal. The other eight got their first boost after dispatch. A fixed sleep buys a different window in each mission. The timing result is a reason to check the provenance of the knowledge.

### Holding the counters apart in the same surprise encounter

This is a direct test of the original suppression hypothesis. In `suddenMeter` all 81 soldiers made an incoming-fire decision and received a native move to the same screened point 14 m away. The source continued for eleven seconds. Direct hops were available. The experiment left the initial posture request alone except in the Middle arm and left gaze available throughout.

A **physical stop** below means at least two seconds under 0.3 m/s in MOVE with more than 2.2 m left, regardless of pose or shooting. The quiet upright measure also requires exposure, little displacement or turn, no hop and no shots. Both are assessed in the first eight seconds. Each row had nine trials.

| Intervention | Physical stop | Quiet upright pause ≥2 s | Shot by 8 s | Screened by 10 s |
| --- | ---: | ---: | ---: | ---: |
| Unchanged | 9 | 9 | 0 | 0 |
| Reset engine meter to zero every 100 ms | 9 | 9 | 0 | 0 |
| Bypass bCombat suppression accumulation | 9 | 0 | 0 | 0 |
| Remove later bCombat travel stance output | 9 | 0 | 0 | 0 |
| Request Middle for travel | 9 | 0 | 0 | 0 |
| Keep both targeting features | 9 | 0 | 9 | 0 |
| Skip the helper's knowledge boosts | 0 | 0 | 0 | 9 |
| Skip boosts, hold engine meter at one every 100 ms | 0 | 0 | 0 | 9 |
| Skip boosts, bypass bCombat suppression accumulation | 0 | 0 | 0 | 8 |

**The player was seeing a real contribution from suppression handling.** Look only at the low-speed MOVE samples away from the goal. On stock, all 598 showed the soldier standing exposed. With bCombat accumulation bypassed, there were 595 such samples, all exposed. Only 188 were standing. All nine soldiers crouched or went prone at some point during those stops. Removing only the later travel stance output left 599 slow samples and only 178 standing. With targeting retained, all 562 slow samples were standing, but now each soldier could turn and shoot. These counts describe pose during the stop. Adjacent samples are not independent trials.

Bypassing the mod accumulator held its counter at zero and affected the reactions that rely on a successful accumulation. The engine resets controlled every observed value during the stream, with changes between observations still possible. The high setting of one is an experimental value. Ordinary `getSuppression` readings went above one in every `suddenOn` and `suddenOff` lane on both maps at some point. Keep the raw readings when comparing the two meters. In every row with boosts, the first boost preceded the order. Median first path error was 10.51–12.51 m. In the three rows skipping boosts it was 0.71 m, even with the engine meter held high. In that high-meter arm, bCombat pressure peaked at 63–91 and all nine logged arrival. None of these 81 lanes had a measured wall contact. The [underlying order and stance owners](#prior-evidence-and-current-code) explain why removing the standing symptom alone leaves a travel failure.

### When can knowledge change without the same pause?

In `suddenGate` there was no break in the stimulus. The same 14 m goal applied. The contact started with both sides unaware. Gaze commands remained available throughout. Each gate lets through the next ordinary helper attempt after a condition is met. No delayed command is queued. Each row had nine incoming-fire moves.

| Permit knowledge writes | First permitted write (s) | Before order | Before first path | Quiet pause ≥2 s | Screened by 10 s |
| --- | --- | ---: | ---: | ---: | ---: |
| Immediately | 0.00 | 9 | 9 | 9 | 0 |
| After 0.1 s | 0.17–0.46 | 9 | 9 | 8 | 1 |
| After 0.5 s | 0.53–0.87 | 0 | 0 | 0 | 9 |
| After 1 s | 1.00–1.13 | 0 | 0 | 0 | 9 |
| From first native dispatch | 0.27–0.67 | 0 | 7 | 0 | 9 |
| From the next path callback | 0.53–1.03 | 0 | 0 | 0 | 9 |
| Only with positive knowledge | 1.34–1.73 | 0 | 0 | 0 | 9 |
| Skip during recent sight | None | 0 | 0 | 0 | 9 |
| Never | None | 0 | 0 | 0 | 9 |

The positive-knowledge arm already read four at every first permitted write. In the dispatch arm the first write still found zero. It came **0.03–0.40 s after the order**. Seven of those writes preceded the first path report and all nine soldiers reached screened proximity. All 63 soldiers in the last seven rows stayed screened at the chosen point for at least a second and were screened there at the end. Only 43 logged an arrival. The other 20 logged a dropped order. No observed wall contacts.

The contrast between a 0.1 s delay here and the [unloaded comparison](#does-it-matter-when-arma-learns-of-the-threat) is diagnostic. The unloaded clock started at order time. Here it started at the first attempted helper command, which could come well before the move. A small fixed timer can easily expire on the wrong side of dispatch. Tying perception to the arrival of an order or path event would introduce its own failure if the soldier never moves. Evidence for a contact is the better criterion to investigate.

### Which event got there first?

The `suddenOrigin` panel logged the actual caller at each knowledge write. It left gaze, the CQB loop, incoming suppression, hearing and danger processing intact. Only the helper's permission to execute `reveal` varied across the first eight lanes. No scripted prior reveal, interruption or fixed destination. All 72 moves came from incoming fire.

| Permitted source of helper knowledge | First write after contact | Quiet pause ≥2 s | Screened at chosen goal by 10 s |
| --- | --- | ---: | ---: |
| Hearing, with any subset of the other two | Hearing, 0.00 s | 36/36 | 1/36 |
| Incoming, with or without danger | Incoming, 0.13–0.67 s | 15/18 | 2/18 |
| Danger queue alone | Danger, 1.47–2.01 s | 0/9 | 8/9 |
| No source | None | 0/9 | 8/9 |

In the first two rows every first write requested strength four from a scalar of zero, before the move. In the danger-only row all nine read four **before** that first permitted write, and it occurred after both the move and first path. Isolating hearing alone gave 9/9 pauses and 0/9 arrivals. Isolating incoming alone gave 7/9 pauses and 1/9 arrivals. Leaving either early caller free to boost can defeat the intervention. A ninth arm retained all writes with brief individual CARELESS. It still had five pauses but reached the selected screen 7/9 times.

This explains why a seemingly reasonable fix in the `Suppressed` handler alone can disappoint. In this single-soldier group the [hearing callback](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/hearing.sqf) reached the leader first. The [incoming handler](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/suppression.sqf) independently had another opportunity before committing the decision. This attribution is specific to the encounter. Another soldier's group reports, elapsed time, visibility and prior engagement can all change the sequence.

### Does the separate perception build already help?

The [candidate comparison](probes/cover_freeze/README.md#comparing-the-separate-perception-candidate) uses `c4c192626997d7969818e45b014b2ad421cff423` from `codex/perceived_evidence_impl`. The two revisions share ancestor `25f808d`. This is a full gameplay comparison. Eleven SQF modules under `lib` differ, including order handling and search. Both builds identify as 1.25. The candidate is pinned. Later work on that branch through `702184f` changes formation refresh and returning to shared waypoints. Those changes are outside this comparison.

The candidate removes the direct reveals from hearing and incoming suppression and retires the separate CQB radar. It uses the same `bcombat_allow_reveal` key for **Confirm Visible Contacts**. Keeping the key enabled exercises different code on the two builds. The remaining danger confirmation requires a dated, precise sight observation, a hostile classification and other conditions while both knowledge flags are still false. It issues no gaze command. This sequence is relevant to the observations above. The controlled source and command comparisons on master give much better attribution than a change of build alone.

**Yes for the sudden start, even with its confirmation setting enabled.** All 81 candidate soldiers chose cover and used `doMove` for incoming fire. The first full knowledge sample came at 1.21–1.63 s, after all the move records at 0.17–0.77 s. Each had a sight timestamp and EAST classification before the two flags and scalar agreed. No live halt, quiet two-second pause or timeout. One dropped order. All 81 ended near the goal, 49 screened. This reproduces the main effect on a different runtime without the experimental behaviour command.

The following are ordinary decisions in matched VR rotations. The first pair uses all nine rotations. The others use the first six on both builds. The pause window now runs from the **move** through its first eight seconds or release. Shifting the start to the order captures one additional two-second pause on master. The last two columns require a screened sample within ten seconds **of the move**. The interruption test would only pause fire after a marked halt. None of the candidate soldiers triggered that intervention.

| Scene | Master pause | Candidate pause | Master screened | Candidate screened |
| --- | ---: | ---: | ---: | ---: |
| Sudden 15 m, reveal on | 78/81 | 0/81 | 6/81 | 77/81 |
| Full reveal at contact, same close stream without a break | 17/18 | 14/18 | 0/18 | 1/18 |
| Mutual recognition at 40 m, AI encounter with a barrier | 5/6 | 5/6 | 0/6 | 0/6 |
| Same AI encounter, 14 m clear | 0/6 | 0/6 | 3/6 | 3/6 |
| Same AI encounter, 7 m clear | 0/6 | 0/6 | 6/6 | 6/6 |

For direct comparison with the original ten-second **stimulus** window, the candidate reached 77/81, exactly as many as master with Enhanced Threat Reveal off. Only 49/81 met the sustained screening criterion, compared with 51/81 off. The separate build is a promising prevention measure, with residual problems for recognised opponents and [some subordinates](#does-the-result-hold-for-a-subordinate).

### Does the result hold for a subordinate?

The `suddenGroupOn` and `suddenGroupOff` comparisons use uninterrupted fire for eleven seconds. All actors started unaware. The partner, where present, stayed 8 m behind the start and could neither move, target nor fire. The stronger screening and temporary hearing control during setup are described under [exclusions](#what-was-excluded). Every one of the 243 subjects chose a native move for incoming fire before shooting. Each cell gives the number out of **27** with a two-second pause during the first eight seconds of their move, followed by the number screened near their chosen point within ten seconds of contact.

| Build and setting | Alone, paused / screened | Leader, paused / screened | Subordinate, paused / screened |
| --- | ---: | ---: | ---: |
| Master, enhanced reveal on | 26 / 0 | 25 / 2 | 23 / 4 |
| Master, off | 0 / 24 | 0 / 24 | 9 / 18 |
| Perception candidate, on | 0 / 25 | 0 / 25 | 9 / 15 |

With master on, the first **positive** scalar sample came before the move in 81/81. It read four for all 27 solo soldiers, about 2.83 for all 54 in pairs. Only eight leaders and ten subordinates reached four before travel. Looking for exactly four would miss many affected soldiers. With master off or the candidate on, the first positive sample came after the order in all 162. The two partners were sampled at different rates. This cannot establish who identified the source first.

**The residual stops were concentrated in one approach.** Among subordinates, master off and the candidate on each gave zero pauses in 15 eastbound moves and nine in 12 westbound moves. Each of the latter sets had five screened by ten seconds. In those same westbound rotations the leaders and solo actors had zero pauses in 48 moves combined. All 72 selected the same near distance, 7.39 m, and had a straight obstruction. No frame observer recorded a wall contact.

A clue found after inspection was the first path callback at or after dispatch. On that westbound approach all 48 solo or lead actors had seven points. Of 24 subordinates, 17 got three points and seven got six. **All 17** in the first subset paused, against one of the other seven. All 17 callbacks came before the first positive knowledge sample. A formation path can overlap the move. Several subordinates also had callbacks between contact and the new order. This observation cannot identify which request generated the path or prove a formation cause.

The close timing change helps more than one role, yet another source of delay remains. Even avoiding a pause left weaknesses at the destination. Of those 15 eastbound subordinates, only one with master off and three with the candidate on held screening for at least one second beginning by ten seconds. Both initial movement and the position after the owner gives up control need checking.

### Seeing an opponent during setup

The exploratory `attention`, `signal`, `reveal` and `answer` missions started with the other soldier visible but captive. Turning hostile and learning an enemy's location are separate events. In `revealOn` and `revealOff` the subject got **no** scripted reveal from the fixture. Yet the first sample already had positive knowledge in 16/54 and 12/54 respectively. This is why the stronger first-contact evidence here uses physical screens.

- In `attention` the fixed task reached screening by ten seconds 1/18 with scripted knowledge, 2/18 without it and 18/18 without it and with the helper bypassed. The autonomous equivalents were 9/18, 9/18 and 12/18. All six short open moves in each autonomous arm succeeded.
- In the blocked `signal` and `signalLive` cases the arms retaining boosts alone reached screening 0/6 in each. Retaining only gaze gave 6/6 and 5/6. Permitting new information while dropping redundant writes gave 2/6 and 0/6. Skipping knowledge writes during travel gave 3/6 and 0/6. These are small comparisons with variable starting knowledge.
- At 40 m on the blocked route, turning the setting off in `revealOff` gave 0/18 two-second quiet upright pauses on the move and 12/18 screened by ten seconds. With it on there were 16/18 pauses and 0/18 screened. Among the soldiers starting at zero that was 0/14 and 10/14 against 11/13 and 0/13. In the open 14 m layout neither group paused and the difference was just 10/18 against 9/18 screened. At 7 m all 36 reached screening.

Can the soldier still respond? In `answerOn` and `answerOff` the observer removed the walls after eight seconds. These results use ordinary movement. Each row combines six trials each at 40, 90 and 160 m. The response is the first recorded ordinary shot after wall removal, excluding throws. Response medians use only those who fired during the remaining six seconds. Subjects could fire earlier too. The full knowledge median uses 17 readings for the candidate at 7 m and 18 in every other row.

| Build and switch | Trip | Full knowledge, median s from contact | Quiet pauses on move | Fired after opening | Median response, s |
| --- | --- | ---: | ---: | ---: | ---: |
| Master on | 14 m blocked | 0.23 | 9/18 | 15/18 | 3.34 |
| Master off | 14 m blocked | 2.50 | 0/18 | 17/18 | 2.35 |
| Candidate on | 14 m blocked | 2.73 | 0/18 | 18/18 | 2.33 |
| Master on | 7 m open | 0.22 | 0/18 | 17/18 | 0.70 |
| Master off | 7 m open | 2.76 | 0/18 | 16/18 | 0.72 |
| Candidate on | 7 m open | 2.70 | 0/18 | 15/18 | 0.64 |

Later full knowledge was compatible with a timely response here. The 160 m blocked case alone had a slower median on the candidate, 3.63 s against 2.56 s on master with the switch on. Each had six responses. Removing the walls also changes the route and can interrupt movement. This is a check on responsiveness in one encounter, insufficient to establish equivalent perception or reaction across ranges.

### Does this need a scripted close burst?

**No. It does depend on the state at first contact.** The `fresh` panels start with two hostile AIs at 40 m on opposite sides of screens. Both have zero recorded knowledge of the other. When the screens disappear either both discover each other normally, or the stationary opponent alone learns the subject's identity and location immediately. The AI chooses when to fire. The subject has the same barrier and potential destinations either way. Each comparison uses the three ordinary lanes on each of six VR servers. Damage is disabled. The observation lasts 28 s.

All 108 subjects had an incoming-fire move by `doMove` with ten seconds of observation left. Times below are medians. Positive means that `knowsAbout` had a positive sample before the order. Pauses start counting at the order and end at release or eight seconds. Screening is at the original chosen point within **ten seconds of the order**. An actor can get there after losing the task. Each row is out of 18.

| Who knew first | Build and setting | Order (s) | Positive | Paused | Screened | Timed out | Still screened at end |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Natural discovery | Master on | 6.93 | 18 | 0 | 18 | 0 | 18 |
| Natural discovery | Master off | 6.79 | 18 | 1 | 18 | 0 | 18 |
| Natural discovery | Candidate on | 7.13 | 18 | 0 | 17 | 0 | 18 |
| Opponent first | Master on | 1.69 | 18 | 10 | 5 | 12 | 11 |
| Opponent first | Master off | 1.53 | 3 | 2 | 12 | 0 | 15 |
| Opponent first | Candidate on | 1.82 | 3 | 3 | 13 | 2 | 15 |

In natural discovery all 54 subjects had already registered a firing event before moving. With the opponent's advantage only seven did. Each of those three earlier-contact arms still had **17 of 18** subjects with an updated sight timestamp at or before the order. A sight timestamp, known classification and being ready to fight need separate checks. First contact changes a great deal about the encounter. A known opponent alone does not doom a native move.

The early settings comparison allowed the destination to change. Looking only at moves to a point 12.7–13 m from the start, we still find screening in 5/18 on master, 11/16 with the switch off and 13/17 on the candidate. This subset is descriptive. The [fixed-goal comparison](#knowledge-or-attention-at-the-same-destination) gives stronger causal evidence.

**On Altis** the opponent-first comparison produced 14 actual orders in 18 assignments with the setting on, 16 in 18 with it off. The rest never ordered travel. Of those moving, 11/14 on and 0/16 off paused upright on the live order, 3/14 and 13/16 reached a screened sample within ten seconds of that order, and 4/14 and 8/16 ended screened there. Only one in each group had fired before moving. These results are for the ordinary decisions in six rotations with an AI opponent. They show that the earlier-contact difference extends beyond the stationary stream in VR. Each soldier could still choose a different route.

### How robust is filtering by information source?

The `freshEarlyOrigin` and `freshEarlyRadar` comparisons repeat the opponent-first 40 m encounter. They vary the callers allowed to boost knowledge and leave the gaze statements intact. We ran six rotations with CQB Radar enabled and six without. Each row pools 12 scenes and uses the same order windows. Only the first eight arms of each comparison are included here.

| Permitted callers | Boost before move | Paused | Screened |
| --- | ---: | ---: | ---: |
| All | 12 | 8 | 4 |
| Hearing only | 12 | 8 | 2 |
| Incoming only | 12 | 5 | 2 |
| Danger only | 1 | 0 | 9 |
| All except incoming | 12 | 6 | 4 |
| All except hearing | 12 | 4 | 3 |
| All except danger | 12 | 7 | 3 |
| None | 0 | 1 | 6 |

The hearing-only and incoming-only arms each reached screening in 1/6 with radar on and 1/6 with it off. A separate `freshEarlySignal` comparison gave 0/6 screened for boosting only when the scalar would rise and 0/6 for skipping boosts during travel. With natural discovery in `freshSignal` those two arms each gave 6/6. This pattern narrows the case where filtering might make a difference.

The `freshEarlySense` comparison kept the opponent's advantage and used 25, 40 and 90 m starts. Normal writes gave 12/18 pauses and 4/18 screened. Skipping when the subject already had a sight timestamp within half a second gave 4/18 pauses and 8/18 screened. Skipping writes for one second after the first attempt gave 2/18 pauses and 12/18 screened. The sight rule still let through pre-move boosts at 90 m in 6/6. All three arms ended with 11 or 12 screened at 28 s. **The difference was mostly how soon they got there.** A delay can change useful information as well as movement. These controls cannot establish an appropriate delay in play.

### A brief change at native dispatch

The `light` panel compares three approaches to each fixed hit-labelled move. In one arm the individual briefly enters CARELESS through [`setCombatBehaviour`](https://wiki.arma3.io/commands/setCombatBehaviour.html) just before the original native travel call. The observer restores the previous behaviour on the next 100 ms sample after the first new `PathCalculated`, loss of the move or a one-second limit. This variant leaves AUTOCOMBAT enabled. It only starts with that feature enabled, in AWARE or COMBAT, outside engine ATTACK. It checks that the soldier is still CARELESS before writing the previous behaviour. A second arm saves and disables AUTOCOMBAT for the same interval. Neither changes the group.

| Fixed move, nine of each route per map | Shelter by 10 s, VR | Shelter by 10 s, Altis | Quiet upright pause ≥2 s | Final snap used | Still screened at end |
| --- | ---: | ---: | ---: | ---: | ---: |
| Stock | 0/27 | 3/27 | 31/54 | 2/54 | 3/54 |
| Brief individual change | 27/27 | 27/27 | 0/54 | 53/54 | 51/54 |
| Also disable AUTOCOMBAT | 27/27 | 27/27 | 0/54 | 49/54 | 48/54 |

All 54 stock soldiers eventually displaced 0.8 m, only 37 gained that much toward the goal, and 51 moves timed out. The stock successes were one of 18 open 14 m moves, two of 18 obstructed 14 m moves and none of 18 open 18 m moves.

**In all 31 affected stock trials, the longest upright pause began after the first 0.8 m of displacement.** At the start of the longest qualifying pause per soldier, 16 read `BUSY`, 13 `PLANNING` and two `REPLAN`. No sampled `DELAY` anywhere in those 54 stock lanes. A detector aimed at a delayed start or a particular engine label would miss this form of the problem.

The result was insensitive to modest changes in the measurement. Tightening the speed, displacement and heading limits to 0.3 m/s, 0.25 m and 10° left 30/54 stock soldiers with a two-second pause. Relaxing them to 0.8 m/s, 0.8 m and 45° gave 32/54. With the original limits but a three-second minimum, 29 still qualified. Requiring a live owner and MOVE throughout the two-second pause preserved all 31. The two changed rows remained at zero by each definition.

All 54 of the brief individual changes returned to COMBAT after a callback, median 0.10 s, range 0.07–0.84 s. Shelter times were a median 4.60 s, 6.46 s and 5.81 s for the three routes respectively. On the obstructed route all 18 passed outside 3.1 m at the centre plane of the extra wall. This checks one obvious collision failure. Almost every soldier made enough progress for the existing snap to finish the move. The three subjects who lost screening afterwards were all on the short open route. One of 54 had a sampled lowered weapon during the first eight seconds. Both results matter to how this would look in play.

The replay pairs the opening stock trace with VR `edge`, rotation 3, lane 3. Same site, direction, obstruction, hit label and nominal burst in separate missions. In the second run CARELESS lasted from 0.07 to 0.60 s. The final hop started at 4.04 s, the soldier was screened at 6.11 s and the owner recorded arrival at 6.44 s. The higher counter in the first run can itself be a **consequence** of staying near the original stimulus.

In `edge` the timing of the return made a difference. Across nine fresh VR rotations of the same three routes, restoring in the first callback itself worked **27/27** times. The median interval was about 0.03 s, range 0–0.70 s or 1–22 simulation frames. No sampled weapon lowering, all 27 still at the screened goal at the end. Restoring on the next observation after a callback also worked 27/27. Always restoring one frame after the order worked 16/27. A path had been reported by the time of that one-frame reset in only eight cases.

**The effect survived turning Direct Cover Hops off.** In `walk` the six VR rotations of these three routes gave 0/18 stock, 18/18 restored on the first callback and 18/18 restored on the next observation after it. Of those last two groups, 16/18 and 17/18 respectively were still at the screened goal at the end. The obstructed moves crossed at least 3.6 m from the centre of the panel. All travel was native.

The `modes` panel asked whether the same result followed any behaviour write. Each arm used nine fixed 14 m blocked moves in VR. Stock reached shelter 3/9 times, an extra write of the previous behaviour 2/9, STEALTH 3/9, AWARE 2/9 and SAFE 0/9. With AUTOCOMBAT still enabled the last two read COMBAT **immediately** in every case. Both versions of the short CARELESS interval succeeded 9/9 times, with no central crossings. With AUTOCOMBAT disabled the AWARE and SAFE versions each appeared to succeed 4/9 times. Three of the four AWARE successes and two of the four SAFE successes crossed the middle of the obstacle.

#### Does the override have to be present when the order is given?

In unloaded VR `boundary` and `boundaryBend`, the individual started in COMBAT with targeting off and AUTOCOMBAT on. Each of six fresh missions per layout had one actor per treatment. The table counts screening at the 14 m goal by ten seconds. There was no hop.

| Timing of the brief individual change | Clear route | Wall across route |
| --- | ---: | ---: |
| No change | 0/6 | 1/6 |
| Write original behaviour and restore it | 0/6 | 1/6 |
| Change and restore before the order | 0/6 | 0/6 |
| Restore immediately after the order, same frame | 0/6 | 1/6 |
| Restore next frame | 5/6 | 3/6 |
| Restore in the first path callback | 6/6 | 6/6 |
| Restore at the next observer tick | 6/6 | 6/6 |
| Restore on the next observation after the path | 6/6 | 6/6 |
| Start just **after** the order, restore on observation of the path | 6/6 | 6/6 |

In the last row the soldier read COMBAT at the order, then spent 0.10–0.20 s under the change. In the same-frame row the soldier read CARELESS at the order. The useful window extends into subsequent simulation work. This argues against attributing the effect solely to a setting sampled synchronously by `doMove`. It does not locate a native decision or certify the path. After the ten-second check all 108 accepted a scripted group SAFE followed by a strong STEALTH order with AUTOCOMBAT then disabled. This local result [did not predict multiplayer safety](#an-unsafe-window-during-multiplayer-handoff).

A separate `timing` control with the wall and AUTOCOMBAT disabled during the change gave 1/6 screened with AWARE to the first path observation and 6/6 with CARELESS. Restoring CARELESS to COMBAT immediately gave 2/6. In `ready` on the open route, removing the screen at eight seconds, enabling targeting and explicitly assigning the opponent gave a new shot from all 54 by the end, median delay 2.02 s from removal. This is an active engagement prompt, unlike [the autonomous return](#costs-and-limits-of-reaching-shelter).

### Close contact and the cost of a false success

In VR `close`, the same 15 m stream used for the interruption tests continued for eleven seconds with no pause. The soldier made the decision. All 81 chose cover due to incoming fire and issued `doMove`. The goal was either about 7.39 m or 14.79 m away, across a wall. Nobody had fired before the order.

| Individual behaviour | Upright halt ≥2 s | Chosen shelter by 10 s | Still there at end | Crossed near wall centre |
| --- | ---: | ---: | ---: | ---: |
| Stock | 21/27 | 0/27 | 0/27 | 0/27 |
| Restore next observation after path | 0/27 | 27/27 | 27/27 | 1/27 |
| Restore inside path callback | 0/27 | 27/27 | 27/27 | 1/27 |

Twenty of the 21 stock pauses began after a step. The two suspect arrivals were rotation 2 lane 7 and rotation 6 lane 8. Each crossed the wall plane within 8 cm of the original line on the way to the shorter point. The two subjects were in native travel and had no recorded snap. Excluding these leaves **26/27** in each experimental row even before any closer inspection of clearance.

We repeated all nine rotations in VR as `walls` with a [second observer](probes/cover_freeze/sweep.sqf) checking the exact object. It confirmed a through-wall ray both ways before contact. Each frame it checked the segment between consecutive positions at 1 m above the feet near the wall. At a crossing it also cast a longer ray at that crossing height and lateral offset. The body position can stay fixed for several frames before updating.

- All 27 stock soldiers timed out. Twenty-four had a sustained quiet upright halt. All 54 with changed behaviour appeared to arrive. **Five of those 54 intersected the intact wall**, four with restoration on the next observation and one with restoration in the callback. All five were on the shorter route. Each was back in COMBAT with MOVE, standing and without a hop. Three incidents came from the same mission.
- In rotation 2 lane 1 the torso segment moved 0.608 m, from 0.470 m on the near side of the centre plane to 0.128 m on the far side. That segment and the transverse ray both hit the wall. The owner recorded arrival in that frame. The soldier never went farther past the wall. Across all five, arrival was recorded within 0.067 s and the greatest distance beyond the plane was 0.13–0.58 m. There is evidence of intersection, insufficient evidence of completely passing through. The other **49/54** showed neither wall contact nor a central crossing and all used a final snap.
- In `wallModes` both short CARELESS variants again reached the blocked 14 m shelter 9/9 times each without wall contact. Two of the seven apparent AWARE successes with AUTOCOMBAT held off intersected the barrier and travelled fully beyond it. That also happened to the deliberately direct control in the first quiet unloaded replay.

On Altis the `walls` comparison ran another six rotations. Two of 18 ordinary decisions, all 18 restoring on the next observation and 14/18 restoring inside the callback held screening. In **four** of these apparent successes, two with each restoration method, the segment hit the wall and crossed where the independent ray found solid geometry. All four also crossed near the centre in the coarser samples. None was in a hop at crossing. None met the stricter `pierced` measure, which also requires continuing more than 0.75 m beyond the plane. A soldier can stop very close to the wall.

These checks concern the server's position samples. They cannot reconstruct every animation pose on a human client. Nor do they establish that CARELESS itself disables collision. Several modes can produce the problem, and a soldier who stays at the start never reaches the obstacle to be tested. Count an intersection as an unsafe arrival regardless of cause.

### The first path as an early clue

Across `light` the first reported path arrived a median 1.05 s after stock native dispatch and about 0.03 s after dispatch with the brief individual change. In all 54 of the latter cases the original behaviour was back before the first 0.8 m of displacement. The effect is consistent with changing the route the engine first selected. It does not require the soldier to run the route in CARELESS.

| Comparison | Last point of first path | Shelter by 10 s |
| --- | --- | ---: |
| Stock `light` | Within 2.2 m | 3/3 |
| Stock `light` | 9.51–46.52 m away | 0/51 |
| Brief change `light` | Within 1.42 m | 54/54 |
| Stock `detail gaps` | Within 2.2 m | 13/13 |
| Stock `detail gaps` | 9.62–27.61 m away | 0/68 |

This split was found **after** looking at the data. It predicts a missed deadline better here than it diagnoses a physical freeze. Only 31 of the 51 failures in the second row had the quiet upright pause. Legitimate partial paths happen. In the opening example a later callback reached the goal even while the soldier stayed stuck. A callback has no matching cover order ID. Four quiet hit-labelled `task` moves had close first endpoints and still timed out. In `machineBend`, rotation 3, arm 5 reached shelter at 8.81 s despite a first endpoint 14.58 m away. Avoid treating the first path as a verdict.

### Acting on the first path risks losing a new order

What if we act only when the first callback looks bad? The [trial](probes/cover_freeze/review.sqf) looked once in the first 2.5 s. It required the last path point to miss the real goal by over 4 m, more than 8 m left, less than 0.8 m travelled, speed below 0.5 m/s, a recent cue and no shots. It checked ownership, command, behaviour, permission, target point, speed limit and damage. The original task was still in charge. Compare leaving the order alone, repeating it once and making that same retry during the brief individual change.

| VR test | Intervention | Retried | Sustained screening by 10 s | Timed out |
| --- | --- | ---: | ---: | ---: |
| Fixed task, three layouts | Observe | 0/27 | 0/27 | 27/27 |
| | Same point | 25/27 | 3/27 | 24/27 |
| | Brief change and same point | 27/27 | 27/27 | 0/27 |
| Autonomous contact, 40 m, barrier | Observe | 0/27 | 2/27 | 25/27 |
| | Same point | 26/27 | 1/27 | 26/27 |
| | Brief change and same point | 25/27 | 20/27 | 1/27 |

The fixed `routeFirst` tasks used an open 14 m trip, a blocked 14 m trip and an open 18 m trip. All 27 with the combined retry used the final snap. In `routeLive`, counting from the order instead of the stimulus, 21/27 had a screened sample near their chosen point by ten seconds in that arm. Neither panel certifies obstacle clearance. Changing the plan early can matter even with an existing engine contact and the same cover destination.

On Altis in six rotations per panel, sustained results out of 18 in each arm were 3, 4 and 18 on the fixed layouts and 1, 4 and 12 on autonomous contact, in the same order as the table. Two soldiers in each autonomous arm never issued a move. Looking only at actual retries, **all 26 same-order retries timed out**. The four successes in each of those arms came from soldiers who did not retry. With the combined change 16/16 fixed and 11/14 autonomous retries reached sustained screening. Who qualifies for a retry depends on how the trip starts.

In `routeGuard`, the retry yielded in all six checks each for a scripted stop, disabled PATH, disabled AUTOCOMBAT, STEALTH, a 1 m/s cap and damage 0.55. It did nothing in all six quiet controls with good first paths. But **it retried in two of six cases with a new mission move**. Both went to the old point.

In `race`, a separate script asked for a point 16 m south of the start. It ran either in the path callback or immediately before the retry decision. Without the retry, the new plan appeared in all 18. With the checks above, it was lost in **3/9** on the callback and **9/9** immediately before the decision. In every loss the old destination won. The owner still saw MOVE and an acceptable destination. A current read of the plan can be stale.

The [group listener](probes/cover_freeze/orders.sqf) had already seen MOVE followed by NO CMD in all nine immediate cases, then another MOVE by review time in all nine callback cases. Refusing to retry unless the entire observed history was one MOVE preserved **18/18** replacements and still allowed 9/9 retries without replacement. Only six of those 18 actually came near the new target. This distinguishes respecting a new order from guaranteeing it will succeed. The group event does not identify its recipient here. These were local scripted orders on single-member groups. This gives no assurance about player input, Zeus, a moving group or ownership transfer. The [event delivery study](event_delivery.md) has related limits.

### Letting bCombat choose

The `events` panel exercises the solver. It places the same screen in every lane and lets the mod select the actual destination. All initial selections were 14.71–14.91 m from the start and within 0.98 m of the fixed reference. The hit arms call the existing handler once with magnitude 0.1, in addition to the live passes. The incoming arms rely on the passes alone. All 18 requests per row carried the intended trigger. The second and third columns use the same screening test, first around the fixed landmark and then around the chosen point. Times are medians for those who ever reached the fixed shelter in the observation window.

| Trigger and change | By 10 s | Chosen by 10 s | Screened at end | First shelter (s) |
| --- | ---: | ---: | ---: | ---: |
| Hit, stock | 0/18 | 0/18 | 0/18 | — |
| Hit, brief individual change | 18/18 | 18/18 | 18/18 | 4.52 |
| Hit, also disable AUTOCOMBAT | 18/18 | 18/18 | 18/18 | 4.61 |
| Hit, allow a checked straight hop up to 16 m | 18/18 | 18/18 | 18/18 | 5.61 |
| Hit, allow the existing shorter launch | 14/18 | 13/18 | 16/18 | 6.91 |
| Incoming, stock | 15/18 | 14/18 | 16/18 | 7.42 |
| Incoming, brief individual change at native handoff | 16/18 | 14/18 | 18/18 | 6.41 |
| Incoming, also disable AUTOCOMBAT | 18/18 | 16/18 | 18/18 | 6.42 |
| Incoming, longer checked straight hop | 18/18 | 18/18 | 18/18 | 5.66 |

Every stock hit took native travel and timed out. Every stock incoming move launched. All 36 longer straight checks succeeded and ran as whole hops. The difference between the two stock triggers also includes the hit reaction and timing. Giving the hit branch the same launch isolates the effect of launch permission more closely. A short launch can still leave a difficult handoff. In Altis `events` rotation 4, arm 5, the launch ended around 4.36 s, a 7 m native leg started and the soldier ended 23 m from the reference. A late native leg can still be live at the 14 s cutoff.

### Autonomous encounters

In `duel` both AIs learn about one another at 40 m. The opponent cannot change position. There is no scripted shot, hit, movement order or destination. Damage is disabled to let the travel play out. Each of the 81 encounters produced a near event and an incoming-fire cover request. The selected points were 1.20–1.26 m from the reference. Both shelter measures gave the same counts by ten seconds.

| Route | Stock | Brief individual change | Longer straight check |
| --- | ---: | ---: | ---: |
| 7 m open | 9/9 | 9/9 | 9/9 |
| 14 m open | 5/9 | 6/9 | 9/9 |
| 14 m with a barrier | 0/9 | 8/9 | 0/9 |

Every short move ran as a whole hop. The behaviour change never ran there. On the open 14 m route the first two groups launched, then switched to native travel. The longer check allowed a whole hop in all nine instead. On the obstructed route it correctly refused all nine. Eight of the nine stock soldiers there had a quiet upright pause of at least two seconds. Two eventually got behind the screen after ten seconds. With the brief change there were no such pauses. The one failed move ended 2.67 m from the reference with a dropped order. This is a different outcome from being stuck in the open.

Six Altis rotations gave sustained screening on the clear 7 m approach in 6/6 per assignment. On the open 14 m approach it was 4/6 ordinary, 4/6 with the brief change and 5/6 with the longer straight clearance check. At the barrier it was 2/6, 6/6 and 1/6. One soldier in each modified open 14 m arm and one each in the ordinary and extended blocked arms never ordered a move. These are first-goal results and cannot establish obstacle safety.

### Choosing a protected point the soldier can actually use

A different response to a difficult route is to **change the choice before giving an order**. An apparently well screened point can be behind the very object that prevents a short hop. The [outdoor evaluator](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/cover.sqf) can reward screening along the line to it. In this experiment the candidate had to pass ordinary permissions, offer full hard protection, and pass the existing straight hop check. The experiment supplied up to four extra points past the end of the wall. It left the hop limit and movement code alone.

In VR `wallRank` the exposed soldier came under sustained close fire. In `duelRank` both sides knew about each other at 40 m and the AI decided when to fire. Each had three assignments per arm on each of nine fresh servers. The direction mattered. Here are the five eastbound rotations, each with three lanes per assignment.

| Scoring change | Close, direct hop | Close, screened at goal by 10 s | Duel, direct hop | Duel, screened at goal by 10 s |
| --- | ---: | ---: | ---: | ---: |
| Ordinary | 0/15 | 0/15 | 0/15 | 2/15 |
| Favour a clear trip only **within** a wall | 0/15 | 1/15 | 0/15 | 2/15 |
| Retain that credit **between** objects | 15/15 | 15/15 | 15/15 | **0/15** |

In the first close lane with the full change, a 14.79 m proposal scored 51.45, including eight points for the protected approach and 4.44 points back for screening along the line. The accessible 7.23 m proposal on a nearer wall started at 47.77. It lost unless the experiment carried the eight-point accessibility credit through to the final comparison. That weight was a deliberate large change to test the mechanism.

**Why the zero in the last cell matters.** In the duel, every one of those 15 hops completed and logged arrival. At the first sample at or after that event, the soldiers were 0.28–0.30 m short along the approach and within 0.04 m laterally. None was screened. The actual landing was just outside the shadow of the wall. The close arm had a different line of sight and landing point, and all 15 were screened at that sample and at the end. Checking the exact proposed point, or counting an engine or mod arrival, would have missed the difference.

In the four westbound rotations of both panels, no extra proposal passed all the checks. All 12 soldiers per arm used native travel. Across those arms none reached the chosen point with screening by ten seconds. This asymmetry matters more than the pooled average. The next comparison tests the margin at landing.

### Allowing for where the soldier stops

The next experiment required protection at the proposed point and **0.50 m back along the approach**, at heights 0.60 and 1.35 m. Eastbound in VR, this kept 15/15 close successes and got 15/15 in the duel. All 30 had sustained screening and ended there. The corresponding straight ranking without a margin had 15/15 and 2/15 screened by ten seconds, although it logged arrival in all 30. The ordinary choice gave 0/15 and 0/15. The margin test rejected some attractive positions and let another clear trip win.

Westbound, the first four extra points all failed earlier. In the margin arms there were 48 close evaluations and 68 duel evaluations of these points, including repeats. **None** had hard protection. A more generous movement check on the same points could not have helped. None of the 72 westbound soldiers across the six assignments was screened at the goal by ten seconds.

The additional Altis runs reproduced the direction effect. In `wallRank` the full credit gave sustained screening to all nine eastbound soldiers and none of the nine westbound. The other two choices gave none in either direction. In `wallMargin` the credit with or without a margin gave 15/15 east and 0/12 west. The ordinary choice gave none. In `duelMargin` the eastbound margin arm gave **13/15 assigned**, all 13 who moved. Without the margin it was 2/15 assigned, two of 14 who moved. Both gave 0/12 west with no direct trip. There were no measured wall contacts or crossings in these three panels.

Trying four more points based on the object's **thickness** in `wallSpan` and `duelSpan` did little for the reverse direction. Across VR and Altis all 58 eastbound moves using the wider search took a direct hop to an added point and held screening. Of 47 westbound moves none did. One of those 47 held screening after a native move. Three of 108 assignments had no move.

### Can a different point keep the existing distance limit?

An alternative to a longer move is to try **four more positions in the shadow of the wall end**. Draw a line from the perceived contact to the far end. Sample beyond the end along that line and allow for stopping short on the soldier's approach. These are inputs to the existing outdoor protection and travel checks. The mission also gives a cleared candidate the same eight-point credit used above. In `wallRay` and `duelRay` every trip still has to fit the original 12 m. The 0.50 and 0.30 m arms differ only in the margin required. The distances were chosen after seeing VR results. The Altis sites give an additional check with the same wall model.

| Scene | Ordinary | Extra points, 0.50 m | Extra points, 0.30 m |
| --- | ---: | ---: | ---: |
| VR close | 0/27 | 15/27 | 15/27 |
| Altis close | 1/27 | 15/27 | 15/27 |
| VR duel | 0/27 | 15/27 | 27/27 |
| Altis duel | 3/27 | 15/27 | 24/27 |

These counts require **one second of continuous screening** near the chosen point starting by ten seconds. In the Altis duel three soldiers per arm never received a near event or ordered a move. All 51 who moved in the two 0.30 m duel arms used a direct hop to an additional point. None had a two-second upright pause. At the last observation 50 were still screened there. Across the 324 lanes, the frame observer recorded no wall contact or solid crossing and the coarser observer no central crossing.

For the close start, all 60 successes with extra points came from **eastbound** travel. The 48 westbound alternatives left clearance or protection unresolved. The looser margin is a useful proof of principle for some angles at 40 m. It is very sensitive to the obstacle, firing direction and where the animation stops.

### Turning within the normal limit

A further experiment keeps the larger **0.50 m margin** and the **12 m** limit. It tries four points just beyond the end and far face. At most two full hard points among those can call the existing corner planner per evaluated wall. If the planner finds a turn, check the margin along the final leg. The second version also withholds an existing approach bonus when the old candidate fails the straight trip on geometry and the last metre fails the box clearance check. These [experimental scoring rules](probes/cover_freeze/README.md#panel-key) only affect the disposable mission.

In `duelTurn` the ordinary choice gave sustained screening for 0/27 in VR and 5/27 on Altis. **Each** of the two versions gave 27/27 and 24/27. Three in each Altis assignment had no move. For every actual move the modified solver found a direct hop, straight eastbound and with a turn westbound. No approach bonuses were removed in the duel. The two versions effectively repeated the same test there. Of 102 modified moves, 101 ended with protection at the chosen point. The observers saw no solid wall crossing, touch or central crossing.

In `wallTurn`, with a 15 m stream against a recognised opponent, **the approach bonus mattered**. In one westbound VR lane, the regular 7.39 m point had a score of 55.61. That included eight points for the approach. The last metre of that line failed the ordinary 0.40 m box check. A new point 7.60 m away had 47.40, or 55.40 after a clear trip with a turn. Giving it the accessibility credit alone would still leave it behind. Removing the old credit from the obstructed approach put the new point first. The soldier reached it.

| Sustained screening at chosen point by 10 s | VR east | VR west | Altis east | Altis west |
| --- | ---: | ---: | ---: | ---: |
| Ordinary | 1/15 | 1/12 | 1/15 | 0/12 |
| Check extra points including a turn | 15/15 | 0/12 | 15/15 | 0/12 |
| Also withhold the bonus on an obstructed final metre | 15/15 | 7/12 | 15/15 | 11/12 |

In the last row all 48 successes used the 12 m planner with a turn and retained protection at the end. The other six went back to a distant choice and native travel. Quiet upright pauses fell from 45/54 to 6/54. Neither the frame observer nor the centre check flagged a crossing or touch in any arm. The extra corner checks alone took a median 4 ms per actor on VR and 3 ms on Altis, up to 9 ms, all within one frame. These are elapsed intervals from a diagnostic build. They exclude proposal generation, earlier checks and dispatch. This would be expensive on a busy frame.

There is an important qualification. The obstruction test covers the last metre **on the nominal straight approach**. A good native path may approach the point from somewhere else. This is evidence for testing a better estimate of approach quality. The box result should not permanently forbid selection.

### Letting the existing corner check look further

The `duelTrip` comparison changes no goal scores or candidates. When the regular plan refuses on distance, let the **existing** clearance and corner logic try again with a 16 or 18 m total allowance. The treatment name `bendHit` comes from an earlier panel. All moves here were real incoming-fire decisions with damage disabled.

| AI encounter at 40 m | Regular 12 m | 16 m | 18 m |
| --- | ---: | ---: | ---: |
| VR, screened at chosen point by 10 s | 0/27 | 27/27 | 27/27 |
| Altis, screened at chosen point by 10 s | 4/27 | 24/27 | 24/27 |

Three soldiers in each of the three Altis arms had no move. In the two regular arms 36 of 51 actual moves had a quiet upright pause of two seconds or more. Every extended trip that ran used two legs, had sustained protection and ended there. None had a quiet upright pause. No central crossing, wall touch or solid crossing was observed. This is a strong result for a single obstacle and the available leg shapes. There was no further benefit from 18 m in this layout.

The same change gave a different answer under the continuous close stream in `wallTrip`. On the eastbound VR example, bCombat chose a point 14.79 m away. The 16 m planner still reported an obstacle. With 18 m available it found a route logged as 17 m with a corner. All 30 eastbound moves on the two maps used such a plan at 18 m and held screening. At both 12 and 16 m just 1/30 did. On the westbound approach the solver chose a **closer obstructed point**, 7.39 m away in VR. A retry on a length refusal was never triggered. All 72 westbound moves used native travel, with zero screened at their chosen point by ten seconds. The frame observer and centre check recorded no wall incidents in this comparison.

### Checking one other finalist

The [alternative comparison](probes/cover_freeze/choice.sqf) leaves the candidate generator intact. It looks for an already scored full hard outdoor point on **another object** with a sampled approach and less than eight points to make up. When the winner has no checked route at 18 m because of geometry or length, try the next such point with the same planner. Check protection half a metre short along its final leg too. A success earns eight points. The ordinary comparison still decides, and movement still needs a new check at dispatch.

In a westbound VR example the 7.39 m proposal scored 55.61 but had an obstacle. The existing 14.85 m point scored 49.10 and passed. It won at 57.10. The actual move used a 17 m trip with a corner. Eastbound the 14.79 m proposal already had a trip, so the check added nothing to the second point. This separates the benefit of allowing a longer trip from the benefit of considering an alternative.

In the regular layout, with the same close stream and recognised opponent, the `wallChoice` comparison produced the following counts. Each cell requires one second of screening starting by ten seconds.

| Choice with the 6 m barrier | VR east | VR west | Altis east | Altis west |
| --- | ---: | ---: | ---: | ---: |
| Ordinary 12 m | 0/15 | 0/12 | 1/15 | 0/12 |
| 18 m on a length refusal | 15/15 | 0/12 | 15/15 | 0/12 |
| Also check one other finalist | 15/15 | 12/12 | 15/15 | 9/12 |

Across the two maps, all 21 actual changes of point succeeded. The three other westbound actors had no competing pair to test. The last row had 1/54 two-second pauses against 47/54 ordinary. The 51 checks took a median 5 ms and up to 12 ms, each within one frame. These times include checking the current winner. The actual move still needed a fresh check. They omit the ordinary cost of selection and travel.

### Changing the obstacle layout

We then tested layouts outside the original 6 m example. Each map had **36 combinations** of travel direction, distance to the barrier, sideways displacement and wall facing. Each arm saw the same set of combinations in twelve fresh missions. The two facing directions use the same wall model. The [course setup](probes/cover_freeze/README.md#panel-key) checks the location and solid geometry. Sites rotate. This is a much harder check of generality than repeating one good angle.

| Approach in `wallCourse` | VR sustained | Altis sustained | Pauses on both maps | Timeouts on both maps |
| --- | ---: | ---: | ---: | ---: |
| Ordinary | 3/36 | 6/36 | 40/72 | 63/72 |
| 18 m on a length refusal | 12/36 | 13/36 | 27/72 | 47/72 |
| Also check one other finalist | 14/36 | 15/36 | 32/72 | 40/72 |

The existing runner-up was promoted in **only eight of 72** assignments, all when the barrier was 8 m from the start. All eight held screening. In this wider comparison the net difference over extending the travel check alone was only four successes and the number of pauses increased by five. Other layouts also gave different outcomes without a promotion. No central or solid crossing or wall touch was observed in these 216 trials. The 50 checks of finalists took a median 4.5 ms and up to 14 ms.

A launch can still leave a bad second leg. The ordinary arm started with a direct hop in 24 lanes. Twenty of those were launches. Only 3/20 sustained screening and 17/20 timed out. All four complete initial hops held screening. With the alternative enabled there were 24 complete initial hops, all successful by that measure, and 3/12 successes after launches. This is a comparison of routes selected by the solver. The easier routes are also the ones more likely to pass clearance.

### Does the short turn still work on the new layouts?

Yes, particularly where the nearer wall is within reach. `turnCourse` repeated those 36 layouts per map. Each of 24 fresh missions put all three choices at each distance. The first three counts in this table are **sustained screening** at the chosen point starting by ten seconds, out of 24 per distance. Pauses here use the first eight seconds of the actual move.

| Choice | Barrier at 4.5 m | At 5.5 m | At 8 m | VR total | Altis total | Paused | Timed out |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 5 | 1 | 6 | 6/36 | 6/36 | 42/72 | 57/72 |
| Extra points and score for a checked route | 19 | 16 | 13 | 24/36 | 24/36 | 12/72 | 24/72 |
| Also remove the bonus for the obstructed approach | 24 | 24 | 17 | **32/36** | **33/36** | **6/72** | **5/72** |

**The third row beat ordinary choice on all 24 servers**, by one soldier on five servers, two on nine and three on ten. It improved 55 individual layout results and lost two. The 12 m budget was sufficient for 64 whole hops with turns. Their destinations were 5.55–10.03 m away in a straight line. All 64 held screening and were still protected at the end. The other eight selected points about 14.8–14.9 m away and used native travel. Only one held screening by the deadline. Another two ended protected. In the second row 12 of the apparent direct hops were launches. Eleven of the 12 timed out.

There was no observed wall contact or central crossing in any of the 216 moves. The extra corner checks alone took a median 4 ms per subject with both changes, up to 9 ms. None crossed a frame. The two trials using the same layouts have different ordinary results, 9/72 in `wallCourse` and 12/72 here. Compare the treatments within each trial. The strongest result still comes from flat approaches to one model of wall. None of these tests exercises a doorway, another moving soldier in the way, a player pressing against the wall or a crowd competing for the same point.

### What happens at a different angle?

In `concreteAngle` and `stoneAngle` the start, far screen and wall centre stayed fixed. We changed the near wall from the original concrete panel to a longer stone one, and changed the position of the known opponent 15 m away. Positive angles put the source on the destination side of the original line. Each mission had all three arms at all three angles. We mirrored travel and reversed the orientation of the wall over eight rotations per map.

The table counts sustained protection at the chosen point beginning within ten seconds. Each cell has 16 soldiers across VR and Altis. The last column is the number of those 16 in the full comparison who used a short hop with a turn.

| Model | Angle | Ordinary | Check extra points and turns | Also correct approach credit | Short turns |
| --- | ---: | ---: | ---: | ---: | ---: |
| Concrete | −20° | 1 | 8 | 8 | 8 |
| Concrete | 0° | 1 | 8 | 16 | 16 |
| Concrete | +20° | 1 | 1 | 2 | 0 |
| Stone | −20° | 1 | 2 | 2 | 0 |
| Stone | 0° | 0 | 3 | 16 | 16 |
| Stone | +20° | 1 | 16 | 16 | 16 |

Sustained screening rose from 5/96 through 38/96 to **60/96**. The full comparison gave 28/48 in VR and 32/48 on Altis. Upright two-second pauses on the actual move fell from 84/96 to 33/96 and timeouts from 90 to 34. All 56 turns in the last column ended protected. Neither the frame nor the centre observer found contact or a crossing in the 288 assignments.

**The failures are systematic.** In all 40 cases without a short turn in that arm, at least one additional fully protected point passed the movement check but would have left the soldier exposed **0.50 m short**. None passed both checks. The soldier then took native travel to a point 12.8–14.91 m away and just four held screening in time. The margin at the end of the actual trip can matter more than its length. These are the same conditions in which an apparent arrival [can leave the soldier exposed](#choosing-a-protected-point-the-soldier-can-actually-use).

#### Can a longer trip salvage those misses?

`concreteTiming` and `stoneTiming` repeated the angles with the full short-turn scoring throughout. Compare observing, an 18 m check after the first length refusal, and an 18 m check [after slow travel outside 8 m](#can-a-checked-hop-take-over-a-stalled-leg). In **each** of the three arms 56 of 96 took a short turn, all successfully, leaving 40 selected points for native travel.

The longer planner returned `obstacle` in **all 40** attempts at dispatch. In the later arm 38 of 40 qualified for a check and **all 38** got the same refusal. No extra leg started. Sustained protection was 59/96, 62/96 and 60/96 including the short turns. The small differences cannot be attributed to an executed longer route. None of the 288 had a wall flag. This is a negative result worth keeping. Even two individually effective changes can have little combined benefit if the second cannot help the particular soldiers the first one missed.

#### If stopping short matters, move the point deeper

In `concreteDepth` and `stoneDepth` we shifted the four corner proposals farther beyond the far face of the wall. We kept the eight submissions, cap of two corner checks per object, protection at both heights, half-metre stopping margin, corrected score and 12 m limit. The numbers count sustained screening out of 16 at each angle. Each entry lists −20°, 0° and +20° in order.

| Shift | Concrete | Stone | Sustained overall | Pauses after dispatch | Timeouts |
| --- | ---: | ---: | ---: | ---: | ---: |
| None | 10 / 16 / 1 | 1 / 16 / 16 | 60/96 | 35 | 34 |
| 0.50 m | 16 / 13 / 1 | 16 / 16 / 1 | 63/96 | 23 | 31 |
| 1 m | 16 / 12 / 2 | 16 / 0 / 1 | 47/96 | 42 | 49 |

The half-metre change gained a sustained result in 22 comparisons and lost one in 19. Compare matching angles in the same mission, bearing in mind that the physical sites rotate. Seven missions gained a success, four lost one and 21 were level. All 161 complete initial hops gave sustained protection and finished screened. No wall flags among the 288 assignments. The difference was **which** directions and models offered a usable trip. The extra depth repaired the bad angle on stone at the cost of the previously good opposite angle. Moving all the turn points deeper is a poor general rule.

### Can changing a single proposal keep both good angles?

The next experiment keeps **three of the four** points eligible for turns. Replace just the second. Instead of 1.20 m past the end and 0.40 m behind the far face, try 0.70 m past and 0.90 m behind it. It gets the same check and no extra credit. The first two proposals eligible for the corner planner can now sample different depths. The maximum number of checks stays the same. These distances come from inspecting the earlier landings and depth pilots.

The `concreteSpread` and `stoneSpread` panels ran ordinary selection, the previous short-turn comparison with both score changes, and the same comparison with the one replacement. Each mission includes all three at three angles. Rotations 1–8 use the original angles. Rotations 9–16 change the offsets to ±15° and keep a central control. The design was fixed before those new angles ran.

**Original angles.** The modified choice reached and held the first screen by ten seconds in 40/48 on VR and 42/48 on Altis. With the earlier points that was 28 and 32. Ordinary selection gave zero and two. Compared with the earlier points the single replacement gained 23 successes and lost one, with 22 missions better, nine level and one worse. Against ordinary selection it did better on all 32 servers.

There were 80 initial turns in the new arm, each to a goal 7.42–8.67 m away. All held protection and ended protected. **Every one of the 16 misses for the short route was on concrete at +20°.** Two of those soldiers got to shelter in time by native travel and 14 timed out. This is an example where one successful model of wall would give the wrong impression of the general solution. The measured corner checks alone took a median of 4 ms per actor when run, up to 11 ms in one frame. That expense and the cost of the other checks matter.

**New angles.** Separating out the repeated central control, there were 64 assignments per choice at ±15° across both maps, two models, two wall orientations and mirrored travel. The revised comparison gave sustained protection in **64/64**, against 45/64 with the earlier points and 3/64 ordinary. The extra 19 successes all came at −15°, seven on concrete and twelve on stone. All 64 travelled in one checked hop, 56 with a turn and eight straight. All 64 ended screened. In the repeated central control both modified arms held protection in 32/32 and the ordinary decision in none.

| Offsets and control | Choice | Sustained by 10 s | Quiet upright pauses on move | Timed out |
| --- | --- | ---: | ---: | ---: |
| −20°, 0°, +20° | Ordinary | 2/96 | 81 | 94 |
| Same | Short turn | 60/96 | 33 | 36 |
| Same | Replace one proposal | **82/96** | 13 | 14 |
| −15°, 0°, +15° | Ordinary | 3/96 | 81 | 89 |
| Same | Short turn | 77/96 | 17 | 19 |
| Same | Replace one proposal | **96/96** | 0 | 0 |

No wall contact or crossing was measured in the 576 assignments. These observations support **sampling different depths within a bounded search**. The precise offsets were selected in a narrow family of scenes. This was a new angle, with the same two walls in otherwise open terrain. A different obstacle can still leave every sampled path unsuitable. A single point near the feet also cannot rule out animation clipping elsewhere on the body.

### Combining route choice with the perception candidate

The `suddenGroupTurn` and `suddenGroupChoice` trials start from the same concealed, hostile setup as the [subordinate comparison](#does-the-result-hold-for-a-subordinate). Each arm has nine solo subjects, nine leaders and nine subordinates. The close stream continues for eleven seconds. The owner issued a move for incoming fire in all 324 cases. The counts below give two-second pauses during the move, sustained screening by ten seconds and final screening, each out of 27. Compare with the ordinary arm **in the same panel**.

| Panel and intervention | Master on, pause / sustained / final | Candidate on, pause / sustained / final |
| --- | ---: | ---: |
| Short turn, ordinary | 23 / 1 / 2 | 7 / 12 / 12 |
| Check short turns | 16 / 10 / 12 | 2 / 22 / 18 |
| Also withhold the obstructed approach bonus | 9 / 17 / 16 | **1 / 26 / 23** |
| Longer trip, ordinary | 24 / 0 / 3 | 4 / 17 / 17 |
| Extend to 18 m | 14 / 13 / 13 | 3 / 13 / 13 |
| Also check the other finalist | 9 / 14 / 14 | 2 / 17 / 14 |

On the perception candidate, subordinates went from six pauses, two sustained screens and two still there at the end to **zero pauses, nine sustained and six at the end** under the short turn with both scoring changes. Five of those nine took a direct hop. It is still possible to lose a good spot on release. With only nine missions per panel, an inactive partner and a single barrier, the ordinary arms also varied noticeably. No tracked wall touch or central or solid crossing occurred.

This points to a combination worth investigating. Leave the first-contact information changes in place. Prefer a short trip to a reliably screened landing, and check why the competing approach was rewarded. The 18 m alternative has a much weaker case on the shifted layouts and in these groups.

### Can a soldier already at rest be rescued?

The fixed-task `stalled` screen watched for a continuing native move more than 8 m from its goal, speed below 0.5 m/s and displacement within 0.4 m for one second, checked between 3.5 and 6.5 s. It required ordinary movement permission and excluded engine ATTACK. Conditional on reaching that point, the unmodified control reached shelter by ten seconds in 0/6, the same order alone in 0/7, a one-time crouch in 0/4, the brief behaviour change alone in 2/4 and **the brief change with one retry of the original point in 8/8**. All eight used the existing snap. All 29 waiting observations were `BUSY` or `REPLAN`.

This is a small selected subset. The two routes and opportunities to intervene were unevenly distributed. Including those who never qualified, the combined retry got 9/18 to shelter against 4/18 stock. Early intervention got 18/18 there. A late rescue misses diversions and some rapidly changing plans.

In the autonomous `rescue` panel at 40 m, we required 1.2 s of steady upright rest on the actual live order, with no shot or turn over 20° and a cue in the last two seconds. The check could act between 3.5 and 8 s from contact. Of 72 assigned to a late decision, 58 qualified, with 8.60–15.30 m left. A dry run of the ordinary whole-move planner passed **none** of the 58. It refused 13 for distance and 45 for an obstacle. Merely moving the 8 m threshold cannot be assumed to give the soldier a usable plan.

Including all assigned subjects, sustained screening by ten seconds was 1/18 untreated, 2/18 with the order repeated, 3/18 with a late brief change alone and 9/18 with both. Changing behaviour at dispatch gave 6/9. In the combined late arm 14/18 finished screened at their chosen point. These comparisons retain the behaviour and replacement hazards above.

### Can a checked hop take over a stalled leg?

**Yes, in a subset of moves outside the normal snap range.** The [experiment](probes/cover_freeze/snap.sqf) kept the same task, destination, behaviour and incoming fire. Instead of issuing another move it offered the existing snap logic one additional opportunity. It did not move the soldier by script or read the source position, exposure or measured halt. The planner could refuse and normal travel would continue.

The leg had to be an outdoor reactive `doMove` with more than 8 m and no more than 18 m left. Wait for the usual startup delay, a speed at most 0.5 m/s and at least one second since the task recorded a 0.4 m displacement. Check the current command and destination, owner, movement permission, no engine attack and time remaining. Compare observing, calling the ordinary 12 m planner and allowing it 18 m including any corner. No change to the ordinary snap inside 8 m. The Hold comparisons asked for **2.5 s** without that displacement. This can still include a turn. A trial could qualify before the player would notice a halt.

The observer separately looked for a quiet upright stop ending at the last sample **strictly before** the check. It required at least one second, continuing exposed MOVE, the cover task active, no hop or shot, at most 0.5 m/s, displacement within 0.4 m and heading within 20°, plus at least three distinct near or impact timestamps in the preceding 0.6 s. This is stricter than asking whether a halt happened earlier.

**A confirmed recovery under continuing pressure.** In VR `suddenHold`, five eastbound missions gave 15 assignments with the 18 m allowance. All chose the farther point, about 14.79 m away. All 15 stopped in the open, including 12 after a first step. Each had 2.20–2.50 s of quiet upright stillness immediately before the check. All 15 started a checked snap, gained 0.8 m toward the original point within 1.20–1.40 s under the same owner, and ended protected there. The bCombat counter **rose** between the last stationary sample and the progress sample in every case. From the last cue before the check to the next cue after the gain, no gap exceeded 0.134 s. Only three had sustained screening by ten seconds.

In the matching eastbound observation arm, 12 met the stricter halt definition. Six of those 12 made the same early gain without help. Across all 15 assignments none held protection by ten seconds and four ended protected. The four westbound missions selected the nearer 7.39 m point in **all 12** assignments per arm. The added gate never ran. In the 18 m arm 11/12 timed out. This is why arrival among the soldiers the intervention reached can be a very misleading headline.

There is also a timing cost. In the [cover task](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/task.sqf), the native travel deadline is checked before adopting the snap. Once a hop starts, the owner waits for it to finish. In the example above, **12/15** released over 0.15 s after the native deadline, ten over a second late, up to 1.63 s late. In rotation 1, arm 2, a native order at 0.20 s led to a pause with 13.78 m left. After 2.57 s without the task registering progress, the extra check at 4.90 s found a 16.20 m route with a turn. It started at 4.94 s and the owner recorded arrival and release at 11.11 s. Only 5.30 s remained on native travel at the check. The earlier screening deadline still applies to all the results here.

#### Repeating the recovery on Altis

Each row below has 54 assignments per arm, 27 per map across nine missions on each. The first three columns count **sustained** screening at the first goal by ten seconds from contact. The other columns describe the 18 m arm alone. A pause here means two quiet seconds standing exposed after dispatch while the task was active. The last column checks protection at the goal at the end of observation, even when the ten-second opportunity has passed.

| Encounter and wait | Observe | 12 m | 18 m | Checks at 18 m | Logged snaps | Pauses | Protected at end |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Fixed 14 m, 1 s | 6 | 3 | **49** | 48 | 45 | 3 | 50 |
| Fixed 14 m, 2.5 s | 0 | 7 | **32** | 40 | 38 | 11 | 44 |
| Surprise, 1 s | 0 | 2 | **27** | 29 | 27 | 26 | 27 |
| Surprise, 2.5 s | 1 | 3 | **10** | 30 | 28 | 51 | 30 |
| Autonomous, 40 m, 1 s | 2 | 4 | **40** | 40 | 36 | 4 | 40 |

Three soldiers in each autonomous arm never started travel. They remain in the denominator. With Enhanced Threat Reveal off, the two surprise controls added 324 assignments. Only one soldier in those controls had a two-second upright pause. The extra gate opened twice, once to observe and once to reject a route longer than 12 m. **No** additional snap ran in those controls.

The earlier check was mostly preventive. Across the five rows, 108 snaps started with the one-second wait and just 11 followed the strict pre-check halt. With the longer wait, **48 of 66** started after such a halt. All 48 made the 0.8 m gain within two seconds and finished protected. None had a gap over 0.14 s in the surrounding cues. Forty-seven had higher bCombat suppression when they made the gain. In the corresponding observation arms 48 met the same halt criteria. Thirteen made that gain, ten ended protected. These are selected opportunities within separate assignments. The full table includes the cases the extra check could never reach.

The 18 m planner passed the final gate 175 times in 187 attempts. One passed without a logged start and the soldier timed out. The check took a median of 60 ms elapsed, up to 206 ms across six frame intervals. This includes scheduled waiting. The 12 m version started just once in 189 attempts. No wall crossing or centre contact was measured in the 1,134 assignments including controls. The tested geometry is simple.

Release after a logged 18 m snap ran more than 0.15 s past the native deadline in 30/66 with the longer wait, up to 3.44 s past it. No such overrun occurred in the 108 starts with the shorter wait. A production design would need an explicit decision on time remaining before handing over. Simply waiting longer to be sure the soldier has stopped can leave them exposed for most of the useful window.

### Does the extra check fight a replacement order?

The `snapRace` test used nine VR rotations of the fixed 14 m trip. It challenged the added route check **only when it qualified**. The replacement was again a mission move 16 m south. In each row the first count gives replacement destinations actually observed in the plan. The second counts a logged snap toward the old point.

| Timing | Observe only | 18 m with owner and permission checks | Also require exactly one MOVE event |
| --- | ---: | ---: | ---: |
| Before planning | 7/7, 0 | 7/7, 0 | 8/8, 0 |
| After planning, before recheck | 6/6, 0 | 8/8, **7** | 7/7, 0 |

All 43 issued replacements appeared and the old task logged `order replaced`. Only seven got within 2.2 m of the new goal. In the seven contested cases with a snap, bCombat logged a new move toward the **old** destination in the very frame the script sent its replacement. The task abandoned that action 0.066–0.133 s later. None of the seven had a hop visible at 10 Hz. A moving record and actual movement can differ here too.

In the after-planning cases the [listener](probes/cover_freeze/orders.sqf) had seen MOVE followed by NO CMD at the check. Requiring the single event prevented all the contested starts in its arm. Without a replacement, it admitted a snap at all nine opportunities and all nine reached a screen by ten seconds. The checks without a listener got four opportunities and four arrivals. The other five never qualified. The numbers are small. This leaves the same uncertainties about real commands, group events and locality as [the earlier retry](#acting-on-the-first-path-risks-losing-a-new-order).

### Replaying the live console commands

The prior console session described an AWARE soldier in `DELAY` who responded to a new lateral destination. In `poke` and `pokeAware` the mission applied [one console action](probes/cover_freeze/poke.sqf) **after a real halt**, while the stream continued. The original order was a fixed 14 m hit-labelled task. The observer used the same upright, exposure, owner, heading, movement and recent-cue criteria as the interruption test. Direction reversed each rotation.

AWARE with AUTOCOMBAT held off produced **no qualifying halts in 81 moves**. There were 22 broader two-second stops and 60 timeouts. The observer correctly left these subjects alone. In the usual COMBAT condition 54 of 81 qualified, 35 in `BUSY`, 13 in `PLANNING` and six in `REPLAN`. Neither panel showed a sampled `DELAY`. This is a comparison with the original session, with no exact reproduction of that state.

| Action on the COMBAT halt | Cases | Released within 0.14 s | Turned within 2 s | Fired within 2 s | Gained 0.8 m in 2 s |
| --- | ---: | ---: | ---: | ---: | ---: |
| Observe | 7 | 0 | 0 | 0 | 0 |
| Reset engine suppression once | 6 | 0 | 1 | 0 | 0 |
| Clear forced speed | 6 | 0 | 0 | 0 | 0 |
| Enable both targeting features | 5 | 0 | 4 | 3 | 0 |
| Repeat the original point | 6 | 0 | 1 | 0 | 0 |
| Shift that goal by 1.2 m | 7 | 0 | 1 | 0 | 0 |
| New point 8 m east or west | 11 | 11 | 8 | 8 | 0 |
| New point near the end of the wall | 6 | 6 | 4 | 4 | 0 |

**Every large change of destination ended the cover task** with `order replaced` within 0.03–0.13 s. All 37 others kept their original owner until timeout. No marked soldier displaced even 0.8 m in any direction in the first two seconds. Later, five of eleven got near the new east or west destination, three with screening. Five of six got near the requested wall end, four with screening. None of the 54 reached the original screen by ten seconds. The [owner check](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/owner.sqf) accepts a planned point within 2 m. The [leg classifier](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/task.sqf) uses 2.5 m. A shift of 1.2 m fits both tolerances. A large change can return the soldier to the fight by ending the cover task. That is a different outcome from resuming travel to the original point. The small intervention counts are conditional on qualifying for the test.

### Costs and limits of reaching shelter

- **Subordinates can lose the benefit.** In `lightRoles`, six VR missions each tested a solo soldier, a leader with a stationary partner and a subordinate with a stationary leader. The partner's movement and targeting were disabled. The brief change ran on one open and one blocked route per role. All 36 reached shelter by ten seconds. At the end, 11/12 solo soldiers, 12/12 leaders and 7/12 subordinates were still there and screened. The five missing subordinates all ended exposed with `ATTACK` active, 2.66–3.08 m from the reference. No partner was observed in CARELESS. This measures one disabled partner and cannot rule out interference in a moving squad.
- **Return fire remains possible.** In `resume` the observer removed the screen after eight seconds and left targeting to the AI. All 54 subjects fired afterwards. From removal to the first sampled shot, the hit-labelled medians were 3.42 s stock, 0.62 s for the brief individual change, 0.63 s for the longer straight check and 2.72 s for allowing the short launch. The corresponding incoming-fire medians were 2.73 s stock, 0.93 s for the brief change and 0.52 s for the longer straight check. These times include remaining travel and changes of task. They cannot isolate the cost to aim, attention or perception.
- **Damage can turn a timeout into a speed problem.** In `injury`, setting damage to 0.1 or 0.4 before the hit callback gave 0/12 stock arrivals by ten seconds, 12/12 for the brief change and 12/12 for the longer check. At 0.55 the existing eligibility check refused the hop as wounded. All 18 timed out. In rotation 1, arm 7, the soldier with the brief change was limping toward the goal at about 1.05 m/s, 4.89 m from the reference at timeout and 4.46 m away after coming to rest. That case would be misdiagnosed by looking at the timeout alone.

#### What if an order or permission changes?

Three smaller VR rotations of `guards` checked the longer straight route. In all nine pre-existing controls the 1 m/s mission speed limit, injury or disabled ANIM prevented the hop. All six unrestricted controls reached the screen. After launch, a new injury sent all three back to native travel and all timed out. A new obstacle ahead caused all three to fall back with a blocked record. Two logged arrival after ten seconds. The third was still moving at the end of the observation.

A scripted stop or replacement during these hops led the owner to record `order replaced` in all six, roughly 0.46–0.73 s after the intervention at 2.6 s. All three stops ended in STOP. The three replacements ended in MOVE but came no closer than 10.07 m to their requested point 16 m south. The direction change and the old task's release are separate outcomes. This case lacks the full command history needed to tell how long the new plan remained active.

In `override` the brief behaviour change skipped all three actors already locked out of AUTOCOMBAT. When a mission disabled that feature and imposed STEALTH during the change, all three retained STEALTH and the lock. Stop, move and PATH lock challenges each ended the original travel in three out of three. An ordinary group SAFE request at three seconds still left all three soldiers in COMBAT at the end. The controls cannot say that the brief change caused this. They give no assurance of a clean handoff to a mission.

Other three-rotation controls bound the claim.

- In `roles`, across solo soldiers, leaders and subordinates, the longer straight trip and the behaviour change with AUTOCOMBAT temporarily disabled each gave 9/9 sustained against 0/9 ordinary. With the barrier the straight extension refused all nine. Two still got there. All nine with the behavioural change held screening. The three subordinates in that arm had no logged arrival before recording ended. Their partner never sampled in CARELESS.
- With the opponent at 20, 60 and 150 m in `range`, ordinary travel gave 0, 1 and 3 out of three screened by ten seconds. Both alternatives gave three at each distance. In `bearing` the brief change gave 9/9, ordinary travel 0/9 and the straight extension 3/9. That last check refused all six routes at the first two bearings. The end screen rotates with the source. Neither panel measures wall contact.
- In `length`, even the nominal 12 m trip passed the initial planner in just one of three. Two refused as too far. At 13 m all three ordinary attempts timed out and all three extended straight trips reached shelter. In `corners` the 16 m corner check gave 3/3 at 13 m around the obstacle while the longer straight check refused all three. These small controls motivate using the actual planner result, including its reason for refusing, in place of rounded distances.

### An unsafe window during multiplayer handoff

**Restoring the behaviour on the original owner was insufficient.** The [transfer experiment](probes/cover_freeze/README.md#transferring-a-task-to-a-headless-client) ran twelve times with a server and one real headless client (HC). There was no opponent. The server owned six solo soldiers at dispatch. Each received one hit-labelled 14 m task, moved to the HC, then returned to the server. The experimental observer dropped its own state on locality loss. The HC made no attempt to correct the behaviour.

| When the server requested transfer in `handoff` | Server behaviour at loss | HC gained CARELESS | Still CARELESS after return |
| --- | --- | ---: | ---: |
| Stock at dispatch | COMBAT | 0/12 | 0/12 |
| Immediately, before callback or polling restoration | CARELESS | 0/24 | 0/24 |
| 0.004–0.070 s **after** callback restoration | COMBAT | **10/12** | **10/12** |
| One-second control, immediate transfer | CARELESS | 0/6 | 0/6 |
| One-second control, transfer at about 0.4 s | CARELESS | 6/6 | 6/6 |
| Mission requested CARELESS, immediate transfer | CARELESS | 0/6 | 0/6 |
| Mission requested CARELESS, transfer at about 0.4 s | CARELESS | 6/6 | 6/6 |

In six further `settle` runs all 36 subjects had already returned to COMBAT on the server. At 0.008–0.071 s after restoration, 5/6 arrived on the HC in CARELESS. At 0.165–0.211 s it was 4/6. At 0.362–0.409 s and at each longer interval up to about 3 s it was 0/6. All nine discrepancies persisted through the HC's last observation and 1.5 s after the server regained ownership. The HC's last remote reading had still been CARELESS in all nine cases. All 24 last observed remotely in COMBAT were COMBAT on gain. The pattern fits delayed transfer of state. The experiment cannot establish a safe waiting time or justify delaying someone else's transfer.

The checks used the actor's owner on the server and actual local states on both machines. The server's group owner agreed with the actor's owner in just 50/108 observations before the return request. No subject retained a live bCombat cover move at the last HC observation. All 108 had targeting back on and no speed cap at the last server sample. A move label could persist independently. See also [event delivery across locality changes](event_delivery.md).

Four of the 18 missions logged ignored updates for an already local object. Excluding those missions leaves the same problem in 9/9 immediate transfers after restoration in `handoff` and 8/10 in the first two time bands of `settle`. The logs do not establish which updates carried behaviour.

This is a specific reason to keep the brief behaviour intervention experimental. Checking the soldier's present behaviour cannot tell whether a mission intended CARELESS. Even a successful local restoration can be followed by an unintended persistent change.

### Two proposals from the earlier investigation

**Would holding fire free the soldier?** In the unloaded `hold` comparison none of 54 reached the 14 m screen within ten seconds. Forty-one stopped physically for two seconds and none met the quiet upright measure. With targeting enabled, ordinary travel and repeated individual BLUE each gave six out of six soldiers firing, with 56 shots per arm in the first eight seconds. With BLUE set on the group or FIREWEAPON disabled none fired, but they still missed the travel deadline. The other five arms kept targeting disabled. These are diagnostic changes to test units. Fire permissions remain with the mission.

A single individual BLUE request appeared in **one** of 80 samples per soldier. With the request repeated, every sample immediately after the write read BLUE. Every reading just **before** another write in both repeated arms showed a different value. A readback immediately following a command can be misleading. This cannot establish that an individual fire mode remained active during engine decisions.

**Does changing the order produce and then clear DELAY?** In the unloaded [short-order reconstruction](probes/cover_freeze/induce.sqf), the goal was 10 m along the route and 2 m to the side. At 1.5 s a replacement asked for a point 4 m from the soldier in that direction. At 3.2 s **28 of 48** such soldiers were in DELAY, 18 in BUSY and two in WAIT. Assigning a new point is itself a substantial intervention. The six unchanged controls never showed DELAY in this interval.

| At the second decision | Screened at original goal by 10 s | Already in DELAY | Of those, screened |
| --- | ---: | ---: | ---: |
| Leave short destination | 0/6 | 2 | 0 |
| Repeat short destination | 0/6 | 3 | 0 |
| Retry original point | 0/6 | 3 | 0 |
| Ask for another point along the main axis | 0/6 | 4 | 0 |
| Brief AWARE and original point | 3/6 | 5 | 2 |
| Brief CARELESS and original point | 6/6 | 5 | 5 |
| Hold CARELESS on individual and retry | 6/6 | 4 | 4 |
| Hold CARELESS on both group and individual and retry | 6/6 | 2 | 2 |

Both brief arms disabled AUTOCOMBAT through the first new path observation or a one-second limit. All six unchanged controls also missed the deadline. The two short-destination arms were the only ones to show DELAY in later samples. In particular, reissuing the original point cleared the label in all three affected trials without getting any of them to shelter. The matched retry supports an effect of the temporary behavioural change in this setup, even accounting for the earlier comparison's [different destinations](#prior-evidence-and-current-code). The induced state cannot be assumed to have the same cause as a spontaneous DELAY in play.

### Why some tempting alternatives failed

- **A different plan can be much worse.** In unloaded VR `terrain`, arm 3 had a revealed, silent opponent and a blocker. In rotation 1 the AWARE soldier got a reported route about 274 m long with a point 131.5 m from the goal. At 12 s the soldier was already 43 m sideways, and finished 53.75 m from the intended cover. No near events and a zero engine meter. The mirrored repeat reached shelter. The fixture sums the segments including the link from the actor to the first reported point. The physical displacement independently confirms the diversion.
- **A destination request can be ineffective.** In both unloaded `orders` rotations, after attempting `DoNotPlan` or `DoNotPlanFormation` about 0.3 s into a live move, all samples from 0.4 to 7.9 s still showed `LEADER PLANNED`. None of the four reached shelter. The [command reference](https://wiki.arma3.io/commands/setDestination.html) associates those values with a stopped actor or simple formation planning. This tests the attempted override, without demonstrating that Arma actually entered a special planning mode. The `moveTo` and explicit planned destinations also failed to get either subject to shelter.
- **An apparently effective shortcut can clip.** In the two `sequenceBend` rotations, direct destination alone or in the same frame as `doMove` got 0/4 to shelter. Delaying the direct request by one tick to 3 s got 10/12 there by the end. **All ten** crossed the plane within 1.5 m of the middle of the solid panel, well inside its measured width. Even the 3 s delay produced a central crossing. Reject this as a way to navigate around geometry.
- **Contact is unnecessary for some wall crossings.** With a silent captive source on the same 14 m obstructed route in `wallQuiet`, all 54 reached shelter in time. The frame observer recorded no crossing for 18 ordinary, 18 AWARE or 12 CARELESS moves. With a direct destination requested about one second after the initial order, four of six moved through a solid portion and continued at least 0.75 m beyond it. This gives the observer both clear and unsafe controls.
- **Stopping and starting controls is timing-sensitive.** The `recover` interventions only ran for four of 16 assigned subjects still within 0.8 m of the start after 2.5 s. None reached the shelter. A test using only that condition misses a mid-leg freeze. Keeping targeting allows return fire, as the earlier live debugging suggested, but it competes with movement.

### Damage and time to react

The `freshEarlyRisk` comparison removes damage protection from the screened first encounter. Only the stationary opponent had full knowledge at the start. Both sides used normal AI, with nine rotations at each of 25, 40 and 90 m. At contact the helper was allowed all commands, only gaze, or gaze plus knowledge writes from one second after the first attempt. The observation lasted 28 s. Damage and death can prevent a cover decision entirely.

| Helper | Cover moves | On actual hit | Alive at 10 s | Screened at chosen goal by 10 s before either death | Alive at 28 s |
| --- | ---: | ---: | ---: | ---: | ---: |
| All | 26/27 | 8 | 3/27 | 0/27 | 0/27 |
| Gaze only | 24/27 | 0 | 5/27 | 0/27 | 0/27 |
| Defer knowledge for 1 s | 19/27 | 0 | 5/27 | 0/27 | 1/27 |

All 81 subjects registered a physical hit. All 54 at 25 or 40 m were dead by ten seconds. All 81 opponents survived. Only one subject fired, in the delayed arm at 90 m. That soldier's cover move began at 5.57 s, the first actual hit was at 9.10 s and the first screened sample at the selected point came at 13.51 s. The other 80 died before such a sample. Pauses after death have no diagnostic value. The imbalance in hit-triggered moves and the short observation before death limit comparisons. This harsh start offers **no convincing evidence of a survival benefit** from suppressing the knowledge writes. The scene with damage disabled asks whether travel can succeed given time to act.

At 40 m in `duelDamage` the AI opponents already knew one another. Across three rotations and the same three layouts as the [autonomous comparison](#autonomous-encounters), all 27 exposed soldiers started a cover move for incoming fire at a median 0.20 s. Eighteen began with hops, nine of them launches. All 27 died in 0.27–3.47 s, median 1.20 s, without reaching screened proximity before death. The opponents all survived. This scene gives very little time to affect an outcome by waiting to recognise a stall.

### Does this explain ordinary fights?

The first rotation used the existing advance, attack and lull damage scenarios, each with two concurrent trials. These were stock movement decisions with observers. The longer clearance check was a dry run. The observer counted actual hit callbacks before the mod applied eligibility tests. It watched each native leg at about 5 Hz while the owner was moving. At this cadence it can miss a brief interruption. Exposure here means visible to at least one living opponent in that trial.

| Damage scenario | Hit callbacks | Cover requests | Requested on hit | Native legs observed | Exposed upright pauses ≥2 s |
| --- | ---: | ---: | ---: | ---: | ---: |
| Advance, 90 s | 9 | 8 | 0 | 8 | 0 |
| Attack, 90 s | 7 | 4 | 0 | 1 | 0 |
| Lull, 120 s | 34 | 15 | 0 | 11 | 0 |

Of the 50 callbacks, 22 were on west. One casualty can produce several callbacks. A callback need not be eligible for a new task, and some units are outside the active side. The 27 cover requests comprised 26 for incoming fire and one for a halt. Two moves timed out, yet the longest observed quiet upright pause was 1.60 s. Of the 20 native legs, ten used `moveTo` and ten `doMove`. Only three of the latter started outside 8 m. Just one of four longer straight checks passed. These trials show how rarely a proposed fix may even have an opportunity. They cannot estimate the frequency of the player's symptom or establish a benefit to survival, firing or advance.

#### Repeating the squad scenarios

A second unmodified rotation added 24 sampled native legs. One had a qualifying pause, 2.20 s during a `moveTo` in the lull scenario. Across both rotations there were 105 hit callbacks, 59 cover requests, one on hit, and five timeouts. I also ran six [paired missions per scenario](probes/cover_freeze/README.md#damage-benchmarks). On one site the west soldiers kept all commands in the reveal helper. On the other they kept gaze and skipped only its knowledge writes. The assignment alternated each mission. Native senses, hearing reactions, the separate CQB routine and the east side were unchanged.

These scenarios **start with a scripted reveal**. In advance and lull, each leader gets the other leader at 1.5. In attack, each soldier gets the opposing leader at 2. Only west runs bCombat in lull. These are different encounters from the concealed first contact. They give a check on how widely the result might apply. They also give the remaining squad members and opponents opportunities to encounter one another.

| Scenario and west helper | Two-second pauses / observed native legs | Cover timeouts | West survivors / starters | Median shots per soldier | Median advance (m) | Median exposure |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Advance, all | 0/19 | 4 | 23/36 | 16.25 | 52.8 | 25.5% |
| Advance, gaze | 0/20 | 1 | 31/36 | 17.3 | 57.2 | 26% |
| Attack, all | 1/13 | 1 | 33/36 | 19.35 | 21.35 | 25.5% |
| Attack, gaze | 5/19 | 6 | 31/36 | 17.0 | 21.65 | 37% |
| Lull, all | 7/37 | 4 | 16/24 | 29.15 | — | 42.5% |
| Lull, gaze | 10/41 | 4 | 15/24 | 28.75 | — | 44% |

Medians are over six west teams per row. Exposure is sampled among living soldiers. Advance measures progress toward the waypoint or opposing team, as applicable. The distribution within pairs matters. The gaze site had more surviving soldiers in eight pairs, fewer in nine and the same number in one. It advanced farther in **four of twelve** pairs with an objective and had a larger fraction exposed in **twelve of eighteen**. The median within-pair exposure difference was +5 percentage points. These small comparisons give no consistent case for removing the helper's writes across the board. A side with more casualties can also lose opportunities to move, fire or be scored as exposed.

The helper permitted 1,584 west knowledge writes on the ordinary sites. Only 37 saw zero knowledge beforehand, all outside active travel. On the other sites it skipped 1,757. Of those, 218 saw zero, 192 outside travel. Those 218 involved 94 distinct listener and subject pairs counted within each trial. Suppressing the write can itself increase the number of subsequent zero readings. This comparison neither removes the benchmark's own reveal nor measures the separate perception build.

#### Which legs actually paused?

All 194 recorded native legs in the 24 missions were on west. The observer followed 193. A `doMove` after a launch was replaced within 0.14 s before its first sample. The other legs include two one-sample `moveTo` calls following short hops that went straight to holding. A leg here is a call to the [cover travel function](https://github.com/cedliang/bCombat/blob/5354485a49bb023f5f463afc5d61984abb235bfb/addons/main/lib/task.sqf). A bounded internal reissue of `moveTo` can happen inside that leg. Only the first such reissue has its own log line.

A two-second pause required an active cover move more than 2.2 m from its goal, exposure, standing, no shot or active hop, speed at most 0.5 m/s, and displacement and turn within 0.4 m and 20° of the first sample. **24 legs qualified**, on 21 soldiers across nine missions. Every one had the trigger `incoming fire`. The first-path observer only records the age of the last mod cue at that callback. It cannot establish continuous fire through these pauses.

- **Three of 122 sampled `doMove` legs** paused, all with `MOVE` and between 2.50 and 6.15 m left at the start of the pause. All three had a hop refused for an obstacle. Each later gained 0.8 m and reached a hold. No leg showed two seconds like this continuously in `MOVE` with more than 8 m remaining.
- **21 of 71 `moveTo` legs** paused. In the longest qualifying interval per leg, 20 showed `ATTACK` throughout and one an empty command. Ten began the pause already more than 2 m farther from the goal than at dispatch. The first logged reissue came before that pause in twelve cases, during it in six and after it in one. Fourteen made a further gain of at least 0.8 m before sampling of the leg ended. Eight went on to hold and eight timed out. Two died, one order was replaced and two had no terminal cover entry observed. A stationary sample during an engine attack is a poor reason to restart travel.
- The longest was **9.22 s** in `lullWrite`, rotation 6, trial 0, soldier `2:106`, leg 4. The soldier was wounded, the hop was refused and the helper had just skipped an attempted boost with knowledge already at four. The 11.46 m `moveTo` at 58.03 s was given again at 60.11 s. The longest quiet interval ran from 59.51 to 68.72 s with `ATTACK` and a change between BUSY and OK. No helper attempt was recorded inside it. The task eventually logged a replacement. This is a reason to investigate [the attack handoff](movement_semantics.md#detour-with-and-without-an-attack) separately.

The [early path check](#the-first-path-as-an-early-clue) had few opportunities. In 42 trials with a listener, 166 of 170 reactive legs produced a first callback. In 100 the leg used `doMove`, the same cover goal was live, the command was `MOVE` and the callback had an endpoint within the first 2.5 s. Three endpoints were more than 4 m from the goal. Only one also had less than 0.8 m displacement, speed below 0.5 m/s, over 8 m remaining and a mod cue within two seconds. It timed out, with a longest upright pause of only 0.60 s.

In the 40 trials with the extra corner check, 29 initial evaluations refused for length could try a reactive route within 18 m. Fifteen passed straight and one with a turn. These were dry runs within 258 recorded planning calls. They cost script time and did not establish how a longer trip would play out. The difference from the purpose-built wall scenes is considerable.

## Implications

### Which change is worth trying first?

| Situation on the trace | Most useful lead | What would change that recommendation |
| --- | --- | --- |
| First contact, immediate full knowledge before the cover order | Test the [perception candidate](#does-the-separate-perception-build-already-help) in the original scene. Keep suppression, sound reactions and the movement owner intact. | A pause before any boost, a soldier already engaged or a move with no trigger would point elsewhere. Check whether awareness of a new contact still feels prompt. |
| Known threat, protected points in reach | Compare the [short path round the wall](#turning-within-the-normal-limit) alongside ordinary candidates. [Vary depth](#can-changing-a-single-proposal-keep-both-good-angles) within the same limit. Reward clearance and protection where the soldier is likely to stop. Inspect the final approach before rewarding it. | Other obstacles, entrances, cliffs or crowds could invalidate the short path. A major cost in the cover search or worse formation return would outweigh a faster arrival. |
| A live reactive leg has really stalled beyond 8 m | Consider [one more checked route to the same point](#can-a-checked-hop-take-over-a-stalled-leg) within the same task. An earlier opportunity can prevent a long stop. | Insufficient travel time, an unclear order history, a takeover, injury, a failed check or lost locality must prevent the change. Validate the order transition with actual player and Zeus commands. |
| `moveTo` under `ATTACK`, especially after moving away | Keep this separate from the extra snap. First compare the time spent drifting and then waiting with the [actual shift in the plan](movement_semantics.md#detour-with-and-without-an-attack). Test a different cover choice before dispatch in those circumstances. | An apparently wrong direction can be a real detour. Some soldiers gained ground again within the same leg. Test obstacles and the return to the original engagement. |
| No safe trip, still exposed | Look at what the travel owner can safely give back. In this scene easing the travel posture changed the silhouette. Returning targeting or releasing early could let the soldier respond. | This can also interrupt a delayed but viable trip, change the engagement or conflict with an order. Track subsequent gains and exposure before treating an earlier response as a success. |
| Moving steadily into a building or limping | Follow the [actual approach and deadline](#a-different-case-from-the-original-play-session). | A long path and a stationary native planner require different evidence. The outdoor workarounds have no demonstrated benefit inside buildings. |

For gameplay work, the strongest first comparison is the original mission on master and the perception candidate, with no other change. Watch onset, duration standing silent and exposed, the landing, first response, return to the order and behaviour of a subordinate. Then compare the cover choices on the same perception build. Keep continuing the current action in the [same decision](../decision_roadmap.md#1-decision-model). The diagnostic weights, distances and timings were chosen to separate mechanisms. Treat them as experimental settings.

**Leave the behaviour override, extra orders and direct navigation overrides out of a fix.** The most dramatic success in a straight lane can cross a wall or leave the soldier in a different behaviour on another owner. Retrying a move can erase a mission order. Lowering a counter or giving the soldier a different pose also leaves a movement failure in the strongest matched test.

There has been no new human playtest. The short-turn and recovery controls ran in isolated missions. There is no validation of their animation quality in play, player command handling, performance under load, SP scheduling, hosted MP, JIP, mixed mods or a real moving squad. The handoff work measures one failure of the behaviour override. It cannot certify the other alternatives. No gameplay settings, command issuers or defaults changed in this study.

## Confirmation on the playtested build

**The early knowledge boost explains a specific first-contact stall.** [The perception change](https://github.com/cedliang/bCombat/commit/c3fa3ea) removed independent opportunities to grant full knowledge on hearing and incoming fire. Restoring just **one** strength-four write at either former call site on `7ac4152` reproduced the exposed halt in **27/27** cases for hearing and **27/27** for incoming fire. Unchanged controls in the same nine VR missions had **0/27**. All 54 restored cases entered travel with knowledge 4 and all 27 controls with 0. This left attention commands and the proximity scan out. The soldier still selected the destination. See also the earlier [fixed-goal comparison](#knowledge-or-attention-at-the-same-destination).

The [follow-up](probes/cover_freeze/confirmation/README.md) used 70 fresh dedicated missions and 630 subjects across all panels, separate from the original study. Both builds reported 1.25 and ran with `bcombat_allow_reveal` enabled. That meant Enhanced Threat Reveal on `5354485` and Confirm Visible Contacts on `7ac4152`. The main comparison below used nine missions of nine soldiers per map and build, from no prior recognition. Lanes within each mission share a clock.

| Sudden contact | Exposed halt ≥1 s | Screened by 10 s | Screened at end | Travel timeout |
| --- | ---: | ---: | ---: | ---: |
| VR · `5354485` | 80/81 | 3/81 | 11/81 | 72/81 |
| VR · `7ac4152` | 0/81 | 77/81 | 44/81 | 0/81 |
| Altis · `5354485` | 80/81 | 5/81 | 14/81 | 68/81 |
| Altis · `7ac4152` | 2/81 | 48/81 | 31/81 | 3/81 |

The live detector looked for an exposed, upright pause with little travel or turn, no shot, recent incoming events and an active MOVE owned by the cover task in the first seven seconds. Some lanes interrupted the stimulus after detection, which can affect later arrival. Screening required a sample within 2.2 m of the chosen point by ten seconds or at the final sample around 14 seconds. Neither measure establishes continuous protection.

On VR, median time to full knowledge moved from 0.10 to 1.62 s while the order moved from 0.30 to 0.33 s. In separate instrumented sudden contacts on both maps the remaining helper made **116 checks and zero writes**. All 72 soldiers entered travel at zero knowledge. A precise, still-visible personal sighting can still earn confirmation during engine registration. Preserve this distinction when ranking responses. There is no evidence here for retuning suppression or delaying every sighting.

**A separate group panel** kept the stimulus running and measured a two-second upright pause during the move. It found 9/27 subordinates, 0/27 leaders and 0/27 solos. In all nine pauses the order preceded the first positive knowledge sample. Trace formation and actual progress independently. For already recognised contacts, test [reachable destinations](#does-the-short-turn-still-work-on-the-new-layouts) and protection where the soldier actually stops. These trials establish neither prevalence in missions nor a survival benefit.

## What was excluded

The unit of repetition is a fresh mission. Adjacent lanes share a clock. A soldier's poor outcome, refusal, death or timeout is a result. A broken or uncalibrated observer is a reason to rerun a whole mission.

- Two `answer` pilots lacked the separate response history. Three `fresh` pilots ended at 14 s, too early to follow many delayed orders. The retained versions use the response history and 28 s respectively. One `pressure` pilot reported nine shots at the cutoff and ten shot events in its dump for the first soldier. Its replacement used a consistent cutoff.
- A formation test addon failed during setup with `Wrong init state`. After fixing the state inheritance the test compared the resolved configuration with the intended one. No inference about soldiers comes from that failed mission.
- An initial unloaded `isolate` run helped identify the missing near events for a captive source. It gave exactly the same pattern of shelter outcomes as the six measured runs. An initial server–HC run exposed disagreement about unit and group ownership. The reader follows actual locality. That pilot did **not** retain CARELESS after local restoration. Including it as an extra observation would give 10/13 instead of 10/12. These setup trials are outside the reported repetitions.

There was a separate issue with the paired groups. Two pilots and nine of the first 27 grouped missions had nonzero knowledge between at least one pair at the end of setup. This could occur on either side, despite a blocked torso ray. We set aside the two pilots and **the entire 27-mission series**. The replacement added an elevated third screen, disabled hearing during setup for everyone in those lanes, checked the eye line to both soldiers and re-enabled hearing at contact, before taking down the screens. Both conditions and both builds use the same replacement setup. We cannot attribute the premature knowledge to a particular sense.

In all four early `duelTrip` runs the scheduled observer missed its timing bound near the start. Its largest scheduling gaps were 0.202–0.233 s. The separate frame observer was still running, with all 24 extended checks recording a two-leg plan and the actors finishing screened in those rejected runs. The final panel runs the ordinary sampling code in a frame handler after contact. The same clock and stimulus checks apply. This panel needs no further scripted intervention. The gap illustrates a cost worth measuring before considering longer route searches. It does not identify a particular slow command.

The same risk emerged during the more expensive comparisons, sometimes repeatedly on the same rotation. Across `wallChoice`, `suddenGroupChoice`, `wallCourse`, `wallTurn` and `suddenGroupTurn`, there were 19 clock failures. To avoid selecting for a fast script, **all 89 otherwise usable missions in those series were also set aside**. We repeated all 96 planned missions from scratch with the stream and the measurements in the frame handler after tick zero. All passed the unchanged timing checks, with maximum reported frame intervals under 0.08 s. `duelTurn` used that clock from the outset. Moving an observation into a frame handler can itself affect scheduling.

The earlier scheduled observations give a check on the direction of the results. Across maps in `wallChoice` the alternative had 48/51 sustained against 3/51 ordinary. In `wallCourse` it gave 24/63 against 12/63. In `wallTurn` the short turn with both score changes gave 44/51 against 1/51. On the candidate in `suddenGroupTurn` it gave 24/24 against 11/24. The missing rotations and timings prevent pooling with the final series. The differences in success rates also argue against treating a particular percentage as portable.

In the first recovery series, 64 missions ran with scheduled samples. Three missed a timing requirement. In a fourth, a `duelSnap` actor was already moving at 2.69 m/s by the time the script recorded the result of a speed check at 0.5 m/s. That attempt found an obstacle and did not start a snap. A scheduled script can yield between the check and the record. We moved the measurements and stimulus onto the frame clock. The task now takes its initial checks and their record together, lets the route planner yield as usual and rechecks permission, speed and displacement together before selecting the plan. The original task and animation still have to run it.

The other 60 scheduled missions are retained separately, including the short pilots for the longer wait and the order replacements. For the one-second check and the larger limit we measured 45/51 sustained against 6/51 for observation on a fixed move, 30/54 against 3/54 for surprise and 35/48 against 3/48 for the autonomous encounter. These are **excluded** observations, useful only for checking sensitivity to the new clock and admission checks.

An additional 13 missions failed timing checks and were repeated at the same rotation. Five were in `suddenOn`, two each in `corners` and `wallTrip`, and one each in `wallSpan`, `wallEnds`, `suddenSignal` and `suddenOrigin`. Although the timing is unreliable, the four discarded `suddenOn` runs on master have marks and apparent two-second pauses in all 36 lanes, with none screened at the chosen point by ten seconds. In the discarded candidate run there are no such marks or pauses and eight of nine appear screened by then. Discarding these attempts does not create the observed direction of the main contrast.

The final Altis repeats added four timing exclusions. The largest interval or lateness was 0.201 s in `suddenOn` rotation 8, 0.205 s in `wallMargin` rotation 4 and 0.206 and 0.234 s in `wallRank` rotations 2 and 6. All four missions were replaced at the same rotations. The discarded first-contact attempt had nine apparent halts and seven apparent two-second pauses. That brought the timing exclusions to 43 before the final, longer interruption tests.

In the first `suddenStop` and `contactStop` series, seven of 36 scheduled missions missed the clock or sample bound. The longest intervals or lateness were 0.201–0.267 s. **All seven were westbound.** We discarded the series in full and repeated the 36 missions using the frame observer after tick zero. Across all studies that makes 50 timing exclusions. The 29 otherwise usable attempts in this series remain separate. For soldiers observed to halt partway, the apparent gains by four seconds were 10/51 for continuation, 7/50 for a short break and 12/66 for ending the stream. The missing westbound repetitions prevent a balanced comparison.

In the second `attackWrite` mission an obstacle check logged after the benchmark window had no soldier ID, trial −1 and a distance of ten billion metres. This is consistent with a check finishing during cleanup. Neither side of that pair contributed data. The replacement reran the entire mission.

A later addition to the replay catalogue briefly grouped `suddenGroupTurn` with a timing test that used the same scoring in all three arms. No measured group run used that version. We corrected the grouping, added an offline check for shared cases and repeated rotation 1 on each build using the final fixture. Both replays showed all nine distinct treatment and role combinations. These duplicate checks are kept outside the reported totals.

The initial site survey required a wider search to locate all nine open Altis patches. The 40 m contact pilots subsequently found a blocked initial ray at the second site with both settings, confirmed by a failed `duelMargin` geometry check. We used one substitute 24 m away for the autonomous Altis panels and repeated those three pilots. Close-contact and fixed tests retain the original sites. In two further Altis pilots, `suddenFixed` and `wallMargin`, the initial wall observer's recorded segment length disagreed with the two ASL endpoints. It was consistent with applying the height difference twice. The revised observer measures the magnitude of their vector difference. Both missions were repeated without relaxing the distance check. Earlier flat VR crossings had passed it.

The first `wallCourse` variant shifted the barrier sideways and rotated it on creation. Twice the 4 m placement failed the initial obstruction test at the same site despite the central wall check passing. Both missions were discarded. Separate placement surveys also found misses with rotated, offset walls. The replacement uses 4.5, 5.5 and 8 m, reapplies the intended centre after rotating the wall, and waits the ordinary three seconds. The route ray then hit the intended wall at all 108 placements on each map in the survey. The actual trials also require hits at the centre and at both 1.5 m offsets. The new placements form a distinct series.

## Verification

The [rotation inventory](probes/cover_freeze/README.md#recorded-rotations) covers **1,434 accepted missions**. There were 1,318 nine-lane missions on the master checkout, including unloaded and excluded-unit controls, 66 on the separate candidate, 24 paired benchmark missions, 18 with ownership transfers and eight at the Altis house. That is 12,456 ordinary lane records plus 48 benchmark trials and the separate site and transfer observations. Lanes sharing a server are related. The 277 logs kept outside the results include 50 timing exclusions and 178 otherwise usable missions superseded by the complete frame-based repeats.

Every accepted research log passed the harness verdict and the [engine and build check](probes/records.py). The [main reader](probes/cover_freeze/summarize.py), [site reader](probes/cover_freeze/check_site.py) and [transfer reader](probes/cover_freeze/check_transfer.py) check the corresponding observations. The separate evidence archive contains a replay list, SHA-256 inventory, raw accepted and excluded logs, measurement tables and an offline check of the main results. The archive and local server artifacts stay out of Git.

HEMTT 1.22.0 check and build with `--no-bin` passed on master. The isolated environment used the bundled command reference and could not query updates. The repeated check and full-suite build succeeded without that fallback. The separate candidate also passed the isolated check, build and harness self-test. The master harness self-test passed, as did all 56 [offline measurement tests](probes/cover_freeze/test_readout.py). The [console reader](probes/cover_freeze/read_trace.py) processed three outdoor and two building captures.

The normal master suite with `--hc -j auto` passed 58/58 in each of two runs, including `test_hc_locality`, with no skips or harness-reported script errors or warnings. The raw logs contain the [allowlisted pre-mission Linux warning](../../tools/run_tests.py) about `a3_characters_f`. There are also startup messages about Steam, networking tools and stock animations, and pitch or ignored locality updates in HC runs. These are separate from script diagnostics. An early invalid test addon is listed in the [exclusions](#what-was-excluded).

No production code, test registry or gameplay settings changed. The intervention comparisons are isolated experiments. No human playtest or release validation of a proposed fix was performed.
