# Runs to cover that are called off, and the wait before a walk

[Research queue](README.md) · Last updated 25 December 2026 · Read at `d1ec69d5` from logs already held, no new runs · [Readers](probes/called_off/README.md)

## Answer

**Hardly a run is called off because somebody else wants the soldier elsewhere.** The two large causes are the squad leader's death and bCombat's own limit of 10 s. There is no mission's order to weigh against "finish the leg first": in 80 large fights the squad's waypoint changed beside one of 202 replaced runs.

| | Walking squad ambushed | Standing squad ambushed | 24 against 24 |
| --- | ---: | ---: | ---: |
| Runs with an order | 3,658 | 5,760 | 5,961 |
| Order replaced | **23%** | 4% | 3% |
| of them with a dead leader | 88% | 97% | 30% |
| Out of time | 1% | 2% | **8%** |
| Move order dropped by Arma | 1% | 1% | 1% |

- **Under a dead leader the order is lost,** as [measured before](leaderless_squad.md). Half of these men stood at their cover already and lose only the stop that should hold them. Most of the others never came nearer.
- **The limit stops men who limp.** Three quarters of the runs that ran out of time are wounded soldiers. They walk at 1 m/s and are stopped 9 m short, mostly still on their way.
- **The wait before a walk is the body starting.** The order is out 0.03 s after the request. From a crouch the first half metre then takes 2.1 s on foot and 0.9 s with a hop.

**Recommendation:** build nothing new. Both causes have an answer on a branch, and [both premises hold](#what-the-two-branches-would-reach-now). The wait is what the hop, the takeover and the upright start already shorten.

## What was read

| Source | Fights | Mod |
| --- | --- | --- |
| 24 against 24, village and broken ground, control arms of `ab1-093312a11c25` and `ab1-1a880caa063f` | 80 | `master`, body switch off |
| 24 against 24, broken ground, the [panel on the whole switch](../plans/moving_start_build.md#the-deciding-panel-on-the-switch) and the two before it | 60 with the switch, 40 without | Switch on: wounded hop and moving start |
| Walking squads ambushed at 80 m, control squads of the takeover's panels | 120 | Switch on, takeover refused |
| Standing squads ambushed at 80 and 40 m, control squads of the upright start's panels | 192 | Switch on, upright start refused |

Everything here is counted, not compared by experiment. A soldier whose run is called off is not the same soldier in the same fire as one who arrives. "Dead in 10 s" says who is in trouble, not what the call-off cost him. The roadmap's 23% comes from the [close-contact fights](body_floor.md), which were not read again. The walking ambush gives the same figure.

## Who replaces the order

**In the walking ambush: nobody.** The first leader is dead at the end of 88% of the 824 replaced runs, and fell within the last 3 s in 65%. Of the runs that hold, it is 48% and 14%.

| | Runs | After, s | Left, m | Hits in the next 10 s | Dead in 10 s |
| --- | ---: | ---: | ---: | ---: | ---: |
| Holds | 1,826 | 3.2 | 0.2 | 0.89 | 22% |
| Replaced at the cover, within 1.5 m | 407 | 3.7 | 0.3 | 1.40 | 31% |
| Replaced farther off | 417 | 0.3 | 5.1 | 2.76 | 53% |

- **At the cover** he arrives and the stop is lost. He goes on after his formation.
- **Farther off** the walk is lost as soon as it is given. 7% of all replaced soldiers ask again within 10 s.
- **It is the walk that suffers.** Ordered after the first leader's death, 52% of 560 walks are replaced and 15% of 627 hops. With the leader alive it is 20 and 12%.
- **The takeover changes little here:** 20% replaced against 23% in the control squads of the same missions. It is refused in a squad whose leader is dead, and its stop at the cover is lost like any other.

**In 24 against 24 there are two kinds.**

| | Runs | A fight | Open 3 s later | Open 10 s later | Dead in 10 s |
| --- | ---: | ---: | ---: | ---: | ---: |
| Arrived, leader alive | 4,197 | 52 | 10% | 15% | 3% |
| Arrived, leader dead | 94 | 1.2 | 21% | **39%** | 11% |
| Replaced, leader dead | 60 | 0.8 | 53% | 50% | **33%** |
| Replaced, leader alive | 142 | 1.8 | 41% | 37% | 8% |

"Open" is that the likeliest enemy sees at least two of three points of his torso. With a living leader it is Arma that sends him on: his new goal is mostly more than 20 m away and belongs to the formation or to the plan of his own leader. *Inferred* from his destination, which the observer writes once a second. A third of these men were within 2.8 m of the cover.

## Out of time

`bcombat_fnc_task_move_to_cover` allows 10 s whatever the distance, 20 s and more for a spot in a building.

| Switch off, 80 fights | Runs | At first, m | Left, m | Pace at the end, m/s | Seconds more he needs | Still walking | There within 25 s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Wounded legs | 175 | 16.1 | 10.0 | 1.0 | 10.5 | 161 | 113 |
| Wounded, legs sound when he asked | 164 | 22.2 | 6.9 | 1.1 | 8.1 | 112 | 88 |
| The others | 120 | 19.7 | 4.8 | 1.1 | 4.9 | 72 | 38 |

- **The choice of cover does not ask about his legs.** Soldiers with wounded legs are sent 9.5 m in the median and farther than 12 m in 44% of runs, the others 11 m and 48%. 41% of the runs on wounded legs run out of time, 3% of the healthy.
- 18% are dead within ten seconds, against 10% of the wounded who arrive. 48% ask again within that time.
- **With the body switch on** 2.8 wounded men a fight still run out of time, 170 in 60 fights, and 128 of them would be there within the 25 s. The hop for the wounded with sound legs brings their share down from 14 to 6% of runs on broken ground. It cannot help the 130 whose legs are hit.

## The wait before a walk

Medians from the request, 24 against 24, switch off. "Nearer" is measured toward the cover.

| Soldier at the request | Hop: 0.5 m nearer | 2 m nearer | Walk: 0.5 m nearer | 2 m nearer |
| --- | ---: | ---: | ---: | ---: |
| Crouched, still | 0.9 s | 1.4 s | 2.1 s | 2.6 s |
| Stands, still | 0.8 s | 1.2 s | 2.1 s | 2.5 s |
| Prone, still | 1.9 s | 2.3 s | 2.4 s | 2.8 s |
| Crouched, moving | 1.0 s | 1.5 s | 2.2 s | 2.5 s |
| Wounded, crouched, still | - | - | 2.4 s | 4.0 s |

The walks are those far off or in cover already, and the wounded. In the ambush, where he is followed frame by frame, a walk of a man who stood still spends its first 2.3 s like this: 0.7 s changing posture, 0.6 s turning on the spot, 0.3 s standing, 0.15 s moving elsewhere, 0.55 s closing. A hop takes 1.7 s and saves mainly the turn. **No part of the wait lies between bCombat's decision and its order.** So the only way to shorten it is to drive the start, which is what the hop does. This holds for every trigger: after a hit, at a halt and for a voluntary position the order is out after 0.03 s as well, so these logs show no extra wait on walks not launched by fire. There are only 27 of those besides the 255 after a hit.

Who still walks in 24 against 24: cover too far for a hop or he is in cover already (1,288 of 5,961 runs), wounded (847), no room to blend (334), then an obstacle, a man in the way and a leader who is himself on his way to cover with about a hundred each.

## What the two branches would reach now

**`origin/claude/leaderless_cover` (`e63e5e08`): the premise holds, and most strongly where the new body works.** It starts only hops while nobody leads and holds the man at the cover by a speed cap until somebody does.

- **Reach.** In the walking ambush up to 727 of the 824 replaced runs, a fifth of all runs. 367 of them end at the cover, where the hold alone is missing. In 24 against 24 about three runs a fight are ordered while nobody leads, 3% of all, with the body switch on or off.
- **Its effect is known.** In its own trial 97% of the men were still held after 5 s, where the hold of the base is mostly none. **It did not save lives:** −0.08 dead a squad [−0.20, +0.04] over 160 ambush missions, with a doubt under RED. The 33% dead above are therefore no promise.
- **What has changed since it was written.** The takeover is refused under a dead leader because nothing would hold the man afterwards. With this hold that reason goes, and the takeover can do what the branch's braking does: 0.7 s sooner at the cover in lanes, and 13 points fewer dead after 20 s in the ambush, though under living leaders. Braking looked like the more useful of its two extras.
- **Cost.** It merges with `claude/body_arrival` without a conflict in the mod's code. Conflicts are in the command inventory, the research queue, one test and the shard plan. By reading, two places need a decision: `_runHop`, where braking and takeover meet, and the extra stride at the cover, which must end in this hold too.

**`origin/claude/wounded_cover_time` (`85541fb8`): the premise holds, a little smaller than it was.** It lets a wounded soldier walk on for 25 s at most while he gets nearer.

- **Reach.** 4.2 men a fight without the body switch and 2.8 with it. Three in five without it and three in four with it would arrive within the 25 s. This is arithmetic from their last pace.
- **What it is worth.** Its trials gave 5 points fewer dead after 60 s [−10.7, +0.9] in the run that was to decide, and about 7 in all wounded panels added up afterwards. On 2.8 men that is 0.15 to 0.2 lives in a fight of 48. No benchmark of whole fights can see it. A panel of soldiers who start with wounded legs can, with about 1,400 of them or 130 missions an arm, which is the [run of three times the size](../workpad/workplan.md) already named.
- **Cost.** 22 lines in one place, no conflict in the mod's code. The healthy men who run out of time, 1.5 a fight, are fewer and a third of them no longer move. They need no rule.

**Since built:** both are part of the dev feature Body, on master since 26 December 2026 ([the hold](../plans/leaderless_cover.md#in-the-dev-feature-body), [the longer walk](../plans/wounded_cover_time.md)). Braking stayed, as the second choice: the takeover does not admit a man who runs towards his cover.

**Recommended:**

1. Put both behind `bcombat_dev_body`, the leaderless hold first. Both make the body finish what was decided, and both are judged best by watching: does he stay in the cover he reached, does the limping man arrive.
2. Let the leaderless hold lift the takeover's refusal under a dead leader, and leave the branch's braking out if the takeover covers it. The ambush panel of the takeover shows whether it does: the share of runs replaced should fall from 20% to a few in a hundred.
3. Keep the larger wounded panel as the coordinator has planned it. Switching the rule on for a playtest need not wait for it.

**Not recommended:** finishing a leg against Arma's own orders. With a living leader it is 1.8 men a fight, 8% of them dead in ten seconds, and it would mean holding a man against his formation. The better question there is why he is sent on. A shorter list of cover for a man with wounded legs is worth a look, but it belongs to the choice of cover and not to the body.

## Limits

- One world, flat ground, AI against AI. No Headless Client.
- The observer looks once a second. A leader's death between two looks is placed within a second.
- The fights of the switch on and off are not pairs of one scene, except in the panel itself.
- The logs name the end of a run by bCombat's reason. "Replaced" is that the soldier's order was no longer bCombat's when it looked, whoever changed it.
