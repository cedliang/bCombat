# The body's routines become the mod's own

[What the body can deliver](../decision_roadmap.md#what-the-body-can-deliver) · 25 December 2026 · Base `7c05abb9` · Work `claude/body_adopt`

## Decision and scope

The maintainer watched the body line for ten minutes, liked it and adopted it. Everything behind the dev feature **Body** (`bcombat_dev_body`) becomes what bCombat does, and the switch goes. Three steps, each a commit of its own so that it can be read alone:

1. **Repairs** a review of the line had asked for.
2. **Adoption.** The switch goes from the mod, the tests, the benchmarks and the text.
3. **A new name** for the setting all of it rests on: **Direct Cover Hops** (`bcombat_allow_direct_hop`) is now **Driven Movement** (`bcombat_allow_driven_movement`), one setting for every movement bCombat plays itself. **Experimental: Native Lean** and **Evasive Prone Rolls** keep theirs.

A fourth commit, tests only, makes three of the line's tests steady.

What the parts are and what they were measured to do stands in their own records: [takeover of a runner](moving_start_build.md), [upright start](upright_start_build.md), [the last stride](arrival_at_cover.md) and [the same for every hop](landing_of_hops.md), [the end of a walk](arrival_of_walks.md), [a squad without a leader](leaderless_cover.md), [the walk of a wounded soldier](wounded_cover_time.md).

## The repairs

| Fault | What a soldier did | Repair | Test |
| --- | --- | --- | --- |
| `cover_lock` released the record it had just marked | Held without a leader, he had the speed cap and nobody looked after it: no review, no release under a new order | The old lock is released before the new one is noted | `test_cover_lock` C1 |
| A lock without a snapshot could not be cleared | The record said "locked" for good, so the next hold set no cap and he was free to run off | The release takes the mark off. One of a soldier just lost to another machine stays for the code that hands him over | `test_cover_lock` C2, C3 |
| He braked before his first hop whatever the hop was refused for | Wounded legs, a speed cap, a mission's stance: he stood for a moment in the open, for a hop that could not come, and then gave the cover up | He brakes only where standing helps: no room to blend, or too far or blocked where a route may still lead there | `test_leaderless_motion` L4 and L7 |
| The ground check of a slow stop left out the first steps | Steps under 0.35 m were skipped, and the ground under them, up to 0.6 m, never looked at | Short steps add up until they are long enough to check. Up to 0.35 m at the very end stays unchecked, as before | `test_moving_start` M7 |
| Shoulders were looked for at the height of the spot, not of the ground beside it | On a slope the place a stride before the spot was tested too high or too low: walks were sent past the spot for nothing, or stopped in the open | The place follows the ground. A spot off the ground, as on a floor, keeps its height | `test_cover_slope`, on ground the test tilts by 0.35 m a metre |
| A walk past the spot was compared with the spot | Arma's plan leads 1.2 m past it, so only 0.8 m were left of the 2 m that tell his own order from another's | It is compared with the goal it was ordered to | `test_walk_arrival` K5 |
| *Found on the way:* the walk past the spot could end early and be read as an order | Beside a barrier on a slope Arma ended 11 of 110 walks downhill 1.1 to 1.7 m from the goal, the soldier half a metre aside. That was taken for somebody's order, and he gave the cover up beside it | In the frame of an end of its own Arma still names the goal. A `doFollow` clears the plan at once. Both are read now | `test_cover_slope` P4: 40 of 40 |

Each new case fails on `7c05abb9` and passes on the repair. The last row was not among the review's findings. It was not seen on level ground in over 100 walks along a barrier.

**Seen in the probes** (dedicated server 2.22, VR):

- `setTerrainHeight` works there on a mission's own ground and can be undone. The grid is 4 m.
- Without anything beside him Arma ends a `doMove` within 1.0 m of the goal in the plane, uphill and downhill at 0.35 and 0.6 m a metre, at a run and at a sprint (over 500 moves). *Verify:* what ends it earlier beside a barrier on a slope. In every such case he had been pushed 0.5 to 0.9 m aside.
- `expectedDestination` names the old goal in the frame of a new `doMove` and the new one a frame or two later. After a `doFollow` it reads `[[0,0,1e9],"DoNotPlan",true]` at once.

**Left as they are:** a hop refused at its start, after the dry run ("stop not clear"), is not followed by a brake. A `doMove` past the spot that an ATTACK buries and a `moveTo` replaces is compared with the spot again, with the 0.35 to 0.8 m less this leaves. A walk may end up to 1.8 m past the spot, once in 20 walks beyond the end of a barrier 2.2 m long.

## What the setting switches off

With **Driven Movement** off a soldier has none of the following, checked for each: no takeover, no upright start, no extra last stride, no dash of a wounded soldier. All of them begin with the same question (`bcombat_fnc_hop_eligibility`).

- **The hold without a leader rests on it too,** which it did not before. Without hops nothing can carry a soldier whom Arma takes no orders from. So with the setting off he is given a `doMove`, Arma loses it, and the cover is given up after the ordinary ten seconds, as before the line. No speed cap is set. Switched off in the middle of such a hold, the hold ends within 0.2 s and his speed is his own (`test_leaderless_motion` L1 and after L7).
- **Two parts stay on,** because they are ordinary orders to Arma and nothing is played: the walk that goes past the spot to end behind the cover, and the longer time for a wounded soldier's walk.

Each part keeps its script variable at the value that was watched. They are no settings and are for benchmarks: `bcombat_hop_takeover`, `bcombat_hop_upright_start`, `bcombat_hop_stop_screened`, `bcombat_hop_stop_screened_any`, `bcombat_cover_walk_past`, `bcombat_cover_wounded_walk_on`, `bcombat_leaderless_cover`. The dash of a wounded soldier never had one. `bench_wounded_hop` compares it with his walk now, and with an older build.

## Before and after in fights

**Written before the panel.** Base `7c05abb9` as it plays by default, so without the line, against the head. Ten pairs, which is twenty missions a side for a scene of the fights. It is the record of the adoption as a whole. It is no test of one part, and the adoption is decided already.

What would show harm, each against the [floors of one build against itself](../workpad/shelf_control.md):

| Measure | Harm is | Floor (half-width) |
| --- | --- | --- |
| Attackers and defenders alive, each fight scene | An interval that leaves out zero on the side of more dead for either side | 0.09 to 0.16 attackers, 0.045 to 0.14 defenders |
| Kills by each side in the fights | Fewer by one side while its own dead do not fall | The same men counted from the other side |
| Hits taken by each side | More, beyond zero | None on the shelf: read with the dead |
| Sustained stops, ground gained | More stops or less ground, beyond the floor | 0.02 to 0.025, 12 to 14 m |
| Ambush: own dead, hits taken | More, beyond zero | 80 m: 1.05 and 4.9. 200 m: 0.58 and 2.4 |
| Ambush: ambushers killed | Fewer. The hold without a leader cost fire in one of two earlier panels, and the maintainer accepts that. A loss of half the base's kills or more at either range would go back to the maintainer | 80 m: 0.68. 200 m: 0.66 |
| Travel under an ambush: share that made its way | Less, beyond the floor | 0.024 |

About four of 59 intervals leave out zero between two copies of one build. So one alone is a reason to look, and two that say the same are a finding.

## Results

The panel and the final checks follow the three commits.
