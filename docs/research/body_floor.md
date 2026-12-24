# What a soldier's body can do, and what bCombat's soldier takes for it

[Research queue](README.md) · Brief written 24 December 2026 by the coordinator · Tested ref: `58724f7` · Branch for the work: `codex/body_floor` from `origin/master`

## Answer

**Untested.** This page is a brief. Whoever takes it replaces this section with the answer.

## Question and scope

The maintainer set the line on 24 December ([charter](../../AGENTS.md#1-charter-what-bcombat-is-and-is-not), [roadmap](../decision_roadmap.md#what-the-body-can-deliver)): bCombat may drive a soldier's movement, turning and posture itself wherever a player's soldier could do the same at normal speed. Faster animations, turning faster than a player and aiming for the soldier stay out.

**The decision this feeds.** Which driven actions to build first, and what each remaining action costs, so that a decision can price it. Nothing is built here: `addons/` stays as it is.

**The question, for each action below.** Three times, in seconds, each with its spread and its denominator:

1. **The floor.** What the animation takes when it is played directly on a soldier who stands ready. This is what a player's soldier needs.
2. **Arma's soldier.** What an AI soldier takes when he is ordered to do it the native way, with no mod.
3. **bCombat today.** What master's soldier takes, by a direct hop or by the cover move, where either applies.

And for each: can it be driven directly, how is it started and ended cleanly, and what goes wrong (a slide, a snap back, a stuck state, a wrong look on another machine, a lost order)?

| Part | Action | What is known |
| --- | --- | --- |
| A | Animation lengths and the transitions that exist between stances and gaits, from Arma's configuration and from `getUnitMovesInfo` | [The animation study](animation_queue.md) read `getUnitMovesInfo` on three soldiers. A stationary state reports an unusable duration. *Whether the configuration gives lengths is not confirmed* |
| B | Leaving an idle animation | From an AI idle animation (`aidl…`) every start took 1.76 to 2.26 s to the first half metre, from a ready stance about 0.6 s ([hop probes](../checkpoint_roadmap_2026_12.md)). When does a soldier enter one, how often is he in one when a fight begins, and can he be kept ready while he knows of an enemy? |
| C | Getting up from prone into a run | The hop waits until Arma has stood him up: 0.37 s a run, 22% of the deaths on a run at 80 m (close-contact study, `claude/close_contact`). Does a direct transition from prone to a crouched or upright run exist, and how long is it? |
| D | The start of a walk | An ordinary 14 m `doMove` first moved the body after 1.40 s ([animation study](animation_queue.md#calibration)). Time to the first 0.5 m and to 2 m, by stance (upright, crouched, prone), by method (`doMove`, `moveTo`, a direct hop, a direct animation) and with the goal 0°, 90° and 180° off his facing |
| E | A wounded soldier | Hops refuse a man with damage or leg damage of 0.5 or more. He walks by `doMove`, and 53% of those runs at 80 m ended in his death. Which gaits does his body have, how fast are they, and can they be driven? |
| F | Crawling, sprinting, stepping over | No prone gait and no sprint are used. The upright run is 3.93 m/s and the crouched run 2.93 m/s. Speeds, clean stops, and what a sprint costs him afterwards. Which obstacle heights does the step-over action clear? Change no fatigue setting |
| G | Turning to face a point | Hops turn the body at 300° a second standing and 170° on the run ([hop turn study](hop_turn_load.md)). How fast does Arma turn a standing soldier to a point he is told to watch, and how long after the turn until he can fire? |
| H | Firing during a driven run | Target handling is off while a hop runs. Can a soldier fire at all while an animation carries him? Feasibility only |

**Out of scope.** Building any of it. Changing a decision. Anything that makes the body faster than its animations. Indoors, bridges and piers.

**When to stop.** When every cell of the table in the answer holds a number or the reason it could not be measured. A part that turns out to need a study of its own is recorded as such and left.

## Prior evidence

- [Movement execution under fire](movement_execution.md), with its list of [what was not tried](movement_execution.md#not-tried).
- [Animation queues](animation_queue.md): `getAnimationsQueue` and `getUnitMovesInfo` on an ordinary start.
- [Direct hop smoothness](../plans/direct_hop_smoothness.md): 32 movement states calibrated, with the travel angle of each.
- [`addons/main/lib/hop.sqf`](../../addons/main/lib/hop.sqf): the gait table, the start, the steering, the stop and every reason a hop refuses.
- The close-contact study on `claude/close_contact` (`docs/research/close_contact.md`, section "The still second of a run"): where 4,481 runs at 80 m spent their time, and how each was first issued.
- [Cover movement under fire](cover_freeze.md) for what holds a soldier whom Arma has told to move.

## Method

- **Follow the [research workflow](README.md#run-one-investigation)** and load the [testing skill](../../.agents/skills/bcombat-testing/SKILL.md) before any run. Probes are opt-in and live under `docs/research/probes/body_floor/` with a README that replays each one by a single command.
- **Plain Arma first, then master.** The floor and Arma's own soldier are measured without the mod. Say for every figure which build and which settings it ran with.
- **Calibrate.** Show for each probe that the stimulus happened and that the measurement can tell the arms apart: a control that should show no difference, and one that should.
- **Denominators.** At least 16 trials a cell, more where the spread is wide. Report attempted, valid and excluded, with the reason for each exclusion.
- **Frame rate.** Timings at 30 and at 60 server frames a second. A soldier far from every player is simulated in coarser steps, so say where the observer stood.
- **Two machines for B, C and D.** Once with the soldier on the server and once on a Headless Client.
- **Verify engine facts, do not remember them.** The methods are in the [project guide](../../AGENTS.md#4-engine-facts-verify-dont-guess). The Bohemia wiki refuses automated fetches: do not work around that. Unpack game configuration into a scratch directory outside the repository.
- **Ground.** Follow the [rule for test ground](../../tools/AGENTS.md).
- **Each claim must be replayable.** The coordinator recounts the result from the probes without reading the reasoning behind it. Print every measured line with one fixed prefix so it can be collected from the logs.

## What to hand back

In this page, in place of the brief's "Answer":

1. **The table.** One row an action: floor, Arma's soldier, bCombat today, the gap, whether it can be driven, and the risks seen.
2. **A ranking** of the gaps by seconds saved a cover run and by how often the case arises. Take the frequencies from the close-contact study, or measure them afresh on master and say which.
3. **What could not be measured**, and the smallest next check for each.
4. **For the two largest gaps,** the start and end sequence that worked in the probe, as a starting point for whoever builds it.

Commit to `codex/body_floor` and push that branch. No merge into `master` and no pull request: the coordinator reviews the hand-back.

## Resume

Base `58724f7`, [shared probe instructions](probes/body_floor/README.md). Use the main checkout's small queue and at most three active Arma workers. The worktrees share a parent directory and match the branch suffixes, e.g. `body_floor_c`. A dash means waiting for a slot. Continue E through H as slots free up. On each handoff start a fresh Astra 6.3 xhigh reviewer with only the part branch and README, give it an Arma slot before replay, preserve its numbers under `probes/body_floor/review/<letter>/` and merge with `--no-ff`. Each author branch owns only its lower-case part directory.

| Part | Branch | State | Last commit |
| --- | --- | --- | --- |
| A | `codex/body_floor_a` | replayed | `b05f777355` |
| B | `codex/body_floor_b` | replayed | `69ac534136` |
| C | `codex/body_floor_c` | handed back | `40d174c398` |
| D | `codex/body_floor_d` | handed back | `645469bc54` |
| E | `codex/body_floor_e` | handed back | `ed0623d5d0` |
| F | `codex/body_floor_f` | handed back | `a3abeb7eb2` |
| G | `codex/body_floor_g` | running | `d898289e5d` |
| H | `codex/body_floor_h` | running | `d898289e5d` |
