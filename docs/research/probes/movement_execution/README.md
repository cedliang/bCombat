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

In the rows the arm with route hops is called `steer`, after the prototype it replaced. The steering prototype itself and the probes for its first step, crouch and write order are at `ed39973`.
