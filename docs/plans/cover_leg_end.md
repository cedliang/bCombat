# Ending a run to cover under an engine ATTACK

[Research behind it](../research/late_orders.md#k2-explained-23-december) · 23 December 2026 · Base `67a037c` (v1.29) · Work `claude/test_reliability`, `9959c8c` (mechanical) and `6b6bcb9` (behaviour) · Awaiting review

## Decision and scope

A soldier in an engine `ATTACK` runs to cover. Something more urgent calls him off: he returns fire, dodges a grenade, or his mission gives him a new order. He stops, stands for a few seconds, and then walks to the abandoned spot after all. If the mission's order arrived under the `ATTACK`, it is lost.

The fix ends the run for good and leaves such an order to him. Nothing else changes: when cover moves are called off, which task may do so, how a run starts, and the interruption of an `ATTACK` at the start of a run all stay as they are. So does a run that ends because it timed out ([known limits](#known-limits)).

## Evidence before implementation

`test_attack_cover` K2 failed by turns with this fault. Its check watched the soldier for 6 s, and half of them set off again later than that.

- **Confirmed.** After the cleanup's `doStop` the soldier stops, but `expectedDestination` still reads the spot with `LEADER PLANNED`. He sets off for it 3.7–7.9 s after the stop. On v1.29, 40 of 42 soldiers reached the spot within 20 s of being called off by `task_clear`, 7 of 9 after a fire task took over, and 9 of 9 when a mission `doMove` had arrived under the `ATTACK`.
- **Ruled out.** The study's candidate, a `moveTo` repeated just before the `doStop`: he walks on with one `moveTo` or two, whatever the time between them.
- **Inferred.** The engine keeps the destination of a `moveTo` in the context of the command it was given under, so a `STOP` buried below the `ATTACK` cannot clear it.

## Proposed change

At the cleanup of a preempted cover move, just before the `doStop`: if the leg was a `moveTo`, an engine `ATTACK` is up and the plan still lies within 2.5 m of the spot, interrupt the `ATTACK` first. The interruption is the existing one: the soldier's own combat mode goes to `BLUE` and back in one frame ([record](attack_tactical_authority_synthesis.md)). The engine then starts its `ATTACK` afresh from where he stands.

The guards are those of the existing interruption (`bcombat_fnc_can_interrupt_attack`): an AI-led squad, a followable waypoint, no mission lock, no hold-fire mode, no grenade evasion, no speed limit from elsewhere. The speed cap the cover task itself set does not count against it. When a guard refuses, the cleanup does what it did before.

While the `ATTACK` is off, the command below it shows.

| What lies under the `ATTACK` | Expected result | Reason |
| --- | --- | --- |
| Nothing, or a `STOP` | `doStop` as before | The `STOP` can only be the hold he was leaving or bCombat's own |
| `MOVE`, and this cover move gave a `doMove` earlier | `doStop` as before | It is bCombat's own leg, buried when the `ATTACK` came |
| `MOVE`, and it did not, or any other command | No command. The claim is dropped and he carries out the order | Orders come before formation and initiative |

| Alternative tried on v1.29 | Reached the abandoned spot |
| --- | --- |
| Interrupt the `ATTACK`, then `doStop` (chosen) | 0 of 36 in the probe, 0 of 48 as built |
| `moveTo` to where he stands, after the `doStop` in the same frame | 0 of 3 and 2 to 3 of 9, some after a further 6 m |
| The same before the `doStop` | 5 of 12 |
| `moveTo` to a point near him | 3 of 9 |
| `setDestination` to where he stands | 8 of 9 |
| `doMove` or `move` to where he stands | 8 of 9, 7 of 9 |
| `doTarget objNull` | 8 of 9 |
| `doFollow` to the leader or to himself, at once or later | 8 or 9 of 9 |
| `PATH` off and on | 9 of 9 |

**Command and owner.** The cover move is the only issuer. It writes `setUnitCombatMode` twice in one frame on a local soldier whose claim it still holds, and restores the mode it read. There is nothing to hand back later and nothing to transfer. See [command ownership §2.1 and §4.10](../command_ownership.md#410-under-an-engine-attack-domove-does-not-move-a-soldier--confirmed-probe--handled-roadmap-a12).

**Switch.** `bcombat_cover_end_leg` (script global, on) restores the old behaviour for a comparison. It is not a CBA setting: a player has no reason to choose the fault.

## Implementation and verification

| Step | Functions or files | Check and expected outcome |
| --- | --- | --- |
| Mechanical (`9959c8c`) | The combat-mode pulse moves out of `bcombat_fnc_cover_travel` into `bcombat_fnc_attack_pulse` (`task.sqf`) | Same commands in the same frame |
| Behaviour (`6b6bcb9`) | `bcombat_fnc_cover_end_leg` (new), `bcombat_fnc_task_move_to_cover_cleanup` (`task.sqf`); `_ownCap` in `bcombat_fnc_can_interrupt_attack` (`predicates.sqf`); `ownMove` in `bcombat_fnc_cover_issue_move` and `bcombat_fnc_cover_end_move` (`owner.sqf`) | `test_attack_cover` K2, K2o, K2p |

`test_attack_cover` K1 and K2 now run in nine squads side by side. K2 asks that none of the soldiers called off comes within 6 m of the spot in the next 14 s. The `ATTACK` itself may take him a few metres that way. K2o hides a mission's `doMove` under the `ATTACK` and asks that it is the soldier's command afterwards, with bCombat's claim gone. K2p asks that a player-led squad's `ATTACK`, which may be the player's Engage, is not interrupted.

**In play:** watch a soldier who breaks off a run to cover to shoot or to dodge a grenade while his squad attacks. He should fight from where he stopped or go on with the attack, not turn round and walk to the cover he had given up. If the change has gone wrong, such soldiers will stand idle after breaking off, or stop engaging for several seconds.

## Known limits

- **A cover move that times out under an `ATTACK` still walks on.** 23 of 25 soldiers in the probe went on to the spot after bCombat had given it up. The same interruption would probably end it (*inferred*, not tried). It is a separate change: how often runs time out in a fight, and what more interruptions would cost, was not measured.
- **About a fifth of the cover moves in `test_attack_cover` K1 do not arrive**, on v1.29 (227 of 288 arrived) and with the fix (228 of 288). It was no rate for fights, where 1% of all cover moves failed this way. Later the `moveTo` was given again sooner and 142 of 144 arrived ([study](../research/cover_under_attack.md)).
- **The end of a cover hold can wipe a mission's order** *(found 24 December, on v1.29 and the branch alike, not fixed)*. While an `ATTACK` covers a personal `doMove`, `bcombat_fnc_task_rejoin` still takes the soldier for one standing on bCombat's own `STOP`. Its `doFollow` clears the order underneath ([counts](#results-and-handoff)). The branch asks what the `ATTACK` covers only when it calls off a run.
- **A cover move that timed out under an `ATTACK` walked on** (23 of 25). *Fixed on 24 December with [the hand-back](handback_keeps_order.md#a-run-that-times-out)*, which comes in the same frame and interrupts the `ATTACK`: 0 of 26.
- **About a fifth of cover moves under an `ATTACK` do not arrive**, on v1.29 (227 of 288 arrived) and with the fix (228 of 288). `test_attack_cover` K1 prints the count.
- **The end of a cover hold could wipe a mission's order**, on v1.29 and this branch alike ([counts](#results-and-handoff)). *Fixed on 24 December*: [record](handback_keeps_order.md).
- Where a guard refuses the interruption, the old behaviour stays: in a player's squad, under a waypoint that is not followable, in a hold-fire mode, or with a speed limit from elsewhere.
- Moves given by `doMove` are not affected, and neither is a run that has planned its way elsewhere by the time it is called off.

## Results and handoff

All on Arma 3 2.22.154089, Linux dedicated, 23 and 24 December 2026.

| Check | v1.29 | With the fix |
| --- | --- | --- |
| `test_attack_cover` as corrected, sixteen fresh missions at once | 0 of 16 passed, each on K2 | 16 of 16 passed |
| The same, on the branch with master `d8aa46d` merged in | not run | 63 of 64 passed; one failure [not explained](../research/suite_reliability.md#full-runs-of-23-december) |
| Soldiers called off who came within 6 m of the spot in 14 s (the missions of the first row) | 87 of 106 | 0 of 102, the nearest 7.6 m |
| `test_attack_cover` as released, sixteen missions | 8 of 16 passed | not run |
| Full suites at `--hc -j 4` | [see the reliability report](../research/suite_reliability.md#full-runs-of-23-december) | the same |

Deliberate breaks, two missions each: without the guard for a player's squad K2p fails, and with the soldier's own order ignored K2o fails. With `doMove` in place of `moveTo` K1 fails. With halt cover refusing soldiers under an `ATTACK` K3 fails.

**Behaviour comparison**, v1.29 against the branch. **Where counted, the benchmarks never reach the changed code, so they show neither gain nor harm.** The behaviour shows in `test_attack_cover` alone.

- `ab1-3be52f9ea357`, the attack benchmarks, 6 repeats, 135 comparable metrics: changes in both directions. The largest are `attack_openings_codex/gain` 15.58 → 13.31 (lower in 6 of 6 repeats), `attack_red/wCovMove` 1.04 → 0.51 (lower in 5, higher in 1) and `attack_red_damage/wAlive` 4.83 → 4.08 (lower in 5, equal in 1, 12 fights a side).
- `ab1-79a967af04fd`, the attack openings only, 12 repeats, 96 trials a side: `gain` 18.56 → 17.36, lower in 9 repeats and higher in 3. Everything else level.
- `ab1-69fb8bdccec1`, the attack, contact, advance and successive-cover benchmarks, 3 repeats, the branch with master merged in and a log line for every ended cover task. 573 cover tasks ended. 25 of them had run as a `moveTo` under an `ATTACK`, and **none of the 25 was called off**. So the fault this change mends is rare in fights of this size.

**`gain` measures something else, and points at another fault.** It is the ground a soldier makes on an order the benchmark gives him 22 s after his cover hold began. The hold may last 20 s, and bCombat's maintenance looks every 3 s, so in some missions the hand-back comes after the order. An `ATTACK` still covers that order, and the hand-back's `doFollow` then wipes it.

| Hand-back of the hold | v1.29: order lost (gain under 5 m) | Branch |
| --- | --- | --- |
| Before the order | 1 of 99 | 5 of 106 |
| After the order | 5 of 6 | 19 of 20 |

In `ab1-69fb8bdccec1` the hand-back came after the order in all three missions of the branch and in none of v1.29, and `gain` read 18.47 → 2.10. It depends on where in its 3 s round the maintenance is when the hold begins, not on the build. The table takes `ab1-79a967af04fd`, `ab1-69fb8bdccec1` and three single runs of the attack openings. It leaves out the trials whose hand-back came 22 to 23 s after the start, too close to the order to say which was first.

**Not checked.** No human playtest. Nothing at 60 fps, on a client machine, or with another mod that gives orders under an `ATTACK`.

**Next.** Coordinator's review. The two faults that stayed open here and the repair of `bench_attack_codex` are in [the record of the hand-back](handback_keeps_order.md).
