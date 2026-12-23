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

PROBE_HANDOFF_SECTION

## What was built

| Situation | Result | Reason |
| --- | --- | --- |
| Leader of an AI-led squad on a live MOVE waypoint, alarm up, ordered AWARE or COMBAT, stood on the spot for 10 s, quiet for 5 s | AUTOCOMBAT off for the planning moment; AWARE borrowed only if he was ordered COMBAT; both given back at the first path or after 1 s | The case this is for |
| A round past him, or a hit, during the moment | Ends at once, in the same frame | Arma's own reaction to fire must not wait for us |
| Round, hit or his own sighting of an enemy in the last 5 s, or suppression above 10 | No planning | A leader under fire or looking at an enemy keeps Arma's trip from cover to cover |
| Follower under the alarm | Left to Arma | PROBE_FOLLOWERS |
| Mission disabled AUTOCOMBAT | No stride at all, lock untouched | The lock belongs to the mission. Long strides already refused it |
| Ordered SAFE or CARELESS under the alarm | No planning | Only AWARE and COMBAT orders keep the merged strides' meaning |
| Player-led squad, HOLD, GUARD, SENTRY or any waypoint but MOVE, hold fire, `doStop`, `forceSpeed`, captive, fleeing | As for long strides: no planning | Unchanged checks in `can_stride` |
| No alarm | Exactly the merged long strides | The alarm branch is only reached when `combatBehaviour group` reads COMBAT |
| Soldier dies, leaves the squad, or bCombat is switched off in the moment | AUTOCOMBAT back at the end of the moment | `stride_end` runs from the moment's own wait, whatever happened |
| Soldier changes machine in the moment | PROBE_HANDOFF | PROBE_HANDOFF_REASON |

All of it is in [`lib/stride.sqf`](../../addons/main/lib/stride.sqf): `can_stride` takes the alarm branch, `stride_alarm_quiet` reads what the leader perceived himself (`bcombat_suppression_time`, `bcombat_last_hit`, suppression, and `targetKnowledge` of his `targets` for a personal sighting), `stride_try` saves AUTOCOMBAT with `save_ai_state` under `bcombat_stride_ai_state`, `stride_end` gives it back with `restore_ai_state`, and `stride_interrupt`, called from `bullet_incoming` and the Hit handler, ends the moment early. `on_unit_local` restores the snapshot when the soldier comes back to a machine that kept one. Both steps go to the decision log as activity `stride`, phase `planning` (reason: leader) and `walking` (reason: path, timeout or fire), trigger `alarm`, which the teamfight observer copies into its event lines. [Command ownership](../command_ownership.md) has the row.

**Settings.** **Experimental: Long Strides Under Alarm** (`bcombat_allow_alarm_strides`, on by default on this branch) under Cover & Stance, needing **Long Strides in Combat**, and **Long Strides Under Alarm Pause** (`bcombat_stride_alarm_pause`, 10 s, 5 to 30) in the Advanced menu. 10 s, not the quiet strides' 20 s, because the stall the baseline counts starts at 10 s: on master a leader stood still on MOVE without a task for 20 s about once a mission, for 10 s about 3.5 times (`fights.py --stand`, 20 missions of the two baseline runs).

**Why the leader alone.** PROBE_LEADER_ALONE

**Known limits.** For the moment itself, at most 1 s, every bCombat predicate that asks `checkAIFeature "AUTOCOMBAT"` sees a mission lock and holds back: escalation, attack pause and interruption, cover extension, formation refresh, position travel and contact. The moment ends at the first round or hit, so this costs a reaction only to a new sighting in that second. A mission that disables AUTOCOMBAT during the moment has its lock lifted with ours, as for every save and restore pair in bCombat.

RESULTS
