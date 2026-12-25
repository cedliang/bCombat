# Orders to move that are carried out late

25 December 2026 · Arma 2.22.154089, bCombat master `cbab5e64` · [probes](probes/order_delay/README.md) · Complete. No change to the mod here; the [repair](../plans/fire_pause_ownership.md#an-order-ends-the-pause) followed.

Two findings of the [suite study](suite_reliability.md) are sized here against Arma without any mod: a `Move` that waits while the soldier shoots, and a short walk along a wall that never starts.

## Answers

**1. bCombat's fire pause does hold an order back, and by much.** A soldier who gets an order to move during the pause has gone one metre after 8.8 s at the median. Without the pause it would be 2.9 s. Arma's own soldier who is firing takes 4.5 s: he finishes shooting too, but not for as long. A machine gunner in the pause is the worst case: 33 of 37 had not moved in 20 s, against 3.0 s for Arma's own machine gunner.

- **Who gives the order makes no difference.** A script's `doMove`, the radio order `commandMove`, the same with a player as leader, and a waypoint all wait 8 to 9 s.
- **In a fight it is uncommon.** 34 of 476 orders to standing soldiers of an attacking force met a pause (7%), and 5 of 286 of a defending force (2%). Over all orders in those fights bCombat's soldiers set off no later than Arma's own.
- **It is a side effect that was known,** not a rule that an order must wait. The [record of the fire pause](../plans/fire_pause_ownership.md) removed it in December for a soldier in a settled cover stop and left every other pause as it was.
- **A repair is [proposed](#proposal).** The diagnosis arm that stands for it brings the soldier to 2.9 s.

**2. The walk that never starts is Arma's.** With no mod loaded, 28 of 1,440 soldiers (1.9%) took the same order at the same wall and never moved in 20 s. With bCombat loaded it is 27 of 720 for the same bare order and 30 of 670 for bCombat's own walk (about 4%). The soldier is not hindered by anything the mod sets. Repeating the order does not help him. A real `doMove` does, 38 times of 38. After bCombat gives the walk up at 4 s, he stays crouched behind the wall and does nothing more in the 16 s observed.

**3. Found on the way: an order under Arma's own `ATTACK` is not carried out while the attack lasts.** In the open lanes, where the target cannot die, 250 of 251 such soldiers had not moved after 20 s, with and without the mod. This is [known](movement_semantics.md) and no fault of bCombat. In the fights such orders were at least as frequent as those in a pause, and most were carried out late.

## The delayed order

### Lanes

One west soldier and one invulnerable east rifleman 120 m away. The order goes 60 m to the side and falls 0 to 0.6 s after a shot of the soldier's own, at a random moment 2 to 9 s into the engagement. Four arms of five missions each:

- **Arma:** no mod loaded.
- **Mod:** defaults, on the west side only, so that both arms face the same enemy.
- **Pause released** and **task ended** are diagnoses, not proposals to ship as they are. In the frame of the order the probe gives the speed back and lets the fire task run on, or ends the task.

Count stated before the run: 30 lanes for each situation and order. At a spread of 2 s that shows a difference of 1.5 s in a cell and 0.8 s over a situation (four times in five).

Seconds until the soldier had gone 1 m, median, and in brackets the share over 5 s. "Never" is more than half not moved in 20 s. Soldiers whose command was `ATTACK` at the order are left out here.

| He is | Arma | Mod | Pause released | Task ended |
| --- | --- | --- | --- | --- |
| idle, no enemy | 1.4 (0%), 90 | 1.4 (0%), 120 | 1.4 (0%), 120 | 1.4 (0%), 120 |
| a rifleman firing in the open | 2.9 (32%), 37 | **8.5 (81%)**, 58 | 3.6 (36%), 61 | 4.5 (46%), 69 |
| a machine gunner firing | 3.0 (8%), 37 | **never (100%)**, 45 | 3.2 (32%), 56 | 3.3 (27%), 55 |
| in a fire fight in the open | 4.8 (48%), 89 | **7.4 (73%)**, 113 | 3.4 (33%), 109 | 3.2 (35%), 111 |
| in a fire fight behind a low wall | 5.9 (61%), 67 | 4.1 (42%), 99 | 4.0 (38%), 101 | 4.5 (42%), 103 |

By what bCombat was doing at the order, all firing situations together:

| State | Mod | Pause released |
| --- | --- | --- |
| Fire pause (`bcombat_fire_stopped`, speed 0) | **8.8 s (80%)**, 207 | 2.9 s (25%), 204 |
| Cover stop without a pause | 4.0 s (29%), 62 | 4.1 s (39%), 69 |
| No task of bCombat's | 16.0 s (76%), 37 | 9.9 s (68%), 50 |

The last row holds soldiers who were between two fire tasks. Of the 31 slow ones 16 were in a new pause within about 8 s of the order, and 16 came under Arma's `ATTACK`. A pause taken after the order is touched by neither diagnosis. So a repair must recognise the order for as long as it stands, not only in the frame it arrives.

By who gave it, during a pause: `doMove` 8.9 s (37), `commandMove` 8.9 s (38), `commandMove` with a player as leader 8.1 s (27), waypoint 9.1 s (105). The player is imitated by telling the mod that one leads the squad. No human was in these missions.

**What the pause costs the order.** The plan shows the new place at once (0.03 to 0.1 s), so the order is taken, not lost. The speed stays 0 until the pause ends: a further 4.7 s at the median for a rifleman in the open, 3.4 s in a fire fight, over 20 s for a machine gunner. From there he needs another 2.5 to 3.7 s for the first metre. Five of 164 soldiers moved before the pause ended.

**What the pause buys.** Rounds fired between the order and the first metre:

| | Arma | Mod | Pause released |
| --- | --- | --- | --- |
| Rifleman firing in the open | 3.3 | 12.2 | 6.1 |
| Machine gunner | 9.6 | 65.2 | 23.3 |
| Fire fight in the open | 5.0 | 7.2 | 3.6 |

### Fights

Three squads against three on the broken ground of `bench_teamfight`, damage on, the east side plain Arma in both arms. Every 1.5 s one west soldier who stood still got a personal order 30 m to his side. Eight missions a cell. Orders to soldiers who died within 20 s without having moved are not judged.

| | Arma attacks | Mod attacks | Arma defends | Mod defends |
| --- | --- | --- | --- | --- |
| Orders, judged | 490, 465 | 519, 478 | 262, 190 | 303, 228 |
| Gone 1 m, median | 5.9 s | 4.6 s | 5.3 s | 3.6 s |
| Over 5 s | 58% | 47% | 52% | 36% |
| Over 10 s | 23% | 24% | 15% | 13% |
| Command was `ATTACK` | 66 | 43 | 45 | 17 |
| In a fire pause, no `ATTACK` | | 34 of 476 | | 5 of 286 |
| Those: median, over 5 s | | 9.0 s, 79% of 28 | | 4.4 s, 1 of 4 |

So the pause doubles the wait of the soldier it meets, and it meets few. In both arms most of the wait of an ordinary order is Arma's own.

### Which line holds him, and was it meant?

- `bcombat_fnc_task_fire_engage` in `addons/main/lib/task.sqf` takes the pause: `_unit forceSpeed 0`, `bcombat_fire_stopped`, and an end at 5 to 10 s for a rifle and 20 to 50 s for a machine gun.
- The wait loop of `bcombat_fnc_task_fire` ends it at that time, when the contact is lost, when he has stopped shooting for some seconds, or when suppression rises. **A new order is not among its exits.** So the longer he has something to shoot at, the longer he stands.
- Voluntary looks from cover do yield: they carry `holdOrder`, a snapshot of the order, and end when it no longer holds. `bcombat_fnc_task_fire_refresh` deletes the snapshot when a reaction takes the look over. This is how the soldiers of `test_opening` came to wait 3.9 and 6.8 s.
- The pause itself is meant ("a stationary soldier gets the full duration"). That it outlasts an order is described in [when the soldier owes a Move](../workpad/after_1_28.md#when-the-soldier-owes-a-move) as a cost to be examined. The [fire pause record](../plans/fire_pause_ownership.md#what-changed) then removed it for the settled cover stop alone. "A travelling soldier, a short pause, a voluntary task and its later promotion keep the existing code." That was a limit of the change's scope. No record says that an order ought to wait.

### Proposal

*Since built for every soldier and without a switch: [an order ends the pause](../plans/fire_pause_ownership.md#an-order-ends-the-pause).*

When the pause is taken, keep a snapshot of the order and the waypoint, as a voluntary look already does (`bcombat_fnc_order_snapshot`, `bcombat_fnc_order_intact`, the group's waypoint). When the wait loop sees another order, give the speed back once and let the fire task run on with its clock, as it does over a cover stop (`coverTiming`). While that order stands, a new fire task takes no pause.

- **For:** the soldier obeys at the pace of Arma's own or sooner. He can go on shooting as Arma lets him on the move. No fire task is cancelled and no new command is given.
- **Against:** he leaves with fewer rounds fired, half as many in the open. The earlier change for the cover stop had the same price: 87 rounds became 10 on a withdrawal, and an advancing soldier stood in the open more often.
- **To be settled in the build:** a group's waypoint that changes by itself on completion must not count as an order for a follower. LIMITED keeps its deliberate halts unless a new order comes. A mission's own `forceSpeed 0` must stay.
- **Smaller variant:** machine gunners only. They wait longest, and Arma's own gunner obeys in 3 s.

**Recommendation:** build the full variant behind a dev switch, with a benchmark that counts both the wait and the linked rounds, and play it.

## The walk that never starts

The scene is the one of the test: crouched behind a concrete wall under a `doStop`, an enemy known 75 m beyond it, and a `moveTo` 1.8 m along the wall. Up to 240 soldiers in a mission, 460 m apart, one ordered per frame. Count stated before the run: 720 lanes an arm, which tells 2.5% from 5% about seven times in ten.

| Order | Never moved in 20 s | Moved, but after 1.5 s | Fired |
| --- | --- | --- | --- |
| Arma, enemy known | 12 of 720 (1.7%) | 20 | 635 |
| Arma, enemy never revealed by the script | 16 of 720 (2.2%) | 16 | 624 |
| Mod loaded, the same bare `moveTo` | 27 of 720 (3.8%) | 19 | 585 |
| Mod, its own walk (`bcombat_fnc_task_peek`) | 30 of 670 (4.5%) | 31 | 227 |

For the last row, 46 of 720 lanes offered no walk and in four more the mod ended the walk within 0.3 s for a reason of its own.

- **It looks the same in every arm.** He kneels, the plan reads `LEADER PLANNED`, neither `moveToCompleted` nor `moveToFailed` is set, his speed is free, and his animation never changes. Arma drops the plan itself after 15 to 20 s.
- **It is not the state in which bCombat gives the order.** The bare order without a task fails as often as the mod's walk.
- **With bCombat loaded it is about twice as common** (Fisher p = 0.014 for the bare order, 0.001 for the walk, against both Arma rows). *Not explained.* Failures are uneven between missions (2 to 12 in 240 in the bare rows), so these p values are somewhat too good.
- **The wait before the 1.5 s mark is not a sign of it:** everybody who did start by himself had begun before 4 s. Giving up at 4 s loses nobody.

What to do for a soldier who has not moved after 2 s, all in plain Arma:

| Tried once at 2 s | Started afterwards |
| --- | --- |
| Nothing (first row above) | 20 of 32 |
| The same `moveTo` again | 7 of 17 |
| `doStop`, then `moveTo` again | 11 of 18 |
| `moveTo` 0.3 m further | 10 of 17 |
| `doMove` to a place 25 m behind him | **38 of 38** |

So the soldier is not frozen. Only the short `moveTo` is dead, and giving it again gains nothing.

**After the 4 s** bCombat withdraws the walk with a `doStop` and notes it as his step from this hold. In 30 of 30 lanes he then knelt behind the wall with no task, no shot and no movement until the end of the observation. His hold runs out by its own clock (60 s in this scene). The loss is one chance to see and shoot, about once in 20 to 25 walks. He is no worse protected than before.

**Proposal:** none for this fault alone. The [work on the body](../workpad/workplan.md) already plans to replace this `moveTo` by a driven step, because `moveTo` also ends 0.7 m short of a place 1.8 m away (all arms here). A driven step does not depend on Arma's start. Until then a cheap gain would be to let a walk that never started leave his step unspent, so that he may decide again.

## Limits

- One host, servers without a player, 30 frames a second, VR ground. The enemy in the lanes is invulnerable, which makes engagements longer than in play.
- The player is imitated. Zeus orders were not given.
- In the fights the orders come from the probe. How often a mission or a player gives an order to a soldier in a pause depends on them.
- The original case, a look from cover taken over by a reaction, did not come up in the lanes: none of the 207 pauses was in an owned cover stop. Its line was found by reading. The proposal covers it.
