# Carrying a soldier to cover while the engine holds the walk

[Research queue](README.md) · 22 December 2026 · Base `9c64f6f` · Arma 3 2.22, Linux dedicated server · [Probes](probes/movement_execution/README.md) · [Implementation](../plans/steady_travel.md)

## Answer

**The engine stops the soldier, and no order, behaviour or feature switch found here gets an engine walk through reliably without side effects.** Movement by animation is not held. What it lacked was a way round obstacles. Given a route from `calculatePath`, an animated run arrived 192 out of 192 times at 60 and 144 frames a second, without touching a wall.

In squad ambushes the same missions with and without it gave the following.

| Walks to cover, per arm | With route hops | Without |
| --- | --- | --- |
| Timed out, 60 frames a second, five batches | **8 of 672 (1%)** | 154 of 701 (22%) |
| Timed out, 144 frames a second | **2 of 132 (2%)** | 26 of 146 (18%) |
| Men standing 2.5 s or more on a walk, 60 frames a second | **18** | 220 |
| Waypoints left as the mission placed them | all squads | all squads |

This does not remove every pause. A soldier lying down still needs up to 1.9 s to get up and turn. The engine still walks indoors and on bridges. A walk that is not launched by incoming fire waits 0.6–1 s before a hop takes over, or 2.2 s outside COMBAT.

## Why he stops

The order survives and so does the plan. When an enemy becomes known, the engine plans the walk anew around that enemy, sometimes along a long detour, and the soldier stands while it does so. Our cover task has switched targeting off, so he does not shoot either. This matches the [earlier study](cover_freeze.md#answer). Removing the early knowledge writes there made the stop rarer, not impossible.

**How often it happens depends heavily on the scene.** Two were used.

- *A captive turns hostile* in the frame of the order, already in view. Stock soldiers behind a wall reached cover 3 of 24 times. This is a good stress test and a poor description of play.
- *An unseen ambush.* Four riflemen nobody has seen are placed on the flank of a moving squad. Stock walks timed out 12–29% of the time. Use these rates.

**One more pause was ours.** Outside the detail range the vanilla danger fallback stops a soldier for 4–8 s to fire. When that fell between the request and the first step, the walk was called off as “speed lock”. The fallback now ignores a soldier with a task.

## What was tried

One soldier, one 14 m move under close fire, four screening rounds and three follow-ups at 30 frames a second. The scenes differ between rounds, so compare arms with the stock row and treat small differences as noise.

| Approach | Arrived within 10 s, screening | Follow-ups | Verdict |
| --- | --- | --- | --- |
| Stock `doMove` | 26 of 59 | 7 of 32 | The baseline |
| Order again after 1 s | 5 of 27 | 1 of 32 | Worse. He starts over |
| `FSM` off | 32 of 59 | 7 of 32 | No use |
| `COVER` off | 2 of 32 | – | Worse |
| `SUPPRESSION` off | 26 of 47 | – | No clear use |
| `CHECKVISIBLE` or `WEAPONAIM` off | 21 of 32 each | – | No clear use. BLUE gave the same |
| Six features off together | 43 of 59 | 25 of 32 | As AWARE, which it amounts to |
| Targeting left on | 14 of 59 | 2 of 32 | He stops and shoots |
| AWARE with `AUTOCOMBAT` off | 53 of 59 | 25 of 32 | Partial |
| `forgetTarget` on everyone he knows | 51 of 59 | 15 of 32 | Partial, and discards what he perceived |
| CARELESS until the first path | 48 of 59 | 15 of 32 | Fails when a second enemy opens up later |
| CARELESS until the first step | 51 of 59 | 14 of 32 | The same |
| **CARELESS for the whole walk** | **59 of 59** | **32 of 32** | Works. Rejected for its effect on [headless client transfer](cover_freeze.md#an-unsafe-window-during-multiplayer-handoff) |
| `setDestination` from node to node | 51 of 59 | 19 of 32 | Partial |
| AWARE without `AUTOCOMBAT` off | 3 of 12 | 3 of 32 | Worse. He is back in COMBAT at once |
| `setDestination` every frame along the route | – | 28–32 of 32 | Works at 30 frames a second only. Up to 10 of 32 clipped a wall |

### Frame rate decides whether steering works

An empty dedicated server runs at 30 frames a second. With a client connected it runs as fast as it can. The same steering that looked perfect at 30 fell apart above it.

| Carrier, 25 m round a wall | 30 fps, contact | 30 fps, peace | about 165 fps, contact | about 165 fps, peace |
| --- | --- | --- | --- | --- |
| `doMove` | 4 of 15 | 15 of 15 | 2 of 15 | 15 of 15 |
| `doMove` + `setDestination` every frame | 15 of 15 | 15 of 15 | 15 of 15, slower | **0 of 15** |
| `doStop` + `setDestination` every frame | 15 of 15 | 15 of 15 | 13 of 15, slower | **0 of 15** |
| `doStop` + `moveTo`, node to node | 0 of 15 | 0 of 15 | 0 of 15 | 0 of 15 |
| **Animation along the route** | **15 of 15** | **15 of 15** | **15 of 15** | **15 of 15** |

The running order writes its own destination over ours before the body moves. **Test any movement change with a client connected**, or it is tested at a rate no hosted game or busy server has.

### Under an engine ATTACK

`doMove` moves nobody during an `ATTACK` (0 of 12). `moveTo` got 3 of 11 there. A hop is indifferent to the command and left the `ATTACK` in place.

## Turning on the run

In the first playtest soldiers looked as if they ran at a low frame rate while they turned, on a fast machine. That is `setDir`.

**The engine moves a soldier only 5 to 10 times a second and draws him in between.** The rate was 10 with the client 15 m away and 5 at 3 km, whatever the server's frame rate. `setDir` drops the frames in between. The drawn position (`getPosWorldVisual`) then stands still until his next step. Steady turn of 90° a second on the run animation, `probe_turn`:

| Command | Frames standing still, 60 fps | At 160 fps | For a client |
| --- | --- | --- | --- |
| No turn | 0% | 0% | 0% |
| `setDir` every frame | **84%** | **94%** | 34%, and the turn itself on 69% |
| `setVectorDir` every frame | 0%, turn speed swings by half | 0%, the same | 0% |
| **`setVectorDir` once after each of his steps** | **0%, even** | **0%, even** | **0%, even** |
| `setVelocityTransformation` | 0%, but he runs 25% too fast | the same | the same |
| `setFormDir`, `doWatch`, `lookAt`, `glanceAt` | no turn at all | no turn | no turn |

His steps show in `getUnitMovesInfo`, which changes in exactly the frames in which he moves. In a still pose it does not change, and there he can turn on every frame.

The course he runs does not depend on this. He can change it only when he steps.

## Orders and mission locks during a route hop

- **Waypoints.** A leader ran to cover while his squad's active waypoint was moved, replaced, turned into HOLD or left alone, 12 times each. He followed the change as often as without the hop. All 12 did in each case except HOLD, where it was 6 of 12 against 5 of 12. The time to turn was similar. Squads left every waypoint as the mission placed it.
- **`disableAI "PATH"`** stops the hop within 0.85 m (median), the same as a stock walk or better. Hops used to switch `PATH` off themselves and hid such a lock.
- **`disableAI "MOVE"`** goes unnoticed because the hop has it off already. He runs on to the cover, about 11.8 m in the probe, and the lock is lifted at the end. This was already so for hops of up to 12 m. A route hop can be longer.
- **`doFollow`** leaves no destination to compare while `MOVE` is off. The disappearance of the walk's own `doMove` reveals it.
- **Transfer.** A soldier with no order of his own often loses the first `doMove` after a transfer to a headless client (5 of 6 while running, 2 of 6 standing). This also happens without bCombat. With any live order it was 0 of 6.

## Who plans the route

*Added 23 December 2026 on `claude/route_planner_agent`.* `calculatePath` plans on a hidden civilian, `C_man_1` on side CIV, which a mission's **Civilian present** trigger can see ([integration](../plans/steady_travel.md#integration-on-master)). Twelve other carriers were asked for the same routes from a soldier's own spot: round a wall (14 m), round a 20 m barrier (40 m) and through 36 placed objects (30 m), 6 or 20 times each, on VR at 62 frames a second with a headless client connected. Presence triggers of 6 m were evaluated on every frame and on the default 0.5 s. A trigger over the soldier counted anyone but him. [probe_planner](probes/movement_execution/probe_planner.sqf) and, for a soldier of the headless client, [probe_planner_hc](probes/movement_execution/probe_planner_hc.sqf).

| What a mission can observe | `calculatePath` (merged) | `createAgent` of his class | **`createAgent "VirtualMan_F"`** |
| --- | --- | --- | --- |
| Answers and route | 104 of 104 in 1–4 frames | 104 of 104, same frames, same points plus his exact spot | **The same** |
| Where the planner stands | Within 2.2 m of him, moved onto the cover with the answer | Exactly on his spot | **Exactly on his spot** |
| **Civilian present** over him, every frame / 0.5 s | **78 of 78** / 5 of 78 | 0 | **0** |
| His own side present over him, counting anyone but him | 0 | 78 of 78 / 3 of 78 | **0** |
| **Anybody present** over him, counting anyone but him | 78 of 78 / 6 of 78 | 78 of 78 / 6 of 78 | 78 of 78 / 8 of 78 |
| **Game Logic present** over him | 0 | 0 | 78 of 78 / 6 of 78 |
| Any trigger on the cover | Only when no answer comes, 0.15 s | Never | **Never** |
| Other machines | **Never**, not even the server for a soldier of the headless client (0 of 30) | Created everywhere. The headless client saw him for 1.5–3 frames a request | Created everywhere, 1.5–3 frames a request on the headless client and 3–5 on the server for a soldier of the headless client, where every-frame Game Logic and Anybody triggers saw him 30 of 30 times. Hidden everywhere when the server makes him. One made elsewhere is hidden only there, as `hideObject` acts locally (*inferred, not measured*). His model is `invisibleMan.p3d` |
| `EntityCreated` | On the owner | On every machine | On every machine |
| Extended init handlers (CBA `Init`, `InitPost`) | None | On the owner: `Init` always, `InitPost` if he lives into the next frame. None on other machines (0 of 80) | The same, except handlers that exclude `VirtualMan_F`, as bCombat's do |
| `agents`, `entities "CAManBase"`, `nearEntities` | Yes, on the owner | Yes | Yes |
| `allUnits`, `units <side>` | No | No | No |
| Cost of the call on VR | 1–12 ms | 1–5 ms | 1–3 ms |

- **Enemies.** A hidden agent parked in view of an enemy rifleman 26 m off for the whole run stayed unknown (`knowsAbout` 0, no shots). Left unhidden on the spot for 1.1 s at a time, a `VirtualMan_F` became known (up to 4) and was never shot at. It has View and collision geometry but no fire geometry, so it is hidden. An enemy on another machine than the planner's could see one unhidden there for its 3–5 frames. The [third round](#third-round-what-an-enemy-learns-from-a-planner) measured that. The 4 is no sign of sight.
- **Failed carriers.** `moveTo` on an agent, a dog agent (`Fin_random_F`), `createVehicleLocal` of a soldier and `calculatePath` with its simulation switched off never answered (0 of 24 each). Joining the `calculatePath` agent to a Game Logic group left him a civilian without a group. The soldier's own `setDestination` answered 20 of 36 times, never through clutter, and walked him off up to 3.7 m with `MOVE` on.
- **One kept agent per machine**, parked 400 m off with simulation off between requests, answered 48 of 48. Parked, he kept **Anybody** and his side's triggers over the park spot on for the whole mission, and a kept agent of the soldier's class was adopted by bCombat. A brief one on the soldier's spot is better for missions.
- **No class is invisible to everything.** Every carrier that answered appears in `agents`, `entities "CAManBase"` and `nearEntities`, and fires `EntityCreated`.

**Choice: `VirtualMan_F`.** It is of side LOGIC, which no side's presence trigger counts and nobody fights, and it stands exactly where the soldier stands, so any area trigger that contains it contains him already. What it adds is a networked object for a few frames, with `EntityCreated` on every machine and the owner's init handlers. Missions and mods meet that class already in Zeus and spectator entities. `calculatePath`'s civilian stays on one machine and runs no handlers, but a **Civilian present** trigger over a fight sees him on every frame it is evaluated in those frames.

### Second round: an exact class, the server's view, the traffic, Zeus and ACE

*Added 23 December 2026, afternoon, at `915e9da`. The two questions it left open are answered in the [third round](#third-round-what-an-enemy-learns-from-a-planner).* Same scenes and triggers as above, at 62 frames a second with a headless client unless stated otherwise, on a shared machine.

**`calculatePath` ignores an exact class for its planner.** The wiki says a type that is not a preset is used as given. On 2.22 the agent that plans is a `C_man_1` whatever class is asked for. [probe_planner](probes/movement_execution/probe_planner.sqf) ran the arms `cp:<class>`, 20 requests in each of the three scenes:

| 60 requests each | `"man"` | `"VirtualMan_F"` | `"B_Soldier_F"`, the soldier's class |
| --- | --- | --- | --- |
| The agent: `typeOf`, side, model | `C_man_1`, CIV, `c_poloshirt.p3d` | **the same** | **the same** |
| Hidden, local, group | Hidden, local, no group | The same | The same |
| Answers, frames, route | 60, 2–4 frames | 60, the same frames, the same points | 60, the same frames, the same points |
| Moved onto the cover with the answer | Yes (0 m from it at the answer) | Yes | Yes |
| **Civilian present** over him, every frame / 0.5 s | 60 / 6 | 60 / 7 | 60 / 5 |
| His own side's trigger, Game Logic | 0 | 0 | 0 |
| Seen on the headless client | Never (0 of 60) | Never | Never |
| Extended `Init` on the owner | None | Once a request, **of class `VirtualMan_F`** | Once a request, of class `B_Soldier_F` |
| Cost of the call, median and worst | 2 and 13 ms | 3 and 10 ms | 3 and 11 ms |

The class only adds a run of that class's `Init` handlers, and the civilian stays. [probe_cpclass](probes/movement_execution/probe_cpclass.sqf) followed 4 requests each of `"man"`, `VirtualMan_F`, `B_Soldier_F` and `O_Soldier_F`, with no client, at 30 frames a second. In 12 of 12 exact-class requests the `Init` ran on the returned carrier itself, a frame before its `EntityCreated`, while `typeOf` and `side` still read the requested class and side (LOGIC, WEST, EAST). From `EntityCreated` on, the same object reads `C_man_1`, CIV. Nothing else was created, and nothing was left behind: no more men or agents after 1 s. Left alone, the carrier deletes itself within 1 s of answering (16 of 16). An exact class therefore runs that class's init handlers, a mod's included, on the planner and still shows a mission a civilian. It is worse than `"man"`.

**A headless client's planner, as the server sees it.** [probe_planner_hc](probes/movement_execution/probe_planner_hc.sqf) covered the wall and the barrier, 20 requests each per arm. The soldier and a squadmate 0.8 m from him belong to the headless client. A soldier of the server stands 0.8 m on the other side. All three are captive and visible, so an enemy rifleman of the server, watching from 25 m, knows the soldier at 4 throughout. The headless client was capped at 60 and ran at 49–50.

| 40 requests each | No request | `calculatePath` `"man"` | `calculatePath` `"VirtualMan_F"` | `createAgent "VirtualMan_F"` |
| --- | --- | --- | --- | --- |
| On the server | – | Nothing (0 of 40) | Nothing | Created 40 of 40, beside the soldier 3–5 frames each, **unhidden in all 151 of them** |
| The enemy | Knows the soldier (4) | The same | The same | Also knows the planner at 4 and lists him in `targets` on every frame. Never his attack or assigned target. Did not turn, no shots |
| Displacement of the soldier, the squadmate, the server's soldier | None over 0.07 m | None | None | None |
| Triggers over him on the server, every frame / 0.5 s | – | 0 | 0 | Game Logic 40 / 5, Anybody 40 / 3 |

`hideObject` thus acts only on the planner's own machine, as inferred before. The entry in `targets` and the 4 looked like sight of the planner. They are not, see the third round.

**How many planners a fight makes.** [probe_route_rate](probes/movement_execution/probe_route_rate.sqf) runs `travel_ambush` of `bench_steady_travel` unchanged and counts `bcombat_fnc_route_request`. The scene is two squads of six, each ambushed by four riflemen, at 30 frames a second with no client. Two runs made **14 and 8 planners** (`EntityCreated` of the planner's class) for 11 soldiers who asked. The 177 calls were mostly answered from the last request. Of the 44 new requests, 18 had a clear lane and 4 were out of distance. That is 0.7 to 1.2 planners per soldier and minute of fighting. A hundred soldiers in such fights would create and delete one or two planners a second. The bytes this puts on the network were not measured.

**Zeus and ACE**, read from their sources: ACE3 `2326e94`, Zeus Enhanced `9aecbe4`, CBA `e32ef10` and the game's 2.22 curator modules. [probe_zeus](probes/movement_execution/probe_zeus.sqf) checked the curator cases in the third round. ACE and Zeus Enhanced themselves were not run.

- **Plain Zeus** never adds an object made by a script. The Game Master module adds what is placed through it, and *Set Editable Objects* adds what is synchronised to it at the start.
- **Zeus Enhanced, Auto Add Objects**, off by default. On the server, an `InitPost` handler for `AllVehicles` adds the object to every curator one frame later. A planner made by the server for its own soldier, if he lives that long, is added and then deleted. A headless client's planner runs no init on the server and is never added (0 of 80 server inits in the first round). `calculatePath`'s civilian runs no init anywhere.
- **Mission scripts** that add `allMissionObjects` or `entities` to curators would add a planner they catch in his frames, because he is in both lists. Scripts that add `allUnits` never do.
- **ACE** registers `CAManBase` init handlers that run for the planner on the machine that made him:
  - medical status and fire `initUnit`, which exclude only UAV crews
  - the common name and mute handlers
  - captives, hearing (earplugs) and the medical inventory actions

  Dragging and the interaction menu exclude `VirtualMan_F`.
- **ACE Headless**, when it distributes AI (off by default, 15 s delay), asks for a rebalance on every `InitPost` on the server. Every planner of a server soldier that lives into a second frame asks, so a fight of server soldiers keeps a rebalance pending every 15 s, at 0.7–1.2 requests per soldier-minute. An agent has no group, so a rebalance never moves him. It moves groups the server still holds.
- **What a person should look at.** Play a fight round walls with **Keep Moving Under Fire** on, in a hosted game with Zeus, and watch these:
  - Does the entity list or the map flicker at a soldier who sets off round a wall? Try Zeus Enhanced's Auto Add Objects on and off.
  - With ACE, does the RPT show errors from ACE's init handlers on `VirtualMan_F`?
  - With ACE Headless and headless clients, do rebalances and transfers come more often with the setting on than off?

### Third round: what an enemy learns from a planner

*Added 23 December 2026, evening, on another host configuration (62 GiB of memory) by the second contributor.* [probe_planner_reveal](probes/movement_execution/probe_planner_reveal.sqf), read by [reveal.py](probes/movement_execution/reveal.py). **An enemy learns nothing about the soldier.**

The scene written in the second round could not have answered the question. The soldier was created upright in the enemy's view, one enemy served every arm in turn, he already faced the spot, and nothing showed that the scene could detect a leak. It now works like this:

- A soldier of the headless client lies prone behind a sandbag fence, out of sight. An enemy rifleman of the server stands 60 or 20 m off. He is created for one trial only, after the soldier has lain down, and he has never seen him.
- He faces the spot, or 40° to the side of it, in AWARE or in COMBAT, with bCombat or without.
- One request is made and he is watched on every frame for 5 s. The order of the arms shifts by site, round and mission.
- As a control a real soldier stands up on the spot for 4 s.

Eight missions, four sites each, 1,024 trials at 61–63 frames a second. In all of them he did not know the soldier before the request, the fence hid the soldier, and it did not hide the planner. 128 trials per arm:

| | No request | `calculatePath` `"man"` | **`createAgent "VirtualMan_F"`** | The same, standing for 1 s | The same, 1 s behind a wall | A real soldier, 4 s |
| --- | --- | --- | --- | --- | --- | --- |
| Frames on the server, per request | – | None | 3–7, unhidden in all 547 | 62–64 | 61–63 | 247–251 |
| Came to know the hidden soldier (`knowsAbout`, `targetKnowledge`) | 0 | 0 | **0** | 0 | 0 | 0 |
| Weapon came 5° or more nearer to the spot | 0 | 0 | **0** | 0 | 0 | 120 |
| Assigned or attack target | 0 | 0 | **0** | 0 | 0 | 120 |
| Shots | 0 | 0 | **0** | 0 | 0 | 75 |
| Eyes passed within 10° of the spot, 96 trials facing aside | 10 | 11 | 14 | 14 | 12 | 16 |
| `knowsAbout` the man standing there | – | – | 4 from the first frame, 128 | 4, 128 | **4, 128** | 0 at first, 4 later in 120 |
| Frames among his enemies (`targets [true, …]`) | – | – | **0** | 0 | 0 | 30,034 of 31,807 |

- **The 4 is not sight.** He knows a planner behind a concrete wall at 4 from the first frame too, and one that the server hides in the frame of its creation (128 of 128). He also knows the sandbag fence at 4, in 1,024 of 1,024 trials. The engine grants it for a man or thing that is no enemy, seen or not. The first round read 0 for an agent the server made and hid itself. Why that one differs is not known.
- **`targets [false, …]` is not knowledge either.** It lists what is in range: the fence, the wall and the soldier he has never seen (224 of 224 logged trials without the control). The second round read it as such. `nearTargets` and `knowsAbout` are the ones to ask.
- **What stays behind.** After the planner is deleted, `targets` holds a bare `<NULL-object>` for up to 1.1 s after the request. `nearTargets` holds nothing, so no place or class remains (12 of 12 trials logged).
- **A few frames are too short to notice anybody.** An agent of the soldier's own class and side, unhidden for the same 3–7 frames, stayed unknown in 128 of 128 trials.
- **Hiding it on the server as well** (`hideObject` from the server's `EntityCreated`) works, 0 of 543 frames unhidden, and changes nothing for the enemy. It is not needed.

**Limits.** The enemy was alone and had no contact when the planner appeared. Two headless clients, an enemy who is a player's subordinate and the view of a human client were not run. The planner's model is `invisibleMan.p3d`, so a player should see nothing (*inferred*).

**Curators and handlers, now run.** `probe_zeus`, 15 requests per arm at 30 frames a second with no client, and 20 at 62 with a headless client. Both gave the same. A curator to whom nothing is added never holds a planner of either kind. A script that adds `allMissionObjects "CAManBase"` on every frame catches **both** kinds, the civilian as much as the agent, 35 of 35 each, and `curatorEditableObjects` keeps a `<NULL-object>` for each afterwards. An `InitPost` handler that adds the object one frame later, as Zeus Enhanced's option does, never met the civilian. It missed an agent who answered in the next frame, as round this wall (0 of 35), and caught one kept for his full 0.15 s and five frames (15 of 15), who was in the curator's list for 8 of his 10 frames. A planner that lives more than two frames is therefore added, and in towns the median answer takes three. A `CAManBase` `Init` and `InitPost` handler ran for the agent 35 of 35 and for the civilian never. Handlers that exclude `VirtualMan_F` never ran.

**A kept carrier calls back once.** Left alive for the whole window, each carrier answered once, 12 of 12 per arm (`"man"`, both exact classes, the agent). `calculatePath`'s civilian then deletes itself. The agent stays until somebody deletes him, which bCombat does after 0.15 s and five frames at the latest.

## Cost

Per hopping soldier: `hop_tick` 0.057 ms a frame, `route_aim` 0.18 ms ten times a second, `hop_check` 0.11 ms 12.5 times a second. The planner is asked only when the straight line is blocked.

**Planning where it is crowded.** *Added 23 December 2026.* `bcombat_fnc_route_request` and the answer's handler, which shortens the route, each run unscheduled in one call. [probe_route_cost](probes/movement_execution/probe_route_cost.sqf) times them for runs of 8–55 m between open spots whose straight lane is blocked, from a soldier on the first spot, at 62 frames a second with a client connected. The towns are Kavala, Pyrgos, Athira and Sofia on Altis, 40–95 runs each. Dense VR is 196 houses, sheds, containers and walls on a 10 m grid. Milliseconds per call, median, nine in ten, worst:

| Call | Towns, `calculatePath` | Towns, `VirtualMan_F` | Dense VR, `VirtualMan_F` |
| --- | --- | --- | --- |
| `route_request` | 5, 7, 14 (159 runs) | **2, 3, 9** (348 runs) | 2, 2, 8 (120 runs) |
| of which footprints, `hop_boxes_collect` | 0.5, 0.8, 1.0 | 0.5, 0.8, 1.2 | 0.1, 0.2, 0.3 |
| Shortening as merged | 3, 7, **78** (Kavala, 36 points, 557 checks) | 2, 8, **88** (Kavala, 187 runs) | 1, 30, **72** (107 runs) |
| Shortening, at most 32 checks | – | **2.4, 5.8, 8.6** (187 runs) | **1.4, 3.5, 5.5** |
| `route_aim`, once | 0, 0.7, 1.4 | 0, 0.7, 1.4 | 0.1, 0.8, 1.7 |

- **Shortening was the problem.** It tried the farthest point first from every point kept, so a long route of many corners cost up to n²/2 lane checks, each 0.05–0.35 ms. A stall of 20–88 ms in one call came in 8 of 170 Kavala runs and 2 of 171 in Pyrgos, and none in 157 runs elsewhere. Reaching on from each kept point as long as the lane stays clear is linear in checks, but each check reruns a growing clear lane, and it cost more on ordinary routes (median 2.8 against 2.0 ms on the same 155 town routes). Kept instead: the same shortening, stopped after 32 checks, after which the rest of the engine's route stands. On the same routes it came out identical 165 of 187 times in Kavala and Pyrgos and 92 of 107 in dense VR. The others were at most 3.2 m longer. No route was refused as a long way round because of it (the one refused is over the limit unbounded too).
- **Soldiers get there as well.** *Added in the third round.* [probe_shorten_walk](probes/movement_execution/probe_shorten_walk.sqf), read by [shorten.py](probes/movement_execution/shorten.py), looks for runs of 8–45 m in the four towns that need more than 32 checks and walks each twice under the cover task, bounded and unbounded. 24 pairs on 15 different routes, `calculatePath` as the carrier:

  | | At most 32 checks | Unbounded |
  | --- | --- | --- |
  | Longest call that took an answer, median and worst | **3 and 4 ms** | 24 and 83 ms |
  | Reached cover | 8 of 24 | 8 of 24, the same runs |
  | Seconds until the task let go | 14.4 | 14.3 (difference 0.1, standard error 0.1) |
  | Route, metres | 45.2 | 44.7 |

  Four fields of clutter on VR gave the same picture: 6 of 32 arrived on both. Such runs were 24 of 1,923 planned ones, 10 of 181 in Kavala and none of 677 in Athira. **A hop along such a route mostly ends as “blocked”, with and without the bound** (23 of 24 runs each), after which the engine walks. Routes of 30 points and more seem to lead through houses (*inferred* from the points and from soldiers inside a footprint). That is older than this work and open.
- **The request** is mostly the planner's own creation: `calculatePath` costs 4–13 ms of it, `createAgent` with `setDestination` 1–8 ms.
- **Answer times.** Each run also asked both carriers once more, undeleted. In towns `calculatePath` answered in 0.064 s (median), 0.13 s (nine in ten) and 0.29 s at most, and `VirtualMan_F` in 0.048, 0.081 and 0.31 s (507 runs each). The answer comes a number of frames after the request, 3–4 as a rule and up to 20 in towns. More than 0.15 s, the planner's life in bCombat, `calculatePath` took 33 times of 507 and `VirtualMan_F` 7.
- **Lost answers.** A request through bCombat got no answer exactly when the planner needed longer than its life, 0.15 s and at least 5 frames: 5 of 348 in towns and 4 of 120 in dense VR at 62 frames a second, 9 of 120 in dense VR at 30 frames a second with no client. bCombat then asks again after 0.15 s and gives up after 0.4 s. At 30 frames a second the shortening cost the same (median 1.0 ms, worst 6.1 ms).
- **Verdict.** Neither call needs to move off the frame. With the bound the worst call measured is 9 ms, once per blocked hop. If playtests show lost answers at a low frame rate, a longer minimum life in frames (the slowest answer took 20) would help more than spreading the work.

## Defects seen and left alone

- After fire preempts a voluntary positioning hop, the next cover requests can be refused with “new order before launch” several times in a row. Seen with and without route hops.
- A hop under an `ATTACK` ends as “order” when the `ATTACK` ends and an older `STOP` surfaces beneath it. Equal in both arms.

## Not tried

- Taking over a soldier whom an `ATTACK` drags away from his cover. He is moving, so the present rule does not see it.
- Sprint animations for the longest runs. The run is about 3.9 m/s.
- Routes indoors, on bridges and across piers. The straight-line check assumes terrain.
- Skipping the 0.6–1 s wait on walks that are not launched by incoming fire.
