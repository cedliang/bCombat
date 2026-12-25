# The time a wounded soldier gets to reach cover

24 December 2026 · Base `a5bbf36` · Work `claude/wounded_cover_time` · Found while studying cover moves under `ATTACK` (`claude/cover_under_attack`)

## Outcome

**Since 25 December 2026 part of the dev feature Body** (`bcombat_dev_body`), on master since 26 December (merge `f42da69b`), to be judged by watching. `bcombat_cover_wounded_walk_on` is true there and only tells the part apart from the others. With the switch off he is stopped at 10 s as before, and `test_wounded_cover_time` checks both. No new trial of lives was made for it. What follows is the record of the branch it comes from.

Built as rule B: a wounded soldier walks on past the 10 s while he gets nearer, for 25 s at most. **Switched off by default.** Both trials that were to decide on lives missed their mark, so by the criteria below the recommendation is off. All wounded panels together still point the same way, about 7 fewer dead in a hundred of the soldiers concerned, so the maintainer has reason to try it. The switch is `bcombat_cover_wounded_walk_on` in `addons/main/lib/task.sqf`. [Results](#results).

## Decision and scope

A soldier runs for cover and gets 10 s to reach it. That fits a soldier who runs. One with wounded legs walks at about 1 m/s, so any cover farther than about 8 m is out of his reach: the limit stops him in the open, part way, while he is still getting nearer. A few seconds later he is often sent off again.

The question is whether letting him finish keeps him alive. The change concerns only a reactive cover move (incoming fire, a hit, a halt) that goes by `doMove` or `moveTo` and whose soldier is wounded: `damage` of 0.5 or more, or `hitLegs` of 0.5 or more. That is the same test that already refuses him a hop. Whole soldiers, positioning moves, contact moves and spots inside buildings keep their limits.

## What the logs show

Counted from cover moves recorded on `a5bbf36` in `bench_attack`, `bench_contact` (30 and 60 fps) and 24 missions of `bench_teamfight` 24v24 (12 each at 30 and 60 fps), 2569 moves in all.

| | Wounded | Whole |
| --- | --- | --- |
| Cover moves | 445 | 2124 |
| Timed out | 106 (24%) | 40 (2%) |
| Metres to the spot, median [10%, 90%] | 9.2 [2.3, 24.1] | 11.3 [2.6, 23.5] |
| Sent farther than 12 m | 196 (44%) | 1015 (48%) |
| Net pace once moving, moves of 6 m or more | 1.1 [0.2, 3.1] m/s | 3.6 [1.7, 3.9] m/s |

The wounded are of two kinds. Of the 275 moves of 5 m or more, 103 went at a walk, about 1.0 m/s: 66 timed out and 19 arrived. In 126 he could still run: 31 timed out and 58 arrived. The other 46 hardly moved, 39 of them because he died.

**The 106 that timed out.** They had 18.9 m to go at the start and 8.1 m left at the end (medians). 81 were still getting nearer, by more than 0.4 m/s over the last 4 s. At that pace they needed 7.5 s more [0.7, 19.4]: 25 would have been there within 4 s, 46 within 8 s and 71 within 15 s. That is arithmetic, not a trial.

**What stopping costs (24v24 only, 82 time-outs).** The next request came for 45 of them, after 3.5 s [0.9, 33], for a spot about 10 m away; 16 of those arrived, 14 timed out again and 8 died.

| Dead within | 10 s | 20 s | 30 s |
| --- | --- | --- | --- |
| Wounded, stopped by the limit | 17 of 76 (22%) | 24 of 73 (33%) | 28 of 73 (38%) |
| Wounded, arrived, from 8 m or more | 0 of 45 | 2 of 42 | 4 of 42 |
| Wounded, arrived, any distance | 13 of 161 (8%) | 26 of 153 (17%) | 38 of 148 (26%) |

**Why this does not settle it.** Those who arrived are not the same soldiers in the same fire. A wounded soldier on his way dies at about 3.6 per 100 s after the sixth second, one stopped in the open at about 1.9 per 100 s over the next 20 s, one in cover at about 0.9. So walking on costs more at first and pays back only once he is there. Put together, these rates promise about the same number of dead after 20 s and slightly fewer later. The gain in lives may be small or nil. Only a trial can tell.

## The other side, not part of this change

A soldier who cannot run could be sent to nearer cover in the first place. Of the 310 moves whose soldier was already wounded when he asked, 114 (37%) went to a spot farther than 12 m and 82 timed out. The median was 6.2 m, against 11.3 m for whole soldiers, of whom 1015 of 2124 (48%) went farther than 12 m. The difference may come from where the wounded are, since nothing in the choice of cover asks about his legs (*read in code*). Whether it should is a separate decision.

## The two rules

| | A. Limit by distance | B. Limit by progress |
| --- | --- | --- |
| Rule | 4 s to get going, plus the leg's metres at his own pace: 0.9 m/s with wounded legs, 2.4 m/s with sound ones (both measured above) | When the 10 s are up he goes on as long as he came half a metre nearer than ever before within the last 2 s |
| Stuck soldier | Waits out the whole limit | Stopped after 10 s, as today |
| Slower or faster than expected | Stopped part way, or fine | Fine |
| Detour that leads away from the spot first | Fine | Stopped if it lasts beyond 2 s |

Neither shortens today's limit. Both end 25 s after the task began. The spot is reserved for him in his group for 25 s, and after that a comrade may be sent to the same place. During the move a new cover decision is refused ("running"), so an open-ended walk would also bind him to an old choice.

The rule stays inside `bcombat_fnc_task_move_to_cover`, which owns the move, its limit and its cleanup. It gives no order and only reads his own wounds, his own position and his own spot. The switch is a script variable, `bcombat_cover_wounded_time`.

## How it will be judged

Written before the runs.

**Runs.** `bench_teamfight` 24v24, both spawn sides, one fight per fresh mission, shipped burst length, four arms at the same moment: `a5bbf36` twice, A and B. Three panels:

1. 30 fps, 48 missions an arm in two runs, every soldier with an even chance of starting with wounded legs (`hitLegs` 0.6). This panel decides. A pilot of 8 missions gave about 9 countable soldiers a mission. The fights as they are give about three.
2. 30 fps, 24 missions an arm, the scenario as it is. A check on the first.
3. 60 fps, 24 missions an arm, wounded as in 1. A check on the first.

About 400 soldiers an arm in panel 1 can show a difference of about 6 points. A smaller one stays unseen. The pilot is not counted. Its dead within 30 s were 8 of 21 and 5 of 14 in the two copies, 13 of 22 under A and 8 of 21 under B, which says nothing yet.

**Who is counted.** Each soldier's first cover move that is still under way when the ordinary limit comes, if he is wounded at that moment. Up to then all arms are the same, so this compares like with like. A soldier's later moves are not counted.

**Lives decide.** The measure is the share dead within 30 s of that moment, against both reference copies pooled.

| Result in panel 1 | What follows |
| --- | --- |
| Lower than the pooled references with Fisher p < 0.05, the two copies not themselves apart at p < 0.05, and panels 2 and 3 taken together not showing more dead | Built, recommended on |
| Not lower at that level, but the 95% interval excludes 5 points more dead | Reported as harmless and unproven. Not recommended for lives. The other measures say what it buys |
| Anything else, or higher | Not recommended |

If both rules pass, the one with fewer dead is recommended, and B if they are within 3 points of each other, because it does not leave a stuck soldier waiting.

**Also reported, deciding nothing:** wounded moves that ran out of time, arrivals, deaths on the way, dead within 10, 20 and 60 s, seconds in an enemy's view during those 30 s and how many of them he stood still, rounds fired, deaths per mission.

The fights must not be read as a whole: at this size a difference in survivors is noise.

### After panels 1 and 2: one more question, written before its run

Neither rule passed. In panel 1 the dead within 30 s were 1.3 points fewer under A [-6.7, +4.0] and 4.3 fewer under B [-9.7, +1.1]. Both intervals exclude 5 points more, so both count as harmless and unproven. But of the measures that decide nothing, one stood out: dead within 60 s under B, 61% of 477 against 69% of 1024 (p 0.003). That is where the rates in the logs had put the gain, after he has arrived. It was picked after the fact, among several, so it needs its own trial.

**Confirmation.** 30 fps, wounded as in panel 1, fresh missions, 48 with B and 48 of the reference at the same moment. The only measure is the share dead within 60 s of the mark. B is recommended on if it is lower with Fisher p < 0.05 and panels 2 and 3 taken together do not show more dead within 60 s. Otherwise the recommendation is off. A is dropped: it gains less everywhere and leaves a stuck soldier waiting.

## Results

24 December 2026, Arma 3 2.22.154089, Linux dedicated, no Headless Client. Share dead after the moment the ordinary limit comes, first such move of each wounded soldier. Every arm ran at the same moment as its references.

| Panel | Rule | Dead within 30 s | Reference | Dead within 60 s | Reference |
| --- | --- | --- | --- | --- | --- |
| 1. Wounded from the start, 30 fps, 48 missions an arm | A | 237 of 489 (48%) | 510 of 1024 (50%) | 324 (66%) | 707 (69%) |
| | B | 217 of 477 (45%) | | 292 (61%) | |
| 2. The fight as it is, 30 fps, 24 an arm | A | 43 of 95 (45%) | 76 of 180 (42%) | 58 (61%) | 111 (62%) |
| | B | 37 of 76 (49%) | | 48 (63%) | |
| 3. As 1, 60 fps, 24 an arm | A | 99 of 230 (43%) | 260 of 494 (53%) | 142 (62%) | 341 (69%) |
| | B | 98 of 267 (37%) | | 163 (61%) | |
| 4. Confirmation, as 1, 48 an arm | B | 221 of 517 (43%) | 234 of 506 (46%) | 329 (64%) | 347 (69%) |

**Judged by the criteria.**

- Panel 1, dead within 30 s: A 1.3 points fewer [-6.7, +4.0], p 0.66. B 4.3 fewer [-9.7, +1.1], p 0.12. Neither passes. Both are harmless and unproven.
- Panel 4, dead within 60 s: B 4.9 points fewer [-10.7, +0.9], p 0.10. It does not pass. So the recommendation is off.
- The two reference copies never differed at p < 0.05.

**What still speaks for B.** This was added up afterwards and decides nothing. B had fewer dead than its reference in each wounded panel, at 30 s and at 60 s. Together that is 42.5% of 1261 against 49.6% of 2024 at 30 s, 7.1 points fewer [-10.6, -3.7 when whole missions are drawn], and 6.8 points fewer at 60 s [-9.9, -3.7]. Without panel 1, which suggested the 60 s, it is 6.0 fewer at 60 s [-10.3, -2.0].

**What speaks against it.** Panel 2, the only one with the fight as it is, shows nothing: 6.5 points more dead at 30 s [-6.9, +19.8] and 1.5 more at 60 s, on 76 soldiers. It is too small to say either way.

**What it buys and costs.** Panels 1 and 4:

| | Reference | B |
| --- | --- | --- |
| Wounded cover moves that arrived | 24 to 25% | 43%, 40% |
| Ran out of time, a mission | 13 to 15 | 4 |
| Died on the way | 29 to 32% | 37%, 38% |
| Reached the spot within 30 s of the old limit | 33%, 34% | 58%, 62% |
| Seconds in an enemy's view, of those 30 | 13.1 to 14.9 | 12.5, 11.7 |
| Of them standing still | 7.3 to 8.0 | 4.8, 4.2 |
| Rounds fired in the 60 s, median | 2 to 3 | 1 |

More die *on the way* because they are on the way for longer. A soldier stopped by the limit dies just as often, but not during a move. He also fires a little more.

## Verification

`hemtt check`, `hemtt build --no-bin` and the self-test pass on the merge with `origin/master`. The full suite (`--hc -j 4`) ran three times with the rule off: 95 of 96 passed each time, no script errors, `test_hc_locality` passed. The one failure was `test_attack_codex` each time: one of its soldiers was not in an `ATTACK` within 16 s. The base `a5bbf36` fails the same way in the same kind of run (1 of 1). Alone the test passed 5 of 5 on both. In all four failures it ran late in its shard, on ground that `test_peek_arrival` or `test_edge_response` had used in three of them. So it is an older fault of that test, not of this change. It is not fixed here.

`test_wounded_cover_time` covers the rule: a wounded soldier walks on past 10 s and arrives, without the rule he is stopped part way, a soldier who is walled in is stopped at 10 s whether wounded or not, and the upper bound ends the walk.

Not checked: a Headless Client, terrain other than VR, `bench_attack` and `bench_contact` with the rule, and moves toward spots in buildings, which keep their own limit.

**In play, with Dev: Body on:** a soldier with wounded legs limps the whole way to his cover instead of stopping in the open after ten seconds. If it has gone wrong, he limps on for a long time under fire without shooting back, or toward a spot that no longer protects him.
