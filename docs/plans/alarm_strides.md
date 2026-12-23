# Long strides while Arma's alarm is up

[Movement fluidity](../decision_roadmap.md#movement-fluidity) · Experimental prototype, not recommended for merge, 23 December 2026 · Base `c1302e7` (master `c95a855` plus test fixes, nothing under `addons/`) · Work `claude/alarm_strides` · Extends [long strides](long_strides.md)

## Outcome

**Do not ship it. The mechanism works and the rule built on it does not help.** In ten mirrored 24 against 24 assaults per frame cap, leaders made 14 strides at 30 fps and 5 at 60 fps. Leader stalls of 10 s or more fell by 3 s and 8 s per mission, in 5 and 6 of 10 pairs. The bar written down beforehand was 25 s and 8 of 10 pairs. The squad's standing time did not clearly change.

The reason is in [what a leader stall is made of](#what-a-leader-stall-is-made-of). In this panel nearly half of master's leader stall is a leader who has fired in the last 3 s. The quiet standing a stride may act on comes in short pieces: 10 and 11 stretches of 9 s or more in ten missions. A stride needs 6 to 9 s of that before it starts. Even all the quiet standing together, 21 and 23 s per mission, is less than the bar, so no setting of the pause could reach it.

Two things are kept apart here, so that the first can be reused without arguing the second again:

- [What the mechanism does](#what-is-known-about-the-mechanism): measured, holds in the probe and in the fight.
- [Whether this rule should ship](#panel-results): no.

## What is known about the mechanism

- **It gives an alarmed leader a long path without an order.** AUTOCOMBAT off for a moment lets his order of AWARE show (an order of COMBAT needs AWARE borrowed as well). The path to the waypoint comes on the next frame, or not at all in about one moment in five. In the panel 15 of 19 strides got one within 0.25 s. *Measured.*
- **A stride is about 35 m on broken ground**, against 5 to 8 m for Arma's own next trip under the alarm: median 38 m and 34 m to his next stop of 2 s or more, at 30 and 60 fps. On open ground without fire it is 87 m. *Measured.*
- **He then stands again.** He bounds. No leader made more than two strides in a fight, and the closest two were 26 s apart. *Measured.*
- **The squad does not come with him.** In the ten seconds after a stride followers gain 5 to 6 m while he gains 20 to 24 m. They follow later, in Arma's own short trips. *Measured.*
- **The leash bounds where a stride starts, not where it ends.** Nothing but the end of the path, an enemy or his own fire stops him. Three of 19 strides that began within 25 m put him 50 m or more ahead of his squad's centre within 20 s, the longest 72 m. *Measured.* A later design needs a bound on the end, which the engine does not offer for a path it planned to the waypoint. *Inferred.*
- **It is safe across a change of machine** and never touches a mission's lock that was there before the moment. *Measured.*

## Decision and scope

In ten 24 against 24 assaults master's squad leaders stood on their MOVE route without a bCombat task late in the fight far more than v1.25's: 40 stalls of 10 s or more (769 s) against 17 (232 s). Arma's alarm was up through every one of them (baseline report on `claude/teamfight_harness`: `git show claude/teamfight_harness:docs/research/larger_fights_baseline.md`). [Long strides](long_strides.md) shorten exactly such stops, but cannot act under the alarm: a soldier reads COMBAT whatever he was ordered, so a borrowed AWARE changes nothing.

The question: does switching off the soldier's `AUTOCOMBAT` for the planning moment, with or without the borrowed AWARE, let an alarmed soldier plan a long stretch of his route, and does he keep walking it once the alarm applies to him again? If so, does it shorten the late stall in the 24 against 24 panel, and at what cost?

Unchanged: everything without the alarm, player-led squads, every waypoint type but MOVE, mission locks, hold-fire modes, `doStop`, `forceSpeed`, captives and the rest of what long strides already refuse.

## Engine probes

[`docs/research/probes/alarm_strides/`](../research/probes/alarm_strides/) holds the fixture, runner and readers. bCombat is installed but excluded (`bcombat_allowed_sides = [civilian]`), so only the probe touches the soldiers. Nine squads of six per mission, 2 km apart, on a MOVE waypoint 500 m north over open VR ground. An opponent shows himself 80 m ahead for 6 s and the leader is told of him, then he lies inside a ring of walls 250 m ahead, alive and known, so Arma's alarm stays up. Each arm treats a leader who has stood 6 s on his MOVE route (the build first waited 10 s, now 6 s) with the alarm up, and the probe follows him every frame. A control squad records the same moments untreated. Seven missions, one per case, 150 s each, 23 December 2026, server 2.22, 30 frames a second (mean 29.9–30.3, lowest 27.0–29.4 on the `fps` rows; the machine was shared, the rate is what an unloaded no-client server gives).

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
- **Confirmed: a round, a hit or a new enemy 1.5 s into the walk does the same as on an untreated walk.** 18 stimuli per arm, 9 on control. Speed stays at about 5 m/s for 2 s after a near miss or a hit in both. A second opponent standing up 60 m ahead slows 4 of 18 below 0.5 m/s within 2 s, against 3 of 9 untreated, and in that case the treated leader's next stop came after 25 m, not 87 m: a new enemy ends the stride. All read COMBAT 1 s later. (By then the moment had long ended: these test the walk, not the moment.)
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


**Cohesion with a leash** (`tmp/as/b3`, 23 December 2026, four missions, 30 fps, two cases with two rotations each, same fixture). Medians per squad over 150 s. The two figures in a cell are the two cases: the leader alone treated, and the followers too.

```sh
python3 docs/research/probes/alarm_strides/run.py stride --case AWARE-control.ac.acl25.acl50.domove,AWARE-control.ac.acl25.acl50.domove-none-all --window 150 --rotations 2 -j 2 --out tmp/as/b3
python3 -I docs/research/probes/alarm_strides/read.py tmp/as/b3
```

| Arm | Squads | Leader gain, m | Mean gain, m | Slowest man, m | Seconds 50 m or more ahead | Largest lead, m |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Untreated | 6 | 180 / 163 | 164 / 153 | 153 / 139 | 0 / 0 | 37 / 41 |
| Stride, no leash | 6 | 454 / 435 | 370 / 387 | 285 / 335 | 111 / 120 | 132 / 101 |
| Stride, 50 m leash | 8 | 344 / 377 | 305 / 348 | 266 / 302 | 98 / 86 | 99 / 96 |
| Stride, 25 m leash | 8 | 288 / 310 | 257 / 279 | 217 / 258 | 58 / 54 | 92 / 88 |
| `doMove` to the waypoint, re-issued every 3 s | 8 | 328 / 320 | 147 / 146 | 107 / 103 | 114 / 118 | 231 / 226 |

- **Confirmed: the leash halves the time far ahead and keeps most of the squad's gain.** It does not keep him close: one stride from under 25 m still ends about 90 m ahead here. 25 m was built, the smallest one tried.
- **Confirmed: a re-issued `doMove`, v1.25's way, moves the leader and nobody else.** The mean man gains no more than in an untreated squad, and the leader ends 230 m ahead. It is an instrument here and was never a candidate: it is an order.

## What was built

| Situation | Result | Reason |
| --- | --- | --- |
| Leader of an AI-led squad on a live MOVE waypoint, alarm up, ordered AWARE or COMBAT, stood on the spot for 6 s, quiet for 5 s, at most 25 m ahead of his followers' centre | AUTOCOMBAT off for the planning moment. AWARE borrowed only if he was ordered COMBAT. Both given back at the first path, or after 0.25 s and three frames | The case this is for. The path comes on the next frame or not at all |
| No path came | Another try after a whole new pause, three from one spot at most | A soldier Arma will not plan for must not be asked for ever |
| More than 25 m ahead, or nobody left to follow him | No planning | The squad comes up first |
| A round past him, or a hit, during the moment | Ends at once, in the same frame | Arma's own reaction to fire must not wait for us |
| Round, hit or his own sighting of an enemy in the last 5 s, or suppression above 10 | No planning | A leader under fire or looking at an enemy keeps Arma's trip from cover to cover |
| He fired in the last 3 s, or Arma holds a target he has just seen or whose believed position he can see | No planning | He is fighting from where he stands. An old target he cannot see does not hold him (`bcombat_fnc_target_holds`). Quiet strides keep the strict rule |
| Follower under the alarm | Left to Arma | Treating followers too does not keep the squad together (see Engine probes) |
| Mission disabled AUTOCOMBAT | No stride at all, lock untouched | The lock belongs to the mission. Long strides already refused it |
| Ordered SAFE or CARELESS under the alarm | No planning | Only AWARE and COMBAT orders keep the merged strides' meaning |
| Player-led squad, HOLD, GUARD, SENTRY or any waypoint but MOVE, hold fire, `doStop`, `forceSpeed`, captive, fleeing | As for long strides: no planning | Unchanged checks in `can_stride` |
| No alarm | Exactly the merged long strides | The alarm branch is only reached when `combatBehaviour group` reads COMBAT |

All of it is in [`lib/stride.sqf`](../../addons/main/lib/stride.sqf), called last in the maintenance pass, every 3 s. The pause starts at the first pass that finds him free of every other refusal, so he acts 6 to 9 s after that. Each try goes to the decision log as activity `stride`, phase `planning` (leader, and the target Arma still held) and `walking` (path, timeout or fire), trigger `alarm`. A long stand that led to none logs phase `refused` once, with the first reason. [Command ownership](../command_ownership.md) has the row.

**Settings.** **Experimental: Long Strides Under Alarm** (`bcombat_allow_alarm_strides`, on by default on this branch only) under Cover & Stance, needing **Long Strides in Combat**, and **Long Strides Under Alarm Pause** (`bcombat_stride_alarm_pause`, 6 s, 3 to 30) in the Advanced menu.

## AUTOCOMBAT ownership as built (`f16d225`)

- **When it is switched off.** In `stride_try`, for the leader of a local AI-led squad under Arma's alarm, once `can_stride` passes. `can_stride` refuses a soldier whose AUTOCOMBAT is already off, so a mission's lock is never touched (case G5 in `test_alarm_strides`). `save_ai_state` records only what was on and switches that off, under `bcombat_stride_ai_state`, on this machine.
- **For how long.** Until the first `PathCalculated` (median 0.07 s in the probe, two frames), or 0.25 s and at least three frames, or the first incoming round (`bullet_incoming`) or hit (`eh_hit`), whichever is first. `stride_end` then calls `restore_ai_state`, which switches it back on and drops the snapshot.
- **Every exit.** The end is driven by the moment's own `CBA_fnc_waitUntilAndExecute`, so it runs whatever happened to the soldier. bCombat switched off, a change of group, death and a moment without a path are checked by E2 to E5. After a death the snapshot is dropped without `enableAI`. A deleted soldier leaves nothing to restore, and a player taking over the squad or the soldier changes nothing (both untested).
- **A change of machine in the moment.** `stride_lost` drops the record and handler, the snapshot stays on the departing machine, and `on_unit_local` restores it if he comes back. The new owner has AUTOCOMBAT on, because the switch is local to the machine. `test_hc_alarm_strides` H1 to H3 check a transfer inside the moment and 0.05 s and 0.3 s after it.
- **Known limit: a mission lock set inside the moment is lifted with ours.** AUTOCOMBAT is already off then, so the mission's `disableAI` changes nothing we could see, and no event reports it. The exposure is about two frames when a path comes and at most 0.25 s, once per stride. Every save and restore pair in bCombat has the same limit.
- **Other readers.** During the moment every bCombat predicate that asks `checkAIFeature "AUTOCOMBAT"` sees a mission lock and holds back.

## What would count as success in the panel

Written down on 23 December 2026 at 17:20, before the panel ran. Each frame cap is judged alone, ten mission pairs each, master `c95a855` against the build. "Same build" figures are master against itself on the old machine (`ab1-56e41edb9bf2`, ten pairs at 30 fps). A fresh reference at both caps is with the coordinator.

**It helps** if the first row holds and at least one of the next two does.

| Measure | Needed | Same build |
| --- | --- | --- |
| Leader stall seconds, stands of 10 s or more (`recount.py`) | Lower in 8 of 10 pairs and by 25 s per mission or more on average | mean −2 s, median +26 s, sd 58 s per pair |
| Leader still on MOVE without a task, six or fewer defenders | Lower by 0.10 or more on average | −0.07 |
| All seconds a leader stands free on MOVE, whatever the length | Lower in 8 of 10 pairs | 179 against 171 s per mission |

The second and third rows are there because a stride ends a stand after 6 to 12 s, so many stands leave the "10 s or more" count by construction.

**It changes the fight** only if the squad moves too. Leaders are 14 to 15% of attacker time. So the panel also reports sustained stops, standing time by role and state, and the followers in the 10 s after a stride against the 10 s after a long stand: how many move, how far they get, and whether those in a cover hold leave it. A build that passes the leader rows and leaves the squad rows where they were is a partial result and will be called one.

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

## Panel results

Master `c95a855` against `f16d225`, 23 December 2026, after the memory upgrade. Two runs, one per frame cap, made in one batch from the runner `7f4778e` and never pooled. Ten mirrored pairs each, 150 s a mission, fresh server per mission, random order. All 40 missions healthy without script errors. Mean fps 30.1 and 61.8, lowest 13.0 and 18.5, simulated against real time 1.00, all read before the outcomes.

```sh
python3 tools/run_tests.py ab --base c95a855 --head f16d225 -k bench_teamfight --scenario broken_ground_24v24_w,broken_ground_24v24_e --repeat 5 -j 4 --fresh-missions --randomize-order --order-seed 2026122341 --idle-fps 30   # ab1-2a44d48093b9
# the same with --order-seed 2026122371 --idle-fps 60                                                                                                                                                                       # ab1-a939ea782c81
python3 -I docs/research/probes/alarm_strides/fights.py RUN_DIR
python3 -I docs/research/probes/alarm_strides/standing.py --recount DIR RUN_DIR
```

`recount.py` and `who_stands.py` are the teamfight branch's (`claude/teamfight_harness`).

**Benefit: missed at both caps.** Pairs are lower/same/higher on the build.

| Needed | 30 fps | 60 fps | Met |
| --- | --- | --- | --- |
| Leader stall seconds down 25 s per mission, 8 of 10 pairs | 626 → 594 s in ten missions, −3 s per mission, 5/0/5 | 502 → 418 s, −8 s, 6/0/4 | No, no |
| Leader still on MOVE without a task, six or fewer defenders, down 0.10 | .443 → .508 | .534 → .450 | No, no |
| Seconds a leader stands free on MOVE, 8 of 10 pairs lower | 173 → 169 s per mission, 3/1/6 | 177 → 159 s, 7/0/3 | No, no |

**The squad.** Attackers standing still after 20 s: .746 → .723 (7/0/3) at 30 fps, .736 → .731 (6/0/4) at 60. Sustained stops: .496 → .471 (6/0/4) and .483 → .479 (4/0/6). With 14 and 5 strides in ten fights none of this can be put down to them.

| Followers in the 10 s after | Moments | Moving share | Gain, m | In a cover hold, of those out of it 10 s later |
| --- | ---: | ---: | ---: | ---: |
| A stride, 30 / 60 fps | 14 / 5 | .28 / .35 | 5.1 / 6.2 | 2, 1 / 0 |
| A leader's 20 s stand on master | 11 / 12 | .21 / .25 | 4.2 / 5.2 | 6, 2 / 9, 4 |
| Arma's own set-off on master | 68 / 73 | .24 / .26 | 3.4 / 3.7 | 47, 25 / 58, 42 |

They move a little more after a stride than after a long stand. The leader goes and most of the squad stays. Whether a stride releases a hold cannot be told from two men.

**Cost: one row crossed, at 60 fps.**

| Failure would be | 30 fps | 60 fps | Crossed |
| --- | --- | --- | --- |
| Three or more leaders hit in the 10 s after a stride | 0 of 14 | 0 of 5 | No |
| Exposed share after a stride more than .05 above master's set-off | .07 against .13 | .04 against .15 | No |
| Leader hits and deaths, 8 of 10 pairs higher or half as many again | 42 → 24 and 15 → 7 | 24 → 34 (5 of 10 higher) and 7 → 9 | No, though 60 fps comes near |
| Attackers alive at 150 s down .05 | .73 → .81 | .82 → .80 | No |
| Defenders alive at 150 s up .06 | .23 → .21 | .12 → .20 (5 of 10 higher, interval −.01 to +.18) | **Yes at 60 fps** |
| Leader 50 m or more ahead over 11.3 s per mission | 0.9 → 8.7 | 2.7 → 2.1 | No |

Five strides in ten fights cannot plausibly cost two defenders a fight, so the crossed row is read as spread (inferred). The row still counts against the build as written. Nineteen strides without a hit are too few to rule harm out.

**Where strides went and why there were so few.** All 19 were leaders'. 16 began with six or fewer defenders left, and 16 after 90 s. Arma still held an attack target for 13 of them, out of the leader's view, and none for six. No hit followed either kind, so the lenient target rule showed no harm in few cases. One defending leader also strode at 60 fps. The log gives the first reason once per long stand, attackers only:

| First refusal | 30 fps | 60 fps |
| --- | ---: | ---: |
| He fired in the last 3 s | 29 | 26 |
| More than 25 m ahead of his squad | 11 | 9 |
| Arma holds an assigned or attack target he can place | 9 | 11 |
| Forced speed: bCombat's own cover or fire task | 7 | 14 |
| Pause not yet over | 7 | 3 |
| Suppression, a round or a sighting, another task | 2 | 5 |

**How it plays** (two fights read second by second, `head-s6` and `head-s7` at 30 fps). In `head-s6` a leader stands about 15 s while his men close up, goes 40 m while they stand, waits 15 s with the squad's centre 19 to 34 m behind, then strides again. It looks like a leader who goes first and a squad that trickles after him. In `head-s7` the leader leaves 21 m ahead, is 57 m ahead ten seconds later and up to 79 m ahead as Arma's own trips carry him on. He reaches the objective with his men strung out 40 to 115 m behind. Nobody shot him. That is still the leader who walks off alone.

The panel of a 10 s pause was not run. A longer pause can only make strides rarer.

## What a leader stall is made of

Each second goes to the first that holds: he **fired** in the last 3 s, he **sees** an enemy himself, a **round** came close in the last 6 s, he is over 25 m in the **lead**, or none of these (**idle**). `standing.py` gives the exact definitions. Seconds in ten missions, real leaders, stalls of 10 s or more.

| Run, build | Stalls | All | fired | sees | round | lead | idle |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 30 fps, v1.25 `527e4d9` | 19 | 243 | 140 | 19 | 7 | 23 | 54 |
| 30 fps, master, same run | 40 | 710 | 401 | 32 | 23 | 49 | 205 |
| 30 fps, master, this panel | 39 | 597 | 288 | 32 | 23 | 43 | 211 |
| 30 fps, `f16d225`, this panel | 33 | 594 | 251 | 30 | 13 | 88 | 212 |
| 60 fps, v1.25 | 26 | 344 | 214 | 15 | 17 | 20 | 78 |
| 60 fps, master, same run | 40 | 769 | 200 | 12 | 3 | 217 | 337 |
| 60 fps, master, this panel | 31 | 544 | 246 | 16 | 3 | 45 | 234 |
| 60 fps, `f16d225`, this panel | 30 | 511 | 254 | 11 | 9 | 61 | 176 |

The v1.25 rows come from the coordinator's reference panel (`ab1-8555fe01baf0` at 30 fps, `ab1-f9be1517fd04` at 60, in `tmp/ov/runner_hs`).

- A leader who has just fired is fighting from where he stands. A stride must not move him, and no cure for the stall should.
- The idle part is real. It is higher on master than on v1.25 in 9 of 10 pairs at 30 fps and 7 of 10 at 60.
- The same holds for the whole squad. Of master's extra sustained standing (4 s or more) after 90 s, .124 and .125 of all attacker time, .066 and .035 is men who have just fired and .064 and .081 is idle. The idle part is higher on master in 10 and 9 of 10 pairs.
- "Fired" says what he was doing, not why he stood.
- Idle time comes in pieces. On this panel's master, stretches of 9 s or more in which a leader could have strode (no shot, no sighting, no round, at most 25 m ahead) number 10 and 11 in ten missions, 134 and 125 s. A stride acts 6 to 9 s into one, so it can save about 3 to 7 s per mission. The bar of 25 s, set from whole stalls before this split existed, was out of its reach.

## Checks

**On `4ca55d1`** (the panel's `f16d225` with steadier guard tests, nothing changed under `addons/`), 23 December 2026, after the upgrade:

- `hemtt check` clean, `run_tests.py self-test` passes.
- Full suite, `run_tests.py --hc -j 4`: 92 of 93 tests pass, 0 script errors, `test_hc_locality` passes. `test_alarm_strides`, `test_hc_alarm_strides`, `test_long_strides` and `test_hc_long_strides` pass. **`test_suppression_fsm` failed**, see below. The suite was not repeated for it.
- Repeats, each in a fresh mission: `test_alarm_strides` 10 of 10, `test_hc_alarm_strides` 5 of 5.

**`test_suppression_fsm` found an older fault in bCombat, not in this change.** A soldier can lose part of his normal skill for good when suppression changes. The test failed in the suite with his aiming accuracy at 0.259 where 0.5 was expected. A run of another branch on 16 December, before any of this code existed, failed with the same messages and number (`tmp/cover_policy_research/checks/combined/suite.log`). Repeated alone, it failed 1 of 20 here and 0 of 20 on `c1302e7`. One failure in 20 against none says nothing about the branch, so the fault was looked for directly, below. It is on `c95a855` and on v1.25.

- **Cause, measured on `c1302e7`:** `suppression_apply_skills` treats a skill that differs from its own last write as a change the mission made, and keeps it as the soldier's normal skill. In the frame after a `setSkill`, a call made from a scheduled script still reads the skill as it was before that write, and so takes the soldier's own lowered skill for a new normal. Calls made from a frame handler did not (0 of 320). The maintenance pass is the one scheduled caller in bCombat (read in code), so it is the likely culprit in a fight (inferred: the fight's count did not record the caller).
- **In a real fight:** the 24 against 24 scenario with every call counted, one mirrored pair at 30 fps, v1.25 `527e4d9` and master `c95a855` (`tmp/as/skillfight.log`, instrument `tmp/as/skillprobe.patch`). Losses per mission: 1 and 3 on v1.25, 8 and 6 on master. All 18 came exactly one frame after the write, with a read one write behind. One to three living soldiers at a time had a lowered normal skill. It fell from 0.5 to between 0.14 and 0.48, and some soldiers lost it twice or three times over. The runner marked this run as failed for script errors in the instrument itself: its last line returned an undefined value, after the counting.
- It is on both sides of every comparison here, so it does not touch the verdict. It deserves its own fix on master, for example by ignoring a difference in the frame or two after its own write.

**Quiet strides** were measured against `c1302e7` on the first build only (`40d06fe`, `bench_stride`, 3 repeats, `ab1-60fcc0c52810`, before the upgrade): unchanged on the open lane, 83.3 against 83.3 m. The later changes are all inside the alarm branch (read in code).

**Not checked:** a fight on terrain or with players, a deleted leader or a player taking over inside the moment, any map but VR, and how it feels to play.

## If somebody picks this up

- Do not tune the pause. The time is not there.
- The path mechanism is sound and cheap. It needs a better moment and a bound on where the stride ends.
- The squad is the larger part of the problem: followers are 85% of attacker time and do not come along.
- To look at it as it is, build this branch, set **Long Strides Under Alarm Pause** to 6, and watch a squad leader late in an assault on a MOVE waypoint, once most defenders are down. Look for him standing 15 to 60 m ahead of men who do not follow. Switch the setting off for the comparison. At one or two strides a fight it takes several fights to see.
