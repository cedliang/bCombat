# What v1.25 did for the standing leader

[Research queue](README.md) · Last updated 2026-12-23 · Builds: v1.25 `527e4d9`, master `c95a855`, control `5f6d839`, combat hand-back `28bd50b`, and four measurement builds · [Replay](probes/late_stall_origin/README.md) · [Handoff](probes/late_stall_origin/HANDOFF.md)

## Answer

**At 30 fps, yes: v1.25's recovery routine restored on master brings back about 70% of v1.25's advantage in standing time. At 60 fps that is unproven. It works by giving soldiers private orders that outlive the mission's own, which the charter rules out.** Settled by experiment on 23 December 2026 with [measurement builds](#what-each-arm-does) against master `c95a855`, 24 against 24, ten mirrored pairs per arm at each frame cap. The caps are judged apart. The figures are measured. A difference counts only beyond [what master shows against itself](#the-floor-how-far-master-is-from-itself).

| Arm, against master | Cap | Leader stall, s per ten missions | Pairs lower | Sustained stops, whole force | Pairs lower |
| --- | ---: | --- | ---: | --- | ---: |
| *Master against itself* | 30 | 904 → 678 | 7/10 | 0.375 → 0.379 | 4/10 |
| | 60 | 819 → 508 | 7/10 | 0.406 → 0.440 | 3/10 |
| *v1.25 itself* | 30 | 616 → 243 | 9/10 | 0.391 → 0.302 | 10/10 |
| | 60 | 769 → 322 | 9/10 | 0.408 → 0.307 | 10/10 |
| **A: v1.25's routine, everybody** | 30 | **713 → 228** | 9/10 | **0.383 → 0.320** | 10/10 |
| | 60 | 450 → 280 | 5/10 | 0.406 → 0.366 | 7/10 |
| **Followers only** | 30 | 897 → 540 | 7/10 | 0.392 → 0.382 | 6/10 |
| | 60 | 472 → 717 | 3/10 | 0.415 → 0.405 | 5/10 |
| **Leader only, `doMove`** | 30 | **568 → 234** | 8/10 | 0.393 → 0.370 | 8/10 |
| | 60 | **778 → 173** | 10/10 | 0.398 → 0.392 | 5/10 |
| **Leader only, `doFollow` himself** | 30 | 534 → 740 | 3/10 | 0.396 → 0.380 | 6/10 |
| | 60 | 612 → 464 | 6/10 | 0.401 → 0.424 | 2/10 |

1. **The command that moves the leader is settled, at both caps.** It is a personal `doMove` to the point Arma had planned for the squad's waypoint. When he had men in his formation, every such command threw all of them out in the same frame (229 of 229 in arm A, 139 of 139 in the leader-only arm). He then has nobody to wait for and sets off about 2 s later. `doFollow` himself, the version that respects the charter, changed no formation in 524 commands and does not move him.
2. **Moving the leader does not move the attack.** With his stall gone, the whole force's standing stays inside the floor at both caps. Nor does commanding only the followers. At 30 fps the gain needs both, and the likely reason is that the leader's command frees the men the routine can then send on [inferred].
3. **The costs are the squad's shape and the mission's order.** The leader-only arm has the leader 50 m or more ahead for 21.6 s a mission at 30 fps, against 1.0 (2.3 standard errors). After a [moved waypoint](#a-moved-waypoint) 24 of 117 men there, 36 of 120 in arm A and 111 of 133 on v1.25 still plan to the old goal, against 1 or 2 of 119 to 134 on master. Part of v1.25's drive was that it was not listening [inferred].

**For the maintainer:** only personal orders keep any of the gain. Whether it is worth what it costs is their decision. [A version consistent with the charter](#a-version-consistent-with-the-charter) is described below. It is not built, and no arm measures it.

**Not explained:** v1.25 also spent less time in holds, about half of the whole gap. The routine brings back [one of the endings behind that](#holds-one-ending-comes-back-a-shorter-hold-is-not-shown), but no arm has holds that are shorter beyond the floor.

## How each statement is marked

- **[code]**: read in code, given as `ref:path:line`.
- **[measured]** or **[count]**: counted from logs, with its denominator and the script in [`probes/late_stall_origin/`](probes/late_stall_origin/README.md). "Measured" is used for the experiment, "count" for the older panels.
- **[inferred]**: a conclusion drawn from the above.
- ***verify***: not confirmed.

## What each arm does

Four measurement builds, all from master `39c1998` (the add-on is that of `c95a855`), all off by default, none to be merged. A local commit that was never pushed turned the switch on for the runs. Everything here is read in code unless it says otherwise.

| Arm | Branch and switch | Whom it commands | Command |
| --- | --- | --- | --- |
| **A, everybody** | `claude/late_stall_legacy_recovery`, `bcombat_debug_legacy_recovery` | Every AI-led soldier in COMBAT who leads his own formation | v1.25's routine |
| **Followers only** | Same branch, with `bcombat_debug_legacy_recovery_followers` too | The same, never the squad's leader | v1.25's routine |
| **Leader, `doFollow`** | `claude/late_stall_leader_resume`, `bcombat_debug_leader_resume = 2` | The squad's leader only, on the group's live MOVE waypoint | `doFollow` himself |
| **Leader, `doMove`** | Same branch, `= 1` | Same | `doMove` to his own planned point |

**What arm A restores.** Compare `527e4d9:addons/main/lib/maintenance.sqf:11-83` with `bcombat_fnc_unstuck_unit` on the branch:

| v1.25 | Master | Arm A |
| --- | --- | --- |
| Acts on a soldier with a live command | Exits on any command | Restored |
| Accepts a DoNotPlan point as well as LEADER PLANNED | LEADER PLANNED only | Restored |
| May follow a squadmate whose own point is the 1e9 placeholder | Ignores him | Restored |
| Runs first in the tick, and with an enemy known | Runs last, only with no known enemy and no hold | Restored |
| Skipped for a soldier the same tick has just released from cover | Same | Same |

**What it leaves out or cannot copy.**

- The rest of v1.25: its pursuit, the radar thread and its `reveal`, the cover hand-back by `doMove`, its initiative, its cover and hold choices. Arm A tests one routine on today's build.
- Three guards inside the routine are today's. `can_reposition` also asks for PATH during a hop, the routine exits explicitly for non-AI, remote and player-led soldiers, and a soldier released from a *search* is skipped for that tick as one released from cover is.
- Master's long strides still run after it in the same tick.
- `is_command_busy`, `owner_may_act` and the hand-back target it calls are the same on both builds.

**Proof from the log** [measured]. In the smoke mission `ab1-292980970373` (cap 30, one mission a side) the arm wrote 158 issue lines and master 0. Of the 138 to attackers, 28 went to leaders, all `doMove`. Followers got 64 `doFollow` to a squadmate, 38 `doMove` and 8 rejoins at a short plan. 130 of the 158 found a live MOVE, and 11 an engine ATTACK. With the switch off, two tests wrote 651 log lines and none from the arm (`test_chase_orders`, `test_task_invariants`, both passed). One line, for soldier 5 at 49.04 s:

```text
legacy recovery issue [49.04,5,"move",-1,143,"LEADER PLANNED","MOVE",0,[0,1,5,3,5,5,5],[0,1,6,3,6,5,6]]
```

The fields are the time, the soldier, the command, whom he is told to follow (-1 for nobody), metres to his planned point, plan mode, his command before, whether he is the squad's leader, and each living squad member's formation leader before and after.

## Results

### Thresholds, fixed before the run

Kept as the first author wrote them. Confirmed: the 10 s share of lagging stands at 0.15 or less, leader stall at 400 s or less per ten missions, and the arm lower in at least 8 of 10 pairs. Refuted: a share of 0.30 or more, or stall inside master's same-build range (554–806 s), or the arm lower in 6 or fewer pairs. The caps are judged apart and never pooled. Two notes were sent to the coordinator before the first result:

- Resampled from the older panels, an arm that behaves like v1.25 would be confirmed 82% of the time at 30 fps and 47% at 60, and falsely refuted 5% and 21%. An arm like master is almost never confirmed. **So a miss at 60 alone is weak evidence.**
- "Lower in a pair" is judged on the seconds of all leader stands of 10 s or more.

### The floor: how far master is from itself

The coordinator's control the same evening is master against master, ten pairs per cap (`ab1-c8d34a056de8` at 30, `ab1-c0f857f2c312` at 60). [measured, `floor.py`] **This section was added after the arms' results were seen.** It is not one of the thresholds, and it is stricter than they are. A second control is queued.

**Identical builds can look different over ten pairs.** At 60 fps the control's second side stood more in 7 of 10 pairs, by 0.037 of living attackers. In leader stall it differed by 31 s a mission, lower in 7 of 10. The coordinator's working rule until the second control is in: a standing share needs a difference of 0.05, three standard errors and nearly every pair, or a repeat in a second panel.

Mean paired difference, arm minus master, with its standard error and the pairs that were lower:

| Cap 30 | Attackers standing, after 20 s | Sustained stops | Leader stall, s a mission |
| --- | --- | --- | --- |
| *Control* | +0.003 (0.017), 5/10 | +0.004 (0.015), 4/10 | −22.6 (15.7), 7/10 |
| **Everybody** | **−0.060 (0.009), 10/10** | **−0.063 (0.008), 10/10** | **−48.5 (12.9), 9/10** |
| Followers only | −0.003 (0.011), 5/10 | −0.010 (0.012), 6/10 | −35.7 (22.6), 7/10 |
| Leader, `doMove` | −0.010 (0.018), 7/10 | −0.023 (0.016), 8/10 | −33.4 (17.4), 8/10 |
| Leader, `doFollow` | −0.014 (0.017), 7/10 | −0.016 (0.023), 6/10 | +20.6 (15.4), 3/10 |
| *v1.25* | −0.074 (0.014), 9/10 | −0.089 (0.011), 10/10 | −37.3 (7.3), 9/10 |

| Cap 60 | Attackers standing, after 20 s | Sustained stops | Leader stall, s a mission |
| --- | --- | --- | --- |
| *Control* | +0.037 (0.016), 3/10 | +0.034 (0.019), 3/10 | −31.1 (24.2), 7/10 |
| **Everybody** | −0.030 (0.021), 7/10 | −0.040 (0.022), 7/10 | −17.0 (12.3), 5/10 |
| Followers only | −0.017 (0.010), 7/10 | −0.010 (0.015), 5/10 | +24.5 (10.5), 3/10 |
| Leader, `doMove` | −0.017 (0.012), 6/10 | −0.006 (0.014), 5/10 | **−60.5 (9.1), 10/10** |
| Leader, `doFollow` | +0.019 (0.016), 4/10 | +0.023 (0.015), 2/10 | −14.8 (15.1), 6/10 |
| *v1.25* | **−0.084 (0.011), 10/10** | **−0.101 (0.015), 10/10** | −44.7 (13.5), 9/10 |

- **Arm A at 60 fps is unproven on this floor**, for the whole force and for the leader's seconds. It is not refuted. Setting its ten missions beside all of the evening's master missions at that cap instead of its own ten partners points the same way as 30 fps (sustained stops 0.411 → 0.366, p = 0.001; leader stall 63.0 → 28.0 s a mission, p = 0.010), but that comparison was chosen after the fact.
- **The leader-only `doMove`** clears the floor on the leader's stall at 60 fps. At 30 it is lower in 8 of 10 with 1.9 standard errors, and the second cap repeats it.
- **"No better for the whole force" has a limit.** With these standard errors a gain in either measure of up to about 0.055 at 30 fps and 0.04 at 60 cannot be excluded for the leader-only `doMove`, nor one of about 0.035 and 0.04 for the followers-only arm.
- **Waypoint edits, formation splits and followers' plans** are far outside the control's differences. Followers planning to the waypoint moved by 0.003 and 0.020 in the control, by 0.188 and 0.177 in arm A, and by 0.081 and 0.021 in the followers-only arm.
- **Losses and ground gained** settle nothing. No arm's difference reaches three standard errors. The largest is arm A's ground at 30 fps, +17.9 m (8.9), and the control's own ground differed by 19.3 m (10.3) at 60.

### Runs

All `run_tests.py ab` against `c95a855`, from runner `7f4778e`, on 23 December after the machine's upgrade. Every mission's frame rate was checked: 30.1–30.2 and 61.5–62.1 fps, lowest `ratiomin` 0.91.

| Arm | Commit run | Cap 30 | Cap 60 | Moved waypoint, cap 30 |
| --- | --- | --- | --- | --- |
| Everybody (arm A) | `343083a` | `ab1-e1f3d1e1a562` | `ab1-b8560240b10e` | `ab1-7b63085ea63a` |
| Followers only | `4be99c6` | `ab1-4441c6a9f52f` | `ab1-f3820401bee9` | `ab1-51c753bd2fce` |
| Leader, `doMove` | `edc78eb` | `ab1-299a997db727` | `ab1-d9da31511851` | `ab1-5ce785b09a83` |
| Leader, `doFollow` | `6f3dd61` | `ab1-7f4ee8f9ed61` | `ab1-730c8941f53d` | `ab1-edc6643030f5` |
| v1.25 | `527e4d9` | `ab1-8555fe01baf0` | `ab1-f9be1517fd04` | `ab1-91d391337dcf` |
| Master against itself | `c95a855` | `ab1-c8d34a056de8` | `ab1-c0f857f2c312` | |

The first two v1.25 runs, where v1.25 is the *base*, and the control are the coordinator's. [The handoff](probes/late_stall_origin/HANDOFF.md#runs) gives the directories.

### Arm A: the whole routine back

Master `c95a855` against arm A, ten mirrored pairs at each cap, 24 against 24 on broken ground. Runs `ab1-e1f3d1e1a562` (cap 30, seed 2026122331) and `ab1-b8560240b10e` (cap 60, seed 2026122361). Frame rate was checked first: 30.1–30.2 and 61.7–61.9 fps, lowest `ratiomin` 0.91. The v1.25 columns are the coordinator's reference panel on the same machine and evening (`ab1-8555fe01baf0`, `ab1-f9be1517fd04`), v1.25 `527e4d9` against master, ten pairs each. [measured, `panel_read.py`, `rows.py`]

| | Master → arm A, 30 | Master → v1.25, 30 | Master → arm A, 60 | Master → v1.25, 60 |
| --- | --- | --- | --- | --- |
| **Lagging stands from a walk that last 10 s** | 16/44 = 0.36 → **6/70 = 0.09** | 12/45 = 0.27 → 6/65 = 0.09 | 17/63 = 0.27 → **4/68 = 0.06** | 24/64 = 0.38 → 9/66 = 0.14 |
| **Leader stall, s per ten missions** | 713 → **228** | 616 → 243 | 450 → **280** | 769 → 322 |
| **Pairs with less leader stall** | **9 of 10** | 9 of 10 | **5 of 10**, 1 equal | 9 of 10 |
| Real leader's free pauses of 10 s or more, s | 675 → 172 | | 415 → 107 | |
| Stands begun per leader-minute | 3.90 → 4.39 | | 4.78 → 4.90 | |
| Sustained stops, all attackers (`aSustStp`) | 0.383 → 0.320 (10/10) | 0.391 → 0.302 (10/10) | 0.406 → 0.366 (7/10) | 0.408 → 0.307 (10/10) |
| Followers planning to the waypoint | 0.059 → 0.248 | 0.067 → 0.370 | 0.059 → 0.242 | 0.050 → 0.409 |

- **At 30 fps: confirmed.** All three thresholds are met, and arm A lands on v1.25's numbers.
- **At 60 fps: unproven.** The share and the seconds are inside the thresholds. The pairs are not, 5 of 10, which by the letter of the rule is a refutation. That rule was declared weak at this cap before the run, and master was itself low in this panel (450 s, against 472–819 in the evening's other six master sides), which leaves less to cut. But the difference is also no larger than [master's from itself](#the-floor-how-far-master-is-from-itself). The leader-only arm below settles the leader's part at this cap.
- **Sustained stops for the whole attacking force** were not one of the thresholds. They are the measure the study was commissioned for. Arm A recovers about 70% of the v1.25 gap at 30 fps (0.063 of 0.089). At 60 it is 0.040 of 0.101, and unproven.
- **What it does not recover** is v1.25's shorter time in holds. Time in holds falls a little at 30 fps (by 0.033 of attacker time, 6 or 7 of 10 pairs) and not at 60. [More below](#holds-one-ending-comes-back-a-shorter-hold-is-not-shown).

### By what mechanism

[measured, `mech.py`, `match.py`, `issues.py`, `parts.py`, on the two arm A runs, attackers from 20 s]

**1. The command splits the squad's formation, every time.** Of the `doMove` issues to a leader who had men in his formation, 114 of 114 at 30 fps and 115 of 115 at 60 took every one of them out of it in the same frame. Those men then lead themselves or each other.

**2. The leader sets off about two seconds later, not at once.** Share of leaders still standing after the first issue in a pause, against master's leaders in the same state on a clock of the same period:

| Seconds after | 1 | 2 | 3 | 4 | 6 | 8 | 10 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Arm A, 30 fps (74) | 0.95 | 0.74 | 0.56 | 0.33 | 0.10 | 0.03 | 0.01 |
| Master, 30 fps (94) | 0.85 | 0.76 | 0.62 | 0.56 | 0.43 | 0.38 | 0.31 |
| Arm A, 60 fps (70) | 0.97 | 0.76 | 0.52 | 0.35 | 0.15 | 0.04 | 0.00 |
| Master, 60 fps (107) | 0.92 | 0.71 | 0.53 | 0.41 | 0.28 | 0.22 | 0.19 |

For three seconds the two are alike. The gain is in the tail: the leader who would have waited on for his squad does not. Median time from the last issue to the restart is 2.1 s at both caps, which is the unexplained 2.1 s phase of the [older tick lock](#the-lock-to-the-maintenance-tick). It is a planning delay after the command, not a place in the tick. Most pauses that got any issue got one (53 and 46) or two (19 and 20). 43% of pauses drew no issue at all (57 of 131, 53 of 123).

**3. Most commands go to followers.** Per mission, 30 and 60 fps:

| | `doMove` to his own planned point | `doFollow` a squadmate | Rejoin at a short plan |
| --- | ---: | ---: | ---: |
| Leaders | 17.6, 17.0 | 0.9, 0.3 | 2.4, 2.4 |
| Followers | 29.1, 24.0 | 33.3, 31.9 | 15.4, 9.2 |

- A follower's `doMove` leaves him leading himself every time (289 of 289, 239 of 239). If others were following him, all of them lose him in the same frame (121 of 121, 85 of 85). A `doFollow` puts him under the squad's leader a little under half the time (148 of 333, 152 of 319). For the rest he stays on his own or follows somebody else.
- **They do not close on the leader.** Ten seconds after a `doFollow` the gap is 22.2 → 24.5 m and 21.0 → 22.5 m. After a `doMove` it is 32.8 → 35.4 m and 32.1 → 32.0 m.
- Followers inside a hold were left alone (2 of 771 and 2 of 642 issues), and 19 and 16 had been released within 3.5 s.
- A follower who leads himself stands less than one in another man's formation: 0.589 against 0.638 of his free time at 30 fps, 0.605 against 0.658 at 60. He plans to the waypoint in 0.39 and 0.37 of frames, against 0.07–0.09.

**4. Which part of the leader's stall was cut.** Seconds of the long stands per mission, by what he was doing:

| | Shooting | Far ahead of the squad | None of the listed reasons |
| --- | ---: | ---: | ---: |
| Arm A, 30 fps | 47.0 → 17.4 | 5.6 → 0.3 | 16.9 → 4.5 |
| Arm A, 60 fps | 24.1 → 17.8 | 6.5 → 0.1 | 13.4 → 7.7 |
| v1.25, 30 fps | 40.4 → 16.0 | | 13.1 → 4.2 |
| v1.25, 60 fps | 22.2 → 22.4 | 21.3 → 1.8 | 32.5 → 6.2 |

At 30 fps the largest part of the cut is from a leader who was firing from where he stood. That is not idle time, and whether he is better off walking is a question for play.

### Which half does the work

Arm A commands leaders and followers with two kinds of order. Three further arms take it apart. No single part brings back what the whole does.

#### Leader sent to his own planned point: his stall goes, the squad's does not

The same leader, at the same moment, with v1.25's command instead: `doMove` to the point Arma had planned for his waypoint. Runs `ab1-299a997db727` (cap 30, seed 2026122334) and `ab1-d9da31511851` (cap 60, seed 2026122364), ten pairs each, 30.1–30.2 and 61.6–62.1 fps, lowest `ratiomin` 0.92. [measured]

| Master → arm | 30 | 60 |
| --- | --- | --- |
| Lagging stands from a walk that last 10 s | 18/51 = 0.35 → **5/81 = 0.06** | 32/77 = 0.42 → **2/75 = 0.03** |
| Leader stall, s per ten missions | 568 → **234** | 778 → **173** |
| Pairs with less leader stall | **8 of 10** | **10 of 10** |
| Sustained stops, all attackers | 0.393 → 0.370 (8/10) | 0.398 → 0.392 (5/10) |
| Ground gained, m (`aFwdM`) | 64.3 → 67.8 (5/10) | 78.4 → 68.2 (2/10) |
| Leader seconds 50 m or more ahead, per mission | 1.0 → 21.6 | 6.2 → 10.7 |

**Every leader threshold is met at both caps**, with 14 commands a mission. This is the direct proof that the personal `doMove` ends the leader's wait: of the leaders who had men in their formation, 61 of 61 and 78 of 78 lost all of them in the same frame, and none was still standing for more than 10 s after a first command at 30 fps.

**And the attack is no better for it.** The whole force stands almost as much as before, and gains no more ground. At 30 fps the leader walks out in front, for 2.4 s a mission by more than 100 m. A leader's long stand is a symptom that can be removed without changing the fight.

#### Leader told to follow himself: no gain

`doFollow` himself means "resume your group's route". It names no destination, which made it the charter-consistent candidate. Runs `ab1-7f4ee8f9ed61` (cap 30, seed 2026122332) and `ab1-730c8941f53d` (cap 60, seed 2026122362), ten pairs each, 30.1–30.2 and 61.5–62.0 fps, lowest `ratiomin` 0.92. [measured]

| Master → arm | 30 | 60 |
| --- | --- | --- |
| Lagging stands from a walk that last 10 s | 16/35 = 0.46 → 28/62 = 0.45 | 22/67 = 0.33 → 10/58 = 0.17 |
| Leader stall, s per ten missions | 534 → 740 | 612 → 464 |
| Pairs with less leader stall | 3 of 10 | 6 of 10 |
| Sustained stops, all attackers | 0.396 → 0.380 (6/10) | 0.401 → 0.424 (2/10, 3 equal) |

**Refuted at both caps**: at 30 on every threshold, at 60 by the pairs. The arm issued 25.4 and 23.5 commands per mission, more than arm A gave leaders. **In all 524 the formation leaders were the same before and after.** The leader goes on waiting: 32% are still standing 10 s after the first command at 30 fps, against 28% of master's.

#### Followers only: neither the leader's stall nor the squad's

The same routine, never for the squad's leader. Runs `ab1-4441c6a9f52f` (cap 30, seed 2026122333) and `ab1-f3820401bee9` (cap 60, seed 2026122363), ten pairs each, 30.1–30.2 and 61.5–62.1 fps, lowest `ratiomin` 0.91. [measured]

| Master → arm | 30 | 60 |
| --- | --- | --- |
| Lagging stands from a walk that last 10 s | 23/45 = 0.51 → 14/33 = 0.42 | 12/38 = 0.32 → 20/54 = 0.37 |
| Leader stall, s per ten missions | 897 → 540 | 472 → 717 |
| Pairs with less leader stall | 7 of 10 | 3 of 10, 1 equal |
| Sustained stops, all attackers | 0.392 → 0.382 (6/10) | 0.415 → 0.405 (5/10, 1 equal) |
| Followers planning to the waypoint | 0.048 → 0.129 (9/10 higher) | 0.064 → 0.084 (5/10 higher) |
| Ground gained, m (`aFwdM`) | 63.8 → 64.4 (5/10) | 59.5 → 66.6 (4/10) |

**Refuted at both caps** for the leader's stall, as expected of an arm that never commands him. **The whole force's standing is inside the floor at both caps too.**

**Neither half does what the whole does at 30 fps.** Sustained stops fell by 0.063 (SE 0.008) with everybody commanded, by 0.023 (0.016) with the leader alone and by 0.010 (0.012) with the followers alone. The two halves add up to 0.033 (0.020), so half of the effect appears only when both run. That surplus, 0.030 (0.022), is not itself proven.

**A likely reason** [counts measured, link inferred]. The routine acts only on a man who leads his own formation, and the leader's `doMove` is what makes most of them. Without it:

| Per mission or share, 30 and 60 fps | Everybody | Followers only |
| --- | ---: | ---: |
| `doMove` and `doFollow` to followers | 62.4, 55.9 | 30.3, 24.7 |
| Followers' free time leading themselves | 0.54, 0.57 | 0.43, 0.40 |
| Of that time, planning to the waypoint | 0.39, 0.37 | 0.26, 0.18 |

At 30 fps this arm did put more followers on the waypoint, beyond the floor (+0.081, SE 0.020), and the squad stood as long as before. Freeing a few men is not enough by itself.

### A moved waypoint

`bench_teamfight/route_edit_24v24_w` and `_e`: the squads attack north, and at 55 s their live waypoint is moved 150–260 m to the east. Three repeats of each orientation, cap 30, so six pairs an arm, 30.1–30.2 fps. A man plans to a goal when his expected destination lies within 25 m of it. Frames count from 4 s after the edit. [measured, `edit_read.py`]

| Master → arm | Men who still planned to the old goal | Of those, past 30 s | Leader's frames on the new goal | Followers' frames on the old goal |
| --- | --- | ---: | --- | --- |
| **v1.25** (`ab1-91d391337dcf`) | 2/134 → **111/133** | 105 | 0.71 → **0.07** | 0.00 → 0.32 |
| **Arm A** (`ab1-7b63085ea63a`) | 1/119 → **36/120** | 24 | 0.50 → 0.55 | 0.00 → 0.11 |
| Followers only (`ab1-51c753bd2fce`) | 2/127 → 10/116 | 4 | 0.61 → 0.67 | 0.00 → 0.03 |
| Leader, `doMove` (`ab1-5ce785b09a83`) | 1/125 → 24/117 | 24 | 0.72 → 0.31 | 0.00 → 0.07 |
| Leader, `doFollow` (`ab1-edc6643030f5`) | 1/128 → 0/126 | 0 | 0.71 → 0.62 | 0.00 → 0.00 |

- **v1.25's pace came with squads that ignore a new order.** 90 s after the edit its leaders had moved 4 m east, master's 45 m.
- **A leader sent by `doMove` stays sent.** All 24 men still on the old goal in that arm were there past 30 s. The arm never renews an order to an old point, so nothing calls him back either.
- **The routine keeps the old order alive.** `doMove` to "his own planned point" copies the waypoint's position at that moment. After the edit arm A sent men to the old goal another 80 times (50 `doMove`, 30 `doFollow`).
- Most of arm A's men do turn. Leaders after 90 s are 38 m east on both sides. Master gives a soldier back to the squad's route after cover, where v1.25 repeated his old destination, and that is probably why [inferred].
- The observer's own figures agree: `editPlan` 0.71 → 0.07 for v1.25, 0.63 → 0.56 for arm A (lower in 5 of 6 pairs), 0.69 → 0.68 followers only, 0.74 → 0.34 leader `doMove` (lower in 6 of 6), 0.73 → 0.67 leader `doFollow`.

### What else moved

[measured, `rows.py`, `panel_read.py`, `hits.py`, ten pairs per cap]

| Arm A, master → arm | 30 | 60 |
| --- | --- | --- |
| Attackers alive (`aAlive`) | 0.839 → 0.902 | 0.842 → 0.747 |
| Defenders alive (`dAlive`) | 0.140 → 0.108 | 0.166 → 0.186 |
| Ground gained, m (`aFwdM`) | 63.5 → 81.4 (7/10) | 65.1 → 70.2 (6/10) |
| Exposed idle time (`expIdle`) | 0.120 → 0.111 | 0.116 → 0.112 |
| While moving: in an enemy's sight and unprotected | 0.149 → 0.128 | 0.129 → 0.137 |
| Leader seconds 25 m or more ahead of the squad's centre, per mission | 26.7 → 59.0 | 44.2 → 50.1 |
| Same, 50 m or more | 0.3 → 8.2 | 2.6 → 13.0 |
| Slowest follower behind the leader, m: median, 90th percentile | 20.5, 36.3 → 24.0, 55.9 | 20.4, 40.5 → 20.0, 46.0 |

- **Losses and ground give no verdict.** Attackers fare better at 30 fps and worse at 60, and no arm's difference reaches three standard errors ([the floor](#the-floor-how-far-master-is-from-itself)).
- **v1.25 left more men idle in the open.** `expIdle` 0.117 → 0.148 at 30 fps (3.1 standard errors, no pair lower) and 0.123 → 0.154 at 60 (1.4). Arm A does not bring that back.
- **Cohesion is the measurable price.** The leader spends 8–13 s per 150 s mission 50 m ahead of his squad, against almost none on master. v1.25 did the same (9.5 and 15.2 s). It is far from the 150–180 m of long strides under the alarm.
- **No sign of extra hits after a command.** Hits per 100 moments in the next 10 s, with 95% intervals over missions, beside master's soldiers seen at rest, free and unsuppressed on MOVE with a far destination:

| | Arm A's command, 30 | Master, same state, 30 | Arm A's command, 60 | Master, same state, 60 |
| --- | --- | --- | --- | --- |
| Leaders | 1.7 [0.0, 4.4], n 173 | 3.1 [1.4, 5.4], n 355 | 7.0 [2.2, 13.7], n 158 | 7.2 [2.6, 13.1], n 345 |
| Followers | 0.7 [0.0, 1.8], n 544 | 2.1 [0.4, 4.9], n 713 | 2.0 [0.0, 4.8], n 489 | 2.8 [0.9, 5.4], n 615 |

  The comparison is not exact. Master's log does not say who leads his own formation or whether he sees his target, both of which the routine asks. The routine's men were in an enemy's sight less often when it acted (0.28–0.40 of cases against 0.40–0.54), so they had an easier start.

### Holds: one ending comes back, a shorter hold is not shown

v1.25's followers leave their cover holds sooner. The coordinator asked whether the routine is why, through men who have lost their formation leader: such a man's hold can end "order resumed", which needs no man to return to and an old move to go back to (`c95a855:addons/main/lib/task.sqf:1203`, the same rule on v1.25). [measured, `holds_end.py`, attacking followers, all holds that ended, ten missions a side]

| | Mean hold, s, 30 | Difference (SE), pairs lower | Ended "order resumed", 30 | Mean hold, s, 60 | Difference (SE), pairs lower | Ended "order resumed", 60 |
| --- | --- | --- | --- | --- | --- | --- |
| *Control* | 14.2 → 15.2 | +0.3 (1.6), 5/10 | 8/213 → 9/238 | 15.0 → 15.4 | +1.0 (1.4), 4/10 | 11/220 → 14/274 |
| **Everybody** | 14.9 → 12.1 | −2.8 (1.1), 6/10 | **10/268 → 39/272** | 15.2 → 15.0 | −0.2 (1.9), 6/10 | 15/252 → 30/231 |
| Followers only | 15.2 → 15.3 | −0.3 (1.7), 4/10 | 8/222 → 22/230 | 15.4 → 14.8 | −0.4 (1.5), 5/10 | 14/244 → 16/252 |
| Leader, `doMove` | 17.7 → 14.6 | −3.1 (1.4), 9/10 | 14/228 → 24/239 | 14.3 → 13.0 | −1.2 (1.3), 7/10 | 8/219 → 15/258 |
| Leader, `doFollow` | 16.3 → 15.2 | −1.4 (1.4), 7/10 | 15/264 → 7/234 | 14.3 → 14.4 | 0.0 (1.2), 6/10 | 12/256 → 10/261 |
| *v1.25* | 15.9 → 11.0 | **−4.9 (0.9), 9/10** | **12/250 → 46/211** | 15.5 → 8.5 | **−6.6 (0.8), 10/10** | **8/230 → 57/200** |

- **The path is real.** Arm A ends more holds with "order resumed", at 30 fps by 0.11 of them (SE 0.02, no pair lower) and at 60 by 0.07 (0.03, three pairs lower). Most of them belong to men who led themselves when the cover move began: 28 of the 113 and 23 of the 89 holds of such men ended so, against 11 of 152 and 7 of 133 for men in somebody else's formation.
- **It is not what shortened the holds at 30 fps.** With master's share of that ending arm A's mean would be 12.7 s and not 12.1, so it accounts for 0.6 of 2.8 s. The rest is "threat lost" coming after 11.2 s instead of 12.8, and fewer holds running to their maximum (8% against 13%), which the rule above does not touch.
- **Nor is the 2.8 s established.** It is 2.5 standard errors and lower in 6 of 10 pairs. At 60 fps the same ending rises and the mean does not move.
- **v1.25's own shorter holds are mostly something else.** "Order resumed" accounts for 0.7 of 4.9 s and 0.6 of 7.0. One in five of its holds (44 of 211, 37 of 200) ends "anchor too far" after 3 to 4 s, an ending that master and every arm have in at most 4 holds of 200 to 270. The two together account for 3.4 and 2.6 s.

## A version consistent with the charter

**None of the arms is one, and the one that could have been does nothing.** `doFollow` himself leaves the route with the group and keeps every waypoint edit, but it does not get the leader moving. What gets soldiers moving in arm A is a private copy of the squad's waypoint, renewed every 3 s. That is the wrong side of the line drawn in the charter: it pulls men out of one another's formation, it takes the group's order out of the mission's hands (36 of 120 men still on the old goal after an edit, 111 of 133 on v1.25), and it has no memory of having tried.

### The version to compare it with

Described at the coordinator's request, **not built**. A soldier leaves his slot by his own decision, through the owners that already exist, on a leash to his leader, and gives nobody an order.

- **Who and when.** A follower, not the leader, free of tasks and holds, on the group's live MOVE, who has stood for a few seconds with suppression at 25 or less. Never under a player, a personal order, HOLD, GUARD or SENTRY, or a lock.
- **The decision is already there, without an act.** `bcombat_fnc_initiative_try` offers such a soldier `advance`, worth 6 to 10 points against staying, recovering, shooting or a better position (`c95a855:addons/main/lib/voluntary.sqf`). If `advance` wins, `bcombat_fnc_voluntary_commit` returns without a command and leaves him to Arma, which leaves him standing. The version gives that option something to do: one hop to a protected place ahead.
- **The act.** `bcombat_fnc_task_move_to_cover` through `bcombat_fnc_task_set` at initiative priority. Owner admission, the order snapshot, the hold and the release already exist there, and the hand-back is his own `doFollow` to his leader. No new issuer of commands.
- **The destination.** Chosen for each hop in the direction of the waypoint *as it is then*. It is never kept, so an edit costs at most the hop he is on.
- **The leash.** A new intent for `bcombat_fnc_leash_area`, centred on his leader. Today's is 8 m around the slot (`bcombat_halt_radius`), inside which there is nowhere to go. The logs suggest about 40 m, see below.
- **What "no order to anyone" cannot promise.** Arma itself drops every man who was following him when he gets a `doMove` (121 of 121 and 85 of 85 in arm A), and about four in ten followers had somebody following them at that moment. bCombat's cover moves do this today. Either only a man whom nobody follows may go, or the effect is accepted and measured.

### What the data say about it, and what they cannot

- **How far the leash would have to reach** [measured, `leash.py`, followers from 20 s, metres walked forward while free]. v1.25's followers made 83% of those metres within 40 m of their leader at 30 fps and 78% at 60, and 55% and 50% within 25 m. For arm A it is 73% and 82% within 40 m. Median distance to the leader is 22–24 m on every build. So v1.25's advance was mostly made inside a leash of about 40 m, and a leash of 8 m around the slot would forbid it.
- **No arm measures the version.** The followers-only arm has the same people leaving their slots, but by a command from outside, with no leash, to a private copy of the waypoint and not to a protected place. In standing time that was worth nothing beyond the floor at either cap. **So there is no evidence that the version would make a squad stand less**, and one reason to doubt it: it leaves the leader waiting too. It is no proof against it either. The arm reached few men, and a hop to cover is a different act, whose effect on exposure and losses it cannot show.
- **The known risk** is that each hop ends in a hold, and time in holds is the half of the gap no arm closes. An earlier prototype offered such a bound and soldiers took it [about once per squad in two minutes](../workpad/overnight_batch.md#the-advance-under-contact).
- **How the leader fares** is not addressed. He would still wait for his squad, for as long as the squad is behind.

## What these runs cannot tell

- **One scene.** Broken ground, 24 against 24, defenders in place, no player, no Headless Client. Nothing here was watched by a person. Whether the fights look better is open.
- **Arm A at 60 fps**, which missed the pair rule and lies within master's distance from itself.
- **Losses and ground gained.** Ten pairs do not resolve them. See [the floor](#the-floor-how-far-master-is-from-itself).
- **The rest of v1.25's gap.** Its shorter holds are not restored beyond the floor by any arm, and most of their cause lies outside the recovery. That question belongs to the study of holds on the teamfight harness.
- **Interactions.** The arms run beside master's long strides, initiative and cover. On v1.25 the routine ran beside its own.
- **Arm A on its own terms.** The routine asks for a target he cannot see and for his own formation. Neither is in the observer's frame, so the comparison groups on master are only the visible part of that state.
- **Only the smoke missions, two tests and the panels were run on the arms.** They are instruments. No full suite was run on them.

## Open

- **Is the pace worth its price?** A question for the maintainer, see the [answer](#answer).
- **v1.25's shorter holds** belong to the study of holds on `claude/teamfight_harness`. The ending to look at is "anchor too far".
- **A second control panel** is queued by the coordinator. Rerun `floor.py` with it.
- **The version described above** needs a plan in `docs/plans/` before anybody builds it. The first number to get is how often a follower would find a protected hop ahead. An earlier prototype of a bound found one [about once per squad in two minutes](../workpad/overnight_batch.md#the-advance-under-contact).
- **Harness request.** Per observer frame: `expectedDestination` mode, `formLeader` uid, `assignedTarget` uid and the real group leader's uid. Per command bCombat issues: one event with the issuing function. The arms had to log these themselves.

## How the candidate was found, from existing logs

This part was written before the experiment, by the study's first author, from panels that already existed. A second reader reproduced its counts from the logs before the arms were built. Three counts led to the recovery:

1. Leader stands begin equally often on every build. Only their length differs.
2. The excess is stands that begin from a walk with the squad 16 m or more behind: 3 of 83 last 10 s on v1.25, 91 of 225 on master.
3. At 30 fps v1.25's restarts lock to the maintenance tick. At 60 fps they do not.

### Data

| Run id | Base | Head | Pairs | Directory (harness contributor's worktree `agent-a35d4d84388214fc2`) |
| --- | --- | --- | ---: | --- |
| `ab1-f6a503c2a9af` | v1.25 `527e4d9` | master `c95a855` | 10 | `.hemttout/test/ab/` |
| `ab1-56e41edb9bf2` | master | master | 10 | `.hemttout/test/ab/` |
| `ab1-c5369f37c142` | control `5f6d839` | master | 10 | `tmp/runner/.hemttout/test/ab/` |
| `ab1-cde2b6ef98fa` | master | combat hand-back `28bd50b` | 6 | `tmp/runner/.hemttout/test/ab/` |

The later 60 fps runs are listed [in their own section](#at-60-frames-a-second). All four use `bench_teamfight/broken_ground_24v24_w` and `_e`, 24 against 24. Attackers have uid 0–23 (squad = uid // 8). The observer writes a frame about every 1.25 s, stamped to the integer second, plus `lpause` events timed to about 0.15 s. The tick tuple is defined in `teamfight_observer.sqf` on `claude/teamfight_harness`.

A **free stand** is a run of frames in which the squad's leader is below 0.3 m/s, has no bCombat task (code 0) and has a valid expected destination more than 25 m away. The leader is approximated as the squad's lowest living uid. Stands count from 20 s into the mission. Duration is the first frame that no longer qualifies minus the first frame. Stands of 10 s or more reproduce the baseline's leader-stall counts exactly: v1.25 17 / 232 s and master 40 / 769 s in `f6a5` [count, `episodes.py`, `pairs.py`]. **Lag** is the median of the followers' distances behind the leader along the advance (+y), taken at the first frame.

### Findings

#### Stands begin equally often

[count, `survival.py`]

| Build | Missions | Leader-min | Stands per leader-min | Share lasting ≥ 10 s | Ended within the next 2.5 s, for stands alive at 7.5 s |
| --- | ---: | ---: | ---: | ---: | ---: |
| v1.25 | 10 | 64.7 | 4.45 | 0.059 (17/288) | 29/41 = 0.71 |
| Control | 10 | 64.5 | 3.97 | 0.113 (29/256) | 13/41 = 0.32 |
| Master | 46 | 295.9 | 4.34 | 0.136 (174/1283) | 78/235 = 0.33 |
| Hand-back | 6 | 38.5 | 4.10 | 0.082 (13/158) | 11/24 = 0.46 |

The builds agree up to about 5 s. v1.25 then ends its stands at about twice master's rate.

#### The excess is stands that begin from a walk with the squad behind

Below is the survival of stands that begin from a walk (previous frame above 0.3 m/s with no task), by lag at onset. Each cell is P(duration ≥ t) [count, `surv_walk.py`].

| Lag ≥ 16 m | n | 4 s | 6 s | 8 s | 10 s | 15 s | 20 s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| v1.25 | 83 | 0.60 | 0.28 | 0.17 | **0.04** | 0.02 | 0.00 |
| Control | 48 | 0.65 | 0.52 | 0.46 | **0.40** | 0.25 | 0.15 |
| Master | 225 | 0.70 | 0.56 | 0.47 | **0.40** | 0.28 | 0.13 |
| Hand-back | 32 | 0.66 | 0.47 | 0.44 | 0.28 | 0.19 | 0.16 |
| **Lag < 8 m** | | | | | | | |
| v1.25 | 60 | 0.52 | 0.30 | 0.17 | 0.08 | 0.02 | 0.00 |
| Control | 62 | 0.40 | 0.18 | 0.08 | 0.02 | 0.00 | 0.00 |
| Master | 291 | 0.47 | 0.22 | 0.12 | 0.07 | 0.02 | 0.01 |

- **What preceded the stand.** Stands that begin within one frame of a cover move or hold ending are short on every build. Lasting 10 s: v1.25 0.083 (6/72), master 0.045 (13/291), control 0.046 (3/65) [count, `afterhold.py`]. Cover hand-backs, the second suspect, are therefore not what makes the long stands.
- **Per pair** [count, `pairs.py`]. These are seconds of stands of 10 s or more that begin with lag ≥ 16 m, any onset. `f6a5`: v1.25 55 s, master 548 s, master higher in 9 of 10 pairs (one 0/0). `c536`: control 355 s, master 476 s, 5 of 10. `56e4`: master 359 s, master 357 s, 6 of 10. The control is at master's level, so the change happened before `5f6d839`.

#### How the stand ends

[count, `endlag.py`]. Stands that begin from a walk with lag ≥ 16 m and end with the leader moving again:

| Duration | Build | n | Lag at start | Lag at last still frame | Lag halved |
| --- | --- | ---: | ---: | ---: | ---: |
| 4–10 s | v1.25 | 39 | 28.5 m | 24.6 m | 1/39 |
| 4–10 s | Master | 40 | 20.6 m | 18.7 m | 0/40 |
| ≥ 10 s | Master | 58 | 22.9 m | 10.9 m | 34/58 |
| ≥ 10 s | Control | 13 | 21.9 m | 13.1 m | 5/13 |

The v1.25 leader sets off without his squad. The master leader who stays past 10 s usually waits until it has closed about half the gap. This reads as Arma's COMBAT leader waiting for his formation [inferred; *verify* in a no-addon control]. The destination at the end differs from the one at the start in 18% of v1.25 long-stand endings and 22% on master [count, `destchange.py`]. Pursuit is therefore a minor way for a stand to end on both builds.

#### The lock to the maintenance tick

**Method** [code and count, `maint2.py`, `phase2.py` to `phase5.py`, `period.py`]. The observer logs no tick, so a clock was built from what the tick does. On both builds cover holds that end with the reasons "threat lost" or "order resumed" are released by `task_rejoin` inside the maintenance pass (`527e4d9:addons/main/lib/maintenance.sqf:207-212`, `c95a855:addons/main/lib/maintenance.sqf:244-269`). Those release times, collapsed to the first of each 0.3 s cluster, mark passes. The gaps between them concentrate at a period of 2.97–3.15 s on every run (R 0.53–0.75), so the clock is as good on master as on v1.25. That period is `sleep bcombat_features_clock` (default 3) plus the length of the pass (`527e4d9:addons/main/lib/maintenance.sqf:273`).

A restart is the end of an observer `lpause` event: the real `leader group` below 0.3 m/s for 2 s or more, more than 35 m from the goal. A restart counts when the leader's frames through the pause show task 0 and command MOVE, the owner log has no event of his, and a marker lies within 9.5 s. Its phase is (restart − nearest marker) mod 3.07 s. Concentration is tested with the Rayleigh test.

| Free pauses, same destination after the restart | ≥ 4 s: n, R, p | ≥ 6 s: n, R, p | Phase |
| --- | --- | --- | --- |
| v1.25 (`f6a5` base) | 70, 0.27, 0.006 | **36, 0.47, 0.0002** | 2.1–2.2 s |
| v1.25 without a squadmate's release in the 6 s before | 54, 0.30, 0.008 | 28, 0.45, 0.003 | 2.0–2.2 s |
| v1.25, new destination | 11, 0.25, 0.52 | 7, 0.03, 0.99 | none |
| Master `f6a5` head | 33, 0.09, 0.75 | 21, 0.08, 0.88 | none |
| Master `56e4` base / head | 34, 0.21, 0.23 / 37, 0.24, 0.11 | 19, 0.42, 0.03 / 22, 0.22, 0.35 | 0.3–0.5 s |
| Master `c536` head | 47, 0.14, 0.41 | 29, 0.39, 0.011 | 2.6 s |
| Control `c536` base | 32, 0.23, 0.19 | 19, 0.34, 0.11 | 1.2–1.3 s |

The v1.25 lock holds for any assumed period from 2.98 to 3.17 s (`phase3.py`). Counting all free pauses, without the destination split, gives v1.25 ≥ 6 s n = 43, R = 0.39, p = 0.001 against master p 0.6–0.95 in most runs.

**What else could produce the lock, and what was ruled out**

- *A squadmate released on the tick sets off a waiting leader.* The lock survives dropping every restart that came within 6 s after a release in his squad. Master releases holds on the same tick and shows no consistent lock. [count, `phase5.py`]
- *A new order on the tick, such as pursuit.* The lock is in restarts toward the same destination (36), not in those toward a new one (7). [count, `phase4.py`]
- *The leader's own cover activity.* Excluded by the task, command and owner-log conditions.
- *Not ruled out: other v1.25 tick actions that keep the destination and write no owner log.* These are the CQB radar thread (`527e4d9:addons/main/lib/maintenance.sqf:125-142`: within 82.5 m of the nearest enemy, `reveal` at 4 and `doWatch` in `cqb.sqf:48, 88`, retired in v1.26 by `9d76cf8`), `fast_move` (`527e4d9:addons/main/lib/movement.sqf:36-62`: `setUnitPosWeak "AUTO"` when bCombat had him Down, unchanged on master) and the initiative hand-back `doTarget` (`527e4d9:addons/main/lib/initiative.sqf:257-262`). None of them issues a movement order. [code; whether any of them restarts a waiting leader is *verify*]
- *Weak master locks.* Two of the five master sides give p ≈ 0.01–0.03 at ≥ 6 s, at phases (0.4 s and 2.6 s) that agree neither with each other nor with v1.25. Something on master's tick may restart a few leaders. It cannot account for the difference in survival. [inferred]

**Three weaknesses of this test.** [count, code, inferred]

- It does not repeat at 60 fps, where the clock is as good ([below](#at-60-frames-a-second)).
- The reported p is the smallest of several. The test was narrowed from all pauses to free pauses to those with the same destination, at three minimum lengths. No p here is adjusted for that. The lock does not rest on one mission: leaving out any one keeps p at 0.002 or less for pauses of 6 s or more (`fps60_footprint.py`).
- The phase was unexplained at the time. The experiment showed it is the delay between a command and the first step. The measured period leaves about 0.15 s or less for the pass, so the leader's place in it cannot produce 2.1 s. If the recovery sets off the restart, he starts walking about 2.1 s after the command. In the [ablation study](unstuck_ablation.md#independent-mission-scheduling), unopposed soldiers were usually walking within about 1 s of an order. Whether planning under the alarm takes longer is *verify*.

#### At 60 frames a second

Added 23 December 2026. The 60 fps panel is `ab1-02cf63c46ac4` (v1.25 against master, 6 pairs) and `ab1-04223bdcaf62` (master against master, 6 pairs), both at a median 62.0 fps, in `agent-aa25ea32e0e6c4349/tmp/runner/.hemttout/test/ab/`. The scene, the definitions and the code are the same as above. [count, `fps60.py`, `fps60_checks.py`, `fps60_footprint.py`]

| | v1.25, 30 fps | v1.25, 60 fps | Master, 30 fps | Master, 60 fps |
| --- | ---: | ---: | ---: | ---: |
| Missions | 10 | 6 | 46 | 18 |
| Stands per leader-minute | 4.45 (288) | 4.92 (191) | 4.34 (1,283) | 4.34 (506) |
| Lagging stands from a walk that last 10 s | 3/83 = 0.04 | **7/57 = 0.12** | 91/225 = 0.40 | **32/87 = 0.37** |
| Of those still going at 4 s, share that last 10 s | 3/50 = 0.06 | 7/33 = 0.21 | 91/157 = 0.58 | 32/57 = 0.56 |
| Stall seconds per ten missions | 232 | 353 | 662 | 663 |
| Tick lock, pauses ≥ 2 s: n, R, p | 105, 0.21, 0.009 | 79, 0.03, 0.95 | 59, 0.11, 0.49 | 53, 0.14, 0.36 |
| Tick lock, pauses ≥ 6 s: n, R, p | 36, 0.47, 0.0002 | **29, 0.05, 0.92** | 21, 0.08, 0.88 | 14, 0.09, 0.89 |
| Followers planning to the waypoint | 0.376 | 0.359 (4,806/13,386) | 0.053 | 0.052 |

The two tick rows compare the builds within the v1.25 runs only (`f6a5` and `02cf`).

- **Onsets** are again alike on both builds.
- **The cut to long stands is still there, and weaker.** v1.25's survival still falls between 4 and 10 s, from 0.58 to 0.12, against 0.66 to 0.37 on master. With missions as the unit, the difference in the 10 s share gives p = 0.04 against all 18 master missions, and the difference in stall seconds p = 0.10. Within the six pairs, master has more seconds of long lagging stands in only 3 (96 s against 229 s in total). The rise in v1.25's own share, 3/83 to 7/57, could be chance (p = 0.09).
- **The tick lock is gone.** (The experiment later gave the reason for the 2.1 s phase: a leader sets off that long after a command, at both rates.) The clock is not the reason. The observer's frames come every 1.14 s instead of 1.28 s, and release markers placed by the same method lock equally well (R 0.56 at 60 fps, 0.55 at 30). If the lock were as strong as at 30 fps, 29 restarts would show an R this low about once in 10,000 draws.
- **The split's mark is still there.** Followers plan to the waypoint themselves as often as at 30 fps, in every v1.25 mission (0.26–0.41, against 0.02–0.09 on master).

**Reading at the time**, now settled by [the experiment](#answer). The account holds in part. v1.25 shortens these stands at both rates, but "restarted by a command on the tick" is not supported at 60 fps, and the size of the effect there is beyond what six missions can tell. The split formation is the part that fits both rates: a leader whose followers have been handed to another formation leader has nobody to wait for, whenever the command came. That could come from the recovery (H1) or from v1.25's replayed waypoint after cover (H2), and these logs cannot say which. [inferred]

#### Followers

[count, `foltask.py`, all alive attackers from 20 s on, still means below 0.3 m/s]

| Share of frames still | v1.25 | Control | Master | Hand-back |
| --- | ---: | ---: | ---: | ---: |
| Followers, no task | 0.465 | 0.465 | 0.469 | 0.457 |
| Followers, in a hold | 0.080 | 0.139 | 0.161 | 0.157 |
| Followers, in a fire pause | 0.053 | 0.081 | 0.080 | 0.086 |
| Followers, total (n frames) | 0.644 (19,116) | 0.713 (19,062) | 0.727 (82,917) | 0.720 (11,175) |
| Leaders, no task | 0.384 | 0.442 | 0.468 | 0.439 |
| Leaders, in a hold | 0.166 | 0.167 | 0.164 | 0.196 |

The leaders' excess is task-free standing, which is what the recovery acted on. The followers' excess is in bCombat holds and fire pauses, and it is already present on the control. It needs its own investigation. The recovery does leave one trace in the followers: on v1.25 they plan to the squad waypoint themselves in 0.376 of frames (7,184/19,116), against 0.053 on master, 0.070 on the control and 0.061 on the hand-back. Every v1.25 mission (0.28–0.44) is above every master and control mission (0.02–0.11) [count, `wpdest.py`]. That fits the formation split that a leader `doMove` causes (next section) [inferred].

### What the recovery did to this leader, line by line

[code, `527e4d9:addons/main/lib/maintenance.sqf`]

- **Line 224.** The tick calls `bcombat_fnc_unstuck_unit` for every local, non-player-led soldier whose `behaviour` is COMBAT, unless that tick has just released his cover hold. It runs first, before pursuit, the radar, combat actions, halt cover, contact cover and initiative (lines 215–232). Afterwards the loop sleeps 3 s (line 273).
- **Lines 11–18.** It needs `can_reposition`, `vectorMagnitude velocity == 0` exactly, owner admission at background priority for "move", `_unit == formLeader _unit`, bCombat suppression ≤ 25, and not `is_command_busy`. MOVE is not busy (`527e4d9:addons/main/lib/predicates.sqf:284-293`). There is **no check of the current command**.
- **Line 20.** Either no assigned target, or one he cannot see.
- **Lines 21–26.** `expectedDestination`. The mode must be LEADER PLANNED or DoNotPlan.
- **Lines 28–70.** If the planned point is more than 25 m and less than 100 km away, the routine walks `units group` up to the soldier himself. The first living squadmate who is free, within 25 m and at least 3 times that far from his own planned point gets a `doFollow` (line 67). Otherwise the soldier gets **`doMove` to his own planned point** (line 69). For the group leader no earlier squadmate exists, assuming the leader is first in `units` [*verify*]. So he gets a `doMove` to the point Arma planned for his waypoint.
- **Lines 71–80.** A point at 100 km or more (the 1e9 sentinel), or a short plan that is ready or under 5 m away, gets a `doFollow` to his formation leader (himself, for a leader).

What happens next is recorded elsewhere [prior evidence]. In the [native formation study](native_formation.md#temporary-leaders), 8/8 traced leader retries changed both formation-leader fields in the same frame. A `doMove` on a group leader's correct LEADER PLANNED point split formation leadership `0000 → 0111` in [6/6 unloaded native groups](native_formation.md#is-the-command-itself-sufficient), and member 1 kept LEADER PLANNED. The routine then sent members back with `doFollow` on later visits (24 member redirects in the traces). After the re-issue the leader is a personal mover, no longer waiting on a formation behind him. That matches stands that end with the squad still 25 m behind, and followers who often plan to the waypoint [inferred].

### What `b947d0e` changed, and why

[code, `git show b947d0e`, 14 December 2026, released in v1.26 through merge `be6872d`, changelog v1.26: "Recovery leaves active movement orders alone"]

- It adds `if (currentCommand _unit != "" || !is_ai_unit || !local group || is_player_led) exitWith {}`, now `c95a855:addons/main/lib/maintenance.sqf:13-14`. The comment reads: "A fresh mission MOVE can be motionless with the previous point still readable. Neither that nor a stalled chase gives us the order to retry."
- It accepts LEADER PLANNED only (`c95a855:…:33`), with the comment "A DoNotPlan point survives cancellation. Never replay it or follow another soldier on the strength of that residue."
- It ignores a squadmate's sentinel distance when choosing whom to follow (`c95a855:…:63`).
- Later, `957b061` (22 December, after `5f6d839` and v1.28) also requires no known enemy and no hold at the call site (`c95a855:…:286`). The control already shows master's level without it.

**Why.** The [ablation study](unstuck_ablation.md) found that on v1.25 valid orders were lost at zero speed:

- A fresh scripted 32 m order at the tick reached its goal 0/6 times with the helper and 2/2 without. The 3.8 m case also went 0/6 against 2/2. The mechanism was the sentinel branch: DoNotPlan at 1e9 → `doFollow` self → JOIN.
- Short orders dispatched 250–20 ms before a tick reached 0/12 against 6/6.
- A subordinate's fresh 42 m order beside an idle leader reached 0/4 against 2/2, through the follow branch.
- A blocked start drew 111 retries in 128 visits, each resetting the plan.
- In December's benchmarks the leader's personal `doMove` was the first recovery command in 48/48 groups. It left 0/48 leaders on an edited waypoint ([follow](../plans/perceived_evidence/follow.md#master-needs-the-personal-move-to-create-this-pattern)).

The same benchmarks showed what the cut cost: group progress fell from 125 to 77 m with both commands removed, and the personal `doMove` alone restored it to 106 m. The command gate removed the harmful branches, but it also removed the retry for a leader whose MOVE is the group's own waypoint.

#### Which of the protected cases each restore would bring back

| Case protected by the guard | Faithful v1.25 restore | Leader-only re-issue |
| --- | --- | --- |
| Fresh scripted order lost through the sentinel branch | Back | Avoided: LEADER PLANNED only, never DoNotPlan, no sentinel `doFollow` |
| Short late order lost through the short-plan branch | Back | Avoided: plan over 25 m only |
| Subordinate's order lost by following an idle leader | Back | Avoided: group leader only, no follow branch |
| A scripted order to another point replaced | Back | Avoided: the planned point must match the active MOVE waypoint |
| Retries every 3 s at a blocked start | Back | **Still there** for a blocked leader on his waypoint. A real version needs a bounded retry |
| Leader detached from later waypoint edits (0/48) | Back | **Back with `doMove`**. **Avoided with `doFollow` self**, also when repeated: 0 of 126 men on the old goal [measured] |
| Formation leadership split (6/6) | Back | **Back with `doMove`**: 139 of 139 leaders who had men. None with `doFollow` self, 524 commands [measured] |
| Release-tick exception | Kept | Kept |

### Every v1.25 path that can reach this leader

[code] The leader in question: group leader, command MOVE, no bCombat task, standing, COMBAT.

| Path | v1.25 | What it does to him | Master `c95a855` | Change and release |
| --- | --- | --- | --- | --- |
| Legacy recovery | `maintenance.sqf:8-83`, called at :224 | `doMove` own planned point, every tick | Exits on any command (:13-14). LEADER PLANNED only (:33). Called only with no hold and no known enemy (:286) | `b947d0e` v1.26. `957b061` after v1.28 |
| Pursuit | `maintenance.sqf:93-123`, `movement.sqf:64-84` | With a hidden assigned target: `doMove` to its last position, followers `doFollow` | One recent corroborated sight, spent at dispatch. Yields to a MOVE waypoint (`maintenance.sqf:103-140`) | `1d7d92e`, `65941d8`, `9bae3aa`, `054ee02`, `9bd0dbf`, all v1.26 |
| CQB radar | `maintenance.sqf:125-142`, `cqb.sqf:48, 88` | `reveal` at 4, `doWatch` | Removed | `9d76cf8` v1.26 |
| Combat actions | `maintenance.sqf:144-170`, `movement.sqf:36-62` | Grenade (a task); `setUnitPosWeak "AUTO"` if bCombat had him Down | Same, plus initiative inside (`maintenance.sqf:152-181`) | — |
| Halt, contact cover, initiative | `maintenance.sqf:228-230` | Tasks (end a free stand); initiative hand-back `doTarget` (`initiative.sqf:257-262`) | Inside the decision model (`voluntary.sqf`) | Several, mostly after v1.28 |
| Cover hand-back | `task.sqf:1091-1104`, prior move saved at :1580-1592 | At hold end: `doMove` prior move, his waypoint point | `doFollow` self on a shared route (`task.sqf:1516-1536`) | `a676d6a` v1.26 |
| Reveal on hearing and incoming fire | `geometry.sqf:327-344` | `reveal` at 4 | Only a precise visible sight | v1.26 "Confirm Visible Contacts" |
| Group behaviour | `hearing.sqf:39, 120`, `suppression.sqf:70` | `setBehaviour` COMBAT or AWARE on the group | Not traced | *verify* |
| Danger FSM | `danger.fsm:127, 149` | `forceSpeed 0` only for units bCombat does not handle | Identical | — |

What master does to him that v1.25 did not [code]:

- Long strides borrow AWARE for the planning moment, but cannot act under the alarm (`c95a855:addons/main/lib/stride.sqf:34-35`).
- The formation refresh (`8af3a03`, v1.26) acts only while the leader moves, and is skipped altogether while Long Strides is on (`c95a855:addons/main/lib/maintenance.sqf:179`).
- Neither path restarts a standing leader under the alarm.

### Hypotheses, and what became of them

1. **H1. The recovery's re-issue to a standing leader, cut by `b947d0e` (v1.26).** Confirmed for the leader's stall by the leader-only `doMove` arm at both caps.
2. **H2. Detached followers.** The same thing seen from the other side: the re-issue *is* what detaches them. The cover hand-back (`a676d6a`) was not needed to explain the leader's stall, and was not tested on its own.
3. **H3. Pursuit narrowed**, and **H4. radar and `reveal` retired** (`1d7d92e`, `65941d8`, `9bae3aa`, `9d76cf8`, v1.26). Not needed for the leader's stall. Not excluded as part of what the arms do not restore.
