# Short rushes along the route

[Moving between positions](../decision_roadmap.md#moving-between-positions) · **Trace commissioned, no behaviour, 25 December 2026** · Work `claude/route_rushes` · Base `9fc141b8` with master merged · Next to [Cover to cover with no order](cover_to_cover.md), which asks the same of a soldier without an order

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

Read on the looks at which he is free to choose: no attack order of Arma's, no other order, no fire pause, leader alive. A scene passes when all three hold.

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

*Not run yet.*
