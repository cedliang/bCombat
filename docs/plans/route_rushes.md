# Short rushes along the route

[Moving between positions](../decision_roadmap.md#moving-between-positions) · **Traced, nothing built, 25 December 2026. Waits for the maintainer** · Work `claude/route_rushes` · Base `9fc141b8` with master merged · Next to [Cover to cover with no order](cover_to_cover.md), which asks the same of a soldier without an order

> **What the trace found.** The rule passes, on the two scenes with dense cover and on neither scene of the shelf. In the village on Altis and on the close ground a man who is free to choose has a screened spot ahead that he can reach unseen at 29% of the looks, and at four of five of these he does not go on by himself. On broken ground and in the standard village it is 1%.
>
> **Why it is not simply to be built.** These men are not pinned. They are hidden, 4% are being shot at, and three times in four their leader stands as well. Nearly half of them would end 15 m ahead of the middle of their squad. Kept near their leader, the spots halve, to 16%, and the rule would fail. So the question for the maintainer is not whether there is ground to gain, but **how far a man may go ahead of his leader for it.**

## Decision and scope

**Problem.** A squad under a move order comes under fire or learns of an enemy. From then on its men stand, take cover beside or behind them, wait and follow late.

**Idea.** Such a soldier goes on along the way he already has, in rushes of at most 15 m from one screened spot to the next. Each time the choice is between that rush, staying and firing. The spot lies ahead on his way, he can get there unseen or in a moment, and nobody told him to go.

**Outcome that would justify a change.** The squad gains ground toward its waypoint under contact and loses no more men for each metre than today.

**Applies to** a living member of an AI-led squad with a live MOVE waypoint more than 15 m off, under fire or in a squad that knows of an enemy.

**Unchanged, and first of all: the squad obeys its waypoint.** A rush never makes, moves or completes a waypoint, never leads off the way and never outlasts a new order. A soldier under Arma's own attack order, an order of a player or a mission, a hold-fire mode or an AI lock is left alone. `hop.sqf` and `route.sqf` belong to the body's line.

**This assignment ends with the trace.** Whichever way the rule falls, the plan goes back to the coordinator before any build.

## Evidence before implementation

### What was tried before

Five prototypes and one count, all negative ([record](../research/closed_contact_prototypes.md)). The work plan says: no further attempt to move the squad forward under contact by orders to single soldiers. So the first question is whether this is the same thing again.

| Tried | What it did | Why it came to nothing | A rush differs | A rush does not differ |
| --- | --- | --- | --- | --- |
| **A bound along the route** (`claude/advance_under_contact` `707a734`) | A soldier who had gained no ground for a while was offered protected cover farther along, within 50 m of the squad's middle | Chosen once a squad in two minutes. No gain beyond the spread | Asked of every man on the way, not only of one who has stalled. Short, and only by a way that is unseen or takes a moment | One man, one move, by the same cover task |
| **Cover ahead** (`claude/cover_ahead` `8749645`) | Progress along the route counted in the choice of reactive cover | Cover moves went forward in 47 to 50% against 19 to 25%, and the squad got no farther. As good a spot ahead existed in 6 of 136 moves in sparse scenes. In a dense one it lost by 32 points, mostly to the price of closing with the enemy | Not in the seconds of a reaction. Compared with staying and firing, not with the nearest cover | The spots come from the same search. If few lie ahead, few rushes |
| **Covering fire** (`claude/covering_fire` `8273776`, `claude/covering_fire_volume` `349c9d6`) | A settled man fires at the enemy who can see a runner | Almost nobody to recruit | No fire is asked of anybody | A rush gets no help from it either |
| **Long strides under the alarm** (`claude/alarm_strides` `b7fd837`) | A stopped leader plans a long stretch of his way | 14 strides in ten fights. He gained 20 to 24 m and his men 5 to 6 | Every man, not the leader | A leader who rushes will not pull his squad along |
| **Formation orders renewed under the alarm** (`claude/alarm_renewal` `366e34b`) | A man behind his place is told to follow again | Few qualify, and walkers it reaches stop short | He goes to a spot, not to his place in the formation | Asks the same standing men, who mostly are in a fire fight or near their place |
| **Ground ahead of a stopped follower** ([count](../research/follower_bound.md), no prototype) | Asked quiet and idle men for protected ground within 40 m ahead | 1 of 473 quiet holds on broken ground, 48 of 100 in Sofia, five moments a fight there | Asks men under fire and on the move too, and leaders. Asks for the way and not only the place | **The nearest record of all.** Where the next cover is 48 m off there is no rush, whoever is asked |

**In short: it differs in who is asked and in what the way must be. It does not differ in where the spots are.** So the trace counts the spots first.

### What tonight's work adds

| Measured | What it means for a rush |
| --- | --- |
| A man in RED who goes from cover to cover gains 12 to 14 m, then hides and does not use the ground. No more hits dealt, some more taken ([both coins](cover_to_cover.md#the-second-coin-only-ways-out-of-view)) | Without an order the ground buys nothing by itself. **Under a move order the ground is the order,** so the same metres are worth something. The hits are paid all the same |
| A way forecast as hidden is in an enemy's sight in 10% of the time. The forecast takes the way as straight and looks every 4 m. Over half of those trips began round a corner, which is the likely reason and not a tested one | The trace looks at every metre and marks each way that bends round something |
| A route hop round a corner ends `blocked` in 13% of cases (the body's line, from its logs) | A rush out of cover is just such a run |
| A walk to cover stops in the open short of it in 22 to 49% of cases. A repair is being built on `claude/body_walk_arrival` | A short rush that ends in the open is worse than none. No build before that repair |
| An order given in a fire pause waits 8.8 s by the median against 2.9 s, a machine gunner's over 20 s ([study](../research/order_delay.md)). A repair is being built on `claude/order_ends_pause` | **Part of what looks like a squad not getting forward is this fault.** The trace marks every look that falls in a pause and the rule leaves those out |
| Without his leader a man takes no order at all, and 88% of the runs replaced in the walking ambush had a dead leader ([study](../research/called_off_runs.md)) | The trace marks a dead leader |
| From rest a hop has him 2 m on after 1.4 s, then trips made 3.4 m/s ([called off runs](../research/called_off_runs.md), second coin) | In under 2 s he gets 4 m. "In a moment" is a spot at hand and nothing more |

## The trace

### What is asked

Every 4 s each soldier described under *Applies to* is looked at. Nothing is ordered and the mod is not changed: the probe stands at the end of a scratch build alone.

- **Ahead on his way.** At least 4 m of progress toward the squad's waypoint, at most 15 m off, and beside the straight line to the waypoint by no more than half of the progress or 3 m. Spots up to 30 m are written too, to see whether a next rush follows.
- **Screened.** Hard cover between him on one knee (0.6 m) and *every* enemy his squad has had in view in the last 30 s and whoever last shot at him, each at the place the squad believes. Told besides: screened from the one known best.
- **Reached.** *Strict:* no metre of the straight way in view of any of them, asked at every metre, or there within 2 s by the timing above. *Loose:* in view for less than 2 s of the way.
- **Free to use.** No squadmate within 3 m of it, 30 m or more from every known enemy's place. Houses are left out.
- **What he does today.** From the observer's record of each second: ground gained in the next 6 s, distance behind the middle of his squad now and 30 s later, seconds in an enemy's view, hits. From the action records: his runs to cover, how they end, and where they end along and beside his way.

**Scenes,** 12 fights each, shipped defaults, no coin and no switch: `broken_ground_24v24` and `village_24v24` (the shelf), `close_attack_24v24` (cover every 8 to 20 m by construction), `altis_village_24v24` (real houses and walls). Only the side with waypoints.

### The rule, written before the trace runs

Read on the looks at which he is free to choose: no attack order of Arma's, no other order, no fire pause, leader alive, and not in the middle of a run to cover. *(The last was added after one trial fight, `ab1-b8e3716076fe`, which is not counted, and before any other.)* A scene passes when all three hold.

1. **The spot is there.** At one look in five or more, by the strict reading.
2. **He is not going anyway.** At half of those looks or more he gains less than 4 m along the way in the next 6 s.
3. **It is often enough to matter.** At least four moments a squad and fight in which both hold. Looks of one man no more than 8 s apart are one moment.

- **The design goes on** if two scenes of the four pass, and one of them is not `close_attack`, which was built to have cover close together.
- **It stops** otherwise. If only the loose reading would pass, that is told and is no pass: its price is not known, and the ways partly in view were the dear ones in the first coin.
- **The pause is told apart.** If a third or more of the looks at which he gains no ground fall in a fire pause, the repair of the pause comes first and the trace is run again on it, whatever the rule says.

## Risks

- *Looks are not independent.* One man gives some ten in a row. Moments a squad and fight are the count that matters.
- *The probe sees what the mod's search sees:* outdoor objects, sixteen a search. In a village it may miss some. It asks at two radii to lessen that.
- *The first metres are straight on paper.* Behind his own wall he must go round it. Such ways are marked and counted apart.
- *Flat ground.* Folds in the ground screen a man on Altis. The search offers objects only.

## Results and handoff

### The rule

48 fights, 12 a scene, 29,812 looks at attackers (`ab1-75d7850594ab`, `ab1-10972b12f70d`, `ab1-15036269a6e9`, no script errors, [probe and reader](../research/probes/route_rushes/README.md)).

| | Asked for | Broken ground | Village | Close ground | Village on Altis |
| --- | ---: | ---: | ---: | ---: | ---: |
| Free to choose, of all looks | | 75% | 72% | 73% | 31% |
| **1. A spot ahead, reached unseen or within 2 s** | 20% | 0.8% | 0.8% | **29%** | **29%** |
| Loose: in view for less than 2 s of the way | | 1.6% | 1.3% | 44% | 46% |
| A screened spot, whatever the way | | 2.8% | 1.7% | 49% | 54% |
| **2. Of those looks, he gains under 4 m in the next 6 s** | 50% | 41% | 62% | **77%** | **82%** |
| **3. Moments a squad and fight with both** | 4 | 0.3 | 0.2 | **14.1** | **4.9** |
| 95%, by drawing whole fights | | 0.1 to 0.6 | 0.1 to 0.3 | 13.0 to 15.2 | 4.4 to 5.4 |
| Passes | two, one of them not the close ground | no | no | **yes** | **yes** |

**So by the rule the design goes on.** The shelf cannot judge it: on its two scenes there is next to nothing to rush to, which is what the [count of followers](../research/follower_bound.md) found there too.

**The fire pause is not what holds them.** Of the looks at which a man with no other hindrance gains under 4 m, 6.7, 13.3, 0.5 and 1.3% fall in a pause (scenes as above). Of all looks it is 6, 12, 1 and 2%. That is far from the third at which the trace would have been run again. The repair matters most in the standard village and hardly where the spots are.

**Arma's attack order holds six looks in ten on Altis.** Trips and rushes are both silent there for that reason.

### Who these men are

At the looks that count for the third point, on the close ground and on Altis:

| | Close ground | Altis |
| --- | ---: | ---: |
| Shot at in the last 3 s | 4% | 4% |
| Open to a known enemy on one knee | 1% | 1% |
| In a cover hold of the mod | 25% | 20% |
| Fired in the last 3 s | 7% | 9% |
| He is the leader | 14% | 35% |
| **A follower's leader gains under 4 m too** | 77% | 72% |
| The nearest spot, metres on | 10.7 | 9.6 |
| **In it more than 15 m ahead of the middle of his squad** | 29% | 43% |
| Another screened spot within 15 m of it | 90% | 60% |
| The way bends round something | 30% | 25% |
| **He can fire from it** | 1% | 1% |
| A step of at most 3 m beside it shows an enemy | 29% | 21% |

- **It is a sheltered squad standing together,** not a man pinned or left behind. He is 1 to 2 m ahead of the middle of his squad, with his leader 9 and 17 m farther on.
- **A spot reached unseen is one he cannot fight from.** That follows from how it is asked: if he could fire over the top there, the last metre of the way would be in view. The two coins of the trips found the same in play. Under a move order that is bearable, since the ground is what he was sent for.

**With the limits the charter asks for, less is left.** Not named beforehand, so no verdict. *Near his leader* is a spot at most 25 m from him and at most 10 m ahead of him. The leader himself goes as before.

| | Close ground: spot at | moments | Altis: spot at | moments |
| --- | ---: | ---: | ---: | ---: |
| As the rule asks | 29% | 14.1 | 29% | 4.9 |
| No bend in the way | 22% | 10.8 | 23% | 3.7 |
| **Near his leader** | 16% | 9.0 | 16% | 2.7 |
| Both | 13% | 6.9 | 14% | 2.1 |
| Only the leader | 4% | 2.2 | 10% | 1.2 |

Near his leader neither scene reaches one look in five, and Altis falls short of four moments as well.

### What such a soldier does today

| | Broken ground | Village | Close ground | Altis |
| --- | ---: | ---: | ---: | ---: |
| Ground gained a second | 0.32 m | 0.30 m | 0.23 m | 0.25 m |
| Stands at the look | 77% | 82% | 72% | 69% |
| Open to an enemy | 23% | 34% | 6% | 9% |
| **Hits taken for 100 m gained** | 1.7 | 5.0 | 4.0 | 2.9 |
| Over 15 m behind the middle of his squad, now and 30 s later | 16, 16% | 15, 20% | 14, 14% | 25, 25% |
| Runs to cover, of them arrived | 388, 86% | 235, 76% | 562, 76% | 291, 54% |
| Of the arrived: 4 m or more forward, back, neither | 33, 33, 34% | 37, 13, 49% | 23, 22, 55% | 47, 12, 40% |
| Metres on and to a side | +0.4, 7.7 | +3.7, 6.0 | +0.2, 5.1 | +4.4, 6.1 |
| Ahead of his squad at the start of such a run, 10 s and 30 s later | 2, 1, 0 m | 10, 12, 11 m | 1, 0, −1 m | 11, 14, 13 m |

- **A run to cover costs him no place in the squad.** On the close ground it goes sideways as a rule, 5 m, and he is level with the others half a minute later. On Altis and in the village those who run are the men in front, and they stay in front.
- **He does not fall behind for good.** The share over 15 m behind is the same 30 s later, but for the standard village.
- **Falling behind is not what a rush would mend.** The whole squad goes slowly.

### For and against

**For.** Where cover is dense the ground is there and is not used: 72 and 69% of the men stand, nearly all of them hidden, and a next spot follows the first in most cases. The metres might be cheap. A trip by a hidden way cost 0.09 more hits for 12 m, about 0.7 for 100 m, where these squads pay 3 to 4 today. *That is a comparison across scenes and orders, with an interval that holds nought, and no result.*

**Against.** (1) It would be the sixth attempt on this question. It is not the same as the five: they lacked ground to go to, and here it is there. (2) It asks a man to leave a squad that stands, ahead of his leader. That is initiative before formation, which the charter puts the other way round. Kept near the leader, the case is too small by its own rule. (3) What Arma does with a follower ahead of his place is not measured: it may call him back, and then the rush is two runs for nothing. (4) No panel on the shelf can show it.

### Question for the maintainer

**How far may a man under a move order go ahead of his leader by himself?**

| | What it means | Reach on Altis, a squad and fight |
| --- | --- | ---: |
| **A. Not beyond 10 m, within 25 m of him** | The squad stays together. By the rule's own marks too little | 2.7 moments |
| **B. As far as the next spots lead, within 25 m of the nearest squadmate** | One or two men get well ahead, as an aggressive squad's do. For RED only, if at all | up to 4.9 |
| **C. The leader rushes, the others as in A** | Closest to the order, since the squad follows its leader. [Long strides](../research/closed_contact_prototypes.md#long-strides-while-armas-alarm-is-up) found that his men come only 5 to 6 m for his 20 to 24 | A's, part of them his own |

**Recommended: rest it for now, then C as one coin.** Nothing should be built before two repairs are in: the walk that stops short of its cover (`claude/body_walk_arrival`), since every rush ends in just that step, and the order that waits for a fire pause (`claude/order_ends_pause`). Then the smallest test is a coin at the moment he would go, as for the trips, on the close ground and on Altis. It asks three things in this order: does he still have the ground 30 s later, does the squad come after him, and what did it cost in hits for 100 m against today. If Arma calls him back, it ends there.

### State

- **Built:** nothing. The probe and its reader are in the research folder. `addons/` is as on `claude/cover_to_cover_assumed_1` at `9fc141b8`, with master merged, which brought no mod code.
- **Checks:** `hemtt check`, build and self-test pass. The addon, tests and tools are those of `601d0eb6`, whose whole suite passed 110 of 110, so it was not run again.
- **Changed after a look at data:** runs to cover were taken out of the free looks after one trial fight. A second one served the reader (`ab1-6cf510531680`). Neither is counted. The first reading of the 48 fights counted a reserve of the defenders that gets a waypoint too. The plan says attackers alone, so it is left out. With it the verdict is the same: 14.1 and 4.4 moments.
- **Cost:** 52 servers and 2.4 server hours.
