# The body's routines become the mod's own

[What the body can deliver](../decision_roadmap.md#what-the-body-can-deliver) · 25 December 2026 · Base `7c05abb9` · Work `claude/body_adopt`

## Decision and scope

The maintainer watched the body line for ten minutes, liked it and adopted it. Everything behind the dev feature **Body** (`bcombat_dev_body`) becomes what bCombat does, and the switch goes. Three steps, each a commit of its own so that it can be read alone:

1. **Repairs** a review of the line had asked for.
2. **Adoption.** The switch goes from the mod, the tests, the benchmarks and the text.
3. **A new name** for the setting all of it rests on: **Direct Cover Hops** (`bcombat_allow_direct_hop`) is now **Driven Movement** (`bcombat_allow_driven_movement`), one setting for every movement bCombat plays itself. **Experimental: Native Lean** and **Evasive Prone Rolls** keep theirs.

Two things came on top. **An eighth repair:** with the routines on by default the suite showed a soldier jump 4 to 5 m after his run ([below](#a-jump-after-the-run)). And tests of the line were made steady, in commits that touch no mod line.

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

### A jump after the run

A run to cover from an upright stand, or one that takes a runner over, ends standing, and the soldier kneels at the spot. He got `MOVE` back as soon as he stood still. Under an engine `ATTACK` Arma keeps its own path through all of this, and while he was still going down it set him back onto it: 4.2 to 4.9 m in one frame, out of the cover he had just reached.

| `test_c3_hop_guards` G9, alone on a server | Jumped |
| --- | --- |
| `7c05abb9`, routines off (the default then) | 0 of 60 |
| `7c05abb9`, routines on | 16 of 60 |
| This branch before the repair | 19 of 60 |
| With the repair | 0 of 60, no step over 0.8 m |

So it is a fault of the line and none of its repairs. Nobody saw it because the test ran with the switch off. Now `MOVE` comes back once he kneels, after 2 s at the latest (`bcombat_hop_kneel_max`). In the traces that is about 0.8 s later than before, in which he cannot turn to a target either. Without an `ATTACK` nothing changes.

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

### In fights

The panel was run three times, each with a new launch order: twice on the build before the jump was repaired (`258e3126` in full, `124858e0` the fights only), once in full on the repaired one (`71146c1c`). The mod's code is that of the branch as delivered.

**The repaired build against the base: none of the harm written down above.** Differences are head minus base with 95% intervals.

| Scene (20 pairs a row) | Attackers alive | Defenders alive |
| --- | --- | --- |
| Broken ground, 60 frames | +0.02 (−0.06 to +0.10) | 0.00 (−0.08 to +0.08) |
| Broken ground, 30 frames | 0.00 (−0.11 to +0.11) | 0.00 (−0.06 to +0.06) |
| Village, 60 frames | +0.01 (−0.16 to +0.18) | +0.03 (−0.11 to +0.16) |
| Village, 30 frames | +0.03 (−0.11 to +0.18) | 0.00 (−0.09 to +0.10) |

| Ambush (10 pairs a row) | Ambushers killed | Own dead | Hits taken | Exposed, first 10 s |
| --- | --- | --- | --- | --- |
| 80 m | −0.2 (−1.0 to +0.6) | +0.2 (−1.1 to +1.5) | +0.1 (−5.5 to +5.7) | −0.02 (−0.09 to +0.04) |
| 200 m | 0.0 (−0.7 to +0.6) | −0.05 (−0.8 to +0.7) | −0.35 (−2.6 to +1.9) | **−0.025 (−0.050 to −0.001)** |

Travel under an ambush: +0.02 made their way (−0.03 to +0.06).

**Every interval that leaves out zero, in all three panels:**

| Panel | Measure | Difference | Reads |
| --- | --- | --- | --- |
| Before the repair, 1 | Village at 60 frames, defenders alive | +0.117 (+0.007 to +0.227) | Against: attackers kill fewer. At 30 frames +0.108 (−0.008 to +0.224), with fewer attackers alive in both |
| Before the repair, 1 | Ambush at 200 m, exposed in the first 10 s | −0.052 (−0.091 to −0.014) | For |
| Before the repair, 1 | Travel along a wall, time standing still and time exposed | −0.04 s each | For, of no weight |
| Before the repair, 2 | Broken ground at 30 frames, defenders alive | +0.085 (+0.005 to +0.164) | Against |
| Before the repair, 2 | Village at 60 frames, short moves | +0.046 (+0.003 to +0.089) | Neither |
| Repaired | Ambush at 200 m, exposed in the first 10 s | −0.025 (−0.050 to −0.001) | For, within the floor of 0.043 |
| Repaired | Broken ground at 30 frames, frame rate | −0.02 | Of no weight |

**The first panel met the harm written down:** two village scenes said the same. That is why the fights were run again. All defenders of a panel together, 80 missions a side:

| | Defenders alive | Attackers alive |
| --- | --- | --- |
| Before the repair, first panel | +0.07 (±0.05) | −0.04 (±0.07) |
| Before the repair, both panels | +0.038 (±0.035) | −0.015 (±0.042) |
| Repaired | +0.009 (±0.045) | +0.015 (±0.062) |
| All three | +0.028 (±0.028) | −0.005 (±0.035) |

So at most the line favours the defender a little, by less than one soldier of 24. Whether the repair took that away or chance did is **not shown**: the two builds differ by less than their intervals.

**What it does show, in all panels together** (240 missions a side): a run to cover is given up less often (7.7 a mission, 10.1 before), more covers are held (54 against 50) and more of the soldiers in cover are really covered (0.838 against 0.820). These are extra looks at many columns, not measures named beforehand.

### Tests

The full suite with a Headless Client passes on the branch as delivered: 119 of 119, no script errors, `test_hc_locality` passed. It was run over a dozen times on the way. What failed there and why:

| Test | How often | Cause |
| --- | --- | --- |
| `test_c3_hop_guards` G9 | A third | The mod: [the jump](#a-jump-after-the-run), repaired |
| `test_fire_pause_ownership` | 3 of 5 in the suite | The new tests had moved it onto a shard with a client. There it passes 2 of 12 on the base and 1 of 12 here, without a client 12 of 12. Four tests were then kept off those shards. *Since 26 December none is* (see *Open*) |
| `test_cover_launch_waypoints`, `test_hc_cover_launch` "cross" | 3 of 40 | The cover lay at 90° off the run, exactly where taking over begins. It lies at 105° now: 100 of 100 |
| `test_cover_launch_waypoints` "duoCover" | 1 to 2 in 100 | As on the base (2 of 120) |
| `test_cover_launch_waypoints` "opening" | 2 of 50 | The spot had been passed over as stale: he covers a metre in one step of the simulation. Not seen on the base in 120 runs. *Not told apart from chance* |
| `test_attack_cover` K3 and K2o | 3 and 0 of 64 in its shard, once and twice more in the suite | As on the base (1 and 1 of 64): a `moveTo`, or a call-off, under an `ATTACK` that Arma does not carry out, known for long |
| `test_cover_reassessment` | 1 of 50 alone, 1 in the suite | He stands for ten seconds with the right order and plan, [as known](../research/suite_reliability.md). The base passed 50 of 50. *Not told apart from chance* |
| `test_moving_start` M3 | 1 of 50 | As on the base (1 of 50) |
| `test_hc_locality` | 1 of 15 in its shard | As on the base (2 of 25), in different checks |

**Three tests made steady.**

| Test | Before | Cause, always the fixture's | Now |
| --- | --- | --- | --- |
| `test_body_orders` | 3 of 100 failed | The enemy ahead was seen early. The runner went to COMBAT, lay down and never ran. The enemy now waits out of sight | 60 of 60, and 10 of 10 in its shard |
| `test_leaderless_motion` | 5 of 40 | A hop of 8 m from a standstill, its stop and its note can take over the three seconds it was watched | 60 of 60, 10 of 10 in its shard |
| `test_leaderless_cover` | 1 to 7 in 100 | The leader fell before the soldier had begun to walk, and the order went with him. In COMBAT Arma sometimes led him off. Six of his ten seconds could pass before the first step. A STOP that ended in its own frame was not seen. The enemies threw grenades | 100 of 100, 10 of 10 in its shard |

**Open.**

- **Frame handlers fell silent in 2 of about 1,400 missions of `test_leaderless_cover`,** both in one batch of 100 servers. Two runs to cover stood still 1 to 1.6 m short of the spot, and a half-second handler of the test's own fell silent in the same moment, at 8.9 s, as the first runs ended together. No script error was logged. A watch saw nothing in 600 further missions. *Corrected 26 December after a second reading of the logs:* it is not shown that CBA stopped for good. In one of the two missions the harness's own `EachFrame` handler still measured a frame at 23 s, and no later check of the test failed, among them a second run to cover that needs frame work. So handlers that were registered at that moment were lost, and what was registered later ran. *The cause is unknown.* Two things follow whatever it is: a run whose handler is lost keeps the soldier's `MOVE` lock and speed for as long as the task waits, because the task has no deadline of its own ([it has one now](hop_wait_deadline.md)), and the first watch could not have told a lost registration from a stopped dispatcher.
- **Soldiers who did not set off on shards with a client: settled on 26 December, in the tests.** The four tests are back on any shard, and the mod is unchanged. Cause, repair and counts are in [suite reliability](../research/suite_reliability.md#four-tests-back-on-the-client-shards). In short:
  - `test_leaderless_motion`, `test_screened_stop` and `test_upright_start` failed before any order. The shared fixture could not hold a soldier in the ready pose, because Arma puts him back into the idle one on a beat of its own.
  - `test_fire_pause_ownership` met a small behaviour of the mod that stays as it is, by the maintainer's decision. For a few frames after a `doMove` Arma reports `MOVE` without a destination, and bCombat does not yet count it as an order. Fire that begins in those frames takes its pause for about 0.1 s and gives it back at the next look. A case of its own records it now.
  - Apart from both, a soldier with an accepted Move and a plan stood six to seven seconds before walking, once in a trace without a client, as in the [study of late orders](../research/late_orders.md). *Still open.*
- In one mission in 100 every soldier stood in the pose for dragging a wounded man, [as known](../research/suite_reliability.md#broken-missions-soldiers-stuck-in-the-drag-pose).

## For the branches that build on the line

`bcombat_dev_body` is gone, and a read of it is an undefined variable. For `claude/body_corner` and `claude/leader_rule`:

- **Register a dev switch of your own** in the section `bCombat Dev` (`bcombat_dev_<line>`, off) and ask it for your parts only. Everything of the body line that asked for `bcombat_dev_body` now asks for nothing, or for `bcombat_allow_driven_movement`. On a conflict take this side's condition.
- **The option is `bcombat_allow_driven_movement`** everywhere, tests and benchmarks included. A benchmark that writes it cannot be compared with a build from before the rename.
- **`test_settings_init`** counts 87 settings and an empty list of dev features. One switch makes it 88 and a list of one.
- **Tests that never set the switch now meet the takeover, the upright start and the kneel.** Run yours ten times: that is how the jump was found.
- **Write the shard plan anew** (`run_tests.py shard-plan --write`) instead of merging it.
