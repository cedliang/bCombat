# A follower's direct run while his leader runs to cover

Findings and decision: [the record](../../../plans/leader_rule.md). The rule was loosened on 26 December, so what is called the prototype here is the mod's default now. Load the [testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md) first. Every run takes its turn in the [host's queue](../../../../.agents/skills/arma-queue/SKILL.md). Raw logs stay in `.hemttout/`. Nothing under `addons/` is changed by a probe.

| Files | Question | Build |
| --- | --- | --- |
| [orders.sqf](orders.sqf), [orders.py](orders.py), [orders.sh](orders.sh) | What does a follower's plan show when his leader leaves for cover, and what when a real order comes in the same moment? Which check tells them apart? | `982c8bca` (master) |
| [pairs.sqf](pairs.sqf), [pairs.py](pairs.py), [pairs.sh](pairs.sh) | The pair trials of the [cover policy study](../../cover_policy.md): do both men reach shelter, how soon, and what becomes of them afterwards? | `b44476a9`, `a86cdf2b` for the waypoint edit, `b9ae6aea` for the orders again |
| [ambush_arms.sqf](ambush_arms.sqf), [ambush_arms.py](ambush_arms.py) | The ambush of a walking squad, rule and prototype side by side in every mission | `bb602edb` |

The first two use the lane runner of the [moving start](../moving_start/README.md), the third its fight.

**On a build since the [adoption of the body line](../../../plans/body_adoption.md)** the scripts run as they are. `LR_dev` and `bcombat_dev_body` then set a name that nothing reads. On the builds before it they are needed.

## Orders

Each lane is a pair on level ground. The follower makes a direct run to a spot of his own while his leader stays, runs directly or walks to cover, and the mission gives him an order or none. The run goes on whatever the checks say, so every check is read to the end. The head of [orders.sqf](orders.sqf) names the cases and the four checks.

```sh
sh docs/research/probes/leader_rule/orders.sh 982c8bca OUT
python3 -I docs/research/probes/leader_rule/orders.py OUT/*/*.rpt
```

48 missions, 4,032 lanes, of which 13 did not start. With `--misses` the reader lists the lanes in which a check missed the order.

**A trap for other probes:** `doMove`, `doStop` and `doFollow` given on the server do nothing to a soldier owned by a Headless Client. The lanes on the client send them with `remoteExec`. `setWaypointPosition` works from the server.

## Pair trials

Three arms: `rule` is master as it was (`bcombat_cover_behind_leader` false), `own` the prototype (true), `bare` the rule taken out with nothing in its place. The arm `bare` compiles `task.sqf` once more without the line of the rule, and the mission fails if the line is not found.

```sh
sh docs/research/probes/leader_rule/pairs.sh b44476a9 OUT
python3 -I docs/research/probes/leader_rule/pairs.py OUT
```

`pairs.sh` runs 88 missions: 66 with no order, 16 with an order 0.3 s after the shots, 6 on a Headless Client. All 88 passed. The panel was stopped once by accident, in the 30 frames a second half. Every cell that had not finished was run again from its start, and nothing of a broken cell was kept. The four missions with an edited waypoint were run by hand, one for each arm and frame rate, at `a86cdf2b`:

```sh
python3 docs/research/probes/moving_start/start/run.py docs/research/probes/leader_rule/pairs.sqf 1 --fps 60 --ref a86cdf2b \
  --set "LR_arm='own';LR_dev=true;LR_scene='march';LR_size=2;LR_event='waypoint';" --out OUT/waypoint-own
```

The 16 missions with an order were run again on the merged build, `b9ae6aea`, one for each order, arm and frame rate: the inner loop over `event` in [pairs.sh](pairs.sh). All 16 passed.

## Ambush

```sh
python3 docs/research/probes/moving_start/fights/run.py 12 --kind cover --range 80 --fps 60 --first 12000 --mood AWARE --ref bb602edb \
  --extra docs/research/probes/leader_rule/ambush_arms.sqf --out OUT
python3 docs/research/probes/moving_start/fights/run.py 12 --kind cover --range 80 --fps 30 --first 12012 --mood AWARE --ref bb602edb \
  --extra docs/research/probes/leader_rule/ambush_arms.sqf --out OUT
python3 -I docs/research/probes/leader_rule/ambush_arms.py OUT
```

The question is put to the mod at the moment the rule would answer, in both arms, so the same men are compared. The question and the stop rule were [written before the first run](../../../plans/leader_rule.md#before-the-ambush-panel).

24 missions, run once. The record keeps to that rule: no second panel.
