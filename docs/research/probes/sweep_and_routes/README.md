# Maintenance sweep and route answers

Findings: [the sweep](../../maintenance_sweep.md) · [route answers](../../../plans/route_answers.md) · [a squad whose leader has just died](../../leaderless_squad.md) · [the turn before a hop](../../hop_turn_load.md)

Use the [seeded Linux test environment](../../../../.agents/skills/bcombat-testing/SKILL.md). Every probe goes into a disposable worktree, never into the checkout you work in:

```sh
git worktree add --detach tmp/sweep 00bf89f
```

## How long a sweep takes and what waits for it

[sweep.sqf](sweep.sqf) wraps bCombat's own functions while a team fight runs and logs `[SW]` lines. Nothing under `addons/` changes. Its header explains the lines and how it knows that a soldier is due.

```sh
python3 -I docs/research/probes/sweep_and_routes/prepare_sweep.py tmp/sweep
cd tmp/sweep
python3 tools/run_tests.py ab --base 00bf89f --head 00bf89f -k bench_teamfight \
  --scenario broken_ground_24v24_w,broken_ground_24v24_minimal_w --repeat 2 -j 4 --fresh-missions --idle-fps 30
python3 -I ../../docs/research/probes/sweep_and_routes/sweep_report.py .hemttout/test/ab/ab1-...
```

Both arms are the same build, so they give four missions a scenario. `_minimal_w` is the same fight with a lighter observer. The observer shares the scheduler with the sweep, so compare the two before trusting a length.

**On a Headless Client.** [sweep_client.sqf](sweep_client.sqf) runs one such fight a mission with all 48 soldiers on the client. Read the saved log with the same report:

```sh
python3 -I docs/research/probes/sweep_and_routes/prepare_sweep.py tmp/sweep_client client      # its own worktree
python3 tools/run_tests.py -j 1 --hc -k test_cm_sweep --timeout 900 --save-log sweep_client.rpt
```

## How long a planner takes and what a walk gets

[routes.sqf](routes.sqf) asks for 120 walks a scene, as the task under fire asks. [scheduled_ask.sqf](scheduled_ask.sqf) shows how a scheduled script loses an answer, with engine commands alone. Both run on the server, or on the Headless Client with `--hc`.

```sh
python3 -I docs/research/probes/sweep_and_routes/prepare_routes.py tmp/routes_base 00bf89f
python3 -I docs/research/probes/sweep_and_routes/prepare_routes.py tmp/routes_head 7c59f46
hemtt build --no-bin                                      # in each checkout
python3 tools/run_tests.py --no-build -j 1 -k test_cm_routes --idle-fps 30 --save-log routes.rpt
grep '\[CM\]' routes.rpt
```

Start both builds at the same moment. At one frame rate the dense scene's checksum is the same on both, so they got the same runs.

## What fights lose

[fight.sqf](fight.sqf) counts requests, answers and walks without one in any benchmark, as `[RC]` lines.

```sh
python3 -I docs/research/probes/sweep_and_routes/prepare_fight.py tmp/fight
cd tmp/fight
python3 tools/run_tests.py ab --base 00bf89f --head 7c59f46 -k bench_steady_travel --scenario travel_ambush --repeat 3 -j 4 --fresh-missions --idle-fps 30
python3 -I ../../docs/research/probes/sweep_and_routes/fight_report.py .hemttout/test/ab/ab1-...
```

## Under a dead leader

[dead_leader.sqf](dead_leader.sqf) kills the leader of a squad of four, gives one follower one order a second later and watches him until six seconds after the engine has named a new leader. bCombat is switched off. [dead_walk.sqf](dead_walk.sqf) sends a follower to cover through bCombat's own task, with a living and with a dead leader.

```sh
python3 -I docs/research/probes/sweep_and_routes/prepare_routes.py tmp/leader 00bf89f dead_leader      # or dead_walk
hemtt build --no-bin                                      # in that checkout
python3 tools/run_tests.py --no-build -j 1 -k test_cm_routes --idle-fps 60 --timeout 1500 --save-log leader.rpt   # or --hc
python3 -I docs/research/probes/sweep_and_routes/dead_leader_report.py leader.rpt
grep '\[CM\] dead_walk' leader.rpt
```

How long squads in a fight go without a leader, and what their men do meanwhile, is in the last lines of `sweep_report.py`.

## The turn before a hop

[turn_load.sqf](turn_load.sqf) runs the `long_turn` scene of `bench_hop` while every second frame is held up by 0, 12 or 30 ms. Server only.

```sh
python3 -I docs/research/probes/sweep_and_routes/prepare_routes.py tmp/turn 00bf89f turn_load
hemtt build --no-bin                                      # in that checkout
python3 tools/run_tests.py --no-build -j 1 -k test_cm_routes --idle-fps 60 --save-log turn.rpt
python3 -I docs/research/probes/sweep_and_routes/turn_report.py turn.rpt
```
