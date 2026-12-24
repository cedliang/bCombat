# Used ground

What an earlier scene leaves on a piece of ground. The record is [`docs/research/used_ground.md`](../../used_ground.md).

- `lanes.sqf`: nine lanes 2.6 km or more apart, each with a first scene, a cleanup and then soldiers who walk 1,400 m over the ground. The cases are listed at its top.
- `run.py PANEL`: one fresh mission per arm and repeat, with bCombat and without any mod. The panels are listed at its top.
- `read.py DIR...`: how many walks were deflected, by case, wait and start. `--routes` prints every planned route's farthest point off the straight line.
- `reset.sqf`: the reset that works, wrapped round the benchmark cleanup. One captive soldier of each side is told of the other side, everybody else dies, and 10 s later all are deleted.
- `bench.py BENCH...`: a benchmark's scenes chained in one mission, each in a fresh mission, chained with the reset, or fresh after a quiet wait (`late`, `late20`), all of one build at the same moment.
- `routes.sqf`: the observer `bench.py` adds to every mission. It logs planned routes and where the leaders stand after 15 s.
- `read_bench.py DIR...`: deflected routes, leaders beside their line, and the measures that differ from fresh missions. `--all` prints every measure.

`PathCalculated` fires for ordinary soldiers on a waypoint and gives the engine's planned route. For a long walk the first plan already shows a detour, except in COMBAT, where the engine plans about 25 m at a time.
