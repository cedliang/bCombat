# Native ATTACK and individual movement

20 December 2026 · Research contributor · [Replay and measurement definitions](probes/attack_authority_openai/README.md) · [Engine record](engine_builds/2.22.154089.md) · [Decision under review](../decision_roadmap.md#attack-as-an-objective)

## Decision for the coordinator

**Keep native ATTACK. Give a soldier a bounded way to keep a useful opening, and recognise when the body has already left.** No tested switch gave bCombat reliable individual travel, stationary use, effective engagement and safe return together. There is enough evidence to reject routine removal and to change how we think about ownership. There is insufficient evidence to ship any of these controls.

- The engine can give an AI-led YELLOW group a small attacking element. In three unloaded fights two members left their original formation relationship on the same sample with the same assignment. RED also supports independent attacks, including by the leader with group attack disabled. The two modes deserve different controls.
- Positive scripted **doFire alone** can induce ATTACK in RED even with TARGET disabled. Treat it as a possible movement decision. Changing the Auto-Targeting setting alone will miss this path. The ordinary YELLOW incidents do not require bCombat.
- ATTACK helped soldiers move around a new obstruction and find a view again. It sometimes carried a shooter away from shelter to land a hit. The engine could also acquire, fire and respond when a view reopened without displaying ATTACK. Suppressive opportunities remained.
- On the pinned build, 40 of 101 holds observed under ATTACK moved over 3 m with the STOP still owned. The 101 came from 410 holding events in 24 baseline fights during the first 80 seconds. Three of the 40 displacements were YELLOW. The count is clustered and scenario-specific. The cleanest intervention nearly fixed this in a controlled wall case and almost eliminated the soldier's view at the same time.
- Return is a separate architectural limit. The same hand-back that removed four otherwise stranded stops erased four newer personal Moves and four newer Stops. The command and destination failed to reveal the Move while it mattered. This is a concrete compatibility cost of today's policy.

Do not generalise this to all gameplay or count each soldier as an independent replication. All observed fights were server-owned VR. No human playtest took place. The prototypes were isolated mission interventions.

## Scope and evidence

Fetched and verified `origin/codex/cover_reassessment` at `ceb886e9e97ce8be49ad704b229d7687ddd8e11e`. The addon diff to `7094277` was empty. Two HC fixture files differ. The HEMTT build and the mounted main PBO shared SHA-256 `8fd7c1d42aa46dc74c8117f7fb223bb758ee6215247c795cb234f6be9d53fa94`. Linux x64 Arma 3 2.22.154089 Stable, HEMTT 1.22.0, CBA 3.20.0.261124 and bCombat 1.28 where loaded. This is the experimental reassessment build, not its parent or the released build.

I first asked whether detachment was spontaneous, triggered by assignment, or just a false inference from the plan. Then I separated pre-contact restrictions, live cancellation and physical restraint. For a meaningful candidate I looked for half as many displaced holds or ten percentage points more arrivals, with useful participation, pursuit and order compliance preserved. A concealed order loss is material regardless of frequency. The experiment stopped before a gameplay build.

The [launcher](probes/attack_authority_openai/launch.py) used the repository's dedicated harness and isolated mission overrides. **192 fresh probe missions** completed without harness script diagnostics. There were 22 calibration or superseded starts, 70 measured unloaded missions, 16 controlled loaded missions and 84 field missions. The standard A/A and regression runs are additional. Exact injected files and parameters are archived by set. No prior ignored evidence was assumed. The maintainer's six holds motivated the study and are outside every denominator here.

## Two ways into ATTACK

### Native group behaviour

[Team probe](probes/attack_authority_openai/team.sqf), set `18a3d74a8f`. Four fresh 45 s missions per duty, eight rotated lanes per mission, no CBA, bCombat, scripted reveal, targeting or firing. AI-led AWARE west riflemen against three live but invulnerable riflemen 120 m north. Damage and fleeing off. The columns count missions with any ATTACK, followed by distinct affected soldiers across both duties.

| Condition | Editable MOVE /4 | No waypoint /4 | Soldiers |
| --- | ---: | ---: | ---: |
| YELLOW, 12 west | 2 | 1 | 6/96 |
| Same, only one opponent | 0 | 0 | 0/96 |
| Same, four west | 0 | 1 | 1/32 |
| Same, W1 stopped | 2 | 0 | 4/96 |
| Same, leader TARGET disabled | 1 | 2 | 12/96 |
| Same, followers' TARGET disabled | 0 | 0 | 0/96 |
| Same, group enableAttack false | 0 | 0 | 0/96 |
| RED, 12 west | 4 | 4 | 51/96 |

In ordinary YELLOW, W1 paired with W2 once and W10 twice at 8.78–9.48 s. Both read individual and group YELLOW, with formationLeader W1, the same assignedTarget and the same getAttackTarget. In the routed case ending in `-4` both reached about 24 m north of origin. In `-8` both finished near their start. All eight RED leaders displayed ATTACK. None of the six ordinary YELLOW attackers was the group leader. Group dispatch is a strong explanation for the simultaneous pairs. These observations cannot identify the internal planner, a universal strength threshold or a command's human author.

All 96 soldiers fired in ordinary YELLOW, group-off YELLOW and follower-locked YELLOW, respectively 3,804, 3,694 and 4,186 shots. An assignment shortage need not mean a sight or trigger shortage. The dynamic is sensitive to the scene. The separate 90 m cause probe also produced YELLOW ATTACK with one opponent. A separated member, a private Stop, a MOVE and a HOLD approach were all compatible with RED ATTACK. A HOLD approach does not test routine defence of an occupied post.

### Permissions, issuance and timing

[Two-man probe](probes/attack_authority_openai/probe.sqf), `1a79cebf02` and `81e293cf6d`. Pinned leader, exposed follower, COMBAT, one harmless target. Three fresh missions per condition. Early flags precede knowledge. Late interventions at 6 s sometimes preceded ATTACK itself. Never interpret all three as attempted cancellations. The first table compares ATTACK observed between 6 and 16 s and total follower shots in that interval.

| RED condition | Early ATTACK /3 | Early shots | Late ATTACK /3 | Late shots |
| --- | ---: | ---: | ---: | ---: |
| Unchanged | 3 | 44 | 3 | 44 |
| Group off | 1 | 43 | 2 | 42 |
| TARGET disabled | 0 | 42 | 3 | 43 |
| AUTOTARGET disabled | 3 | 43 | 3 | 34 |
| Both disabled | 0 | 0 | 2 | 21 |
| AUTOCOMBAT disabled | 2 | 45 | 2 | 42 |
| PATH disabled | 1 | 43 | 3 | 42 |
| MOVE disabled | 3 | 44 | 3 | 42 |

Both targeting features off before acquisition left no focus or firing in the window, then 23 shots after unlocking over the next six seconds. TARGET alone preserved focus without assignment. PATH and MOVE can withhold locomotion while ATTACK and shooting continue. AUTOCOMBAT here starts from COMBAT. This cannot settle escalation from AWARE. Disabling FSM before contact still allowed ATTACK in two of three. These are poor cancellation primitives. In the first group-off pilot the follower never attacked but the leader did. The repeats caught the follower exception.

In the sharper induction test both soldiers started with TARGET disabled. With no script command, zero of three RED followers attacked. After doTarget, doFire or the watch/target/fire sequence, **3/3 attacked in each lane**. A watch on the object, a position watch, clearing watch and doSuppressiveFire each yielded 0/3. All eight YELLOW lanes gave 0/3 here, including doFire and doTarget, which still established assignments. A separate natural-acquisition YELLOW comparison also gave no attack in the short window. Do not substitute doSuppressiveFire for bCombat's suppressFor based on this test.

Individual RED inside group YELLOW produced ATTACK in 3/3 at 6–16 s. The reciprocal setup reverted to RED in the sampled RED group. BLUE also changed. Check the live mode. A later YELLOW order applied to a confirmed attacker left it attacking in four of four wall tests. No general cancellation follows from changing a mode.

### What the addon adds

I found no production group attack toggle or explicit attack order. The [fire task](../../addons/main/lib/task.sqf) uses gaze, guarded assignment and then direct fire. The normal targeting thresholds are 100 m in YELLOW and 250 m in RED. An ordinary fire task can disable AUTOTARGET. [Standalone suppression](../../addons/main/lib/suppression.sqf) can target an unassigned visible contact before suppressFor. [Initiative](../../addons/main/lib/initiative.sqf) can give a stalled RED leader a target after a failed opportunity, conditional on attackEnabled. No such hand-back issue was recorded in the main comparison. [Perception](../../addons/main/lib/geometry.sqf), [hearing](../../addons/main/lib/hearing.sqf), [pursuit](../../addons/main/lib/maintenance.sqf) and formation changes can affect knowledge, behaviour, separation and hence opportunities. The ablation does not identify each indirect contribution.

Two claims need qualification. The [setting description](../../addons/main/config.sqf) is too categorical about YELLOW holding formation. The comment near initiative hand-back assumes that disabling TARGET ends the attack plan. I would change both descriptions in the next implementation record. The evidence allows a lost plan, a surviving ATTACK and a later reactivation. None implies the others.

## What engagement buys

[Screen probe](probes/attack_authority_openai/screen.sqf), `a520ecab00`. Four fresh missions, pinned RED leader and three followers per lane. All 12 followers per row had personal sight before closure and a blocked eye line on the first poll with the wall. After 12 s, a 20 m wide concrete screen cut the line. At 36 s it disappeared. At 46 s the target died. Count a renewed eye line with fresh personal sight from 14–36 s, before removal. The early treatments apply before the contact, across the group.

| Lane | Ever ATTACK | Shots before / during / after wall | Regained behind wall | Saw after removal |
| --- | ---: | ---: | ---: | ---: |
| RED unchanged | 9/12 | 204 / 107 / 90 | 7/12 | 12/12 |
| Group attack disabled | 0/12 | 204 / 43 / 73 | 0/12 | 10/12 |
| TARGET disabled | 0/12 | 220 / 39 / 92 | 0/12 | 9/12 |
| Individual YELLOW in RED | 0/12 | 219 / 47 / 97 | 0/12 | 10/12 |

The three prevention controls showed essentially no net displacement during occlusion. In ordinary RED, 1, 2, 1 and 3 members regained a view in the four fights. Mean range actually **increased** by 3.5 m. The benefit was autonomous search around an obstacle. Some soldiers went a long way backwards. Shots while screened include blind fire. In the separate moving YELLOW lane W1 recovered a view in 4/4 without ATTACK while following a MOVE. Other authorities can deliver this outcome.

Changing one confirmed attacker's permissions at the wall was different. W1 still attacked at the end in 4/4 after late group off, 4/4 after individual YELLOW, and 4/4 after disabling TARGET and clearing watch. In the last case the assignment was absent and focus remained in all four. The body moved about 21 m on average. Evidence of a target, absence of assignment, the ATTACK command and the point being pursued are distinct readings.

This agrees with the [knowledge study](engine_knowledge.md). A group report or drifting point can justify caution without establishing a personal line. Preserve the engine's ability to seek another view. bCombat already has contact confirmation, pursuit on lost sight, returns, suppressive bursts, rises and short walks. Pursuit needs evidence and a permissible duty. Its ability to replace independent attack searches was not demonstrated. Losing assignments and locking out voluntary openings can actively weaken those substitutes.

## Execution under cover ownership

### Where the commands go

[Owner inventory](../command_ownership.md) · [Travel](../../addons/main/lib/task.sqf) · [Hop](../../addons/main/lib/hop.sqf) · [Owner](../../addons/main/lib/owner.sqf)

1. Cover can beat Stay, Continue or Press on a perceived threat different from the current assignment. Hard permissions and task admission still stand. The [reassessment](../plans/cover_reassessment.md) excludes native attack at its discretionary extension, so it cannot cure a departure before expiry.
2. First issue takes the claim. Ordinary reactive travel disables TARGET and AUTOTARGET and clears watch. Under ATTACK the executor uses gaze and moveTo. An ordinary doMove can switch after ATTACK begins. A hop additionally borrows PATH and MOVE and can issue the follow-on leg or STOP before restoring features. The controller bounds retries, classifies displacement and sometimes permits one fresh reactive choice.
3. The arrival doStop can be buried. A held command survives the end of its task. The [fire pause correction](../plans/fire_pause_ownership.md) lets a stationary visible STOP supply engagement timing without taking speed. A voluntary rise under ATTACK avoids the normal movement pause and assignment. Ordinary reactive fire can still pause physically. A release can issue doFollow or replay a private Move while the old attack is on top.
4. The [interrupted peek rule](../plans/peek_ownership.md) can retire a known spent step. It does not grant the right to identify an unseen later order. Nor is a spent point sufficient proof that the body will rejoin. The [movement study](movement_semantics.md) already found a successful wall detour and an unsuccessful attack leg both initially losing distance.

History matters. `09cbe3d` removed a recurring urban group-level override. `9fd3013` protected buried STOP cleanup, `31ba511` introduced ATTACK travel coexistence and `8d2c66a`, `e159bbf` and `859f10b` refined failure and retry. The [earlier travel comparison](attack_launch.md) investigated a launch revision. Its equal primary totals cannot decide whether the attack should exist.

### Three instructive field traces

The viewer uses set `fb04f159e3`, W0 for the initial leader. Geometry is independent of the decision. The order log, actual poll and final outcome are different evidence.

- **19, W1, YELLOW, damage.** At 5.721 s incoming fire from E1 produced a 61.02 cover choice over Press 0. Admitted over a fire task. A 4.21 m hop claimed at 5.754. At 6.084 ATTACK arrived with all four hop features disabled, assignment E2 and focus E3. W2 changed to ATTACK on the same frame. At 8.205 the soldier held, 0.88 m from the goal. The next poll screened all living opponents. ATTACK returned at 11.094. W1 displaced 8.28 m from the hold before STOP resurfaced at 16.407 and hand-back followed at 16.905 for threat loss. Opponents also died. Peak displacement before release was 8.88 m. The trip succeeded and the body then left while still owned. The value of remaining is uncertain.
- **12, W7, RED, damage.** An incoming trip under ATTACK claimed at 19.184, 21.31 m out. A moveTo reissue was logged at 21.275. From 21.507 to 26.251 the reported point matched within 0.2 m at every poll while actual error rose from 22.12 to 36.81 m. At 25.026 the soldier was open to two opponents. Timeout and doFollow at 37.301, about 21.83 m away.
- **6, W2, RED, route.** With a matching point the body went from 5.56 to 15.17 m away in 5.48 s. A later reissue and turn ended in a hold at 45.381, still 2.76 m short. E1 had an open line on the preceding poll. The other two opponents were screened. In the two baseline arms four trips lost at least 5 m during a continuously sampled goal match under ATTACK. Two arrived, one timed out, one remained censored at 80 s. A tighter distance-only abort would discard successes.

### Controlled offers and a physical stop

[Trip probe](probes/attack_authority_openai/trip.sqf), `d607e591cd`. Four 53 s missions per condition with eight rotated actors per mission. Scripted offers bypass search and command stimuli intentionally include doFire. All 128 offers were admitted and claimed. This is a mechanism test.

- All eight default offers in the two initially RED lanes already showed ATTACK. Four long issues used moveTo and four short issues hopped. All arrived. In the initially ordinary 8 m lane with hops off, all four started doMove and saw ATTACK during ordinary movement. With hops available all four saw it during the hop. All eight arrived. In the 20 m lane with hops available three of four timed out. Each of those three first sampled ATTACK **after** the travel window. The stimulus itself can change focus before changing the command.
- Across all eight lanes, default, hops off, temporary individual YELLOW during ownership and temporary stop respectively recorded 29, 30, 29 and 31 arrivals of 32. Visits within 2 m were 28, 28, 29 and 29. In `d607e591cd-1`, W2, ATTACK overlapped return fire and a peek stance during a hold with 8.29 m drift. No proof that commanding a pose made a useful opening.
- Restrict to the four later engagement lanes per mission on the hop-enabled arms. All 16 per arm showed owned STOP at the stimulus. Half used a low barrier with a fire request. The six-second stop was allowed below 1 m/s during an ATTACK over an owned STOP. The individual mode test yielded the same departure count as baseline. In these lanes the stimulus explicitly sets RED and can undo a prior mode request.

| Late engagement, 16 assignments | Over 3 m under ATTACK | Mean fraction screened, 21–27 s | Mean fraction personally seeing, 21–27 s | Primary shots from offer to cutoff |
| --- | ---: | ---: | ---: | ---: |
| Default | 12 | 23% | 69% | 231 |
| Individual YELLOW during claim | 12 | 25% | 67% | 237 |
| Temporary stop | 1 | 89% | 6% | 142 |

The stop is an existence proof for physical control under a continuing command. It also changes permissions. The [movement predicate](../../addons/main/lib/predicates.sqf) treats stopped as a veto, so it can block another defence, an opening or hand-back. It is a poor general controller. The trial restores the flag on exit and can restart during a brief interruption. A mission setting an identical flag while borrowed cannot be distinguished by its final value.

## Common field comparison

[Mission](probes/attack_authority_openai/field.sqf) · [Interventions](probes/attack_authority_openai/control.sqf) · [Reader](probes/attack_authority_openai/measure.py) · `fb04f159e3` and `7ebf6cef66`

One 130 s fight per fresh mission, three per cell, 12 west riflemen in the lower [departures](cover_departures.md) layout. AWARE, ordinary sight and live exchange, no scripted recognition or fire. Only west in scope, full detail, direct hops, initiative, assignment, pursuit and Halt enabled, Contact off. Each run logs settings. Route has an editable MOVE 510 m north, three fixed opponents at 120 m and no damage. Free has no waypoint, damage on and an additional mobile rifleman ordered down the right flank. Fleeing off. Duty, extra opposition and damage change together. Compare arms **within** each panel. Claims and soldiers share the same fight. No matched trajectories or population estimates.

A and A′ are independent sets of runs on the same pinned gameplay. Excl excludes both sides from bCombat with CBA and the danger override still loaded. Off disables group attack before contact. Omit suppresses positive bCombat doTarget and doFire calls. Strip adds TARGET disabled on all west actors before acquisition. Brake uses the controlled temporary stop. Every loaded arm includes the same observer. Group off was run separately. The main cells rotated launch order. Shared worker limits admitted batches, including overlap with verification. Per-frame command change records and 0.25 s samples are complementary. No latency inference from host time.

All numbers through 80 s. Each row covers **three missions** and 36 west assignments. Sums except the last two distances. ATK is soldier-seconds. Arrivals include controller successes even if the actor never passed within 2 m. Drift counts >3 m under simultaneous ATTACK and owned STOP, divided by holds with that overlap. Hits are unique primary rounds linked to opposing impact. Protected hits screen at least two torso rays from the recipient at the shot. Contributors are distinct linked shooters per mission. Joint time requires two screened rays and corroborated personal sight of the same opponent. Open pauses are below 0.5 m/s and fully open to at least one opponent. North is mean net metres per initial soldier. Gap is mean distance to the leader over live time, averaged across missions. See `missions.csv` for individual trials, surviving time, full screens, suppression and orders.

### Sustained opposition on the route

| Mode | Arm | ATK s | Arrived / claimed | Drift / overlap | Hits out / in | Protected hits / contributors | Joint / open pause s | North / gap m |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| YELLOW | A | 0 | 72/87 | 0/0 | 59/150 | 1/21 | 80/484 | 11.5/23.7 |
| | A′ | 192 | 70/91 | 2/5 | 110/176 | 11/27 | 127/646 | 17.4/39.5 |
| | Excl | 287 | — | — | 545/58 | 14/36 | 71/2182 | 46.8/38.5 |
| | Off | 0 | 75/95 | 0/0 | 81/156 | 15/18 | 119/508 | 10.3/26.1 |
| | Omit | 3 | 77/106 | 0/1 | 40/153 | 4/13 | 107/617 | 10.8/26.4 |
| | Strip | 0 | 72/96 | 0/0 | 42/166 | 4/17 | 143/585 | 10.9/27.3 |
| | Brake | 0 | 74/95 | 0/0 | 69/130 | 18/21 | 108/555 | 15.9/35.3 |
| RED | A | 863 | 76/97 | 15/32 | 68/144 | 2/21 | 68/653 | 12.4/33.2 |
| | A′ | 794 | 77/98 | 11/29 | 80/181 | 3/19 | 67/748 | 14.9/35.7 |
| | Excl | 1423 | — | — | 464/103 | 22/34 | 94/2156 | 31.9/29.3 |
| | Off | 704 | 85/101 | 12/35 | 105/152 | 26/17 | 96/600 | 9.5/28.4 |
| | Omit | 707 | 62/87 | 9/14 | 131/216 | 10/23 | 70/875 | 15.9/31.0 |
| | Strip | 0 | 76/94 | 0/0 | 23/131 | 1/17 | 121/563 | 11.2/38.4 |
| | Brake | 885 | 87/105 | 11/37 | 54/184 | 2/20 | 79/642 | 11.6/27.3 |

### Damage enabled, initially free

| Mode | Arm | ATK s | Arrived / claimed | Drift / overlap | Hits out / in | Protected hits / contributors | Joint / open pause s | North / gap m | Deaths west / east |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| YELLOW | A | 115 | 35/50 | 1/1 | 43/31 | 8/17 | 53/379 | 10.8/19.0 | 8/12 |
| | A′ | 15 | 25/27 | 0/2 | 29/10 | 2/18 | 26/316 | 7.0/18.6 | 1/12 |
| | Excl | 0 | — | — | 34/0 | 0/21 | 7/275 | 0.2/19.4 | 0/12 |
| | Off | 0 | 20/28 | 0/0 | 31/13 | 1/17 | 24/278 | 8.3/19.3 | 2/12 |
| | Omit | 40 | 42/59 | 0/0 | 31/23 | 3/20 | 65/375 | 10.1/18.1 | 10/10 |
| | Strip | 0 | 44/67 | 0/0 | 17/51 | 3/10 | 88/486 | 4.3/21.5 | 19/4 |
| | Brake | 75 | 29/34 | 0/1 | 32/14 | 3/20 | 42/295 | 10.6/21.5 | 3/12 |
| RED | A | 257 | 28/39 | 3/13 | 35/11 | 3/16 | 31/301 | 2.1/18.6 | 7/10 |
| | A′ | 538 | 41/56 | 8/19 | 38/31 | 3/18 | 41/402 | 8.9/18.8 | 6/12 |
| | Excl | 51 | — | — | 32/16 | 1/16 | 7/362 | 5.2/18.5 | 5/12 |
| | Off | 341 | 36/52 | 2/11 | 32/37 | 2/16 | 67/311 | 5.1/18.0 | 10/9 |
| | Omit | 281 | 49/63 | 3/13 | 26/36 | 4/13 | 92/326 | 10.6/19.5 | 13/9 |
| | Strip | 0 | 38/46 | 0/0 | 33/15 | 3/17 | 87/525 | 6.3/19.2 | 5/11 |
| | Brake | 624 | 34/60 | 4/14 | 24/45 | 2/12 | 42/401 | 6.7/19.2 | 17/9 |

### Consequences and contrary evidence

**Baseline frequency.** RED showed 121 onsets among 101 distinct soldier assignments in 12/12 fights, 2,451 of 10,863 live seconds. YELLOW showed 13 onsets among ten assignments in 4/12 fights, 322 of 11,111 live seconds. Eight RED onsets and no YELLOW onset involved the current group leader. A positive direct fire issue occurred in the preceding two seconds on 57 RED and four YELLOW onsets. A fire task was active on 74 and three respectively. Seeing an opponent can cause both actions. The induction test proves capacity to cause an attack. The field omission arm had 45 starts versus 62 and 72, but simultaneous changes in firing, assignments and survival preclude estimating an attributable fraction. The addon cannot simply be said to increase attack duration. In RED with a route it was below Excl, and in free fights it was above Excl.

**Decision to travel.** A and A′ recorded 1,960 comparisons, 531 cover winners, 546 requests and admissions, 545 claims and 424 controller arrivals. These populations overlap. Explicit and maintenance paths and continuing decisions prevent a one-to-one funnel. Of 123 already attacking at claim, 94 arrived and 78 visited within 2 m. The 76 starting by hop yielded 67 arrivals, the 47 by moveTo yielded 27. Different distance and eligibility prevent ranking the methods. Of the other 422 claims, 330 arrived. Two acquired ATTACK during a direct hop and both arrived. No new ATTACK was captured on an initially ordinary doMove in these baseline fights. The controlled lane supplies that transition. Among already attacking claims there were 12 timeouts, four classified drags, five deaths, three fire preemptions, one replacement and four censored. Among others there were 34 timeouts. The classifier catches a subset. A timeout alone does not attribute the failure.

**Service during the hold.** RED had 37 displacements across 28 soldier assignments in 11 fights. YELLOW had three in two fights. Of 101 overlapping holds, 80 started under ATTACK and 21 acquired it later. Displacements were 32 and eight respectively. Of 44 holds displaced under ownership overall, 40 crossed the threshold while ATTACK was visible. A fire task overlapped ATTACK in 25 of those 40 and a peek stance in eight. Across both modes an assignment and a different non-null focus coexisted under ATTACK for about 105 soldier-seconds. The measurements establish overlap within a hold, not that a posture change moved the soldier. During simultaneous ownership and ATTACK, 207 primary shots gave 32 linked rounds, nine after moving over 3 m and **none** screening even two points from the recipient. All 32 were RED. Protection from a different shooter remains possible. Across all activity ATTACK accounted for 109/221 linked RED rounds and 14/241 YELLOW. This is selected opportunity, not a causal effect of the command.

**Removal works at a high price.** The failed pilot disabled TARGET, group attack and auto-assignment. It still recorded 428 ATTACK polls in 24 s across the RED squad while 30 doFire issues remained. Strip instead removed both positive calls and kept TARGET disabled. In 12 fights no west ATTACK was recorded in the per-frame checks, at polls or after the measurement cutoff. Sampled assignment time was also zero. The engine still supplied a focus for 7,614 soldier-seconds and 991 primary shots. Observers counted 411 outgoing near-pass callbacks and 250 suppressFor issue markers, versus 541/618 callbacks and 242/179 markers on A/A′. Suppression opportunities survived. No test establishes deliberate covering of a teammate.

Strip's RED route shots fell to 223 versus 376/458 on A/A′. Just seven, eight and eight linked rounds in the three fights. It gained screened sight with less open pausing. Free RED survival looked favourable. Free YELLOW lost six, six and seven soldiers, even though baseline ATTACK was scarce. Opposed time itself differed substantially as targets died. Losing assignment, direct fire and TARGET-dependent openings and changing suppression can dominate whatever the missing attack bought. The recipe is a verified extreme in these scenes. It cannot isolate the cost of attack motion.

**Group off is interesting but incomplete.** No observed YELLOW ATTACK in six fights, yet the unchanged YELLOW route panel itself had five missions without one. RED still gave 47 starts over six fights. The 26 protected RED route links warrant a look, alongside only 17 contributors, reduced north gain and 12 displaced holds. Off changes native group choices and the initiative permission. It need not be the mechanism behind the extra hits. Omit kept high RED route output with more incoming hits and open time. Excl's extraordinary volume from the open, sometimes with excellent results against fixed riflemen, is a useful warning against optimising shelter alone. It changes almost every decision system.

**The brake's controlled effect weakened in combat.** Across 12 encounters 68 starts had matching releases, longest about 6.03 s. No final brake flag. In RED route, overlap departures fell from 26/61 pooled to 11/37. In free RED it lost 17 soldiers and recorded 34/60 arrivals against 69/95 pooled. In YELLOW route it never activated yet produced 18 protected links. Variation with no intervention can look like a win. No general gain clears the adoption bar.

## Returning to the right duty

At 80 s the field script chose a living stopped follower if possible, otherwise a living follower, for a private Move. At 90 s it edited the group waypoint or added one. Opponents were withdrawn at 96 s. Among surviving recipients and continuing leaders, the following counts give a matching plan within 2 m and separately over 10 m net progress by 130 s. Recipient and leader can differ between runs. Finishing on a plan is weaker than completing an order.

| Arm | Private plan / progress / eligible | Leader plan / progress / eligible | Living final STOPs |
| --- | ---: | ---: | ---: |
| A | 10/10/12 | 12/12/12 | 2 |
| A′ | 12/12/12 | 11/11/12 | 4 |
| Excl | 11/11/12 | 12/11/12 | 0 |
| Off | 12/12/12 | 11/11/11 | 2 |
| Omit | 12/12/12 | 11/11/12 | 1 |
| Strip | 11/11/11 | 11/11/11 | 0 |
| Brake | 10/10/12 | 11/11/12 | 1 |

A final STOP can be newly owned. There were no living final engine stopped flags. The diagnostic brake does not prove safe restoration. It can conceal a script's identical stop and delay responses.

**A hand-back can erase the private order.** In `d607e591cd-5`, W0, a delayed arrival logged doStop at 26.098. A personal Move at 27.032 was hidden under ATTACK. Threat loss triggered doFollow at 32.107. The command cleared at 37.975 after target death. The actor gained 5.53 m, with no surviving private plan. The other 31/32 scripted private recipients ended on the intended point in their plans with over 10 m gain, including all eight braked cases.

An unloaded counterfactual resolves this mechanism. Set `e3206211c4` used four missions of eight groups. STOP preceded RED engagement. All 32 subjects continuously sampled ATTACK across the 12 s order and possible 17 s hand-back until death at 23 s. No poll revealed the private goal during that interval. At 39 s the outcomes were as follows.

| New command underneath | Leave alone | Add doFollow leader |
| --- | --- | --- |
| None | 4/4 STOP | 4/4 empty |
| Private doMove | 4/4 MOVE on goal, 26–34 m gained | 4/4 empty, approximately zero gain |
| Another doStop | 4/4 STOP | 4/4 empty |
| doFollow leader | 4/4 empty | 4/4 empty |

This reproduces the [concealment problem](movement_authority.md#commands-concealed-by-attack). The live order read cannot determine whether releasing the buried STOP is still authorised. A same-frame callback or perceived attack target does not certify the original duty. The product accepts ambiguity about some private points aligned with an editable MOVE. A later, entirely different command invisible under ATTACK is a separate compromise. Do not silently widen it. Keeping a relationship to a waypoint and replaying a coordinate can also produce opposite outcomes at the next edit, as the [group turn controls](probes/group_turn/README.md) show.

## Recommended boundary and next experiment

1. **Preserve native engagement, target changes and autonomous search.** Treat the attack as a continuing objective when weighing alternatives. Keep its assignment, current focus, the threat being screened and the return obligation separate. Do not reconstruct an Engage from remembered coordinates. Treat positive doFire as well as doTarget as potentially movement-affecting, including when comparing whether to encourage a new pursuit from a useful hold.
2. **Separate cleanup authority from positional truth.** The recorded STOP is evidence of a duty to clean up. Once the body has left, re-evaluate protection and the opening from the actual pose. Do not give the old wall credit, renew a hold by inertia, apply a brake to recall a moving attacker or drop the claim just because the body left. An attack that improves the personal view can be useful. During travel retain detour tolerance, the short direct option and the existing bounded fallback pending a better discriminator.
3. **Test a short, individually owned firing opportunity first.** At the first stationary ATTACK overlap on an intact, AI-led owned hold, log a shadow choice between continuing to engage here and allowing departure. Require recent personal use, current visibility to a permissible focus, useful screening against a perceived threat, freedom to move and an immediate safe shot. No target substitution. Make the first active contrast an existing fire-owner pause, capped at two seconds and the original deadline, versus unchanged and the six-second diagnostic. One chance per hold. Reject on a new order, contact or screen loss, renewed danger, inability to fire, lock, fixed duty, ownership change or takeover. Keep movement and pause cleanup independent. Do not borrow a pre-existing speed cap. Check how an identical later cap would be handled before any prototype.
4. Cross a usable edge, full obstruction, lost contact behind a barrier, another shooter and a necessary withdrawal. Demand more linked protected responses, preservation of reacquisition, no added missed Move or STOP and clean server → HC → server restoration during the pause. Include an incoming attack during a hop and a still-matching outward detour as negative controls. Stop if eligible natural overlaps are too rare or the benefit is simply immobilisation. The next decision belongs to the coordinator.

Retain the prohibition on autonomous group changes. A mission author choosing group attack off is a useful YELLOW compatibility mode to respect and test. No evidence warrants bCombat toggling the whole squad for one soldier. I would reconsider the assumption that scripted fire can be evaluated independently of movement, and the use of an owned hold as a proxy for remaining at cover. For frameworks that require strict private order precedence, an explicit owner signal for new orders would resolve something these reads cannot. Keep the existing editable-route convention until the maintainer chooses the trade.

Player Engage is especially sensitive. The [stock test](../../tools/test_harness/bcombat_test.VR/tests/test_attack_cover.sqf) stubs player leadership. It cannot distinguish a human order from an AI dispatch. Preserve Engage and player targeting, yield to personal Move, Stop and return, and never infer consent from YELLOW. Keep Zeus or remote control, hold fire, AI locks, garrison and special waypoints outside a new borrowing policy. Losing locality must retire the old authority without commanding a remote unit. On return do not restore a stale point, target or pose. No live human, JIP, Zeus or cross-owner use of a diagnostic control is qualified here.

## Verification and delivery

- Branch `codex/attack_authority_openai`. [Reproduction code](probes/attack_authority_openai/README.md) at `e32c00cd617f67d211628f26d3aca3e3c8852d35`. The tested checkout was the pinned baseline with uncommitted opt-in files. Each historical fixture is recorded independently of the final reader commit. The [archive](probes/attack_authority_openai/archive.py) and local viewer are under `tmp/attack_authority_openai/` as `attack_authority_openai.zip`, `attack_authority_openai.zip.sha256` and `index.html`. Ledger, RPTs, exact overlays, original benchmark bundle and portable readers included. No production, standard suite, roadmap or workpad edits.
- HEMTT check, build without binarisation, harness self-test and 55 analyzer tests passed. Unmodified `bench_attack` A/A `ab1-a105a69fe32c`, two repeats, 12 rows per arm, same mounted mod `a45f7eeb9ce3…` and fixture tree `e319ca7926ba…`. Analyzer verified the manifest and all 64 metrics, no excluded run. One damage-side lost-share value was unavailable. On identical builds the damage panel changed by −0.665 requests and −3.45 lost seconds per soldier. The undamaged advance changed by +7.98 m. Field arms use one gameplay binary with mission overrides, analysed independently from the stock benchmark.
- Full dedicated plus HC `4f6d01fd` passed 81/83, including ATTACK and locality, with **111 script diagnostics** on the fire-bearing shard. The low-wall I7 ray was exposed at 0.6 m. The unseen-shot fixture lacked its initial bearing, followed by undefined values including `_t1`. Second full run `59538e9b` passed **83/83**, no skips or script diagnostics, including both failed cases, ATTACK and HC locality. Same PBO. Worker counts differed and other missions overlapped parts of both runs. Cause unresolved. The normal pre-mission Linux missing-content notice is allowlisted by the harness.
- All 84 field scenes opened in headless Chromium. The four bookmarks, soldier selection, zoom, time control and playback were exercised. Checksummed archive extraction reproduced the tables, ledger, viewer and benchmark JSON. The 22 superseded probes include the failed denial recipe and an initial hidden-order run ending before target death. Do not score that run as an observed return.

No prototype, merge or release. The human check is whether short, useful engagement from cover feels decisive while broken contact still produces timely pursuit. Test real player Engage followed by private Move, STOP and formation, Zeus intervention, mixed AI locks, editable turns under pressure, hosted and dedicated multiplayer, JIP and transfer during the action.
