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

## Cost

Per hopping soldier: `hop_tick` 0.057 ms a frame, `route_aim` 0.18 ms ten times a second, `hop_check` 0.11 ms 12.5 times a second. `calculatePath` is asked only when the straight line is blocked.

## Defects seen and left alone

- After fire preempts a voluntary positioning hop, the next cover requests can be refused with “new order before launch” several times in a row. Seen with and without route hops.
- A hop under an `ATTACK` ends as “order” when the `ATTACK` ends and an older `STOP` surfaces beneath it. Equal in both arms.

## Not tried

- Taking over a soldier whom an `ATTACK` drags away from his cover. He is moving, so the present rule does not see it.
- Sprint animations for the longest runs. The run is about 3.9 m/s.
- Routes indoors, on bridges and across piers. The straight-line check assumes terrain.
- Skipping the 0.6–1 s wait on walks that are not launched by incoming fire.
