# bCombat's fire order ends with hold fire

24 December 2026 · Contributor record on `claude/fire_order_release` from master `8900e69` · [Probe and commands](../research/probes/fire_order_release/README.md) · [Command ownership](../command_ownership.md)

## The fault

bCombat's fire task gave the soldier `doFire`. The engine lets that order outrank hold fire. A soldier whose group was then ordered to hold fire kept firing until his target died, 21 to 24 rounds in the next 17 s. `bcombat_fnc_lof_cancel_fire_order`, which was meant to end it, gives `doTarget objNull` and `doWatch objNull`. Neither ends a `doFire`.

## The change

`bcombat_fnc_task_fire_engage` gives `doTarget` at the point where it gave `doFire`. An assigned target does not outrank hold fire, so nothing needs to be taken back. The cancel is unchanged: it does undo a `doTarget`. No setting, object, event handler or record of who gave the order was added.

bCombat gives no `doFire` anywhere now. A `doFire` on a soldier is always the mission's or the player's.

## What was measured

Engine 2.22, VR, about 30 fps, dedicated server, no script error in any run. Each count is a soldier in a lane of his own, with an enemy who does not shoot back. "Fired on" means rounds after the order to hold fire had settled.

| Hold fire given after the order to fire | Plain Arma, `doFire` | Master, the fire task | Branch, the fire task |
| --- | ---: | ---: | ---: |
| Group told BLUE, GREEN or WHITE | 18 of 18 | 18 of 18 | 0 of 18 |
| The soldier's own mode | 16 of 18 | 16 of 18 | 0 of 18 |
| `FIREWEAPON` locked | 0 of 6 | 0 of 6 | 0 of 6 |
| ... and unlocked again under BLUE | 6 of 6 | 6 of 6 | 0 of 6 |
| The task has been over for 8 s | | 8 of 8 | 0 of 8 |
| Target out of sight for 60 s, then back | | 6 of 6 | 0 of 6 |
| A waypoint brings the mode | | 6 of 6 | 0 of 6 |
| Friend was in the lane, task over, friend gone | | 8 of 8 | 0 of 8 |

Without any order to fire, 0 of 42 fired in plain Arma. Under YELLOW nothing changed: over 90 s the median was 116 rounds against 117 on master, and soldiers fire again when YELLOW returns.

The friend row ran at bCombat's defaults, where `bcombat_allow_lof_safety` is off. What kept him quiet while the friend stood there was Arma's own restraint.

With line-of-fire safety on, a friend blocked the lane, the task ended, and the safety's own lock ran out after six seconds and called the cancel. Hold fire came next. When the friend left the lane before or after that order, 16 of 16 fired on master, 25 rounds each. On the branch 0 of 16 fired. Nobody fired through the friend while the lane was blocked, apart from one round by one soldier of 24 on the branch, which missed him.

### `doTarget` fires as soon and as often

Plain Arma, YELLOW, `AUTOTARGET` off as in the fire task, ten soldiers a case. Median rounds, `doFire` against `doTarget`: 11 and 11 at 250 m, 7 and 7 at 400 m, 22 and 22 at an enemy nobody had revealed, 17 and 18 at an enemy behind a low barrier, 30 and 30.5 with a nearer rival in view, 37 and 37 for a machine gunner, 10 and 11 for a squad member walking with his leader. First rounds came within 0.3 s of each other. The one gap was a standing squad member under RED, 23 against 14.5. Nine of ten fired in each case and the walking member under RED showed no gap. Neither order made anyone run at the enemy.

**With `TARGET` off as well, as in an overwatch pause** (24 December, the day of v1.29.1, case `overwatch`): plain Arma, YELLOW, `TARGET` and `AUTOTARGET` off, `forceSpeed 0`, ten soldiers a lane, 20 s. Without an order 0 of 10 machine gunners fired at 250 m. Median rounds, `doTarget` against `doFire`: 36.5 and 36 for a machine gunner at 250 m, 64 and 64 at 120 m, 62.5 and 64 for a machine gunner whose leader walks on, 21 and 25.5 for a rifleman whose leader walks on (9 and 10 of 10 fired). So an assigned target is fired at with `TARGET` off. **The first round is later when his leader walks on:** 2.0 s against 0.4 s for the machine gunner and 2.6 s against 1.9 s for the rifleman, and in the first five seconds the machine gunner fired a median of 12 rounds against 16 and the rifleman 1.5 against 5. Standing alone the first rounds were 1.3 s against 0.9 s at 250 m and 1.0 s against 1.0 s at 120 m. One mission, not repeated.

A friend 12 m ahead and up to 0.6 m off the line held all fire with and without an order. With him 50 m ahead, 5 of 8 fired with the order and 4 of 8 without. That is plain Arma's figure, not bCombat's. A friend walking across was not tested.

### Why not take the `doFire` back

Under BLUE, six soldiers each. These did nothing: a null target for `doTarget`, `doWatch`, `doFire`, `commandFire`, `commandTarget`, `commandWatch`, `doSuppressiveFire` or `fireAtTarget`, `doFire` or `doTarget` at himself, `ignoreTarget`, `forgetTarget`, short changes to CARELESS or BLUE.

These ended it, at a price:

- `doSuppressiveFire` at a point in the ground wiped `doStop` in 12 of 12 and `doMove` in 12 of 12.
- Joining a new group is out of the question.
- `doFire` at a helper object kept STOP, MOVE and formation. It also overwrites a `doFire` the mission gave meanwhile, because the engine offers no way to read whose order it is.

The helper has a second cost. A local, still, far-away helipad object is not in `allUnits`, `vehicles`, `entities`, `agents`, any trigger or Zeus's editable objects. `allMissionObjects`, `nearestObjects` at its own spot and the soldier's own `targets` and `nearTargets` do return it. Change of machine, join in progress and picking it up in Zeus were not probed, since it is not used.

`CombatModeChanged` fired in none of 12 changes by `setCombatMode`, `setUnitCombatMode`, `setBehaviour` and a waypoint, so a cancel on that event could not have worked either.

## What it leaves alone

- A `doFire` the mission gives while bCombat's task runs stands, also under hold fire: 24 of 24 on both builds.
- A `doFire` the mission gave before the task started, at the same enemy, stands too. The task's `doTarget` goes on top of it, and 12 of 12 still fired on under hold fire on both builds. Plain Arma does the same with a script's `doTarget`.
- A task at a different enemy than the mission's takes the mission's order away, on both builds. On master the soldier then fired on at the task's enemy under hold fire, 12 of 12. On the branch he stops, 0 of 12.
- If the mission orders `doFire` at another enemy in the same moment in which the task engages its own target, the task's order wins. That took 1 of 6 in one run. Reading the code, master has the same race.
- With line-of-fire safety on, a soldier whose lane was blocked when his task ended keeps `FIREWEAPON` locked for as long as he is under hold fire. That was built against the lingering `doFire`, and `test_lof_safety_crossing` asserts it. It is not needed any more. It also silences a mission's own `doFire` in that state. Left for a separate decision.

## Test

`test_fire_order` plays seven lanes side by side: hold fire for the group during the task, for him alone, after the task, across a `FIREWEAPON` lock that is lifted under BLUE, after a blocked lane with line-of-fire safety on, and the mission's own `doFire` at the same and at another enemy. On master the first five fire 15 or 16 rounds. On the branch they fire none, and the last two fire on. It passed 10 of 10 repeats.

Adding a test changes which tests share a mission at `-j 4`. In the new grouping `test_attack_codex` failed in three of three suites, and in 4 of 4 replays of that shard on master, with or without the new test. The cause is `test_framework_guards`, which stood 500 m from its first lane, in the band that lane needs unused. Together the two failed 3 of 6. With the framework guards moved to x 9510, their shard mates passed with it 6 of 6. That move is a commit of its own and touches the test alone.

## Fight measurement

Written before the runs. The question is whether fights lose fire.

- **Runs.** Master `8900e69` against the branch, and at the same moment master against itself. Fresh missions, random order, shipped burst lengths of 1.5 s and 4 s. The 24 against 24 scene on broken ground in both orientations, ten mission pairs. `bench_contact` with `open_200m` and `duel_120m`, six pairs each, three trials a mission.
- **Main measures.** Rounds fired per soldier and hits on the enemy per soldier, both sides together.
- **A real difference** is at least 3 standard errors over the mission pairs, with at least 9 of 10 pairs (11 of 12 in `bench_contact`) on one side, and larger than the control's own difference in the same batch.
- **A loss that should stop the change:** a real loss of 20% or more in rounds, or 10% or more in hits.
- **What this cannot see.** Earlier controls of this scene had standard errors of 8 to 10% in rounds and 3 to 4% in hits. Ten pairs will miss a loss under about 25% in rounds or 10% in hits. If the point estimate lies past the stopping loss without being a real difference, another ten pairs run and count together with the first.
- **Also reported, not decided on:** soldiers alive at the end, time to the first round.

### Results

No measure showed a real difference, and none was past the stopping loss once the extra duels were in.

| Rounds and hits a soldier | Master → branch | Difference, standard error | Master → master, same moment |
| --- | ---: | ---: | ---: |
| 24 against 24, ten pairs: rounds | 26.9 → 26.6 | −1%, 6% | 29.1 → 30.0 |
| ... hits | 1.62 → 1.67 | +3%, 5% | 1.69 → 1.73 |
| Fire teams at 200 m, six pairs: rounds | 16.3 → 16.2 | −1%, 11% | 16.5 → 14.5 |
| ... hits | 2.54 → 2.51 | −1%, 11% | 2.31 → 2.38 |
| Duel at 120 m, sixteen pairs: rounds | 7.4 → 6.1 | −17%, 18% | 5.5 → 6.4 |
| ... hits | 2.25 → 2.23 | −1%, 10% | 2.15 → 2.39 |

The first six duel pairs gave −24% rounds, past the stopping loss, so ten more pairs ran as written above. They gave −13%. The branch's 6.1 rounds lie within what master's own arms gave at the same moments, 5.5 to 7.4. The time to the first round moved by less than half a second in every scene, and survivors by no more than the control's.

Runs: `ab1-c5b3c88927fa` with control `ab1-35ffcfeaa734`, `ab1-2e20670c4c71` with `ab1-81395c47a7ae`, and the ten duels `ab1-51387f49cfc6` with `ab1-160e453302c2`. The branch was `b3fd14c`, which has the same mod files as the delivery. 30 fps, no script error. The logs stay in the author's worktree.

**Limits.** The 24 against 24 panel rules out a loss of rounds over about 20% and of hits over about 12% at three standard errors. The duel cannot rule out a loss of half the rounds. The test scenes hold no mission scripts that give `doFire`.
