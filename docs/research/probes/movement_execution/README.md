# Replay the movement execution study

[Results](../../movement_execution.md) · [Implementation](../../../plans/steady_travel.md) · [Harness](../../../../tools/AGENTS.md)

[run.py](run.py) packs one mission per case and rotation, runs them in disposable containers and writes `rows.csv` to `--out`. It uses `.hemttout/build`, so build first. Matched arms run side by side in the same mission.

```sh
hemtt build --no-bin
P=docs/research/probes/movement_execution
O=.hemttout/mx
python3 $P/run.py screen  --case nearcontact,nearblockcontact --rotations 4 --out $O/screen && python3 $P/table.py $O/screen/rows.csv --by arm
python3 $P/run.py carrier --window 15 --case peace,contact --rotations 5 --fps 144 --out $O/carrier && python3 $P/carriers.py $O/carrier/rows.csv
python3 $P/run.py task  --mode normal --window 13 --case contact-block,mid-block --rotations 3 --fps 60 --out $O/task && python3 $P/tasks.py $O/task/rows.csv
python3 $P/run.py squad --mode normal --window 65 --timeout 300 --case arrive-close --rotations 12 --fps 60 --out $O/squad && python3 $P/squads.py $O/squad/rows.csv && python3 $P/walks.py $O/squad
```

For what a player sees on each walk, put `drawn` in the case of `probe_task` and read the logs with [drawn.py](drawn.py). `--build` runs another build beside the present one.

```sh
python3 $P/run.py turn --window 5 --case near,far --rotations 1 --fps 144 --out $O/turn && python3 $P/turns.py $O/turn/near-1.rpt
python3 $P/run.py task --mode normal --window 12 --case arrive-block-drawn --rotations 2 --fps 60 --out $O/drawn && python3 $P/drawn.py now=$O/drawn
```

Who plans a route, and what planning costs where it is crowded. What is still open is in the [handoff](HANDOFF.md). `--world Altis` packs the mission for Altis with [world_Altis.sqm](world_Altis.sqm) and mounts it under that name, which the harness itself cannot do. It needs an absolute `--out`.

```sh
python3 $P/run.py planner --mode normal --case wall,long,clutter,enemy --fps 60 --rotations 1 --param "cp,virt,virtshow,own|20" --out $O/planner
python3 $P/run.py planner_hc --mode normal --case wall,long --fps 60 --rotations 1 --param "cp,virt|15" --out $O/planner_hc
python3 $P/run.py route_cost --mode normal --world Altis --case kavala,pyrgos,athira,sofia --fps 60 --rotations 1 --param 40 --timeout 900 --out $PWD/$O/cost
python3 $P/run.py planner_reveal --mode normal --case fence,aside --fps 60 --rotations 2 --param "none,cp,virt,virt1s,virtout,virthide,own,man4s|4" --timeout 1200 --out $O/reveal && python3 $P/reveal.py $O/reveal
python3 $P/run.py shorten_walk --mode normal --world Altis --case towns --rotations 1 --timeout 1500 --out $PWD/$O/walks && python3 $P/shorten.py $O/walks
python3 $P/run.py zeus --mode normal --case wall --fps 60 --rotations 1 --param "cp,virt|20" --timeout 600 --out $O/zeus
```

**`--fps` matters.** It connects a headless client and caps the server at that rate. Without a client an empty dedicated server runs at 30 frames a second whatever the cap.

| Probe | Question |
| --- | --- |
| [probe_screen.sqf](probe_screen.sqf), arms in [arms.sqf](arms.sqf) | Which order, behaviour or feature switch gets one soldier through? |
| [probe_nodes.sqf](probe_nodes.sqf) | What does the engine do with a destination set node by node? |
| [probe_agent.sqf](probe_agent.sqf) | What does `calculatePath` cost and leave behind? |
| [probe_carrier.sqf](probe_carrier.sqf) | What carries a soldier along a known route at any frame rate? `locks` in the case varies the features switched off |
| [probe_attack.sqf](probe_attack.sqf) | What moves a soldier during an engine `ATTACK`? |
| [probe_task.sqf](probe_task.sqf) | The cover task with route hops and without, one walk |
| [probe_squad.sqf](probe_squad.sqf) | The same in a squad ambush. `arrive` places enemies nobody has seen |
| [probe_waypoint.sqf](probe_waypoint.sqf) | Waypoint edits while the leader runs to cover |
| [probe_alarm.sqf](probe_alarm.sqf) | Which command shows a squad that Arma itself alarmed? Only `behaviour` |
| [probe_turn.sqf](probe_turn.sqf), read by [turns.py](turns.py) | Which way of turning a runner keeps him smooth on screen, for his owner and for a client? |
| [probe_snap.sqf](probe_snap.sqf) | Does a soldier jump back onto an old path after a hop under an `ATTACK`? |
| [probe_lock.sqf](probe_lock.sqf) | `disableAI "PATH"` and `"MOVE"` during the run |
| [probe_planner.sqf](probe_planner.sqf) | Which carrier plans a route without showing a mission a man who is not there? Triggers, lists, init handlers and the other machine |
| [probe_planner_hc.sqf](probe_planner_hc.sqf) | The same for a soldier of the headless client, as the server sees it |
| [probe_route_cost.sqf](probe_route_cost.sqf) | Milliseconds per route request and per shortening in Altis towns or dense VR clutter, and how long each carrier takes to answer |
| [probe_cpclass.sqf](probe_cpclass.sqf) | What `calculatePath` given an exact class creates, and what its init handlers run on |
| [probe_route_rate.sqf](probe_route_rate.sqf) | How many planners the squad ambush of `bench_steady_travel` makes |
| [probe_zeus.sqf](probe_zeus.sqf) | Would a curator with the usual automatic additions, or an ACE-style init handler, meet a planner? |
| [probe_planner_reveal.sqf](probe_planner_reveal.sqf), read by [reveal.py](reveal.py) | Does a headless client's planner teach an enemy of the server where an unseen soldier is? Also `combat` and `close` as cases |
| [probe_shorten_walk.sqf](probe_shorten_walk.sqf), read by [shorten.py](shorten.py) | Do soldiers arrive as well along a route whose shortening was stopped at the bound? `towns` on Altis, `fields` on VR |

In the rows the arm with route hops is called `steer`, after the prototype it replaced. The steering prototype itself and the probes for its first step, crouch and write order are at `ed39973`.
