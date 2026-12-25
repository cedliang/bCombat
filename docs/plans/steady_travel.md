# Keep moving to cover under fire

[Roadmap](../decision_roadmap.md#mission-compatibility-and-reliability) · Merged in `9dedbdf` on 23 December 2026, released in v1.29 · [Integration](#integration-on-master) · Base `9c64f6f` (`codex/voluntary_positioning_synthesis`), merged with master `b77d682` · Work `claude/movement_execution` at `3763ed8` · Follow-up `claude/route_planner_agent` on master `c95a855`, [who plans a route](#follow-up-who-plans-a-route)

## Decision and scope

A soldier on the way to cover often stops upright in the open for several seconds when a new enemy opens fire. The task then times out and he has spent the most dangerous seconds of the fight standing still. Earlier work put this down to the engine and left it there.

The [movement execution study](../research/movement_execution.md) agrees on the cause and finds a way past it. **A direct hop can follow a planned route of any shape.** The engine cannot hold a hop, and the engine's planner supplies the way round walls. This change uses such hops in two places in the existing cover task. It decides nothing new about when or where to take cover.

Unchanged: the choice of cover, admission, priorities, the ordinary hop of up to 12 m, voluntary positioning except when the engine holds the walk, Contact Cover, group waypoints, and every walk indoors, off the terrain or beyond 60 m.

## Evidence before implementation

- **Confirmed** — The soldier stops because the engine plans the walk anew when an enemy appears. `doMove`, `moveTo`, repeated orders, and switching off `FSM`, `COVER`, `SUPPRESSION`, `CHECKVISIBLE`, `AUTOCOMBAT` or `WEAPONAIM` do not prevent it reliably. Reproduced on the base revision in single walks and in squad ambushes.
- **Confirmed** — In squad ambushes by an enemy nobody has seen, 12–29% of walks on the base timed out. The scene used in earlier probes, where a captive enemy turns hostile next to the soldier, is much harsher. Do not use its rates to describe play.
- **Confirmed** — Only `MOVE` has to be off for a hop. With both `MOVE` and `PATH` on a hop stalls. With only `MOVE` off it arrives, so `PATH` can stay with the mission.
- **Confirmed** — `calculatePath` answers in 0.01–0.08 s at 30–144 frames a second. Now and then it never answers. Its hidden agent is a civilian who counts as a man until the frame after his deletion. He stands on the starting point while the route is planned and on the destination once it is answered ([coordinator probe](#integration-on-master)).

## Proposed change

| Situation | Expected result | Reason |
| --- | --- | --- |
| Incoming fire, cover too far for a hop or behind a wall, route known | One hop the whole way | The old 8 m launch stopped him in the open before the `doMove` |
| In COMBAT, by order or by Arma's own alarm, an engine walk to cover makes no headway for 1 s before the first step or 0.6 s after it | A hop along the route takes over, at most four in one walk | The engine may hold him for the rest of the walk |
| The same outside COMBAT | The engine has 2.2 s | It needs up to 1.8 s to get up and turn in peace, and nothing holds him there |
| No route: indoors, off terrain, over 60 m, or more than twice the straight line plus 15 m | The engine walks, as before | No checked way to follow |
| A squadmate in the way | He runs for a point beside him, on the side with more room | A hop used to end there |
| New order, waypoint edit, `disableAI "PATH"`, captive or bCombat disabled during the hop | The hop ends and the order stands | Orders come first |
| `disableAI "MOVE"` during the hop | Not noticed. He runs on to the cover and the lock is lifted | Existing limit of hops, see below |

The way is the straight line where a man's width of level ground is clear, otherwise a route planned by a hidden agent, shortened where he can cut across. He runs to a point 1.5–5 m ahead on the route, chosen so that the line to it is clear of walls. Runs longer than 12 m are upright.

**Ownership.** The cover task owns the hop and its `"move"` claim. The first stride passes the same unscheduled `cover_launch` check as every other launch. A takeover ends when the walk's own `doMove` disappears before arrival, which is how a `doFollow` shows while `MOVE` is off. Cleanup, hand-back and locality loss go through the existing `hop_end` and `hop_stop`. The route record is local to the machine. The planning agent is created by the soldier's machine, which deletes it. See [command ownership](../command_ownership.md).

**Rejected.** Each was measured in the [study](../research/movement_execution.md#what-was-tried).

- CARELESS for the whole walk. It carried 91 of 91 soldiers in the screening. The [earlier study](../research/cover_freeze.md#an-unsafe-window-during-multiplayer-handoff) found that it can stay with a soldier for good after a transfer to a headless client, and nothing distinguishes it from a mission's own CARELESS.
- `setDestination` on every frame. It works at 30 frames a second. At 60 and above the running order overwrites every write.
- Forgetting the enemy. It discards perceived knowledge and helps only partly.

## Implementation and verification

| Step | Functions or files | Check and outcome |
| --- | --- | --- |
| Find the way | [`lib/route.sqf`](../../addons/main/lib/route.sqf) | `test_steady_travel`: open, wall, man in the way |
| Follow it | `hop_probe`, `hop_start`, `hop_tick`, `hop_check` in [`lib/hop.sqf`](../../addons/main/lib/hop.sqf) | No contact with a wall in any repeat |
| Use it | `task_move_to_cover` in [`lib/task.sqf`](../../addons/main/lib/task.sqf) | `test_steady_travel`: held walk, setting off |
| Yield | `hop_order_replaced`, `can_reposition` in [`lib/predicates.sqf`](../../addons/main/lib/predicates.sqf) | `test_steady_travel`: Move, Stop, follow, waypoint, `PATH` lock, captive, clear, disable |
| First stride | `cover_launch` unchanged | `test_cover_launch`, `test_cover_launch_waypoints`, `test_hc_cover_launch` with route cases |
| Hand-over | `unit.sqf` clears the route record | `test_hc_steady_travel`, `test_hc_locality` |

Setting: **Keep Moving Under Fire** (`bcombat_allow_steady_travel`), on by default, needs **Driven Movement** (then called Direct Cover Hops).

Revise or drop the change if soldiers clip through walls or each other, ignore orders, or look mechanical on long runs in play.

## Results and handoff

**What changed from the first idea.** The first prototype pushed the engine's own movement along the route with `setDestination` on every frame. It passed everything on an empty server, which runs at 30 frames a second, and failed above 60. Hops along the route replaced it. The takeover was later given more time outside COMBAT, where it had cut in on soldiers who were only turning round.

**A second cause of standing still, fixed on the way.** Outside the detail range the vanilla danger fallback could set speed 0 for 4–8 s between the request and the first step. The walk was then called off as “speed lock”. The fallback now leaves a soldier with a task alone. Near players this did not occur in about 1,900 walks.

### Benchmark

`python3 tools/run_tests.py ab --base 9c64f6f --head . -k steady_travel --repeat 8 -j auto`, run `ab1-8e3d07705e2b`, head build of `9bd449b`. Both sides complete, no script errors. Single walks have 32 trials a side, the ambush 16 squads a side.

| Scene and measure | Base | Route hops |
| --- | --- | --- |
| Open ground, reached cover | 18 of 32 | **32 of 32** |
| Open ground, seconds exposed | 9.7 | **5.0** |
| Wall across the way, seconds to cover | 8.3 (31 of 32) | **6.5** (32 of 32) |
| Follower of a standing leader, seconds to cover | 8.0 (30 of 32) | **5.4** (32 of 32) |
| Enemy already known, seconds to cover | 7.4 | **5.5** |
| Ambush, share of walks timed out | 20% | **0%** |
| Ambush, share of walks of 8 s or more | 39% | **9%** |
| Ambush, stops of 2.5 s or more per squad | 3.3 | **0.4** |
| Ambush, waypoints as placed | all | all |

An earlier run of the same scenes gave 27% and 1% timed out. These servers run at 30 frames a second. At 60, with a client connected, a last batch of 24 squads gave 36 of 142 walks timed out on the base and 1 of 140 with route hops.

### Existing behaviour

Sixteen existing cover, hop, attack, contact, smoke and waypoint benchmarks, three repeats (`ab1-5193967da173`, head `0d8d363`), ran without errors. Arrival, protection and obeyed orders were level in every controlled scene. Two rows were followed up.

- **Squad advance.** Three repeats suggested 6–19 m less progress in three of four `bench_advance` scenes. Twelve repeats, 24 trials a side, gave +1.4 to +6.6 m in every scene, each within 1.4 standard errors. No loss.
- **Travel under ATTACK.** Eight repeats of `travel_native_attack`: exposed share 0.35 to 0.24, `ATTACK` resumed 47% to 72%. In `travel_hop_attack` soldiers left cover about 5 s later once it was quiet (standard error 2.7). Not settled.

### Tests

`hemtt check`, `hemtt build --no-bin` and the self-test pass. The full suite with a headless client at `3b4b43a` passed 88 of 89 with no script errors, `test_hc_locality` included. The failure was `test_attack_cover`, see below. `test_steady_travel` and `test_hc_steady_travel` passed 16 of 16 repeats.

- `test_cover_launch_waypoints` and `test_hc_cover_launch` fail now and then on the ordinary hop's launch: 2 of 20 runs on the base, 3 of 20 here at the same load, on the same assertions. `test_attack_cover` failed 4 of 16 on the base and 7 of 16 here, within chance of each other. No route hop appears in the failing logs. The engine’s `ATTACK` drags the soldier off while he is on `moveTo`.
- `test_c3_direct_hop`, `test_c3_hop_guards` and `test_c3_hop_extensions` changed on purpose. `PATH` now stays on during a hop. The short launch, the snap and the refused corner are tested with the new setting off.

### Merged with master

`27f4d10` merges master `b77d682`, which brings [long strides](long_strides.md) and the accepted voluntary positioning. The conflicts were in the locality hand-over in `unit.sqf`, the settings test and the lists in the readme, changelog and research index. Both sides were kept.

**Strides and route hops do not compete.** A stride refuses a soldier with a task, a `"move"` claim or a hop, and it issues no order. `PathCalculated` is read on the soldier for strides and on the hidden agent for routes.

**One mismatch, fixed.** Strides set a stopped soldier to AWARE for up to a second. The takeover read `combatBehaviour`, which shows only orders on a single soldier. In a squad ordered AWARE that Arma itself had alarmed it read AWARE, so a held soldier waited 2.2 s instead of 1 s. This was wrong before the merge too. It now reads `behaviour`, which shows the alarm ([probe](../research/probes/movement_execution/probe_alarm.sqf), two of two runs). `test_steady_travel` has a case for it.

**Checks on the merged build with this fix.** Check, build and self-test pass. The settings, stride, route hop and danger queue tests passed 6 of 6 repeats. The full suite with a headless client had no script errors and `test_hc_locality` passed. Two tests failed, `test_cover_launch_waypoints` and `test_halt_position`. With `test_attack_cover` they then ran 16 times on each build at the same load: master failed 4 of 16 runs, this branch 1 of 16. Master fails `test_halt_position` on the same assertion, in the fixture before the feature is used.

**Benchmark against master**, six repeats (`ab1-694ec53ea695`), no script errors.

| Scene and measure | Master | Merged |
| --- | --- | --- |
| Open ground, reached cover | 13 of 24 | **24 of 24** |
| Open ground, seconds exposed | 9.6 | **4.9** |
| Wall across the way, seconds to cover | 8.4 | **6.5** |
| Ambush, share of walks timed out (12 squads) | 32% | **3%** |
| Ambush, stops of 2.5 s or more per squad | 5.2 | **0.7** |
| Ambush, waypoints as placed | all | all |

Squad travel with strides is level. Two rows looked worse in this run: survivors in `advance_normal_damage` (5.75 to 5.17 of 6) and progress after the waypoint edit in `stride_pause` (29.4 to 24.9 m). A fresh run of those scenes with 20 repeats (`ab1-c04832a04eae`) gave 5.53 and 5.42 survivors in 40 trials a side, and 28.4 m on both in 80 trials a side. No difference.

### After the first playtest

The maintainer played `7198291` on 22 December in a hosted game with Zeus. Movement was “very good” and “a lot smoother”, and timing and decisions “well tuned and good”. The main fault was that soldiers seemed to render at a much lower frame rate while they turned on a run.

**Cause and fix.** Hops turned the soldier with `setDir` on every frame, which leaves him standing still on screen until his next simulation step, 5 to 10 times a second ([study](../research/movement_execution.md#turning-on-the-run)). They now use `setVectorDir`, once right after each of his steps. This covers all direct hops, the short ones too. The turn rate is as before.

**Passing a squadmate.** A runner now has one chance to turn per step, so the point he runs to is chosen in the same frame. That showed two older flaws. The rays ahead hit the squadmate's rifle, about a metre out, and ended the hop. A man filling the line pulled the aim to half a metre ahead, straight at him. Rays along a route now look past soldiers, whose positions are checked anyway, and he aims for a fixed point beside the man from 3.5 m on.

**Drawn motion**, played build against this one, 48 walks a side in four scenes at 60 frames a second (`probe_task` with `drawn`):

| On a route hop | Played build | Now |
| --- | --- | --- |
| Frames standing still while turning | 70% | **0%** |
| Jumps of more than 15 cm in one frame, per walk | 6.1 | **0** |
| Past a squadmate, seconds to cover (12 walks) | 6.6 | **5.7** |
| Past a squadmate, hops ended as “blocked” | 9 | **1** |

`ab --base 7198291 -k bench_steady_travel,bench_hop,bench_cover_launch --repeat 5` (`ab1-da4ffb44f68a`): arrival, times, drift from the lane, launches, timed-out walks in the ambush (2% and 1%) and waypoints are level. No script errors.

**Checks.** Check, build and self-test pass. The full suite with a headless client passed 91 of 91 at `16f04c5` merged with master `72629aa`, no script errors, `test_hc_locality` included. A run shortly before failed `test_attack_cover` and `test_cover_launch_waypoints`, as they now and then do. Those two with `test_hc_cover_launch` and `test_c3_hop_guards`, 20 repeats on each build at the same load: 11 runs passed on the played build, 10 on this one.

`test_steady_travel` now counts the frames of a turn in which he is drawn standing still, and the stops in front of a squadmate. It failed 12 of 12 runs on the played build and passed 12 of 12 with the fix.

**Seen, not changed.** Before his first stride a soldier turns at 300° a second, also lying down. From prone that looks like a quick swivel of about a quarter of a second.

**Unanswered planning requests.** The coordinator's review found that `calculatePath` sometimes never answers. Its hidden civilian then stayed on the cover for 8–25 frames and could set off a mission's presence trigger. He is now deleted after 0.15 s and at least five frames, and cannot be hurt. Real answers took at most 0.13 s in 360 requests. Moving him off the spot at once does not work, because the route starts from where he stands. `test_steady_travel` has a case. *Later:* many of the unanswered requests were bCombat's own doing, and in dense ground five frames are too few. [Route answers](route_answers.md) has both.

**Older fault found.** In case G9 of `test_c3_hop_guards` a soldier slides 1.4–2.2 m in a single frame as he stands up after a hop under an engine `ATTACK`. It happened in 2 of 40 runs on the played build and 2 of 40 on this one, and in none of 144 hops on either in a scene with nothing else about ([probe_snap.sqf](../research/probes/movement_execution/probe_snap.sqf)). Open.

### After the merge: a bound on shortening a route

*23 December 2026 · `claude/route_shorten_cap` from master `39c1998` · reviewed by the coordinator on 23 December and merged on 24 December in `10a1af5`, released in v1.29.1.*

**What it is for.** The engine's route comes back with many corners. `bcombat_fnc_route_shorten` drops those a soldier can cut across, trying the farthest point first from every point it keeps. That is up to n²/2 lane checks in one unscheduled call. For a long route through a town it stalled the machine that runs the AI for 20–88 ms, in 8 of 170 runs in Kavala and 2 of 171 in Pyrgos. It did not happen in 157 runs in Athira and Sofia. The worst was a route of 36 points.

**What bounds it.** The call stops after 32 lane checks (`bcombat_route_shorten_checks` in `lib/route.sqf`) and keeps the rest of the engine's route as it came. Nine in ten town routes need no more than that. The worst call measured is now 9 ms. The number is an internal constant like its neighbours and no addon option, since a player has nothing to choose there. What he may see, a run a few metres longer, is in the description of **Keep Moving Under Fire**.

**What shows no harm.** The probes are on `claude/route_planner_agent`, results in its movement execution study under “Cost”.

- *Same routes.* 165 of 187 routes in Kavala and Pyrgos and 92 of 107 in dense VR clutter came out identical. The others were at most 3.2 m longer. None was refused as a long way round because of the bound.
- *Same walks.* 24 pairs of walks in the four towns along routes that do need more than 32 checks, bounded and unbounded, reached cover in the same 8 runs and took 14.4 and 14.3 s. The longest call was 4 ms against 83. Four fields of clutter on VR: 6 of 32 on both sides. Such routes were 24 of 1,923 planned runs of 8–45 m. The first measurement, with runs of up to 55 m, met them about one time in ten.
- *A test.* `test_steady_travel` shortens a route of 40 points. In the open one check is enough and 2 points stay. With nothing to skip it stops at 32 checks and keeps all 40. With a short view it stops at 32 and keeps 33. What is left always leads from one end to the other over the engine's own legs or lanes found clear.
- *The benchmark does not reach the bound.* It cannot speak for or against it. An instrumented run (`ab1-ca18617575b2`) needed at most 7 checks in each of its 48 shortenings, so both builds do the same there. As a regression check, `ab --base c95a855 --head 3232853 -k bench_steady_travel --repeat 5 -j 4` (`ab1-976d9f97ddd9`) had no fixture failures or script errors. In the ambush 96% against 97% of walks reached cover, and 2% against none timed out. Base against base beside it (`ab1-7a364a29fecc`) gave 99 against 94% and none against 2%. The other scenes are level: every walk arrived, within 0.1 s. The one lead, a first step 0.13 s later past a squadmate, comes mostly from one repeat, and he arrived as soon.

**Checks.** HEMTT check, build and self-test pass. The full suite with a headless client passed 91 of 91 at `3232853`, with no script errors and `test_hc_locality` included. `test_steady_travel` alone passed in 10 of 10 fresh missions at `a031de1`. After `3232853` only the setting's description, a test's header comment and the documents changed.

**Seen, not changed.** On the routes that need more than 32 checks a hop mostly ends as “blocked”, with the bound and without (23 of 24 walks each), and the engine walks on. They seem to lead through houses (*inferred* from their points). That is older than the bound, and probably why only 8 of 24 arrive.

### Remaining limits

- `disableAI "MOVE"` during a run is not seen, and is lifted at the end.
- Planning a route puts a hidden Game Logic agent on the soldier's spot for a few frames, on every machine. Side triggers do not count him. **Anybody** and **Game Logic present** triggers over the soldier count one more, and `EntityCreated` handlers see him. See the [follow-up](#follow-up-who-plans-a-route).
- Getting up from prone and turning still takes up to 1.9 s.
- Indoors, on bridges and beyond 60 m the engine walks.
- Under an `ATTACK` the engine can also run a soldier away from his cover. He makes headway, so nothing takes over, and the walk times out as before.
- A mission speed cap below running speed or an ordered prone stance refuses a hop, as before. An order to stand or crouch is followed.

### What to watch in play

The first playtest was positive, see above. The turns after the fix have not been watched yet. Leave **Driven Movement** on and compare with **Keep Moving Under Fire** off.

1. A squad ambushed in the open by an enemy it has not seen. Does anyone still stand still for more than about two seconds?
2. Runs round walls, rocks and vehicles, on slopes and in towns. Does anyone clip, slide or swing wide?
3. Several soldiers running for the same wall.
4. A waypoint moved in Zeus during a run, and a player's Move, Stop and return to formation.
5. Whether a long run looks natural at all.

**Next action** — Maintainer playtest of `claude/movement_execution`. Then the coordinator reviews the delivery. The two untouched defects are listed in the [study](../research/movement_execution.md#defects-seen-and-left-alone).

## Integration on master

**23 December 2026 · merged, unreleased.** The maintainer played `7198291` on 22 December, found the movement very good and named the turning as the main fault. The contributor fixed it at `3763ed8`. The coordinator reviewed that revision and the maintainer authorised the merge on that review, without a second playtest. Merge `9dedbdf`. The branch already contained master `72629aa`, so the tree of master equals `3763ed8`. A build of master gives the PBO that was tested, SHA-256 `a918cb01fe14bb57fccf40b86339b452a5fdebcdfbbebfb035688a3a0c929c21`. v1.28 remains the last release.

**Checked by the coordinator on dev2 at `3763ed8`.** HEMTT check, build and self-test pass. The engine on the test server is 2.22, the floor, so `getUnitMovesInfo` is available there.

- **Benchmark against master `72629aa`**, five repeats of `bench_steady_travel`, `bench_hop` and `bench_cover_launch` (`ab1-eac32b7cfb78`), no fixture failures or script errors. In the squad ambush, walks that reached cover rose from 73% to 98%, walks given up fell from 21% to none and stops of 2.5 s or more fell from 3.3 a squad to none. Across open ground 16 of 20 arrived on master and 20 of 20 here. The eight scenes of ordinary hops all arrive on both sides with durations within 0.06 s. A turn is now made in fewer and larger steps (the largest in `bend` grew from 10° to 15°). Launches are level.
- **Drawn motion**, played build against this one, 48 walks a side at 60 frames a second with the contributor's `probe_task` and `drawn.py`. Frames standing still while turning fell from 71% to 0%, and jumps of more than 15 cm in a frame from 10.4 a walk to none. The quick turn before a soldier rises from prone shows as steps of 6 to 8° in a frame.
- **Full suite with a Headless Client.** One run of five passed, 91 of 91 with no script errors and locality passing. The other four failed one or two tests each: `test_attack_cover` three times, `test_attack_codex`, `test_fire_bearing` and `test_initiative` once each. Master was run beside the branch twice, alternating which started first. Each time the build started first passed and the other failed two tests. For master those were `test_attack_codex` and `test_hc_locality`. Repeated alone at equal load, `test_fire_bearing` and `test_attack_codex` passed 16 of 16 on both builds, and `test_attack_cover` failed 4 of 20 on master and 3 of 20 here, in the same cases. The coordinator reads this as a suite that is sensitive to timing on that machine on both builds. The maintainer decided to merge and to have the flakiness looked at separately.

**The planning agent, as measured.** VR, 62 frames a second, presence triggers of 6 m radius. `calculatePath` creates a hidden `C_man_1` on side CIV whatever class is asked for. He stands on the starting point, which is the soldier's own spot, while the route is planned, and on the destination from the answer on.

| Case | Where he stands | For how long | Triggers set off |
| --- | --- | --- | --- |
| Route answered, 120 requests through `bcombat_fnc_route_request`, 14 m round one wall and 40 m round a barrier | The soldier's own spot | 2 to 4 frames until the answer | None on the cover. On the starting point, with `calculatePath` alone: a trigger evaluated every frame 16 of 16 times, one on the default interval 2 of 32 |
| No answer, 60 requests with the answer withheld | The cover | 0.16 s, 10 frames | Evaluated every frame 60 of 60. Default interval: **Anybody** 19 of 60, **Civilian** 15 of 60 |

None of the 120 requests went unanswered. In the first review 2 of 30 did, at 65 frames a second and 0.4 s apart. Before the fix an unanswered agent stayed 17 to 19 frames. He cannot be hurt now. A request across a clear line needs no planning and creates no agent.

An **Anybody present** trigger over a soldier is already on because of him. A **Civilian present** trigger over a firefight, such as the destination of an escort, can fire wrongly. This is open before a release. The readme tells mission makers. Untried: an agent of the soldier's own class made with `createAgent`, `setDestination` and `PathCalculated`, which side-based triggers over him would already count.

**Not checked.** Nobody has watched the turning fix. Towns, slopes and a client's view on a dedicated server are unseen. The first playtest was a hosted game with Zeus.

## Follow-up: who plans a route

*23 December 2026 · `claude/route_planner_agent` from master `c95a855` · contributor's delivery, not yet reviewed.*

### Recommendation

When a wall stands between a soldier and his cover, bCombat asks Arma for a way round it. Arma needs somebody to plan the way for. For a few frames a hidden helper stands on the soldier's spot and is then deleted. The question is who that helper is.

**Use this branch's helper for every soldier, and merge the [bound on shortening](#after-the-merge-a-bound-on-shortening-a-route) first.** It removes the one fault a mission is likely to notice, and an enemy learns nothing from it.

| | Today on master: a hidden civilian | This branch: a hidden helper of side Game Logic |
| --- | --- | --- |
| **What a mission maker would notice** | A **Civilian present** trigger over a fight can fire with no civilian there. It happened on about one planned run in eleven with a trigger's normal settings. Twelve soldiers in a fight plan 8–14 such runs a minute, so within a minute it is more likely than not (*calculated*). If no answer comes, the civilian also stands on the cover for up to 0.2 s | Triggers for civilians or for either side never count the helper. **Anybody present** lists one more, but it is on already because of the soldier. **Game Logic present** can fire, which few missions use on foot soldiers (*inferred*) |
| **What an enemy could learn** | Nothing | Nothing. In 128 trials with a soldier hidden behind sandbags, no enemy came to know him, turned to him, aimed or fired. When a real soldier stood up in the same place, 120 of 128 did |
| **What it costs** | No network traffic. Planning takes 5 ms, 14 at worst, in towns | One object created and deleted on every machine per planned run, about one a minute for each soldier in a fight. Its size on the network is not measured. Planning takes 2 ms, 9 at worst |
| **With other mods** | Nothing runs for him | ACE's start-up code for new soldiers runs for him on one machine. With **Auto Add Objects** of ACE or Zeus Enhanced on (off by default in both), Zeus lists him for a few frames when the server controls the soldier, and an empty entry stays behind |

**What I would do.** Merge the bound now, as it helps with either helper. Then play a hosted fight round walls with Zeus and ACE loaded and **Keep Moving Under Fire** on. If the RPT stays free of errors that name `VirtualMan_F` and Zeus shows no flicker beside running soldiers, merge this branch. If Zeus does flicker with **Auto Add Objects** on, two lines keep the helper off its list (see [Zeus and ACE](#what-was-measured)).

**What would change my mind.** An error from a mod you use, or a server with several hundred soldiers in contact where the extra objects show in the network load. Then go back to the civilian. The third way, the new helper for the server's own soldiers and the civilian for the rest, keeps the false trigger for every soldier on a headless client and needs both sets of code and tests.

### What changed

`bcombat_fnc_route_request` creates a `VirtualMan_F`, the class of Zeus's own entity, with `createAgent` on the soldier's exact spot. He is hidden, with `hideObjectGlobal` on the server and `hideObject` elsewhere, cannot be hurt, is CARELESS and is asked `setDestination [cover, "LEADER PLANNED", true]`. `PathCalculated` brings the route to the same handler as before. Giving up after 0.4 s and locality are unchanged. How long he lives and when a soldier asks again are master's since the [merge](#merged-with-the-longer-life-of-a-planner). The checks for men in the way in `lib/hop.sqf` skip `VirtualMan_F`, so a planner of another machine never blocks a hop. The line-of-fire check already skipped that class. The other checks for people nearby may count him, but only on the spot of a soldier they count anyway (*read in code*).

### What was measured

Details are in the study: [thirteen carriers](../research/movement_execution.md#who-plans-the-route), [the second round](../research/movement_execution.md#second-round-an-exact-class-the-servers-view-the-traffic-zeus-and-ace), [the enemy](../research/movement_execution.md#third-round-what-an-enemy-learns-from-a-planner) and [cost](../research/movement_execution.md#cost). VR at 62 frames a second unless stated. Triggers were evaluated every frame / on the default 0.5 s.

| | `calculatePath` | `VirtualMan_F` |
| --- | --- | --- |
| Answers, 104 requests round a wall, a barrier and clutter | 104, in 1–4 frames | 104, in the same frames, the same route |
| **Civilian present** over the soldier | 78 of 78 / 5 of 78 | **0** |
| His own side's trigger, counting anyone but him | 0 | 0 |
| **Anybody present**, counting anyone but him | 78 of 78 / 6 of 78 | 78 of 78 / 8 of 78 |
| **Game Logic present** over him | 0 | 78 of 78 / 6 of 78 |
| On the cover | When no answer came | Never |
| Other machines | Nothing | Created on each, 1.5–7 frames a request. Hidden there only when the server makes him |
| `EntityCreated`, extended init handlers | Owner, no init | Every machine. `Init` and `InitPost` on the owner only, except where handlers exclude `VirtualMan_F`, as bCombat's do |
| `allUnits`, `units` | Not listed | Not listed |
| Answers later than 0.15 s, asked once more undeleted in Altis towns | 33 of 507 | 7 of 507 |

**The enemy.** A headless client's planner is unhidden on the server for his 3–7 frames. `probe_planner_reveal` put an enemy of the server opposite a soldier he had never seen, 1,024 trials in eight arms:

- The helper changed nothing in what the enemy knew of the soldier, where he aimed, whom he targeted or whether he fired, in 0 of 128 trials each. Even one that stood for a second changed nothing.
- `knowsAbout` gives 4 for the helper from the first frame. It does so for one behind a concrete wall, for one hidden on every machine, and for the sandbag fence. It is no sign that he was seen, and he never counts among the enemies.
- After his deletion one empty entry stays in `targets` for up to 1.1 s, without a place or a class.

**A choice that does not exist.** `calculatePath` given an exact class still plans on the civilian. Triggers saw him on 60 of 60 requests each with `VirtualMan_F` and the soldier's own class, and the class's `Init` handlers run on him besides.

**Rejected carriers.** An agent of the soldier's own class answers as well but counts for his side's trigger. One kept agent per machine kept the triggers at his parking spot on all mission long. Hiding the planner on every machine from `EntityCreated` works and is not needed.

**Zeus and ACE.** `probe_zeus`, and read from the sources of ACE and Zeus Enhanced, which were not run.

- Plain Zeus never receives the agent. A mission script that hands `allMissionObjects` to Zeus on every frame catches both kinds of helper.
- **Auto Add Objects** in ACE and Zeus Enhanced (off by default) hands Zeus each new object one frame after its `InitPost`. A handler of that pattern on the server missed a planner who answered in the next frame (0 of 35). It caught one kept for his full 0.15 s and five frames (15 of 15), who was listed for 8 frames and left an empty entry. In towns the median answer takes three frames, so expect some there. A headless client's planner runs no init on the server and is never added. Both mods skip an object whose variable `ace_zeus_addObject` or `zen_common_autoAddObject` is `false` (read from source), so two lines at the planner's creation would end it. Not done, since both options are off by default.
- ACE's medical, fire, name, captives and hearing init handlers run for him on his owner. One of them sets public name variables, which adds to the network cost.
- ACE Headless (off by default) asks for a rebalance on every server `InitPost`, so a fight of server soldiers keeps one pending every 15 s. An agent has no group, so none is moved.

### Lost answers

*Before the merge below.* A request is lost when the planner takes longer than its life: 5 of 348 in towns and 4 of 120 in dense VR at 62 frames a second, 9 of 120 at 30. The life is unchanged. A longer minimum in frames is the remedy if play shows soldiers waiting at a low frame rate.

### Checks

- `test_steady_travel` has a new case. Three triggers are evaluated every frame: **Civilian present** over the soldier and on the cover, and his own side's over him counting anyone but him. Eight planned requests round a wall must leave all three off. It passes on the branch (“8 of 8 planned, triggers []”). With master's `route.sqf` and `hop.sqf` it fails, the civilian trigger set off by `C_man_1` on 8 of 8.
- The full suite with a headless client at `7539dbc` passed 90 of 91 with no script errors. `test_hc_locality` failed in “stationary actors personally acquired their contacts”. Repeated alone, it passed 9 of 10 here and 7 of 9 on the base, whose tenth copy did not finish in the time allowed.
- `-k steady_travel --repeat 10` with a headless client: `test_steady_travel` 10 of 10, `test_hc_steady_travel` 9 of 10. Repeated alone beside the base at the same load, it passed 10 of 10 here and 9 of 9 on the base. The failure was a run across open ground that did not become a route hop within 10 s. That run has a clear lane and plans nothing.
- `ab --base c95a855 --head 4fd2c15 -k bench_steady_travel --repeat 5` (`ab1-b43eba147f6a`), no fixture failures or script errors. In the ambush 97% against 99% of walks reached cover, and timed-out walks were 1.5% against none. Base against base (`ab1-a344fc27500b`) gave 98% against 95%, and none against 2%, so nothing here is a change.
- After `4fd2c15` only comments and one setting's description changed in `addons/`. HEMTT check, build and self-test pass on the final tree.
- The full suite on that build passed 88 of 91 with no script errors. `test_steady_travel` and `test_hc_steady_travel` passed. The three failures also happen on master's mod:
  - `test_attack_cover` and `test_hc_locality`, eight fresh missions with both tests on each build, side by side. `test_attack_cover` failed 2 of 8 here and 2 of 8 on the base, `test_hc_locality` 3 of 8 here and 3 of 8 on the base.
  - `test_halt_position`, “the wall should screen the actual torso”. Alone it passed 6 of 6 here. Two other sessions saw the same failure on master's `addons/` on the same day, one of them in 1 of 3 replays of a shard. The check comes before the soldier moves.

### Merged with the longer life of a planner

*24 December 2026 · master `ea2cb9d`, then `cdf7d47`, merged into this branch · contributor's delivery, not yet reviewed.*

Both sides had changed `bcombat_fnc_route_request`. This branch changed who plans. Master changed how long he lives and when a soldier asks again ([route answers](route_answers.md)). The merge keeps the `VirtualMan_F` of this branch and master's rules: he lives at least 0.15 s and 20 frames, a soldier has one planner at a time and asks again only when that one is gone.

**20 frames fit this planner too.** 120 walks a scene with [routes.sqf](../research/probes/sweep_and_routes/routes.sqf), master and merge at the same moment:

| Walks without an answer in 0.4 s, of 120 | Master | Merge |
| --- | --- | --- |
| Open and crowd, 30 and 60 fps | 0 | 0 |
| Dense, 30 fps | 11 | 10 |
| Dense, 60 fps | 1 | 1 |
| Dense, Headless Client at 50 fps | – | 2 |
| Median wait in the open, 30 and 60 fps | 100 and 48 ms | 67 and 32 ms |

Left alone in dense ground, he answered 9 in 10 requests within 11 to 14 frames. The slowest answers took 20, 39 and 21 frames in the three runs, and 2 of 360 never came. With a life of five frames `test_steady_travel` fails 3 of 3.

**The planner still comes about in one unscheduled go.** The plan had been to drop that, because his handler is set before he is sent off. No answer is lost without it (0 of 40 in each of three missions with ten busy scripts beside it). But the scheduler then stops the script half way, and he stands there unhidden or without a goal: 73 frames over 120 requests, and 12 answers up to 9 frames later. In one go it was no frame and no late answer. His deletion is arranged in the same go. The engine does not remove him, so a script that ends in between could leave him behind (*inferred*, not seen in 65 terminated scripts).

**What it costs.** A planner whose answer is slow or never comes stands on the soldier's spot for up to 20 frames, 0.7 s at 30 frames a second, where this branch had five. **Game Logic present** triggers and **Auto Add Objects** see him for as long. Dense ground took 110 ms of planner a walk at 30 and 57 at 60, the same as master's civilian.

**Tests.** `test_steady_travel` holds the trigger case of this branch and master's slow answer, one planner and busy scheduler cases. It passed 10 of 10 at 30 frames a second and 5 of 5 with a Headless Client. Master's mod fails the trigger case 3 of 3, this branch before the merge the other cases 3 of 3. The eleven tests of hops, route hops and cover routes passed 3 of 3 with a Headless Client. HEMTT check, build and self-test pass.

**Full suite** with a Headless Client: 98 of 99, no script errors, `test_hc_locality` passed. `test_attack_cover` failed in K2o, a mission's order hidden by an `ATTACK`. The same test in the same mission order, both builds side by side, failed that assertion in 1 of 32 missions on master and 2 of 32 here. The cover move there ends two frames after it is requested, before a route could be asked for. Master then moved to `cdf7d47`, which removes the danger FSM's fallback. It merged without conflicts, and the full suite on that merge, `75ac3c5`, passed 99 of 99 with no script errors.

### Not checked

- No playtest, and no human client's view. The helper's model is the engine's invisible man, so a player should see nothing (*inferred*).
- Two headless clients, and an enemy who is a player's subordinate.
- The bytes on the network, and ACE and Zeus Enhanced themselves.
- A headless client that crashes during a request. The helper's machine deletes him, so one could be left on the server (*inferred*).

## Remaining work

- [x] First playtest and the turning fix. See [after the first playtest](#after-the-first-playtest).
- [x] Delete an unanswered planning agent.
- [ ] The hidden civilian during planning. `claude/route_planner_agent` replaces him with a Game Logic helper that teaches an enemy nothing. Recommended for merge after a playtest with Zeus and ACE, see the [recommendation](#recommendation).
- [ ] Merge the [bound on shortening](#after-the-merge-a-bound-on-shortening-a-route), `claude/route_shorten_cap`, on its own first.
- [ ] Hops along long routes in towns mostly end as “blocked”, and the engine walks on. The routes seem to lead through houses. Look at it if play shows soldiers stopping at house walls.
- [x] Lost planning answers at a low frame rate. The planner lives for 20 frames now, see the [merge](#merged-with-the-longer-life-of-a-planner).
- [ ] Watch the turns after the fix and the list under [what to watch in play](#what-to-watch-in-play).
- [ ] The slide of 1.4–2.2 m after a hop under an `ATTACK`. It is older than this work.
- [ ] `disableAI "MOVE"` given during a run is lost. Documented, no fix known.
- [ ] `probe_agent.sqf` ended with a script error when the coordinator ran it with bCombat active and a Headless Client at `7198291`. Not rechecked.
