# Used ground

What an earlier scene leaves on a piece of ground. The record is [`docs/research/used_ground.md`](../../used_ground.md).

- `lanes.sqf`: nine lanes 2.6 km or more apart, each with a first scene, a cleanup and then soldiers who walk 1,400 m over the ground. The cases are listed at its top.
- `run.py PANEL`: one fresh mission per arm and repeat, with bCombat and without any mod. Panels: `leftovers`, `knowledge`, `reset`, `distance`, `long`.
- `read.py DIR...`: how many walks were deflected, by case, wait and start. `--routes` prints every planned route's farthest point off the straight line.

`PathCalculated` fires for ordinary soldiers on a waypoint and gives the engine's planned route. For a long walk the first plan already shows a detour.
