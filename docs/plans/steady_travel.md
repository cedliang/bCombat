# Keep moving to cover under fire

[Roadmap](../decision_roadmap.md#mission-compatibility-and-reliability) · Ready for playtest, 22 December 2026 · Base `9c64f6f` (`codex/voluntary_positioning_synthesis`) · Work `claude/movement_execution`

## Decision and scope

A soldier on the way to cover often stops upright in the open for several seconds when a new enemy opens fire. The task then times out and he has spent the most dangerous seconds of the fight standing still. Earlier work put this down to the engine and left it there.

The [movement execution study](../research/movement_execution.md) agrees on the cause and finds a way past it. **A direct hop can follow a planned route of any shape.** The engine cannot hold a hop, and `calculatePath` supplies the way round walls. This change uses such hops in two places in the existing cover task. It decides nothing new about when or where to take cover.

Unchanged: the choice of cover, admission, priorities, the ordinary hop of up to 12 m, voluntary positioning except when the engine holds the walk, Contact Cover, group waypoints, and every walk indoors, off the terrain or beyond 60 m.

## Evidence before implementation

- **Confirmed** — The soldier stops because the engine plans the walk anew when an enemy appears. `doMove`, `moveTo`, repeated orders, and switching off `FSM`, `COVER`, `SUPPRESSION`, `CHECKVISIBLE`, `AUTOCOMBAT` or `WEAPONAIM` do not prevent it reliably. Reproduced on the base revision in single walks and in squad ambushes.
- **Confirmed** — In squad ambushes by an enemy nobody has seen, 12–29% of walks on the base timed out. The scene used in earlier probes, where a captive enemy turns hostile next to the soldier, is much harsher. Do not use its rates to describe play.
- **Confirmed** — Only `MOVE` has to be off for a hop. With both `MOVE` and `PATH` on a hop stalls. With only `MOVE` off it arrives, so `PATH` can stay with the mission.
- **Confirmed** — `calculatePath` answers in 0.01–0.08 s at 30–144 frames a second. Now and then it never answers. Its hidden agent stands on the destination and counts as a man until the frame after its deletion.

## Proposed change

| Situation | Expected result | Reason |
| --- | --- | --- |
| Incoming fire, cover too far for a hop or behind a wall, route known | One hop the whole way | The old 8 m launch stopped him in the open before the `doMove` |
| In COMBAT, an engine walk to cover makes no headway for 1 s before the first step or 0.6 s after it | A hop along the route takes over, at most four in one walk | The engine may hold him for the rest of the walk |
| The same outside COMBAT | The engine has 2.2 s | It needs up to 1.8 s to get up and turn in peace, and nothing holds him there |
| No route: indoors, off terrain, over 60 m, or more than twice the straight line plus 15 m | The engine walks, as before | No checked way to follow |
| A squadmate in the way | He passes on the clear side | A hop used to end there |
| New order, waypoint edit, `disableAI "PATH"`, captive or bCombat disabled during the hop | The hop ends and the order stands | Orders come first |
| `disableAI "MOVE"` during the hop | Not noticed. He runs on to the cover and the lock is lifted | Existing limit of hops, see below |

The way is the straight line where a man's width of level ground is clear, otherwise the route from `calculatePath`, shortened where he can cut across. He runs to a point 1.5–5 m ahead on the route, chosen so that the line to it is clear of walls. Runs longer than 12 m are upright.

**Ownership.** The cover task owns the hop and its `"move"` claim. The first stride passes the same unscheduled `cover_launch` check as every other launch. A takeover ends when the walk's own `doMove` disappears before arrival, which is how a `doFollow` shows while `MOVE` is off. Cleanup, hand-back and locality loss go through the existing `hop_end` and `hop_stop`. The route record and the agent are local to the machine. See [command ownership](../command_ownership.md).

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

Setting: **Keep Moving Under Fire** (`bcombat_allow_steady_travel`), on by default, needs **Direct Cover Hops**.

Revise or drop the change if soldiers clip through walls or each other, ignore orders, or look mechanical on long runs in play.

@@RESULTS@@
