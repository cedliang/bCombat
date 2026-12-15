# What can we see during a movement pause?

15 December 2026 · Options reviewed against documentation and existing fixtures. No new runtime evidence. This does not delay the launch review.

The [existing trace](../research/cover_freeze.md#a-trace-that-matches-the-complaint) shows a soldier stationary for nearly five seconds with a live plan and `BUSY`. We can read and vary the [Formation graph](../research/cover_freeze.md#how-much-does-the-native-formation-state-machine-explain). Removing a visible pause still left all 12 moves timing out in one treatment. Keep physical progress and arrival in every comparison.

## First choice on Linux Stable

Does the soldier have a pending animation transition while stationary? [Arma 3 2.22](https://dev.arma3.com/post/spotrep-00120) added [getAnimationsQueue](https://wiki.arma3.io/commands/getAnimationsQueue.html). Pair both queues with [getUnitMovesInfo](https://wiki.arma3.io/commands/getUnitMovesInfo.html), animation state, plan and displacement on the local owner.

On a quiet host, first verify a deliberately queued animation on a separate control. Compare a normal start with a reproduced pause, including the frames just before motion resumes. Stop if the control fails, the pause does not recur or the queues add no distinction. A queue clearing at release would justify a targeted comparison. An empty queue cannot diagnose pathfinding. Keep this observer out of the ongoing launch trials.

## If we need the actual Formation state

The Windows Development [Diagnostics executable](https://wiki.arma3.io/topics/Diagnostics_Exe.html) offers an `AIBrain` overlay in single-player. Which state machine it shows is unspecified. The [scheduler reference](https://wiki.arma3.io/topics/Scheduler.html) describes `diag_activeMissionFSMs` for scripts started by `execFSM`.

Adapt the open [machineCue pair](../research/probes/cover_freeze/formation.py) from the [pinned fixture](../research/probes/cover_freeze/README.md). Compare `BCR_S_Danger` and `BCR_S_Neither`, both with `fsmDanger = "-"`. Only the former names Formation. Look for identifiable graph states that change with the configuration and the motion. Stop if the pause or discriminating labels are absent. Check any inference on Stable before using it in design.
