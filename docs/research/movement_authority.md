# Movement authority

[Research queue](README.md) · 15 December 2026 · v1.26 `9ad144b` · Launch candidate `23b407c` · [Fixtures and replay](probes/movement_authority/README.md)

## Answer

**An AI owner can often invalidate a pending decision. It cannot reliably reconstruct who owns the soldier's next move, or how long that obligation will last.** Keep the first-issue check on the integrity branch. Defer merging it pending a focused check of actual movement under an established ATTACK and a short human order test. Do not put a universal order classifier in front of the decision roadmap.

| Question | Strongest evidence | Decision |
| --- | --- | --- |
| A. Did something change? | Identical personal orders produced a clearing callback. A subordinate radio request could still look unchanged on return. Twelve subsequent westward Moves under ATTACK produced **zero** command callbacks in the three seconds before target withdrawal. All twelve later emerged. | Veto positive conflicts. Silence, equality and a short history cannot grant permission. |
| B. What does it mean? | An AI-led MOVE exactly at a live waypoint, with other soldiers following, described both an editable route and an independent order. The release heuristic picked 52/64 turning cases **and 20/48 point-keeping cases**. | Treat relationship, issuer, objective, current activity and restrictions as separate evidence. Protect known restrictions and credible unresolved orders. |
| C. Can we give it back? | The actual cover task changed the later outcome in **14/40** paired challenges on each build. Every subject still responded to a fresh Move. Even an apparently successful return could split the group by over 100 m. | Decide how a borrowed action can end **before** taking it. Some cases have no demonstrated safe return. |
| Does first-issue validation help? | In the forced launch window the release started 40/40 stale moves over visible replacements. The guard started 0/40. Each started over all six hidden Move requests in its own panel. | Preserve the timing invariant. It protects observable changes. The unexplained loss of travel after launch is a separate question. |

High confidence in these counterexamples on [Arma 3 Console 2.22.154089 Stable Linux x64](engine_builds/2.22.154089.md). No frequency estimate for missions in the wild. Human UI and true Zeus edits need [two short playtests](probes/movement_authority/manual.md). The [decision table](#practical-decision-table) describes conservative policy, including where current behaviour is more permissive.

## Question and scope

Can a local executor borrow movement while preserving the original obligation? A point can be a group objective, an exact individual destination, a transient slot or several at once. A mission can issue a tactical command. An AI can be advancing the mission. Who initiated the last observable change need not settle what must survive it.

The [pre-test plan](https://github.com/cedliang/bCombat/blob/914abe3/docs/research/movement_authority.md#experimental-plan) put three explanations at risk. A snapshot might distinguish obligations. Recent transitions might distinguish otherwise identical states. Both might fail, leaving only direct constraints, knowledge of bCombat's own actions and a few specific invalidations. Challenge each with opposite outcomes, then try the useful rules on different roles, timings or interventions. Require observed stimuli and later behaviour. Stop a universal rule on repeated counterexamples. Keep no-order travel separate from adversarial replacement.

Scope is the movement of an individual on foot. No controller, gameplay change, path optimisation or new production permission. A matching endpoint is a weak result. It takes a later edit, surviving private point, restored parent or other independent challenge to show anything about continuity.

## Prior evidence

[Movement semantics](movement_semantics.md#signal-table) and [benchmark reliability](benchmark_reliability.md#controller-observations) separate commands, plans, travel and arrival. [Command delivery](event_delivery.md#command-changes-during-orders-and-transfer) found issuer-local callbacks and stale replicas. [Temporary leaders](native_formation.md#temporary-leaders), [unstuck ablation](unstuck_ablation.md#implications) and the [recovery controls](../plans/perceived_evidence/recovery.md#one-repeat-can-break-the-next-order) explain why renewing movement can damage it.

The [P2 movement record](../plans/perceived_evidence/movement.md#why-turning-can-still-fail-on-the-candidate) and [release evidence](../plans/perceived_evidence/release.md#attack-can-hide-a-later-order) distinguish a point from a relationship and a buried Stop from a later buried Move. [Cover under fire](cover_freeze.md#does-the-extra-check-fight-a-replacement-order) motivates event-based invalidation. The [integrity implementation record](https://github.com/cedliang/bCombat/blob/23b407c/docs/plans/cover_launch_integrity.md) describes the first-issue scheduling fix and its controls.

An independent comparison supplied with the brief reported 102/104 vs 101/104 cover arrivals in mostly stationary ATTACK, then 77/137 vs 59/137 at matched requests with an existing distant leg. All matched requests launched. Both median delays to the first movement log were 34 ms. Extra losses mostly involved movement away after launch. The optional local `attack_launch_investigation/tmp` report, measurements and replay notes were absent. Those figures are prior evidence only. The [travel panel](#travel-without-a-replacement-order) uses a new fixture.

## Reproduction

[Exact commands, files, scoring and rejection rules](probes/movement_authority/README.md). Fetched master and origin/master both resolved to v1.26 `9ad144b48a22e056dc0c54e07a79a71dbecd2601`. Harness fixed there. Unmerged `origin/codex/cover_launch_integrity` resolved to `23b407c0533b89c8ca6e15c3facfe11c5a8486ce`. Both loaded builds identify as 1.26. The launcher builds each from the pinned commit. Native means no CBA or bCombat. Loaded means CBA 3.20.0.261124, bCombat danger FSM and full detail. Server, image and CBA hashes matched the [installation record](engine_builds/2.22.154089.md#installation-fingerprint). The test host here was a Ryzen 9 8945HX, 32 logical CPUs. No v1.25 replay checks changed.

Each run packed an opt-in VR mission in memory for one fresh dedicated process, with a real HC for the two network scenes. One worker, loopback only, read-only seeded data, HEMTT 1.22.0. No changes to the addon, stock tests or registry. Ordinary scenes use separate west AI groups, AWARE, BLUE, open ground. We remove the stock AI first. All observations are local to group and unit unless testing replicas or a transfer. Synthetic inputs, sites, exact goals and later outcomes identify the conditions **only** in the observer. The predictors read state or earlier callbacks. No decisions use unseen enemy locations.

Repeated missions, roles and directions are explicit below. Soldiers sharing a mission are correlated. Counts describe these challenges, without binomial significance claims. We buffer the automated traces, distinguish wall and mission time, compare a lighter travel observer, validate the actual builds, roster and mission verdict, and reject incomplete data. See [the probe notes](probes/movement_authority/README.md#validation-and-exceptions) for pilots and diagnostics.

## Results

### What the engine exposes

The [inventory](probes/movement_authority/inventory.sqf) read 3,084 `supportInfo ""` entries and printed 523 matches, including types and unrelated names. A read-only string search in the installed server supplied leads. Strings such as `pathId`, `userStopped`, `planningModeWanted`, `commandCompleted` and `commandFailed` did not give us a callable order ledger. None of the inspected interfaces returned a general issuer, immutable order ID, superseded-command stack, acceptance token or expiry. Other facilities could exist outside this search.

The first column links the mirrored BI reference where used. The second records observations in this study unless marked as earlier evidence. The third is interpretation. Bohemia's [2.22 release notes](https://dev.arma3.com/post/spotrep-00120) include command and leadership fixes. They do not establish how an actual player's order appears here.

| Interface or documented role | Measured behaviour | Limit or useful inference |
| --- | --- | --- |
| [`currentCommand`](https://wiki.arma3.io/commands/currentCommand.html) gives the current command type. | MOVE for waypoint, private point, follower and a cover leg. Empty after some follow requests. ATTACK persisted over both Stop and later Move. | Activity label. Neither a unique intention nor a duration. |
| [`expectedDestination`](https://wiki.arma3.io/commands/expectedDestination.html) gives point, planning mode and replan flag. [Planning modes](https://wiki.arma3.io/commands/setDestination.html) distinguish full pathfinding, simpler formation travel and other planning states. | LEADER PLANNED (LP below) occurred for private and shared goals. DoNotPlan could contain the old point or the remote issuer's new point. DoNotPlanFormation moved with the leader. FORMATION PLANNED also occurred in combat controls. 56/184 immediate reads had a true third field followed by two false reads in the same block. | Compare point **and** mode. Do not use the third field as a sequence number. The reads do not establish what changed the flag. |
| `group`, `units`, `leader`, [`formationLeader`](https://wiki.arma3.io/commands/formationLeader.html), `formLeader`, `formationMembers`, `isFormationLeader` | In 22,209 samples of the route panel both formation parents agreed and the self test agreed with `isFormationLeader`. A subordinate could lead a subset while the nominal leader was stopped. | Track parent and actual dependants separately from group leadership. An entire team's personal orders can have the same topology as the route. |
| `formationPosition`, [`formationTask`](https://wiki.arma3.io/commands/formationTask.html), formation shape | The slot could change without an order, including in a silent ATTACK control. The task was NOTHING throughout those 22,209 route reads. A LINE shape change raised FormationChanged. | Slot and cohesion error are context. Shape changes are a different event from a member gaining followers. |
| `currentWaypoint`, `waypoints`, type, position, completion radius, name and completion events | New point at old index, same point recreated, completed index outside the array, and moving group without a current waypoint all occurred. | Check bounds and current objective on each consequential edge. Index, count and equal values cannot certify identity. |
| `assignedTarget`, [`getAttackTarget`](https://wiki.arma3.io/commands/getAttackTarget.html), behaviour | A target could be present without ATTACK. A task could also clear both targets while ATTACK stayed visible. | Use attribution to a **perceived** target for tactical context. A target is neither a movement order nor proof of AI initiative. |
| `unitReady`, `getUnitState`, `moveToCompleted`, `moveToFailed`, velocity and position | Equal readiness and unit state survived hidden replacements. Both failed and successful trips could initially adopt the requested point. [Earlier calibration](movement_semantics.md#signal-table) found completion edge and failure limitations. | Measure approach and outcome independently. Readiness or stillness cannot decide whether an order ended. |
| [`stopped`](https://wiki.arma3.io/commands/stopped.html) reads `stop`. `canMove`, `getForcedSpeed`, `checkAIFeature` expose other constraints. | `stop true` set the flag, `doStop` produced STOP without it. PATH off, MOVE off, zero forced speed and the stop flag each coexisted with a settled MOVE. | Apply restrictions independently of the plan. The same lock value written again over a temporary bCombat lock has no observed writer identity. |
| [Group and unit events](https://wiki.arma3.io/topics/Event_Handlers.html) | CommandChanged gave group and string, LeaderChanged group and object, FormationChanged group and string, WaypointComplete group and index. PathCalculated gave object and path array. Local reported per unit. | Callbacks are evidence of an edge on that machine. CommandChanged identifies neither subject nor issuer. Path calculation is work on a path, with no order provenance. Group and unit ownership can disagree during transfer. |
| Other leads | `assignedGroup`, `commandingMenu` and `getUnitMovesInfo` appeared in the inventory. [Move info](https://wiki.arma3.io/commands/getUnitMovesInfo.html) concerns animation and gestures. [Vehicle move info](https://wiki.arma3.io/commands/vehicleMoveInfo.html) concerns vehicle commands. The [curator waypoint events](https://wiki.arma3.io/topics/Event_Handlers.html#curatorwaypointedited) describe specific UI operations. | No demonstrated general infantry provenance. The manual recorder listens for curator placement, edit and deletion. Their value and locality for real orders require a client. |

### Known origins and time

[Orders](probes/movement_authority/orders.sqf) used 46 independent three-person groups per mission, two native and two release missions. One subject per group, leader or second member. Precondition for two seconds, then attach observers. Read before and immediately after issue in one unscheduled block. Sample consecutive engine frames for at least 3.5 s. Frame 0 is the issue frame. Times are mission time in this setup.

| Known input | Synchronous read and group callback | Later signature and ambiguity |
| --- | --- | --- |
| Fresh `doMove`, or replace a personal Move with same or different point | MOVE, DoNotPlan. Replacement cleared the actor inside NO CMD on frame 0. | MOVE event and requested LP at +1, 33–34 ms. Repeating exactly and changing course gave the same event labels. |
| `commandMove` to the group leader | Like direct issue here. | No evidence the leader's radio label identifies a person. |
| Subordinate `commandMove` from idle or to a different personal point | Immediate old state. When replacing, NO CMD at +1. | MOVE callback at +2. New LP at +3, 99–100 ms. An identical point could already match at the first poll. |
| `doStop` or leader `commandStop` | STOP immediately. Repeated STOP exposed NO CMD synchronously, actor blank. | STOP callback +1. A second Stop and uninterrupted Stop can settle identically. |
| Subordinate `commandStop` or `commandFollow` | Immediate old state. | STOP or JOIN callback +2. In all **28/28** subordinate radio cases across Move, Stop and Follow the immediate command, point and mode were unchanged. |
| `doFollow` on a leader or self | JOIN could appear briefly. A member following its leader after a personal Move already read empty in the issue block. | JOIN event +1. End command empty here. Same appearance possible in unassigned formation. |
| Another member stopped | Watched actor unchanged. | STOP event in 16/16 sibling cases. A group-only invalidation would also hit these actors. |
| Lock only, on a personal Move | Eight cases per restriction. | 32/32 kept command, mode and point through the final read. No required command event. |

Representative traces, rounded and abbreviated. These are script calls. An actual player action may travel through different machinery.

```text
orders   member, private A -> commandMove B
         f0 MOVE LP A     f+1 NO CMD callback     f+2 MOVE callback     f+3 MOVE LP B
orders   repeat private A via doMove
         f0 NO CMD callback (actor empty), return MOVE DoNotPlan     f+1 MOVE LP A
twins    waypoint -> private equal point       MOVE callback, no intervening NO CMD
twins    reset position to same waypoint       NO CMD then MOVE, still followed next edit
```

A three-second maintenance sample cannot reconstruct a one-frame clearing. Even every-frame polling misses the blank interval **inside** a call. Event-time member reads can catch it when it exists. A visible change can also arise from replanning, a sibling, bCombat itself or a completed order. At the actual execution boundary, re-read current constraints even if no event arrived.

### Same point, different obligations

[Twins](probes/movement_authority/twins.sqf) used 33 groups in each of four fresh missions, native and release twice. Reverse lane order, turn direction and delay. Groups had four or six units except solo cases. The first waypoint was 260 m north in the main comparison. Let route and formation settle. Vary the source at the **same** destination. Score after a further 6 or 9 s, before the turn. Use only observed state and preceding callbacks for the predictors.

Score 28 aligned challenges per mission. A route needed LP at the new goal at +4 or +16 s and over 10 m progress along the turn by +16. A point needed the old LP and over 10 m north. Ambiguous outcomes count separately. The other five lanes tested a follower, leader swap, completion, deletion without successor and a scripted group move without a current waypoint. These are reported separately regardless of outcome.

| Known history before scoring | Observable signature | Subsequent test |
| --- | --- | --- |
| Active MOVE, untouched or reform followers | Leader MOVE, LP, self, others attached, waypoint within 0.1 m | Turned after edit. |
| `doMove` on the leader alone | MOVE, LP, same point. Often leads only itself. | Kept point. Siblings could serve the route separately. |
| Team `doMove` or `commandMove` as an array, or personal Move then followers told to rejoin | MOVE, LP, self **and attached members**, identical live objective | Kept point even though the later edit applied to the group. |
| Solo, or all followers separately stopped or sent to the same point | Leader MOVE, LP, self, no other formation members | Untouched leader turned. Matched private variants kept point. |
| Original leader stopped | Second member still in same group, nominal leader unchanged, both formation parents now self, other dependants | Turned, then followed the returning leader. The acting member's own matching Move instead survived the edit. |
| Group member travelling in formation, or original leader after `selectLeader` | MOVE, DoNotPlanFormation, both parents another soldier | Slots served a moving relationship. A LeaderChanged callback identified the explicit promotion, absent for the temporary leader. |
| Scripted `group move` with no active waypoint | MOVE, LP, self, subordinates, index equal to count | A new `group move` turned that leader. Absence of an active waypoint did not imply a personal order. |

Four opposing pairs per mission had equal **whole-roster** vectors at scoring in 16/16 comparisons. Compare `route/all`, `reform/pointReform`, `solo/soloPoint`, `split/pointSplit`. Each vector included every member's command, mode, readiness, formation task, two indexed formation parents and self-leadership. Locations and velocities need not agree. This is a collision on specified observables, without claiming the engine states are identical.

**Waypoints.** In each mission an ordinary edit, deleting the active point with a successor, and advancing via `setCurrentWaypoint` still showed the old LP in the edit frame. The new LP appeared one frame later in all 12 examples. Deletion with a successor reused index 1 as the count fell from 3 to 2. Deleting without one left index 1 of 1 and four soldiers still pursuing the removed point at the end. Deleting and recreating the **same** waypoint could return the same index and values. Setting the existing point to itself and recreating it both produced NO CMD then MOVE. Natural completion and explicit advance each gave WaypointComplete in 4/4, ordinary edits did not. The waypoint and the member's execution have different lifetimes.

#### What a classifier would get wrong

Call “route” a positive prediction of the later turn. The released [`leads_waypoint_move`](../../addons/main/lib/predicates.sqf) additionally requires an AI-led group, both parents self, at least two formation members, MOVE waypoint and LP within 0.1 m. The [reader](probes/movement_authority/summarize.py) reproduces its observable test in these AI-only cases. This function chooses a return method today. It is **not** a permission to divert.

| Test on 112 challenges | Correct route / 64 | False route / 48 | Missed route / 64 | Correct point / 48 |
| --- | ---: | ---: | ---: | ---: |
| MOVE and LP aligned with active MOVE waypoint | 64 | 48 | 0 | 0 |
| Released shared-route test | 52 | 20 | 12 | 28 |

The same eight errors per mission survived loading bCombat and changing geometry. False routes came from `all`, `radioAll`, `teamReform`, `pointReform`, `pointInstant`. Misses came from `solo`, `split`, `stopTail`. All 112 outcomes were physically classifiable here. Until the intervention, multiple origins remained possible.

**History as an abstention rule.** Start listening before the initial waypoint. Flag a second MOVE event unless a NO CMD between the last two MOVEs showed this actor blank. Use no experiment labels. Across the discovery set that would flag all 48 point outcomes **and 12/64 routes**, including a sibling's Move, all siblings splitting off and a soldier already returned to formation. Requiring the repeat in the last three seconds captured none of the 48 at scoring. Retaining a bit is cheap. Knowing when that bit ceases to matter is the hard part.

On independent [return](probes/movement_authority/restore.sqf) histories, take the loaded cover actors aligned before borrowing whose controls later kept the point, turned or followed the returning leader. Different sizes, timing and repeated orders. The same flag caught **28/36** private points, falsely questioned **4/28** routes and missed all eight repeated individual or team Moves. Repeating a private order can itself produce the clearing callback. Long memory of this particular pattern does not fix it.

### Interrupt and return

Two native [return](probes/movement_authority/restore.sqf) missions crossed nine contexts with four arms. No addon, no observer commands on the control, otherwise `doMove` 9 m sideways then `doStop` and a return. All 54 interventions came within 1.65 m in the pre-edit samples. Edit at about +8 s, return at +9, release the original stopped leader at +12, measure at +25. Each outcome below is agreement with the **untouched** subject's later point, turn or attachment and over 10 m of directional travel. A returned parent by itself was insufficient.

| Native return | Route leader incl. solo and isolated | Follower and acting leader | Four personal contexts | Counterexample |
| --- | ---: | ---: | ---: | --- |
| Replay point | 0/6 | 0/4 | 8/8 | Created a new point obligation in soldiers that should turn. |
| Follow self | 6/6 | 4/4 | 0/8 | Erased the personal order even though the later group turn looked sensible. |
| Follow nominal leader | 6/6 | 2/4 | 0/8 | For a nominal leader this is self-follow. Both acting leaders ended in STOP despite the original leader resuming. |

**Travel without a release command.** Two additional [native missions](probes/movement_authority/lend.sqf), eight contexts per method per mission. No Stop or restoration. Count a visit within 2.2 m of the 10 m side point before the edit at 12 s. Then observe for 16 s. All 16 untouched subjects supplied a directional control, none visited the side point.

| Mechanism | Visited / 16 | Visited and matched control / 16 | Limit |
| --- | ---: | ---: | --- |
| `doMove` | 16 | 8 | All eight private obligations changed. All eight route and attachment cases matched. |
| `moveTo` | 14 | 1 | A solo case matched once. Some units ended with no command or resumed the wrong activity. |
| `setDestination` LP, force replan | 0 | 0 | Preserving the relationship without making the detour does not solve borrowing. |
| `setDestination` LEADER DIRECT, force replan | 6 | 6 | Only the regrouped case succeeded twice. Worth remembering as a mechanism, too intermittent for a general return. |

**Real executor.** Two fresh missions per build, 20 histories each with a control and a real `request` task. Three or five members except solo. Direct hops off. Stretch a live hold with the existing helper, then force expiry and call the normal rejoin function at +9 s. This isolates the chosen return from timer policy. `lateEdit` changes the point about three seconds **after** release. All 80 offers moved and logged holding, all came within 1.78 m, 68 released at the controlled limit, four followers released immediately for distance from anchor, and eight released for a new order. No remaining movement claims at +25 s.

| Control outcome and context | Chosen release | v1.26 agreement | Guard agreement |
| --- | --- | ---: | ---: |
| Route, sibling Move, same-point refresh or later edit | `doFollow self` | 8/8 | 8/8 |
| Ordinary follower | `doFollow anchor` early | 2/2 | 2/2 |
| Acting leader | `doFollow self`, eventually reattached | 2/2 | 2/2 |
| Private leader, member or acting member, early or repeated private Move | `doMove` prior point | 10/10 | 10/10 |
| Team Move, early or repeated team Move, or regroup after private order | `doFollow self` | **0/8** | **0/8** |
| Solo or isolated route, or group travel without current waypoint | `doMove` prior point | **0/6** | **0/6** |
| New Stop or different personal Move during held STOP | No reissue | 4/4 | 4/4 |

For the team and regroup rows the cover groups split by formation parent 16/16 across both builds, compared with 0/16 controls. Farthest member from group leader at +25 s ranged 113.76–128.11 m versus 9.67–24.07 m. In ordinary route, refresh and late-edit groups the cover range was 8.79–21.42 m. Private orders can legitimately split a formation too. Cohesion by itself is a poor oracle.

In the acting case the second member had been leading. A third member could be its formation parent during return. At the end the original leader was again the parent. This is why an immediate “back in formation” observation is incomplete. Across the 72 native and 160 loaded soldiers, **232/232** adopted the final southward test order and gained at least 11.24 m in seven seconds. This includes all prior disagreements and both stranded Stops. A new order working does not demonstrate preservation of the old one.

### First issue and interruption

**Code inspection.** The [order snapshot](../../addons/main/lib/movement.sqf) stores group, leader, command, point and mode for MOVE, player-led status and assigned target. The strict check includes command and assignment continuity. The non-strict check used at cover launch permits a non-MOVE after the topology checks. For MOVE it accepts an in-formation state or requires matching prior MOVE and destination. A pass means that check did not find a conflict. It says nothing about a command hidden underneath.

At `9ad144b` [cover](../../addons/main/lib/task.sqf) could claim movement before the scheduled hop probe finished. At [`23b407c`](https://github.com/cedliang/bCombat/compare/9ad144b...23b407c) the task retains the pre-launch evidence and prior Stop policy. The new `cover_launch` checks current task identity and locality, eligibility, Stop continuity, order, destination permissions, player and contact constraints. It defers the movement claim to an unscheduled check through the first native issue or the hop's start callback. A veto can unwind the pending task without rejoining through a replacement command. The later [owner](../../addons/main/lib/owner.sqf) and hand-back checks still face the same observable ambiguity.

**Experiment.** [Boundary](probes/movement_authority/boundary.sqf) ran four missions per build with alternating order. Insert one scripted command on return from the real scheduled `hop_probe`, verify that first movement had not been issued, and resume immediately or after 0.2 s. Each row mixes ordinary 19 m and short 8 m requests to the east. Some short cases fell back to walking. Count actual movement logs separately from physical behaviour over nine seconds. This guarantees a particular opportunity for interruption. It cannot measure how often this happens in a normal mission.

| Intervention in that window | Starts on release | Starts on guard | What happened |
| --- | ---: | ---: | --- |
| Different `doMove`, settled `commandMove`, or settled waypoint edit west | 24/24 | **0/24** | 4/24 vs 24/24 ended over 3 m west without first crossing 1 m east. |
| `doStop` or settled `commandStop` | 16/16 | **0/16** | 0/16 vs 16/16 ended STOP and stayed within 1 m on the travel axis. |
| No intervention or another member's Move | 16/16 | 16/16 | Each build used eight real hops and eight ordinary moves. |
| An existing private point or route with no new command | 24/24 | 24/24 | Guard still accepts a previously present AI-led Move in these request cases. |
| Subordinate radio Move or Stop, no deliberate wait | 16/16 | 14/16 | Guard started 8/8 Moves and 6/8 Stops. Physical check passed in 15/16 vs 16/16. A release Stop case travelled 7.67 m east. |
| Individual Move equal to current waypoint, no wait | 8/8 | 0/8 | DoNotPlan exposed the change. Some unissued cases still drifted east, up to 4.99 m. |
| Same individual Move after settling, or team Move to same point | 16/16 | 16/16 | Matching LP after 0.2 s masked the replacement for the guard. |
| `doFollow` out of a personal Move, immediate or settled | 16/16 | 16/16 | Formation restored before issue, then the soldier went to cover. This is a scripted analogue of a possible order conflict. |

The guard's **40/40 visible vetoes** and the physical controls support keeping the timing invariant. Requiring equality on every live destination would also fight normal slot changes. Only observable constraints can be protected in this critical section. It cannot serialize future engine acceptance of a radio command.

**Two narrower checks, evaluated offline.** Both start at an LP MOVE led by the actor. Compare the request read with the read just before returning from the injected probe. The scheduler can still intervene. No new production check was installed.

* Both formation parents changing from self to the same other member while the command becomes empty, JOIN or MOVE would flag all 16/16 Follow cases on the guard. It spared the 40 unchanged or sibling controls. In the independent travel-only panel, a similar return to another parent happened five times without a new Follow request. Different window and mechanisms. This can question a pending request, never certify a player order.
* Going from dependants to leading only self flagged all 16 equal individual replacements on the guard, including eight already vetoed, and none of the eight equal team replacements. In the aligned route panel the same rule caught 20/48 private points and flagged 8/64 valid routes where siblings split or stopped. Losing followers can be someone else's order. Do not make this a permanent prohibition.

### Commands concealed by ATTACK

[Calibration](probes/movement_authority/calibrate.sqf) and [fixture](probes/movement_authority/fight.sqf). Nine isolated four-soldier AI groups 3 km apart. COMBAT, RED, nominal leader PATH disabled, firing disabled, immobile harmless contact explicitly revealed to each group. The driver never assigns an attack target or scripts the initial tactical destination. Require a subordinate with an engine attack command and either target query matching the group's own contact. Reject other contacts. This establishes AI-generated engagement in the artificial situation. The observations cannot distinguish a specific leader instruction from an internal planner decision. At the open 220 m calibration site 252 subordinate samples saw a target outside ATTACK and zero qualified as an attack. Counting targets alone would fabricate trials.

[Hidden order trials](probes/movement_authority/hidden.sqf) crossed two native and two release missions per condition. Rotate requests between sites. Issue an individual Stop before introducing the 90 m contact in `prior` and `unwind`. Check STOP before contact, then require the engagement. Insert a new order, sample immediately and at consecutive frames, delete the contact after about three seconds and watch for at least fourteen more. Require the specific west LP, with physical progress reported separately.

| Initial Stop, then ATTACK, then input | Valid / attempted | Group command event before withdrawal | Later behaviour with no intervention |
| --- | ---: | ---: | --- |
| No change | 8/8 | 0/8 | 8 STOP |
| Sibling Move | 4/4 | 2/4 | 4 STOP for the subject |
| New `doMove` west | 8/8 | 0/8 | 8 west LP |
| New `commandMove` west | 4/4 | 0/4 | 4 west LP |
| Repeated Stop, direct or radio | 8/8 | 0/8 | 8 STOP. Cannot tell whether a second Stop was accepted. |
| Follow leader | 4/4 | 0/4 | 4 empty |

All 36 stayed in the observed engagement during the dense window. For **11/12** new westward Moves **every one of 27 fields** was unchanged from the pre-order read through 91–92 frame intervals. The other changed only formation position. Seven of eight no-input controls were equally featureless and one changed that same field. No path callbacks for these Moves. The west LP was first visible in group callbacks 7.547–9.076 s after issue, after withdrawal. Periodic samples found it 33–199 ms later, at 7.680–9.109 s. All twelve gained 16.46–23.27 m toward the requested point. No always-on poll of these fields can be assumed to close this gap.

```text
prior native 2f4c0d8698, site 2, elapsed from new doMove west
  0.000    ATTACK LP [6954.95,995.19] with both target IDs present
  0..3     unchanged actor reads, no CommandChanged, no PathCalculated
  ~3       contact withdrawn
  7.635    MOVE callback with west LP
  7.701    sampled MOVE LP [6869.95,995.19]
  end      x=6931.71, gained 23.23 m
```

**Hand-back challenge.** In `unwind` all 36 sites qualified. About 1.5 s into concealment, before deleting the contact, leave the unit alone, follow its leader, follow self, or send it east. With a hidden west Move, leave alone gave 4/4 west. Leader-follow and self-follow gave **0/4 each**, all ending empty. Replaying the other point gave **0/4 west and 4/4 east**. With no new order, waiting exposed STOP 4/4 and either follow cleared it 8/8. With repeated Stop, waiting left 4/4 stopped and follow cleared 4/4. The last pair does not prove which Stop survived. Waiting indefinitely can strand the mod's Stop. A blind follow can erase the mission's Move.

**Counterexample to generalising.** In `hidden` there was no seeded Stop. At 90 m all 18 subjects qualified. Four Moves after a Stop issued *during* ATTACK and two direct Moves without that Stop never showed the west LP. All 18 ended empty. At 430 m only 13/18 qualified. Three west Moves appeared, including two for which ATTACK was interrupted during the observation. Different range, plan and order sequence. Silence can mean a buried order or a request that never surfaces. The contrast does not isolate one cause.

**Actual launch over a hidden order.** In [masked](probes/movement_authority/masked.sqf), with the prior Stop and genuine ATTACK at entry, inject at the same scheduled boundary as above and wait 0.2 s. All 36 sites qualified. For every cover offer the visible command remained ATTACK across injection, with unchanged point and mode and zero command events in the gap. On the release the two target features were already off and both target readings were gone in 10/10 offers. On the guard the features and assignment were still present in 10/10. Requiring assignment again *inside* the gap would condition away this implementation difference.

| Westward replacements | Control without cover | Started cover by `moveTo` | Later west LP with cover |
| --- | ---: | ---: | ---: |
| Release, two missions | 4/4 west | 6/6 | 1/6 |
| Guard, two missions | 4/4 west | 6/6 | 0/6 |

All eight controls progressed west. The exception on release had a radio Move, travelled 14.89 m east first, logged abandonment for order replacement and later gained 9.17 m west. The other eleven lost the observed west outcome. The experiment compares whole interventions. It cannot assign loss specifically to issuing `moveTo`, the subsequent hold or the eventual return. It demonstrates that even a *confirmed tactical activity* can coexist with a different obligation.

### Travel without a replacement order

[Travel](probes/movement_authority/travel.sqf) asks a different question. No scripted Stop or Move before the challenge, no injected replacement. At 90 m (still) or 220 m (march), require the AI-generated command, assignment and LP continuously at observation cadence for at least half a second. Also require a stationary actor within 8 m of its plan and speed below 0.3 m/s, or an actor moving over 1 m/s on a 30–1,200 m leg. Require at most 0.3 m displacement for still, at least 0.5 m for march. Observe for 22 s for a qualifying actor, at most one per site. Missing actors remain missing. Submit the same real `request` to a point 16 m sideways and 2 m back, with direct hops off. No changes to the ranking of cover.

The full observer wraps travel, attaches events and samples the actor and claim at about 0.1 s. The lighter observer keeps the same submission, position, task and owner-log checks, without the observer hooks and detailed frame sampling. The ordinary task and engine observers still run. Count a logged holding or arrival separately from a physical sample within 2.2 m by 21 s. In-task samples can miss the threshold between polls, and a later visit is not necessarily due to the task.

In the fully observed moving arm all **30/30** started by `moveTo`, returned the new goal immediately, and showed ATTACK at every active poll. The median delay to the first movement log was 33 ms on both builds. Requested legs began with existing plans 397.7–757.3 m away on release and 277.0–693.4 m on the guard. All eight non-arrivals timed out. The guard called the first move unscheduled, release scheduled. In both, the movement claim was present at that call and targeting features were already off.

The full moving panel supplied only **one** jointly eligible site with the same cycle and both builds. Both arrived. Release's eight mission outcomes were 3/3, 1/1, 2/2, 2/2, 0/2, 0/0, 1/1 and 1/1. The guard gave 1/3, 1/1, 2/2, 0/1, 2/2, 1/3, 2/3 and 3/3. In disjoint same-direction same-build comparisons only one release and four guard sites overlapped, with one guard disagreement. The different actor populations matter more than a pooled percentage here.

**Movement can diverge while the plan still matches.** During the active task 6/12 vs 9/18 lost at least 5 m from a previous closest approach. On continuous runs of sampled destinations within 0.25 m of the requested point, 3 vs 4 still lost at least 5 m. Five of those seven nevertheless arrived. Requiring at least 3 m of initial progress before a 5 m loss selected only one per build, both successes. Our measurements do not reproduce the earlier study's exact withdrawal criterion.

```text
march guard 17a18db0b2, site 7     ATTACK throughout active samples
+0.033 s  first moveTo log         initial requested distance 16.12 m
+3.230 s  given again
+3.960 s  distance 22.44 m         planned XY still the new point
+7.940 s  distance 35.87 m         planned XY again matches
+18.05 s  timed out                released to anchor
```

In the same mission site 4 came only within 6.73 m by timeout and was 2.84 m away at +20.98 s. An extra end read at +30.75 s was within 0.69 m. Count it as a timeout and a miss at 21 s. The outer mission length depends on other sites and is not a fair arrival window.

### Multiplayer and locality

[Paired journals](probes/movement_authority/peers.sqf) recorded both simulated machines, including Local, group command events, per-member plans, positions, private stamps and claims. Two native and two release missions. A genuine headless process owned the soldiers between the outbound and return transfers. Nobody operated the player interface. We align trials with acknowledgements and sequence numbers. Frame numbers are meaningful only within a process.

**Stable phases.** In the 112-step command panel all 80 owner-issued and 32 replica-issued requests produced at least one issuer callback and none on the counterpart. Includes direct, radio, repeated, sibling and follow commands. At about 0.7 s, 76/80 local requests matched the expected owner state, as did 0/32 remote ones. The four misses were the same HC step after replica Move and radio Move. The owner had MOVE but DoNotPlan at the earlier replica point, still so at the two subsequent samples. Callback delivery was real. Adoption of the requested plan did not follow from it. This sequence includes deliberately conflicting writes and cannot identify the responsible step on its own.

**Independent remote controls.** [Remote](probes/movement_authority/remote.sqf) used 20 independent groups in each of four more missions. Both ownership directions, no intervening transfer, eight controls each with no prior command or with a settled personal point. Four remote inputs crossed each prior state. These intentionally wrong-locality calls are diagnostics. Normal mission code should request action on the owner through its own authorized interface.

| Remote input | Issuer / owner callback trials | Owner at about 0.8 and 7.3 s | Later physical check |
| --- | --- | --- | --- |
| Direct or radio Move on idle actor | 16/16 vs 0/16 | Empty command and DoNotPlan. Requested XY in **15/16** early, 0/16 late. | Zero displacement on both horizontal axes. |
| Direct or radio Stop on idle actor | 16/16 vs 0/16 | No STOP adoption | Same stillness as untouched actors. |
| Direct or radio Move or Stop over personal Move | 32/32 vs 0/32 | 32/32 retained old LP at the late check. On all 16 Stop trials the replica still said STOP. | Gained 24.98–38.16 m on the original travel axis. Eight moving controls gained 21.19–38.11 m. |

All 80 subjects accepted the final owner-issued Move and went at least 16.11 m south in seven seconds. Simultaneous local evidence on a replica is an especially misleading substitute for owner-side observation. No conclusion here about how Arma routes real human UI commands.

**Transfer.** Each of the four paired missions moved three groups to the HC and back. A separate route group remained server-owned. All 144 unit Local observations had the expected unit flag. In 48 the group local flag still disagreed. Both sides saw this. Wait for unit **and group** to agree again before reasoning about group events.

| Role at transfer, eight legs | Transferred | Remained on server |
| --- | --- | --- |
| Waypoint leader | 8/8 kept the plan, turned after later edit and gained over 21 m on the new axis. | 8/8 kept and turned. |
| Member moving to a separate point | 0/8 retained that LP immediately or at +6 s. All attached to the leader by +13 and gained over 20 m along the edited route after +6. | 8/8 kept their own point across the edit. |
| Stopped member | 0/8 retained STOP. All moved north over 22 m by +6 s and then turned with the leader. | 8/8 remained stopped, zero displacement. |
| Extra group with actual bCombat-held STOP | Two outbound release-build trials. Both held the movement claim before transfer. Neither peer showed the claim afterwards. The new owner read empty and no claim returned on reacquisition. | Separate native Stop controls in the mobile group also lost STOP. No matching bCombat claim on the static group. |

The diagnostic deliberately left private variables on the route group. The first incoming owner read no stamp on all 12 members across missions. On return the server read **its own obsolete first stamp** on all 12, despite the second stamp made on the HC. Losing history and resurrecting obsolete history are both possible. Clear local observation state on loss, invalidate scheduled work, rebuild on gain and give the new interval an identity old callbacks cannot satisfy. Never infer permission from missing evidence or replay the departed peer's coordinates. A framework with durable intent must reassert it explicitly. This agrees with the [release locality cleanup](../../addons/main/lib/unit.sqf) and complements the [earlier transfer controls](event_delivery.md#what-survives-a-transfer), where even physical motion could outlive the reported order.

The [manual diagnostic](probes/movement_authority/manual.md) produced complete start-to-end journals on both peers in all eight automated missions, 2,133 rows in total. This verifies recording and cleanup in headless sessions. Genuine player Move, Stop, regroup, Engage, Zeus waypoint edits, takeover, JIP, hosted MP and SP remain open. No HC version of the single-owner ATTACK or forced launch-window comparisons was run here.

## Implications

### Practical decision table

These are recommendations from the evidence. “Invalidate” means discard reliance on the old observation, pending launch or proposed return. It does **not** authorize cancelling the engine order. Recheck current locality, actor eligibility, feature locks, speed, player control, order and objective restrictions at every actual issue, including reissue and release. A positive conflict always wins over a tactical score.

| Observation available on the owner | Establishes / remains unknown | Temporary deviation | What invalidates reliance | Conservative response and return |
| --- | --- | --- | --- | --- |
| Locality changing, actor and group disagree, human controls unit, ineligible or outside scope | This executor cannot act. Earlier history may be stale. | No. | Local loss, new group or leader, remote control, death or other eligibility change. | Cancel pending local work, clean only owned state using the existing lifecycle, start cold on a settled owner. No inherited order replay. |
| PATH/MOVE disabled, `stopped`, forced stop or relevant COVER/other mission lock | Current restriction. Writer and overlap with a temporary mod lock are unknown. | No independent override. Respect positive speed caps too. | Any newly conflicting setting, including during travel. | Yield, never “repair” mission flags. Retain only proved cleanup duties while blocked. Do not clear an unexplained lock. |
| STOP without a continuous matching own claim, or known mission/player order | Protected command or policy, even if source or expiry is opaque. | No. | Explicit supersession, contract expiry or owner-observed end permits fresh assessment. A quiet period alone does not. | Leave it alone. A new Stop replacing an old one must survive. No generic follow. |
| Busy command or restricted objective, including HOLD, GUARD, SENTRY, GET IN | A constraint on action or area. It may coexist with tactical movement. | Only within existing explicit permissions and bounds. No new exception. | Active state, type, bounds, group or relevant target changes. | Re-read the current objective. No synthetic waypoint, stale return point or order to the group. |
| Player-led subordinate, possible Move, Stop or return to formation | Human command risk. Scripted radio results cannot identify a UI action. | Yield on credible conflict or unclear command, including pending return. | Human takeover, changed parent or command, new LP, leader or group. | Preserve player intent and existing opt-out. No speculative Move. Test genuine UI before expanding permissions. |
| Self-led MOVE, active matching waypoint, attached members | A shared plan is plausible. A matching private or team order is also plausible. | No general safety finding. Keep voluntary initiative out. A proven editable route supports a bounded exception under policy. | Endpoint or mode change, turn, completion, reindexing, attachment or ownership change. | If the obligation is independently known to be the same AI group's route, reattach using current context. Self-follow worked there. Without that evidence, avoid acquiring the ambiguous debt. |
| Self-led point with no dependants, no current waypoint, or temporarily leading others | Possible private point, isolated route, or group move. Neither membership count nor point proves priority. | Yield if private or unresolved. Do not widen the existing exception. | New dependants, changed parent, group or route, Stop, new point or plan. | Replay only with independent proof of a still-current point obligation and permission to do so. Never assume the nominal leader is a safe anchor. |
| Stable attached follower on a live slot | Current relationship and cohesion, no source or guaranteed lifetime. | A bounded existing tactical exception has supporting controls in quiet AI groups. An explicit regroup still wins. | Detachment, becoming leader, new self plan, assignment, player, locks or group change. | Follow a valid live anchor only while entitled to return. Re-evaluate a dead, remote, changed or stopped anchor. Never turn the slot into a private point. |
| Empty, stale point, DoNotPlan, hesitation, replan or path event | May be a transition, artefact, native pause or real end. | No authority from this alone. | A new observation contradicts the previous plan, or the next read still fails to establish a live one. | Drop stale pending decisions. A bounded re-read can resolve transient plans. No replay from residue or automatic retry. |
| ATTACK with or without a moving plan or target | A visible tactical activity. May conceal Stop, Move, Follow or no surviving command. | No blanket override. Keep known orders hard. Treat continuation as an alternative only inside existing permissions. | Visible replacement, assignment change where relevant, loss of eligibility, visible underlying command or expired claim. | With no claim, yield when ambiguous. With a live Stop obligation there is **no universally safe return**. A blind follow can erase a Move. Abandonment can strand STOP. Test that conflict separately. |
| Own pending task, travelling claim or held Stop | We know what we issued locally. Control may have changed. | Only through the existing task and owner and an intact current permission check. | Preemption, mismatching task, new owner, explicit order, incompatible movement or end of the obligation. | Veto before issue without a fresh claim. After issue unwind just the owned resources. On clear supersession do not reissue. Separate moving, holding and release. |

### Comparing architectural approaches

The useful abstraction is a **small contract for checking whether a particular action still has permission**. The five proposed categories mix several independent questions. A member can be a temporary leader, carrying out a mission route, under ATTACK and subject to a bCombat hold all at once. A single ranked “authority” would conflate the source, the obligation, execution and who must clean up.

| Approach | Mission / player overwrite risk | Cost to initiative | Formation and objective continuity | Transfer | Runtime and maintenance | Fit with executor and utility |
| --- | --- | --- | --- | --- | --- | --- |
| Snapshot as issuer classifier | High on matching or concealed orders | Arbitrary exclusions from false positives | Demonstrated errors both ways | Can re-read, history missing | Cheap, brittle classifications | Poor as a gate. Good as current context. |
| Events plus bounded history | Still blind to silent replacements | Group-wide vetoes punish unrelated soldiers | Can notice attachment and edits, no lasting identity | Gaps and stale state on return | Watch only active work. Extra subscriptions and ordering tests. | Useful for invalidation and explanations. |
| Track only bCombat actions and obligations | Protects against self-conflict, insufficient against external changes | Low while scoped to the current task | Records what was borrowed, cannot certify what survived | Invalidate locally and rebuild | Small incremental cost within existing owner | Necessary for issue, preemption and cleanup. |
| Yield on specific ambiguity, retain an explicit unknown | Lowest exposure when declining new work. Already-owned STOP can still conflict. | Can suppress good cover if too broad | Leaves uncertain relationships untouched | Safe cold start with lost opportunities | Small reason set. Needs outcome monitoring. | Good hard boundary. Unknown must stay distinct from free. |
| Preserve current objective and formation without naming the issuer | Misses equal private points if overextended | Allows useful local deviations | Good when the relationship is independently credible | Re-read live group and objective | On-demand checks. No group planner. | Use inside permission limits and score continuing the route. |
| Optional cooperation from mission or framework | Strongest evidence within the declared scope. Stale declarations can also mislead. | Author can explicitly allow a detour | Can state exact point, route, area or exclusion | Requires fresh confirmation on gain | Integration and lifecycle cost for cooperating missions | Optional positive evidence or veto. Uninstrumented orders remain unknown. |

**Minimal shape.** Keep a few facts with the existing task. Which actor, group, leader and local ownership interval made the request? What command, plan, parent and relevant objective were visible? Was a Stop already ours? At first issue check those facts and current permissions together. Record only what this executor actually issued, its phase, what it may release and the observed reason to yield. Discard the evidence on preemption or locality loss. Avoid a second controller or a permanent actor history. A cooperating mission could explicitly declare a scoped restriction or permitted deviation, with its own revision and release. Do not make absence of such a declaration permission.

The [current decision model](../decision_roadmap.md#1-decision-model) and [utility study](utility_ai_literature.md#implications-and-two-discriminating-experiments) already separate permissions, comparison and execution. Restrictions, explicit orders and credible supersession are hard constraints. A known path's progress, current assignment, formation error, responsibility for followers, risk of interrupting an advance and the value of continuing are contextual inputs among **eligible** choices. Compare once in the perceived situation. Preserve task priority for interruption and the executor's final right to refuse. Record why the actual result differed. Never let a high cover score manufacture permission.

### Next decisions

1. **Retain the integrity branch and its atomic first-issue invariant. Defer integration.** The 40 visible conflicts justify the check. Simplifying it away would reopen a demonstrated race. It protects the right *observable changes*, with no demonstrated general protection for equal points, regroup, queued radio orders or underlying commands. Both builds share the return failures. Do not redesign the whole decision layer to fix this boundary.
2. **Separate the moving ATTACK question.** No evidence here attributes the reported regression to misclassification of authority. An accepted request with no new order that launches and is pulled away needs a travel investigation. Reuse the original difficult comparison if recovered, or a qualified high-yield moving control. Keep the guard and replacement assertions in every arm. Isolate one change at a time, first timing of temporary targeting-state changes, then scheduled versus direct first issue if still unresolved. Compare same-build repeats, first actual movement, dwell, command and plan divergence, arrival and later control. A time-to-log match alone is insufficient.
3. **Smallest permission experiment.** Run a shadow check at first issue for a previously self-led planned Move that has visibly returned to a different live formation parent. Record “request stale” alongside the existing verdict. No new commands, delay or universal veto. Test real player regroup, scripted Follow, untouched advancing followers, automatic return and identity changes. If the extra flags are specific enough, test dropping only that pending request. Preserve the existing owner and release policy of any prior Stop. Do not generalise the weaker member-count rule.
4. **Preserve [P2](../decision_roadmap.md#p2) recovery limits.** Keep the leader reservation against voluntary searches, the narrow [idle recovery](../../addons/main/lib/maintenance.sqf) and the guarded [formation refresh](../../addons/main/lib/predicates.sqf). The latter needs an actual follower plan, moving leader on a compatible route and the other combat, ownership and eligibility checks. No broader distance-based reissue, replay of a stale point or automatic follow for a stranded soldier. Measure agreement with later edits, surviving private commitments and cohesion against untouched subjects whenever changing recovery.
5. **Resume unrelated roadmap work.** A general classifier is unnecessary. The blocking follow-ups for a launch decision are the specific ATTACK comparison and short [human verification](probes/movement_authority/manual.md), especially genuine return-to-formation and an active Zeus edit. Before changing buried-Stop release, require a bounded experiment with no-order, repeated Stop, hidden Move, acting leader, ordinary follower and later recovery controls. Before granting any new permission on a transferred unit, validate how that specific obligation is reacquired. No evidence here chooses a safe universal grace period or authorizes an always-on watcher.

## Resume

Two fresh [objective panels](probes/movement_authority/objectives.sqf) per build found a new failure. An edit, deletion with a successor or advance and the ordinary launch shared a frame. The guard stored a point instead of a route and missed 6/6 later turns. Release turned 6/6. A group Move to the same point behaved in the other direction. Check active objectives separately from covered Stops.

**Independent follow-up, before testing.** Challenge a narrow veto only on the pinned guard in a disposable mission. At admission and final check require a self-led AI MOVE with the same LP, no previous Stop claim, and matching the active MOVE point on at least one read. When active index, type, XY or radius differ, compare logging the conflict with refusing only that request through the existing order check. No new command or waiting period. Keep control groups without a request. Rotate positions and compare ordinary and short requests in separate missions. Require both LP and physical travel after a subsequent turn. Count false alarms against otherwise successful returns, remaining errors on unchanged objectives, actual launches and residual claims. Add solo, isolated, acting, incoming alignment and sibling changes. Evidence of benefit warrants a candidate test, never a general permission.

Continue with the isolated launcher. No runtime wiring to revert. Finish reporting the full and light travel comparison, earlier Stop while moving, timing, [Stop grace](probes/movement_authority/grace.sqf) and the objective challenge. Keep logs under `.hemttout/test/authority`. Do not merge or modify either executable baseline.
