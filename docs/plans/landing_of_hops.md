# Where a hop leaves the soldier

**Status:** [adopted](body_adoption.md) after the maintainer watched it: the mod does this by default and the dev switch is gone. Follows [the arrival at the cover](arrival_at_cover.md), which repaired the stop of the upright start and the takeover and found the ordinary hop's 20 open places of 80 in the ambush at 40 m.

## In short

- **An ordinary hop leaves the soldier open to the threat he fled in 9 to 25% of holds.** Half of that is the stop, half the spot itself.
- **One more stride repairs the stop.** In 96 ambush missions the runs concerned end open in 1% instead of 94%. He takes 0.5 fewer hits in 20 s [0.02, 1.04], fires more, and 21% are dead after 20 s instead of 47%. By the rules written beforehand it stays, and it is a gain in fights.
- **It concerns one hop in 12 to 17 in the ambush and one in 25 in 24 against 24,** about two men a fight. Nothing of it will show in whole fights.
- **The walk lands far worse than the hop:** [half the walks in the ambush stop within a metre of the spot and in the open](#the-walk-lands-worse). Followed up in [the last metre of a walk](arrival_of_walks.md).

## The question

How often does a run to cover end in a place that is open to the threat the cover was chosen for? Is it the stop, which one more stride would repair, or the spot, which belongs to the choice of cover?

## The size of it

[landing.sqf](../research/probes/moving_start/fights/landing.sqf) asks the mod's own cover test at every hold, 0.6 m up, at his place and at the spot. 24 ambush missions with the dev feature off, 24 missions of 24 against 24 with it on. "A shoulder" is that a line from the threat reaches 0.2 m to the left or right of him, "the middle" that it reaches him.

| Hops that ended in a hold | Hops a fight | Open, a shoulder | Open, the middle | An enemy who knows him sees 0.6 m |
| --- | ---: | ---: | ---: | ---: |
| Halted squad ambushed at 80 m | 33 | 14% | 2% | 2% |
| The same at 40 m | 22 | 25% | 7% | 15% |
| Walking squad ambushed at 80 m | 21 | 12% | 2% | 4% |
| 24 against 24, both villages and broken ground | 45 | 9% | 4% | 16% |

Why they are open, a shoulder:

| | Open | One more stride hides him | The spot itself is open | Other |
| --- | ---: | ---: | ---: | ---: |
| The three ambush scenes, 600 hops | 99 | **49** | 38 | 12 |
| 24 against 24, 1,073 hops | 99 | **42** | 44 | 13 |

- **Both causes are real and about equal.** The stop gives two open places a mission of either kind.
- **By distance** there is no trend in 24 against 24: 11, 12, 7, 8 and 7% from under 4 m to over 20 m. Low cover is open three times as often as full cover, 20 against 6%.
- **More than half of the men in 24 against 24 whom an enemy sees are screened from the threat they fled** (94 of 167). Another enemy sees them, and no stop can change that.

## The change

An ordinary hop is handed the same threat as the upright start and makes the same comparison before it stops ([record](arrival_at_cover.md#the-change)): one more stride if this stop leaves a shoulder open, the next one leaves none, and the ground is free. Nothing else is new. Launches, which do not end at the cover, and voluntary positions are left out. The part has a script variable of its own, `bcombat_hop_stop_screened_any`.

## Criteria, written before the panel

First look, 12 missions: 13 runs that stop, 15 that take the stride. A shoulder open at the hold 100 and 0%. The arms work and nothing else can be read from it.

**Panel:** 96 fresh missions, a third each of the halted squad at 80 and 40 m and the walking squad at 80 m, dev feature on in every squad, the part in every second one. **Only the runs in which the mod says "one more stride" are compared.** It is asked in both arms and the control writes the answer down and stops. One hop in ten is concerned, so all runs together could not show it. About 200 runs are expected. The size is fixed. Intervals 95%, whole squads drawn.

- **It does its job if** the share with a shoulder open at the hold falls by at least half.
- **It stays behind the switch if** it does its job, hits in 20 s after the decision are not higher with an interval above zero, and dead after 20 s are at most 10 points higher.
- **It is a gain in fights only if** hits in 20 s are lower with an interval below zero and dead after 20 s are not higher.
- **It goes out if** one of the conditions for staying fails, or if he fires fewer rounds in 20 s with an interval below zero and hits are not lower: then he has bought cover with his fire.
- Hits a second in the first 10 s and the stance at the hold and a second later are reported beside them.

## Results

96 missions, all healthy, addon `3a737db5`. 170 of 2,829 hops were told "one more stride", 1.8 a mission. That is one in 17, against one in 12 in the sizing and the one in ten I had expected.

| | Stops as before, 84 | One more stride, 86 | Difference |
| --- | ---: | ---: | ---: |
| **A shoulder open at the hold** | 94% | 1% | −93 points [−98, −86] |
| The middle open | 38% | 0% | −38 [−50, −27] |
| An enemy who knows him sees 0.6 m | 50% | 0% | −50 [−61, −39] |
| **Hits in 20 s** | 1.42 | 0.91 | **−0.50 [−1.04, −0.02]** |
| Hits a second in the first 10 s | 0.12 | 0.08 | −0.04 [−0.08, 0.00] |
| **Dead after 20 s** | 47% | 21% | **−26 [−41, −11]** |
| Shots in 20 s | 8.0 | 11.6 | +3.6 [+0.6, +6.7] |
| Stands at the hold / a second later | 37 / 7% | 42 / 4% | |
| Metres past the spot | −0.33 | +0.32 | |

| By scene | Runs | Hits in 20 s | Dead after 20 s |
| --- | ---: | ---: | ---: |
| Halted, 40 m | 23 / 23 | 1.83 / 0.95 | 65 / 48% |
| Halted, 80 m | 22 / 24 | 1.24 / 0.52 | 47 / 9% |
| Walking, 80 m | 39 / 39 | 1.26 / 1.13 | 36 / 13% |

- **It does its job:** met, 94 to 1%.
- **It stays:** met. Hits and deaths are lower, and he fires more.
- **It is a gain in fights:** met, narrowly for the hits, whose interval ends at −0.02.
- **How to read the size.** 84 and 86 men are few, and 26 points is more than one stride can be expected to be worth. The direction is the same in all three scenes. Spread over all hops of the ambush the gain is about 0.03 hits a hop.
- He never ended more than 0.64 m past the spot.

## What the stop cannot repair

**The spot itself.** In half of the open hops one shoulder is open at the spot the decision chose, the middle hardly ever (0 of 3,429 hops in the ambush, 10 of 1,073 in 24 against 24). At 40 m it is 45% of the straight hops, along the barriers. The choice asks for a line to the middle and accepts a spot a few decimetres inside the end. Two things could be done, both in the choice of cover: ask for both shoulders, or move the spot 0.2 to 0.3 m farther in where the cover is long enough. *Not changed, by instruction.* Such a spot forgives nothing: in the sizing all 11 men who stopped more than 0.2 m short of one had the middle open too, against 10% of the 51 others.

**Another enemy.** 94 of the 167 hops in 24 against 24 that end in some enemy's view are screened from the threat they were chosen for.

### The walk lands worse

| Walks, by how far from the spot he holds | Held | Open at the hold, a shoulder | The middle | A second later, a shoulder | The middle | Spot itself screened |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Ambush, 0.5 to 1.05 m | 98 | 93% | 72% | 70% | **50%** | 91% |
| Ambush, 1.05 to 3 m | 47 | 68% | 0% | 28% | 2% | 98% |
| 24 against 24, 0.5 to 1.05 m | 43 | 91% | 79% | 77% | **67%** | 70% |
| 24 against 24, 1.05 to 3 m | 121 | 34% | 2% | 17% | 7% | 92% |

- **The cause is in the code** (*read, `_isArrived` in `task.sqf`*). Farther than 1 m he has arrived only when the cover hides him. Within 1 m he has arrived whether it hides him or not. So a walking man is stopped as he comes within a metre, in the open, and holds there.
- **Its size:** seven walks a fight in either kind of fight. In the ambush two a mission are still open in the middle a second later, in 24 against 24 one and a half. The hop's stop leaves 0.7 a mission so at the hold. **Who walks:** in the ambush half are wounded, and a third could not start a hop because of an obstacle or the turn. In 24 against 24 a quarter are wounded and a sixth were blocked on a hop.
- **What would mend it:** within a metre he has arrived when the cover hides him, or when he no longer comes nearer. He walks on for another half second. It is one condition in the same place. *A proposal.* It turned out not to be enough, because Arma itself ends the move there. What was built instead: [the last metre of a walk](arrival_of_walks.md).

### The run that ends as blocked at a corner

Another line found in a lane that a hop round the corner of the soldier's own wall ends as `blocked` after a metre in nearly every run, and that he then walks for five seconds. From 80 held fights of 24 against 24 with the switch off:

| | Hops | Blocked | Begun at his own cover | Blocked |
| --- | ---: | ---: | ---: | ---: |
| Straight | 1,109 | 3% | 228 | 3 |
| Straight, one corner | 210 | 6% | 20 | 0 |
| Route without a corner | 1,044 | 3% | 37 | 1 |
| Route with corners | 733 | **13%** | 49 | 7 |

- **In these fights it is a fault of corners, not of his own cover.** 108 corner hops are blocked, 1.4 a fight. Of the hops with a corner that begin at his own cover 7 of 69 are, one in eleven fights. The lane, behind the middle of a 4 m wall, is the bad case. A soldier who goes from cover to cover by choice would meet it often, and today's reactions seldom.
- **What it costs:** 7.8 s for the way in place of 5.6, 0.51 against 0.43 s a metre, 0.32 hits on the way against 0.17. Not the same runs, so an upper estimate.
- **What would mend it,** by reading `hop_check`: it looks along the way he *faces*, up to 1.85 m ahead and 0.25 m to each side. As he comes round a corner he still faces the wall for a moment. On a route the look is shortened to 0.9 m, but only while he faces more than 15° off his aim. A check along the way to the aim, and along his nose only as far as he travels before he has turned, would leave the wall out and still see a man who steps in. *Hypothesis.* A lane at the corner that logs which test fired comes first, about 20 missions.

## Tests and handoff

- `test_screened_stop` has a third case: six crouched runs of 7.9 to 8.55 m along a barrier. With the part off one ends in the open, with it on none, and with the dev feature off the part is refused.
- **Checks** on `3a737db5`, the last commit with code: `hemtt check` and build clean, self-test passed, `test_screened_stop`, `test_upright_start` and `test_moving_start` 10 of 10, all 109 tests with a headless client in one run, no script errors, `test_hc_locality` passed. With the dev feature off the threat is not handed over and the hop stops as on `master` (test).
- **Cost:** 36 ambush missions and 24 of 24 against 24 for the size, 96 ambush missions for the panel.
- **Elsewhere measured:** 120 direct runs of `test_cover_intents` on a server at 30 frames ended −0.35 to +0.72 m from the spot, one of them past the end of a 3 m wall and open ([suite reliability](../research/suite_reliability.md), on `claude/steady_tests`). The comparison here covers a stop that is short. One that comes a stride late and passes the end is not covered.
- **Also from that line:** about one walk along a wall in 40 never starts before the mod gives it up at 4 s. A test of a client shard runs at about 900 frames there and at 30 alone, so a failure is replayed with `--hc --fixed-shards --repeat N` and the shard's list.
- **Not measured:** the strides of a soldier near a player, 24 against 24 with the part on and off, several threats at once.
- **For the maintainer:** nothing to choose here beyond the switch. **For the coordinator:** the walk's landing and the corner, in this order.
