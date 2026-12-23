# Cover moves under Arma's own attack order

[Research queue](README.md) · Last updated 2026-12-24 · Tested ref `a5bbf36` (`claude/test_reliability`) · [Arma 3 2.22.154089](engine_builds/2.22.154089.md) Linux x64 dedicated, CBA 3.20.0.261124 · [Probe and readers](probes/cover_under_attack/README.md)

**The question.** Arma can give a soldier its own `ATTACK`. A `doMove` does not move him then, so bCombat sends him to cover by `moveTo`. In `test_attack_cover` about a fifth of those soldiers never arrive (227 of 288 did). What happens to them, what decides it, what does it cost and how often does it happen in a fight?

## Findings

1. **The `ATTACK` has a destination of its own, and it wins.** Mostly 0.2 to 0.9 s after the `moveTo`, the soldier's plan jumps to a point about 115 m away, beyond the enemy. bCombat gives the `moveTo` again only 2 s or more later, and it is often overwritten again. He walks to within a few metres of the spot and is then led past it. Of 70 soldiers whose plan left the spot in the first 3 s, 18 arrived. Of the other 218, 211 did.
2. **The test's fifth is no rate for fights.** It sends each soldier off in the first seconds of the mission, at the start of his `ATTACK`. In fights 25 of 2569 cover moves (1%) went by `moveTo` under an `ATTACK` and did not arrive for another reason than death.
3. **Those who arrive lose nothing.** They start and arrive as fast as soldiers without an `ATTACK`.
4. **Giving the `moveTo` again at once helps the test's soldiers.** As built, 142 of 144 arrived, against 229 of 288 on the unchanged build at the same moment. In fights it cost nothing that could be measured and gained little: 77 of the 92 survivors sent this way arrived, against 194 of 249. It is on the branch, switched on.

## What happens to those who do not arrive

All counts are of the test's K1: a RED subordinate in `ATTACK`, a spot 16 m off, an enemy 90 m ahead.

| Runs | Arrived | Came within 5 m, then led away | Stopped part way | Hardly nearer | Stood near the spot |
| --- | --- | --- | --- | --- | --- |
| 128 earlier missions, read from their 0.5 s traces, v1.29 and the test-reliability builds together | 945 of 1152 | 173 | 15 | 15 | 4 |

This is a wider count than the 288 in the brief, which are among them.

The two unchanged arms of the first [trial](#two-remedies-tried) logged every plan change. 32 missions, 288 soldiers, shipped burst length:

| | Soldiers | Arrived | Dragged off | Timed out |
| --- | --- | --- | --- | --- |
| Plan left the spot within 3 s | 70 | 18 | 44 | 8 |
| Plan stayed, or left later | 218 | 211 | 1 | 6 |
| 30 fps | 144 | 123 (85%) | | |
| 60 fps | 144 | 106 (74%) | | |

Of the 59 who did not arrive, 47 had come within 5 m, a median 3.5 m. When bCombat gave up they were 16.5 m away again. Ten earlier missions at 30 fps showed the same with bursts of 0.2 s and of 1.5 s (36 and 37 of 45).

## What decides it

- **The attack's own point.** `expectedDestination` changes from the spot to a point 111 to 117 m from it, beyond the enemy. It is the same `ATTACK` throughout: the command does not change. The soldiers who arrive have an `ATTACK` whose plan stays put.
- **Not a new `ATTACK`.** In controlled lanes the plan also leaves the spot when a fresh `ATTACK` begins, 10 to 16 s after the last one. By then most have arrived.
- **Not the burst length or the age of the `ATTACK`.** In fights no age stood out.
- **Perhaps the frame rate.** In the first trial fewer of the test's soldiers arrived at 60 fps (Fisher p 0.02), in the second as many (115 and 114 of 144). In the lanes there was no difference: 106 of 108 at 30 fps and 103 of 107 at 60.
- **Perhaps the place in the squad.** 67 of 239 second members lost the plan early and 3 of 49 third members.
- *Not known:* what makes the engine choose the far point. The controlled lanes seldom have it: 209 of 215 arrived there.

## What it costs the soldier

Medians [10%, 90%], whole soldiers.

| | First metre, s | Whole move, s | Standing on the way, s |
| --- | --- | --- | --- |
| Lanes, spot 16 m off, with an `ATTACK` | 1.9 (90%: 4 to 5.5) | 6.2 to 8.4 | 1.6 to 4.1 |
| The same without | 2.0 [1.0, 3.2] | 6.7 | 1.7 |
| Fights, by `moveTo` under an `ATTACK`, arrived (77) | 1.6 [0.3, 2.6] | 5.6 [2.7, 11.8] | 1.8 [0, 3.0] |
| Fights, by `doMove` without one, arrived (498) | 2.1 [0.3, 2.8] | 5.7 [2.5, 9.3] | 1.7 [0.2, 3.0] |
| Fights, by `moveTo`, did not arrive (15) | 0.7 [0.2, 7.0] | 18.0 [4.2, 31.7] | 3.7 [0, 23.1] |

The ranges in the first row are over the lanes, which differ in how old the `ATTACK` was. So the price falls on the few who fail: about 12 s more on the move.

## How often in fights

`a5bbf36`, a log-only observer on every cover move, 30 and 60 fps.

| | Moves | Asked for under an `ATTACK` |
| --- | --- | --- |
| `bench_attack` and `bench_contact` | 461 | 79% |
| `bench_teamfight` 24v24, 30 fps / 60 fps | 2108 | 19% / 13% |
| First contact at 80 m, YELLOW / RED | 320 / 121 | 6 / 23 |
| First contact at 200 m, YELLOW / RED | 322 / 113 | 3 / 15 |

What became of the 701 under an `ATTACK` in the first two rows:

| How he went | Moves | Outcome |
| --- | --- | --- |
| By hop only | 392 | 96% and 89% of the survivors arrived |
| `ATTACK` interrupted, then `doMove` | about 132 | 60 arrived, 40 died, 30 timed out (24 of them wounded) |
| By `moveTo` | 151 | 87 arrived, 39 died, 25 did not arrive |
| Given up at the interruption, because another order lay under the `ATTACK` | 28 | 18 times a formation order, 10 times a move |

Without an `ATTACK` 89% and 88% of the survivors arrived. The formation order in the last row is probably bCombat's own earlier `doFollow` (*inferred*). At 28 of 701 it costs about as many moves as the drag does. It was not pursued.

## Two things found on the way

**Wounded soldiers run out of time.** 106 of 445 cover moves by wounded soldiers hit the 10 s limit, against 40 of 2124 by others. It has nothing to do with the `ATTACK` and is handled on its own branch (`claude/wounded_cover_time`).

**First contact at 80 m: orders replaced.** 90 of 320 cover moves ended as "order replaced", a median 1.3 s after the request. In 44 of the 90 the squad leader was already dead when the move was asked for. That was not looked into here.

| How the move ended | Leader alive at the request | Leader dead |
| --- | --- | --- |
| Arrived | 113 | 26 |
| Order replaced | 46 | 44 |
| Died | 82 | 4 |
| Other | 5 | 0 |

To recount: scene `cover_80_lethal` of the first-contact runner on `claude/contact_posture` (`883316b`, `docs/research/probes/first_contact/arms/run.py`), set B, addon `a5bbf36`, one wave a mission, 3 missions at 30 fps and 3 at 60, with `observe.sqf` loaded. Then `python3 -I fights.py --ends LOGS`.

## Two remedies tried

The [criteria](#criteria-written-before-the-runs-they-judge) were written first. Four arms at the same moment, 16 missions each, on the test's own soldiers:

| Arm | Arrived | At 30 fps / 60 fps | Plan left within 3 s, and arrived | Standing on the way, s |
| --- | --- | --- | --- | --- |
| Unchanged | 115 of 144 | 63 / 52 of 72 | 10 of 35 | 1.9 [0.9, 4.7] |
| Unchanged, second copy | 114 of 144 | 60 / 54 | 8 of 35 | 1.9 [0.8, 6.3] |
| `moveTo` again as soon as the plan leaves the spot | **138 of 144** | 70 / 68 | 36 of 41 | 1.7 [0.8, 4.6] |
| `ATTACK` interrupted at the start of every such leg, then `doMove` | 91 of 144 | 54 / 37 | - | 2.4 [1.0, 5.3] |

- **The earlier repeat passes.** 96% against 80%, Fisher p 0.000002. In the lanes it cost no fire: 42.5, 40 and 38.5 rounds in 35 s (medians for three ages of `ATTACK`) against 42, 40 and 37.5.
- **The interruption fails.** Fewer arrive (63% against 80%, p 0.0004). All 53 ran into the 10 s limit, a median 2.6 m short. A `moveTo` gets 8 s more.

### As built, and in fights

`bcombat_fnc_cover_plan_left` in `lib/task.sqf`, switch `bcombat_cover_attack_prompt`. While the soldier is on such a `moveTo` under an `ATTACK` and his plan is more than 2.5 m off the spot, the `moveTo` goes out again. The old limits hold: at most 8 times and 1.5 s apart. The mod used to wait 2 s after each order and then watch for another second. No new order and no new issuer.

**The test's soldiers again**, 16 missions an arm: 142 of 144 (70 of 72 at 30 fps, 72 of 72 at 60) against 116 and 113 of 144 on the two unchanged copies.

**Fights**, the build beside three copies of the reference at the same moment, shipped burst length:

| Soldiers sent by `moveTo` under an `ATTACK` | Build: arrived, of survivors | Reference | Standing on the way, median s |
| --- | --- | --- | --- |
| `bench_attack`, `bench_contact`, 25 missions an arm at 30 fps | 21 of 22 | 46 of 55 | 1.6 against 1.4 |
| The same, 15 an arm at 60 fps | 13 of 13 | 24 of 30 | 0.7 against 1.7 |
| 24v24, 24 an arm at 30 fps, in two runs | 43 of 57 | 124 of 164 | 2.1 against 2.0 |

- All cover moves together arrive as often as before (76% both).
- **Headline measures.** The criterion counts any that moves against the build by more than the copies differ and beyond the 95% interval. Of 284 compared, 14 crossed that line in either direction, which is what chance alone gives (5%). So the line cannot tell a cost from chance, and a stricter one should have been written. Two went against the build in 24v24 with the eastern spawn: attackers took 2.2 s longer to move on after cover (mostly in the first run: 3.2 s, then 1.2 s) and gave up 3.5 more cover moves a mission. The western spawn showed neither.
- **Walls and buildings.** `bench_detour`, 12 missions an arm: soldiers under an `ATTACK` reached the far side of a wall in 11 of 12 cases against 10, and the inside of a building in 11 of 12 against 7. With the early give-up on, both were equal.
- The 24v24 panel ran twice because the first run had flagged the time to move on.

**Is it worth having?** In fights it can change about 1% of cover moves, which is close to the rounding error the criterion names. It is proposed because it is a dozen lines and no cost was measured. Leaving it out would lose little.

**In play:** a soldier who attacks and is sent to cover should reach it and stay there. If this has gone wrong, he will stutter on the way, with a short stop every second or two, or stand near the cover without settling.
## Limits

- No Headless Client run. The mechanism is the engine's planning of a local soldier, so nothing suggests a difference, but it was not checked.
- VR terrain only. The fights are the benchmark scenes.
- What an earlier repeat does to a soldier's own shooting in fights was read only from the benchmark totals.

## Criteria, written before the runs they judge

**Candidates on the test's own soldiers.** `test_attack_cover` K1, 16 fresh missions an arm (8 at 30 fps, 8 at 60), about 144 soldiers an arm. Four arms run at the same moment: the build as it is, twice; the `moveTo` repeated as soon as the plan leaves the spot ("again"); the `ATTACK` interrupted at the start of every native cover leg ("pulse").

- **Better:** at least 10 points more arrivals than the two unchanged arms pooled, Fisher p under 0.01, and the unchanged arms less than 10 points apart.
- **Harm** (from the controlled lanes, where the enemy stays in view): the median of rounds fired in the 35 s from the order more than 10% lower, or the first shot after the move more than 1 s later.
- **Worth building** only if it is better, does no harm, and the share of cover moves in fights that it can change is not a rounding error. The fights already read say that 25 of 2569 cover moves (1%) used a `moveTo` under an `ATTACK` and did not arrive for another reason than death.

**The build of "again" in fights.** Written after the trial on the test's soldiers, which it passed, and before any fight with it. The build differs from the probe in two ways: it does not count a frame without any plan as a plan that left the spot, and it keeps the existing repeat after 3 s without headway.

- K1 again, 16 missions an arm, the build beside two copies of the reference: the same bar as above.
- `bench_attack` and `bench_contact` (25 fresh missions an arm at 30 fps, 15 at 60) and 24v24 (12 an arm at 30 fps), the build beside three copies of the reference at the same moment, all with the observer.
- **It costs something**, and is not proposed, if soldiers sent by `moveTo` who live stand still more than 1 s longer (median) than in the pooled copies, if fewer of them arrive by 10 points or more, or if any headline measure of the benchmarks moves against it by more than the two copies differ from each other *and* outside the 95% interval of the pooled copies.
- A gain in the fights is not expected to show. About 1% of cover moves can change.
