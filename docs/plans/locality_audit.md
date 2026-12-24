# What bCombat leaves on a soldier who changes machine

[Mission tangentiality in the charter](../../AGENTS.md#1-charter-what-bcombat-is-and-is-not) · Merged in `f2b122f`, 24 December 2026 · Base `d8aa46d` · Work `claude/locality_audit`

## Decision and scope

A mission can move a squad from the dedicated server to a Headless Client and back at any time, also in the middle of something bCombat does. Many commands act only on the machine that called them. The old owner still holds them, the new one never sees them, and they come back with the soldier. The [framework guards](framework_guards.md) and the [skill fix](skill_baseline.md) each closed one such case. This record goes through all the others.

**One new fault, fixed.** A soldier who left in the middle of a peek's look, or of a cover walk by `moveTo`, faced the old point for good after he came back. Everything else is given back, harmless, or the engine's own doing. The probes also turned up [a fault that needs no transfer](#a-fault-that-needs-no-transfer): the fire task's order overrides hold fire. It is described here and not fixed. The three cases that started the audit, the danger fallback's pause, a burst cut by a transfer and a lost strong stance, are not bCombat faults.

There is no new setting. What a soldier does in a fight is unchanged.

## The table

**Read** means settled by reading the code. **Probed** gives the counts, on engine 2.22 between a dedicated server and one Headless Client. Unless it says otherwise the counts cover both directions, and the [probes](../research/probes/locality_audit/README.md) also ran with bCombat's `Local` handler taken out, to show the engine alone.

| State | Where it lives | When he leaves | On the new owner | When he comes back | Verdict |
| --- | --- | --- | --- | --- | --- |
| Speed cap of a fire pause, cover pause, throw, stop | Calling machine. Snapshot on the soldier there | Kept | No cap | Restored from the snapshot. Probed: 22 of 22. With the handler out the cap stays, 22 of 22 | No fault |
| Speed cap of the danger fallback, 4 to 8 s ([removed since](fallback_scope.md#who-is-left)) | Calling machine. No snapshot, the danger FSM releases it | Cap and FSM both stand still | No cap | The FSM goes on in the next frame and releases it. Probed: 25 of 25 after 21 to 46 s away, all walked 60 m when told | No fault |
| `MOVE`, `PATH`, `TARGET`, `AUTOTARGET`, `FSM` off | As the first row. Snapshots for task, stop, cover pause, hop, and locks owed to a mission | Kept | All on | Restored. Probed for `MOVE`: 22 of 22. A hop cut in stride leaves nothing on either machine: 5 of 5, and `test_hc_framework_guards` | No fault |
| `FIREWEAPON` off (line of fire) | As above | Kept | On | Restored. Probed: 16 of 16. With the handler out it stays off, 22 of 22 | No fault |
| Weak stance | Calling machine. Own tag, kept as a note | Kept | `Auto` | `Auto` again. Probed: 16 of 16. With the handler out he still has the old stance, 16 of 16 | No fault since the framework guards |
| Strong `setUnitPos` | bCombat never gives one. Set on one machine, and it reaches the new owner only sometimes | — | The stance, or `Auto` | What the new owner had | Engine. Lost by 7 of 22 soldiers with bCombat and 10 of 22 without |
| `doStop` and the cover hold | Order: lost at the transfer. Claim: on the soldier, dropped | Claim dropped, no command | No order. He rejoins the formation | No order and no claim. Probed: 22 of 22 each | No fault |
| `doMove` and its claim | The same | The same | No order | No order. Probed: 22 of 22 | No fault |
| `moveTo` of a cover walk | Calling machine | Kept | Nothing | Did not walk on: 0 of 11 within 40 s. Only 2 or 3 were clearly under way when they left | No fault seen, thin evidence |
| **`doWatch` a point, ended by bCombat** (a peek's look, a cover walk by `moveTo`) | Calling machine | The cleanup ran and skipped the command | No watch | **He turned back to the old point: 27 of 27 from the server, for as long as we looked (60 s and a 40 m walk)** | **Fault, fixed here** |
| `doWatch` a point, left on purpose (cover arrival, fire, throw, suppression) | Calling machine | Kept | No watch | Back. It would be there without a transfer too ([watch residue](../command_ownership.md#44-watch-residue)) | Not a locality matter |
| `doTarget` | Calling machine | Kept | No target of ours | Back while the enemy is near, 22 of 22. Dropped if he had moved 1500 m away, 5 of 5. Soldiers who stayed kept it, 5 of 5 | Harmless |
| `doFire` of the fire task | Calling machine | Kept | No order of ours. Held fire under `BLUE`, 48 of 48 | Back, and it overrides hold fire. Under `BLUE` 40 of 40 with a bare order fired again, and 5 of 8 from the real fire task. So do soldiers who never left | Not a locality matter, but a fault. See [below](#a-fault-that-needs-no-transfer) |
| `suppressFor` and the burst record | Order: calling machine. Record: on the soldier | Record dropped | No burst of ours. He fires as usual | At most the rest of the burst. Not told apart from his normal fire | Harmless |
| Unit combat mode, `BLUE` for an instant | Network | Set and given back within one call | — | — | No fault. Read. A `BLUE` set by hand crossed and stayed, 22 of 22 |
| Group combat mode | Network. bCombat never changes it | — | — | — | Read |
| Group behaviour `COMBAT` or `AWARE` (ambush, hearing) | Network, meant to stay | — | Crosses | Crosses | Read |
| Unit behaviour `AWARE` of a long stride, about 1 s | Network | The departing machine tells the others | Gives `COMBAT` back | — | No fault. Read, and `test_hc_long_strides`. See limits |
| Skill | Network, with the normal value published on the soldier | — | Gives the normal value back | — | No fault. `test_hc_skill_baseline`, also for a soldier who does not come back. See limits |
| Lean pose | Network. Public record on the soldier | A restore under way is dropped, the record stays | The maintenance tick restores him | — | No fault. Read |
| Cover reservations, halt clock, ambush pause | On the group, on one machine | The soldier's own reservation is released | Unknown to the new owner | A reservation has run out. A halt clock can be old, so a squad can count as halted a few seconds early. The ambush pause lasts 30 s at most | Harmless. Read |
| Per-frame handlers | Per machine | The hop's ends itself. The three shared ones drop a soldier who has left | Own handlers | — | No fault. Read, and the hop rows |
| Delayed callbacks | Per machine | Each checks `local`, or its own record, before it commands | — | A record from before the trip no longer matches | No fault. Read, all 13 call sites |
| Remembered times (last hit, last peek, cooldowns) | On the soldier, on one machine | Most are cleared | Start empty | The rest read as long ago | Harmless. Read |

**A soldier who never comes back** leaves nothing that acts. What his old machine still holds, the cap, the locks, the stance, the watch and a frozen danger FSM, has no effect on a remote soldier. What crosses the network, skill, a stride's behaviour and a lean, is given back by the new owner.

**No gap at the transfer.** The `Local` event came before any script could see the change: 0 late frames in 2,740 events, seen from a per-frame handler and from a scheduled script. `local` agreed with the event every time. A stance or a snapshot can therefore not be taken between the two.

## Engine facts

- **The danger FSM of a soldier who becomes remote stands still on the machine he left.** Its conditions are not evaluated, its state and local variables stay, and it goes on in the frame after he returns. A time limit in it has usually passed by then. Danger on the new owner starts an FSM of its own there. A condition such as `!local _this` in a danger FSM is therefore never true at the moment it is meant for. 25 of 25 soldiers.
- **`doWatch` a point belongs to the machine that called it** and comes back with the soldier. It has no end of its own: it overrode the formation's sector for the 60 s we looked and through a 40 m walk, with or without a transfer (5 of 5 each). `doWatch objNull` in the `Local` event on return ends it, 5 of 5.
- **`doStop` and `doMove` do not survive a transfer**, neither on the new owner nor on the old one afterwards. `doTarget` and `doFire` come back on the old one.
- **`setUnitPos` crosses only sometimes.** The other machine does not see it before the transfer. In 17 of 44 handovers it was lost, and then for the old owner as well. A mission that needs a stance should set it again in its own `Local` handler.
- A lone soldier's group changes owner within 0.01 to 0.06 s. A group of two or more takes 4 to 9 s.

## The fault and its fix

bCombat ends its own watch in two places: 3 s into the look that closes a peek, and at the end of a cover walk by `moveTo` under an engine `ATTACK`. Both cleanups run when the soldier leaves, find him remote and skip the command. The point stays with the old owner.

That was measured with a bare `doWatch`: 27 of 27 soldiers from the server turned from the formation's direction to the old point, 11 of them with bCombat's handler taken out. Real peeks cut during the look were too noisy to show it by themselves. After a walk, 5 of 10 soldiers who had left and 1 of 6 who had not faced within 45 degrees of the old point.

A player would see it as a soldier who keeps facing a wall or an empty field after a fight, on missions that move squads between machines. It lasts until something else gives him a watch.

`bcombat_fnc_watch_release` (`lib/unit.sqf`) now ends both watches. Called for a remote soldier it leaves the note `bcombat_watch_restore`. `bcombat_fnc_on_unit_local` settles the note on return, under the same conditions as before: alive and with no target assigned. A watch without one of bCombat's two marks is left alone, so a mission's own watch still returns.

Rejected: clearing every watch on return. It would take away the mission's.

| Check | Base | Branch |
| --- | --- | --- |
| `test_hc_framework_guards` W1, the look of a peek | Fails, turned to the point | Passes |
| W2, the watch of a cover walk | Fails, turned to the point | Passes |
| W3, a watch of the mission's own | Passes | Passes |

The test sets the marks its tasks set and lets the real cleanups run.

## A fault that needs no transfer

A `doFire` order overrides hold fire. The soldier goes on shooting at that enemy after his group is set to `BLUE`, and bCombat's fire task gives this order. Not fixed here: it has nothing to do with machines, and a fix changes what soldiers do in a fight.

Measured on the base with bCombat on. The enemy was visible at 120 m, passive and invulnerable, and the group went to `BLUE` 2.5 s after the order, or 8 s after the fire task had been ended.

| Soldiers | Fired on under `BLUE` | Rounds in 18 s |
| --- | ---: | ---: |
| Real fire task, never left | 15 of 16 | 21 to 25 |
| Real fire task, went to the client and back | 5 of 8 | 25 to 27 |
| No order, went to the client and back | 0 of 8 | 0 |

With bCombat off, a bare `doFire` did the same. The four who held fire did not have the enemy as their assigned target when `BLUE` came, so the task had probably not given them the order.

- **What does not end the order**: `doTarget objNull`, `doWatch objNull`, both together, `doFire objNull`, `doFollow` self, `doStop`, `doMove`, `setUnitCombatMode "BLUE"`, `suppressFor 0`, and `FIREWEAPON` or `TARGET` switched off for half a second. `forgetTarget` and an enemy out of sight for 5 s only pause it.
- **What does**: a new `doFire` at a helper object that is deleted at once. 4 of 4 fired no further round in 20 s.
- **Consequence in the code**: `bcombat_fnc_lof_cancel_fire_order` uses `doTarget objNull` and `doWatch objNull`, so it does not cancel the `doFire`. It runs when permission to fire is withdrawn and when a friend blocks the lane. *Verify*: whether a blocked soldier fires again at the old target once his fire lock is lifted.
- *Verify* also that the order ends with the target's death.

## Limits

- **Only server and Headless Client were measured.** A player's own machine runs the same code. That part is read, not probed.
- **A new owner without bCombat, or with it switched off,** does not give back a lowered skill. A player who takes over a suppressed soldier is the same case. Fixing it needs the old owner to act before he leaves, which it learns too late, or the server to act for others.
- **A client that drops within the 1 s of a long stride** cannot tell the others, so `AWARE` can stay. *Verify*: not reproduced.
- **`moveTo` under `ATTACK`** has thin evidence, see the table.
- **Event handlers that run inside the engine's own network processing** were not measured for the gap at the transfer.

## Results and handoff

| Check | Base | Branch |
| --- | --- | --- |
| `hemtt check`, `hemtt build --no-bin`, self-test | | Pass |
| `test_hc_framework_guards` | 0 of 10. Only W1 and W2 fail, each time | 10 of 10 |
| `test_hc_locality`, alone, base and branch in turn | 14 of 16. Four more repeats skipped because the client connected too late | 16 of 20 |
| Full suite, `--hc -j 4` | | 92 of 95, no script errors, `test_hc_locality` passed |
| `test_c3_hop_guards`, repeated without a client | 10 of 10 | 10 of 10 |
| `test_attack_cover`, the same runs | 7 of 10 | 8 of 10 |
| `test_initiative`, the same runs | 10 of 10 | 9 of 10 |

The full suite's three failures are the three tests repeated below it. `test_attack_cover` and `test_initiative` are known to be unreliable. `test_c3_hop_guards` failed once because the engine gave no `ATTACK` before the test began its hop. It did not fail again.

`test_hc_locality` fails now and then on the base as well. On the branch, three of the four failures were the known "new destination and real progress" and one was "observed a real stride before transfer" with the check after it. The base failed once on each of the first two. In an earlier run beside `test_hc_framework_guards` the branch passed 7 of 10: two were "real progress" and one was "fire bearing". The change is an unlikely cause. One traced run of `test_hc_locality`, `test_hc_cover_launch` and `test_hc_long_strides` never called the new function. Only `test_hc_framework_guards` did.

There is no benchmark. The change acts only when a soldier changes owner, and no benchmark moves soldiers between machines.

**Next action** — Merged in `f2b122f`. Still to decide who takes the [hold-fire fault](#a-fault-that-needs-no-transfer). The change has not been played.
