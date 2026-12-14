# Six soldiers in motion

[Investigation index](../perceived_evidence.md#investigation-index) · [Initial town and cover controls](towns.md) · [Later follower trials](follow.md) · [Cover release decision](../perceived_evidence.md#shared-route-implementation)

**Historical investigation.** This stage compared the guarded build `6d6039c` with master, native controls and temporary mission variants. F6 was a scenario key that enabled a trial for stationary followers. Moving leader later admitted moving followers too. The later shared route fix changed release from cover. The experiments on **launch**, including a bounded wait and a final validation before travel, stayed in the missions. They remain distinct from release.

**Movement investigation • 14 December 2026 • Arma 3 2.22.154089 • Linux dedicated server**

The question was whether bCombat could regain some of master's pace while preserving route changes and avoiding a permanent split. Temporary spacing was acceptable if the slowest member made useful progress. The historical recall, native handovers, movement during contact and the launch of cover moves needed separate tests.

## Guide to the comparisons

[Historical recall](#why-tighten-formation-is-an-unlikely-cure) · [Runaway members](#when-a-straggler-keeps-going-the-wrong-way) · [First follower trial](#what-f6-does) · [Route ambiguity](#why-turning-can-still-fail-on-the-candidate) · [Attention](#does-the-group-see-more-when-somebody-waits) · [Urban stalls](#dense-towns-and-a-soldier-walking-in-circles) · [Cover launch](#can-several-soldiers-take-cover-at-once) · [Command history](#three-separate-ideas-in-bcombats-movement-history)

## Why measure each soldier

A master soldier went south-east while his mission waypoint was north. His assigned opponents were north too. The engine supplied the distant ATTACK plan. The old recovery code then gave it a new life as a personal MOVE. This can happen to a second soldier even when the script never gives that second soldier a personal MOVE.

This also explains why a gap statistic can mislead. In the quiet town trials the leader was often the outlier. In the contact trials a pair of members could inherit a bad destination. Tightening all the other soldiers around the leader would treat those as the same event.

## What was tested

- Control addon from master 25f808d8f49814171aad8b687e584fed43f02f7f. Candidate addon from 6d6039c. The implementation branch at c4c1926 adds the record. Both binaries are from the original Windows waypoint pack. I consulted the committed engine research at 5f572e0adb3f73bba25a4dfc07f27173ecb3623d. The [formation experiments](https://github.com/cedliang/bCombat/blob/5f572e0/docs/research/native_formation.md) and [movement experiments](https://github.com/cedliang/bCombat/blob/5f572e0/docs/research/movement_semantics.md) are especially relevant.
- Fresh server processes, CBA, original six soldiers, invulnerable actors, no fleeing. In the instrumented addon trials the mission enables full detail and records selected calls. “No bCombat” means CBA present with the addon absent. A command-level swap uses the same host addon on both sides. Some diagnostic missions deliberately inject interventions. None of the automatic interventions described here are in the candidate.
- Groups in the same server share timing and conditions. A field is a group in a specific mission. Repeated samples are measurements of that group. For the balanced comparisons I compare means inside each mission, then resample whole missions to show the spread of the mean difference. These are descriptive 95% bootstrap ranges. They do not capture map selection, engine version, client differences or the effect of searching many variants.
- Progress means reduction in horizontal distance to a fixed goal in town, and northward travel on the initial straight open leg. “Slowest” is the smallest individual gain, averaged over groups. Four advancing means four soldiers each making more than 1 m/s toward the goal over the same roughly one-second interval. Four moving uses horizontal speed at least 0.3 m/s in any direction. The second number includes circling. The scenario HUD uses the second measure.

The independent [native formation study](https://github.com/cedliang/bCombat/blob/5f572e0/docs/research/native_formation.md#answer) found that 21/24 followers could pause and restart, and one took over 30 seconds in a different layout. A formation slot could shift roughly 26 m while the person moved only centimetres. A repeated leader order could change who followed whom. I therefore measured movement against a fixed reference, checked physical screening separately, and challenged both the leader and the followers with later edits. A timer or a slot error alone makes a poor diagnosis.

## Why Tighten Formation is an unlikely cure

The oldest checked-in version already had separate controls for travelling faster and calling back a soldier. The recall predates the familiar long-range unstuck replay and was switched off before that replay appeared. The author explicitly discussed leaders rushing and the pace of followers. The two features were on together in at least one historical release. It is plausible they were meant to complement each other. The specific claim that the recall was invented to undo today's replay fails the chronology. The source links and differences between versions are in the history section below.

I put the last deleted helper back at its former maintenance opportunity in disposable missions, including its 50 m test. All groups had a distant MOVE and COMBAT behaviour on two mirrored sets of three Neochori and two Lakka routes, with street and approach starts. They had no opponents. The table uses 200 simulation seconds per route.

| Setup | Groups | Calls to recall | Mean gain | Slowest | Leader gain | Any member >100 m from leader at end | People >100 m from group middle |
|---|---:|---:|---:|---:|---:|---:|---:|
| Master | 40 | 0 | 169 m | 112 m | 232 m | 30 | 23 |
| Master with recall | 40 | 137 | 177 m | 121 m | 232 m | 31 | 18 |
| Master, old recovery for leader only | 20 | 0 | 102 m | 67 m | 245 m | 19 | 19 |
| Master, old recovery for members only | 20 | 0 | 79 m | 70 m | 83 m | 0 | 0 |
| Candidate | 20 | 0 | 75 m | 66 m | 79 m | 0 | 0 |
| Candidate with recall | 20 | 146 | 69 m | 62 m | 70 m | 0 | 0 |

The two repetitions of master alone averaged 161 and 176 m. The recall variants averaged 171 and 182 m. There may be some gain. The size is modest beside ordinary variation, and the main isolation problem survives. On the candidate the near-stall count was 5/20 without the recall and 10/20 with it. This small comparison does not establish that the recall makes stalls worse.

**The tail is concentrated.** Taking the middle as the coordinate-wise median of the six positions, 22 of 40 master groups had no outlier over 100 m, 13 had one and five had two. Of the 23 individuals, 14 were the leader and 22 were their own formation leader at the end. That last state excludes them from the removed helper. With leader-only recovery, the one outlier was the leader in every one of the 19 separated groups. Followers alone never issued the old recovery in these 20 quiet fields. The leader order can change who leads whom, making further action possible. These are reasons to trace identity and orders before choosing any distance limit. The counts alone do not prove a generally bimodal statistical distribution.

## When a straggler keeps going the wrong way

In the reconstructed YELLOW encounter yellow-mo-1, field 1, M1 had an ATTACK plan about 518 m east and 334 m south of the starting point around 15 seconds. The old recovery first repeated an ATTACK point about 23 seconds in. Its last such destination before opponent removal was about [535, −337] relative to the start. There was no assignment left by 72 seconds. At removal around 75.18 seconds the command was still ATTACK. About 0.26 seconds later it read MOVE at that same remote point, before the next recovery call. M1 finished 573 m from his leader at 180 seconds. The Windows M2 trace was unavailable. This is a way to get the observed result without assuming that M2 never learned the threat was gone.

### Trying to make that explanation fail

1. **Take the addon out.** Find the first non-leader under ATTACK who leads his own formation, with a LEADER PLANNED point over 260 m from the origin, over 200 m from the mission goal and 250–1,500 m from him. Preassign each lane to observe or to issue just one personal doMove to that existing point. In the qualifying YELLOW cases the same remote MOVE was still present 60 seconds after opponent removal in **9/9** repeats and **0/12** untouched controls. All 21 sampled assignments had cleared. Mean ending separation was 338 vs 14 m. In the smaller RED control only 2/4 repeats persisted, with 0/2 untouched. These are conditional outcomes in selected groups. They are not the rate of distant plans in all fights.
2. **Take the scripted report out.** A subset of the cases above used no report. Four of 96 no-addon groups had a qualifying plan across two natural openings at 108 and 204 m over 45 seconds. Only one of these four received the repeat. It persisted. The other three did not. The assisted opening makes the effect easier to elicit. In four delayed scripted cases the assigned contact's reported point was within 0.46 m of the actor on average while the movement plan was about 737 m from the report. The ATTACK plan is insufficient evidence of what the soldier believes about the contact.
3. **Keep master and block only the suspect issuance.** There were distant ATTACK plans in 22/60 master fields and 21/60 guarded fields. Six followers in four stock fields ended under a distant personal MOVE, versus zero with the specific ATTACK replay blocked. Five followers vs zero ended over 100 m from the group middle. This narrow block still permits the leader replay that breaks later waypoint edits.
4. **Follow the second soldier.** In a separate no-addon control M1 had a personal south-east move. M2 was either ordered to follow M1 or left alone. M1's order was then either repeated once or left alone. Follow plus repeat produced a separate matching plan for M2 in 10/10 cases after a group waypoint edit. Following alone produced none even when M2 travelled the same way. Repeating without the relationship also produced none. Directly replacing M2's own order took effect in all 40 replacement controls. This demonstrates a route by which a second member can become independent. In carry-tag-3, field 4, M2 acquired that point without receiving a direct recovery doMove.

These results support keeping the existing recovery guard. They also argue against fixing extreme stragglers by calling back any distant member. A genuine personal order can look just like the stale one.

### Does Tighten Formation reach those soldiers during a fight?

I restored the last deleted helper on master in 12 new missions. Each had six groups that would keep moving north after 75 seconds of contact and six whose waypoint would turn east. Three in each set had the recall enabled. I alternated the treatment within pairs of missions and logged opportunities for the other groups too. These are 105-second follow-ups after removing the opposition.

| Master in the reconstructed encounter | Without recall | With recall |
|---|---:|---:|
| Followers over 100 m from the squad middle at the end | 49/360 | 49/360 |
| Groups with such a follower | 27/72 | 28/72 |
| Groups with anyone over 100 m from L | 32/72 | 33/72 |
| Mean largest gap to L | 200 m | 188 m |
| L showing the edited plan after 50 s | 1/36 | 1/36 |
| L showing the edited plan after 105 s | 24/36 | 25/36 |

The late change in L's plan can be misleading. By the end the edited groups were on average 61 and 71 m **farther** from the new goal than at the edit. A correct final plan can follow a long trip in the wrong direction. The resampled range for the change in the largest gap runs from −87 to +56 m.

Of the 49 eventual distant followers in the treatment arm, 43 had shown ATTACK, 31 had received a repeat of an ATTACK point, and **only six** ever received the historical recall. In the control arm only five of the 49 ever met its conditions. This describes who was missed, without measuring whether an individual who received the recall was rescued.

There were 174 recalls in total, including 23 during contact. The watch reset immediately changed the only existing assignment seen at those 23 calls. Six of 22 existing attack-target references also changed. The affected followers were only 33–44 m from L even though the distance to their own plan exceeded 50 m. Restoring the helper would introduce a real interaction with attention without demonstrated relief for the outliers.

## How much fluidity can be restored?

I compared the same candidate on open terrain with its normal recovery, the control recovery, and several ways of refreshing an existing formation relationship. All had COMBAT behaviour, YELLOW, no contacts and a 550 m northbound MOVE. The existing waypoint moves east at 66 seconds. Initial gains cover seconds 6–66. Post-edit gain covers 44 seconds. “Turn” means the leader's final sampled plan agrees within 2 m with the edited waypoint. Physical gain is checked separately.

| Open ground | Fields | Mean gain | Slowest | Four advancing | Largest gap to leader | Turns | Mean gain after edit |
|---|---:|---:|---:|---:|---:|---:|---:|
| Guarded, initial screen | 32 | 79 m | 70 m | 12% | 42 m | 32/32 | 36 m |
| Old recovery on same candidate | 16 | 125 m | 96 m | 42% | 87 m | 0/16 | 0 m |
| Refresh once per pause with moving leader | 16 | 98 m | 87 m | 21% | 49 m | 16/16 | 44 m |
| Guarded, fresh comparison | 32 | 78 m | 68 m | 11% | 43 m | 32/32 | 36 m |
| Simple follower refresh, fresh comparison | 32 | 99 m | 87 m | 21% | 46 m | 32/32 | 47 m |
| Once per pause, fresh comparison | 32 | 95 m | 84 m | 18% | 44 m | 32/32 | 44 m |

Two guarded lanes in each of the 16 initial missions differed by −0.24 m on average, with individual differences of −23 to +24 m and a resampled range of −6.6 to +6.2 m. Swapping the old recovery in gained 46 m on average and failed the edit every time. In all eight fresh missions the simple version improved the group mean, slowest member and four-person advance rate. The corresponding differences were **+21 m** (17 to 26), **+19 m** (15 to 23) and **+11 percentage points** (7 to 14). The mean largest gap increased by 2.9 m. This closes about half the initial mean travel gap and less of the four-person overlap gap. It is a useful partial recovery.

### What F6 does

At the existing maintenance opportunity it lets a stationary eligible AI follower issue doFollow to the leader it already follows. Both must be in COMBAT under MOVE with movement available, no conflicting task or movement owner, no forced speed, a local AI-led group and an active MOVE aligned with the leader's current plan. The leader must still be moving above 1 m/s, with more than 40 m or the waypoint radius left, whichever is larger. Both formation leader queries must agree. The follower must have a formation plan over 20 m away, speed below 0.1 m/s, no assigned or attack target and suppression at most 25. It supplies no point and never issues anything to the leader.

These are experimental filters. In the fresh comparison the simple version issued about ten refreshes per group before the turn. Seventeen pairs of calls to the same follower were under 6.25 s and 5 m apart. A 3 m plan threshold made 48 such pairs with similar travel. Remembering each pause eliminated these repeats but required additional state. The trial in the Windows pack uses the simpler rule. A stationary-leader-only version gave almost no gain. That also predicts a major limitation in town.

In an order challenge using a less restrictive follower trigger, personal doMove, doStop, PATH or MOVE locks, speed caps, competing leader orders and HOLD closed the opportunity. Radio commands could remain temporarily invisible on the issue frame. The queued commands prevailed in the observed cases. This small diagnostic does not establish universal ownership safety, especially with player-led groups, network transfer, late orders or other AI mods. The production maintenance loop also distinguishes a movement owner that just released its claim on this tick. An implementation would need to honour that same-tick exclusion explicitly. The temporary comparison is hooked to the existing stance maintenance call for the six test actors.

## Why turning can still fail on the candidate

There is a separate path through [cover hand-back](https://github.com/cedliang/bCombat/blob/6d6039c/addons/main/lib/task.sqf#L1608-L1643). The [release code](https://github.com/cedliang/bCombat/blob/6d6039c/addons/main/lib/task.sqf#L1103-L1143) can restore a leader's prior MOVE with doMove. If the prior point came from the group waypoint, that changes the source of the order. Even a correct coordinate can become obsolete on the next edit.

In the 24 edited fields of the guarded arm of the first contact comparison the 16 that replayed the original point kept it. The other eight leaders turned east. In 72 fresh edited encounters I crossed follower refresh on/off and a hand-back that knows the original waypoint by construction. **All 20** fields where a leader replayed the old point retained it. All 25 that used the experimental self-follow and all 27 without a replay switched. Under ordinary release with no follower changes, the average squad gained 68 m toward the new point and the slowest gained only 4 m. With the controlled hand-back these were 74 and 46 m. Group averages can hide a real error.

I tried the counterexample without the addon. At six seconds half the leaders also received a personal doMove to the exact group waypoint. At 13 seconds, command, plan point, mode, waypoint, formation task, readiness, both parent queries, movement permission, stopped and forced speed matched across all 72 leaders. The original waypoint moved east at 22 s.

| Earlier source | Leave alone | Reissue matching doMove | doFollow self |
|---|---:|---:|---:|
| Group waypoint alone, leaders turned | 12/12 | 0/12 | 12/12 |
| Personal order to identical point, leaders turned | 0/12 | 0/12 | 12/12 |

Self-follow erases a legitimate personal order in the bottom row. I would test retaining the underlying command through the detour, or yielding where its origin is ambiguous, before allowing a new recall. Yielding has a real cost if it denies the leader cover. A coordinate match alone cannot resolve this.

### Would the other five soldiers tell us who owns the leader's MOVE?

At first this looked promising. With only a waypoint, all 100 leaders in the source and detour trials still had five direct followers when sampled at about 11 seconds. With a matching personal order all 100 had the others reporting M1 as their formation leader. This also helps explain the effect of the old leader recovery on the rhythm of a group.

I then varied what the five followers did. Of 96 cases across eight arrangements, 78 had a combination of both formation leader queries, current commands and destination types also observed in a case with the opposite outcome. For example, after ordering all five to rejoin L at nine seconds, both groups reported identical relationships, MOVE commands and plan types at 20 seconds. The waypoint then changed. **6/6** waypoint-only leaders turned and **0/6** leaders with an identical personal point turned. They physically gained about 59 m east and 50 m north respectively. See comparison 15. A new formation relationship can hide order history.

I also tested a 14 m lateral detour in 128 groups without the addon. The leader received the detour at 12 seconds and returned to the original task at 26 seconds. The group route changed in the opposite direction at 36 seconds. A personal doMove got to the side point and held it in 16/16 cases from each source, but the chosen return command determined which orders survived. Replaying the point lost all eight waypoint edits, while following self erased all eight personal orders. With a waypoint alone, moveTo showed the temporary plan in 24/24 trials but **0/24** came within 1.7 m of the point during the 14 seconds. The setDestination variants reached it in **0/16**. None of those shortcuts provided the detour and correct release across both sources.

This narrows the engineering choice. The follower experiment can proceed without rewriting the leader. A leader detour needs its own evidence of command ownership, or a narrower set of conditions under which the addon can give it. I would keep the tests of explicit leader orders and add a paired route edit after a leader detour. A fix which passes only one of those tests is unsafe.

## Does the group see more when somebody waits?

The initial Windows observation is valuable. A squad running together can look late to fight. The scripted opening of 8A/8B gives both leaders a report from the outset. It cannot cleanly measure first visual detection. In the earlier ten dedicated openings per build the median time for every west soldier to be in COMBAT was 0.42 s on both. Median first shot was 0.80 and 0.79 s. Mean time with a nonempty assignment was 18.5% on control and 65.8% on candidate. Assignment, seeing, firing and an ATTACK command are different observations. Soldiers often fired under MOVE. In an earlier comparison with the actors excluded from bCombat two members entered ATTACK under YELLOW. They could keep that label after their target fields cleared and still rejoin. A lower ATTACK count alone cannot distinguish alertness, willingness to fight or a clean return to the route.

I crossed three changes independently on the master host in eight fresh missions with 16 fields per mission. Each combination had 16 fields. The first two changes withheld specific gaze commands while already assigned. The last exchanged the west recovery routine. Other responses, including the opposing group, remained live.

| Diagnostic change | Mean change in share of person samples assigned | Resampled range | Mean change in number moving |
|---|---:|---:|---:|
| Skip the old glance at an estimated position while assigned | +18.8 points | +12.2 to +24.7 | −0.04 |
| Skip the suppression and line-of-fire watch changes while assigned | +18.1 points | +14.8 to +21.6 | −0.01 |
| Exchange old recovery for guarded recovery | −1.7 points | −4.9 to +1.4 | −0.50 |

The first two assignment effects had the same sign in every mission. Protecting both brought assignment share to 64% under old recovery and 60% under guarded recovery, against 26% and 24% with both original gaze paths. This supports a separate explanation for the perceived difference in attention. The intervention was designed to test causation. Suppressing a safety-related command in production would need an independent safety case. The test does not measure whether fire was effective.

### Give the observers genuinely new information

I removed the opening scripted report. A silent upright actor initially waited in a remote screened area. At the cue, the actor was placed at a fixed offset from the then-current centre of the observers. The offsets were 105 or 148 m ahead, 145 m at 45° and 140 m at 80°, with left and right varied across runs. In one test he remained stationary, in a second he crossed, and in a third he walked out from behind a wall. The tighter control holds the group's centre distance constant. Individuals can still differ in facing and distance. For a negative control, the 16 fields where an actor remained screened gave no new timestamp.

The knowledge measure is the first positive third element of targetKnowledge on any observer. It is an observed engine timestamp. It cannot identify independent eyesight by that soldier. I also counted the first observed firing event separately. For the wall trial I started the clock at the first sampled VIEW value above 0.5 from anyone to the actor. The wall opened after 0.90–1.77 s across the 192 fields. None showed prior knowledge, and every crossing actor moved at least 12 m in the first four seconds.

| Opening | Moving at cue, guarded → F6 | Timestamp by six seconds, guarded → F6 | First fire by six seconds, guarded → F6 |
|---|---:|---:|---:|
| Stationary actor | 2.33 → 2.40 | 16 → 15 | 10 → 10 |
| Crossing actor | 2.19 → 2.79 | 17 → 19 | 9 → 9 |
| Walk out past wall | 2.42 → 3.15 | 18 → 18 | 12 → 9 |

Each number of groups is out of 48, across 12 missions per row. At 18 s from placement the corresponding timestamp totals were 33 → 34, 32 → 36 and 36 → 32. The wall result leaves room for a cost in response. In two earlier matched openings replacing the guard with the old recovery added 1.33 and 1.10 moving soldiers. Ten of 48 groups fired by six seconds on each side of each comparison. The nearest soldier was about ten metres closer with the old recovery. These do not establish equal vision.

**Individual controls without bCombat** gave a mixed picture too. With an upright, forward-looking observer stationary versus travelling at a 1.6 m/s cap, stationary contacts produced 15/48 vs 13/48 timestamps by six seconds. Crossing contacts produced 11/48 vs 14/48. At 18 s the comparison for crossing contacts was 15/48 vs 28/48. By angle there were counterexamples in both directions. For a stationary actor at 45°, the stationary observer led 8/12 to 3/12 by 18 seconds. Samples this small cannot tell us how to tune a rule by angle.

### Force the two extremes in six-person groups

For a cleaner test of the proposed explanation I took bCombat out. All six stood upright in a line. Four seconds before the cue, all received their own parallel MOVE. I capped each selected member's speed at zero and the rest at 1.6 m/s, rotating the selected members. All caps were released about six seconds after the cue. The actor appeared at the same four group-relative offsets as above. Every field had the intended number actually moving at the cue. No field had prior knowledge or a different opponent selected.

| Stationary at first opportunity | Timestamp by six seconds | First fire by six seconds | Timestamp by 18 seconds |
|---|---:|---:|---:|
| None | 28/96 | 20/96 | 66/96 |
| One | 33/96 | 22/96 | 71/96 |
| Three | 31/96 | 19/96 | 65/96 |
| Six | 39/96 | 29/96 | 71/96 |

With all stationary versus all moving the early knowledge difference was +11.5 percentage points, resampled range +3.1 to +21.9 across 24 missions. The off-axis cases accounted for eight of the eleven extra openings, 19/48 vs 11/48. Straight ahead it was 20/48 vs 17/48. The nearest person was about 130 m from the actor in both extremes. Half of the 96 openings were stationary appearances and half crossings.

I repeated the extremes in 24 new missions, randomly assigning the lanes within each geometry. I also gave half the groups a point straight ahead to watch, releasing it as the cue arrived. This point was independent of the actor. The assigned movement counts again matched all 384 fields. One initial mission had prior knowledge in one lane. I excluded the entire mission and repeated it from identical source.

| Repeat | Moving, timestamp by six seconds | Stationary, timestamp by six seconds | Moving and stationary, first fire by six seconds |
|---|---:|---:|---:|
| Free gaze | 32/96 | 36/96 | 22 and 23 |
| Look forward until cue | 28/96 | 36/96 | 19 and 18 |

With free gaze the average number looking within 15° of straight ahead was 4.38 moving and 0.75 stationary. With the extra instruction it was 5.73 and 3.41. The instruction narrowed the difference in average angle but did not equalise gaze. With free gaze the knowledge difference shrank to +4.2 points, range 0 to +9.4. With the instruction, the entire eight-group advantage came from off-axis appearances. The first-fire advantage was absent in the repeat. The 18-second results include subsequent movement.

My interpretation is that stationary soldiers can provide broader looking directions and sometimes earlier information. This is consistent with the playtest intuition. It cannot identify an internal vision multiplier, establish an intended engine design or explain all of 8A. In this stressed test six personal moves and speed restrictions were used to separate the extremes. Ordinary bounding, occasional follower refreshes and real encounters rarely reproduce those conditions. I would judge the quality of pauses and the response to a flank appearance in playtesting, without scripting a number of watchers.

### What changes once the encounter is underway?

I repeated the assisted opening in YELLOW, with the group initially AWARE, live responses and three opponents for 75 seconds. First I replaced the recovery routine alone on the candidate. Across 48 fields per arm, travel rose from 48.9 to 57.1 m and the mean number moving from 2.06 to 2.58. The old routine also reduced the mean number of firing events from 94.5 to 78.3, a difference of −16.2 with a resampled range of −29.3 to −5.8. The number of different soldiers firing rose slightly. An earlier first shot or more people firing can coexist with less sustained activity.

In the next comparison I tested two deliberate relaxations of F6. All versions still withheld the refresh on an ATTACK command. There were 12 fresh missions with four groups per policy in each mission.

| Candidate rule | Calls in 48 groups | Mean travel | Mean number moving | Assigned samples | Groups firing by six seconds | Firing events per group |
|---|---:|---:|---:|---:|---:|---:|
| Guarded | 0 | 49.0 m | 2.20 | 63% | 39 | 87.5 |
| F6 | 32 | 50.1 m | 2.21 | 63% | 39 | 87.0 |
| Also allow a follower with an assignment or attack target | 195 | 55.3 m | 2.36 | 61% | 42 | 90.1 |
| Also drop the moving-leader condition | 289 | 56.6 m | 2.38 | 58% | 37 | 78.7 |

The strongest case for relaxing the rule is the third row. It improved travel over guarded by 6.3 m on average, with a range of +1.2 to +12.1 m and improvement in 8/12 missions. Assigned time changed by −2.8 percentage points, range −9.5 to +3.2. All 70 existing assignment references and all 153 attack-target references were intact the next frame. A call can have both. The fourth row showed one next-frame attack-target change. These results give little reason to drop the moving-leader condition.

The original cover return still applied. In the half of the fields where the waypoint changed east, the final plan agreed for only 6/24, 8/24, 4/24 and 4/24 leaders respectively. The follower changes leave the leader hand-back issue exposed. In the other half all leaders still had the northbound plan.

### Test just one refresh and watch what happens next

The next-frame check could miss a pause in firing. I preassigned half the lanes to withhold the first eligible refresh and the rest to issue it. The selected follower had a target but still showed MOVE. No later experimental refresh was allowed. I took the first opportunity before 64 seconds, leaving ten seconds before removal to track the same person. In 16 missions, 120 of 128 assigned control groups and 108 of 128 assigned intervention groups qualified. The unequal counts arose before the intervention. Both arms contributed to every mission.

- In the three seconds before the decision, 44/120 controls and 40/108 recipients had fired. In the next three seconds **36/120** and **18/108** fired. The mean within-mission difference was −13.7 points, range −23.3 to −4.2. By ten seconds 56/120 and 45/108 had fired, with a mean difference of −4.9 points, range −14.1 to +3.7.
- The same assignment was still present at three seconds for 47/48 and 48/50. The corresponding attack-target counts were 108/119 and 102/106. A soldier can retain the same target during a pause.
- Across missions the recipient gained 1.3 m extra over ten seconds, range −0.5 to +3.3. His leader gained 4.3 m extra, range +2.3 to +6.1. Group firing events over ten seconds were almost equal. A single change to a member can affect the whole group. The imbalance in opportunity counts and the multiple measurements called for a fresh check.

### Try to reproduce that cost

In 12 fresh pairs of missions, each of the 16 lanes received one treatment in one pass and the opposite in the other. Both halves used the same geometry. Of 192 lanes per arm, 177 controls and 176 recipients qualified. In **162** pairs both qualified. The two opportunities share a lane and starting arrangement. The eligible soldier and the moment can differ.

| Both runs eligible | Leave alone | Refresh |
|---|---:|---:|
| Fired in preceding three seconds | 47/162 | 46/162 |
| Fired in next three seconds | 31/162 | 31/162 |
| Fired in next ten seconds | 55/162 | 59/162 |
| Same assignment at three seconds | 59/59 | 59/59 |
| Mean travel of the original leader over ten seconds | 17.5 m | 21.1 m |

The first result on firing did not repeat. Even counting every individually eligible group gave 34/177 vs 33/176. The matched three-second difference across mission pairs was +0.4 percentage points, range −11.6 to +11.4. In those first three seconds the observer's gaze was within 20° of the original attack target or assignment in 54% vs 58% of samples. A direction does not establish that the person had a clear view. Ten seconds out there was an adverse result worth keeping visible. Across all eligible actors that started with an attack target, 149/175 controls and 133/175 recipients still had that same target. In the first experiment that comparison was 90/119 vs 80/106. In the repeat, seven controls and eleven recipients switched to a different attack target, and 19 controls and 31 recipients had an empty attack-target field. Both target fields were empty for 15 and 23, respectively. This endpoint could reflect movement behind cover, re-selection or lost attention. The earlier trial and the average across all ten seconds gave little separation.

The most repeatable movement gain was again **on L**. In the matched comparison the leader gained 3.5 m extra over ten seconds, range 2.0 to 5.2, in the same direction in 11 of 12 mission pairs. The recipient's difference was only +1.0 m, range −1.2 to +2.9. This suggests some of the extra pace is a change to how the group waits. Being more permissive in an active fight could mainly let the leader get farther away. I would start the human judgement with the stricter F6 rule and treat any later trial involving active contacts separately.

## Dense towns and a soldier walking in circles

The human report was a 60–120 s wait in Neochori with one member in a roughly one-metre circle, and another slow group in Lakka. These tests used new routes on Altis. They reproduce the kind of behaviour. There is no log of the original placement or route. I did not simulate the Zeus interface.

In the earlier street trial in eastern Neochori, from 50 to 180 seconds candidate M2 travelled 57.88 m, ended only 0.67 m from his starting point and made seven net turns within 1.75 m of a fixed centre. Four companions each travelled at most 0.11 m. Without bCombat, M2 on the same layout travelled 48.73 m with only 2.17 m net displacement. The waypoint was still active at 200 seconds. The replay shows this in comparison 7.

I count a near-stall when the same five or more soldiers each stay within 5 m of their own starting positions for at least a minute, while the initial MOVE stays active and the leader has at least 40 m left. Start times are sampled every third observation. All intermediate observations count. I separately measure the strongest progress the middle soldiers make in a minute. I avoid using the moving formation slot to award progress.

| Earlier full comparison, 200 s | Groups | ≥60 s near-stall | ≥120 s | All six confined ≥60 s | Mean gain | Final leader gap over 100 m |
|---|---:|---:|---:|---:|---:|---:|
| Control | 30 | 0 | 0 | 0 | 178 m | 23 |
| Candidate | 30 | 11 | 8 | 10 | 74 m | 0 |
| No bCombat | 30 | 13 | 10 | 12 | 65 m | 0 |

The candidate had minute-long events on street starts (4/10), from approaches (2/10) and with M2 placed at an engine building position (5/10). Both towns were affected. AWARE from the same street sites gave 0/10. Two solo COMBAT leaders without bCombat also had a minute-long stop. In the reciprocal comparisons master with guarded recovery developed 8/20 events and the candidate with old recovery had 1/20. A poor spawn can matter. A building spawn and a mod bug are both unnecessary for this type of wait.

A previous fixed-time intervention at 78 seconds in eastern Neochori produced at least 10 m of leader progress over the next 42 s in 0/3 sham cases, 0/3 when M1 left the group, 3/3 when M2 left it, and 2/3 when M2 was simply ordered to follow the same leader. This is a clue about dependence on the particular member. Changing membership can also reset the group's planning. I tested the dependency again below while keeping all six members.

### How a local rescue can revive the group and still fail

I tested a follower stalled within about 5 m of a fixed place for 15 seconds, with an eligible formation slot 3–25 m away. One policy sent the follower to that slot with a personal doMove. Another mixed this with earlier follow refreshes. The group waypoint changed east at 200 seconds and observations continued for 44 seconds. Three Neochori and two Lakka sites, two mirrored layouts, three start types, six missions per policy.

| Candidate trial | Orders before turn | Near-stalls in 30 | 60 s without even 5 m of median progress | Mean progress | Mean slowest gain after edit |
|---|---:|---:|---:|---:|---:|
| No intervention | 0 | 13 | 20 | 68 m | +2 m |
| Personal move to nearby slot | 388 | 1 | 9 | 92 m | −6 m |
| Mix of follow refresh and personal move | 1,011 | 0 | 8 | 88 m | −3 m |

All 90 leaders showed the edited plan at the end. The metric for the whole group would miss the problem. With the slot move, **46 of 150 members** still had their prior personal point active as the waypoint turned. **21** retained a matching point continuously through all 44 seconds using a 1 m tolerance, with no subsequent instruction from the test. At 2 m tolerance the count is 22. Of the 21, ten stayed within 3 m of the old point and nine never came within 3 m. Fifteen travelled under 5 m in all. A matching plan alone overstates active pursuit of the old point. There was also a physical counterexample. In confirmhouse-nearby-1, field 2, M4 closed from 28.8 to 4.8 m of the old point while losing about 23 m toward the new goal. See comparison 9.

I also interrupted a single request after about half a second. A direct personal replacement and a STOP prevailed in 5/5 each. The original slot point still showed at five seconds after 5/5 waypoint edits, 5/5 HOLD changes and 3/5 waypoint replacements. No case still had that same personal plan at 40 seconds. A short personal command can outlive the mission's intention, including during a HOLD. Forward-only slot moves still had 10/100 retained at the end of a separate two-start comparison. A low-level moveTo, following self, and repeating a follow on long plans gave little consistent relief. I would leave personal slot moves out.

### Is the circling soldier actually holding anyone up?

I looked for a confined mover in 20 new street missions, half without bCombat and half on the candidate. Both builds had zero recorded recovery calls in this comparison. I rotated a diagnostic intervention across the five sites in advance. One intervention at most per group. This comparison includes both natural recoveries and continued failures.

For the first 100 seconds, I looked for a 20-second window in which the leader and at least four more stayed within 5 m of their own starts, with at least 40 m still to go. Of the followers still on the leader's formation plan under MOVE, the most active confined one must have travelled at least 8 m and the least active one at most 2 m. This caught 43 of 100 groups. Only seven also met a tighter orbit test of at least 0.9 net turn, a maximum radius of 3 m and a median radius of at least 0.4 m around the centre of their bounding box. Short detours can qualify for the broader test. These are research criteria selected after looking at the earlier street traces.

The score is whether the median of the **other four soldiers'** gains reached 10 m over the following 60 seconds. I excluded both possible recipients from every score to avoid counting the effect on the recipient himself. I left the group, waypoint and membership intact.

| Intervention by the test mission | All qualifying groups | Eastern Neochori only |
|---|---:|---:|
| Leave alone | 2/10 | 0/4 |
| Tell the confined mover to follow his leader | 5/7 | 1/3 |
| Stop the confined mover | 5/8 | 3/3 |
| Stop the quiet follower | 3/8 | 0/4 |
| Give the confined mover a personal move to his slot | 8/10 | 4/4 |

In all 18 eastern Neochori events the confined member was M2 and the quiet one was M1. The plan was just 3.67–4.57 m from M2. The 50 m historical rule and the 20 m follower trial would both miss him. The M1 control makes a generic effect of any STOP less convincing in that one layout. Stopping M2 could also change formation relationships, release a route or prompt a replan. The result does not tell us the engine is literally waiting for the next designated mover. In other streets the difference was much smaller. STOP is a deliberately intrusive intervention by the test mission.

### What a moving-leader refresh does in town

In a separate screen with four missions per policy, five streets or approaches in each, guarded groups had 7/20 minute-long stalls and averaged 71.8 m. F6 had 6/20 and 79.8 m. Lowering the threshold to 3 m gave 4/20 and 80.4 m but took 614 calls against 268. Two setDestination variants to a nearby slot after a pause averaged 87.5 and 90.3 m with five stalls each. A delayed personal move only to a forward slot gave 3/20 and 84.1 m, with three members still at an old point after the edit. Every leader showed the new plan, but the worst member gained only 1–3 m on average over the next 44 seconds in all six conditions.

The group means mix prevention of a pause with relief after it has begun. These small differences between separate missions could include ordinary variability. A leader who has stopped cannot activate the F6 rule.

### Can we free a specific jam without giving a personal point?

I repeated the 20-second confined-mover trigger in 36 fresh candidate missions. This time the potential recipient also had to pass the trial's movement, formation, order and task checks. The leader could be stationary. Each intervention had 30 fields allocated before seeing whether the event occurred. Of 180 fields, 74 qualified. The score here uses **45 seconds** so that every event has a full window before a waypoint change at 152 seconds.

| One test action on the confined member | Other four gained 10 m, median | Eastern Neochori | Rest of sample |
|---|---:|---:|---:|
| None | 6/15 | 0/6 | 6/9 |
| Follow existing leader | 6/11 | 3/5 | 3/6 |
| Follow self | 3/14 | 1/5 | 2/9 |
| moveTo slot | 3/11 | 0/5 | 3/6 |
| setDestination to slot, formation plan | 2/12 | 1/5 | 1/7 |
| Personal doMove to slot | 9/11 | 5/5 | 4/6 |

M2 was the confined member in all 31 eastern Neochori cases. His slot was about 3.4–4.7 m away. Outside this one site, untreated groups recovered in 6/9 and the personal move gave 4/6. The strongest result therefore depends heavily on a particular place and starting arrangement. None of the eleven personal points was still the member's personal plan at the edit here. Even the latest intervention had over 50 seconds before the edit. The much closer interruption test above still matters.

The 15 untreated groups demonstrate why acting after 20 seconds of apparent confinement can overstate a cure. Six would have resumed within the measurement window anyway. In particular, seeing some gain in a build that runs setDestination during ordinary travel does not establish that the same call clears a live jam.

### Can a follower refresh help when the leader is stationary?

I ran a final randomized check on the five streets with the candidate. Each site received all four combinations in every block of four missions, with 12 blocks and two mirrored layouts. I measured 152 s before the edit and another 44 s after it. The first option is the same F6 trial as on open ground. The second is an independent diagnostic for a moving follower making little progress. Neither takes over the leader.

For the second option I kept F6's permission checks. At normal maintenance samples each of the two people had to stay within 5 m of his own fixed start for at least 18 s. The follower had to move at least 0.3 m/s on three samples including the current one, while L was now slower than 0.3 m/s. There was one doFollow to the existing leader per such episode. A change in the leader, group or waypoint, a failed eligibility check, a larger displacement or a sampling gap over 5 s reset the observation. This can catch short movements that never became circles. The 20 m condition belongs to F6 alone. The second option is **absent from the Windows pack**.

| Candidate on five streets | Mean gain | Slowest | ≥60 s near-stall | ≥120 s | F6 calls | Confined mover calls |
|---|---:|---:|---:|---:|---:|---:|
| Unchanged | 59 m | 50 m | 16/60 | 4/60 | 0 | 0 |
| F6 alone | 53 m | 44 m | 18/60 | 6/60 | 509 | 0 |
| Confined mover alone | 63 m | 54 m | 13/60 | 4/60 | 0 | 23 |
| Both | 66 m | 56 m | 11/60 | 5/60 | 579 | 20 |

This challenges my open-ground recommendation. **F6 alone lost 6 m here** (range −11.4 to −0.7) and lost ground on both layouts. Averaged across the two settings of the other option it changed travel by −1.7 m (−6.7 to +3.1). I would judge it separately on the approach and among buildings. These data give no reason to turn it on everywhere.

Averaged across F6 on and off, the confined-mover option gained 8.1 m (3.2 to 12.9) and the slowest member gained 8.0 m (3.2 to 12.9). Alone it gained 3.8 m (−2.2 to +9.6). With F6 it gained 12.3 m (6.0 to 19.0) over F6 alone. The minute-long count fell from 34 to 24 of 120, a change of −8.3 percentage points (−20 to +2.5). The two-minute count scarcely changed, 10 to 9. These comparisons resample complete four-mission blocks. Much of the stall risk was specific to placement. Even unchanged, one layout produced 13/30 minute-long events and the mirror produced 3/30.

I also logged the first eligible confined mover with enough time to watch the next 45 s. The median of the other five gained at least 10 m in **14/38** untreated and **22/28** treated cases. Requiring the recipient too gave 14 and 20. On the eastern Neochori street the other five met that test in 2/13 and 7/10. The two sets qualified at different times on average, 54 and 67 s, and later calls were allowed. These selected cases help explain the group result. They cannot establish how often one call cures a true circle.

All 240 leaders showed the accepted eastward plan at the end. Yet the mean gain of the slowest over the next 44 s was only 1.3–1.9 m across the four arms. The engine adjusted the requested point by at least 3 m in 16 cases, up to 12 m. All 224 remaining leaders still showed the edit when those cases were excluded, and the slowest means were 1.3–2.1 m. Eight groups had an unusually large sample step over 3 m. Omitting these too leaves the four initial mean gains at 59, 52, 61 and 64 m. No pair of groups came within 10 m in this comparison.

A same-leader refresh for a confined mover merits further testing. I would not rely on it to recover a two-minute deadlock or make a group advance after every edit.

### How much might the layouts be misleading us?

I checked spacing and position changes in the new Altis runs. In the history comparison two master groups came within 10 m of each other after 101 seconds. Removing those two left 169 m mean gain, 113 m for the slowest and 232 m for the leader. A few other runs had a horizontal step greater than 3 m between samples. I retained them in the primary tables and checked the result without them. The nearby-slot comparison still had one near-stall in 29, and still averaged 92 m. Neither the old-point counterexample nor the eastern Neochori interventions above contained such a step. Omitting these events leaves the original explanation plausible. It does not remove uncertainty about map placement, obstacle geometry or other units on a route.

## Can several soldiers take cover at once?

**Yes.** Ordinary COMBAT travel and an individual's accepted cover move use different paths. The earlier shared-pressure comparison sent the benchmark's simulated incoming cue to all six soldiers in the same frame, repeating it five times at two-second intervals. All 24 on each stock build chose a Direct Cover Hop. All six were physically approaching their goals together at peak in every group on both builds. All 24 per build reached a screened position, with median first screening near 2.5 seconds. First-ten-second exposed samples were 29.0% and 28.7%. In the short assigned moves it was again 24/24 on each build. The long assigned moves were 20/24 on each.

Physical success requires half a second continuously within 3 m of the first requested point and screened from all opponents by the benchmark's geometry check. I allow up to 1.5 s after the first task result, subject to the observation window. A "moving" event means the executor launched. Simultaneous travel here requires motion and more than 1 m/s of closure toward an active cover goal over the same two-sample interval. Exposed means at least one clear geometric line to the stance-adjusted point. This does not model the effect of smoke, hits, or survival. A soldier can reach protection and receive a subsequent task failure. In the old recovery arms none of 125 recorded orders coincided with an active cover task or movement claim at the time of issue.

### A separate loss between acceptance and travel

The [scheduled task](https://github.com/cedliang/bCombat/blob/6d6039c/addons/main/lib/task.sqf#L1599-L1614) checks whether a newer order has displaced the one seen at acceptance. A leader moving to cover can instantly turn a follower's formation plan into a leader plan. The same applies to a temporary formation leader and the people following him. The follower may still show MOVE but the [external-order veto](https://github.com/cedliang/bCombat/blob/6d6039c/addons/main/lib/movement.sqf#L316-L346) rejects launch. A real external order to the same point can present the same way. Removing that veto or accepting a point by coordinate alone is unsafe.

I compared the current candidate task with a disposable variation. A formation leader about to launch briefly waits only for direct local followers that already have a pending accepted cover launch. Waiting ends if those launches proceed, the task ends or the time budget is reached. Existing validation stays. I also rechecked current task, actor eligibility, stop, permissions and order immediately before starting the first hop or ordinary travel. This is local launch ordering. There is no planned squad manoeuvre, new scheduler or automatic reissue of a rejected command.

Six fresh missions per condition and arm, four fields per mission. In the first row one field requests followers only. In the staggered test the submission gap is one or five frames. The delayed case makes M1 or the followers yield for 0.10 s in two fields. Each arm has 426 accepted moves across 72 fields.

| Long moves | Current launches | Trial launches | Current physical successes | Trial physical successes |
|---|---:|---:|---:|---:|
| Different submission orders | 128/138 | 138/138 | 128/138 | 138/138 |
| Delayed tasks | 127/144 | 144/144 | 127/144 | 144/144 |
| Staggered submission | 141/144 | 144/144 | 140/144 | 143/144 |
| Total | **396/426** | **426/426** | **395/426** | **425/426** |

The two misses after launch stopped just outside the threshold at 3.015 and 3.016 m. I kept both. In the trial 46 waits were recorded. The longest was 0.23 s. Mean peak concurrent movement went from 5.50 to 5.92. Mean exposure in the first ten seconds went from 59.7% to 57.3%. Median time to screening among successes in the three rows changed by +0.05, +0.05 and −0.02 s. Distribution of admissions changes which actors contribute to this statistic. A deliberate 0.58 s delay exceeded the proposed 0.25 s wait budget and still lost 6/72 launches. Waiting on the overall leader alone also missed launches. I would keep a finite bound and a veto. I chose that budget for this experiment. The engine offers no assurance that the wait will suffice.

### Does the launch result survive ordinary cover choices?

I repeated the ordinary short, long, automated pressure and live contact arrangements in twelve fresh missions per arm. No synthetic delay was added. The denominator here is everyone initially present. These cases are separate from the timing stress test.

| Situation | Current physically screened | Trial physically screened | Current and trial mean exposed in first ten seconds |
|---|---:|---:|---:|
| Assigned short | 72/72 | 72/72 | 25.2% and 25.7% |
| Assigned long | 60/72 | 72/72 | 63.1% and 57.5% |
| Shared pressure with ordinary decisions | 72/72 | 72/72 | 32.9% and 26.1% |
| Live contact with ordinary decisions | 59/72 | 62/72 | 72.0% and 69.7% |

Under shared pressure all six travelled toward cover together at peak in 12/12 groups on both arms. Median first screening was 2.50 and 2.47 s. The per-mission exposure ranges overlapped considerably, 22.5–49.3% and 22.8–40.4%. In the live condition 70 and 71 soldiers respectively received a request. Exposure over the whole window was 37.5% and 37.1%. There is a clear mechanism for losing launches and a useful result for long moves. I see little evidence for a large general change to protection in a live encounter.

### A real order can also arrive too late for the first check

I queued a mission intervention on the next engine frame and acted only if execution had naturally yielded after the original validation and before travel. There was no added sleep to force that gap in this series. This is an adversarial timing probe. It measures what happens **given that window**, without estimating its prevalence.

- In the current ordinary travel path, a new personal MOVE was overwritten in 10/10 captured opportunities and STOP in 2/2. With the final check it was 0/6 and 0/1. The small STOP count matters.
- In the hop test the old code physically entered the original cover area within four seconds in 19/19 new MOVE cases and 6/6 STOP cases, even while the mission command could still be displayed. With the final check it was 0/22 and 0/7. Some units later moved or received native ATTACK. A veto prevents that particular launch. It does not freeze a unit.
- PATH and speed locks were also exercised. No sampled hop started under either lock in either arm. The wait on its own could still lose a late order. A leader given a matching personal point before validation also remains ambiguous. A second check cannot reveal provenance the engine fields do not expose.

My first candidate for a separate production fix would be to make final launch respect interruptions, then assess the small delay for already-pending followers. Both need the normal test suite, local and remote ownership transitions, cancellation during the wait, replacement orders, no late hop after STOP, and human timing checks. These disposable variations have no effect on the playtest build.

## Recommendations at the time of this trial

1. **Keep the recovery guard and the assignment protections.** An ATTACK plan can turn into a durable personal order. A group member with a genuine individual mission should be free to separate. Track the outlier, what owns the order and whether that soldier still progresses after a route change. A short-lived loose formation by itself is acceptable.
2. **Treat the approach as the opportunity to regain pace.** Try the F6 behaviour on open ground first. Its negative result in the larger street sample argues against enabling it generally. Its appeal is that it acts only on a follower who already belongs to the moving leader, with no new position and no recovery of its own to clean up. The variant limited to one request per pause is worth comparing if repeated requests are visible. Guard against ownership changes on the execution frame. Avoid using the group's number of moving soldiers as a target. The result should emerge from each person's own situation.
3. **Separate order preservation from pacing.** The late launch check has a specific mission-compatibility benefit. Give it its own fix and tests. A brief yield for already-pending cover tasks is a separate timing trial. The leader's return from a detour needs an independent solution that passes the indistinguishable-order counterexample. I would add both a leader and a worst-member measure to route-edit playtests. The movement trial cannot promise to fix that one.
4. **Treat a confined moving soldier as a distinct problem.** A soldier genuinely circling while others stand indefinitely is qualitatively different from choosing to move slowly in town. The relevant test is whether the other people resume useful movement and the affected member also recovers without losing orders. A solution that merely turns the leader loose can look fluid and make this worse. The separate test for a moving follower confined near a stationary leader is a more promising direction in town, with little evidence yet for the two-minute waits.

I would leave all experimental threshold values out of user settings at this stage. The evidence supports trying a pacing change. It does not justify a compulsory pace, a squad scheduler, forcing a member into a particular slot or replacing the engine's group path.

## What the first Windows scenarios tested

The four single-player missions in `bcombat-movement-scenarios.zip` used the original waypoint builds. Only the candidate could enable the stationary-follower trial during the countdown. The subsequent [frequency study](follow.md) broadened this comparison.

The comparison used restarts with the trial on and off in both orders, with master and CBA alone as separate controls. A refresh count of zero meant no exposure to the trial. The mission controls included camera selection with V and selecting a soldier with F7.
- **Open ground** is the first decision. Watch the overlap between bounds, whether anyone still appears to watch and how far the slowest member travels. At 66 seconds the waypoint turns east. The experiment should pick up some of master's rhythm and the leader should turn. A faster leader with a stranded member, uninterrupted sprinting or repeated visible restarts would count against it.
- **Neochori east** and **Lakka west** distinguish a sensible pause from a jam. Follow M2 in close view, then check the other five. If the leader is stopped the experiment can be silent. A 60 s wait with no progress, circling, or a follower walking back to a former point after the edit are useful failures. The waypoint turns at 200 s or when L gets within 55 m. Align replays at the edit if the first legs differ in length.
- **Contact and route edit** starts with a report. Judge believable response, exposure while trying to move, and whether the group can move and fight at the same time. At 75 s the opposition disappears and the route turns east. Watch L separately from the followers. If L goes north while five followers go east, note that explicitly. A new assignment, first fire and ATTACK are distinct events.
- In a normal Zeus mission, compare **the two original builds** on the same block, alternating a start on an open approach with direct placement between buildings. Use a fresh mission for each. Record behaviour and combat mode, placement, whether an individual received an order, which member was circling and the time of the last meaningful group progress. F6 has no effect there. These observations help separate mission placement and the impact of live opposition.

The original viewer read the `[bCombat movement]` lines in each restarted scenario separately. Its one-second samples can undercount tight circles.

The final four missions completed 16 dedicated checks across candidate, candidate with F6, control and CBA alone. The checks include key handlers, route edits, the recorded data and restoration of the original movement function. I compared the mission files in the PBOs with the editor sources and the server variants, and exercised the replay controls and importer with recorded data. A server has no human display. Windows rendering, camera feel, actual keyboard interactions and the quality of movement still require human judgement.

The diagnostic missions and their temporary changes supplied no performance or multiplayer safety guarantee. The original archive was `movement-evidence.zip`. For subsequent decisions see the [implementation record](../perceived_evidence.md#moving-leader-implementation-and-controls).

## Study accounting and exclusions

The movement study used master `25f808d` (main PBO SHA-256 `e5496dc9b7d06eeeca32d29b9464a45c1011372e99b378d0863556b23b491b76`) and guarded `6d6039c` (`fd85dcf3fae772d4650953d4cc4944c41a36aec4676fbe8f0c290fa5a4096612`). L and M1–M5 retain creation order. Firing, assignments and ATTACK labels cannot establish who personally saw an opponent. Scoring geometry is separate from the inputs to bCombat. The descriptive intervals use 5,000 resamples of mission differences with seed 4141, or whole mission pairs for the complementary-lane replication.

The original parser audit covered 974 reports. It counted 963 harness passes and 11 failed pilots, with no skips or parser-detected script errors. These totals include 73 earlier reports, 897 current reports in the recording sets and four early grid failures. The usual Linux pre-mission content warning was present. A successful setup could still yield unsuitable evidence.

- Four open pilots hit an unsupported branch in the instrumentation for legacy recovery. All four were rerun. Three movement pilots failed to produce reliable target motion.
- A single-wall arrangement leaked prior knowledge in 3/192 fields and was discarded as a whole. The replacement held the target behind a separate screen. One independent gaze control had prior knowledge before the cue. The whole file was excluded and an identical fresh run passed the precondition.
- A launch run supplied 160 samples against a minimum of 161 and was replaced by one with 162. Both near misses just beyond 3 m in retained runs remained failures.
- The first playable town check could reach the point before the edit. The final scenario turns on time or within 55 m, whichever comes first. Six monitor failures compared an integer HUD clock with fractional simulation time. Checking those clocks separately resolved the monitor problem. All 16 final scenario checks passed.
- In the final town comparison, keep the 3 m placement test separate from whether the reported plan matched the engine-accepted point within 2 m. The engine shifted 16 requested east points. Both the full and placement-qualified outcomes are reported above.

## Three separate ideas in bCombat's movement history

The oldest available commit, [9cfe67c](https://github.com/cedliang/bCombat/commit/9cfe67c1fb18865d9093abb116bbc48279f16a4c) from December 2013, already has separate recall and travel controls. Its [changelog](https://github.com/cedliang/bCombat/blob/9cfe67c/changelog.txt) credits an improvement to Tighten Formation to v0.14. The original introduction predates this checkout’s available history. We have a statement of purpose and working code. We do not have an account of every problem the author hoped to cure.

- **Tighten Formation** was a recall. The [shipped configuration](https://github.com/cedliang/bCombat/blob/9cfe67c/config.sqf#L197-L203) enabled it at 50 m and warned that the player’s ADVANCE command could break. The fallback in bcombat.sqf was off if that variable was missing. The [function](https://github.com/cedliang/bCombat/blob/9cfe67c/lib/common.sqf#L663-L697) checked an eligible subordinate’s distance to its expected destination. It issued doFollow on the leader. It required a formation plan and an empty command or MOVE. The threshold did not measure distance to the leader, progress or time spent stuck. A tight orbit only a few metres from the expected point would never trip that threshold.
- **Fast Move** explicitly targeted combat travel, allowing individuals to leave formation. The later [v0.18 implementation](https://github.com/cedliang/bCombat/blob/f3bba05/lib/common.sqf#L1019-L1086) used a nearby contact, a distant destination, a randomized offset and a personal movement order. The historical description and the actual range checks differ. [v0.18](https://github.com/cedliang/bCombat/blob/f3bba05/bcombat.sqf#L250-L294) also changed the group speed mode. These choices could affect the original experience. Today's similarly named function releases an expired bCombat prone stance.
- **Unstuck** had its own code. The short-range version in the preceding link already existed independently of the recall. [e7cef28](https://github.com/cedliang/bCombat/commit/e7cef286d21bb95b63eff5e8cb50cefb5c2e5d97), 15 February 2015, added the recognizable long-distance branch that could repeat a leader's point or have a member follow another. Its comment labels the block as recovery. A fluid group advance can be a consequence even when the author has described the intervention as recovery.

The comments in that [2013 function](https://github.com/cedliang/bCombat/blob/9cfe67c/lib/common.sqf#L656-L695) are revealing. They contain inactive alternatives based on distance to the formation leader, a stationary unit moving to that leader and refreshing an existing engine destination. These show that such ideas were considered. They were commented out in the earliest available checkout. The active threshold used the distance to the unit’s own expected point.

### What the author says about pace

There is stronger evidence for the intended feel in the [old changelog](https://github.com/cedliang/bCombat/blob/9cfe67c/changelog.txt#L36-L108). The v0.12 entries describe restraining AI leaders to keep them from rushing and speeding up the subordinates of player leaders. The v0.13 entry says the leader restraint was softened. The v0.14 entries discuss keeping Fast Move in check when no enemy is nearby and reducing bunching at destinations. They separately describe improving Tighten Formation for AI groups. That is consistent with the author deliberately trading movement against the chance to fight. It offers no claim that standing still improves Arma’s vision model.

**They did coexist.** Fast Move was off in the first checked-in configuration, with an exception for player-led groups in the caller. [v0.16 final](https://github.com/cedliang/bCombat/blob/b7710df/config.sqf) enabled *both* features, with a 55 m recall. In that [implementation](https://github.com/cedliang/bCombat/blob/b7710df/lib/common.sqf) Fast Move could give an individual his own move derived from a formation leader’s destination. The recall expected a soldier still under formation control. It could help a lagging follower and still miss precisely the soldier who had gone off on a personal order. Coexistence makes the idea of complementary intentions plausible. It cannot prove a specific repair strategy.

By [6e4f289](https://github.com/cedliang/bCombat/commit/6e4f289dae666997667a96afadc46503d6de9ddb), 4 October 2014, the recall changed from enabled at 55 m to disabled at 50 m. Fast Move changed to off in the same configuration diff, and was still off for ordinary AI groups in the February 2015 configuration. The recall’s origin therefore cannot have been a response to the later long-range replay. A broader concern about isolated followers is entirely consistent with the code. The surviving evidence does not tell us why it was disabled.

[131beff](https://github.com/cedliang/bCombat/commit/131beff12c9532b539bb9b4be32fbfc0b8085d4e), 8 December 2026, removed the default-off CBA controls and function. In its [parent](https://github.com/cedliang/bCombat/blob/3a24c4d72a2b46d80e5060cbd065562909a96caa/addons/main/lib/movement.sqf) the recall also checked movement permission and ownership, excluded actors who were their own formation leader, cleared watch and used a hand-back target. This is the version tested in the disposable missions. The [old maintenance branch](https://github.com/cedliang/bCombat/blob/3a24c4d72a2b46d80e5060cbd065562909a96caa/addons/main/lib/maintenance.sqf#L163-L171) placed it after Fast Move in the same eligible window. The 25 m cover hand-back limit is a different use of distance.

One later change is directly relevant to any proposed recall. [c967f28](https://github.com/cedliang/bCombat/commit/c967f28) records why maintenance skips a just-released leader. In the same frame, the engine could still show an unplanned destination. Recovery then gave a self-follow and erased the resumed personal order. The release test for that order is a reason to preserve the protection when addressing group waypoint edits.

For a local audit, run the following in a checkout with the repository history.

~~~sh
git show 9cfe67c:config.sqf
git show 9cfe67c:lib/common.sqf
git show 9cfe67c:unit.sqf
git show 9cfe67c:changelog.txt
git show b7710df:config.sqf
git show b7710df:lib/common.sqf
git show 6e4f289 -- config.sqf
git show e7cef28 -- bcombat.sqf
git show 131beff -- addons/main
git show 25f808d:addons/main/lib/maintenance.sqf
git show 6d6039c:addons/main/lib/maintenance.sqf
~~~
