# Letting a follower run while his leader runs to cover

[Decision roadmap](../decision_roadmap.md) · [Where the rule comes from](moving_start_build.md#why-a-man-whose-leader-runs-to-cover-gets-no-first-hop) · [Probes](../research/probes/leader_rule/README.md)

**Status:** the rule is loosened on `claude/leader_rule`, [on the maintainer's word](#adopted-26-december), and on by default (script variable `bcombat_cover_behind_leader`). Not merged into `master`. Sections 1 to 3 are the investigation that led to it, on `982c8bca`.

**The rule, as it was:** bCombat can steer a soldier's first metres to cover itself (a *direct run*, in the code a *hop*). A follower whose leader is running to cover at that moment did not get one. He got an ordinary `doMove` and walked first.

## In short

- **Now he runs at once.** He gets a `doMove` of his own to the spot in the frame his direct run starts, and the run is given up as soon as his plan is no longer that one. It takes both. In the text below this is *the prototype*.
- **The change of plan cannot be told safely from an order.** The order reading that came with the order repair never mistakes it, but it misses 425 of 814 real orders. The `doMove` gets round the question: a man with a plan of his own keeps it when his leader leaves.
- **With the `doMove`, neither mistake was seen.** The leader's leaving was taken for an order in 0 of 380 runs, and no run was given up that way in the fights logged since (0 of 334, 0 of 282, 0 of 265 and 0 of 249). Of 811 real orders to the man or to all his squad, 0 were missed. *The 811 were judged by the probe's own look at the plan, every frame, not by the check that ships.* What the shipped check does with orders is shown by the [pair trials](#what-the-default-costs) (77 and 87 runs, four kinds of order, none missed), by `test_cover_behind_leader` and by the [outside review's probe](#an-outside-review-26-december).
- **Seven findings of an outside review** are answered [below](#an-outside-review-26-december). Five are repaired here. Two are shared with the walk and written down.
- **Five findings of a second review** of those repairs are answered [as well](#a-second-outside-review-26-december). Four were repaired first, the fifth after [a third reading](#a-third-reading-26-december) showed that it was not harmless.
- **One kind of order it does not see:** an edit of the squad's waypoint during the run, 144 of 144 missed. The walk does not see it either, and afterwards he follows the edited route in both cases. The maintainer accepts it.
- **What it wins:** in the pair trials on a waypoint followers are 2 m nearer after 1.1 to 1.4 s instead of 2.1 to 2.2 s, and sheltered 1.1 to 1.2 s sooner. Both men reached shelter in 288 of 288 squads. In the ambush, 2 m nearer 0.8 s sooner [0.58 to 1.09].
- **What it does not show:** fewer hits. In the ambush 1.54 against 1.83 in 20 s, −0.29 [−0.75 to +0.16]. Every guard of that panel was undecided, none on the bad side.
- **What it costs:** a man on a direct run lets go of it later after an order, mostly by nothing, in 16 of 87 runs by more than half a second and at worst 0.9 s. A walk takes up to 0.4 s. [In one place](#what-the-default-costs).
- **Open: defending squad leaders may pay for it.** When a follower of theirs runs behind them, more of them were dead within 30 s in two sets of fights. Two fresh sets did not confirm it and did not refute it: +0.100 [−0.024, +0.215], then +0.017 [−0.064, +0.100] in the larger one. The fight as a whole does not shift. [The deciding set](#the-deciding-set)
- **On the merged build** a panel of squads on the move shows no harm by the measure named beforehand. [Results](#the-panel-on-the-merged-build).
- **A known gap does not get wider:** an ordinary first direct run does not see `doFollow` until it ends. A run behind the leader does. [Sizes](#a-gap-in-every-first-direct-run).

## 1. Can the plan change be told from an order?

**What Arma does,** seen frame by frame in VR on 2.22, on the server and on a Headless Client:

- **A leader who gets a `doMove` or `doStop` changes his followers' plans in the next frame.** On a waypoint, a follower goes from his formation plan to `LEADER PLANNED` at *the squad's waypoint*, not at the leader's cover. A leader on a direct run has no order yet, so the change comes with the `doStop` at his arrival.
- **Without a waypoint** the follower's plan becomes `DoNotPlan` at `[0,0,0]`, his command stays empty, and master's check stays quiet.
- **A real `doMove`** also ends as `LEADER PLANNED`, at its own point. Before that the plan is empty for a frame or more, but that is not always visible to a script that looks every frame.
- **Nothing else separates them.** `CommandChanged` is a group event and does not say whose command changed. `PathCalculated` fires for both. The time since the leader's start cannot separate two things that come in one frame.

**The probe.** 48 missions, 4,019 pairs counted. AWARE and COMBAT, on a waypoint and halted, the order in the same frame as the leader's start or up to 1.5 s later, a server at 60 and 30 frames a second and a client at 30. Four checks looked at the same runs:

- *Guard:* `bcombat_fnc_hop_order_replaced`, the check of master.
- *Reading:* `bcombat_fnc_order_new`, from the order repair.
- *Cleared:* the guard, with a plan to the squad's waypoint excused unless the man's plan was seen empty before it.
- *Own plan:* the prototype's idea. The man has a `doMove` to his spot, and any other plan is an order.

| The leader leaves for cover | Guard | Reading | Cleared | Own plan |
| --- | ---: | ---: | ---: | ---: |
| No order given, but it saw one. On a waypoint | 153 of 192 | 0 of 192 | 0 of 192 | 0 of 188 |
| The same, halted squad | 0 of 192 | 0 of 192 | 0 of 192 | 0 of 192 |
| Order given and missed until the run ended | 174 of 814 | 425 of 814 | 297 of 814 | **0 of 811** |
| Order given, but it had already seen one before | 108 of 814 | 0 of 814 | 0 of 814 | 0 of 811 |

**What "own plan" is here:** the probe's own judge. It looks every frame, and takes any command but `MOVE` for an order. The check that ships looks every 0.08 s, lets an `ATTACK` pass and waits for a plan that has not shown yet. The probe also let the runs go on after the order was seen, so it says nothing about what bCombat does next.

**The orders:** `doMove` to another place, to the leader's own spot and to the squad's waypoint, `commandMove`, `doStop`, `doFollow`, `doStop` then `doFollow`, a `doMove` to the whole squad, and `forceSpeed 0`. Own plan answered within 0.1 s, and within 0.53 s for a call back or a squad order in the run's first half second. The 95 lanes with `forceSpeed 0` were judged by the probe's own look at the speed. In the mod the cover task does that, for every direct run, and `test_cover_behind_leader` holds it.

- **Why the reading misses them:** it names a plan to the squad's waypoint "route". That is the plan change, and also a mission's `doMove` to that waypoint (47 of 47 missed). It does not see `doFollow` (96 of 96), a stop followed by one (96 of 96) or `forceSpeed 0` (96 of 96), because Arma plans nothing for a man whose MOVE is off, and a speed is not part of it.
- **So neither the reading nor any excuse for the plan change can go into `bcombat_fnc_hop_order_replaced`.**

**The squad's waypoint, added or moved,** is the order the prototype does not see: 144 of 144 with the leader leaving, 72 of 72 with him staying. It gives the *follower* nothing, his plan stays his own. In the pair trials the waypoint was moved 0.3 s after the shots, 24 pairs an arm. Followers went on to their cover in 24 of 24 with the rule and in 24 of 24 with the prototype. Both groups were back in formation at 45 s and had gained the same 20 and 21 m on the edited waypoint.

## 2. What the run needs, and the pair trials

**The prototype** has three small parts:

- [`_runHop`](../../addons/main/lib/task.sqf) lets the run start where the rule would refuse it, through `bcombat_fnc_cover_launch_ordered`: the ordinary launch, then the `doMove` the walk would begin with, in the same frame.
- The run carries the spot of that `doMove`.
- [`bcombat_fnc_hop_order_replaced`](../../addons/main/lib/predicates.sqf) has a branch for such a run. It is given up on a `STOP`, when the plan was on the spot and no longer is, when a `MOVE` leads elsewhere, or when the plan has not reached the spot after half a second and 20 frames. An engine `ATTACK` over it is no order, as with every direct run.

With the variable off none of these is reached.

**The pair trials** are those of the [cover policy study](../research/cover_policy.md#what-earns-its-place): an enemy's round passes everybody in the same frame, and each has a rock 12 m off. *Bare* is the rule taken out with nothing in its place, as before 17 December. *Sheltered* is within 3 m of the spot he was given and hidden from the shooter for a second.

**Both men, with no order given.** Everybody started in every arm.

| Scene | Arm | Squads | All sheltered | Leaders held, sheltered | Followers held, sheltered | Leader: 2 m nearer, sheltered, s | Follower: 2 m nearer, sheltered, held, s |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| On a waypoint, AWARE | rule | 72 | 72 | 72, 72 | 72, 72 of 72 | 1.73, 2.99 | 2.12, 3.83, 4.28 |
| | **prototype** | 72 | **72** | 72, 72 | 72, 72 of 72 | 1.50, 2.94 | **1.34, 2.66, 3.26** |
| | bare | 72 | 40 | 72, 72 | 40, 40 of 72 | 1.71, 3.42 | 1.69, 2.70, 3.30 |
| On a waypoint, COMBAT | rule | 72 | 71 | 72, 71 | 72, 72 of 72 | 1.43, 2.91 | 2.19, 3.80, 4.33 |
| | **prototype** | 72 | **72** | 72, 72 | 72, 72 of 72 | 1.58, 2.96 | **1.37, 2.67, 3.25** |
| | bare | 72 | 37 | 72, 72 | 35, 37 of 72 | 1.73, 3.42 | 1.73, 2.68, 3.23 |
| Halted, COMBAT | rule | 72 | 72 | 72, 72 | 72, 72 of 72 | 1.15, 2.85 | 1.30, 2.65, 3.22 |
| | **prototype** | 72 | **72** | 72, 72 | 72, 72 of 72 | 1.14, 2.88 | **1.10, 2.57, 3.17** |
| | bare | 72 | 72 | 72, 72 | 72, 72 of 72 | 1.17, 2.89 | 1.07, 2.56, 3.16 |
| Six men, on a waypoint | rule | 36 | 36 | 36, 36 | 180, 180 of 180 | 1.65, 3.57 | 2.16, 3.49, 4.35 |
| | **prototype** | 36 | **36** | 36, 36 | 180, 180 of 180 | 1.23, 3.00 | **1.13, 2.33, 3.36** |
| Headless Client | rule | 36 | 36 | 36, 36 | 36, 36 of 36 | 1.69, 3.43 | 2.13, 3.77, 4.27 |
| | **prototype** | 36 | **36** | 36, 36 | 36, 36 of 36 | 1.66, 3.31 | **1.14, 2.61, 3.23** |

- **The times are medians over everybody,** also over those whose way was not clear for a direct run. Among the prototype's 432 followers, 320 ran behind their leader. None of the 320 was given up as an order. In the bare arm 69 of 149 were.
- **Halted squads gain least.** Without a waypoint the leader's leaving gives the guard nothing to see, so even the bare arm shelters all. The rule held back only 15 of 72 followers there, while 41 of 72 ran behind their leader with the prototype. Why these two differ was not looked into.
- **What becomes of him afterwards is as before.** bCombat lets him go after 34 to 35 s with the prototype and 34 to 37 s with the rule. At 45 s, 431 of 432 were in formation, against 432 of 432. The one was under an engine `ATTACK`, and his run had not been behind his leader.
- **The leader's walk and hold do not change visibly.** All 288 started and held in both arms. He leaves his cover after 19 to 20 s, with the rule after 20 to 21 s.

**A mission's order 0.3 s after the shots,** 24 followers for each order and arm: a `doMove` away, `doStop`, a `doMove` to both, `doFollow`. bCombat let go of every man, in both arms.

| | Walks, rule | Direct runs, prototype |
| --- | ---: | ---: |
| Followers | 96 | 77 (the other 19 walked) |
| The check saw the order after | — | 0.05 to 0.17 s |
| bCombat had let go: slowest at 60 frames a second | 0.34 s | 0.46 s |
| Slowest at 30 | 0.43 s | **0.89 s** |
| Later than 0.5 s | 0 of 96 | 15 of 77, all at 30 |

**Why later:** a direct run first comes to a stop, and only then does the task let go. That end is the same for every direct run and was not changed. The body stops sooner than that: after a `doStop` the runs went at most 2.0 m further, the walks 1.1 m.

**Tests.**

- `test_cover_followers` now runs once with the rule and once with the prototype. In both the follower leaves first. His first leg is a `doMove` with the rule and a direct run with the prototype.
- `test_cover_behind_leader` is new. A leader who walks to cover does not end the run, and seven kinds of order do. With the variable off the follower walks.
- `test_c3_hop_guards` holds that an `ATTACK` does not end it.

## 3. What it wins and costs in a fight

### Before the ambush panel

*Written and committed before its first run.*

**The question.** A follower's way to cover is clear for a direct run and his leader is on his way to cover too. Under the rule he walks first. Does the direct run bring him to his cover sooner and more often in a fight, without more hits, and without costing his leader or the squad anything?

**The run.** The ambush of a walking squad at 80 m, 12 missions at 60 frames a second and 12 at 30, nine squads each, both arms in every mission (`ambush_arms.sqf`).

**What is compared.** Seconds until he is 2 m nearer, the share that holds, hits in 20 s. For his leader the same three. Men lost a squad.

**The stop rule.** One panel, no second one. The run fails if its interval (95%) lies wholly on the bad side for one of these: hits in 20 s of the followers or of the leaders, the share of leaders that holds, men lost a squad. It also fails if more runs are given up as "order replaced" than walks. If a guard is merely undecided, the record says so.

### The ambush panel

24 missions at `bb602edb`, 216 squads, run once. The mod put the question for 157 men who then walked first and for 169 who might run. 137 of the 169 made a direct run at once. Intervals are 95%, whole squads drawn.

| | Walks first | May run | Difference |
| --- | ---: | ---: | ---: |
| 2 m nearer, median s | 2.69 | 1.89 | **−0.80 [−1.09, −0.58]** |
| Holds, share | 0.81 | 0.85 | +0.04 [−0.04, +0.11] |
| Hits in 20 s | 1.83 | 1.54 | −0.29 [−0.75, +0.16] |
| *His leader:* 2 m nearer, median s | 1.92 | 1.90 | −0.03 [−0.78, +0.66] |
| *His leader:* holds, share | 0.60 | 0.56 | −0.03 [−0.19, +0.13] |
| *His leader:* hits in 20 s | 3.00 | 2.95 | −0.05 [−0.63, +0.56] |
| Men lost a squad of six | 5.83 | 5.89 | +0.06 [−0.06, +0.17] |

- **By the stop rule it does not fail.** No guard lies wholly on the bad side. "Order replaced" ended 3 walks and no run.
- **All guards are undecided.** The panel rules out neither a small loss nor a small gain in hits.
- **Looked at afterwards, not named beforehand:** he holds after 3.41 s instead of 3.97 (−0.56 [−1.33, +0.19]), 0.30 instead of 0.37 are dead after 20 s (−0.07 [−0.18, +0.04]), and he fires 7.85 rounds in 20 s instead of 5.95 (+1.90 [+0.15, +3.72]). His leader's way to cover was 0.62 m longer [+0.01, +1.26]. Among so many comparisons one or two leave out zero by chance.
- **Men lost says little here:** nearly the whole squad dies in this ambush in either arm.
- **"New order before launch" ended 5 runs and 2 walks.** That check comes before the part the prototype changes, and the numbers are too small to read.
- **It will hardly show in a whole fight.** ~~2% of first orders in 24 against 24, 1.75 men a fight.~~ That count was too low, it is about [6.6 runs a fight](#whom-the-rule-touches-in-a-fight). The gain is in ambushes, where a squad is shot at together.

## The costs that were looked for

| Cost | Found |
| --- | --- |
| The follower's run given up midway | 0 of 320 in the pair trials, 0 of 169 men in the ambush by "order replaced" |
| A pair that does not both reach shelter | None: 288 of 288 squads, with the rule 287 of 288 |
| A real order missed | None of 811 by the probe's judge, none of 164 by the shipped check in the pair trials. Not seen: edits of the squad's waypoint and a `doMove` to within 2 m of the spot. The walk misses both too |
| A real order obeyed late | Up to 0.9 s at 30 frames a second, up to 0.46 s at 60. Walks up to 0.43 s and 0.34 s |
| Leader and followers all leave at once | They do so with the walk too, 0.05 to 0.12 s after the shots (medians). All 180 followers of six-man squads reached shelter in both arms and were in formation at 45 s |

## Adopted, 26 December

**The maintainer's decision:** the rule is loosened by the prototype of this record. A follower may finish his run to cover before he takes the squad's edited route.

- **On by default.** `bcombat_cover_behind_leader` is a script variable set to true, with no setting and no dev switch. Set to false it brings the rule back, for benchmarks. With **Driven Movement** off he walks, as everybody does.
- **On the adopted body line.** The branch is merged with master `4f407737` ([adoption](body_adoption.md)). The probes above ran with the parts of that line switched on, before the merge.

### Before the panel on the merged build

*Written and committed before its first run.*

**The question.** Does the default do harm to a squad on the move, on the build as it will ship?

**The run.** `tools/panel.py run --base 4f407737 --head <this branch> --only travel --pairs 20`: 20 missions a side at 60 frames a second, base and head side by side. Only `travel_ambush` has squads on the move, two squads of six on a waypoint in each mission, ambushed by four riflemen. The other four scenes have no leader who runs to cover, so they show what chance does.

**What counts as harm.** In `travel_ambush` the share of runs to cover that got there (`made`), with its 95% interval wholly below zero and the mean change beyond 0.024, the floor of that measure in the adoption's record. Seconds standing still (`still`), long stops (`stops`) and the squad's route are shown beside it and decide nothing. One panel, no second one. Damage is off in this scene, so it says nothing about hits.

### The panel on the merged build

Panel `a0fed5c6` (`ab1-e2f72f70add4`), `4f407737` against `b9ae6aea`, 20 missions a side, every mission passed, no script error. A first start (`1f37d2fa`) was cut off when the session was restarted. No figure of it was read or kept.

| `travel_ambush`, 40 squads a side | Master | Head | Difference, 95% |
| --- | ---: | ---: | --- |
| **Runs to cover that got there, share** | 0.937 | 0.951 | **+0.014 [−0.030, +0.058]** |
| Standing still, share of the way | 0.315 | 0.303 | −0.012 [−0.032, +0.009] |
| Stops of 2.5 s or more, a squad | 0.33 | 0.15 | −0.18 [−0.49, +0.14] |
| Squads with their waypoints as placed | 40 of 40 | 40 of 40 | |

- **No harm by the measure named beforehand.** The interval holds zero, so no gain is shown either. It does not exclude a loss of up to 0.03, slightly more than the floor.
- **The four scenes without such a leader** show differences near zero, as they should. One of their sixteen intervals leaves out zero: `travel_known` arrives 0.04 s sooner.
- **How much of the scene the change touches,** counted afterwards in a throwaway copy that logs it, two sets of ten missions with both sides on `b9ae6aea`: 40 runs behind a leader in 40 squads, among 453 runs to cover. That is 9%, so the panel can only see a large effect on them. What became of the runs was logged in the second set: 18 of 19 held their cover. The last was let go as "order replaced" while walking the last 2 m, after his direct run had ended.

### What the default costs

**A real order is obeyed later.** Repeated on the merged build (`b9ae6aea`): a mission's order 0.3 s after the shots, on a waypoint, 24 followers for each of `doMove` away, `doStop`, `doMove` to both and `doFollow`, in each arm. bCombat let go of every man in both arms.

| | Walks, rule | Direct runs behind the leader |
| --- | ---: | ---: |
| Followers | 96 | 87 (the other 9 walked) |
| The check saw the order after, at most | not logged | 0.26 s |
| Let go at 60 frames a second: median, slowest | 0.10, 0.26 s | 0.10, **0.83 s** |
| Let go at 30: median, slowest | 0.20, 0.40 s | 0.23, **0.93 s** |
| Later than 0.5 s | 0 of 96 | 16 of 87: 3 of 41 at 60, 13 of 46 at 30 |
| Farthest he went in 2 s after a `doStop` | 0.1 m | 1.3 m |

- **Against the first trials** the slowest at 60 frames went from 0.46 to 0.83 s. The late ones are spread over all four orders. The order is seen in time. What takes long is the brake of a direct run, up to 0.75 s (`bcombat_hop_brake_max`), before the task lets go. It is the same for every direct run.
- **Why more of them are late at 60 than before was not looked into.**
- **The times are approximate.** They are counted from a nominal 0.3 s after the shots, not from the frame in which the order was given.

**In a fight** nothing is shown to be lost, and hits are undecided. The [ambush panel](#the-ambush-panel), before the merge: followers hit −0.29 [−0.75, +0.16], leaders −0.05 [−0.63, +0.56], men lost a squad +0.06 [−0.06, +0.17]. For that he is 2 m nearer 0.80 s sooner [0.58 to 1.09].

**Whom it touches:** about 6.6 runs in a fight of 24 against 24, 13% of the first direct runs there ([count](#whom-the-rule-touches-in-a-fight)). In an ambush of a squad on the move about one man a squad.

## A gap in every first direct run

Found with the same probe, on master, and not changed here. It concerns the ordinary first direct run, of a man whose leader does *not* run to cover. There the guard sees an order that sets a plan of its own, but not one that sends the man back to his squad, because Arma plans nothing while MOVE is off. The run goes on to the cover, and only there is the order noticed.

| Order during an ordinary first run | On a waypoint | Halted |
| --- | ---: | ---: |
| `doFollow` | 24 of 24 missed | 24 of 24 |
| `doStop`, then `doFollow` | 24 of 24 | 24 of 24 |
| `doMove` to the whole squad | 24 of 24 | 0 of 24 |

**With the rule loosened it does not get wider.**

- **The men it adds do not fall into it.** They have a plan of their own, and a `doFollow` ends that plan. Missed in 0 of 48 on a waypoint and 0 of 48 halted. On the merged build 21 of 21 were seen, and `test_cover_behind_leader` holds it (`follow`). On the walk they had before it was seen too.
- **The men in it are the same as before:** every other first direct run. In `travel_ambush` those are at most 418 of 458 direct runs. The 418 also hold later runs of the same men, which have their own `doMove`.
- **How long it lasts:** until the run ends. In the logs of that scene runs of 8 to 20 m took 3 to 7 s from the request to the hold. A run can be up to 60 m long. The same check serves it, by reading. It was not tried on one.

The same `doMove` at the start would close it for every first direct run. That is a wider change than this one: it touches all first runs, not 13% of them. *A separate decision. Not tried.*

**A second reason to look at it: first runs given up with no order.** Seen in passing at first (6 runs in one scene), then counted, see [below](#first-runs-given-up-with-no-order).

## An outside review, 26 December

A second reader went through the merge without running it and named seven findings, gaps in the tests and a probe to run. Everything was checked in play on 2.22 in VR.

**How it was checked**

- *The reviewer's probe,* unchanged, as a temporary test: 14 lanes, walk and run behind the leader, five missions at 30 frames a second and five at 60, on `d57b6b21`. So 10 walks and 10 runs a lane.
- *`test_cover_run_interrupted`,* new here: an order comes with a grenade, a leg wound or a lost `COVER`, during a run behind the leader and during an ordinary first run. Also run on a master build (`b0294b8f`), five times.
- *Fight logs:* how every direct run ended, `b0294b8f` against `d57b6b21`. The ambush on the march (12 missions a side), the lethal ambush at 80 and 200 m (8 each) and four scenes of 24 against 24 (8 each). 2,634 runs on master, 2,574 on the branch, 334 of them behind the leader.

| Finding | Verdict | Evidence | What was done |
| --- | --- | --- | --- |
| **1.** A grenade puts bCombat's own move over an order the run was already braking for. A leg wound does the same with an order that comes with it | **True, on master too** for every direct run | Run 10 of 10 for the grenade and 10 of 10 for the wound, walk 0 of 10 each. Ordinary first runs on master 5 of 5 each. After the grenade he goes back to his formation. After the wound he limps on to the cover and holds there | Repaired |
| **2.** The same when the mission takes `COVER` from him while the run brakes for its order | **True, on master too** | Run 10 of 10: he is stopped and stands or rejoins. Walk 0 of 10. First runs on master 5 of 5 | Repaired with 1 |
| **3.** A new `doMove` within 2 m of the spot is not taken for an order | **True, shared with the walk** | 1.5 m beside the spot missed by the run 10 of 10 and by the walk 10 of 10, at 2.5 m by neither. An ordinary first run sees both, on master 5 of 5 | Written down |
| **4.** A plan that cannot be read for a moment ends the run as an order, and nothing stops him or calls him back | **True, but not seen to happen** | No such moment in the undisturbed lanes of the probe, in 0 of 334 runs behind a leader in fights, nor in the pair trials. Staged, the soldier walks on with nobody in charge of him | Repaired for a man who runs |
| **5.** The `doMove` is decided before the frame of the start and not looked at again | **True** | Staged: with the leader dead the `doMove` was given and lost, and the run was then given up as an order, 3 of 3. With an `ATTACK` in that frame it was given on top, 3 of 3. How often this happens in play was not counted | Repaired |
| **6.** A speed lock during the run leaves the old move alive, and he goes on to the cover when it is lifted | **True, shared with the walk** | Run 10 of 10, walk 10 of 10. An ordinary first run on master goes back to its formation, 5 of 5 | Written down |
| **7.** A plan made anew just before the start can change the stance, and the cover's record keeps the old one. The last step behind the cover is lost too | **True** | Staged: runs crouched, record says upright, 3 of 3. The lost step 3 of 3 | Repaired |

**Death of the leader** in the middle of the run, asked for by the reviewer as well: 10 of 10 arrived and held.

### What is repaired here

- **1 and 2,** `bcombat_fnc_hop_end`: the question for a new order is put whatever ended the run, not only after an ordinary brake. If there is one, bCombat lets go and gives no command. This is a change for every direct run, a few lines in one place.
- **4:** if the plan leads to the spot again when he has stopped, it was no order, and the walk takes him on. This does not delay a real order. A plan that has not shown yet has 20 frames as well as half a second, since Arma can take that long among houses. *What stays:* in the second or so before his first stride a run has no brake to wait for, so a plan lost there still ends it.
- **5,** `bcombat_fnc_cover_launch_ordered`: with a dead leader or under an `ATTACK` he runs without the `doMove`, as any other soldier in that state. If the `ATTACK` ends again at once, his leader's leaving can end the run, as it can for every [first run](#first-runs-given-up-with-no-order).
- **7,** `bcombat_fnc_hop_start`: writes the stance it will run in into the cover's record, and a new plan keeps the last step.

Each has a test that failed on `d57b6b21` in 3 of 3 repeats and passes now.

### How often it matters in a fight

- **An order standing when a run is broken off: 0 of 196.** That many of the logged runs ended by a wound or a lost permission (195 and 1), and none by a grenade. These scenes give no orders once the fight has begun, so this says only that nothing in Arma or bCombat brings the case about. It takes a mission script, Zeus or a player who gives an order in that moment. Then it was certain before the repair, not a matter of chance.
- **Findings 3 and 6** need a mission too: an order to a point beside the cover, or a speed or `PATH` lock given and lifted within the move.

### Repairs written down, not made

- **For 3:** once the plan has shown, remember the point it reports and compare with that, within about 0.1 m, instead of 2 m from the spot. The same 2 m stand in `bcombat_fnc_owner_move_intact` for the walk, and both should change together. First measure how far a reported plan moves by itself while a man walks. An order to exactly the same point stays invisible, and does no harm.
- **For 6:** when the task ends under a lock and the command still is bCombat's own `MOVE`, keep the record of that move. When the lock is lifted, withdraw the move if it can still be shown to be bCombat's, and otherwise leave it alone.

### First runs given up with no order

No scene above gives an order, yet ordinary first direct runs were given up as "order replaced": on master **65 of 1,724**, on the branch 60 of 1,693. Runs behind the leader: 0 of 334.

- **The plan the check stumbled over** was the squad's own waypoint in 59 of the 65.
- **The guess was that the leader leaves after his follower has begun.** It holds for part of them. On master, by what the leader did during the run (runs in which the man himself leads are left out):

| The leader, during the run | Given up |
| --- | ---: |
| got a `doMove` from bCombat | **17 of 82** |
| was stopped, or his hold changed | 11 of 122 |
| only made a direct run | 2 of 98 |
| did none of these | 25 of 854 |

- **So a leader who walks off ends every fifth of these runs.** 25 have another cause, which was not looked into. The branch has the same picture: 17 of 60, 7 of 121, 2 of 115, 28 of 863.
- **What it costs him:** he brakes and goes on in his squad, short of his cover.
- **The repair would be the one of this record:** a `doMove` of his own for every follower's first run, not only behind a leader who is on his way. It would also close the [gap](#a-gap-in-every-first-direct-run) above. *A branch of its own.*

### The tests

- **The clean-up of `test_cover_behind_leader` deleted nobody.** 18 soldiers and 9 groups stayed for the tests after it. Mended. The other new and changed tests do not do this.
- **Tightened as the review asked:** the run's own `doMove` and its mark are asserted, the order comes 0.6 s after the run's own start, a follower called back must be with his squad, a squad order must be carried out, the hold and its `STOP` are looked at while they stand and again after release, and the `ATTACK` is asserted by itself.
- **Not taken up:** the logger of `test_cover_followers` still notes only one first command for each task. The early engagement in `test_fire_pause_ownership`, a pause of 0.1 s, has a case of its own [on master](../research/suite_reliability.md#four-tests-back-on-the-client-shards) now.

## A second outside review, 26 December

A second reader went through the repairs above in the merge with master `81b32367`, again without running anything. Five findings, a table of what a false "order" would cost, and a probe. The first three were sized with the probe or a staged case before the repair, the fourth was staged, the fifth only read.

**Two names used below.** A run *ends as an order* when bCombat takes the change in his plan for a new order and lets go of him. It ends as *plan back* when such a change is taken back, because his plan leads to the spot again.

| Finding | Verdict | Evidence | What was done |
| --- | --- | --- | --- |
| **1.** A grenade comes while he brakes for a mission's `doStop`. The run ends as an order, but the claim on him stays until the task wakes, and the grenade's clean-up sends him back to his squad | **True, on master too** | The review's probe: the `STOP` was lost 10 of 10, on master 10 of 10 | Repaired: the claim goes in the frame the run ends |
| **2.** "Plan back" is decided without looking whether the plan is back. An `ATTACK` that begins while he brakes hides the plan, and the order is dropped | **True when staged** | The new test case fails before the repair in 2 of 2, both when he brakes for the order and when it comes last. In fights no run ended as "plan back" | Repaired: only `MOVE`, `LEADER PLANNED` and within 2 m of the spot take an order back |
| **3.** He is made a captive while he brakes for an order, and the order is forgotten. Another task that takes over does the same | **True, on master too** | The probe: 10 of 10 end as "not eligible" with the claim kept. When he is let go he is sent back to his squad and the `STOP` is lost. Master 10 of 10 | Repaired: an order he already brakes for stands, whatever ends the run |
| **4.** A run taken during a walk that ends before its task looks again is reported as "did not start", and the "order" is lost | **True, on master too** | ~~No harm when staged:~~ that held for a `doStop` alone, where the task ended at its next look all the same (`test_c3_hop_extensions`, case E7). With an `ATTACK` over the order it does harm | Left at first. Repaired after [the third reading](#a-third-reading-26-december) |
| **5.** With a plan made anew just before the start, the question whether he is in cover already is still put for the old stance | **True by reading** | Not staged | Repaired: the height comes from the run itself. No test of its own |

**The review's probe,** as a temporary test, five missions at 30 frames a second and five at 60. Four ordinary first runs a mission, each gets a `doStop` and something else 0.05 s after it was recognised:

| Then | Merge before this repair | Master `81b32367` |
| --- | --- | --- |
| nothing | `STOP` stands 10 of 10 | 10 of 10 |
| `COVER` taken from him | stands **10 of 10** | lost 10 of 10 |
| a grenade | lost 10 of 10 | lost 10 of 10 |
| made a captive, later let go | lost 10 of 10 | lost 10 of 10 |

- **So the first repair holds for a lost `COVER`,** and the grenade and captivity needed this one. The test of the first repair gave a `doMove`, and there it was enough. With a `doStop` it was not.
- **Now** `test_cover_run_interrupted` holds all of it, for a run behind the leader and for an ordinary first run. With a `doMove`: grenade, wound, lost `COVER`, another task. With a `doStop`: grenade, captivity, another task. And an `ATTACK` over the order, for a run behind the leader. The test puts the ordinary `MOVE` into the list of attack commands for that, since a real `ATTACK` cannot be timed.
- **What stays:** a `doStop` and captivity in the same frame. The run has not seen the order by then, and a captive is not asked.

- **A released run keeps its stance on record until the task wakes.** The record of the run (where to, that he runs, how he stands) stays after the claim has gone. If suppression renews his stance in that moment, it can ask for the one of the run once more. The task's clean-up takes it off. It was so before these repairs, and no lasting stance was found by reading. Not staged.

### Does the wider check take runs for orders that are none?

The first repair asks for a new order whatever ends the run. The review's worry: 65 of 1,724 first runs were [given up with no order](#first-runs-given-up-with-no-order), and the same mistake would now also cost a wounded man his limp to cover.

**Not seen: 0 of 278.** A throwaway logger wrote down how each run was meant to end, how it ended, and what the check said at that moment. Master `81b32367` against the merge `1f7c1188`, side by side: the lethal ambushes at 80 and 200 m (48 missions a side), the ambush on the march (12) and four scenes of 24 against 24 (32). No mission gives an order there, so none of the ends as an order answers one.

| Direct runs | Master | Merge |
| --- | ---: | ---: |
| All | 2,627 | 2,615 |
| Ended as an order | 70 | 78 |
| of these first runs with the leader not on his way | 68 of 1,726 | 77 of 1,690 |
| of these behind the leader | — | **0 of 282** |
| Ended as "plan back" | — | 0 |
| **Broken off without a finished brake,** so that only the merge asks | 129 | 149 |
| wounded | 97 | 99 |
| blocked | 25 | 37 |
| arrived, overshot, not started, may not reposition | 7 | 13 |
| **where the check saw an order** | **0** | **0** |

- **On master the logger put the same question** at those ends, which is why both sides count. With 0 of 278 the true share may still be about 1%.
- **Why it is so rare:** the check already runs every 0.08 s during the run, on master too. A run broken off by a wound can only be misread if the plan changed since the last look.
- **All 78 came by the way master has as well:** 62 when the run in progress was asked, 16 at the end of a finished brake (15 at the cover, 1 blocked).
- **So the check stays as it is.** Had the rate mattered, the narrow form would be to ask at a broken-off end only for a run behind the leader, or if he already braked for an order.
- **Wounded men:** `test_wounded_hop` passed 20 of 20 at 30 frames a second and 20 of 20 at 60 on the merge, and no run in it ended as an order.

### Whom the rule touches in a fight

**Far more men than this record said.** In the comparison below 263 runs were made behind a running leader in 40 fights, 6.6 a fight and 13% of the 2,022 first direct runs. The record said 1.75 men a fight.

- **Why the old count was low:** it went by the note "leader moving to cover" in the log. On master a man whose way is too long or crosses something low first has his plain run turned down for that reason, and then his run along a route because of the leader. Only the first reason is noted. 214 of the 263 are such runs along a route.
- **What this changes:** the gain and the cost reach more men than was said when the rule was adopted. What a single man gains or risks is unchanged.

### The fight comparison

Panel `5f01b72e`, master `81b32367` against the merge `1f7c1188` *before* the repair of this section: five pairs, ten missions a fight scene and side.

**How direct runs ended** in the fights at 60 and 30 frames a second, 40 missions a side, from the action records:

| | Master | Merge |
| --- | ---: | ---: |
| First direct runs with the leader not on his way | 1,639 | 1,759 |
| of these ended as an order | 52 | 46 |
| Later runs and last metres | 692 | 489 |
| of these ended as an order | 4 | 2 |
| **Runs behind the leader** | — | **263** |
| of these ended as an order | — | **0** |
| All ended as an order | 56 of 2,331 | 48 of 2,511 |
| Ended as "plan back" | — | 0 |

The 263 behind the leader ended so: 195 arrived, 5 more walked the last bit after that, 20 were blocked, 3 stalled, 15 were wounded, 18 died and 7 were still running at the end of the mission.

**The defenders of the village at 30 frames a second.** Alive at the end 0.255 on master and 0.161 with the merge, −0.094 [−0.164, −0.025]. It is the only interval of men alive that leaves out zero, and by the rule written before the run a reason to look.

- **The rule does not explain it.** The difference is about 23 men in the ten missions. The defenders made 19 runs behind a leader there, and 6 of those men died. Had the rule killed all six, 17 would remain.
- **Missions with more of these runs did not lose more defenders.** Over the ten the share alive even rises slightly with their number (correlation +0.18, at 60 frames +0.33).
- **The same scene at 60 frames** shows −0.008 [−0.182, +0.166] with 18 such runs. The earlier fights of this branch (master `b0294b8f` against `d57b6b21`, 60 frames, 8 missions a village scene and side) went the other way: ±0.00 and +0.13.
- **One thing to keep in mind:** of the defenders' 37 runs behind a leader in the village, at both rates, 11 ended with his death (30%), of their other direct runs there about a fifth. With 37 runs this can be chance.
- ~~It looks like chance.~~ The second comparison, `f46e5abc` on the repaired code, shows −0.08 [−0.15, −0.01] in the same scene, so two sets agree there. A third set of fights does not (+0.04 over its four scenes). What was then found and what stays open is [below](#do-the-leaders-pay-for-it).

## A third reading, 26 December

The same kind of reading, of the repairs of the second review only. It confirms four of them for the cases they name and asks for one more before the merge.

| Point | Verdict | Evidence | What was done |
| --- | --- | --- | --- |
| **1.** The second review's finding 4 does harm. A run taken *during a walk*, in the last metres or along a route, ends for an order before its task looks again. The task takes it for a run that never started and walks on. If an `ATTACK` covers the order by then, the walk goes on to the cover | **True, on master too.** The judgement above, no harm, was wrong | Staged with a follower told to go elsewhere, `test_c3_hop_extensions`, case E8: before the repair bCombat gave him a new move to the cover, 5 of 5 in the last metres and 8 of 8 along a route, and he went there or stood there instead of where he was told. Master 3 of 3 each. There bCombat still had its claim. Since the second repairs it had none | Repaired: only a run without a start time counts as "did not start" |
| **2.** His task is taken away while he brakes for an order, and his own plan is back in that moment. He gets his MOVE back before he is stopped | **True** | Staged, `test_cover_behind_leader`, case "plan away, task gone": the order of events was wrong in 5 of 5. No jump came of it: his longest move in one frame was 0.52 to 0.76 m, after the repair 0.76 m | Repaired: the old order of events |
| **3.** A plan without a point counts as an order at once | **True, a slip of the second repairs** | By reading. Not known whether Arma ever reports one | Taken back |
| **4.** A stance on record, and the changelog on captivity | **True** | By reading | [Written down](#a-second-outside-review-26-december), changelog corrected |

- **How E8 is staged:** a wrapper holds the task back until the run is over, and his `MOVE` is put into the list of attack commands. Neither can be had for a chosen moment in play. The case holds that no move, stop or lock of bCombat follows, that claim, speed and stance are gone and that he goes where he was told.
- **How often a run ends before its task looks again: 0 of 2,201 on this branch, 1 of 2,234 on master** (that man was dead). Counted in fights and ambushes, [below](#how-runs-end-on-the-repaired-code). So it takes a script that is held up for longer than usual, and an order in that moment. The repair closes it, but nothing in these scenes would have shown it.

### Do the leaders pay for it?

**The question came from two fight comparisons,** `5f01b72e` and `f46e5abc`, 80 missions a side together: a little more ground for the attackers, a few more defenders dead. Looked into by side, one thing stood out. *It was found by looking and not named beforehand.*

A squad leader is on his way to cover, and a follower of his decides to go to cover too. The leader was dead within 30 s:

| | Master | With the rule loosened | Difference, 95% by mission |
| --- | ---: | ---: | --- |
| Defenders | 0.285 of 214 | 0.431 of 216 | **+0.146 [+0.066, +0.222]** |
| Attackers | 0.052 of 329 | 0.030 of 332 | −0.022 [−0.054, +0.007] |

**Before the test of it.** *Written and committed before the end of the run that decides.* A third set of fights is running, master `0c51ad89` against `bbc1b65c`, the four scenes at 30 frames a second, 32 missions a side. The first line of the table is counted there in the same way, by the same script. It is confirmed if its interval lies wholly above zero in the new set alone. It is refuted if the difference is zero or below. Otherwise it stays open and all three sets are given together.

**The answer: open, by that rule.** In the new set alone the difference has the same sign and about two thirds of the size, and its interval holds zero.

| Leader dead within 30 s | Master | With the rule loosened | Difference, 95% by mission |
| --- | ---: | ---: | --- |
| **Defenders, third set alone** | 0.253 of 91 | 0.352 of 88 | **+0.100 [−0.024, +0.215]** |
| Attackers, third set alone | 0.028 of 107 | 0.084 of 107 | +0.056 [−0.006, +0.115] |
| Defenders, all three sets | 0.275 of 305 | 0.408 of 304 | +0.132 [+0.066, +0.200] |
| Attackers, all three sets | 0.046 of 436 | 0.043 of 439 | −0.003 [−0.029, +0.026] |

- **The line of all three sets flatters the finding.** It holds the two sets in which it was noticed. The third set alone is the fair one.
- **The followers themselves pay nothing that can be seen.** Dead within 30 s of their own start, all three sets: defenders 0.348 on master, 0.324 with the rule loosened (−0.024 [−0.087, +0.041]), attackers 0.086 and 0.070 (−0.016 [−0.050, +0.018]).
- **No cause was found.** Looked at in the first two sets: at the start of the leader's move the groups are alike in distance, stance, wounds and men alive. The extra deaths begin early (dead after 5 s 0.075 and 0.130, after 10 s 0.145 and 0.236). A defending leader also reaches his cover less often, 0.64 instead of 0.71, and after 6.9 instead of 5.9 s. His men fire as much as before. *A guess, tested [below](#the-deciding-set) and not borne out:* on master the follower who still walks and stands about draws fire that now falls on the leader.
- **A narrow remedy** would be to keep the old rule for a squad that stands in contact. Not built, not tried.

#### The deciding set

*Written and committed before its first mission.* Master `ec034d05` against `0d7d5ec2`, the four scenes at 30 frames a second, 96 missions a side, run once and counted once at its end, by the same script. The same rule for this set alone: confirmed if the defenders' interval lies wholly above zero, refuted if the difference is zero or below, otherwise open.

**What the answer will mean for the default, as a recommendation.** *Refuted:* the rule stays loosened. *Open:* the repairs are merged and the rule goes back to the walk, unless the upper end of the interval is below +0.10. A possible loss of leaders then weighs more than a gain that no whole fight has shown. *Confirmed:* the same, and a narrower rule would be a piece of work of its own.

**In the same data, the guess about the cause.** Hits on the leader and on his follower in the first 10 s after the leader starts, with the shots aimed at each and the near misses beside them. The guess is borne out if defending leaders are hit more and their followers less, both intervals without zero. The records hold a man's hits in full, but at most one near miss in 2 s and one burst of a shooter in 1.2 s.

**The answer: open.** 192 missions, run in three parts and counted once after the last, none failed, no script error.

| Leader dead within 30 s | Master | With the rule loosened | Difference, 95% by mission |
| --- | ---: | ---: | --- |
| **Defenders, deciding set alone** | 0.378 of 246 | 0.395 of 266 | **+0.017 [−0.064, +0.100]** |
| Attackers, deciding set alone | 0.058 of 309 | 0.073 of 330 | +0.014 [−0.024, +0.055] |
| Defenders, third and deciding set | 0.344 of 337 | 0.384 of 354 | +0.040 [−0.033, +0.109] |

- **The effect is much smaller than it looked,** if there is one: +0.146 where it was noticed, +0.100 in the third set, +0.017 here.
- **The recommendation written above stands on its edge.** The rule stays loosened if the upper end is below +0.10. The script gave +0.0996, and that is chance in the drawing: 50,000 draws give +0.1001, and of 20 other seeds 6 end below +0.10. So the condition decides nothing, and it is not counted as met.
- **One thing keeps the question alive.** *Not named beforehand:* leaders who start in the first 20 s of the fight. Here 0.339 and 0.437 (+0.098 [−0.003, +0.194]), in the third and the deciding set together 0.313 and 0.429 (+0.115 [+0.035, +0.197]). Later in the fight it is the other way round (−0.170 [−0.321, −0.012] here), with few men. A split into two halves gives chance two more places to show.
- **Missions with lost time change little.** 13 of the 192 are left out of the benchmark's own report for that. Without them +0.024 [−0.062, +0.110].

**The guess about the cause is not borne out.** First 10 s after the leader starts, deciding set:

| | Hits, master and loosened | Difference | Bursts aimed at him | Near misses |
| --- | ---: | --- | --- | --- |
| Defending leader | 0.76, 0.87 | +0.11 [−0.08, +0.31] | +0.35 [−0.25, +0.96] | −0.02 [−0.24, +0.19] |
| His follower | 0.82, 0.80 | −0.02 [−0.16, +0.11] | +0.06 [−0.33, +0.46] | −0.05 [−0.20, +0.09] |
| Attacking leader | 0.18, 0.21 | +0.03 [−0.05, +0.11] | −0.27 [−0.59, +0.01] | −0.11 [−0.32, +0.10] |
| His follower | 0.25, 0.25 | 0.00 [−0.10, +0.09] | −0.15 [−0.43, +0.14] | −0.12 [−0.29, +0.04] |

No fire is seen to move from the follower to the leader. "Aimed at him" goes by the target Arma had assigned to the shooter.

**What the followers win, looked at again in this set:**

- **In cover sooner: yes.** Attackers after 5.91 instead of 6.96 s (−1.05 [−1.54, −0.54]). Defenders reach cover in 0.74 instead of 0.68 of the runs (+0.05 [−0.01, +0.12]), not sooner.
- **Hit less: no.** Attackers 0.37 hits a man against 0.35 on master (+0.02 [−0.10, +0.15]). The smaller number of the first two comparisons [below](#what-becomes-of-the-men-by-side) did not come again.
- **The fight as a whole:** defenders alive +0.02 [−0.03, +0.07], attackers −0.02 [−0.09, +0.05], ground −2.3 m [−8.3, +3.7].
- **Runs behind a leader:** 599, none ended as an order.

**What this leaves for the default.** *A judgement after the fact, not a result of the rule above.* The gain that is certain is about a second to cover. The possible cost is up to 10 of 100 defending leaders, and more than that at the start of a fight. By the reason given beforehand that speaks for merging the repairs with the rule set back to the walk (`bcombat_cover_behind_leader = false`). It is a close call, and leaving it on is defensible too.

**With the rule set back, nothing else changed,** the full suite gave 121 of 123, no script error, `test_hc_locality` passed. One failure is the test's own: `test_cover_run_interrupted` counts on the default and would have to set the variable itself. The other is the ["duoCover" race](#checks), mended since.

### Does the fight shift toward the attackers?

**No.** The two comparisons suggest it, the third set and this branch's earlier fights point the other way, and [the deciding set](#the-deciding-set) shows nothing either.

| | Defenders alive | Attackers alive | Ground gained, m |
| --- | --- | --- | --- |
| `5f01b72e` and `f46e5abc`, 80 missions a side | −0.037 [−0.083, +0.008] | +0.025 [−0.042, +0.092] | +5.0 [−1.4, +11.6] |
| Third set, 32 a side | +0.044 [−0.047, +0.139] | −0.064 [−0.183, +0.050] | −3.2 [−14.5, +7.8] |
| All three, 112 a side | −0.014 [−0.056, +0.031] | 0.000 [−0.055, +0.058] | +2.7 [−3.1, +8.2] |
| Earlier logged fights, 60 frames, 32 a side, mean of four scenes | +0.06 | −0.04 | −2.9 |

The first row counts every fight scene at both frame rates with equal weight for each mission. The two comparisons share the build of the rule only in part: the first ran before the second repairs, the second after them. The last row is `81b32367` against `1f7c1188`, means only.

### What becomes of the men, by side

**The same choice of men on both sides:** a run to cover whose maker's leader was on a move to cover at his first step. On master those are the men who had to walk first, and some whose way was not clear anyway. Both comparisons together, within 30 s:

| | Attackers, master (358) | Attackers, loosened (358) | Defenders, master (299) | Defenders, loosened (314) |
| --- | ---: | ---: | ---: | ---: |
| Hit at all | 0.26 | 0.20 | 0.57 | 0.55 |
| Hits a man | 0.41 | **0.27** | 1.14 | 1.11 |
| Dead | 0.09 | 0.08 | 0.34 | 0.30 |
| Reached cover | 0.86 | 0.84 | 0.66 | 0.74 |
| Seconds to cover | 6.72 | **6.13** | 7.54 | 8.01 |

- **Attackers** were hit less here, ~~a gain~~ but [not in the deciding set](#the-deciding-set) (−0.13 [−0.25, −0.02] a man) and there sooner (−0.59 s [−0.96, −0.25]). **Defenders** may reach cover more often (+0.08 [0.00, +0.16]). Their hits and deaths do not differ clearly (dead −0.04 [−0.12, +0.04]). Several measures were compared, so one or two of these can be chance.
- **How the 528 runs behind a leader ended:**

| | Runs | Arrived | Blocked or stalled | Wounded | Dead | Other |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Attackers | 290 | 231 | 29 | 11 | 10 | 9 |
| Defenders | 238 | 172 | 23 | 18 | 25 | 0 |

- **None ended as an order.** Of the other direct runs of both sides 120 of 4,882 did on master and 110 of 4,313 with the rule loosened, attackers and defenders together.
- **The reach holds:** 263 of 2,022 first direct runs in `5f01b72e` (13%), 265 of 1,879 in `f46e5abc` (14%).

### How runs end on the repaired code

The logger of the [first count](#does-the-wider-check-take-runs-for-orders-that-are-none), now on master `0c51ad89` against `bbc1b65c`: 36 ambushes and 32 fights at 30 frames a second on each side. No mission gives an order.

| Direct runs | Master | Repaired |
| --- | ---: | ---: |
| First, leader not on his way | 1,532 | 1,476 |
| of these ended as an order | 58 | 47 |
| Later runs and last metres | 681 | 455 |
| of these ended as an order | 1 | 2 |
| **Behind the leader** | — | **249** |
| of these ended as an order | — | **0** |
| Ended as "plan back" | — | 0 |
| Broken off without a finished brake | 117 | 108 |
| **of these ended as an order** | 0 | **0** |
| **Ended as an order under an `ATTACK`** | **0 of 59** | **0 of 49** |

- **At one of the 108 the check would have seen an order:** a run whose task had ended ("cover ended"). There it is left out on purpose, so nothing was read as an order.
- **With the count before the repairs** that is 0 of 278 and 0 of 108 broken-off runs.
- **"New order before launch"** turned a man down before his first step 8 times on master and 16 times here. In the deciding set it was the other way round, 25 and 12. That is counted in the fights at 30 frames a second of `f46e5abc` and the third set, about 3,800 cover moves a side. [Why](#checks).


## What the branch changes under `tools/`

- **`run_tests.py`:** three weights, for the two new tests (one raised again after the second review) and for `test_cover_followers`, which now runs twice as long.
- **`shard_plan.json`:** written anew by `shard-plan --write` after the merge, because the self-test refuses a plan without the new tests.
- **`test_fire_pause_ownership` and `test_leaderless_motion` are master's.** Both failed at the 900 frames a second of a server with a client, on master as well (35 of 40 for the first). The branch had mended each with a wait of its own. Master has since [mended them itself](../research/suite_reliability.md#four-tests-back-on-the-client-shards), and the branch's waits were dropped in the merges.

## Not confirmed

- All engine facts above are from VR on 2.22. No terrain and no real mission was tried.
- `doMove`, `doStop` and `doFollow` given on the server do nothing to a soldier owned by a client. The probe sent them to the client. What a mission sees that does not was not looked into.
- A player as leader is outside the rule and the prototype.
- An `ATTACK` that begins or ends in the middle of a run behind the leader was not staged. The test holds the start of such a run and the check on its own.
- Nobody has watched it in play.

## Checks

**The tree that would merge.** Master `1f41653c` is merged in, with the [task's own end for a silent run](hop_wait_deadline.md). Such an end goes through the same check for an order as every other end of a run, and an order releases the claim there too. That record leaves open that a `doFollow` in the last 3 m of a run that ends a walk is not seen. Nothing here changes that.

**With the steadied test,** on `d91799b0` (master `ea88280b` merged in, the mod's code unchanged since `995ac348`): `hemtt check`, `hemtt build --no-bin`, the self-test and the eight `tools/test_*.py` passed. The full suite with a client ran twice, 122 of 123 and then **123 of 123**, no script error, `test_hc_locality` passed both times. The five tests that share the changed fixture passed 10 of 10 each. The one failure was `test_moving_start`, a man 0.33 m beside the checked ground where 0.3 m is allowed. Repeated alone it passed 78 of 80 here and 77 of 80 on master.

**Before that:**

| Check, on `995ac348` | Result |
| --- | --- |
| `hemtt check`, `hemtt build --no-bin`, the eight `tools/test_*.py` | Clean, all passed. One of the eight fails while the machine is swapping, see below |
| Self-test | Passed on a quiet machine |
| Full suite with a client, twice | 122 of 123, then **123 of 123. No script error and `test_hc_locality` passed both times** |
| `test_hop_silent_handler`, `test_cover_launch`, `test_cover_launch_waypoints`, `test_cover_followers`, `test_cover_behind_leader`, `test_cover_run_interrupted`, `test_c3_hop_extensions`, `test_c3_hop_guards`, `test_c3_direct_hop`, `test_leaderless_cover`, `test_leaderless_motion`, `test_upright_start`, `test_grenade_evade`, `test_steady_travel`, `test_wounded_hop`, and with a client `test_hc_cover_launch`, `test_hc_cover_convention` and `test_hc_steady_travel`, ten times each | 10 of 10 each |
| `test_moving_start`, ten times | 9 of 10: 0.36 m beside the checked ground where 0.3 m is allowed, [known from master](hop_wait_deadline.md#verification) |

- **The one failure of the first suite** was `test_attack_cover`, case K3: the engine held a man's move under an `ATTACK`, in a mission that stood still for 0.7 s. Repeated with the tests before it, it passed 16 of 16 here and 16 of 16 on master.
- **`test_edge_response`, case "ordered",** fails now and then on both builds: 3 of 60 here, 2 of 60 on master, in the same way.
- **`test_harness_scheduler.py`** failed 9 of 15 times while Arma servers had more than 10 GiB in swap, on master as well. One of its tests uses a made-up machine but reads the real one's swap.

**A man refused at the start because his leader has left.** `test_cover_launch_waypoints`, case "duoCover", failed now and then: one of two followers never started, refused as *new order before launch*. 1 of 80 missions on master, 14 of 260 here, 3 of 120 here with the rule off.

- **What happens:** the leader's `doMove` changes his follower's plan. If the follower's own start is still waiting for its turn, 0.2 to 0.4 s, it takes that for an order. Forced in a throwaway copy, by holding the follower back until his leader had left, it failed 10 of 10.
- **It was the test's race.** The mod has a leader wait up to 0.25 s for followers who have a cover task when his own begins (`bcombat_fnc_cover_wait_followers`). The test gave the follower his task after that wait and then let the leader go after a fixed 0.2 s. Now the leader goes when the follower has left. The follower's start and his leaving are still asserted.
- **Shown:** 0 failures of this case in 240 missions, 120 with the rule on and 120 with it off.
- **The gap in the mod is real, small and on master too:** a follower who gets his task in the moment between his leader's wait and his leader's start. In the deciding set his leader's leaving can explain 3 of 25 refusals on master and 2 of 12 here, 5 of 13,677 cover moves. Four of the five men were on another cover move within 10 s. What the other refusals come from was not looked into.
- **Not repaired in the mod.** Letting such a change of plan pass is no few lines: it reads the same as a mission's `doMove` to the squad's waypoint, and an [earlier study](cover_policy.md#a-change-after-the-engine-replans) lost real orders that way.
- **The branch does not make refusals more frequent in fights.** Before the deciding set it looked so, 16 against 8. There it was 12 against 25, and in all these sets 28 against 33.

**Another failure of the same test, rare:** "opening pending plan", 2 of about 700 missions. He moved 1.01 m in the one frame between plan and start, and the mod refuses a plan that far behind. It was there before and was left.

**After the second review.** *Earlier revisions from here on.* The code under `addons/` is the same from `63e88601` on. One test and this record changed after it. Master `81b32367` is merged in.

| Check | Revision | Result |
| --- | --- | --- |
| `hemtt check`, self-test | `7e092117` | Clean, passed |
| `hemtt build --no-bin`, the eight `tools/test_*.py` | `63e88601` | Clean, all passed |
| Full suite with a client | `7e092117` | **122 of 122, no script error, `test_hc_locality` passed** |
| `test_cover_behind_leader`, `test_cover_run_interrupted`, `test_c3_hop_extensions`, `test_c3_hop_guards`, `test_cover_followers`, `test_cover_launch`, `test_cover_launch_waypoints`, `test_moving_start`, `test_upright_start`, `test_leaderless_cover`, `test_leaderless_motion`, `test_grenade_evade`, `test_steady_travel`, `test_wounded_hop`, and with a client `test_hc_cover_convention` and `test_hc_cover_launch`, ten times each | `7e092117` | 10 of 10 each |

- **The first full suite,** on `63e88601`, failed in one test: `test_cover_behind_leader` looked for the task's log entry in the frame bCombat let go. The entry now comes a moment later, when the task wakes. The test waits up to 0.5 s for it.
- **The lanes of `test_cover_run_interrupted` start 0.2 s apart.** With some 17 cover tasks started in one frame, the scripts wait for each other. In about 5 of 90 lanes the leader had then left before his follower's run began, the follower's plan had changed, and his start was refused as "new order before launch". This can happen in play as well when a whole squad is shot at in one moment. It was not counted there.
- **No fight comparison was run on the repaired code.** The one above is of the merge before it. The repair has little to act on there. In the logged runs above one man braking for an order had his run end otherwise, and he was dead. What does change is that after an end as an order the claim goes at once and not when the task wakes a moment later.

**After the first review.** The code under `addons/` was the same from `7fe516f0` to the merge. One test and the records changed after it.

| Check | Revision | Result |
| --- | --- | --- |
| `hemtt check`, `hemtt build --no-bin`, self-test, the eight `tools/test_*.py` | `7fe516f0` | Clean, all passed |
| Full suite with a client | `7fe516f0` | **121 of 121, no script error, `test_hc_locality` passed** |
| `test_cover_behind_leader`, twenty times | the commit after it | 20 of 20 |
| `test_cover_run_interrupted`, `test_c3_hop_guards`, `test_cover_followers`, `test_cover_launch`, `test_cover_launch_waypoints`, `test_moving_start`, `test_upright_start`, `test_leaderless_cover`, `test_leaderless_motion`, `test_grenade_evade`, `test_steady_travel`, and with a client `test_hc_cover_convention` and `test_hc_cover_launch`, ten times each | `7fe516f0` | 10 of 10 each |

- **On the way there** `test_cover_behind_leader` failed 2 of 10 on `7fe516f0`: it looked for the run a moment too late, when the leader's leaving had already ended it. The test now notes the run in its first frame.
- **The benchmarks were not repeated** after the repairs. The panel and the pair trials ran on `b9ae6aea`. The repairs act where an order, a dead leader or an `ATTACK` meets the run, or a plan is made anew. The panel's scene gives no orders and nobody dies in it. How often the other two happen there was not counted.
- **Before the review** the full suite had passed 120 of 120 on `b9ae6aea`, and before the merge 118 of 118 on `24b7223e`.

**One failure from before the merge is not explained:** `test_initiative_guards` failed once in 40 repeats: under a `HOLD` waypoint the soldier fired suppressively on his own initiative. It is the only failure among 233 recorded runs of that test. Another 40 on master `982c8bca` in the same evening all passed. The variable was off, and the test does not touch what the branch changes.
