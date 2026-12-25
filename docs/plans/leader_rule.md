# Letting a follower run while his leader runs to cover

[Decision roadmap](../decision_roadmap.md) · [Where the rule comes from](moving_start_build.md#why-a-man-whose-leader-runs-to-cover-gets-no-first-hop) · [Probes](../research/probes/leader_rule/README.md)

**Status:** the rule is loosened on `claude/leader_rule`, [on the maintainer's word](#adopted-26-december), and on by default (script variable `bcombat_cover_behind_leader`). Not merged into `master`. Sections 1 to 3 are the investigation that led to it, on `982c8bca`.

**The rule, as it was:** bCombat can steer a soldier's first metres to cover itself (a *direct run*, in the code a *hop*). A follower whose leader is running to cover at that moment did not get one. He got an ordinary `doMove` and walked first.

## In short

- **Now he runs at once.** He gets a `doMove` of his own to the spot in the frame his direct run starts, and the run is given up as soon as his plan is no longer that one. It takes both. In the text below this is *the prototype*.
- **The change of plan cannot be told safely from an order.** The order reading that came with the order repair never mistakes it, but it misses 425 of 814 real orders. The `doMove` gets round the question: a man with a plan of his own keeps it when his leader leaves.
- **With the `doMove`, neither mistake was seen.** The leader's leaving was taken for an order in 0 of 380 runs. Of 811 real orders to the man or to all his squad, 0 were missed.
- **One kind of order it does not see:** an edit of the squad's waypoint during the run, 144 of 144 missed. The walk does not see it either, and afterwards he follows the edited route in both cases. The maintainer accepts it.
- **What it wins:** in the pair trials on a waypoint followers are 2 m nearer after 1.1 to 1.4 s instead of 2.1 to 2.2 s, and sheltered 1.1 to 1.2 s sooner. Both men reached shelter in 288 of 288 squads. In the ambush, 2 m nearer 0.8 s sooner [0.58 to 1.09].
- **What it does not show:** fewer hits. In the ambush 1.54 against 1.83 in 20 s, −0.29 [−0.75 to +0.16]. Every guard of that panel was undecided, none on the bad side.
- **What it costs:** a man on a direct run lets go of it later after an order, mostly by nothing, in 16 of 87 runs by more than half a second and at worst 0.9 s. A walk takes up to 0.4 s. [In one place](#what-the-default-costs).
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

**The orders:** `doMove` to another place, to the leader's own spot and to the squad's waypoint, `commandMove`, `doStop`, `doFollow`, `doStop` then `doFollow`, a `doMove` to the whole squad, and `forceSpeed 0`. Own plan answered within 0.1 s, and within 0.53 s for a call back or a squad order in the run's first half second. The 95 lanes with `forceSpeed 0` were judged by the probe's own look at the speed. In the mod the cover task does that, for every direct run, and `test_cover_behind_leader` holds it.

- **Why the reading misses them:** it names a plan to the squad's waypoint "route". That is the plan change, and also a mission's `doMove` to that waypoint (47 of 47 missed). It does not see `doFollow` (96 of 96), a stop followed by one (96 of 96) or `forceSpeed 0` (96 of 96), because Arma plans nothing for a man whose MOVE is off, and a speed is not part of it.
- **So neither the reading nor any excuse for the plan change can go into `bcombat_fnc_hop_order_replaced`.**

**The squad's waypoint, added or moved,** is the order the prototype does not see: 144 of 144 with the leader leaving, 72 of 72 with him staying. It gives the *follower* nothing, his plan stays his own. In the pair trials the waypoint was moved 0.3 s after the shots, 24 pairs an arm. Followers went on to their cover in 24 of 24 with the rule and in 24 of 24 with the prototype. Both groups were back in formation at 45 s and had gained the same 20 and 21 m on the edited waypoint.

## 2. What the run needs, and the pair trials

**The prototype** has three small parts:

- [`_runHop`](../../addons/main/lib/task.sqf) lets the run start where the rule would refuse it, through `bcombat_fnc_cover_launch_ordered`: the ordinary launch, then the `doMove` the walk would begin with, in the same frame.
- The run carries the spot of that `doMove`.
- [`bcombat_fnc_hop_order_replaced`](../../addons/main/lib/predicates.sqf) has a branch for such a run. It is given up on a `STOP`, when the plan was on the spot and no longer is, when a `MOVE` leads elsewhere, or when the plan has not reached the spot after half a second. An engine `ATTACK` over it is no order, as with every direct run.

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
- **It will not show in a whole fight.** The earlier count puts the case at 2% of first orders in 24 against 24, 1.75 men a fight. The gain is in ambushes, where a squad is shot at together.

## The costs that were looked for

| Cost | Found |
| --- | --- |
| The follower's run given up midway | 0 of 320 in the pair trials, 0 of 169 men in the ambush by "order replaced" |
| A pair that does not both reach shelter | None: 288 of 288 squads, with the rule 287 of 288 |
| A real order missed | None of 811, except edits of the squad's waypoint, which the walk misses too |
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

**In a fight** nothing is shown to be lost, and hits are undecided. The [ambush panel](#the-ambush-panel), before the merge: followers hit −0.29 [−0.75, +0.16], leaders −0.05 [−0.63, +0.56], men lost a squad +0.06 [−0.06, +0.17]. For that he is 2 m nearer 0.80 s sooner [0.58 to 1.09].

**Whom it touches:** 2% of first orders in 24 against 24, 1.75 men a fight. In an ambush of a squad on the move about one man a squad.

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

The same `doMove` at the start would close it for every first direct run. That is a wider change than this one: it touches all first runs, not 2% of them. *A separate decision. Not tried.*

**A second reason to look at it, seen in passing:** in the second set of logged missions above, 6 first direct runs that did not start behind a leader ended as "order replaced", though the scene gives no order. The likely cause is a leader who leaves *after* his follower has begun. That was not checked. Master has the same code there.

A second, smaller one: when `hop_start` checks a stale route again it drops the plan's `"screen"` entry, so such a run lacks its last step behind the cover. Read in the code, not measured.

## What the branch changes under `tools/`

- **`run_tests.py`:** two weights, for the new test and for `test_cover_followers`, which now runs twice as long.
- **`shard_plan.json`:** written anew by `shard-plan --write` after the merge, because the self-test refuses a plan without the new test.
- **`test_fire_pause_ownership`: one wait added,** before the merge. Master has since kept the test off missions with a client (`HC_NEVER`), and the wait stays. The new plan had moved this test from a server at 30 frames a second to one with a client, which runs at about 930. There it failed in the first full suite and then in 30 of 40 repeats together with its neighbours. **It is neither the prototype nor the branch:** master `982c8bca` with the same missions failed 35 of 40. Alone it passed 20 of 20.
  - *The cause:* Arma plans a `doMove` some 10 to 20 ms after it was given. At 930 frames a second the test begins its next engagement 1 to 2 ms after the order. `bcombat_fnc_order_reading` cannot yet say where the order leads, so the fire task takes its pause and gives it up at its next look, 0.1 s later. The test calls any pause a failure.
  - *The mend:* it waits until the order is planned, which is what "the Move still stands" meant. 40 of 40 passed.
  - *In play* it is a pause of 0.1 s for a man who is ordered away and engages within the same 20 ms. Left as it is.

- **`test_leaderless_motion` is master's.** The branch had mended the same unsteadiness with a wait of its own, which was dropped in the merge.

## Not confirmed

- All engine facts above are from VR on 2.22. No terrain and no real mission was tried.
- `doMove`, `doStop` and `doFollow` given on the server do nothing to a soldier owned by a client. The probe sent them to the client. What a mission sees that does not was not looked into.
- A player as leader is outside the rule and the prototype.
- A leader killed in the middle of his follower's run was not staged. It happens in the ambush, where 60% of these leaders are dead after 20 s, and no run there was given up as an order.
- Nobody has watched it in play.

## Checks

The code under `addons/` is the same from `2bb1d0df` on. Later commits change texts and records.

| Check | Revision | Result |
| --- | --- | --- |
| `hemtt check`, `hemtt build --no-bin` | `2bb1d0df` | Clean |
| Self-test, the eight `tools/test_*.py` | `b9ae6aea` | All passed |
| Full suite with a client | `b9ae6aea` | **120 of 120, no script error, `test_hc_locality` passed** |
| `test_cover_followers`, `test_cover_behind_leader`, `test_c3_hop_guards`, `test_fire_pause_ownership`, `test_cover_launch`, `test_cover_launch_waypoints`, `test_moving_start`, and `test_hc_cover_convention` with a client, ten times each | `2bb1d0df` | 10 of 10 each |

Before the merge the full suite had passed 118 of 118 on `24b7223e`.

**One failure from before the merge is not explained:** `test_initiative_guards` failed once in 40 repeats: under a `HOLD` waypoint the soldier fired suppressively on his own initiative. It is the only failure among 233 recorded runs of that test. Another 40 on master `982c8bca` in the same evening all passed. The variable was off, and the test does not touch what the branch changes.
