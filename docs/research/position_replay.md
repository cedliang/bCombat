# Replay: does the price of a run in seconds agree with fights already fought

[Research queue](README.md) · 24 December 2026 · Branch `claude/position_replay` from `37d2202` · Logs of builds `883316b` and `5afaf68` · Readers in [`probes/position_replay`](probes/position_replay/README.md) · Complete, no new runs

## Answer

**The sum fails its own stop rule, on the second half.** No price of fire and no interval give the choice that did better in every scene.

- **The first half cannot be told by the marks set beforehand, and leans toward the design.** Runs priced slow do end worse, by 0.06 ±0.03 hits for each second. The sum predicts 0.27, or 0.16 once real runs are allowed to be cut short. Deaths do not differ.
- **The second half fails at 200 m.** Against ambushers who cannot be killed, staying saves 0.21 ±0.06 deaths a soldier at 80 m and costs 0.15 ±0.03 at 200 m. Nothing in the sum changes between the two but a run that is priced a few tenths of a second longer. So it gives both the same advice.
- **At 80 m the logs cannot fix a price.** Staying did as well or better in every scene there, so every price above a floor agrees. The floor is 0.25 to 0.70 at even odds, depending on the interval and on one doubtful scene.
- **The times are right.** For a soldier who stands still, the table predicts his arrival to 0.3 s.
- **The weights are not.** A run costs 1.7 times a second on one knee, not 2.3. A place behind a low barrier costs 0.56, not 0.23, because he is seen for much of his time there.
- **His fire protects him without a kill, and that is what the sum lacks.** At 80 m it suppresses the ambushers, and they hit less with each round. At 200 m it hardly suppresses them.

**Stage 1 should not be built as designed.** It keeps a range limit, which hides the failure at 200 m. But inside the limit the best sum never sends anyone to run, so it decides nothing. [What to change](#7-the-verdict), and [what to log](#what-the-next-panel-must-log).

## Question and scope

The [design for one comparison of positions under fire](../plans/position_comparison.md) prices a soldier's choices in seconds of exposure:

> value = price of fire × aimed seconds − exposed seconds − switching cost

It asks for a replay of old fights before anything is built, and gives a rule to stop by: runs predicted slow must end worse than runs predicted quick, and one price must make the ambushers who cannot be killed agree with those who can. This page is that replay. It uses the logs of the [close-contact study](close_contact.md) and of the prototype built on it. No mod code was changed and no fight was run.

**The squad is six soldiers in every panel.** The ambushers are three, or six in the scene named after them.

All counts below are mine unless a record is named. Commands are in the [readers' page](probes/position_replay/README.md).

## Results

1,060 missions entered the comparison of arms, and 18 were left out for their frame rate, all in `U1`. That leaves 52 missions there, as in the study. No panel named in the records is missing.

**Do the two frame rates agree?** Yes for the main figures: the slope of point 3 (0.05 ±0.03 at 30, 0.08 ±0.04 at 60), the weight of a run (1.62 and 1.81, intervals overlap) and the gain of staying at 80 m (−0.30 ±0.03 and −0.23 ±0.03 deaths), at U80 (−0.22 and −0.20, both ±0.08) and at U200 (0.15 and 0.16, both ±0.05). They are pooled. **They do not agree for the ambushers who advance:** −0.23 ±0.06 at 30, +0.01 ±0.05 at 60. That scene counts for little here.

### 1. What can be joined

Shipped squads at K80, 544 missions. Each line keeps what the lines above it kept.

| Step | Requests left |
| --- | ---: |
| All requests | 7,637 |
| In the first 20 s after contact | 6,879 |
| Ten seconds of log after it | 6,879 |
| Stance, speed and heading at the request | 6,851 |
| Place, distance and bearing | 6,706 |
| First order | 6,666 |
| *Only one barrier fits the logged distance* | *5,819* |

**6,666 of 6,879 survive, 97%.** Point 3 uses these. The other groups in the same way: U80 583 of 717 requests, U200 469 of 607, K200 and K300 together 3,886 of 6,160, the three other scenes at 80 m 1,063 of 1,349. In `U1` and `V1` the log ends after 20 s, so only requests of the first ten seconds have ten seconds after them.

| What | Where it comes from |
| --- | --- |
| Stance, speed, heading, views of him | **Logged**, every 0.3 s. The last sample before the request, at most 0.35 s old |
| Distance | **Logged** in whole metres. Refined with his position |
| First order and why a hop was refused | **Logged** in the note of the first order |
| End: arrived, called off, dead | **Logged** in notes and the time of death |
| Hits, rounds, close passes, deaths | **Logged** to 0.01 s |
| Place of the cover | *Derived.* The barrier whose distance fits the logged one. Of the men who arrived, 95% came to rest within 2 m of it, and 99% where only one barrier fits. The median miss is 0.34 m |
| Bearing | *Derived* from that place and his heading |
| First metre gained | *Derived* from samples 0.3 s apart |
| Ambushers alive, seconds with a view | *Derived* from deaths and samples |
| **Not there** | The direction he was moving in. What the hop's dry run would have said to a man who stayed. Leg damage. The odds he perceived. Who fired the round that hit him |

**Who asks.** 3,917 of the 6,666 were moving, 3,062 of these upright. 2,619 moving men were refused a hop for no room to blend. The cover lay beside him in 4,174 cases, behind him in 1,844 and ahead in 648. Half of the places were 3 to 5 m away.

**Against the study,** on its panels `P1`, `P2` and `P4`: the same 4,481 requests. I count 1,138 called off where it has 1,038, because I include walks that timed out and orders that failed before the launch. Dead within ten seconds of the end: 43% of these against its 45%, and 23% of those who arrived, as there. Moving or still at the request: 2,479 and 1,718, the body study 2,483 and 1,711.

### 2. Predicted against actual time

Runs that arrived. *Near* is the moment he is within a metre of the place, *hold* the note that he holds it. Medians in seconds.

| Start and first order | Requests | Arrived | Price | Near | Hold | Hold less price | Error either way | Rank correlation |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Still, hop | 1,756 | 1,079 | 2.21 | 1.99 | 2.55 | +0.26 | 0.28 | 0.90 ±0.01 |
| Still, `doMove` | 993 | 360 | 3.29 | 3.03 | 3.88 | +0.40 | 0.46 | 0.78 ±0.03 |
| **Still, all** | 2,749 | 1,439 | 2.37 | 2.17 | 2.84 | +0.27 | **0.31** | **0.89 ±0.01** |
| Moving, hop, low guess | 694 | 354 | 2.31 | 2.16 | 2.91 | +0.37 | 0.40 | 0.89 ±0.02 |
| Moving, hop, high guess | | | 3.08 | | | −0.14 | 0.42 | 0.85 ±0.02 |
| Moving, `doMove`, low guess | 3,223 | 1,441 | 2.12 | 2.98 | 3.46 | +1.02 | 1.02 | 0.81 ±0.01 |
| Moving, `doMove`, high guess | | | 2.75 | | | +0.49 | 0.52 | 0.86 ±0.01 |

- **The table predicts,** by the marks set beforehand: 0.31 s and 0.89.
- **A man already moving is no quicker than the table's man at rest.** The low guess is a hop from rest, the high one a `doMove` from rest. For the `doMove` that most moving men get, even the high guess is half a second short.
- *Only men who arrived have a time. Of the still starts 52% did, of the moving ones 46%.*

### 3. Do slow runs end worse?

| Change for each predicted second more, K80 shipped | Requests | Hits in 10 s | Deaths in 10 s |
| --- | ---: | ---: | ---: |
| **Still starts, the test** | 2,749 | **+0.064 ±0.025** | +0.009 ±0.010 |
| Even missions, odd missions | | +0.058 ±0.038, +0.067 ±0.037 | +0.017 ±0.014, +0.001 ±0.013 |
| Moving starts, low guess | 3,917 | +0.066 ±0.025 | +0.027 ±0.010 |
| Moving starts, high guess | 3,917 | +0.053 ±0.023 | +0.020 ±0.008 |
| *What the sum predicts* | | *+0.27* | |
| *The same for the seconds these men really spent* | | *+0.16* | |

**Verdict: cannot be told.** The estimate lies beyond two standard errors from zero, but under the mark of 0.09. Two standard errors above it is 0.11, which is over the mark, so it does not fail either.

- **The full size is ruled out.** 0.27 lies eight standard errors away, and 0.16 nearly four.
- **Part of the gap is that a slow run is cut short.** A second more of price gives 0.73 s more on the run, since the others die or are called off.
- **The result hangs on one control.** Without his place in the squad the sign turns: −0.07 ±0.02 for still starts, −0.24 ±0.02 for moving ones. The leader draws the fire and runs a short way. Views of him and earlier hits change little.
- **Only hops carry it.** Hops alone +0.12 ±0.04, `doMove` alone −0.04 ±0.05. *Looked at afterwards, not a planned test.*

**Actual time.** Of men alive and not hit 1.5 s after the request, those who had not yet gained a metre took 0.10 ±0.04 more hits up to the tenth second than those who had, and died as often (0.00 ±0.02).

**The same question between arms.** *Added after the criteria.* Here men who run are compared with men who stay, from the first close round each answers, and by the price of the run from there. Up to that moment chance decided who was in which squad.

| What running costs more for each predicted second more | Soldiers | Hits | Deaths |
| --- | ---: | ---: | ---: |
| K80 | 5,822 | +0.18 ±0.06 | +0.06 ±0.02 |
| U80 | 924 | +0.03 ±0.12 | −0.08 ±0.06 |
| All at 80 m but the six | 7,822 | +0.16 ±0.05 | +0.03 ±0.02 |
| Of these, still | 2,469 | +0.05 ±0.10 | −0.01 ±0.04 |
| Of these, moving | 5,144 | +0.18 ±0.06 | +0.05 ±0.02 |
| K200 and K300 | 3,337 | +0.08 ±0.03 | +0.01 ±0.01 |

So a longer run does cost more, by about half of what the sum says. This is the better evidence, and it supports the first half. **But no third of the soldiers at 80 m gained by running,** not even those with the shortest runs, under 1.9 s: they lost 0.15 ±0.03 more dead at K80 and 0.29 ±0.07 at U80. The sum says that with a worthless shot these should run.

**Held equal:** mission, time since contact in eight steps, ambushers alive, how many have a view of him, field, place in the squad, earlier hits, and the wave, since there is one a mission. Frame rate goes with the mission. **Not held equal:** which ambusher aims at him, leg damage, and why the hop was refused. **That a man who is hit runs slower** is dealt with in the comparison of actual times only.

### 4. The state weights

First 20 s, K80, shipped. Hits against one knee in the open with the enemy in view. In brackets two standard errors either way.

| Held equal | On a run | Prone, sees him | At the place, sees him | At the place, blind | **At the place, all of it** |
| --- | ---: | ---: | ---: | ---: | ---: |
| *The design* | *2.3* | *1.8* | *1.0* | *0.23* | *0.23* |
| Nothing | 2.9 [2.6, 3.2] | 1.7 [1.5, 1.9] | 1.4 [1.2, 1.6] | 0.06 | 0.55 [0.49, 0.62] |
| Time, ambushers alive | 2.6 [2.3, 2.8] | 1.5 [1.4, 1.8] | 1.5 [1.3, 1.7] | 0.10 | 0.86 [0.76, 0.97] |
| **Also place in the squad, earlier hits** | **1.72 [1.57, 1.88]** | **1.12 [0.99, 1.27]** | **1.05 [0.93, 1.19]** | **0.08 [0.05, 0.11]** | **0.56 [0.50, 0.64]** |
| *The same, all arms and not only shipped* | 1.47 [1.41, 1.52] | 1.16 [1.10, 1.21] | 1.14 [1.08, 1.21] | 0.09 [0.07, 0.11] | 0.69 [0.65, 0.73] |
| Also how many view him | 1.73 [1.58, 1.91] | 1.19 [1.03, 1.36] | 1.10 [0.98, 1.25] | no longer a fair question | |

- **2.3 survives in part.** 1.7 is left. Over all arms it is 1.5. The kill did not explain the difference: with the ambushers alive held equal the ratio is still 2.6. **The leader did.** He runs, he is in front and he is shot at.
- **Lying down costs nearly nothing more** than kneeling, once this is held equal. 1.8 does not survive.
- **The place is where the design errs most.** Blind behind a barrier a man is safer than it says. But a low barrier does not keep him blind. In the seven seconds after he arrives he holds it unseen for 3.0 s and in view for 2.1 s, at 0.17 hits a second. For another second he has gone on.
- **Walls that hide a standing man** do what the design expects: 0.20 for the whole time there [0.04, 1.1].

| Weight of a run elsewhere, all but the views held equal | |
| --- | ---: |
| U80 | 1.4 [1.1, 1.7] |
| Tall walls | 2.1 [1.3, 3.4] |
| Six ambushers | 1.3 [0.9, 1.9] |
| K200 | 3.5 [2.3, 5.2] |
| U200 | 3.0 [1.6, 5.4] |

**One set of weights does not cover both ranges.** At 200 m a run costs twice as much against kneeling as at 80 m, while the rates themselves are a fifth to a quarter as high (kneeling 0.02 hits a second against 0.09).

**Against the study's table.** With its definitions I get in the first ten seconds 0.29 hits a second on a run (it has 0.30), 0.11 kneeling (0.13), 0.20 prone (0.24) and 0.01 to 0.03 blind (0.03), over more missions.

### 5. The known weakness: why staying pays at 80 m even with a worthless shot

Squads with neither run nor stance orders, less shipped, for each soldier. First 20 s unless said.

| | U80 | Shipped has | U200 | Shipped has |
| --- | ---: | ---: | ---: | ---: |
| Deaths | **−0.21 ±0.06** | 0.65 | **+0.16 ±0.03** | 0.13 |
| Hits | −0.43 ±0.09 | 1.87 | +0.34 ±0.08 | 0.65 |
| Seconds on runs | −3.1 ±0.1 | 3.1 | −4.1 ±0.1 | 4.1 |
| of these on runs after the first | −0.45 ±0.06 | 0.45 | −0.30 ±0.05 | 0.30 |
| Hits on runs after the first | −0.07 ±0.01 | 0.07 | −0.05 ±0.01 | 0.05 |
| Hits on runs called off | −0.10 ±0.02 | 0.10 | −0.05 ±0.01 | 0.05 |
| Hits in the 5 s after a run called off | −0.36 ±0.03 | 0.36 | −0.05 ±0.01 | 0.05 |
| Rounds he fires | +12.4 ±1.5 | 7.2 | +5.6 ±0.6 | 6.4 |
| Ambushers' suppression, 0 to 1 | **+0.40 ±0.04** | 0.17 | +0.10 ±0.01 | 0.05 |
| Rounds of an ambusher a second | +0.19 ±0.04 | 1.66 | +0.10 ±0.01 | 0.94 |
| Hits on the squad in a hundred of their rounds | **−3.5 ±0.8** | 11.7 | +2.8 ±0.8 | 6.8 |

**The difference taken apart,** ten seconds from the first close round he answers:

| | Hits | From other seconds | From other rates in the same state |
| --- | ---: | ---: | ---: |
| U80 | −0.41 ±0.08 | +0.04 ±0.10 | **−0.46 ±0.15** |
| U200 | +0.22 ±0.06 | **+0.29 ±0.11** | −0.06 ±0.11 |

At U80 staying does not save hits by where he spends his time. The same second in the open costs him less: 0.19 hits on one knee against 0.31 in the squads that run, and 0.06 lying against 0.26.

| Explanation | Verdict |
| --- | --- |
| **His fire lowers theirs** | **Supported** by the marks. Lower rates in the same state make up the whole difference at U80, with more suppression. They do not fire less, they hit less. At U200 this part is zero within its error, and a hundred of their rounds hit more, not less, for the men who stay are easier to hit there |
| Runs called off or repeated | **Not supported as the main cause.** The hits on such runs come to at most 0.17 of the 0.43. A man called off takes one more hit in the five seconds after, but that is about the rate of anybody in the open in these squads. A second run within ten seconds of the first request hardly ever happens |
| The weights are wrong | **They are, but it does not explain this.** With my weights and ten seconds a 2.5 s run still beats a worthless shot, as does any up to 3.8 s. And for the seconds the men really spent, either set of weights favours staying at both ranges, which is wrong at 200 m |
| Something else | **Yes:** a run buys little shelter. At U80 a shipped soldier had 0.9 hidden seconds in the ten after his first close round, 2.7 on runs and 3.0 in view off them. The rest is mostly time after his death. The sum gives him 7.5 hidden seconds |

**The link to suppression, looked at directly.** Men seen in the open, all arms, by the mean suppression of the living ambushers at that moment. Time, ambushers alive, comrades alive, place in the squad, stance and earlier hits are held equal.

| Hits against those at suppression under 0.05 | 0.05 to 0.2 | 0.2 to 0.5 | Over 0.5 |
| --- | ---: | ---: | ---: |
| U80 | 0.88 [0.77, 1.00] | 0.52 [0.44, 0.61] | **0.17 [0.11, 0.26]** |
| K80 | 0.84 [0.80, 0.89] | 0.56 [0.52, 0.60] | 0.24 [0.21, 0.27] |
| U200 | 0.94 [0.79, 1.12] | 0.65 [0.50, 0.85] | 0.27 [0.10, 0.79] |
| K200 | 0.86 [0.78, 0.94] | 0.47 [0.42, 0.54] | 0.26 [0.18, 0.36] |

The effect is about the same at both ranges. What differs is how much suppression he gets: 0.57 at 80 m and 0.15 at 200 m. *Not an experiment. A squad that is hit less also fires more, and that would look alike. In `U1` the ambushers are also struck without dying, which may spoil their aim in a way that a real enemy, dead by then, would not show.*

### 6. The price and the interval

**Which arm did better** (neither run nor stance orders against shipped, to the end of the log):

| Scene | Deaths a soldier | Kills | Better: even, odd |
| --- | ---: | ---: | --- |
| K80 | −0.27 ±0.02 | +0.89 ±0.07 | Stay, stay |
| Tall | −0.29 ±0.06 | +2.16 ±0.19 | Stay, stay |
| Advance | −0.11 ±0.05 | +0.19 ±0.08 | Stay, either |
| Six ambushers | −0.02 ±0.02 | +0.45 ±0.21 | Either, stay |
| U80 | −0.21 ±0.06 | | Stay, stay |
| K200 | −0.03 ±0.02 | +0.68 ±0.10 | Stay, stay |
| K300 | +0.05 ±0.02 | +0.99 ±0.15 | Stay, stay |
| **U200** | **+0.15 ±0.03** | | **Run, run** |

**No pair of price and interval agrees with all eight,** in the even missions, in the odd ones or in all, under either reading of the ambushers who cannot be killed, and with either set of weights. The best pairs miss one scene, U200 as a rule.

- **If he cannot tell who can be killed,** K200 asks him to stay and U200 to run at the same odds. *No rule that is blind to whether his fire works can pass this.* So this reading alone would be a hard test.
- **If the shot is worthless and the price is 0,** the sum must still separate U80 from U200, and it has nothing to do that with. This is the design's own case.

**At 80 m alone** a price exists, and only as a floor:

| Interval | Floor, even missions | Floor, odd missions |
| --- | ---: | ---: |
| 5 s | 0 | 0 |
| 10 s | 0.25 | 0.50 |
| 20 s | 0.35 | 0.65 |
| 30 s | 0.35 | 0.70 |

- **There is no ceiling** up to 3, the end of the grid, because no scene at 80 m rewards running.
- **The higher floors come from the six ambushers alone,** where every squad died and only a kill in half the fights favours staying.
- **With a worthless shot priced at 0,** only the interval of 5 s keeps the men of U80 in place.

**A price fitted to the outcomes** has no useful size. Deaths were fitted to exposed and aimed seconds, over the scenes, on the even missions. In brackets the range of 95% of redrawn missions.

| Interval | Price at even odds | Miss on the odd missions | Miss of "no difference" |
| --- | ---: | ---: | ---: |
| 5 s | −1.6 [−2.4, −1.4], no meaning: exposure would save lives | 0.09 | 0.18 |
| 10 s | −0.02 [−0.4, +1.4] | 0.14 | 0.18 |
| 20 s | +0.14 [−0.4, +0.6] | 0.14 | 0.18 |
| 30 s | +0.07 [−0.6, +0.6] | 0.15 | 0.18 |

**How sensitive is the choice?** Share of soldiers whom the sum sends running, design weights:

| Interval | Price 0 | 0.15 | 0.30 | 0.45 | 0.60 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 5 s, K80 | 0.40 | 0.12 | 0.02 | 0 | 0 |
| 10 s, K80 | 0.98 | 0.82 | 0.11 | 0 | 0 |
| 20 s, K80 | 1.00 | 1.00 | 0.71 | 0 | 0 |
| 30 s, K80 | 1.00 | 1.00 | 0.90 | 0 | 0 |
| 10 s, six ambushers | 0.99 | 0.96 | 0.92 | 0.65 | 0.07 |
| 20 s, six ambushers | 1.00 | 1.00 | 1.00 | 0.99 | 0.87 |

- **It is a switch.** Between 0.15 and 0.45 the squad goes from nearly all running to none. The runs here are priced alike, so the price decides for everybody at once.
- **At the design's example of 0.30 the interval decides as much as the price.** Going from 10 to 20 s takes K80 from 11% running to 71%, and that is the wrong way. The coordinator's objection holds: the interval is a second price.
- **The flip with the odds is there in the sum and not in the logs.** At 0.30 and 10 s it sends 92% running against six. Those who ran did no better.

**Is it useful, soldier by soldier?** Deaths a soldier on the odd missions, mean of the eight scenes. *Deaths only: the kills of a squad cannot be given to one man.*

| Rule | Deaths | Less always stay |
| --- | ---: | ---: |
| Always stay | 0.371 | |
| Always run | 0.454 | +0.083 ±0.019 |
| **Stay up to 100 m, run beyond** | **0.351** | **−0.021 ±0.009** |
| The best sum of the even missions, 10 s and 0.6 | 0.371 | 0, it never sends anyone |
| The design's example, 10 s and 0.30 | 0.378 | +0.007 ±0.005 |

**The sum is not useful by the mark set beforehand:** it adds nothing to a fixed rule. Its best price is one at which nobody runs. The range alone does better. *That rule was added when the result at 200 m was known, and it gives up the kills that staying brings at 200 and 300 m.*

### 7. The verdict

**Fails.** Point 3 cannot be told by its marks, and no price exists under either reading. The rule set beforehand calls that a failure, and so does the design's own text.

- **What the failure shows.** The sum lacks a term that depends on range, and that term is large enough to turn the choice.
- **What it does not show.** That a run should not be priced in seconds. Those prices are good, and longer runs do cost more.
- **What would change the verdict.** A term for what his fire does to theirs, set from other fights than these, that then puts U80 and U200 on the right sides.

**What the design should change**

1. **Give fire two parts.** The kill, divided by the odds, and the suppression, which is worth most close by. The second belongs to the exposure: while his fire lands near them, his own second in the open costs less. *How far it depends on the odds is not known.* The six ambushers could not show it.
2. **Keep the range limit** for good, not only in stage 1. The design hopes that the odds will make it unnecessary. They cannot, because the odds are the same at both ranges.
3. **Weigh a run at 1.7 and lying at 1.1,** at 80 m. Do not use these at 200 m.
4. **Weigh a place by what he will see from it.** 0.1 while he is hidden, 1.0 while he is not. For a low barrier 0.56 for the whole stay, for a tall wall 0.2.
5. **Price a moving start by the high guess plus half a second** when it gets `doMove`, until the [moving start](moving_start.md) is measured.
6. **Do not rest the flip with the odds on these logs.** Nothing here supports it or speaks against it.
7. **Treat the interval as a second price** and fix both together.

### What the next panel must log

- **Scenes where running should win at 80 m.** Without one there is no ceiling for the price. Barriers at 2, 3, 6 and 10 m, tall walls among them, and a squad that stands.
- **More enemies, but a fight that somebody survives.** Three of ours against 3, 6 and 10, and the time until half are dead.
- **An ambusher who cannot be killed at 80 and at 200 m in the same panel,** and a range between, to see where the sign turns.
- **Arms that differ only in the run.** Here the squads that stay also get no stance orders.
- **An arm whose rounds do not suppress,** or ambushers who feel no suppression, if the engine allows it. That would settle whether his fire is the cause.
- **At each request and at each decision to stay:** the hop's dry answer for the nearest place, bearing, distance, direction of motion, leg damage, the enemies he knows of and the friends near him.
- **During the run,** a sample each 0.1 s, and the shooter of every hit.
- **Each ambusher's own suppression and target,** not only the three values side by side at 0.3 s.

## Limits and what could not be found

- **The arms differ in more than the run.** The squads that stay are also given no stance orders. Where both they and the prototype differ from shipped by more than two standard errors, the two agree in sign.
- **A soldier's choice touches his comrades.** Squads were drawn by lot, soldiers were not. The rules judged soldier by soldier are therefore approximate.
- **Mission by mission the exposure is that of men still alive.** A squad that loses men early shows fewer seconds.
- **Barriers always stood on the side of the enemy,** 6 m in front of each man when the fight starts. Half of the places chosen were 3 to 5 m away. Prices of 1.5 to 3.5 s are covered, others hardly.
- **A view is one ray from an eye to his chest.** At a low barrier a head may be seen when the chest is not. In 5% of the time that a man held a place and saw nobody, an ambusher saw him. Most of the hits of that time fell then.
- **Why the leader's place matters so much** was not examined. It was held equal.
- **Why a run weighs twice as much at 200 m** was not examined.

### Where my counts differ from the records

| Record | Mine |
| --- | --- |
| The design: a run costs 2.3, lying 1.8, cover 0.23 | 1.7, 1.1, and 0.56 for a low barrier |
| The design: a run called off or repeated may explain the ambushers who cannot be killed | Hits on such runs are at most two fifths of the difference |
| The study: a soldier kneels longer once the enemy is dying, so the hit rates mislead | They do mislead, but through the leader. With the number alive held equal the ratio hardly moves |
| The study: 1,038 runs called off | 1,138, with walks that timed out |

### Deviations from the criteria

1. **A hit is a moment.** One round can raise the hit event several times. Counted as raw events, the rates come out half as high again (17,425 events for 11,128 moments). Counted as moments they match, and the 0.27 of point 3 rests on the study's. With raw events the test gives +0.05 ±0.04, *cannot be told* as well.
2. **Earlier hits were added** to what is held equal in point 4, as in point 3. **Views of him cannot be held equal for a man in hiding,** since not being seen is what the place gives. So the table shows the weights without them.
3. **How the error is found.** Slopes: missions drawn again, with the adjustment for the controls kept. Ratios of rates: one fortieth of the missions left out at a time. Differences between arms: the spread of the differences inside missions.
4. **Added:** the slope between arms, the table on suppression, the weight of the whole stay at a place, and the comparison of 0.16.
5. **The scene without cover** was dropped from point 6. Nobody runs there.
6. **In point 5** the 20 s panels allow ten seconds after the first close round, so the parts are taken over ten.

## Criteria, written before any outcome was compared

**What I had seen when I wrote this.** The published results of the close-contact study, of its prototype and of the body study. One log file, for its format, and a count of the kinds of notes in panel `P1a`. No outcome of a run by its predicted or actual time.

### Panels, clock and split

| Group | Panels | Scene |
| --- | --- | --- |
| K80 | `P1`, `P2`, `P4`, `P5`, `P7` | 80 m, low barriers, three ambushers who can be killed |
| K200, K300 | `P3`, `P6` · `V2` | The same at 200 and 300 m |
| U80, U200 | `U1` · `V1` | 80 and 200 m, ambushers who take no damage, 20 s |
| Open, tall, advance, six | `X1` · `X2` · `X3` · `X4` | 80 m: no cover, walls that hide a standing man, ambushers who advance, six ambushers |

- The pilots `S` and `T` are not counted. A mission under 27 frames a second (30 panels) or 55 (60 panels) is left out, as in the study.
- The clock starts at the ambushers' first round. *Shipped* is the arm `B`.
- **Even mission numbers fit, odd ones test.** Every fit is made on the even missions only.
- The mission is the unit. Uncertainty comes from drawing missions again with replacement, within the panel. "±" is one standard error.
- The two frame rates are reported apart until their difference lies within two standard errors.

### 1. The join

A request is a note `cover|requested`. For each I look for stance and speed (last sample before it, at most 0.35 s old), heading, place of the cover, distance, first order, first metre gained, end, and ten seconds of what followed. The place is not logged. It is derived from where the probe puts the barriers and from the logged distance, using only what was known at the request. The derivation is checked against where the men who arrived came to rest.

**If fewer than half of the shipped requests of the first 20 s at K80 survive the full join, point 3 cannot be told.**

### 2. Predicted against actual time

The price is the design's own: seconds to gain 2 m by stance, bearing and method, then the rest at 2.9 m/s for a hop and 3.9 m/s for `doMove`. The design's examples do not take the slide off, so neither do I. Between 0°, 90° and 180° I interpolate. A soldier is *still* under 0.5 m/s. A moving one gets the low guess (the hop from rest) and the high guess (`doMove` from rest).

**The table predicts** if, for still starts that arrived, the median error is at most 0.5 s either way and the rank correlation is at least 0.3 and beyond two standard errors from zero.

### 3. Do slow runs end worse? The first half of the stop rule

- **Men:** shipped, K80, requests in the first 20 s.
- **What counts:** hits taken in the ten seconds after the request, and death in them.
- **The comparison:** the change in these for each second more of predicted time, inside the same mission, with time since contact, ambushers alive, ambushers with a view of him, his place in the squad, hits already taken and the column of fields held equal.
- **What the sum predicts:** a second on the run instead of behind cover costs 2.3 − 0.23 weights at 0.13 hits a second: **0.27 hits for each second.**

| Verdict | Rule, for still starts |
| --- | --- |
| Holds | At least 0.09 hits a second (a third of the prediction), beyond two standard errors from zero, and deaths not lower with slower runs |
| Fails | The estimate plus two standard errors lies under 0.09 |
| Cannot be told | Anything else |

Moving starts get the same test with the low and the high guess. If they contradict the still starts beyond two standard errors, the verdict is at best *cannot be told*.

For **actual** time, a man who dies early has a short run. So I compare at a fixed moment: of the men alive and not hit 1.5 s after the request, those who have gained a metre toward the cover against those who have not, and what follows from there to the tenth second.

### 4. The state weights

Hits a second of state, for shipped soldiers and for all arms, compared inside strata: time since contact, ambushers alive, ambushers with a view of him, place in the squad. The ratio is that of Mantel and Haenszel.

**2.3 survives** if the interval of two standard errors holds 2.3 and not 1. It **survives in part** if the interval lies between 1 and 2.3. It **does not survive** if the interval holds 1.

### 5. The known weakness

The difference in hits between staying and running is taken apart: seconds in each state times the common rate, and the rates that differ at the same seconds. An explanation is **supported** if its part is at least half of the difference at U80, has the right sign, and lies beyond two standard errors. At U200 it must not have the wrong sign beyond two standard errors.

| Explanation | What it must show |
| --- | --- |
| Runs called off or repeated | More seconds on the run than one clean run, and hits in these extra seconds |
| His fire lowers theirs | Fewer ambushers' rounds, or fewer hits a round, where he stays, with their suppression higher |
| The weights are wrong | With the weights of point 4 the sum gives the observed sign at both ranges |

### 6. The price and the interval

**The comparison is between arms, not between men who chose.** The first close round that a soldier answers is noted in every bCombat arm. Until then the arms are alike. From there I compare shipped squads (they run) with squads that do not (`B-run+stance`, or `B-cover+stance` where that is missing), and as a second reading with the prototype. This is close to an experiment by lot.

- **Prices** from 0 to 3 at even odds in steps of 0.05, **intervals** of 5, 10, 20 and 30 s. The odds are the true numbers: 3 to 6, or 6 to 6. *The soldier would perceive less. A price that fails with true odds is not saved by worse ones.*
- **A pair agrees with a scene** if the choice it gives to most soldiers there is that of the arm that did better. Better means fewer deaths beyond two standard errors. If deaths do not differ, more kills beyond two standard errors. If neither differs, any choice agrees.
- **Two readings of the ambushers who cannot be killed.** In the first the soldier cannot tell, so the price is the same as for the others. In the second the shot is worthless and the price is 0.
- **One price exists** if at least one pair agrees with every scene in the even missions, and the same pair agrees with every scene in the odd ones.
- **The sum is useful** only if following it, soldier by soldier, does better on the odd missions than the best single rule, always stay or always run, does.

### 7. The verdict

| Stop rule | Condition |
| --- | --- |
| **Passes** | Point 3 holds and one price exists |
| **Fails** | Point 3 fails, or no price exists under either reading |
| **Cannot be told** | Anything else |

A change to these rules after this commit is listed under [*Deviations*](#deviations-from-the-criteria).
