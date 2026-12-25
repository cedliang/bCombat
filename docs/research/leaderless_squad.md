# A squad whose leader has just died

[Research queue](README.md) · Last updated 24 December 2026 · Tested ref `00bf89f` · [Probe](probes/sweep_and_routes/README.md#under-a-dead-leader)

## Answer

**Until Arma names a new leader, the men of a squad take no order at all, neither a move nor a stop.** In 24 against 24 that lasts up to 6 s for half of the squads and 30 s or more for a third, with a tenth over 60 s. The frame rate makes no difference. An order given in this time is lost for good, not late.

**bCombat keeps a man in his hold in this time, and that is right.** It is one of the two large reasons why a soldier stays behind his cover after his hold is over.

**A cover move in this time goes wrong, and that is a fault on master.** A soldier who reaches his cover is not held there, because the stop is not taken. He walks on after his formation. One who is sent by `doMove` does not go to his cover at all. In eight fights 10 of 12 holds begun under a dead leader were gone in the same frame.

**One command moves a man who already stands in a STOP: `moveTo`.** Two locks hold a man who is free and still let him turn and fire: `disableAI "PATH"` and `forceSpeed`. A [prototype](../plans/leaderless_cover.md) of option 2 uses the second. [The options](#options-for-the-maintainer) are the maintainer's.

## Question and scope

The [sweep study](maintenance_sweep.md) found men kept in a hold for 16 to 31 s, 93 s at the longest, because their leader was dead. `5a97976` introduced that wait in December 2026, on the finding that Arma ignores `doFollow` and `doMove` to a stopped man in this time. How long does the engine take, is that finding true, and is there an order it accepts earlier? Naming a leader and reordering a group were out of scope.

## Reproduction

- **Orders.** [dead_leader.sqf](probes/sweep_and_routes/dead_leader.sqf), engine commands only, bCombat switched off. Squads of four. The leader dies by `setDamage 1`, one second later the man under test gets one order. He is watched until 6 s after the promotion and then gets the usual `doFollow` to the new leader. Three repeats an order and scene in each of six runs: four on a server at 60, one at 30, one on a Headless Client.
  - *quiet:* AWARE, everybody within 12 m.
  - *combat:* COMBAT, everybody within 12 m, a known enemy 120 m off, nobody fires.
  - *apart:* as combat, the leader 150 m from his men behind a wall.
- **bCombat's own walk to cover.** [dead_walk.sqf](probes/sweep_and_routes/dead_walk.sqf), 14 m in the open under fire, the leader alive or dead for one second. Six walks a case on a server at 60 and at 30 and on a Headless Client.
- **Fights.** The sweep probe in `broken_ground_24v24_w`, 150 s: eight missions at 30 and eight at 60 (`ab1-a543965e4701`, `ab1-cee4532534f1`, master and the branch, which do not differ here) and 16 on a Headless Client. The last eight of these also log each cover move under a dead leader.

## Results

**Orders before the promotion.** Lanes in which the engine had already named somebody are left out.

| Order | Lanes | Taken | Moved more than 1 m |
| --- | --- | --- | --- |
| To a stopped man: `doFollow` to the dead leader, a mate or himself, `commandFollow`, `doMove`, `commandMove` | 320 | 0 | 0 |
| To a stopped man: `moveTo` | 53 | He walks, his command stays STOP | 48 |
| To a stopped man: `setDestination` | 53 | He walks, his command stays STOP | 31 |
| To a free man near his leader: `doMove`, `doStop`, `moveTo` | 52 | 0 | 0 |
| To a free man 150 m from his leader: the same | 30 | 0 | 30, on towards the dead man in formation |
| Free man 150 m off, `disableAI "PATH"` | 3 | He stands | 0 |
| Free man 150 m off, `forceSpeed 0` | 3 | Two stand | 1 |

- **The premise of `5a97976` holds**, and goes further than its text. The order is not kept for later either: after the promotion the man still stands in his STOP, in all 320 lanes.
- **The hand-back afterwards works.** `doFollow` to the new leader cleared the STOP in 405 of 405 lanes.

**How long the engine takes**, from the leader's death.

| | Squads | Up to 6 s | 6 to 28 s | 28 to 32 s | Longer |
| --- | --- | --- | --- | --- | --- |
| Probe, quiet | 198 | 38 | 75 | 85 | 0 |
| Probe, combat | 184 | 147 | 16 | 21 | 0 |
| Probe, apart | 198 | 0 | 0 | 198 | 0 |
| Fights at 30 | 26 | 14 | 3 | 6 | 3 |
| Fights at 60 | 20 | 10 | 3 | 5 | 2 |
| Fights on a Headless Client | 44 | 24 | 5 | 7 | 8 |

So there are two ways. Somebody notices and takes over after a few seconds, or a timer of 30 s runs out. *Inferred:* the times around 62 s are two timers, because the next in line was dead as well. Eleven more squads were still without a leader when the fight ended, one after 82 s.

**bCombat's walk to cover.**

| | Reached the cover | Held there 6 s later |
| --- | --- | --- |
| Leader alive, direct hop | 18 of 18 | 18 of 18 |
| Leader alive, `doMove` | 16 of 18 | 15 of 18 |
| Leader dead, direct hop | 18 of 18 | **0 of 18**, walking off, 2.6 to 18 m away |
| Leader dead, `doMove` | **0 of 18**, 25 to 35 m walked towards the dead man | 0 of 18 |

A hop needs no order, so it arrives. The `doStop` that begins the hold is an order. After a lost `doMove` bCombat counts ten seconds of walking and keeps the claim on the cover. In 10 of the 18 it also noted a hold for a man who was 25 to 35 m away and not stopped.

**The same in fights.** Eight on the Headless Client: 21 cover moves begun under a dead leader, 14 of them by `doMove`. 12 holds begun, 10 of them ended in the same frame, logged as "STOP replaced by MOVE" or "by no command". That is a little over one a fight. Of all holds it is one or two in a hundred.

**What the men do meanwhile.** 284 men in 32 fights, 3955 s. Median 5 to 6 s each, 103 of them over 10 s.

| | Share of the time |
| --- | --- |
| In a hold that is over, standing | 39% |
| In a hold not yet over | 22% |
| Free, standing | 11% |
| Free, firing or moving | 12% |
| In a bCombat task | 16% |

Kept in a hold that is over costs 0.3 to 1.2 s a soldier minute over the whole fight.

## Options for the maintainer

They can be combined. Option 2 is built as a [prototype](../plans/leaderless_cover.md), the others are not.

1. **Leave the wait as it is.** The soldier stays behind his cover at his squad's worst moment. A player sees a man who does not react for half a minute, sometimes for a whole one.
2. **Repair the walk to cover.** While the leader is dead, start only direct hops, and on arrival hold the man by a `PATH` lock of bCombat's own until somebody leads. Then the `doStop` is taken and the lock goes. *Supported:* the hop arrives, and `PATH` holds a free man. *Against it:* one more lock to own and give back, with a mission's own lock and a change of machine to respect. Not tested together. This is the smallest change that removes a fault. *Since then:* the prototype holds him by `forceSpeed 0.01` instead, which cannot be mistaken for a mission's `PATH` lock. A lock alone is not enough. In up to half of the hops Arma set the man back on his old path in one frame, 8 to 14 m, under every lock tried. One `setDestination` onto his own spot with `DoNotPlan` ended that ([probe](probes/leaderless_cover/README.md)).
3. **Let a man whose hold is over move under his STOP** by `moveTo`, for example to a better cover within the leash, and hand him back after the promotion. *Supported:* 48 of 53 walked, and the STOP stays. *Against it:* a `moveTo` runs on until a `doStop` ends it. Under an `ATTACK`, under fire and across the promotion it is untested.
4. **Name the next leader at once.** It would end the wait for the whole squad and make the other options needless. *Against it:* it changes the group, which belongs to the mission, and tells a squad of a death nobody has seen. Not tested, by instruction.

Recommendation: option 2 if the fault is worth a change, and option 1 for the wait itself until a playtest finds it disturbing.
