# Movement authority

[Research queue](README.md) · 15 December 2026 · v1.26 `9ad144b` · Launch candidate `23b407c` · [Fixture `396acbc` and replay](probes/movement_authority/README.md)

## Answer

**Keep atomic first-issue validation. Defer merging `23b407c`.** The guard prevented all 40 selected stale starts over visible conflicting orders. But when a waypoint changed in the frame of the [scheduled route check](#a-waypoint-can-change-before-the-plan), v1.26 followed the next edit **6/6** times and the candidate **0/6**. It read a new waypoint alongside the old plan, recorded a private return point and later issued it. The difference repeated on a Headless Client (HC). [Earlier edits](#an-edit-without-task-instrumentation) could break **both** builds, even without task instrumentation. These failures are separate from the unresolved ATTACK travel result.

**An owner can often detect a conflict. It cannot reliably identify the issuer, authority or lifetime of a movement.** In [fresh paired tests](#independent-validation-of-a-smaller-check), declining a request when its unchanged plan gained or lost a match to an active MOVE waypoint improved agreement with untouched controls from **10/19 to 18/19** on each owner, including the final formation relationships. It cost ten starts per owner. Two of those cases matched even without the veto. A new equal team order still escaped detection. The [dispatcher](#through-the-real-dispatcher) can still throttle new searches nine seconds after a veto. Test this narrow invalidation in the candidate. Keep ambiguous movement out of any new permission to divert.

| Question | Strongest evidence | Decision |
| --- | --- | --- |
| A. Did something change? | [Repeated personal orders](#known-origins-and-time) could produce a clearing callback. A subordinate radio request could still look unchanged on return. Twelve [new Moves under ATTACK](#commands-concealed-by-attack) produced **zero** command callbacks in the three seconds before target withdrawal. All twelve later emerged. | Veto positive conflicts. Silence, equality and a short history cannot grant permission. |
| B. What does it mean? | An AI-led MOVE exactly at a live waypoint, with other soldiers following, described both an editable route and an independent order. The [release heuristic](#what-a-classifier-would-get-wrong) picked 52/64 turning cases **and 20/48 point-keeping cases**. | Treat relationship, issuer, objective, current activity and restrictions as separate evidence. Protect known restrictions and credible unresolved orders. |
| C. Can we give it back? | The [actual cover task](#interrupt-and-return) changed the later outcome in **14/40** cases on each build. Every subject still responded to a fresh Move. Some groups split by over 100 m. | Decide how a borrowed action can end **before** taking it. Some cases have no demonstrated safe return. |
| Which orders are still at risk? | Each build [started over six hidden Moves](#commands-concealed-by-attack). Even a [moving attacker](#moving-far-under-an-earlier-stop) could still owe a Stop. Another Stop could disappear in [the first three frames of a hold](#another-stop-just-after-arrival). | Require a reason to intervene and a credible return. Neither a tactical label nor an own claim establishes freedom to act. |
| Does this explain the ATTACK travel loss? | [No causal evidence](#travel-without-a-replacement-order). Both builds launched every qualifying request. Too few comparable moving pairs to resolve an arrival difference. | Preserve the late-order protection during separate tests of post-launch travel. |
| Can tracking survive a transfer? | [Both lost and obsolete local history](#multiplayer-and-locality) were observed. Even a personal order could disappear on transfer. | Reject stale local work. Wait for both unit and group locality. Rebuild context on gain. |

High confidence in these counterexamples on [Arma 3 Console 2.22.154089 Stable Linux x64](engine_builds/2.22.154089.md). The [quieter replay](#observer-sensitivity) reproduced the immediate route failure on both owners. No frequency estimate for missions in the wild. Human UI and true Zeus edits need [short human checks](probes/movement_authority/manual.md). The [decision table](#practical-decision-table) describes conservative policy, including where current behaviour is more permissive. The [next decisions](#next-decisions) keep P2 recovery narrow and preserve the roadmap sequence.

**Evidence by question** · [Signals](#what-the-engine-exposes) · [Order signatures](#known-origins-and-time) · [Classification errors](#what-a-classifier-would-get-wrong) · [Return matrix](#interrupt-and-return) · [First issue](#first-issue-and-interruption) · [ATTACK travel](#travel-without-a-replacement-order) · [Locality](#multiplayer-and-locality) · [Cost](#what-would-observation-cost) · [Architectural options](#comparing-architectural-approaches)

## Question and scope

Can a local executor borrow movement while preserving the original obligation? A point can be a group objective, an exact individual destination, a transient slot or several at once. A mission can issue a tactical command. An AI can be advancing the mission. Who initiated the last observable change need not settle what must survive it.

There is a limit even with ideal issuer tracking. Consider two missions running the same `doMove` in the same state. One author requires the exact destination until released. The other permits a brief detour. If the authors never communicate that difference, the engine receives identical instructions. A perfect history of both calls would still leave the permission and intended expiry undecided. This is a design argument. The experiments below ask how far the actual observations fall short even of identifying the active relationship.

The [pre-test plan](https://github.com/cedliang/bCombat/blob/914abe3/docs/research/movement_authority.md#experimental-plan) put three explanations at risk. A snapshot might distinguish obligations. Recent transitions might distinguish otherwise identical states. Both might fail, leaving only direct constraints, knowledge of bCombat's own actions and a few specific invalidations. Challenge each with opposite outcomes, then try the useful rules on different roles, timings or interventions. Require observed stimuli and later behaviour. Stop a universal rule on repeated counterexamples. Keep no-order travel separate from adversarial replacement.

Scope is the movement of an individual on foot. No controller, gameplay change, path optimisation or new production permission. A matching endpoint is a weak result. It takes a later edit, surviving private point, restored parent or other independent challenge to show anything about continuity.

## Prior evidence

[Movement semantics](movement_semantics.md#signal-table) and [benchmark reliability](benchmark_reliability.md#controller-observations) separate commands, plans, travel and arrival. [Command delivery](event_delivery.md#command-changes-during-orders-and-transfer) found issuer-local callbacks and stale replicas. [Temporary leaders](native_formation.md#temporary-leaders), [unstuck ablation](unstuck_ablation.md#implications) and the [recovery controls](../plans/perceived_evidence/recovery.md#one-repeat-can-break-the-next-order) explain why renewing movement can damage it.

The [P2 movement record](../plans/perceived_evidence/movement.md#why-turning-can-still-fail-on-the-candidate) and [release evidence](../plans/perceived_evidence/release.md#attack-can-hide-a-later-order) distinguish a point from a relationship and a buried Stop from a later buried Move. [Cover under fire](cover_freeze.md#does-the-extra-check-fight-a-replacement-order) motivates event-based invalidation. The [integrity implementation record](https://github.com/cedliang/bCombat/blob/23b407c/docs/plans/cover_launch_integrity.md) describes the first-issue scheduling fix and its controls.

An independent comparison supplied with the brief reported 102/104 vs 101/104 cover arrivals in mostly stationary ATTACK, then 77/137 vs 59/137 at matched requests with an existing distant leg. All matched requests launched. Both median delays to the first movement log were 34 ms. Extra losses mostly involved movement away after launch. The optional local `tmp/attack_launch_investigation/tmp/` report, measurements and replay notes were absent. The [coordinator's later record](https://github.com/cedliang/bCombat/blob/b60718a/docs/workpad/cover_launch.md) also reports 51/102 vs 38/102 when both started by `moveTo`, same-release 35/65 vs 34/65, extra observation 63/102 vs 59/102, and live 33/52 vs 35/53. Those figures are prior evidence only. The [travel panel](#travel-without-a-replacement-order) uses a new fixture.

## Reproduction

[Exact commands, files, scoring and rejection rules](probes/movement_authority/README.md). At the start master and origin/master resolved to v1.26 `9ad144b48a22e056dc0c54e07a79a71dbecd2601`. Harness fixed there. A later fetch found `b60718afd6a62dbc7eb5f156fed81fc53e661402` on origin/master. This added documentation, contributor guidance, an offline analysis tool and a mod description change. `git diff 9ad144b b60718a -- addons tools/run_tests.py tools/test_harness` was empty. Keep the research checkout for replay. Its drift check intentionally includes all of `tools`. Unmerged `origin/codex/cover_launch_integrity` resolved to `23b407c0533b89c8ca6e15c3facfe11c5a8486ce`. Both loaded builds identify as 1.26. The launcher builds each from the pinned commit. Native means no CBA or bCombat. Loaded means CBA 3.20.0.261124, bCombat danger FSM and full detail. Server, image and CBA hashes matched the [installation record](engine_builds/2.22.154089.md#installation-fingerprint). The test host here was a Ryzen 9 8945HX, 32 logical CPUs. No v1.25 replay checks changed.

The retained series comprises **124 fresh missions in 24 scenes**. There were 20 unloaded, 53 release and 51 candidate missions. Twenty had an HC, including eight simultaneous server and HC journals and twelve steady HC-owner runs. The original observer is preserved at `77d3fa4e10238fe414ab89e3134a92a1620ccab7`. During development the working fixture changed between batches. For each mission the launcher saved checkout, local probe status, exact injected-file hash, build IDs, configuration and unique run ID. The [audit](probes/movement_authority/audit.py) reproduced those injection hashes against the final fixture and checked both loaded addon digests and the complete run list. The 124 include calibration and zero-qualification scenes. They exclude failed or superseded pilots, the stock suite and later clean replays.

**Replay from `396acbc043a44903fd858be6242f92442265a1b4`** using the [probe instructions](probes/movement_authority/README.md). Use `--formation-task` only to reproduce the original observation overhead. The default omits one [unsupported read](#observer-sensitivity). The original 124 injected file sets reproduced byte for byte with that switch. Across the 24 scene types the readers exported 2,607 result rows, including controls and timing samples.

We also ran **nine clean replays at `77d3fa4`** and **twenty at `396acbc`**. Keep all three sets separate. The [first nine](probes/movement_authority/README.md#original-observer-spot-check) covered the unloaded inventory and prior Stop, both builds twice on the waypoint test, ordinary and forward validation on the candidate and one HC alignment run. The 6/6 vs 0/6 turn result repeated and all three hidden Moves emerged without advance callbacks. The second set tested [sensitivity to the observer](#observer-sensitivity). All three passed the per-mission audit and its rejection checks. The original 124 passed `--series` as well.

For the unmodified release checkout, `hemtt check`, `hemtt build --no-bin` and `python3 tools/run_tests.py self-test` passed. `python3 tools/run_tests.py --hc -j auto` passed **67/67** on nine shards including `test_hc_locality`, no skips or runtime script errors or warnings in the harness verdict. That suite uses the stock registry. It does not exercise these opt-in probes.

Each run packed a disposable VR mission with in-memory overrides for one fresh dedicated process, with a real HC for simultaneous peer observations and selected owner-side repeats. One worker, loopback only, read-only seeded data, HEMTT 1.22.0. No changes to the addon, stock tests or registry. Ordinary scenes use separate west AI groups, AWARE, BLUE, open ground. We remove the stock AI first. All observations are local to group and unit unless testing replicas or a transfer. Counts below use the dedicated owner unless marked HC. Synthetic inputs, sites, exact goals and later outcomes identify the conditions **only** in the observer. The predictors read state or earlier callbacks. No decisions use unseen enemy locations.

Repeated missions, roles and directions are explicit below. Soldiers sharing a mission are correlated. Counts describe these challenges, without binomial significance claims. We buffer the automated traces, distinguish wall and mission time, compare a lighter travel observer, validate the actual builds, roster and mission verdict, and reject incomplete data. See [the probe notes](probes/movement_authority/README.md#validation-and-exceptions) for pilots and diagnostics.

## Results

### What the engine exposes

The [inventory](probes/movement_authority/inventory.sqf) read 3,084 `supportInfo ""` entries and printed 523 matches, including types and unrelated names. A read-only string search in the installed server supplied leads. Strings such as `pathId`, `userStopped`, `planningModeWanted`, `commandCompleted` and `commandFailed` did not give us a callable order ledger. None of the inspected interfaces returned a general issuer, immutable order ID, superseded-command stack, acceptance token or expiry. Other facilities could exist outside this search.

The first column links the BI reference mirror where used. The second records observations in this study unless marked as earlier evidence. The third is interpretation. Bohemia's [2.22 release notes](https://dev.arma3.com/post/spotrep-00120) include command and leadership fixes. They do not establish how an actual player's order appears here.

| Interface or documented role | Measured behaviour | Limit or useful inference |
| --- | --- | --- |
| [`currentCommand`](https://wiki.arma3.io/commands/currentCommand.html) gives the current command type. | MOVE for waypoint, private point, follower and a cover leg. Empty after some follow requests. ATTACK persisted over both Stop and later Move. | Activity label. Neither a unique intention nor a duration. |
| [`expectedDestination`](https://wiki.arma3.io/commands/expectedDestination.html) gives point, planning mode and replan flag. [Planning modes](https://wiki.arma3.io/commands/setDestination.html) distinguish full pathfinding, simpler formation travel and other planning states. | LEADER PLANNED (LP below) occurred for private and shared goals. DoNotPlan could contain the old point or the remote issuer's new point. DoNotPlanFormation moved with the leader. FORMATION PLANNED also occurred in combat controls. 56/184 immediate reads had a true third field followed by two false reads in the same block. | Compare point **and** mode. Do not use the third field as a sequence number. The reads do not establish what changed the flag. |
| `group`, `units`, `leader`, [`formationLeader`](https://wiki.arma3.io/commands/formationLeader.html), `formLeader`, `formationMembers`, `isFormationLeader` | In 22,209 samples of the route panel both formation parents agreed and the self test agreed with `isFormationLeader`. A subordinate could lead a subset while the nominal leader was stopped. | Track parent and actual dependants separately from group leadership. An entire team's personal orders can have the same topology as the route. |
| `formationPosition`, [`formationTask`](https://wiki.arma3.io/commands/formationTask.html), formation shape | The slot could change without an order, including in a silent ATTACK control. The task was NOTHING throughout those 22,209 route reads. The engine explicitly logged [lack of support](#observer-sensitivity) even though the reference lists several outputs. A LINE shape change raised FormationChanged. | Discard the task field. Slot and cohesion error are context. Shape changes are a different event from a member gaining followers. |
| `currentWaypoint`, `waypoints`, type, position, completion radius, name and completion events | New point at old index, same point recreated, completed index outside the array, and moving group without a current waypoint all occurred. | Check bounds and current objective on each consequential edge. Index, count and equal values cannot certify identity. |
| `assignedTarget`, [`getAttackTarget`](https://wiki.arma3.io/commands/getAttackTarget.html), behaviour | A target could be present without ATTACK. A task could also clear both targets while ATTACK stayed visible. | Use attribution to a **perceived** target for tactical context. A target is neither a movement order nor proof of AI initiative. |
| `unitReady`, [`getUnitState`](https://wiki.arma3.io/commands/getUnitState.html), `moveToCompleted`, `moveToFailed`, velocity and position | Equal readiness and unit state survived hidden replacements. Both failed and successful trips could initially adopt the requested point. [Earlier calibration](movement_semantics.md#signal-table) found completion edge and failure limitations. | Measure approach and outcome independently. Readiness or stillness cannot decide whether an order ended. |
| [`stopped`](https://wiki.arma3.io/commands/stopped.html) reads `stop`. `canMove`, `getForcedSpeed`, `checkAIFeature` expose other constraints. | `stop true` set the flag, `doStop` produced STOP without it. PATH off, MOVE off, zero forced speed and the stop flag each coexisted with a settled MOVE. | Apply restrictions independently of the plan. The same lock value written again over a temporary bCombat lock has no observed writer identity. |
| [Group and unit events](https://wiki.arma3.io/topics/Event_Handlers.html) | CommandChanged gave group and string, LeaderChanged group and object, FormationChanged group and string, WaypointComplete group and index. PathCalculated gave object and path array. Local reported per unit. | Callbacks are evidence of an edge on that machine. CommandChanged identifies neither subject nor issuer. Path calculation is work on a path, with no order provenance. Group and unit ownership can disagree during transfer. |
| Other leads | `assignedGroup`, [`commandingMenu`](https://wiki.arma3.io/commands/commandingMenu.html) and `getUnitMovesInfo` appeared in the inventory. The menu query exposes an open UI menu. [Move info](https://wiki.arma3.io/commands/getUnitMovesInfo.html) concerns animation and gestures. [Vehicle move info](https://wiki.arma3.io/commands/vehicleMoveInfo.html) concerns vehicle commands. The [curator waypoint events](https://wiki.arma3.io/topics/Event_Handlers.html#curatorwaypointedited) describe specific UI operations. | No demonstrated general infantry provenance. The manual recorder listens for curator placement, edit and deletion. Their value and locality for real orders require a client. |

**Other facilities reviewed, without runtime attribution tests.** The inventory also contains [`currentTask`](https://wiki.arma3.io/commands/currentTask.html), `taskDestination`, `waypointScript`, `waypointStatements`, [`diag_activeMissionFSMs`](https://wiki.arma3.io/commands/diag_activeMissionFSMs.html) and `getFSMVariable`. The reference describes a task handle for the person and a list of running mission FSMs with state and timeout. We found no general link from either to the soldier's current plan. An identified framework could supply such a relationship by agreement. Inferring it from waypoint code, a coincident task destination or an active script name would add assumptions about that mission.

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

Call “route” a positive prediction of the later turn. The [v1.26 return rule](https://github.com/cedliang/bCombat/blob/9ad144b48a22e056dc0c54e07a79a71dbecd2601/addons/main/lib/predicates.sqf#L279-L291) required an AI-led group, both parents self, at least two formation members, a MOVE waypoint and LP within 0.1 m. The [reader](probes/movement_authority/summarize.py) reproduces that test in these AI-only cases. It selected a return method and gave no permission to divert. See [the subsequent decision](../plans/cover_launch_integrity.md#editable-routes-and-overlapping-cover-moves) for the change to the follower requirement.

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
| Follow nominal leader | 6/6 | 2/4 | 0/8 | For a nominal leader this is self-follow. Both acting leaders acquired the nominal parent but ended STOP, with 82–86 m group spread. Scored unknown after some travel. |

**Travel without a release command.** Two additional [native missions](probes/movement_authority/lend.sqf), eight contexts per method per mission. No Stop or restoration. Count a visit within 2.2 m of the 10 m side point before the edit at 12 s. Then observe for 16 s. All 16 untouched subjects supplied a directional control, none visited the side point.

| Mechanism | Visited / 16 | Visited and matched control / 16 | Limit |
| --- | ---: | ---: | --- |
| `doMove` | 16 | 8 | All eight private obligations changed. All eight route and attachment cases matched. |
| `moveTo` | 14 | 1 | A solo case matched once. Some units ended with no command or resumed the wrong activity. |
| `setDestination` LP, force replan | 0 | 0 | 16/16 matched the later control. None made the detour. |
| `setDestination` LEADER DIRECT, force replan | 6 | 6 | 16/16 matched the later control. Only regrouped subjects made the detour twice. Two visits were marginal at 2.17 and 2.19 m. |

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

At `9ad144b` [cover](../../addons/main/lib/task.sqf) could claim movement before the scheduled hop probe finished. At [`23b407c`](https://github.com/cedliang/bCombat/compare/9ad144b...23b407c) the task retains the pre-launch evidence and prior Stop policy. The new `cover_launch` checks current task identity and **unit** locality, eligibility, Stop continuity, order, destination permissions, player and contact constraints. It defers the movement claim to an unscheduled check through the first native issue or the hop's start callback. A veto can unwind the pending task without rejoining through a replacement command. The later [owner](../../addons/main/lib/owner.sqf) and hand-back checks still face the same observable ambiguity.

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

The guard's **40/40 vetoes on the first two rows** and the physical controls support keeping the timing invariant. The waypoint case here deliberately waited 0.2 s. The [immediate edit](#a-waypoint-can-change-before-the-plan) behaves differently. Both immediate radio Stop vetoes had STOP by the helper's last read, including one still empty at the earlier return sample. All six starts had an empty last read. In release run `c1626127b8` lane 21 the STOP callback was at 6.155 s, the movement log at 6.288 and the hold at 11.634. Its final STOP 7.67 m away was the cover hold. Requiring equality on every live destination would also fight normal slot changes. Only observable constraints can be protected in this critical section. It cannot serialize future engine acceptance of a radio command.

**Two narrower checks, evaluated offline.** Both start at an LP MOVE led by the actor. Compare the request read with the read just before returning from the injected probe. The scheduler can still intervene. No new production check was installed.

* Both formation parents changing from self to the same other member while the command becomes empty, JOIN or MOVE would flag all 16/16 Follow cases on the guard. It spared all 40 unchanged or sibling controls. Only 24 of these began on an LP MOVE. All Follow cases were AI-led. In the independent travel-only panel, a similar return to another parent happened five times without a new Follow request. Different window and mechanisms. This can question a pending request, never certify a player order.
* Going from dependants to leading only self flagged all 16 equal individual replacements on the guard, including eight already vetoed, and none of the eight equal team replacements. In the aligned route panel the same rule caught 20/48 private points and flagged 8/64 valid routes where siblings split or stopped. Losing followers can be someone else's order. Do not make this a permanent prohibition.

### A waypoint can change before the plan

**A new reason to hold the branch.** At the scheduled boundary, an edited group objective can already be visible while the actor still reports the old plan. The order snapshot does not contain a waypoint. On release, the task has already recorded whether to return to a shared route. On the candidate it makes that decision inside the final launch check. A MOVE waypoint is allowed, the old LP still matches the request, and the guard can commit with **different evidence for return**. This explanation predicts the stored claim, the eventual command and the later turn. It does not require the task to issue late or another command to arrive during the atomic section.

[Objectives](probes/movement_authority/objectives.sqf) paired controls without a request and leaders offered 19 m east. Two missions per build, three or five members, original goal 265 m north. Use the real scheduled probe and read the recorded prior point and group field just before native travel. No sleep after editing unless specified. Change the active point again about 14 s after submission. Require the LP and more than 10 m along the appropriate axis in the next 17 s. Group plan and travel must agree. All six immediate route edits on **each** build shared the first issue frame.

| Change between request and issue | Untouched obligation | v1.26 | Launch candidate |
| --- | --- | --- | --- |
| Move active point, delete with successor or advance | Follow the second turn | 6/6 issued, shared, followed self and turned | 6/6 issued, saved old **point**, replayed it and missed the turn |
| Same edit with 0.2 s to settle | Turn | 2/2 started but ultimately turned | 2/2 vetoed and turned |
| Change type to HOLD with cover outside area | Resume route after area restriction is lifted | 0/2 started, both turned | 0/2 started, both turned |
| No edit, append future point, or refresh current XY | Turn | 6/6 shared and turned | 6/6 shared and turned |
| Existing individual Move to same XY, then immediate edit | Keep private point | 2/2 kept it | 2/2 kept it |
| Existing **team** Move to same XY, then immediate edit | Keep private point | 0/2 kept it, both followed self | 2/2 kept it |

The release gained 83.2–84.3 m west over the last interval in the six immediate route cases. The guard gained 77.1–82.1 m **north**. Some westward motion returning from cover was plausible on both. No remaining claim could explain the guard's continuing LP at the old point. The team reversal is a direct objection to simply restoring the old classification earlier. Neither build preserved the whole team. After cover every other member in these team cases followed member 1, while all members followed member 0 in the controls. Keeping the lead actor's point did not preserve its dependants.

```text
objectives guard c391d904ed, lane 3
frame 287     request          LP [3360,2065]   MOVE WP 1 [3360,2065]
frame 288     after edit       LP [3360,2065]   MOVE WP 1 [3155,1845]
frame 288     before travel    prior [3360,2065], shared false, unscheduled
t=12.035      holding
t=18.322      released by doMove prior move
t=20.851      another edit
t=37.980      still            LP [3360,2065]   MOVE WP 1 [3070,1765]
```

#### An edit without task instrumentation

[Independent script](probes/movement_authority/unwrapped.sqf), two missions per build, five groups per condition per mission. No wrapping an addon function, waiting inside a task or listening for unit or group events. The mission uses the [manual 19 m offer](probes/movement_authority/offer.sqf), records the owner log, claim and issued value immediately before the edit, and leaves the plan unread during launch. A second edit at +15 s tests the next 18 s. The same LP and 10 m criterion applies. This still imposes a burst of 25 submissions and includes request logging.

| Timing of first edit | v1.26 starts / missed turns | Candidate starts / missed turns |
| --- | ---: | ---: |
| No cover, edit next frame | 0 / 0 | 0 / 0 |
| Cover, no first edit | 10 / 0 | 10 / 0 |
| Within submission block | 0 / 0 | 0 / 0 |
| EachFrame, exactly +1 | 6 / 6 | 6 / 6 |
| Independent scheduled script, +1 or +2 | 5 / 4 | 3 / 3 |
| About a second later | 10 / 0 | 10 / 0 |

Each cell has ten cases. **Both builds can lose the route before the claim.** In all 19 misses the last entry at the edit was `requested`, with neither a claim nor a recorded movement yet. The start log had the same mission time as the edit. Every one later logged `doMove prior move`. All 40 one-second or uninterrupted cases returned by self-follow. The one scheduled release case that turned after starting was already moving when edited. There were no remaining claims. The next-frame cases alone varied from 5/5 misses in the first mission to 1/5 in the second on each build. The controlled build difference above is specific to the **later** window, after v1.26 has chosen its return. Comparing only the two builds would miss the shared defect. This supports comparing admission with first issue, including changes **before** the scheduled probe.

#### Test of a narrow veto

[Protocol before testing](https://github.com/cedliang/bCombat/blob/0f1c5ea/docs/research/movement_authority.md#resume) · [Disposable experiment](probes/movement_authority/recheck.sqf). On the guard, compare three groups per history. Leave one alone, log the extra check on the second, apply it to the third. Both instrumented groups use identical code until the verdict. Read the initial situation in the unscheduled submission block. At the existing unscheduled order check for first issue only, first require the original comparison to pass. Use only these observations for the additional veto.

1. Both reads concern the same self-led AI MOVE with the same LP XY, local group and unit and no existing cover Stop claim.
2. The active waypoint changed in index, type, XY or radius. Ignore a change solely to the number of future points.
3. On either read this LP aligned with the active MOVE point within 0.1 m.

If all three hold, let the existing order veto decline that request. No new travel or return command. No inference of a human issuer. The fixture adds a temporary wrapper to the mission only. A turn at about +15 s, then a further 18 s of travel, challenges the result. Compare with the untouched direction using LP and over 10 m net travel. The initial private point is now 320 m north. This includes independent roles, the reverse alignment case, changes to other members and repeated commands.

| Histories in four dedicated guard missions | Matched control, observe only | Matched control, veto enabled | Interpretation |
| --- | ---: | ---: | --- |
| Turn or advance, solo, isolated, acting leader | 0/20 | 20/20 | All twenty vetoes preserved later turns. |
| Edit **onto** an existing team point | 0/4 | 4/4 | The apparent route at first issue was a point obligation. |
| Edit away from an individual or team point | 8/8 | 8/8 | Eight foregone starts with the same actor outcome. Check the group below. |
| All siblings stopped while this leader's waypoint stayed put | 0/4 | 0/4 | No objective change. Lost followers changed the return choice. |
| New equal team Move while pending | 0/4 | 0/4 | No objective change. Shared-route return erased the point. |
| Append, refresh or unchanged | 12/12 | 12/12 | Both let all twelve start. |
| Settled edit | 4/4 | 4/4 | Existing order check already declined these. |
| **Total** | **24/56** | **48/56** | Starts and logged arrivals fell from **52 to 20**. |

**Group check after scoring the actor.** Also require exact agreement with the control's final command and both formation parents for every member. This changes the comparison to **20/56 vs 48/56**. Four of the eight apparently unnecessary vetoes preserved the team structure. In all four team histories the other two members followed member 1 after travel, versus member 0 in the controls and veto arms. The remaining four individual orders matched on all these fields either way. These are final relationships, with no separation or continuous cohesion criterion.

In the observe-only arm, count an extra flag as a prediction of a failed actor return among the 52 that passed. There were **24 hits, 8 false alarms, 8 misses and 12 correct negatives**. A different offline rule, changing the existing shared-route predicate while retaining the LP point, gave 20, 4, 12 and 16. It caught the sibling cases but missed solo and isolated routes. Combining either warning gave 28, 8, 4 and 12 on this same sample. The last two rules are exploratory. A correct return in a paired group does not establish that the omitted detour was authorised or valuable.

All 112 requests ended with no movement claim, task, active hop or recorded stance. Two missions used 19 m requests and two used 8 m. **All first starts used doMove**, including the short cross-stride cases where the hop could not blend. Later travel can change method. For example `7cb537cf0c` lane 34 started by doMove at 8.137 s and logged a snap hop at 9.668 s. A short request is insufficient evidence of a hop. The extra check can reduce specific damage, at a real cost to initiative in these deliberately hostile cases. These frequencies are unsuitable for estimating how many requests it would suppress in play.

#### Actual forward hops

Two further missions aimed the same 8 m request **along** the stride. Only the disposable submission helper's point changed. All 34 actual starts logged a direct hop. Later checks could now prevent the same return error even after a stale start.

| Forward offers, 28 per condition | Started | Logged holding or arrival | Matched the later control |
| --- | ---: | ---: | ---: |
| Extra check observed only | 24 | 16 | 22 |
| Veto enabled | 10 | 10 | 24 |

The ordinary order check failed four times per condition, including two cases each where work crossed frames during the immediate edit. They were different actors. Of the 24 starts with observation only, 14 carried an extra flag. Eight of these hops subsequently logged `order replaced` 67–200 ms from the edit and ended on the correct route. Four completed and correctly kept the old personal point. Two completed but lost a team point when the waypoint was edited onto it. An early veto can prevent an unwanted start even where final direction alone would credit the original checks. The other four discrepancies in **each** condition were the sibling and same-team cases with no active objective change. Adding the same final roster criterion gives **20/28 vs 24/28**. The two team histories again split. Restricting to 22 histories where both arms passed the original final check with the same extra flag gives **14/22 vs 18/22** including the roster. No general equivalence between walking and hopping follows.

#### Through the real dispatcher

[Plan](https://github.com/cedliang/bCombat/blob/4e50ae7/docs/research/movement_authority.md#resume) · [Dispatch](probes/movement_authority/dispatch.sqf). The earlier task helper bypasses [cover_dispatch](../../addons/main/lib/suppression.sqf). In two more dedicated guard missions we submitted fixed permitted spots 19 m east through that function, with the same disposable judge. All 32 offers logged admission and reserved their spot. No cover search or ranking. Groups had three members with the first goal 280 m north. All 16 untouched leaders responded to the second turn. All scheduled edits except the deliberately settled ones reached the final order check in the edit frame.

| First change | Shadow starts / later turns | Extra veto starts / later turns |
| --- | ---: | ---: |
| Turn west, change only type MOVE → SAD, or delete sole active point | 6 / 0 | 0 / 6 |
| Change only completion radius 0 → 22 m, or advance to a same-point MOVE at a different index | 4 / 4 | 0 / 4 |
| Delete current MOVE with identical successor reusing its index, or no change | 4 / 4 | 4 / 4 |
| Turn and allow 0.2 s to settle | 0 / 2 | 0 / 2 |

Change SAD back to MOVE or add and activate a new point after deletion for the second turn. All six misses used `doMove prior move`, went 78.67–87.03 m north in the next 18 s and split the other two members onto member 1. Every shadow start that turned used self-follow. A **type change at identical coordinates** was enough for this failure. Radius-only and index-only changes in this setup cost starts with no observed protection. The initial and live tests of “does this same self-led LP match an active MOVE?” differed on the six misses and none of the eight other shadow starts. That simpler check is exploratory here. It would have made the same extra decisions as the wider rule on the earlier walks and hops. Existing area and objective restrictions still apply in every case.

**Veto cost.** Four offers failed the existing comparison and ten the new veto. At +1 s all 14 had cleared the reservation, task, stance record, movement claim and hop. Each still carried the admission timestamp **ten seconds in the future from submission**. Both request and hit snapshots in [cover_situation](../../addons/main/lib/utility.sqf) reported `canMove` true yet search `throttled` at +1 and +9 s. At +10.3 s only hit was ready, at +11.3 s both were ready. All 16 untouched actors were ready at each read. Example from `fc406e61ff` lane 2, admission at 6.794 s, check time 16.794 s, throttled at 15.796 s, hit ready at 17.121 s and both ready at 18.115 s. These were situation reads with no shooter, injury or second request. They measure the gate. The rate of lost reactions in combat is unknown. This matters to **existing** vetoes too. A proposed change to this timestamp would need its own ownership and preemption checks. Another action may already have written it.

**From the code.** A throttled [incoming reaction](../../addons/main/lib/suppression.sqf) skips the normal pool of new cover options and also excludes the otherwise eligible smoke alternative in [cover_choose](../../addons/main/lib/utility.sqf). Held options can remain. Contact has a separate search rule. The [candidate's early refusal](https://github.com/cedliang/bCombat/blob/23b407c/addons/main/lib/task.sqf#L1556-L1564) exits before the shorter cooldown and retry path for certain later ATTACK failures. Check a real incoming opportunity after refusal separately before changing the shared timestamp.

#### Independent validation of a smaller check

[Rule fixed before these runs](https://github.com/cedliang/bCombat/blob/ef94310/docs/research/movement_authority.md#resume) · [Validation mission](probes/movement_authority/alignment.sqf). Keep the same eligibility and original order checks. Compare just one fact about the **same** self-led LP point at admission and final issue. Does it match a currently active MOVE within 0.1 m? The two LP XY arrays must be equal. Only the plan-to-waypoint comparison uses the tolerance. Veto a pass if the answer changed in either direction. A missing waypoint is a non-match. An ineligible observation is outside this additional rule. The test never grants permission, changes a command or infers an issuer.

Two fresh candidate missions per owner, four-person groups, real dispatch 19 m west, initial plan 340 m north and a second turn east at +15 s. The mission edits the point independently before dispatch, on the next frame, or a second later. No hook or pause at the scheduled probe. The temporary final comparison and submission reads still add work. Reverse order in the second mission. Require the same later plan, over 10 m on its axis in 18 s, and separately the same final commands and both parents across the group.

| Per owner, identical counts on server and HC | Offered | Reached and passed original final check | Extra flags | Started | Actor matched | Also roster matched |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Observe | 24 | 20 | 11 | 20 | 16 | 14 |
| Apply | 24 | 21 | 11 | 10 | 22 | 22 |
| Observe, comparable subset | 19 | 19 | 10 | 19 | 12 | 10 |
| Apply, comparable subset | 19 | 19 | 10 | 9 | 18 | 18 |

Count a comparable pair only if **both** reached and passed the existing final comparison and the two flags agreed. The arms are different groups. Timing can differ even within a mission. Of the five omitted pairs per owner, both early edits failed at startup in both arms. For the ordinary next-frame turn only one arm reached the check in each mission, in opposite directions. In the first mission only the veto arm reached it on an equal new team order. All seven startup refusals per owner logged `new order before launch`. Do not credit them to the new rule.

In the 19 comparable pairs per owner the shadow arm produced **8 true warnings, 2 false warnings, 1 miss and 8 correct negatives** relative to the later direction plus roster. The ten flagged cases preserved six directions and two further team relationships that shadow lost. In the remaining two the individual point and roster matched either way. All four radius-only or index-only comparisons started and turned on both paths. A new equal team Move still fooled both paths, including the enabled one in both missions. All 96 offered subjects across the two owners ended without a task, claim, hop or recorded stance. The narrow rule cannot recover a change that never crosses its observation boundary. These numbers support a regression experiment. The selected histories, small number of missions, high submission density and correlated scheduling preclude a deployment rate or a general safety claim.

### Another Stop just after arrival

[Stop timing](probes/movement_authority/grace.sqf) tests a different boundary. Two missions per build. A second member moved toward cover 9 m away. At intervention it had travelled 7.26–8.41 m net from the start. Index timing from the frame recorded by [owner_note_issued](../../addons/main/lib/owner.sqf) for its arrival Stop. Give the outside order either from the deliberately nested observer just after logging the hold (frame 0), or from EachFrame at +1 to +5. The exact offsets were achieved. Record the blank **inside** NO CMD after the injection marker. Exclude the original Stop's own clear, even on the same frame. At nine seconds from submission expire any surviving hold through the normal helper and rejoin, then observe eight seconds more.

| Order | When the actor cleared relative to the mod Stop | Outcome across four missions |
| --- | --- | --- |
| Repeat `doStop` | Synchronous at +0 through +3 | 0/16 ended STOP. The claim survived and release followed the anchor. |
| Repeat `doStop` | Synchronous at +4 or +5 | 8/8 ended STOP. The watcher released the claim without commands. |
| Repeat subordinate `commandStop` | One frame after issue, at +1 through +3 | 0/12 ended STOP. |
| Repeat subordinate `commandStop` | One frame after issue, at +4 through +6 | 12/12 ended STOP. |
| Different `doMove` | Synchronous at +0 through +5 | 24/24 kept west LP. Even a missed clear left a different visible command. |
| No input or Stop another member | No observed subject clear from the intervention | 24/24 followed the anchor and ended empty. |

The replacement Stop cases that ended empty moved 6.36–7.94 m from the intervention position, compared with 0.84–1.69 m for the cases ending STOP. The dividing line was **when the clear was observed**, which could be later than the request. This fits the source's `> 3` frame test. Both builds share it. Frame zero is an artificial opportunity. Frames one to three demonstrate the problem without injecting inside a mod function. These trials show a conflict with an actual scripted request. They do not identify the surviving internal Stop. A persistent claim is evidence of an outstanding responsibility. It cannot prove exclusive ownership. Reducing the grace interval without measuring the mod's own delayed callbacks risks abandoning its own Stop.

### Commands concealed by ATTACK

[Calibration](probes/movement_authority/calibrate.sqf) and [fixture](probes/movement_authority/fight.sqf). Nine isolated four-soldier AI groups 3 km apart. COMBAT, RED, nominal leader PATH disabled, firing disabled, immobile harmless contact explicitly revealed to each group. The driver never assigns an attack target or scripts the initial tactical destination. Require a subordinate with an engine attack command and either target query matching the group's own contact. Reject other contacts. This establishes AI-generated engagement in the artificial situation. The observations cannot distinguish a specific leader instruction from an internal planner decision. At the open 220 m calibration site 252 subordinate samples saw a target outside ATTACK and zero qualified as an attack. Counting targets alone would fabricate trials.

[Hidden order trials](probes/movement_authority/hidden.sqf) crossed two native and two release missions per condition. Rotate requests between sites. Issue an individual Stop to **each** subordinate before introducing the 90 m contact in `prior` and `unwind`. The first qualifying attacker was the second member at all 72 sites in these two panels. Check STOP before contact, then require the engagement. Insert a new order, sample immediately and at consecutive frames, delete the contact after about three seconds and watch for at least fourteen more. Require the specific west LP, with physical progress reported separately.

| Initial Stop, then ATTACK, then input | Valid / attempted | Group command event before withdrawal | Later behaviour with no intervention |
| --- | ---: | ---: | --- |
| No change | 8/8 | 0/8 | 8 STOP |
| Sibling Move | 4/4 | 2/4 | 4 STOP for the subject |
| New `doMove` west | 8/8 | 0/8 | 8 west LP |
| New `commandMove` west | 4/4 | 0/4 | 4 west LP |
| Repeated Stop, direct or radio | 8/8 | 0/8 | 8 STOP. Cannot tell whether a second Stop was accepted. |
| Follow leader | 4/4 | 0/4 | 4 empty |

All 36 stayed in the observed engagement during the dense window. For **11/12** new westward Moves **every one of 27 fields** was unchanged from the pre-order read through 91–92 frame intervals. The other changed only formation position. Seven of eight no-input controls were equally featureless and one changed that same field. Neither the group command/parent roster nor the sampled waypoint changed in any of the twelve. No path callbacks for these Moves. The west LP was first visible in group callbacks 7.547–9.076 s after issue, after withdrawal. Periodic samples found it 33–199 ms later, at 7.680–9.109 s. All twelve gained 16.46–23.27 m toward the requested point. No always-on poll of these fields can be assumed to close this gap.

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

**Counterexample to generalising.** In `hidden` there was no seeded Stop. At 90 m all 18 subjects qualified. Four Moves after a Stop issued *during* ATTACK and two direct Moves without that Stop never showed the west LP. All 18 ended empty. At 430 m only 13/18 qualified, including 3/6 intended westward cases. Both radio sites and one direct site missed the stimulus. All three qualified Moves appeared. Both bare direct orders already showed MOVE on the synchronous read. The one after a Stop stayed layered. Different range, plan, order sequence and team context. Here the during-ATTACK Stop applied only to the chosen actor. Silence can mean a buried order or a request that never surfaces. The contrast does not isolate one cause.

**Actual launch over a hidden order.** In [masked](probes/movement_authority/masked.sqf), with the prior Stop and genuine ATTACK at entry, inject at the same scheduled boundary as above and wait 0.2 s. All 36 sites qualified. The prior Stop here was a scripted **external** order, with no existing bCombat Stop claim. For every cover offer the visible command remained ATTACK across injection, with unchanged point and mode and zero command events in the gap. On the release the two target features were already off and both target readings were gone in 10/10 offers. On the guard the features and assignment were still present in 10/10. Requiring assignment again *inside* the gap would condition away this implementation difference.

| Westward replacements | Control without cover | Started cover by `moveTo` | Later west LP with cover |
| --- | ---: | ---: | ---: |
| Release, two missions | 4/4 west | 6/6 | 1/6 |
| Guard, two missions | 4/4 west | 6/6 | 0/6 |

The control mix per build was two direct and two radio Moves, compared with four direct and two radio under cover. All eight controls progressed west. The exception on release had a radio Move, travelled 14.89 m east first, logged abandonment for order replacement and later gained 9.17 m west. The other eleven lost the observed west outcome. The experiment compares whole interventions. It cannot assign loss specifically to issuing `moveTo`, the subsequent hold or the eventual return. It demonstrates that even a *confirmed tactical activity* can coexist with a different obligation.

**The earlier order alone matters.** Across builds, with no further input 4/4 untreated actors ended STOP versus 0/4 given cover. With another Stop it was also 4/4 vs 0/4. The eight cover actors released via `doFollow anchor` and ended empty. These outcomes cannot prove the repeated Stop was accepted. They show that a duty present **at admission** can be lost even without a later replacement. This differs from clearing a Stop that bCombat itself issued.

### Travel without a replacement order

[Travel](probes/movement_authority/travel.sqf) asks a different question. No scripted Stop or Move before the challenge, no injected replacement. At 90 m (still) or 220 m (march), require the AI-generated command, assignment and LP continuously at observation cadence for at least half a second. Also require a stationary actor within 8 m of its plan and speed below 0.3 m/s, or an actor moving over 1 m/s on a 30–1,200 m leg. Require at most 0.3 m displacement for still, at least 0.5 m for march. Observe for 22 s for a qualifying actor, at most one per site. Missing actors remain missing. Submit the same real `request` to a point 16 m sideways and 2 m back, with direct hops off. No changes to the ranking of cover.

The full observer wraps travel, attaches events and samples the actor and claim at about 0.1 s. The lighter observer keeps the same submission, position, task and owner-log checks, without the observer hooks and detailed frame sampling. The ordinary task and engine observers still run. Count a logged holding or arrival separately from a physical sample within 2.2 m by 21 s. In-task samples can miss the threshold between polls, and a later visit is not necessarily due to the task.

| Condition, fresh missions per build | Eligible / sites | Starts | Logged holding or arrived | Within 2.2 m by terminal log | Within 2.2 m by 21 s |
| --- | ---: | ---: | ---: | ---: | ---: |
| Still, full, 2 | 18/18 vs 18/18 | 18 vs 18 | 18 vs 18 | 11 vs 8 | 18 vs 18 |
| Still, light, 2 | 18/18 vs 18/18 | 18 vs 18 | 18 vs 18 | 10 vs 11 | 17 vs 18 |
| Moving, full, 8 | 12/72 vs 18/72 | 12 vs 18 | 10 vs 12 | 5 vs 10 | 10 vs 12 |
| Moving, light, 4 | 5/36 vs 5/36 | 5 vs 5 | 3 vs 3 | 2 vs 3 | 3 vs 3 |

Release first in each pair. Under light observation the two jointly eligible moving sites split between a shared arrival and a shared loss. Only the arrival matched on actor index too. The task attributed one light loss to being pulled away and one to timeout on release, both losses to being pulled away on the guard. Only one moving site on each build qualified at the same site and cycle with both observer settings. Both comparisons involved different actors. This checks for gross observer effects, with too little overlap to exclude smaller ones.

**Eligibility was at submission.** Each poll had to meet the engagement and motion predicates. The state could still change between reads. The rule did not require a stable endpoint or forward progress toward it. In full moving cases 0/12 vs 2/18 changed the reported point by more than 0.25 m between the two qualifying endpoints. Of the others, 1/12 vs 6/16 moved away from that point. At the first instrumented travel call two guard plans were at the actor's feet and a third actor was moving at 0.91 m/s. All three arrived. A post hoc restriction to unchanged endpoints, closing at submission and still over 1 m/s with a distant plan at first issue gives 9/11 vs 6/9 logged arrivals. This conditions on a post-admission observation affected by the build. Retain the original denominators.

In the fully observed moving arm all **30/30** started by `moveTo`, returned the new goal immediately, and showed ATTACK at every active poll. The median delay to the first movement log was 33 ms on both builds. The first travel hook was one frame after submission in all 30. A repeat was logged in 12/12 vs 17/18. Only the first reassertion is logged there. Requested legs began with existing plans 397.7–757.3 m away on release and 277.0–693.4 m on the guard. All eight non-arrivals timed out. The guard called the first move unscheduled, release scheduled. In both, the movement claim was present at that call and targeting features were already off.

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

The guard's 12 logged arrivals and 12 visits are different sets. Trial `9bf88a6f2e` site 2 timed out, then came within 0.24 m at +19.17 s. In `03d072f39f` site 0 the task logged a hold despite a sampled minimum of 2.46 m through 21 s.

The [original trigger for escalation](https://github.com/cedliang/bCombat/blob/914abe3/docs/research/movement_authority.md#experimental-plan) was a repeatable visit loss of at least ten percentage points. At 21 s the full moving comparison is 83.3% vs 66.7% on different populations. The light comparison is 60% vs 60%. The very few jointly eligible sites do not demonstrate that loss. Neither equivalence nor a branch effect is established here. The larger prior comparison remains an unresolved warning. These tests identify **no causal link** to interpreting movement authority.

### Moving far under an earlier Stop

Could the distant leg itself certify freedom to act? [A separate challenge](probes/movement_authority/veiled.sqf) put all three subordinates under a scripted Stop **before** contact. Use a 430 m contact with three concrete walls 4 m in front of it, as in the successful calibration. Require the moving ATTACK criteria above, confirm the earlier STOP, rotate which sites get an actual 16 m side request and leave the others alone. No further mission order. Remove the contact after 21 s. Observe through about +38 s at roughly 0.1 s intervals. Six fresh missions, three per build, seven qualifying sites of nine each. Every selected actor was the second member. All 42 were still in ATTACK at removal.

| Movement under earlier Stop | v1.26 | Candidate |
| --- | ---: | ---: |
| Untreated, ended STOP | 7/7 | 7/7 |
| Offered, launched by `moveTo` | 14/14 | 14/14 |
| Offered, logged holding | 6/14 | 6/14 |
| Offered, within 2.2 m by 21 s | 7/14 | 6/14 |
| Offered, task logged pulled away / timeout | 4 / 4 | 7 / 1 |
| Offered, later STOP sampled / final STOP | 0 / 0 | 1 / 0 |

Untreated troops had plans 371–795 m away and moved as far as **21.13–61.74 m** from submission before contact removal. STOP reappeared by +21.27 s in every case. All 28 interventions logged `doFollow anchor` and ended empty. One guard subject (`3b5d39abfa`, site 7) showed STOP briefly at +21.17 s while still held. Its release followed about 2.3 s later. The last twenty readings span little movement in **either** condition. Endpoint displacement at most 0.13 m. Final inactivity alone would miss the different commands. The result supports loss of the original **observable Stop outcome** at the end of a complete intervention. It cannot resolve which Stop, if any, was still on an internal stack.

At eleven jointly eligible offered sites there were three joint arrivals, three joint losses, three release-only arrivals and two candidate-only arrivals. This panel had a prior external Stop, screened sight lines and different planning conditions. It is strong evidence against reading tactical travel as permission. Keep it separate from the no-order travel comparison.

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

**Transfer.** Each of the four paired missions moved three groups to the HC and back. A separate route group remained server-owned. All 144 unit Local observations had the expected unit flag. In 48 the group local flag still disagreed. This happened on the first callback per group, peer and leg (member 0 in 48/48), never on the next two (0/96). Wait for unit **and group** to agree again before relying on group evidence. This is a recommendation beyond the candidate’s explicit unit-local launch test.

| Role at transfer, eight legs | Transferred | Remained on server |
| --- | --- | --- |
| Waypoint leader | 8/8 kept the plan, turned after later edit and gained over 21 m on the new axis. | 8/8 kept and turned. |
| Member moving to a separate point | 0/8 retained that LP immediately or at +6 s. All attached to the leader by +13 and gained over 20 m along the edited route after +6. | 8/8 kept their own point across the edit. |
| Stopped member | 0/8 retained STOP. All moved north over 22 m by +6 s and then turned with the leader. | 8/8 remained stopped, zero displacement. |
| Extra group with actual bCombat-held STOP | Two outbound release-build trials. Both held the movement claim before transfer. Neither peer showed the claim afterwards. The new owner read empty and no claim returned on reacquisition. | Separate native Stop controls in the mobile group also lost STOP. No matching bCombat claim on the static group. |

The diagnostic deliberately left private variables on the route group. The first incoming owner read no stamp on all 12 members across missions. On return the server read **its own obsolete first stamp** on all 12, despite the second stamp made on the HC. Losing history and resurrecting obsolete history are both possible. Clear local observation state on loss, invalidate scheduled work, rebuild on gain and give the new interval an identity old callbacks cannot satisfy. Never infer permission from missing evidence or replay the departed peer's coordinates. A framework with durable intent must reassert it explicitly. Discard order evidence separately from **cleanup duties**. The [release lifecycle](../../addons/main/lib/unit.sqf) deliberately retains local AI override snapshots to restore on reacquisition. These findings complement the [earlier transfer controls](event_delivery.md#what-survives-a-transfer), where even physical motion could outlive the reported order.

**Fresh HC-owned contexts.** To distinguish owner effects from the act of transfer we also ran [the same scenes on the HC](probes/movement_authority/hc.sqf) from creation to cleanup. Twelve fresh owner missions including the two alignment repeats. The server checked the reply from the named headless owner. We required its own build and settings header, no interface, local groups and units in the samples, and a clean verdict.

| HC comparison | Observations |
| --- | --- |
| Prior Stop under ATTACK, release, two missions | 18/18 qualified. All six westward requests unchanged across all 27 fields for 150 observed frame intervals, zero command or path callbacks in the window. All emerged and gained 17.91–23.20 m. |
| Immediate objective change, two missions per build | Same-frame result repeated. 6/6 turns on release, 0/6 on the candidate. Both candidate settled edits were vetoed. Team points again went the opposite way, 0/2 vs 2/2 retained. All four team interventions split the formation. |
| Stop grace, guard, two missions | Same observed boundary. 0/14 repeats clearing by +3 and 10/10 clearing later ended STOP. All twelve different Moves remained MOVE. This is a frame cutoff. The elapsed time differs at different simulation rates. |
| Additional objective check, guard, two missions | With shadow logging, 25/28 launched and 13/28 matched the control. With the veto, 10/28 launched and 24/28 matched. Including final roster agreement gives 11/28 vs 24/28. One isolated leader in shadow crossed two frames and failed the original comparison. Short offers again started by walking. |
| Independent script with the smaller check, two missions | [Same counts](#independent-validation-of-a-smaller-check) as on the server, including a missed equal new team order. The interval between a successful check and an edit one second later was 51–52 HC frames vs 32–33 server frames. |

These are steady-owner tests. We did not test all transitions during the check, give the same order through an actual human leader, or repeat the no-replacement travel comparison on HC.

The [manual diagnostic](probes/movement_authority/manual.md) produced complete start-to-end journals on both peers in all eight paired-journal missions, 2,133 rows in total. This verifies recording and cleanup in headless sessions. Genuine player Move, Stop, regroup, Engage, Zeus waypoint edits, takeover, JIP, hosted MP and SP remain open.

### What would observation cost?

[Unscheduled timing loop](probes/movement_authority/cost.sqf). Two release missions per observer on a settled local waypoint leader. Eight rotations per mission with four or six members, reversing order too. Each value is the median **microseconds per call including the loop**, using 8,192 iterations for cheap operations, 4,096 for snapshot, relationship and roster, 1,024 for the full state. Results are quantised. Adjacent samples can be a millisecond apart per batch. Group size and mission are confounded. The host's one-minute load averages before these missions were 0.18 and 0.49 for the original runs, 1.07 and 0.83 for the quieter runs on 32 logical CPUs. There was no concurrent bCombat batch from this study. These are snapshots, with no CPU isolation.

| Read or write | Original, four | Original, six | Quieter, four | Quieter, six |
| --- | ---: | ---: | ---: | ---: |
| Empty body | 0.24 | 0.24 | 0.24 | 0.24 |
| Command | 0.37 | 0.37 | 0.37 | 0.37 |
| Set a local group variable with frame and label | 0.49 | 0.61 | 0.61 | 0.61 |
| Command and first two plan fields | 0.79 | 0.85 | 0.85 | 0.85 |
| Existing order snapshot | 3.91 | 4.03 | 3.91 | 3.91 |
| Roster of commands and both parents | 2.08 | 2.44 | 2.08 | 2.44 |
| Relationship, target and waypoint bundle | 4.39 | 4.64 | 4.64 | 4.52 |
| Full diagnostic, 27 slots | 13.67 | 14.65 | 8.30 | 8.79 |

For scale, reading the relationship bundle once per frame for 100 soldiers at these hot-loop rates is about 0.45 ms per frame. The wide read projects to about 0.85 ms, or 1.4 ms with the obsolete call and its engine logging. These estimates exclude finding actors, handling events, retaining history, scheduling, cache misses in a real battle or replaying missed checks. The variable write excludes event dispatch. This is an order-of-magnitude estimate. Actual mission frame cost remains unknown. The important limitation is informational. Faster steady polling cannot recover a synchronous clear, or the silent Moves. Use existing maintenance to reconsider current eligibility, mark specific positive event evidence while a task is active and re-read only what is needed at the point of issue.

### Observer sensitivity

**An unsupported read logged on every call.** The first 124 missions produced 294,935 instances of `Formation Task No longer supported` on this engine. These lines do not have the form of SQF errors or `Warning Message` diagnostics. The shared scanner also searches for “not supported”, a different string. The route panel had 22,209 state samples and 628 additional per-member reads, accounting for 22,837 lines. Only the wide loop included it in the timing panel. No predictor uses the output. Exclude this command in production. The original broad loop time includes engine logging.

**HC diagnostics.** Each of the twelve fresh HC-owner missions produced a burst of server `Object 4:… not found` messages immediately after the owner header, 4,040 in total. All occurred in the same wall-clock second as the header or the next, during scene setup. These runs check local actors and group ownership before the challenge and at observation, and the server validates the HC reply. They provide no assurance about replication of every object to the server. No such bursts occurred in the eight paired-journal missions. We retain these diagnostics as a limit on interpretation. In the quieter repeats, the four steady HC-owner runs produced another 1,139 such messages, all in the wall-clock second of the header. The paired run again had none.

**Removing the call.** The [predeclared control](https://github.com/cedliang/bCombat/blob/396acbc/docs/research/movement_authority.md#resume) replaced the read with `"unread"` in the actor, team and manual records. No other injected bytes changed in any matching scene. The [twenty new missions](probes/movement_authority/README.md#observation-control) produced zero unsupported-read diagnostics. Two measured [loop cost](#what-would-observation-cost). The remaining eighteen checked the original endpoints. Counts below are for these repeats alone. In paired comparisons, require the original comparison to pass in both arms with identical extra flags. Agreement includes the actor's later plan and travel and the group's final commands and both parents.

| Quieter observer | Result |
| --- | --- |
| Native orders and twins, one each | All seven subordinate radio calls initially left the old state visible. The replan flag read true then false twice in 14/46 sequences. The shared-route rule again picked 13/16 turning and 5/12 point-keeping cases. |
| Boundary, one per build | 10/10 starts over visible conflicts on release vs 0/10 on guard. Both still started over the two immediate radio Moves and two immediate radio Stops. |
| Objectives, one per build per owner | At offset zero, 3/3 vs 0/3 later turns **on each owner**. For a team Move at that point, 0/1 vs 1/1 kept the point on each owner. |
| Short cross-stride and forward requests, one each | Every start in the first used `doMove`. Paired agreement improved from 4/12 to 10/12. All forward starts used direct hops. Agreement was 7/11 vs 9/11. Two and three other pairs respectively fell outside the comparison. Sibling and equal-team histories still failed. |
| Prior Stop under ATTACK, one release mission per owner | On each owner, all 3/3 new Moves left the sampled state unchanged with no command or path callbacks before contact withdrawal. All three later emerged and gained over 3 m. |
| One release mission with linked journals | 12/36 Local observations disagreed on group locality. The personal point and Stop both disappeared on both transfers and survived in both controls. All 28 requests produced a callback only on the issuer. The [manual reader](probes/movement_authority/manual.py) recovered 225 server and 207 HC records. Splitting the peers into two extracts preserved every row. The reader rejected altered subjects, builds, time order, missing rows and a missing end. |
| Arrival Stop, two guard missions | 0/14 repeated Stops clearing by +3 survived, 10/10 later clears ended STOP and 12/12 different Moves kept their westward plan. |
| Smaller alignment check, two server and one HC guard missions | On the server, 10/19 vs 18/19 paired agreements again, with five unmatched pairs. On HC, 5/9 vs 9/9, with three unmatched pairs. The veto still missed the equal team order on that HC, but the shadow group was refused at startup and never reached the final comparison. |

The wide timing fell by about 5–6 µs per call. The read is unnecessary and perturbs measurement. Its removal leaves the observed failure mechanisms intact. These repeats still include data capture, scripted timing and diagnostic checks. They do not rule out observer effects on rates, especially for the separate ATTACK travel comparison.

## Implications

### Practical decision table

These are recommendations from the evidence. “Invalidate” means discard reliance on the old observation, pending launch or proposed return. It gives no authority to cancel the engine order. Recheck current locality, actor eligibility, feature locks, speed, player control, order and objective restrictions at every actual issue, including reissue and release. A positive conflict always wins over a tactical score.

| Observation available on the owner | Establishes / remains unknown | Temporary deviation | What invalidates reliance | Conservative response and return |
| --- | --- | --- | --- | --- |
| Locality changing, actor and group disagree, human controls unit, ineligible or outside scope | This executor cannot act. Earlier history may be stale. | No. | Local loss, new group or leader, remote control, death or other eligibility change. | Cancel pending local work, clean only owned state using the existing lifecycle, start cold on a settled owner. No inherited order replay. |
| PATH/MOVE disabled, `stopped`, forced stop or relevant COVER/other mission lock | Current restriction. Writer and overlap with a temporary mod lock are unknown. | No independent override. Respect positive speed caps too. | Any newly conflicting setting, including during travel. | Yield, never “repair” mission flags. Retain only proved cleanup duties while blocked. Do not clear an unexplained lock. |
| STOP without a continuous matching own claim, or known mission/player order | Protected command or policy, even if source or expiry is opaque. | No. | Explicit supersession, contract expiry or owner-observed end permits fresh assessment. A quiet period alone does not. | Leave it alone. A new Stop replacing an old one must survive. No generic follow. |
| Busy command or restricted objective, including HOLD, GUARD, SENTRY, GET IN | A constraint on action or area. It may coexist with tactical movement. | Only within existing explicit permissions and bounds. No new exception. | Active state, type, bounds, group or relevant target changes. | Re-read the current objective. No synthetic waypoint, stale return point or order to the group. |
| Player-led subordinate, possible Move, Stop or return to formation | Human command risk. Scripted radio results cannot identify a UI action. | Yield on credible conflict or unclear command, including pending return. | Human takeover, changed parent or command, new LP, leader or group. | Preserve player intent and existing opt-out. No speculative Move. Test genuine UI before expanding permissions. |
| Same self-led LP gains or loses a match to the active MOVE before first issue | A material return assumption changed. Could still be a private point. | Decline the pending request in the proposed experiment. | Turn, creation, deletion or type change flips the match. Index or radius alone warrants rechecking restrictions. Neither alone predicted a missed turn here. | Keep the original movement untouched. Reassess from fresh observations. Do not overwrite the route with the old point, or unconditionally force a route on an exact order. |
| Self-led MOVE, active matching waypoint, attached members | A shared plan is plausible. A matching private or team order is also plausible. | No general safety finding. Keep voluntary initiative out. A proven editable route supports a bounded exception under policy. | Endpoint or mode change, turn, completion, reindexing, attachment or ownership change. | If the obligation is independently known to be the same AI group's route, reattach using current context. Self-follow worked there. Without that evidence, decline the uncertain detour. |
| Self-led point with no dependants, no current waypoint, or temporarily leading others | Possible private point, isolated route, or group move. Neither membership count nor point proves priority. | Yield if private or unresolved. Do not widen the existing exception. | New dependants, changed parent, group or route, Stop, new point or plan. | Replay only with independent proof of a still-current point obligation and permission to do so. Never assume the nominal leader is a safe anchor. |
| Stable attached follower on a live slot | Current relationship and cohesion, no source or guaranteed lifetime. | A bounded existing tactical exception has supporting controls in quiet AI groups. An explicit regroup still wins. | Detachment, becoming leader, new self plan, assignment, player, locks or group change. | Follow a valid live anchor only while entitled to return. Re-evaluate a dead, remote, changed or stopped anchor. Never turn the slot into a private point. |
| Empty, stale point, DoNotPlan, hesitation, replan or path event | May be a transition, artefact, native pause or real end. | No authority from this alone. | A new observation contradicts the previous plan, or the next read still fails to establish a live one. | Drop stale pending decisions. A bounded re-read can resolve transient plans. No replay from residue or automatic retry. |
| ATTACK with or without a moving plan or target | A visible tactical activity. May conceal Stop, Move, Follow or no surviving command. | No blanket override. Keep known orders hard. Treat continuation as an alternative only inside existing permissions. | Visible replacement, assignment change where relevant, loss of eligibility, visible underlying command or expired claim. | With no claim, yield when ambiguous. With a live Stop obligation there is **no universally safe return**. A blind follow can erase a Move. Abandonment can strand STOP. Test that conflict separately. |
| Another clear of the actual subject during a claimed STOP | Positive replacement evidence, possibly a delayed own callback. | No new work while unresolved. | Confirmed external Stop, move, explicit change of eligibility or loss of ownership. The first three frames are a demonstrated collision. | The established watcher can yield without commands on a later clear. Near the mod Stop, investigate timing before changing cleanup. Never infer identity from uninterrupted STOP. |
| Own pending task, travelling claim or held Stop | We know what we issued locally. Control may have changed. | Only through the existing task and owner and an intact current permission check. | Preemption, mismatching task, new owner, explicit order, incompatible movement or end of the obligation. | Veto before issue without a fresh claim. After issue unwind just the owned resources. On clear supersession do not reissue. Separate moving, holding and release. |

### Comparing architectural approaches

The useful abstraction is a **small contract for checking whether a particular action still has permission**. Keep four questions separate. Which restrictions bind the soldier? Which relationship would need to survive? What is the engine doing now? What, if anything, must bCombat undo? Provenance can inform all four where it is known. The five proposed categories mix these questions. A member can be a temporary leader, carrying out a mission route, under ATTACK and subject to a bCombat hold all at once. A single ranked “authority” would conflate the source, the obligation, execution and who must clean up.

| Approach | Mission / player overwrite risk | Cost to initiative | Formation and objective continuity | Transfer | Runtime and maintenance | Fit with executor and utility |
| --- | --- | --- | --- | --- | --- | --- |
| Snapshot as issuer classifier | High on matching or concealed orders | Arbitrary exclusions from false positives | Demonstrated errors both ways | Can re-read, history missing | Cheap, brittle classifications | Poor as a gate. Good as current context. |
| Events plus bounded history | Still blind to silent replacements | Group-wide vetoes punish unrelated soldiers | Can notice attachment and edits, no lasting identity | Gaps and stale state on return | Watch only active work. Extra subscriptions and ordering tests. | Useful for invalidation and explanations. |
| Track only bCombat actions and obligations | Protects against self-conflict, insufficient against external changes | Low while scoped to the current task | Records what was borrowed, cannot certify what survived | Invalidate locally and rebuild | Small incremental cost within existing owner | Necessary for issue, preemption and cleanup. |
| Yield on specific ambiguity, retain an explicit unknown | Lowest exposure when declining new work. Already-owned STOP can still conflict. | Can suppress good cover if too broad | Leaves uncertain relationships untouched | Safe cold start with lost opportunities | Small reason set. Needs outcome monitoring. | Good hard boundary. Unknown must stay distinct from free. |
| Preserve current objective and formation without naming the issuer | Misses equal private points if overextended | Allows useful local deviations | Good when the relationship is independently credible | Re-read live group and objective | On-demand checks. No group planner. | Use inside permission limits and score continuing the route. |
| Optional cooperation from mission or framework | Strongest evidence within the declared scope. Stale declarations can also mislead. | Author can explicitly allow a detour | Can state exact point, route, area or exclusion | Requires fresh confirmation on gain | Integration and lifecycle cost for cooperating missions | Optional positive evidence or veto. Uninstrumented orders remain unknown. |

**Minimal shape.** Keep a few facts with the existing task. Which actor, group, leader and local ownership interval made the request? What command, plan, parent and relevant objective were visible? Was a Stop already ours? At first issue check those facts and current permissions together. Record only what this executor actually issued, its phase, what it may release and the observed reason to yield. Discard the evidence on preemption or locality loss. Avoid a second controller or a permanent actor history. A cooperating mission could explicitly declare a scoped restriction or permitted deviation, with its own revision and release. Tie an explicit declaration to the actor, group where relevant, allowed area or exact order, whether interruption is permitted and a clear end or revision. Treat a stale, missing or conflicting grant as unknown. An explicit local protection can add a restriction, never bypass a current player order, feature lock or eligibility check. This cooperation mechanism is a proposal only.

The [current decision model](../decision_roadmap.md#1-decision-model) and [utility study](utility_ai_literature.md#implications-and-two-discriminating-experiments) already separate permissions, comparison and execution. Restrictions, explicit orders and credible supersession are hard constraints. A known path's progress, current assignment, formation error, responsibility for followers, risk of interrupting an advance and the value of continuing are contextual inputs among **eligible** choices. Compare once in the perceived situation. Preserve task priority for interruption and the executor's final right to refuse. Record why the actual result differed. Never let a high cover score manufacture permission.

### Next decisions

1. **Retain the launch branch, defer integration and fix the new route failure first.** The timing invariant has high value. It protected all 40 selected conflicts. It must extend through actual first issue, including the hop callback. It does not protect equal personal points, regroup, queued radio orders, concealed orders or a visibly edited waypoint with the old LP. Removing atomicity would reopen the scheduling gap. Moving claim acquisition back to admission is also unsafe. Preserve the deferred claim and current veto cleanup. No evidence supports a universal pre-launch classifier.
2. **Smallest implementation experiment.** In a candidate worktree turn the [same-frame cases](#a-waypoint-can-change-before-the-plan) into a failing regression first. Then test **one additional invalidation at final issue** using the [validated alignment change](#independent-validation-of-a-smaller-check). Alongside the existing admission snapshot store whether the self-led AI MOVE was eligible for this check and whether its LP matched the active MOVE. At the existing atomic boundary, if the same eligible point remains, decline a pass when that match flipped. Keep all other vetoes, including current area limits. No veto on index or radius alone from this evidence. Do not infer a new destination, wait a fixed number of frames or issue a recovery command. Compare against the unchanged candidate under real load. Require the untouched second turn or surviving point, prompt response, no new resource leaks, and correct existing lock, preemption, STOP, hop and ATTACK checks. Include append, refresh, team, solo, acting leader, reversed alignment and transferred ownership. Measure forgone detours and [search throttling](#through-the-real-dispatcher) after refusals in normal play. Log why a request was refused. Keep any change to the cooldown separate.
3. **Keep the moving ATTACK comparison separate.** There is no evidence here attributing the reported loss of arrivals to a mistaken authority classification. A request can pass, launch and still be carried away. Recover the difficult matched setup if possible. Otherwise require an established distant leg with no seeded Stop, match actor role and approach, and retain unqualified sites. Run same-build controls and compare the actual temporary targeting override, watch, first movement, forced speed, approach, withdrawal and dwell. In the ordinary path `forceSpeed 20` moved from after the moving log to before it. The guard also changes when it takes targeting and movement ownership, and the scheduling of first issue. A matched log time cannot isolate those effects. Vary one at a time while preserving the guard through issue in any proposed candidate. Keep late-order assertions in every comparison.
4. **Keep the other permissions narrow.** Before touching Stop release test whether a genuine post-note clear can be distinguished from the mod's own callbacks across both owner types, including immediate repetitions and task changes. Preserve late Stop, sibling, no-input and subsequent Move controls. Require a separate buried-Stop test with no change, repeated Stop, hidden Move, ordinary and acting leaders, and later recovery. A continuously held claim describes a local cleanup duty. It cannot prove exclusive authority. No supported universal grace period emerged.
5. **Use a small shared contract only where checks recur.** Share observations, veto reasons and the difference between pending, issued, holding and returning. Leave the executor as the sole writer. A useful second shadow check compares both parents for an AI-led, previously self-led LP MOVE now visibly returned to another parent. Count only extra flags on requests that reach and pass the actual issue check. Test spontaneous return, sibling changes and explicit Follow. A fresh personal LP MOVE under a player normally fails [admission](../../addons/main/lib/task.sqf) via [player_order_free](../../addons/main/lib/movement.sqf) before this comparison. Keep that as a signature and negative control. Also test an eligible player-led follower receiving regroup without a change of parent. Neither script evidence nor the shadow result proves a human order.
6. **Preserve [P2](../decision_roadmap.md#p2) recovery limits.** Keep the leader reservation against voluntary searches, the narrow [idle recovery](../../addons/main/lib/maintenance.sqf) and guarded [formation refresh](../../addons/main/lib/predicates.sqf). The latter needs an actual follower plan and moving leader on a compatible route, plus the combat, ownership and eligibility checks. No broader distance-based reissue or automatic follow for a stranded soldier. Require later edits, surviving private commitments and cohesion against untouched controls whenever changing recovery.
7. **Keep the [roadmap order](../decision_roadmap.md#cover-launch).** No broader authority research is needed before continuing. Independent [reachable-cover measurement](../decision_roadmap.md#reachable-cover) can proceed on v1.26. Resolve launch safety, review the separate ATTACK evidence and run the [human checks](probes/movement_authority/manual.md), especially return to formation and active Zeus edits, before choosing a launch baseline. Pin [P3](../decision_roadmap.md#p3) after that decision. No change to the active roadmap or production plans in this study.
