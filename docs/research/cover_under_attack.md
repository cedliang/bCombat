# Cover moves under Arma's own attack order

[Research queue](README.md) · Last updated 2026-12-24 · Tested ref `a5bbf36` (`claude/test_reliability`) · [Arma 3 2.22.154089](engine_builds/2.22.154089.md) Linux x64 dedicated, CBA 3.20.0.261124 · [Probe and readers](probes/cover_under_attack/README.md)

**The question.** Arma can give a soldier its own `ATTACK`. A `doMove` does not move him then, so bCombat sends him to cover by `moveTo`. In `test_attack_cover` about a fifth of those soldiers never arrive (227 of 288 did). What happens to them, what decides it, what does it cost and how often does it happen in a fight?

## Findings

1. **The `ATTACK` has a destination of its own, and it wins.** 0.2 to 0.8 s after the `moveTo`, the soldier's plan jumps to a point about 115 m away, beyond the enemy. The `moveTo` is given again and overwritten again. He walks to within a few metres of the spot and is then led past it. Of 22 soldiers whose plan left the spot in the first 3 s, 17 did not arrive. Of the other 68, all did.
2. **The test's fifth is no rate for fights.** It sends each soldier off in the first seconds of the mission, at the start of his `ATTACK`, and takes the first man of the squad who has one. That was the second member in 72 of 90 squads and the third in 18. All 22 early losses were second members.
3. **It is rare in fights.** 25 of 2569 cover moves (1%) went by `moveTo` under an `ATTACK` and did not arrive for another reason than death.
4. **Those who arrive lose nothing.** They start and arrive as fast as soldiers without an `ATTACK`.
5. **TRIALHEAD**

## What happens to those who do not arrive

All counts are of the test's K1: a RED subordinate in `ATTACK`, a spot 16 m off, an enemy 90 m ahead.

| Runs | Arrived | Came within 5 m, then led away | Stopped part way | Hardly nearer | Stood near the spot |
| --- | --- | --- | --- | --- | --- |
| 128 earlier missions, read from their 0.5 s traces, v1.29 and the test-reliability builds together | 945 of 1152 | 173 | 15 | 15 | 4 |

This is a wider count than the 288 in the brief, which are among them.

Ten missions with every plan change logged (30 fps, bursts of 0.2 s and 1.5 s, which made no difference: 36 and 37 of 45):

| The plan | Soldiers | Arrived | Dragged off | Timed out |
| --- | --- | --- | --- | --- |
| Left the spot within 3 s | 22 | 5 | 15 | 2 |
| Stayed, or left later | 68 | 68 | 0 | 0 |

TRIALCOUNTS

## What decides it

- **The attack's own point.** `expectedDestination` changes from the spot to a point 111 to 117 m from it, beyond the enemy. It is the same `ATTACK` throughout: the command does not change. The soldiers who arrive have an `ATTACK` whose plan stays put.
- **Not a new `ATTACK`.** In controlled lanes the plan also leaves the spot when a fresh `ATTACK` begins, 10 to 16 s after the last one. By then most have arrived.
- **Not the burst length, the frame rate or the age of the `ATTACK`.** In the lanes 106 of 108 arrived at 30 fps and 103 of 107 at 60. In fights no age stood out.
- **Place in the squad seems to matter:** 22 of 72 second members lost the plan early and 0 of 18 third members (Fisher p 0.005). *Not known* is why, or what makes the engine choose the far point. The controlled lanes seldom have it: 209 of 215 arrived there.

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

TRIAL
## Limits

- No Headless Client run. The mechanism is the engine's planning of a local soldier, so nothing suggests a difference, but it was not checked.
- VR terrain only. The fights are the benchmark scenes.
- Fights were read from one build. Nothing here compares builds in fights.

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
