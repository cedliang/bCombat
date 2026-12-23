# Long strides while Arma's alarm is up

[Movement fluidity](../decision_roadmap.md#movement-fluidity) · Experimental prototype, 23 December 2026 · Base `c1302e7` (master `c95a855` plus test fixes, nothing under `addons/`) · Work `claude/alarm_strides` · Extends [long strides](long_strides.md)

## Decision and scope

In ten 24 against 24 assaults master's squad leaders stood on their MOVE route without a bCombat task late in the fight far more than v1.25's: 40 stalls of 10 s or more (769 s) against 17 (232 s). Arma's alarm was up through every one of them (baseline report on `claude/teamfight_harness`: `git show claude/teamfight_harness:docs/research/larger_fights_baseline.md`). [Long strides](long_strides.md) shorten exactly such stops, but cannot act under the alarm: a soldier reads COMBAT whatever he was ordered, so a borrowed AWARE changes nothing.

The question: does switching off the soldier's `AUTOCOMBAT` for the planning moment, with or without the borrowed AWARE, let an alarmed soldier plan a long stretch of his route, and does he keep walking it once the alarm applies to him again? If so, does it shorten the late stall in the 24 against 24 panel, and at what cost?

Unchanged: everything without the alarm, player-led squads, every waypoint type but MOVE, mission locks, hold-fire modes, `doStop`, `forceSpeed`, captives and the rest of what long strides already refuse.

## Engine probes

[`docs/research/probes/alarm_strides/`](../research/probes/alarm_strides/) holds the fixture, runner and readers. bCombat is installed but excluded (`bcombat_allowed_sides = [civilian]`), so only the probe touches the soldiers. Nine squads of six per mission, 2 km apart, on a MOVE waypoint 500 m north over open VR ground. An opponent shows himself 80 m ahead for 6 s and the leader is told of him, then he lies inside a ring of walls 250 m ahead, alive and known, so Arma's alarm stays up. Each arm treats a leader who has stood 6 s on his MOVE route with the alarm up, and the probe follows him every frame. A control squad records the same moments untreated. Seven missions, one per case, 150 s each, 23 December 2026, server 2.22, 30 frames a second (mean 29.9–30.3, lowest 27.0–29.4 on the `fps` rows; the machine was shared, the rate is what an unloaded no-client server gives).

```sh
R=docs/research/probes/alarm_strides/run.py
python3 $R stride --case AWARE-control.ac.accb,COMBAT-control.aware.ac,COMBAT-acnb.ac3.accb,AWARE-control.ac.ac-none-all,AWARE-control.ac.ac-round,AWARE-control.ac.ac-hit,AWARE-control.ac.ac-view --window 150 --rotations 1 -j 2 --out tmp/as/b1
python3 -I docs/research/probes/alarm_strides/read.py tmp/as/b1
```

All seven missions logged a script error in the probe's own end-of-mission squad summary (fixed since), so the runner set them aside. Every treated stop and path had already been logged, and `read.py` reads them from the RPTs.

| Treated leader stops under the alarm | Stops | Path within the moment | First path, m (median) | Reads after | Moved 2 m within 5 s | Moved in 20 s, m | Next stop after, s | Walked to it, m |
| --- | ---: | ---: | ---: | --- | ---: | ---: | ---: | ---: |
| Ordered AWARE, AUTOCOMBAT off until the first path (`ac`) | 143 | 114, after 0.07 s | 235 | COMBAT, all | 98 | 66.9 | 21.6 | 86.7 |
| The same, given back inside `PathCalculated` (`accb`) | 16 | 13, after 0.03 s | 233 | COMBAT, all | 11 | 68.0 | 22.2 | 87.6 |
| Ordered AWARE, untreated (`control`) | 87 | – | – | – | 4 | 24.6 | 17.8 | 25.0 |
| Ordered COMBAT, AUTOCOMBAT off and AWARE borrowed (`ac`) | 17 | 14, after 0.07 s | 291 | COMBAT, all | 8 | 62.1 | 22.6 | 80.8 |
| The same, given back inside `PathCalculated` (`accb`) | 16 | 13, after 0.03 s | 262 | COMBAT, all | 8 | 52.4 | 19.2 | 81.5 |
| The same, off for 3 s whatever happens (`ac3`) | 17 | 14 | 263 | COMBAT, all | 15 | 74.0 | 22.2 | 84.2 |
| Ordered COMBAT, AWARE borrowed only, as merged (`aware`) | 16 | 0 in 1 s | – | COMBAT | 1 | 20.3 | 17.0 | 25.1 |
| Ordered COMBAT, AUTOCOMBAT off only (`acnb`) | 17 | 0 in 1 s | – | COMBAT | 1 | 24.8 | 16.6 | 25.1 |
| Ordered COMBAT, untreated (`control`) | 19 | – | – | – | 1 | 24.7 | 18.6 | 24.9 |

| Squads over 150 s, alarm up throughout (range of the case medians) | Squads | Leader gain, m | Mean gain, m | Slowest man, m |
| --- | ---: | ---: | ---: | ---: |
| Leader treated (`ac`, five cases) | 24 | 423–457 | 309–363 | 200–281 |
| Leader and followers treated (`ac`, `-all`) | 6 | 455 | 372 | 302 |
| Untreated (`control`, six cases) | 18 | 160–209 | 138–190 | 114–168 |
| Merged treatment or AUTOCOMBAT off alone (`aware`, `acnb`) | 6 | 159–165 | 143–148 | 121–130 |

- **Confirmed: switching AUTOCOMBAT off lets the order show.** With AUTOCOMBAT off a leader ordered AWARE reads AWARE at once under the alarm, in all 159 stops treated so. About 80% got a path within the 1 s, a median of 0.07 s after the switch, and every one of these 159 paths read in AWARE ran to the waypoint (`read.py` paths table, end within 5 m of it in 159 of 159). Untreated leaders plan 25 m trips.
- **Confirmed: a leader ordered COMBAT needs both.** AUTOCOMBAT off alone leaves him in COMBAT (17 of 17) and so does the borrowed AWARE alone (16 of 16). Neither gives a path within the second. Both together give a path as long as an order of AWARE does.
- **Confirmed: the long path survives the restore.** He reads COMBAT again as soon as AUTOCOMBAT is back, in every case, and keeps walking: 81–88 m to his next stop, 19–23 s later, against 25 m and 17 s untreated. He does not walk the whole path: he stops on the way, and his next COMBAT paths are about 45 m long instead of 25 m. Over 150 s the leader gains 450 m against 160–210 m.
- **Confirmed: the shortest window is the first path.** Giving AUTOCOMBAT back inside the `PathCalculated` handler (`accb`) gives the same path and walk as giving it back a frame later (`ac`). Three seconds off (`ac3`) adds nothing. About 20% of moments end after 1 s without a path, and nothing changes then.
- **Confirmed: the alarm never lapsed** in any squad within 150 s with the opponent alive, hidden and known (0 lapses).
- **Confirmed, cost: the leader leaves his squad behind.** With only the leader treated the slowest man gains about 270 m while the leader gains 450 m. Treating followers too (stood 2 s, more than 3 m from their place) gives them 26 m paths instead of 7 m and moves them 42 m in 20 s instead of 20 m, but the slowest man still gains only 302 m. Neither keeps the squad together in open ground. Untreated, leader and slowest stay about 40 m apart.
- **Confirmed: a round, a hit or a new enemy 1.5 s into the walk does the same as on an untreated walk.** 18 stimuli per arm, 9 on control. Speed stays at about 5 m/s for 2 s after a near miss or a hit in both. A second opponent standing up 60 m ahead slows 4 of 18 below 0.5 m/s within 2 s, against 3 of 9 untreated. All read COMBAT 1 s later. (By then the moment had long ended: these test the walk, not the moment.)
- **Verify: what a round inside the moment does.** No probe stimulus landed inside the 0.07 s. The build ends the moment at the first incoming round or hit, so Arma's reaction is never held back.

**AUTOCOMBAT across a change of machine** (`probe_handoff.sqf`, server and one Headless Client, 16 trials, two at each delay, run `tmp/as/h1`, 23 December 2026, shared machine). Each trial is a squad of three: A has AUTOCOMBAT switched off and back on a set delay before `setGroupOwner` (or still off at the transfer), B has it off for good as a mission would leave it, C is untouched.

```sh
python3 docs/research/probes/alarm_strides/run.py handoff --case default --hc --window 10 --rotations 1 -j 1 --out tmp/as/h1
python3 -I docs/research/probes/alarm_strides/read.py tmp/as/h1
```

| Delay after the restore, s | Server before (A B C) | HC on arrival | HC 3 s later | Server's view while remote | Server once back |
| --- | --- | --- | --- | --- | --- |
| still off at the transfer (2 trials) | off off on | on on on | on on on | off off on | off off on |
| 0, 0.02, 0.05, 0.1, 0.2, 0.4, 1 (14 trials) | on off on | on on on | on on on | on off on | on off on |

- **Confirmed: `disableAI "AUTOCOMBAT"` is local to the machine that set it and does not travel.** On the HC all three read AUTOCOMBAT on, on arrival and 3 s later, in 16 of 16 trials, including the soldier still switched off at the transfer and the one a mission switched off for good. The server keeps its own setting while he is away and it applies again when he comes back: A, transferred while off, is still off on the server after his return (2 of 2).
- So a restore cannot be lost on the way to a new owner, unlike CARELESS ([cover freeze](cover_freeze.md)): the new owner never sees our switch. What must not be lost is the departing machine's own snapshot, which `on_unit_local` gives back when he returns. `test_hc_alarm_strides` checks both ends.
- A mission's own AUTOCOMBAT lock does not reach a Headless Client either (B). That is the engine's behaviour and the mission's to handle. On the HC bCombat sees AUTOCOMBAT on and treats the soldier as unlocked, as Arma does.


## What was built

| Situation | Result | Reason |
| --- | --- | --- |
| Leader of an AI-led squad on a live MOVE waypoint, alarm up, ordered AWARE or COMBAT, stood on the spot for 10 s, quiet for 5 s | AUTOCOMBAT off for the planning moment; AWARE borrowed only if he was ordered COMBAT; both given back at the first path or after 1 s | The case this is for |
| A round past him, or a hit, during the moment | Ends at once, in the same frame | Arma's own reaction to fire must not wait for us |
| Round, hit or his own sighting of an enemy in the last 5 s, or suppression above 10 | No planning | A leader under fire or looking at an enemy keeps Arma's trip from cover to cover |
| Follower under the alarm | Left to Arma | The probe's follower treatment gains about 30 m for the slowest man in 150 s and does not keep the squad together (see Engine probes) |
| Mission disabled AUTOCOMBAT | No stride at all, lock untouched | The lock belongs to the mission. Long strides already refused it |
| Ordered SAFE or CARELESS under the alarm | No planning | Only AWARE and COMBAT orders keep the merged strides' meaning |
| Player-led squad, HOLD, GUARD, SENTRY or any waypoint but MOVE, hold fire, `doStop`, `forceSpeed`, captive, fleeing | As for long strides: no planning | Unchanged checks in `can_stride` |
| No alarm | Exactly the merged long strides | The alarm branch is only reached when `combatBehaviour group` reads COMBAT |
| Soldier dies, leaves the squad, or bCombat is switched off in the moment | AUTOCOMBAT back at the end of the moment | `stride_end` runs from the moment's own wait, whatever happened |
| Soldier changes machine in the moment | The new owner has AUTOCOMBAT on; the departing machine keeps its snapshot and gives it back if he returns | The switch is local to the machine (handoff probe, 16 of 16) |

All of it is in [`lib/stride.sqf`](../../addons/main/lib/stride.sqf): `can_stride` takes the alarm branch, `stride_alarm_quiet` reads what the leader perceived himself (`bcombat_suppression_time`, `bcombat_last_hit`, suppression, and `targetKnowledge` of his `targets` for a personal sighting), `stride_try` saves AUTOCOMBAT with `save_ai_state` under `bcombat_stride_ai_state`, `stride_end` gives it back with `restore_ai_state`, and `stride_interrupt`, called from `bullet_incoming` and the Hit handler, ends the moment early. `on_unit_local` restores the snapshot when the soldier comes back to a machine that kept one. Both steps go to the decision log as activity `stride`, phase `planning` (reason: leader) and `walking` (reason: path, timeout or fire), trigger `alarm`, which the teamfight observer copies into its event lines. [Command ownership](../command_ownership.md) has the row.

**Settings.** **Experimental: Long Strides Under Alarm** (`bcombat_allow_alarm_strides`, on by default on this branch) under Cover & Stance, needing **Long Strides in Combat**, and **Long Strides Under Alarm Pause** (`bcombat_stride_alarm_pause`, 10 s, 5 to 30) in the Advanced menu. 10 s, not the quiet strides' 20 s, because the stall the baseline counts starts at 10 s: on master a leader stood still on MOVE without a task for 20 s about once a mission, for 10 s about 3.5 times (`fights.py --stand`, 20 missions of the two baseline runs).

**Why the leader alone.** The stall the baseline counts is the leader's, and a follower's formation trip ends at a slot that moves only when the leader does. Treating followers too gave each a 26 m path instead of 7 m, but over 150 s the slowest man gained 302 m against 270 m, with the leader at 455 m either way. This is a choice to revisit with a leash (Remaining work).

**Known limits.** For the moment itself, at most 1 s, every bCombat predicate that asks `checkAIFeature "AUTOCOMBAT"` sees a mission lock and holds back: escalation, attack pause and interruption, cover extension, formation refresh, position travel and contact. The moment ends at the first round or hit, so this costs a reaction only to a new sighting in that second. A mission that disables AUTOCOMBAT during the moment has its lock lifted with ours, as for every save and restore pair in bCombat.

## AUTOCOMBAT ownership as built (`40d06fe`)

- **When it is switched off.** In `stride_try`, for the leader of a local AI-led squad under Arma's alarm, once `can_stride` passes. `can_stride` refuses a soldier whose AUTOCOMBAT is already off, so a mission's lock is never touched (case G5 in `test_alarm_strides`). `save_ai_state` records only what was on and switches that off, under `bcombat_stride_ai_state`, on this machine.
- **For how long.** Until the first `PathCalculated` (median 0.07 s in the probe), `bcombat_stride_window` (1 s), or the first incoming round (`bullet_incoming`) or hit (`eh_hit`), which call `stride_interrupt`, whichever is first. `stride_end` then calls `restore_ai_state`, which switches it back on and drops the snapshot.
- **Every exit.** The end is driven by the moment's own `CBA_fnc_waitUntilAndExecute`, so it runs whatever happened to the soldier. bCombat switched off, a change of group and death are checked by E2, E3 and E4. After a death the snapshot is dropped without `enableAI`. A deleted soldier leaves nothing to restore (untested). A player taking over the squad or the soldier in the moment changes nothing: the restore still runs within 1 s (untested). A change of machine in the moment: `stride_lost` drops the record and handler, the snapshot stays on the departing machine, and `on_unit_local` restores it if the soldier comes back. The new owner has AUTOCOMBAT on, because the switch is local to the machine (handoff probe). `test_hc_alarm_strides` H1 to H3 check a transfer inside the moment and 0.05 s and 0.3 s after it.
- **A mission lock set inside the moment** is lifted with ours, as for every save and restore pair in bCombat.

## What would count as success in the panel

Written down on 23 December 2026 at 17:20, before the panel ran. Each frame cap is judged alone, ten mission pairs each, master `c95a855` against the build. "Same build" figures are master against itself on the old machine (`ab1-56e41edb9bf2`, ten pairs at 30 fps). A fresh reference at both caps is with the coordinator.

**It helps** if the first row holds and at least one of the next two does.

| Measure | Needed | Same build |
| --- | --- | --- |
| Leader stall seconds, stands of 10 s or more (`recount.py`) | Lower in 8 of 10 pairs and by 25 s per mission or more on average | mean −2 s, median +26 s, sd 58 s per pair |
| Leader still on MOVE without a task, six or fewer defenders | Lower by 0.10 or more on average | −0.07 |
| All seconds a leader stands free on MOVE, whatever the length | Lower in 8 of 10 pairs | 179 against 171 s per mission |

The second and third rows are there because a stride ends a stand after 6 to 12 s, so many stands leave the "10 s or more" count by construction.

**It changes the fight** only if the squad moves too. Leaders are 14% of attacker time (teamfight review, not recounted here). So the panel also reports sustained stops, standing time by role and state, and the followers in the 10 s after a stride against the 10 s after a long stand: how many move, how far they get, and whether those in a cover hold leave it. A build that passes the leader rows and leaves the squad rows where they were is a partial result and will be called one.

**It costs too much** if any of these happens.

| Measure | Failure | Reference |
| --- | --- | --- |
| Leader hit or killed in the 10 s after a stride | Three or more, and a share more than twice that after Arma's own set-off on master in the same run | On master 8 of 200 set-offs were followed by a hit and 4 by a death, 2 and 2 of 110 long stands |
| Leader exposed in the 10 s after a stride | Share more than 0.05 above Arma's own set-off | 0.12 to 0.23 after a set-off, 0.06 to 0.13 after a long stand |
| Leader hits and deaths over the whole fight | Higher in 8 of 10 pairs, or half as many again in total | 19 and 21 hits, 6 and 5 deaths per ten missions |
| Attackers alive at 150 s | Lower by more than 0.05 on average, or in 8 of 10 pairs | −0.05 |
| Defenders alive at 150 s | Higher by more than 0.06 on average, or in 8 of 10 pairs | +0.06 |
| Leader 50 m or more ahead of his followers' centre | More than 11.3 s per mission, v1.25's figure | 0 to 1.6 s on master |

The walk is compared with Arma's own set-off as well as with a long stand, because a man who walks is seen more than one who stands behind a wall. Late in the fight hits cannot decide anything on this field: in the four baseline builds a free leader took none in 1,859 s of walking and none in 2,954 s of standing.

## Why the pause is 6 s

The first build waited 10 s. That could not have shown a success. The pause starts at the first maintenance pass that finds the leader free, and passes are 3 s apart, so a 10 s pause acts 12 to 15 s after he stopped. Replaying the rule on master's own stands, and assuming every stride ends the stand it acts on:

| Leader stall seconds in ten missions | Now | Pause 10 s | Pause 7 s | Pause 6 s | Pause 6 s, leash 50 m | Pause 6 s, leash 25 m |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Master, `ab1-f6a503c2a9af` head | 769 | 557 | 425 | 261 | 272 | 391 |
| Master, `ab1-56e41edb9bf2` base | 574 | 440 | 349 | 163 | 159 | 242 |
| Master, `ab1-56e41edb9bf2` head | 554 | 473 | 369 | 223 | 221 | 271 |

The best case at 10 s is 8 to 21 s per mission. The standard error of master against itself over ten pairs is 18 s. At 6 s he acts 6 to 9 s after stopping. This is an estimate from old ticks (inferred): it assumes he always sets off, and it counts neither new stops nor stops a longer walk saves.

**The caveat.** 6 s was chosen from a replay of the same panel it is judged on. The judgement rests on fresh runs and on the measures above, fixed before them. It also changes what he does, not only how often. Arma's own short trips under the alarm come with stops of about 8 to 10 s, so at 6 s most of those stops become strides and the leader advances with short pauses instead of bounding. The leash and the 5 s of quiet are then the only brakes. The pause is a setting, so a playtest can compare 6 and 10 without a new build.

## Results and handoff

**Status: unfinished.** The host was shut down for a memory upgrade on 23 December before the guard tests passed and before the 24 against 24 panel ran. The handoff for the successor is in [`docs/research/probes/alarm_strides/HANDOFF.md`](../research/probes/alarm_strides/HANDOFF.md), with every planned run and its command.

**Automated checks on `40d06fe`.** `hemtt check` passes with no warnings. `run_tests.py self-test` passes. The guard tests have not passed yet. Their last run used an earlier revision, before `40d06fe`'s fixes, and both failed in their setup. No leader ever became free to plan: `formation_engaged` held him for an attack target he could no longer see, and an opponent behind low walls stayed in view. `40d06fe` addresses both, but neither guard test has run on it. `test_hc_long_strides`, untouched here, failed once in two runs: a follower read AWARE 3 s after a transfer that happened just after a stride ended (`tmp/as/t2.log`). It passed 16 of 16 in other worktrees' histories. The likely cause is the merged strides' known race: AWARE arriving at the HC more than 1 s after `stride_adopt` looks. Repeat it on base and branch before blaming this change. Neither the full suite nor the test repeats have run.

**Quiet strides unchanged? `bench_stride`, base `c1302e7`, head `40d06fe`, 3 repeats, 4 lanes** (`.hemttout/test/ab/ab1-60fcc0c52810`, PERF fps 30.1, fpsmin 16.7–27.0, ratiomin 0.92–0.93, shared machine). The open lane with no opposition is unchanged: mean northward gain 83.3 against 83.3 m. The walled lane without opposition gained 72.2 against 61.3 m, inside its spread (base 55–66, head 66–83). The two lanes whose opposition goes after 24 s, where the alarm is up, gained 43.4 against 39.2 and 15.2 against 9.2 m. Over all lanes the gain is +5.3 m (3 of 3 repeats higher) and there are 3.3 fewer pauses (3 of 3 lower). There is no A/A run, so this is one run.

**Cohesion on the baseline panels, before any alarm stride** (`fights.py` on the baseline's two runs, 10 missions per build column, 30 fps no-client). A leader spends 0 to 1.6 s per mission 50 m or more ahead of his followers' centre on master, against 11.3 s on v1.25. He spends 21 to 35 s per mission 25 m or more ahead on master, against 62 s on v1.25. No leader was 100 m ahead in either. The 24 against 24 field is 166 m deep, so the probe's 150 to 180 m lead in 500 m of open ground cannot happen there as such. The panel must show how far it goes on that field.

**Remaining work**, in order: guard tests on `40d06fe`, the cohesion probe (`probe3.sh`: two leashes and v1.25's re-issued `doMove` as arms), the panel with cohesion, then the full suite and the test repeats. Decision rules are in the handoff.
