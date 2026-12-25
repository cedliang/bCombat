# The arrival at the cover

**Status:** [adopted](body_adoption.md) after the maintainer watched it: the mod does this by default and the dev switch is gone. Follows the [upright first hop](upright_start_build.md), whose soldiers were at the cover a second sooner and were then hit nearly twice as often in their first 10 s there.

## In short

- **The cause is the spot itself.** A fifth of the upright runners at 80 m stopped 0.41 m short and stood beside their cover, not behind it.
- **The change:** where that would happen, he takes one more stride. Open places went from 17 of 85 to 2 of 193.
- **The upright start is now worth its second:** 0.41 fewer hits in 20 s [0.11, 0.70] and 6 points fewer dead than the crouched start, in 96 fresh ambush missions. He is still hit a little more in the first second at the cover.
- **The takeover was already worth it:** 10 and 13 points fewer dead after 20 s in two panels.
- **Recommendation:** keep both parts in the dev feature and play them.

## The cause

Shipped bCombat with the dev feature on, standing squads ambushed at 80 m and 40 m, every second squad with the upright start. 36 missions in which each soldier was [watched four times a second](../research/probes/moving_start/fights/arrival_watch.sqf) from his request into the hold: stance, place, facing, and from the eye of every living enemy a line to his head, his chest and to the points 0.6 and 0.9 m above his feet.

**He stops short of the spot, outside the end of the cover.**

| Ambush at 80 m | Crouched | Upright |
| --- | ---: | ---: |
| Soldiers who hold | 64 | 85 |
| Place open to an enemy even at 0.6 m | 3 | **17** |
| Hits in 20 s after asking, those in an open place | 2.3 | 3.1 |
| The same, those in a screened place | 1.6 | 1.7 |

- **All but one of the 17 are the same run:** 8.5 m along the row of barriers, the enemy to the side. They end 0.41 m short, half of these runs. The spot lies a few decimetres inside the end of the barrier, so 0.41 m short is beside it. At 40 m 9 of 30 upright soldiers stand open, 2 of 16 crouched ones.
- **Why 0.41 m.** Arma moves these soldiers five times a second. Upright that is 0.76 m a stride, crouched 0.57 m, and a stop can fall only between two strides. bCombat brakes at the stride that brings him nearest, which is up to 0.5 m short or 0.26 m past, and 0.37 m short crouched. Which it is depends on the length of the run alone, and a fixed scene repeats it. The probe's scene has one such length that suits the crouched run and not the upright one. **On other ground the crouched hop will meet the same fault at other lengths,** a little less often because its stride is shorter.
- **The two kinds of run cancelled each other out.** The runner towards the enemy's side took fewer hits in 20 s with the upright start (3.0 crouched, 1.9 upright), the one along the barriers more (1.0 and 2.4). Together they gave the panel's even result.

**What it is not:**

- **The kneel.** 60% stand upright in the moment of the hold, none a second later, and the crouched arrival is just as open for that second: head in view in 98% and 97% of the first half second, 79% and 71% of the next. In a screened place the hits are over after 1.5 s in both arms.
- **The turn.** He faces 40° off the threat at the hold against 31° crouched, and fires his first shots about 0.7 s later after the hold, which is the same moment after the request.
- **What the enemy knows.** In both arms every enemy has him in sight at the hold and holds his place to within half a metre. The share who saw him in the last half second falls to 0.8 within two seconds in both.
- **Who owns him.** The hold begins, the stance is asked for and the pressure rises alike. The upright soldiers lie prone more because those in the open places do: 95% of them against 66% in a screened place, crouched 66%.

## The change

When an upright run would stop more than 0.15 m short of the spot, bCombat compares the two places he can still come to stand on: this stride's and the next one's. If the first is open to the threat the cover was chosen for and the second is screened from it, both shoulders at 0.6 m, and the ground to it is free, he takes one more stride. In all other cases he stops as before.

- One comparison a run, eight rays at most, in the frame of the last stride but one. A soldier whom Arma moves every frame has no stride to choose from and never gets there.
- **Only runs with the upright runner's stop:** the upright start and the takeover. Ordinary crouched hops are untouched, and with the dev feature off nothing changes.
- **Script variable** `bcombat_hop_stop_screened` takes it out for a benchmark.
- Only the perceived threat position is used, the one the cover was chosen against.

## Criteria, written before the panel

First look, 24 missions at 80 m on the seeds of the watching run: 1 open place in 90 upright holds in place of 17 in 85. The runner along the barriers took 1.05 hits in 20 s in place of 2.4, crouched 1.03.

**Panel:** the [ambush of the upright start](upright_start_build.md), upright start with this change against crouched, 96 fresh missions, half at 80 m and half at 40 m. The size is fixed. Intervals 95%, whole squads drawn.

- **The arrival is repaired if** hits a second in his first 10 s at the cover are at most 0.03 above crouched with an upper bound below the last panel's +0.07, dead at 20 s are not above crouched, and shots in 20 s are at most 0.8 below. The stance at the hold and a second after it is reported beside them.
- **The upright start is a gain in fights if** hits in 20 s after asking are lower with an interval below zero, and dead at 20 s are not above.
- **It goes out if** hits in 20 s are higher with an interval above zero.
- Hits at the cover count only those who got there, and more upright runners do. Hits and deaths in 20 s after asking count everybody and decide where the two disagree.

## Results

### The panel: the upright start now gains in fights

96 missions, 1,043 runs, addon `413e91be`. Upright start with the change against crouched. For comparison the last panel, without the change. Intervals 95%.

| | Crouched, 511 | Upright, 532 | Difference | Last panel's difference |
| --- | ---: | ---: | ---: | ---: |
| **Hits in 20 s after asking** | 3.31 | 2.90 | **−0.41 [−0.70, −0.11]** | +0.04 [−0.26, +0.34] |
| **Dead 20 s after asking** | 62% | 56% | **−6 points [−12, 0]** | +3 [−3, +9] |
| Hits a second in his first 10 s at the cover | 0.09 | 0.13 | +0.04 [+0.01, +0.07] | +0.07 [+0.04, +0.11] |
| Shots in 20 s after asking | 4.3 | 5.5 | +1.2 [+0.2, +2.2] | −1.6 [−2.5, −0.6] |
| Hits until he holds | 2.49 | 1.85 | −0.64 [−0.87, −0.41] | −0.32 [−0.56, −0.08] |
| Holds | 44% | 61% | +17 points [+11, +22] | +9 [+3, +15] |
| Stands upright at the hold / 1 s after it | 0 / 0% | 52% / 0% | | |

| Place open to an enemy at 0.6 m at the hold | Crouched | Upright | Upright without the change (watching run) |
| --- | ---: | ---: | ---: |
| 80 m | 4 of 144 | **2 of 193** | 17 of 85 |
| 40 m | 20 of 80 | **8 of 127** | 9 of 30 |

**By the rules written beforehand:**

- **The upright start is a gain in fights:** met. Fewer hits in 20 s with the interval below zero, and fewer dead. At 80 m −0.58 hits [−0.93, −0.22] and 9 points fewer dead, at 40 m −0.24 [−0.70, +0.19] and 3 points.
- **The arrival is repaired:** *missed by a hundredth.* Dead and shots are met. Hits a second at the cover are 0.04 above crouched, where 0.03 was allowed.
- What is left of it, looked at afterwards, is the **first second:** 0.5 hits a second in it against 0.2 at 80 m, and the same rate as crouched from then on. It is the second in which both go down behind the barrier, and he comes to it a second and a half earlier in the ambush, while more of the enemy's fire is still on him. Only a kneel within the last stride would shorten it. The crouched stop asked of an upright runner does that and was tried: it carries him 2.1 m and ends 1.6 m short to 0.8 m past.
- **The squads lose as many men as before:** 5.8 of six in both arms. This ambush kills them all, whoever reaches cover first.
- Two panels with fresh missions differ by chance as well. The open places alone account for about 0.3 of the 0.45 hits between them.

### The takeover

The takeover was thought to end the same way. **It does not:** read again with the same measures, its own panels of 72 ambush missions already show no excess at the cover, and 48 fresh ones with the change say the same. The walking squad's scene, 80 m, candidates whose leader is not running to cover.

| | Without the change, 72 missions: walk / takeover | Difference | With it, 48 missions: walk / takeover | Difference |
| --- | ---: | ---: | ---: | ---: |
| Hits in 20 s after asking | 3.29 / 2.86 | −0.43 [−0.92, +0.08] | 3.01 / 2.74 | −0.27 [−0.76, +0.23] |
| Dead 20 s after asking | 62 / 52% | −10 points [−20, 0] | 60 / 47% | **−13 [−23, −2]** |
| Hits a second in his first 10 s at the cover | 0.13 / 0.14 | +0.01 [−0.05, +0.07] | 0.15 / 0.15 | 0.00 [−0.07, +0.06] |
| Shots in 20 s after asking | 4.5 / 3.6 | −0.9 [−2.1, +0.5] | 3.7 / 4.3 | +0.5 [−0.9, +1.9] |
| Holds | 49 / 64% | +15 points [+6, +25] | 49 / 69% | +20 [+10, +31] |

Places open at the hold with the change: 6 of 106 taken over, 16 of 87 who walked. These measures were chosen for the upright start and applied to the takeover afterwards. One man of 132 was 0.37 m off the ground checked for the takeover, above the 0.27 m of earlier ambush panels. The extra stride checks its own ground, which that figure does not know of.

### The crouched hop has the same fault, but not visibly in large fights

At 40 m every fourth crouched soldier who holds stands beside his barrier, 18 of the 20 on the run along the barriers. In the held records of 24 against 24, 3,341 hops that arrived, the enemies who see him at the landing are 76 to 80% whether he ended 0.1 or 0.4 m from the spot. **So there is no case yet for giving ordinary hops the same choice.** It would take one line, behind the same switch, and a panel of its own. *Since built: [where a hop leaves the soldier](landing_of_hops.md).*

## Tests and handoff

- `test_screened_stop`: the comparison itself with its refusals, and six runs of 7.9 to 8.55 m along a barrier. With the part off two of the six end in the open, with it on none.
- **Checks,** on the addon of the panel: build and self-test pass, the full suite with a Headless Client passes at the first attempt, without a script error. `test_screened_stop`, `test_upright_start` and `test_moving_start` ten times each: one failure in 30, a run that ended 1.35 m past the spot where the new test allowed 1.35. The limit was too tight for a late stop after the extra stride and is now 1.5 m, and the new test passed ten of ten again.
- **Cost:** 205 ambush missions, about six process hours, besides the tests.
- **Script variable** `bcombat_hop_stop_screened`. With `bcombat_dev_body` off nothing changes: only the two parts of that switch hand over the threat the comparison needs.
- **How far past the spot:** up to 0.61 m by choice, where the ground is checked. One stop in seventy takes hold a stride late, as with every upright stop, and then he ends up to 1.4 m past it. This was seen once in 60 runs of the test. What stands there is checked only as at the start of the run: men, steps and water to 1.3 m, solid things to 0.4 m past the spot or to the end of the extra stride.
- **Not measured:** the strides of a soldier near a player. The probe's servers move their soldiers five times a second. Where Arma moves a man every frame, his stop falls within a few centimetres and the choice never arises, so the gain of the repair would be smaller there, and so would the fault. *Verify in play.*
- **Not measured either:** high walls, uneven ground, several threats from different sides. The comparison knows one threat, the one the cover was chosen for.
- **The three parts that wait** (cover ahead of an upright runner, corners, the takeover's ground past the spot) stand with their reach and cost in the [record of the upright start](upright_start_build.md#handoff).
