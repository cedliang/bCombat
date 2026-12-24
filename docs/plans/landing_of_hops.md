# Where a hop leaves the soldier

**Status:** built behind `bcombat_dev_body`, not played. Follows [the arrival at the cover](arrival_at_cover.md), which repaired the stop of the upright start and the takeover and found the ordinary hop's 20 open places of 80 in the ambush at 40 m.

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
