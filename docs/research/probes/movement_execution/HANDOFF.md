# Handoff: who plans a route

23 December 2026, evening. Branch `claude/route_planner_agent`. [Recommendation](../../../plans/steady_travel.md#recommendation) · [Study](../../movement_execution.md#third-round-what-an-enemy-learns-from-a-planner) · [Replay](README.md)

## Where it stands

- **Question.** Which helper should plan bCombat's routes: master's `calculatePath ["man"]`, a hidden civilian that **Civilian present** triggers see, or this branch's hidden `createAgent "VirtualMan_F"` of side Game Logic?
- **Answer.** This branch's, for every soldier. A helper made on a headless client teaches an enemy of the server nothing about an unseen soldier: 0 of 128 trials, against 120 of 128 when a real soldier stands up there. The `knowsAbout` 4 that held the decision up is not sight.
- **First** the bound on shortening, on its own branch `claude/route_shorten_cap` from master. This branch carries the same change, so the two merge in either order.
- **Then** a playtest with Zeus and ACE before this branch is merged. It is the one thing no probe here covers.

## Open

| Check | Why | How |
| --- | --- | --- |
| Hosted fight round walls with Zeus and ACE, **Keep Moving Under Fire** on | ACE's init handlers run for the helper. Read from source, not run | Look for RPT errors that name `VirtualMan_F`, and for flicker in the entity list or on the map beside a running soldier |
| ACE Headless with headless clients | Every helper of a server soldier asks for a rebalance | Do transfers come more often with the setting on than off? |
| A human client's view, two headless clients, an enemy who is a player's subordinate | Not run | `probe_planner_reveal` has the arms. It needs a scene with those machines |
| Bytes on the network | Not measured | One object per planned run, 0.7–1.2 per soldier and minute of fighting |
| Hops that end as “blocked” on long routes in towns | 23 of 24, with the bound and without | `probe_shorten_walk`, case `towns`. The routes seem to lead through houses |

## Dead ends

- **`calculatePath` with an exact class.** The planner stays a civilian, and that class's `Init` handlers run on him as well. `O_Soldier_F`, `B_Soldier_F` and `VirtualMan_F` all behaved the same.
- **`targets [false, …]` and `knowsAbout` as signs of sight.** Both hold for fences and walls too. Ask `targets [true, …]`, `nearTargets` for men and `targetKnowledge`.
- **The reveal scene as first written.** The soldier was created in view of the enemy, who served every arm in turn. Any later scene needs a fresh enemy per trial and a control that shows a leak can be seen.
- **A soldier's class for 1 s as that control.** Nobody notices him so quickly. A real soldier has to stand there for about 4 s.
- **A benchmark scene that reaches the bound.** Rows of walls on VR needed 13–20 checks or got no route. The paired walks in towns took its place.
- **Attributing planners by `EntityCreated` inside a wrapper.** It fires after `createAgent` returns. Count the `''` reasons or `agentsCreated`.
- **First round, in the study.** `moveTo`, dog agents, `createVehicleLocal`, simulation off, joining a Game Logic group, the soldier's own `setDestination` and kept agents all failed or were worse.

## Traps

- `run.py` runs all missions of one call at once whatever `-j` says. Give one mission per call where load matters.
- `run.py --world` needs an absolute `--out`.
- `--param "|4"` drops the empty arm list and reads 4 as an arm. List the arms.
- `--repeat` starts every copy at once.
- `hemtt utils pbo extract` takes a single file. `hemtt utils pbo unpack <pbo> <dir>` takes them all. The curator PBOs are under `/a/curator/addons` in the server volume.
