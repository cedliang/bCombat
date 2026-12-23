# Maintenance sweep and route answers

[Sweep: findings](../../maintenance_sweep.md) · [Route answers: plan and results](../../../plans/route_answers.md)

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
