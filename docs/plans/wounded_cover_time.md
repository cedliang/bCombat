# The time a wounded soldier gets to reach cover

24 December 2026 · Base `a5bbf36` · Work `claude/wounded_cover_time` · Found while studying cover moves under `ATTACK` (`claude/cover_under_attack`)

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
