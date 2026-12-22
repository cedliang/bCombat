# Keep Moving Under Fire: review

22 December 2026 · [Coordinator desk](README.md) · Branch `origin/claude/movement_execution` at `7198291`

**Ready for the maintainer's playtest. Sound enough to merge after a positive playtest and one small fix.** An independent session delivered it and has yielded. The branch already contains master `b77d682`, so it would fast-forward. Read `docs/plans/steady_travel.md` and `docs/research/movement_execution.md` on the branch.

## What it does

When a new enemy appears, Arma plans a soldier's walk to cover anew and he stands upright in the open while it does. A direct hop moves him by animation, which the engine cannot hold, but could only go two straight legs and 12 m. The branch gives a hop a route to follow: the straight line where a man's width is clear, otherwise a path from `calculatePath`. The cover task uses it in two places. Under incoming fire the whole way to cover is one run, up to 60 m outdoors. And an engine walk that makes no headway for 1 s, or 0.6 s after the first step, is taken over. The choice of cover, admission and priorities are unchanged. Setting **Keep Moving Under Fire**, on by default.

## Checked by the coordinator on dev2

- **Read** `route.sqf` and the changes to `hop.sqf`, `task.sqf`, `predicates.sqf`, `fsm.sqf`, the changed tests and the ownership inventory. The cover task owns the run and its claim. The first stride passes the existing launch check. A new order, a waypoint edit, `disableAI "PATH"`, captivity or switching bCombat off ends the run. A voluntary positioning trip keeps its sheltered route.
- **Tests.** HEMTT check and build, self-test and the full suite with a Headless Client pass on `7198291`: 91 of 91, no script errors, locality passing. The contributor's own run had two failures that did not occur here.
- **Benchmark against master**, six repeats, `bench_steady_travel`, no script errors. It matches the contributor's figures.

| Squad ambushed by four riflemen nobody has seen | Master | Branch |
| --- | ---: | ---: |
| Walks to cover that got there | 70% | 94% |
| Walks given up as too slow | 26% | 3% |
| Stops of 2.5 s or more on a walk, per squad | 4.3 | 0.6 |
| Waypoints left as placed | all | all |

The single-walk scenes stage an enemy in the frame of the order and are harsher than play: 15 of 24 reached cover across open ground on master against 24 of 24, with 9.3 s exposed against 4.9 s. No frame with a body inside a wall on the branch.

## Findings

1. **An unanswered route request leaves a hidden civilian standing on the cover spot.** `calculatePath` plans on a hidden `C_man_1` agent. This is bCombat's first use of it. The branch deletes the agent when the answer arrives, one frame later. In a coordinator probe 2 of 40 requests got no answer, both at 65 frames a second. The agent then stays until the engine removes it, about 14 to 25 frames there. In that time it activates **Anybody present** and **Civilian present** triggers that cover the spot, also at the default trigger interval. Agents deleted on the answer activated nothing in 38 of 38 cases. Fix: keep the handle and delete the agent when asking again or giving up, and switch its damage off. Also true and acceptable: `EntityCreated` fires on that machine for every request, no other machine sees the agent, and bCombat's own unit init does not run on it.
2. **`disableAI "MOVE"` during a run is not seen and is lifted at the end.** This was already so for hops of 12 m. A run of 60 m makes the window several times longer. Nothing distinguishes the mission's lock from the hop's own. The branch documents it and tells mission makers to use `PATH`, which now stops any hop and keeps its lock. Accept as a documented limit.
3. **Two changes are not behind the setting.** `PATH` stays on during every direct hop, and the vanilla pause to fire no longer applies to a soldier with a bCombat task. Both look right and the suite passes. Turning the setting off therefore does not give master's exact behaviour.
4. **Nobody has watched it.** Runs of up to 60 m by animation, upright beyond 12 m, with targeting off. All measurements are VR scenes with a few walls. Town clutter, slopes and a client's view on a dedicated server are unseen. The route is shortened in one unscheduled call, whose cost in clutter is unmeasured.
5. **Minor.** `probe_agent.sqf` ends with a script error when run with bCombat active and a Headless Client.

## Where it fits

It is execution, not a new decision, and it closes the oldest open defect in the cover move. It leaves the [stalled advance during contact](positioning_playtest.md#recount-by-how-far-the-fight-had-got) alone, because those soldiers have no task. It does supply the carrier that a protected next position along the route would need: a run the engine cannot hold.

## Next

1. Maintainer playtest of `claude/movement_execution`. Watch runs round walls and in towns, several men to one wall, a Zeus waypoint move and a player's orders during a run, and whether a long run looks natural. Compare with the setting off.
2. The agent cleanup, by the contributor if still available.
3. Then decide the merge with the maintainer.

The coordinator's probe, traces and benchmark report are in the main checkout on dev2 under `tmp/coordinator_takeover_2f85167/movement_execution_review/`.
