# Larger fights on current master: does the advance still stall?

[Research queue](README.md) · Last updated 2026-12-23, evening · Tested refs master `c95a855`, v1.25 `527e4d9`, control `5f6d839`, hand-back `28bd50b`, advance under contact `707a734`, formation-refresh control `5e0656f` · Fixture: the teamfight harness on `claude/teamfight_harness` (`944039d`, then `6f3fa60`) · [Replay kit](probes/larger_fights_baseline/README.md) · [Harness record](../plans/teamfight_benchmarks.md)

## Answer

**Yes. Current master stands still more than v1.25 in a 24 against 24 assault, at 30 and at 60 frames a second. Followers account for most of it, and leaders stand more by about the same amount each. Between 20 and 90 s the extra is mostly cover holds that last longer. After 90 s it is mostly followers standing free on a move order. They hold a formation plan, and their place is near. On v1.25 most followers had a destination of their own.**

> **Corrected on the evening of 23 December.** This report first said that squad leaders carried the extra stillness. With the real leader logged, and at both frame rates, that does not stand. The [follow-up below](#who-stands-and-why-both-frame-rates-real-leader) replaces the "Who" paragraph and the reading of [Who carries it](#who-carries-it). The counts in the older sections are unchanged and were reproduced, but they take the lowest living soldier as the leader and hold for 30 frames a second only.

- **Sustained stops** (living attackers below 0.3 m/s for eight samples running, nominally 4 s, about 5 s at this host's frame rate): 0.29 on v1.25 and 0.39 on master, higher on master in **10 of 10** mirrored mission pairs. Paired 95% interval +0.08 to +0.12. The same-build control on master moved 0.38 to 0.39 (6 lower, 1 equal, 3 higher). The playtest build `a08a80d` showed +0.09 in 10 of 10 on 22 December.
- **When.** With 13 or more defenders alive master stands still a little more (0.79 against 0.73 of samples), and the whole difference is soldiers in a recorded cover hold (0.30 against 0.15). With six or fewer defenders left master stands still 0.68 against 0.56, higher in **8 of 8** pairs that reached that phase, and the extra is soldiers on MOVE with no task (0.57 against 0.46). After 90 s, fewer attackers move at walking pace on master in **10 of 10** pairs (0.30 against 0.40).
- **Who.** Leaders are 15% of the attackers' time and make up 12 to 17% of the gap in sustained stops over four ten-pair panels, two at each frame rate. Leaders' long stalls (free, still for 10 s or more, destination over 25 m away) are more frequent on master, but one same-build run moved them by as much as the weaker panels did.
- **Holds.** An attacking follower's cover hold lasts about 15 to 16 s on master against 9 to 10 s on v1.25. He is held longer than the fire lasts, though mostly not longer than he knows of an enemy. The 80 m limit of `990c240` was the first suspect. Put back at 25 m on master, it lowers the average to 10.7 and 10.8 s only by ending nearly half the holds early. The others stay as long as before, and [standing hardly changes](#the-25-m-limit-put-back-what-it-showed). Keep 80 m.
- **Late standing.** Putting v1.25's recovery routine back on master, an experiment of the late-stall study, cuts sustained stops after 90 s from 0.438 to 0.308 at 30 fps (10 of 10 pairs). At 60 fps the drop is within what two sides of one build give. It gives followers far destinations again at both. So at 30 fps much of the late part comes from losing the routine that v1.26 switched off for soldiers with an order.
- **Ground and losses.** Master gains less ground on all five v1.25 panels, in 38 of 50 pairs. Only one of them clears the [same-build floor](#same-build-floor) by itself, so the direction is likely and the size is not known. Attackers' losses show no difference.
- **Against plain Arma.** Up to 60 s, while both sides are still fighting, master stands about as much as Arma without bCombat, and v1.25 stands less than either. Plain soldiers stand free in the open, master's in cover. Plain attackers get to the objective far more often, and far fewer of them live (0.37 and 0.52 alive at the end against 0.78 and 0.86). Their fights are over too soon to compare the late phase.
- **Fighting or idle?** Not settled. How much of the extra standing is soldiers who have just fired changes more between two sides of one build than between v1.25 and master.
- **What else moved.** In master's favour: cover moves that make progress (0.82 against 0.68 of moves, 10 of 10), screened landings, fewer abandoned cover moves (11 against 34 a mission, 10 of 10), more rounds and hits from protected positions with a confirmed sighting (8 of 10 each), less exposed idling (7 of 10) and fewer stragglers (6 of 10). Against it: more blind stationary time (0.17 against 0.10, 8 of 10; soldiers in a blind stretch of 12 s or more 0.14 against 0.04, 9 of 10), fewer squads with four soldiers advancing at once (8 of 10), and defenders who survive the 150 s (0.18 against 0.09 of them, 8 of 10). Gain toward the objective fell from 81 to 67 m in 7 of 10 pairs, inside the same-build spread. Attacker losses did not change. *(23 December, evening: with four more panels the loss of ground is no longer within the spread, see [ground and losses](#what-goes-with-it-ground-and-losses).)*
- **Since when.** Before this week. `5f6d839`, master on 22 December before voluntary positioning, long strides and Keep Moving Under Fire, reads 0.39 against master's 0.41 in the same panel (+0.02, higher on master in 8 of 10, interval −0.01 to +0.04). This week's merges did not reduce the stall. Master's leaders may stand a little more late in the fight than on `5f6d839` (7 of 8 pairs, about twice the same-build swing), which ten pairs do not settle. The week's clearest gain is more hits from protected positions with a confirmed sighting (10 of 10).
- **Under Arma's alarm.** In every mission that logged it (16 on master, 10 on `5f6d839`, 6 on the hand-back branch), Arma's alarm came up 4 to 11 s into the fight and never lapsed for any squad: 0 lapses in 192 squad-fights. It was up in every leader second after 20 s and through every leader stall. The COMBAT hand-back of `claude/combat_handback` waits for the alarm to lapse, so it never acted: no order given back in 36 squad-fights over six pairs. Its differences from master there have no mechanism, since the branch issued no order master did not.

- **Follow-up, two prototypes** ([below](#follow-up-prototypes-that-aim-at-the-late-stall)). Advance under contact `707a734` rarely acts here (19 bounds in ten fights, 6 of 36 leader stalls ended by one) and leaves the late rows within the same-build spread. The formation-refresh control `5e0656f` cuts sustained stops (0.40 to 0.36, 5 of 6 pairs) through the followers, while its leaders stand more. Both ran on a shared machine.

**Limits, of the sections from the first study.** One scene (broken ground on VR, three squads a side, 150 s, objective 166 m away), dedicated server only, 30 fps, ten mission pairs per comparison (six for the hand-back). "No task" is the observer's reading of bCombat's task and hold records. It does not exclude a formation wait, an engine plan or a transient action between samples. The leader is approximated as the lowest living soldier of its squad. Everything here is automated, none of it a playtest.

**Implication.** A fix aimed at the leader alone would reach under a fifth of the gap. The two follower effects are larger. For the late standing the recovery routine is a tested cause at 30 fps, but v1.26 cut it to keep it off active orders, so it should not simply come back. For the holds the distance limit has been tested and should stay at 80 m. Why the holds that run their course last 15 to 16 s on master and 10 to 12 s on v1.25 is open. A soldier who stands and fires is not a fault, but these logs cannot yet say how much of the extra standing that is. Judge any fix on sustained stops and on the length of holds that run their course, against a same-build control. The mean over all holds misleads: ending many of them on arrival lowers it.

## Who stands, and why: both frame rates, real leader

Added 23 December, evening, on the upgraded host (62 GiB). Attackers only. Ten mirrored mission pairs per panel. All 80 missions of the four v1.25 panels ran at their cap (30.1, and 61.7 to 62.1 fps) with `ratiomin` 0.91 to 0.93. The two caps are never pooled, and levels of sustained stops must not be compared between them, because eight samples last about 5.1 s at 30 fps and 4.6 s at 60.

| Panel | Cap | Run | Seed | Leader |
| --- | ---: | --- | --- | --- |
| Reference (coordinator's), v1.25 against master | 30 | `ab1-8555fe01baf0` | 20270111 | rebuilt from pause events |
| | 60 | `ab1-f9be1517fd04` | 20270112 | rebuilt from pause events |
| Rerun, v1.25 against master | 30 | `ab1-ddcb1da8c53e` | 20270311 | logged by the observer |
| | 60 | `ab1-c2d2978bc8f4` | 20270312 | logged by the observer |

### Same-build floor

The coordinator ran master `c95a855` against itself on this host, ten pairs at each cap: `ab1-c8d34a056de8` at 30 fps and `ab1-c0f857f2c312` at 60. They use the reference panel's mission, byte for byte. Both tables come from [paired_floor.py](probes/larger_fights_baseline/paired_floor.py). The number in brackets is the difference in standard errors (SE) over the pairs. **Bold** means 3 SE or more with at least nine pairs in ten on one side. That is the working rule here, or a second panel that repeats the result.

| Mean per mission pair, head minus base | 30: same build | 30: v1.25 → master, reference | 30: rerun | 60: same build | 60: v1.25 → master, reference | 60: rerun |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Sustained stops, 20 to 90 s | +0.010 (+0.5) | **+0.095 (+6.5)** | **+0.096 (+4.0)** | +0.024 (+1.2) | **+0.110 (+5.6)** | **+0.133 (+8.0)** |
| Sustained stops, after 90 s | −0.013 (−0.3) | **+0.119 (+4.9)** | **+0.165 (+6.6)** | +0.075 (+1.8) | **+0.126 (+5.9)** | **+0.213 (+12.5)** |
| … a follower's own, after 90 s | −0.001 (−0.0) | **+0.119 (+5.2)** | **+0.165 (+6.5)** | +0.082 (+1.7) | **+0.128 (+4.9)** | **+0.217 (+10.8)** |
| … a leader's own, after 90 s | −0.096 (−2.0) | +0.134 (+2.5) | +0.162 (+3.8) | +0.035 (+1.2) | +0.139 (+2.4) | **+0.197 (+4.6)** |
| Leader stalls of 10 s or more, s | −28.8 (−1.7) | **+46.7 (+4.7)** | +34.1 (+3.0) | −23.6 (−1.0) | **+42.5 (+3.2)** | +8.7 (+0.5) |
| Mean hold, s | +0.1 (+0.1) | **+5.4 (+7.3)** | **+4.9 (+5.0)** | +0.8 (+0.6) | **+6.0 (+9.9)** | **+6.3 (+6.9)** |
| Seconds held | +49.3 (+1.0) | **+206.7 (+4.8)** | **+191.4 (+4.3)** | +118.4 (+1.6) | **+199.8 (+4.3)** | **+220.9 (+6.0)** |
| … no near miss or hit for 6 s | +22.6 (+0.8) | **+125.9 (+5.9)** | **+122.4 (+5.8)** | +62.8 (+1.9) | **+96.6 (+5.8)** | **+122.4 (+4.6)** |
| … over 10 s after the last threat | +15.0 (+1.1) | **+28.4 (+5.2)** | +24.8 (+2.8) | +16.6 (+1.6) | **+33.0 (+4.0)** | **+40.9 (+3.7)** |
| Free, place over 25 m off, after 90 s | +0.027 (+1.1) | **−0.217 (−8.1)** | **−0.278 (−14.3)** | −0.043 (−1.5) | **−0.270 (−10.3)** | **−0.339 (−13.8)** |
| Ground gained, m | −3.0 (−0.4) | −10.6 (−1.3) | −31.9 (−2.9) | −19.3 (−1.9) | −16.5 (−1.5) | **−42.4 (−5.5)** |
| Attackers alive at the end | +0.028 (+0.3) | +0.039 (+0.6) | +0.014 (+0.2) | −0.055 (−1.0) | −0.015 (−0.3) | −0.115 (−2.2) |
| Defenders alive at the end | −0.052 (−0.7) | −0.004 (−0.1) | +0.051 (+0.7) | +0.057 (+0.9) | +0.069 (+1.9) | **+0.138 (+4.7)** |
| Attackers who got to the objective | −0.020 (−0.6) | −0.104 (−2.7) | −0.154 (−2.5) | −0.033 (−1.7) | −0.176 (−2.2) | **−0.291 (−4.5)** |
| Exposed and idle | −0.017 (−1.3) | −0.031 (−3.1) | −0.019 (−1.6) | +0.006 (+0.7) | −0.031 (−1.4) | −0.004 (−0.4) |

| Mean per mission pair, head minus base | 30: same build | 30: master → recovery put back | 30: plain Arma → master | 60: same build | 60: master → recovery put back | 60: plain Arma → master |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Sustained stops, 20 to 90 s | +0.010 (+0.5) | −0.027 (−2.0) | +0.013 (+0.5) | +0.024 (+1.2) | −0.020 (−0.9) | −0.030 (−1.4) |
| Sustained stops, after 90 s | −0.013 (−0.3) | **−0.128 (−9.1)** | −0.069 (−0.9) | +0.075 (+1.8) | −0.064 (−1.6) | −0.021 (−0.3) |
| … a follower's own, after 90 s | −0.001 (−0.0) | **−0.112 (−6.1)** | +0.102 (+2.0) | +0.082 (+1.7) | −0.053 (−1.2) | −0.004 (−0.0) |
| … a leader's own, after 90 s | −0.096 (−2.0) | **−0.208 (−3.7)** | **−0.233 (−3.9)** | +0.035 (+1.2) | −0.142 (−3.1) | −0.135 (−2.6) |
| Leader stalls of 10 s or more, s | −28.8 (−1.7) | **−51.6 (−4.3)** | **−119.1 (−5.2)** | −23.6 (−1.0) | −21.1 (−1.9) | −47.0 (−2.3) |
| Mean hold, s | +0.1 (+0.1) | −2.8 (−2.4) | na | +0.8 (+0.6) | −0.5 (−0.3) | na |
| Seconds held | +49.3 (+1.0) | −75.8 (−1.4) | **+436.8 (+7.3)** | +118.4 (+1.6) | −28.8 (−0.4) | **+368.9 (+20.3)** |
| … no near miss or hit for 6 s | +22.6 (+0.8) | −42.5 (−1.4) | **+246.3 (+8.3)** | +62.8 (+1.9) | −37.4 (−1.0) | **+212.4 (+14.1)** |
| … over 10 s after the last threat | +15.0 (+1.1) | −17.8 (−1.3) | **+58.0 (+5.4)** | +16.6 (+1.6) | −20.8 (−1.6) | **+46.9 (+4.3)** |
| Free, place over 25 m off, after 90 s | +0.027 (+1.1) | **+0.187 (+7.1)** | −0.058 (−2.1) | −0.043 (−1.5) | **+0.185 (+5.2)** | −0.008 (−0.3) |
| Ground gained, m | −3.0 (−0.4) | +17.9 (+2.0) | −17.7 (−1.2) | −19.3 (−1.9) | +5.1 (+0.4) | −17.3 (−1.5) |
| Attackers alive at the end | +0.028 (+0.3) | +0.063 (+1.5) | +0.417 (+4.0) | −0.055 (−1.0) | −0.095 (−1.2) | **+0.344 (+3.9)** |
| Defenders alive at the end | −0.052 (−0.7) | −0.032 (−0.9) | −0.078 (−0.6) | +0.057 (+0.9) | +0.020 (+0.2) | +0.048 (+0.9) |
| Attackers who got to the objective | −0.020 (−0.6) | +0.063 (+1.1) | −0.300 (−3.1) | −0.033 (−1.7) | +0.075 (+1.4) | **−0.349 (−3.8)** |
| Exposed and idle | −0.017 (−1.3) | −0.009 (−1.4) | **−0.135 (−5.0)** | +0.006 (+0.7) | −0.004 (−0.7) | **−0.145 (−8.0)** |

**What clears it, at both caps and on both v1.25 panels:** more sustained stops from 20 to 90 s and after, longer holds, more seconds held and held without fire, and followers whose place is near. In the experiments: the recovery routine brings far destinations back at both caps and cuts late stops at 30 fps. Against plain Arma, master has more survivors, fewer soldiers exposed and idle, and fewer at the objective, on both panels.

**What does not:**

- **The recovery routine's effect on standing at 60 fps.** −0.064 after 90 s is 1.6 SE, and the same build moved by +0.075. An earlier version of this report counted it as about half of the gap. That is withdrawn.
- **Ground gained.** It is lower on master in all five v1.25 panels, but only the 60 fps rerun clears the floor alone, and the same build lost 19 m there. Likely real, size unknown.
- **Leader stalls.** Two sides of one build differed by 29 s a mission at 30 fps, in 8 of 10 pairs. Only the reference panel clears the floor. Use a leader's own rate of sustained stops instead, and expect to need two panels.
- **Defenders alive** clears it once in four panels, **attackers alive** never, between v1.25 and master.
- **Who is shooting while he stands.** See [below](#who-is-shooting-while-he-stands).

**The 60 fps control leans one way.** Three same-build runs exist at 60 fps on this host: this one, and the two sides of the observer comparison with six pairs each (`ab1-8e0a0abade74`, `ab1-2e830a394da9`). Over their 22 pairs the head side had more holds (+5.9 a mission, 2.8 SE), more held seconds without fire (+56 s, 2.6 SE) and less ground (−13 m, 2.4 SE). In `ab1-8e0a0abade74` held seconds without fire rose in 6 of 6 pairs, at 3.8 SE, with the same code on both sides. So the working rule can be met by chance, and held seconds need more care than their SE suggests. I found no cause: the two arms have the same digests, frame rate and port, and either is launched first about equally often. On the share standing still, the coordinator and the harness-speed study pooled 28 same-build pairs at this cap and found no lean, +0.007 after 20 s and +0.014 after 90 s (`docs/workpad/successor_round.md` on master, `736799c`). That pool does not cover holds, so for them chance is my reading and not a result. Master is the head side in every v1.25 panel; a panel with the sides swapped would be a cheap check. The v1.25 gaps in bold are at least three times this lean, except held seconds with or without fire, which are about twice it.

### Role and state

Sustained stops, v1.25 → master. The parts are shares of the gap. Pairs are lower/equal/higher on master.

| After 20 s | Reference, 30 | Rerun, 30 | Reference, 60 | Rerun, 60 |
| --- | ---: | ---: | ---: | ---: |
| All attackers | 0.376 → 0.483 (0/0/10) | 0.360 → 0.493 (1/0/9) | 0.344 → 0.461 (0/0/10) | 0.337 → 0.502 (0/0/10) |
| Leaders' part | 14% | 12% | 16% | 17% |
| In a cover hold | 55% | 46% | 53% | 51% |
| Fire pause | 21% | 26% | 17% | 22% |
| Free on MOVE | 25% | 12% | 31% | 20% |

| 20 to 90 s | Reference, 30 | Rerun, 30 | Reference, 60 | Rerun, 60 |
| --- | ---: | ---: | ---: | ---: |
| All attackers | 0.432 → 0.527 (0/0/10) | 0.427 → 0.527 (1/0/9) | 0.394 → 0.503 (0/0/10) | 0.411 → 0.540 (0/0/10) |
| Leaders' part | 12% | 8% | 13% | 18% |
| In a cover hold | 97% | 74% | 77% | 82% |
| Fire pause | 35% | 44% | 28% | 37% |
| Free on MOVE | −27% | −40% | −7% | −25% |

| After 90 s | Reference, 30 | Rerun, 30 | Reference, 60 | Rerun, 60 |
| --- | ---: | ---: | ---: | ---: |
| All attackers | 0.303 → 0.427 (1/0/9) | 0.276 → 0.449 (0/0/10) | 0.282 → 0.407 (0/0/10) | 0.247 → 0.453 (0/0/10) |
| Leaders' part | 15% | 15% | 18% | 17% |
| In a cover hold | 16% | 26% | 26% | 28% |
| Fire pause | 8% | 12% | 5% | 11% |
| Free on MOVE | 74% | 51% | 74% | 56% |
| A leader's own rate | 0.263 → 0.396 (1/0/9) | 0.271 → 0.434 (2/0/8) | 0.312 → 0.451 (3/0/7) | 0.226 → 0.423 (0/0/10) |
| A follower's own rate | 0.311 → 0.433 (0/0/10) | 0.277 → 0.451 (0/0/10) | 0.277 → 0.399 (1/0/9) | 0.250 → 0.459 (0/0/10) |
| Leader stalls of 10 s or more, after 20 s | 19 (243 s) → 40 (710 s), 1/0/9 | 25 (326 s) → 39 (667 s), 3/0/7 | 26 (344 s) → 40 (769 s), 1/0/9 | 24 (303 s) → 26 (390 s), 3/1/6 |

### The late follower is in formation, not waiting for his leader

- **He stands about as much whatever the leader does.** After 90 s, how the leader spends his time explains −2% to 9% of the followers' gap in sustained free standing on the four panels, counted by the leader's state in the same frame. This is an accounting split. It does not rule out a slower effect of the leader's pace on the squad.
- **What changed is his plan.** In the rerun a living v1.25 follower holds a plan of his own for 0.56 of the time after 90 s at both caps, and a formation plan for 0.39 and 0.40. On master it is 0.23 and 0.18 against 0.67 and 0.71.
- **So his place is near.** Time free on MOVE with a destination over 25 m away falls from 0.42–0.48 of follower time to 0.14–0.21. The extra sustained standing is all at places within 25 m: up to 5 m +0.038 to +0.055, 5 to 25 m +0.044 to +0.103, over 25 m −0.014 to −0.036. The same-build control `ab1-56e41edb9bf2` stays within ±0.011 in each row.
- **Why.** About every 3 s v1.25's recovery routine gave any formation leader standing at rest a personal move to his own planned point (the late-stall study's reading of the code). Restoring it on master brings the far destinations back ([below](#the-recovery-routine-put-back-on-master)), so it is the main candidate and has an experiment behind it. A second difference is only read in code: after cover, v1.25 sends a soldier back with a personal move to his remembered destination, and master sends one on a shared route back with `doFollow` (`a676d6a`, `912483d`). No build with only that changed has been measured.
- **Plain Arma's followers hold formation plans too**, for 0.86 and 0.89 of their time from 20 to 60 s. v1.25's personal destinations are the exception, not master's formation. See [plain Arma](#plain-arma-against-master).

### Followers' cover holds

| Attacking followers | Reference, 30 | Rerun, 30 | Reference, 60 | Rerun, 60 |
| --- | ---: | ---: | ---: | ---: |
| Holds | 228 → 281 | 219 → 272 | 209 → 253 | 218 → 262 |
| Mean length, s | 10.5 → 15.9 | 9.7 → 14.9 | 8.5 → 14.9 | 9.5 → 16.3 |
| Seconds held | 2403 → 4470 (0/0/10) | 2127 → 4041 (1/0/9) | 1770 → 3768 (0/0/10) | 2063 → 4273 (0/0/10) |
| … with no near miss or hit in the last 6 s | 1170 → 2429 (0/0/10) | 1022 → 2246 (1/0/9) | 972 → 1938 (0/0/10) | 1080 → 2304 (0/0/10) |
| … more than 10 s after the last near miss, hit or own sight | 224 → 509 (0/0/10) | 146 → 394 (2/0/8) | 164 → 494 (1/0/9) | 154 → 563 (1/0/9) |
| Released at once or later as "anchor too far" | 45 → 2 | 40 → 1 | 37 → 0 | 35 → 0 |

**Is he held longer than the threat lasts?** Longer than the fire, yes. Longer than his knowledge of an enemy, mostly no. On master 51 to 56% of held seconds have had no near miss or hit for 6 s. In most of those he has fired in the last 6 s or seen an enemy in the last 10 s; in 15 to 19% of held seconds he has done neither. Only 10 to 14% come more than 10 s after the last sign of a threat. All of these grew with the longer holds. That is what a player would see as a man too static "even without incoming fire".

**What sets the length.** The rule is in `addons/main/lib/task.sqf` at `c95a855`, read in code.

- Once nothing has come near him for 4 to 6 s, a hold ends if he has not seen or been endangered by an enemy for 10 s (line 1201).
- A hold tied to a leader otherwise lasts until the leader is 5 m farther off, or 30 s pass (line 2859). A hold with only a remembered destination ends as soon as it is quiet (line 1203), or after 15 s.
- The text of that rule is the same on v1.25. What differs is the limit on his distance from the leader, 25 m there and 80 m on master (`990c240`, v1.27.1). Master can also extend a hold at its cap.
- Of the 5.2 s and 6.8 s by which the mean hold grew in the rerun, 0.7 and 1.1 s come from more holds starting under a formation plan. The rest is longer holds under the same kind of plan, mostly formation: 9.4 → 16.1 s and 9.7 → 16.6 s.
- 43 to 46% of master's held seconds come after he is first more than 25 m from the squad's leader. Cutting both builds' holds there and at 15 s would leave means of 6.1 to 6.3 s on master and 4.8 to 6.2 s on v1.25. That is arithmetic on the logs, not a tested change: a man called back sooner would do something else.

**After the hold** both builds move 6 to 8 m in ten seconds. Fewer of master's men are back in a cover move by then (22 to 27% against 33 to 41%). While a master follower was held, the same man at the same second on v1.25 was standing free in 33 to 40% of the time, walking free in 17 to 20%, held in 11 to 16% and dead in 11 to 15%.

**What the limit was raised for.** The maintainer asked for 80 m in v1.27.1 because soldiers reached shelter and gave it up at once when they were already too far from the leader ([record](../plans/cover_cohesion.md)). Here the 25 m limit called back 16 to 20% of v1.25's holds, most of them at the moment the man arrived. In the wall test behind that change, the first hold under fire went from 0 s to about 10 s, with no measured gain in screening. A later study of larger fights [did not compare 25 m with 80 m](../plans/using_cover.md). Going back to 25 m would bring those lost arrivals back. A middle value, or a limit that applies only once it is quiet, might not. Neither of those two has been measured on this scene. The 25 m limit alone [has, below](#the-25-m-limit-put-back-what-it-showed), and it did bring them back.

### The 25 m limit put back: how the run will be read

Written 23 December, 19:47, before the run had started. Master against `claude/hold_limit_25` (`c2518ba`), ten pairs at each cap. The criteria in that commit's message were set before the [same-build floor](#same-build-floor) was known. This is what still holds of them:

- **Mean hold length decides, at both caps.** Every same-build side has a pooled mean of 14.3 to 15.3 s, and two sides of one build differ by 0.1 to 0.8 s a mission (SE up to 1.5). The threshold of 11 s or less for "confirmed" and over 13 s for "not the cause" still tells the two apart. The drop must also be 3 SE or more with at least nine pairs lower.
- **Held seconds without fire, lower in 8 of 10 pairs, no longer counts at 60 fps.** One same-build run there gave a rise in 6 of 6 pairs at nearly 4 SE. At either cap it now needs 3 SE and nine pairs, and it only supports the verdict. Failing it refutes nothing.
- **Did the change act?** "Anchor too far" must end holds on the changed side. v1.25 had 3.5 to 4.5 a mission, master almost none.
- **Sustained stops** are read from 20 to 90 s, where the holds are. A change under 0.05 is no evidence either way.
- **Costs.** With ten pairs one SE is 5 to 8 points of attackers alive and about 8 to 11 m of ground. Only a large cost can show. "None seen" will not mean there is none.

### The 25 m limit put back: what it showed

`ab1-ae013d18e4f8` (30 fps, seed 20270511) and `ab1-161b3ff97716` (60 fps, seed 20270512), 20:02 on 23 December. Healthy: 30.1 and 61.9 fps on average, no script error. Attacking followers. Figures are means per mission unless marked pooled. The number in brackets is the change divided by its standard error (SE).

| Master → master with the limit at 25 m | 30 fps | 60 fps |
| --- | ---: | ---: |
| Mean hold, all holds pooled, s | 15.1 → 10.7 | 17.3 → 10.8 |
| Mean hold per mission, s | −4.2 (−4.1), lower in 8 of 10 | **−6.4 (−4.6)**, lower in 9 of 10 |
| Holds ended as "anchor too far" | 0 of 268 → 132 of 285 | 1 of 261 → 149 of 313 |
| Holds over within 1 s | 0% → 30% | 2% → 30% |
| Mean of the holds not ended that way, pooled, s | 15.1 → 16.7 | 17.3 → 16.6 |
| Back to cover within 10 s of a hold | 0.21 → 0.46 (+4.6) | 0.26 → 0.49 (+3.0) |
| Held seconds without fire, per mission | −53 (−2.1), lower in 9 of 10 | −32 (−1.3), lower in 8 of 10 |
| Sustained stops, 20 to 90 s | −0.017 (−1.1) | −0.026 (−2.0) |
| Sustained stops, after 90 s | −0.034 (−1.6) | +0.001 (0.0) |
| Ground gained, m | +2.9 (+0.6) | −3.6 (−0.5) |
| Attackers alive at the end | +0.055 (+1.2) | +0.032 (+0.4) |

- **By the criteria fixed before the run:** the average falls below 11 s at both caps. The sign rule is met at 60 fps (9 of 10) and missed by one pair at 30 (8 of 10). Held seconds without fire fall, short of 3 SE.
- **But the average misleads.** The limit does not make a hold shorter. It ends almost half of them, most of those on arrival, and leaves the rest as long as master's. On v1.25, with the same 25 m limit, the holds not ended that way average 9.7 to 12.2 s on the four panels, against 14.9 to 16.3 on master. That difference is two thirds to four fifths of the gap in hold length, and the limit does not touch it.
- **It does not behave like v1.25 either.** There the limit ended 16 to 20% of holds, here 46 and 48%. I did not look into why.
- **It does not cure the standing.** The 95% intervals for 20 to 90 s run from −0.052 to +0.018 and from −0.055 to +0.003. The gap to v1.25 there is 0.095 to 0.133. So a shorter average hold does not by itself mean less standing.
- **It brings back what the limit was raised to stop.** Nearly a third of holds are over within a second, and about twice as many men are back in a cover move within ten seconds.
- **Cost in losses or ground:** none seen, and ten pairs could not have shown a moderate one.

**Recommendation: keep 80 m.** `claude/hold_limit_25` has done its work and should not be merged.

### The recovery routine, put back on master

The late-stall study (`git show claude/late_stall_origin:docs/research/late_stall_origin.md`) built this arm (`claude/late_stall_legacy_recovery`, run as the local commit `343083a`) and ran it against master `c95a855`, ten pairs at each cap. The runs are theirs. The counts below are mine, with this kit's readers, because their written report predates the runs. These runs used observer 1: the leader is rebuilt from pause events, and the kind of plan is not logged.

| Master → master with v1.25's recovery | 30 fps, `ab1-e1f3d1e1a562` | 60 fps, `ab1-b8560240b10e` |
| --- | ---: | ---: |
| Sustained stops, after 20 s | 0.473 → 0.399 (10/0/0) | 0.463 → 0.420 (6/0/4) |
| Sustained stops, after 90 s | 0.438 → 0.308 (10/0/0) | 0.411 → 0.331 (7/0/3) |
| A follower's own rate, after 90 s | 0.425 → 0.309 (10/0/0) | 0.405 → 0.337 (6/0/4) |
| A leader's own rate, after 90 s | 0.510 → 0.302 (9/0/1) | 0.444 → 0.303 (8/0/2) |
| Leader stalls of 10 s or more, after 20 s | 42 (768 s) → 20 (252 s), 9/0/1 | 32 (460 s) → 19 (249 s), 5/1/4 |
| Followers free on MOVE with a destination over 25 m away, after 90 s | 0.18 → 0.37 | 0.19 → 0.39 |
| Mean length of a follower's hold, s | 14.8 → 12.0 | 14.9 → 14.5 |

- At 30 fps the change after 90 s (−0.130) is about the size of the gap to v1.25 (0.124 and 0.172 on the two panels). That compares changes across separate panels, so read it as a rough size. At 60 fps the drop (−0.079 pooled) is within the [same-build floor](#same-build-floor) and shows nothing by itself.
- It moves followers' destinations most of the way back to v1.25's 0.42 to 0.48. The experiment ties the destinations to the routine at both caps, and the late standing at 30 fps. It does not show that the destinations are what makes the men walk.
- The holds do not change beyond the floor at either cap, and they stay longer than v1.25's. They need another cause, and it is [not the distance limit](#the-25-m-limit-put-back-what-it-showed).
- The arm restores the routine as a whole. Which part does it, and whether it works through the leaders or directly on the followers, is that study's next question. An arm for followers alone is queued there.
- This is an instrument, not a proposal. v1.26 stopped the routine for soldiers with an order (`b947d0e`, "Keep legacy recovery off active orders and residual destinations").

### What goes with it: ground and losses

Means over missions from `teamfight_analysis.py`, v1.25 → master, pairs lower/equal/higher on master. The first study's panel is `ab1-f6a503c2a9af`. These differences come with the extra stillness. Nothing here shows that they follow from it.

| | First study, 30 | Reference, 30 | Rerun, 30 | Reference, 60 | Rerun, 60 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ground gained toward the objective, m (`aFwdM`) | 81 → 67 (7/0/3) | 76 → 65 (6/0/4) | 85 → 53 (8/0/2) | 89 → 72 (7/0/3) | 99 → 56 (10/0/0) |
| Defenders alive at the end (`dAlive`) | 0.09 → 0.18 (1/1/8) | 0.17 → 0.16 (4/1/5) | 0.15 → 0.20 (2/0/8) | 0.09 → 0.16 (2/0/8) | 0.07 → 0.20 (0/0/10) |
| Attackers alive at the end (`aAlive`) | 0.86 → 0.85 (4/0/6) | 0.79 → 0.82 (3/1/6) | 0.78 → 0.80 (6/0/4) | 0.83 → 0.82 (5/2/3) | 0.91 → 0.79 (6/3/1) |

- **Ground.** Master gains less on every panel, 11 to 42 m less, in 38 of 50 pairs. Four of the five do not show it alone: two sides of one build differed by 3 m at 30 fps and by 19 m at 60. Likely real, size unknown.
- **Defenders.** More of them survive on master in four of the five panels. On this host only the 60 fps rerun clears the floor.
- **Attackers.** No consistent difference. Master's lost more in the 60 fps rerun and about the same elsewhere.
- **With v1.25's recovery put back on master** the ground gained is 64 → 81 m at 30 fps (higher in 7 of 10 pairs, interval +2 to +35) and 65 → 70 m at 60 (6 of 10, −17 to +27). Neither clears the floor.

### Plain Arma against master

Base is `2e7063c`, a local commit on `39c1998` with bCombat off by default and its danger FSM override removed. Head is master. Ten pairs at each cap, observer 2, healthy (30.1 and 61.8 to 62.2 fps, no script error). In the smoke run the plain side had no bCombat task, owner event or STOP command. **Both sides change**: plain attackers fight plain defenders.

| Plain Arma → master | 30 fps, `ab1-1124d144f0c0` | 60 fps, `ab1-e10d20edb2b3` |
| --- | ---: | ---: |
| Attackers alive at the end | 0.37 → 0.78 (1/1/8) | 0.52 → 0.86 (1/0/9) |
| Defenders alive at the end | 0.26 → 0.18 (4/0/6) | 0.07 → 0.12 (2/1/7) |
| Attackers who came within 35 m of the objective (`aObjArr`) | 0.33 → 0.03 (8/1/1) | 0.40 → 0.05 (9/0/1) |
| Fights without a living defender before the end | 4 → 1 of 10 | 8 → 1 of 10 |
| Ground gained, m (`aFwdM`) | 78 → 60 (6/0/4) | 90 → 73 (6/0/4) |
| Still, unscreened, with no fire or cover move (`expIdle`) | 0.26 → 0.13 (10/0/0) | 0.26 → 0.12 (10/0/0) |

**The late phase cannot be compared.** After 90 s, 73 and 78% of the plain side's attacker time comes after the last defender died, and in four of the twenty plain missions two or fewer attackers were alive at 90 s. Rows after 90 s from `who_stands.py` or `followers_by_leader.py` describe winners and survivors. The table below therefore counts only while a defender lives ([while_fighting.py](probes/larger_fights_baseline/while_fighting.py)). The v1.25 rows come from the rerun panels. They were not run against plain Arma, so compare each build with the master beside it.

| Sustained stops while the fight lasts | 30 fps | 60 fps |
| --- | ---: | ---: |
| 20 to 45 s, plain Arma → master | 0.507 → 0.546 (4/0/6) | 0.512 → 0.524 (5/0/5) |
| 20 to 45 s, v1.25 → master | 0.499 → 0.576 (1/0/9) | 0.518 → 0.592 (3/0/7) |
| 45 to 60 s, plain Arma → master | 0.546 → 0.523 (6/0/4) | 0.550 → 0.473 (9/0/1) |
| 45 to 60 s, v1.25 → master | 0.448 → 0.510 (4/0/6) | 0.398 → 0.518 (1/0/9) |
| After 90 s, v1.25 → master | 0.287 → 0.449 (0/0/10) | 0.250 → 0.454 (0/0/10) |

| 20 to 60 s | Plain Arma, 30 / 60 | Master beside it | v1.25, 30 / 60 | Master beside it |
| --- | ---: | ---: | ---: | ---: |
| Sustained stops | 0.52 / 0.52 | 0.54 / 0.51 | 0.48 / 0.47 | 0.55 / 0.57 |
| … free on MOVE | 0.43 / 0.47 | 0.16 / 0.18 | 0.26 / 0.26 | 0.20 / 0.20 |
| … in a hold or fire pause | 0 / 0 | 0.32 / 0.28 | 0.19 / 0.16 | 0.30 / 0.32 |
| A follower's plan: formation | 0.86 / 0.89 | 0.47 / 0.52 | 0.38 / 0.39 | 0.52 / 0.54 |
| A follower's plan: his own | 0.14 / 0.11 | 0.27 / 0.21 | 0.47 / 0.48 | 0.25 / 0.23 |
| Leader stalls of 10 s or more, share of leader time from 20 s while the fight lasts | 0.37 / 0.31 | 0.11 / 0.19 | 0.08 / 0.08 | 0.17 / 0.10 |

- **Amount.** Master stands about as much as plain Arma. v1.25 is the build that differs, and the gap opens after 45 s.
- **Kind.** Plain soldiers stand free on their move order. Master's stand in cover or in a fire pause.
- **Leaders.** Plain leaders stall more than master's, 3.2 times as much at 30 fps and 1.6 times at 60, where it does not clear the floor. The stalling leader is there without bCombat.
- **Formation.** Plain Arma's followers are in formation. v1.25's mostly were not, and the [restored routine](#the-recovery-routine-put-back-on-master) points to its recovery as the reason. Master's are again in formation more than in a plan of their own.
- **What it means for a player.** Next to v1.25, master is more static. Next to Arma without the mod it is not, and 1.7 to 2.1 times as many of its attackers survive. But 3 to 5% of them come within 35 m of the objective in 150 s, against 33 to 40%.

### Who is shooting while he stands

| Share of master's extra standing after 90 s that is soldiers who fired in the last 3 s | 30 fps | 60 fps |
| --- | ---: | ---: |
| Standing 4 s or more, count of `claude/alarm_strides` | 53% (0.066 of 0.124) | 28% (0.035 of 0.125) |
| All standing, the coordinator's recount | 67% (0.060 of 0.090) | 18% (0.018 of 0.101) |

Both use the reference panel. The first is under "What a leader stall is made of" in `git show claude/alarm_strides:docs/plans/alarm_strides.md`. I reran the second and got the same numbers.

**Neither share is evidence.** With the second method, two sides of one build differed after 90 s by +0.046 at 30 fps and +0.130 at 60 in soldiers who had just fired. The first is close to the +0.060 in the table, the second far above the +0.018. The first method, which also finds the idle part higher on master in 10 of 10 and 9 of 10 pairs, has not been run on the control. So how much of the extra standing is soldiers who are fighting stays open. Having fired says what a man was doing, not why he stood.

### `fpsmin`

A value near 4 is not a slow fight. `diag_fpsMin` is one thousand over the longest of the engine's last 16 frames, and the harness first reads it 0.5 s after the test starts. In a probe that logged every early frame, the frame that loads the mission took about 230 ms and left that window at the sixteenth frame. At 30 fps the first reading falls on the fifteenth to seventeenth frame, so it either just includes that frame (about 4) or just misses it (about 17). At 60 fps the window has moved on. Judge starvation by `fps` and `ratiomin`. `claude/harness_speed` now skips the first second and reports the longest frame in milliseconds with the time it happened (`07f2021`, not on this branch). `--step-trace` already gives the distribution.

### Whose statement is which

- **Mine, counted from the raw logs with the readers in this kit:** every table and count in this section unless marked below.
- **The coordinator's:** the reference panel, and the recount of who fired. Their own split by role on the reference panel agrees with mine.
- **`claude/late_stall_origin` and `claude/late_stall_legacy_recovery`:** the account of the recovery routine, and the arm that restores it. The counts from its runs are mine.
- **`claude/alarm_strides`:** the split of sustained standing into fired and idle.
- **Read in code at `c95a855` and `527e4d9`:** the hold rule and the return after cover.
- **Mine, by experiment:** what the 25 m limit does on master. It is not the cause of the longer holds that run their course.
- **The coordinator's:** the same-build control and the working rule for reading a panel. The counts from it are mine.

### Reproduction of this part

```sh
# tmp/runner_new: a detached scratch merge of claude/teamfight_harness 169a385 and claude/harness_speed d69ec48, no conflicts
python3 tools/run_tests.py ab --base 527e4d9 --head c95a855 -k bench_teamfight --scenario $SC --repeat 5 -j 4 \
  --fresh-missions --randomize-order --order-seed 20270311 --idle-fps 30     # and 20270312 with --idle-fps 60
python3 -I docs/research/probes/larger_fights_baseline/who_stands.py RUN_DIR
python3 -I docs/research/probes/larger_fights_baseline/followers_by_leader.py RUN_DIR
python3 -I docs/research/probes/larger_fights_baseline/holds.py RUN_DIR
```

Raw runs, ignored by Git, relative to the main checkout. Leave them in place: other studies read them.

| Runs | Directory |
| --- | --- |
| Reference panel, same-build control | `tmp/ov/runner_hs/.hemttout/test/ab/` |
| Rerun, 25 m limit | `.claude/worktrees/agent-a5948a8db8696755f/tmp/runner_new/.hemttout/test/ab/` |
| Restored recovery | `.claude/worktrees/agent-ad80ebe8889e63311/tmp/runner/.hemttout/test/ab/` |
| Plain Arma | `.claude/worktrees/agent-a5948a8db8696755f/tmp/runner_off/.hemttout/test/ab/` |
| First study | see [Reproduction](#reproduction) |

## Question and scope

The first item of the roadmap's "What to do next" is the advance that stalls during contact. On 22 December, ten mirrored assaults showed the playtest build standing still more than v1.25 in all ten pairs, mostly soldiers on their route with a MOVE command and no task, leaders above all ([workpad note](../workpad/positioning_playtest.md#the-direct-comparison-with-v125)). Since then master gained voluntary positioning and long strides (`8b239cc`) and Keep Moving Under Fire (`9dedbdf`). Long strides cannot act while Arma's alarm is up. Keep Moving Under Fire acts only on a soldier with a cover task. The expectation was that the stall remains.

Questions: does current master still stand still more than v1.25 during contact, in which phase, and who carries it? Has anything else moved? Does the control build without the week's movement changes (`5f6d839`) differ from master? How often does the hand-back of `claude/combat_handback` act during a continuous assault?

Out of scope: any change under `addons/`, other scenes of the panel, Altis, human play.

## Prior evidence

- The direct comparison and the coordinator's recount: [workpad](../workpad/positioning_playtest.md#recount-by-how-far-the-fight-had-got), frozen logs of `ab1-e1a6bc5cdf23` under the main checkout's `tmp/field_handoff_9c64f6f/`. The [baseline recount](probes/larger_fights_baseline/recount.py) reproduces that recount exactly on those logs.
- [Long strides](../plans/long_strides.md): cannot act while Arma's alarm is up. [Keep Moving Under Fire](../plans/steady_travel.md): acts on a soldier with a cover task.
- How long Arma's alarm lasts, `git show claude/combat_handback:docs/research/combat_alarm.md`: `combatBehaviour group` reads the alarm, `combatBehaviour unit` the order.

## Reproduction

Host dev2 (32 logical CPUs, 31 GB), Arma 3 server 2.22.154089, CBA 3.20.0.261124, HEMTT 1.22.0. Docker dedicated servers, no Headless Client, every soldier local to the server. Each run went through the shared queue (`tmp/overnight/arma_run.sh big`) with the machine to itself. `-j 4`: two mission pairs, four servers, at a time. Every mission is a fresh server (`--fresh-missions`). The order of pairs and of the two builds within a pair is shuffled from the recorded seed.

The scene is `bench_teamfight` `broken_ground_24v24_w` and `_e`: three eight-man squads attack north across 166 m of VR ground with low barriers, tall blind fences and sheds against three defending squads, damage on, fleeing off, normal perception, every tactical setting at its default, distance degradation off. The observer samples every soldier every 0.5 s and writes a one-second replay frame. Its definitions are in the [harness record](../plans/teamfight_benchmarks.md#observables-proxies-and-separation-of-truth).

```sh
# From a checkout of claude/teamfight_harness (944039d for the first two runs, 6f3fa60 for the rest)
SC=broken_ground_24v24_w,broken_ground_24v24_e
python3 tools/run_tests.py ab --base 527e4d9 --head c95a855 -k bench_teamfight --scenario $SC \
  --repeat 5 -j 4 --fresh-missions --randomize-order --order-seed 20261223     # ab1-f6a503c2a9af
python3 tools/run_tests.py ab --base c95a855 --head c95a855 -k bench_teamfight --scenario $SC \
  --repeat 5 -j 4 --fresh-missions --randomize-order --order-seed 20261224     # ab1-56e41edb9bf2
python3 tools/run_tests.py ab --base c95a855 --head 28bd50b -k bench_teamfight --scenario $SC \
  --repeat 3 -j 4 --fresh-missions --randomize-order --order-seed 20261225     # ab1-cde2b6ef98fa
python3 tools/run_tests.py ab --base 5f6d839 --head c95a855 -k bench_teamfight --scenario $SC \
  --repeat 5 -j 4 --fresh-missions --randomize-order --order-seed 20261226     # ab1-c5369f37c142
python3 tools/run_tests.py ab --base c95a855 --head 707a734 -k bench_teamfight --scenario $SC \
  --repeat 5 -j 4 --fresh-missions --randomize-order --order-seed 20261227     # ab1-cfaf130d8e2b, follow-up
python3 tools/run_tests.py ab --base c95a855 --head 5e0656f -k bench_teamfight --scenario $SC \
  --repeat 3 -j 4 --fresh-missions --randomize-order --order-seed 20261228     # ab1-6011643155d6, follow-up

# Readers, for each run directory
python3 tools/analyze_benchmarks.py .hemttout/test/ab/<run_id>
python3 tools/teamfight_analysis.py .hemttout/test/ab/<run_id> --report <paired>.md --json <paired>.json
python3 -I docs/research/probes/larger_fights_baseline/recount.py .hemttout/test/ab/<run_id> --json <recount>.json
python3 -I docs/research/probes/larger_fights_baseline/bounds.py .hemttout/test/ab/<run_id> --list late   # follow-up runs
```

Raw run directories, kept in the study's worktree `.claude/worktrees/agent-a35d4d84388214fc2` of the main checkout and ignored by Git:

- `.hemttout/test/ab/ab1-f6a503c2a9af` (v1.25 against master) and `.hemttout/test/ab/ab1-56e41edb9bf2` (same-build control), run from the worktree at `944039d`.
- `tmp/runner/.hemttout/test/ab/ab1-cde2b6ef98fa` (hand-back) and `tmp/runner/.hemttout/test/ab/ab1-c5369f37c142` (`5f6d839`), run from a detached checkout of `6f3fa60` at `tmp/runner`, so that commits in the worktree could not touch a run in progress. The follow-up runs `tmp/runner/.hemttout/test/ab/ab1-cfaf130d8e2b` (advance under contact) and `tmp/runner/.hemttout/test/ab/ab1-6011643155d6` (formation-refresh control) came from the same checkout, as `heavy` runs that shared the machine.

The second pair of runs used `6f3fa60`, whose observer also writes the squad line `BTF_SQBEH` (Arma's alarm, the leader's order, members ordered COMBAT, the hand-back record). Its other outputs are unchanged, but the mission digest differs, so the first two runs and the last two are separate fixtures for `analyze_benchmarks.py`.

All 72 missions (36 pairs) finished: no timeout, no fixture failure, no script error, simulation at real time (`simWall` 1.00), mean server frame rate 30.1, frame time 42 ms at the 95th percentile (50 ms in one master mission of the control run), every soldier local to the server. The observer writes a frame every eight of its 0.125 s steps, which on this host is about every 1.25 s of mission time: 113 to 127 frames per 150 s fight on every build alike.

## Results

### v1.25 against master, with a same-build control

Ten mission pairs each, five per orientation. "Pairs" counts head lower / equal / higher than base. The interval is the paired bootstrap 95% interval over mission pairs from `tools/teamfight_analysis.py`.

| Measure | v1.25 | Master | Δ | 95% interval | Pairs | Control Δ | Control pairs |
| --- | ---: | ---: | ---: | ---: | :---: | ---: | :---: |
| Sustained stops, share of living attacker samples | 0.29 | 0.39 | +0.10 | +0.08 to +0.12 | 0/0/10 | +0.00 | 6/1/3 |
| Attacker gain along the axis, m | 81.1 | 66.8 | −14.3 | −31.7 to +0.9 | 7/0/3 | −3.3 | 4/0/6 |
| Slowest surviving member's gain, m | 58.5 | 54.9 | −3.6 | −18.0 to +9.3 | 6/0/4 | −6.9 | 6/0/4 |
| Four or more of a squad advancing at once | 0.14 | 0.09 | −0.05 | −0.08 to −0.02 | 8/0/2 | −0.01 | 5/1/4 |
| Stragglers, share of living attacker samples | 0.13 | 0.07 | −0.06 | −0.11 to −0.01 | 6/1/3 | −0.02 | 3/2/5 |
| Attackers within 35 m of their objective | 0.15 | 0.06 | −0.09 | −0.22 to +0.01 | 5/2/3 | −0.03 | 6/3/1 |
| Attackers alive at 150 s | 0.86 | 0.85 | −0.01 | −0.13 to +0.09 | 4/0/6 | −0.05 | 5/0/5 |
| Defenders alive at 150 s | 0.09 | 0.18 | +0.09 | +0.03 to +0.15 | 1/1/8 | +0.06 | 3/2/5 |
| Exposed idle, all soldiers | 0.13 | 0.11 | −0.02 | −0.04 to −0.00 | 7/1/2 | −0.01 | 5/3/2 |
| Protected with a confirmed sighting | 0.02 | 0.04 | +0.02 | +0.01 to +0.03 | 1/1/8 | −0.00 | 5/1/4 |
| Rounds from protected positions with a confirmed sighting, per soldier | 9.9 | 12.1 | +2.2 | +0.9 to +3.7 | 1/1/8 | −0.3 | 5/0/5 |
| Hits from those positions, per soldier | 0.76 | 0.91 | +0.15 | +0.04 to +0.26 | 1/1/8 | −0.00 | 6/0/4 |
| Blind stationary behind cover | 0.10 | 0.17 | +0.08 | +0.02 to +0.13 | 2/0/8 | −0.01 | 5/0/5 |
| Soldiers with a blind stretch of 12 s or more | 0.04 | 0.14 | +0.10 | +0.04 to +0.17 | 1/0/9 | −0.03 | 5/1/4 |
| Cover moves with 2 m of progress in 4 s | 0.68 | 0.82 | +0.14 | +0.11 to +0.16 | 0/0/10 | −0.02 | 6/1/3 |
| Cover landings screened from the threat | 0.79 | 0.87 | +0.08 | +0.04 to +0.12 | 1/0/9 | +0.01 | 4/2/4 |
| Cover moves abandoned, per mission | 33.8 | 11.4 | −22.4 | −27.9 to −17.4 | 10/0/0 | −2.4 | 6/2/2 |

Per pair, v1.25 / master. "Still, late" is the share of living attacker samples below 0.3 m/s with six or fewer defenders alive, `na` where the mission never got there. "Leader stall" is the seconds leaders spent free, still for 10 s or more, with their planned destination over 25 m away.

| Pair | Attacking | Sustained stops | Gain, m | Defenders alive | Still, late | Leader stall, s |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| s1 | West | 0.26 / 0.38 | 107.1 / 80.5 | 0.00 / 0.04 | 0.55 / 0.68 | 32 / 94 |
| s2 | East | 0.31 / 0.44 | 48.7 / 63.5 | 0.17 / 0.21 | 0.53 / 0.73 | 20 / 67 |
| s3 | West | 0.31 / 0.41 | 62.0 / 50.2 | 0.17 / 0.38 | 0.56 / na | 24 / 57 |
| s4 | East | 0.28 / 0.43 | 92.2 / 38.0 | 0.08 / 0.33 | 0.56 / na | 12 / 33 |
| s5 | West | 0.27 / 0.36 | 84.1 / 80.0 | 0.04 / 0.08 | 0.57 / 0.71 | 27 / 125 |
| s6 | East | 0.31 / 0.39 | 66.2 / 65.0 | 0.08 / 0.17 | 0.59 / 0.70 | 0 / 42 |
| s7 | West | 0.27 / 0.33 | 97.8 / 102.7 | 0.04 / 0.04 | 0.56 / 0.65 | 10 / 127 |
| s8 | East | 0.32 / 0.42 | 62.2 / 53.6 | 0.25 / 0.17 | 0.51 / 0.70 | 46 / 60 |
| s9 | West | 0.26 / 0.39 | 121.7 / 54.4 | 0.04 / 0.25 | 0.56 / 0.69 | 0 / 49 |
| s10 | East | 0.32 / 0.38 | 69.2 / 80.1 | 0.00 / 0.08 | 0.60 / 0.68 | 61 / 115 |

**Against the 22 December panel.** The same harness, scene and v1.25 build gave sustained stops 0.30 then and 0.29 now. The playtest build then and master now both read 0.39. v1.25 gained 63 m then and 81 m now, and the playtest build 62 m against master's 67 m: the gain is the noisiest measure, and its same-build spread here is ±15 m. The earlier panel ran ten servers at once (95th-percentile frame time 49 ms), this one four (42 ms).

### By how far the fight had got

Attackers only, after 20 s, pooled over the ten missions of each build, from the [recount](probes/larger_fights_baseline/recount.py). Shares of living attacker samples. The control column pools both sides of the same-build run (twenty master missions).

| Defenders alive | Forward m/s, v1.25 | Master | Control | Still, v1.25 | Master | Control | In a cover hold, v1.25 | Master | Control | Still on MOVE, no task, v1.25 | Master | Control |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 13 or more | 0.28 | 0.19 | 0.17 | 0.73 | 0.79 | 0.79 | 0.15 | 0.30 | 0.28 | 0.37 | 0.28 | 0.29 |
| 7 to 12 | 0.32 | 0.26 | 0.23 | 0.65 | 0.71 | 0.72 | 0.11 | 0.16 | 0.19 | 0.39 | 0.38 | 0.39 |
| 3 to 6 | 0.57 | 0.43 | 0.49 | 0.59 | 0.70 | 0.69 | 0.05 | 0.07 | 0.07 | 0.44 | 0.54 | 0.52 |
| 0 to 2 | 1.06 | 0.72 | 0.75 | 0.54 | 0.65 | 0.63 | 0.01 | 0.01 | 0.04 | 0.49 | 0.60 | 0.54 |

| By time | Moving ≥0.8 m/s, v1.25 | Master | Control | Still on MOVE, no task, v1.25 | Master | Control |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| First 30 s | 0.37 | 0.39 | 0.39 | 0.25 | 0.24 | 0.22 |
| 30 to 90 s | 0.28 | 0.23 | 0.22 | 0.40 | 0.35 | 0.35 |
| After 90 s | 0.40 | 0.30 | 0.31 | 0.43 | 0.52 | 0.50 |

- **Early contact is cover doing its job.** With 13 or more defenders alive the extra stillness on master is all in recorded holds (0.30 against 0.15 of samples). Standing on the route without a task is lower (0.28 against 0.37). This matches what the cover changes since v1.25 intend: more moves that arrive, fewer abandoned.
- **The late phase is the stall.** With six or fewer defenders, master stands on MOVE without a task in 0.57 of attacker samples against 0.46 (7 of 8 pairs higher) while holds stay near 0.04. After 90 s fewer attackers move in 10 of 10 pairs. The phase mix does not explain it. Both builds spent about the same attacker time with six or fewer defenders left (10,100 against 10,300 soldier-seconds), and master's rates at v1.25's mix of phases give master's own overall share of standing on MOVE without a task (0.43, against 0.41 on v1.25). On 22 December about two fifths of the rise in blind standing came from a longer late phase; here none does.
- **The same-build control repeats master's profile** in every row: master's numbers are not a fluke of one run.

### Who carries it

> Superseded by [Who stands, and why](#who-stands-and-why-both-frame-rates-real-leader): here the leader is the lowest living soldier of the squad, and the frame rate is 30.

| Attackers | v1.25 | Master | Pairs | Control, side 1 / side 2 |
| --- | ---: | ---: | :---: | ---: |
| Leader still on MOVE without a task, six or fewer defenders alive | 0.39 | 0.54 | 0/0/8 | 0.54 / 0.51 |
| Follower still on MOVE without a task, six or fewer defenders alive | 0.47 | 0.57 | 1/0/7 | 0.52 / 0.52 |
| Leader still on MOVE without a task, after 90 s | 0.39 | 0.51 | 1/0/9 | 0.52 / 0.49 |
| Leader stall episodes of 10 s or more, after 20 s, ten missions | 17 (232 s) | 40 (769 s) | 0/0/10 by seconds | 33 (574 s) / 34 (554 s) |
| Followers moving while their leader stands, after 90 s | 0.37 | 0.29 | | 0.31 / 0.30 |
| Followers moving while their leader moves, after 90 s | 0.42 | 0.31 | | 0.31 / 0.29 |

- In all 40 of master's stall episodes the leader's planned destination was one of the squad's own waypoints, 27 to 138 m away. At the start of 20 the leader was screened with no confirmed sighting (observer state 6) and in 7 exposed and idle. On v1.25 that was 3 and 4 of 17. Example: `ab1-f6a503c2a9af` `head-s10.log`, squad A1, leader uid 0, still from 115 to 143 s at 96 m along the axis with the waypoint 86 m ahead and two defenders alive. Inspect it in the replay next to a good restart.
- Followers move less late in the fight whether their leader stands or walks, so the leader is not the whole story. But the leader's share rises most, and the stall episodes are the leaders'.
- No squad carries it: standing on MOVE without a task over the whole fight is level for each of A1 (5/0/5), A2 (5/0/5) and A3 (4/0/6).

**What the still leader looks like.** Leader samples on MOVE without a task, six or fewer defenders alive, after 20 s, from [leader_profile.py](probes/larger_fights_baseline/leader_profile.py). Master pools all 46 master missions of the four runs (both sides of the same-build run).

| Leader on MOVE, no task | Master still | Master moving | v1.25 still | v1.25 moving |
| --- | ---: | ---: | ---: | ---: |
| Samples | 2,919 | 1,587 | 482 | 519 |
| Crouched / prone | 0.64 / 0.27 | 0.50 / 0.02 | 0.70 / 0.22 | 0.59 / 0.03 |
| Suppressed (above 0.1) | 0.10 | 0.12 | 0.14 | 0.12 |
| Knows an enemy position | 0.98 | 0.96 | 0.98 | 0.98 |
| Confirmed sighting | 0.17 | 0.11 | 0.23 | 0.09 |
| Screened, three or more torso points | 0.92 | 0.92 | 0.85 | 0.90 |
| Followers still | 0.67 | 0.68 | 0.60 | 0.56 |
| More than 5 m ahead / behind the followers | 0.83 / 0.02 | 0.77 / 0.07 | 0.64 / 0.21 | 0.68 / 0.16 |
| Planned destination, m | 74 | 82 | 66 | 69 |

The leader who stands is not pinned: suppression is no higher than when moving. It knows where an enemy is, mostly does not see one, is screened, crouched or prone, and is ahead of its squad, all but never behind it. That reads like a COMBAT leader waiting for the squad rather than reacting to fire, but moving leaders are as often ahead, so position alone does not show a wait. This is inference from the observer's fields. The replay of a few such episodes would show it directly.

### The control build without this week's movement changes

`ab1-c5369f37c142`: `5f6d839` against master, ten mission pairs, 800 s, all healthy. `5f6d839` is master on 22 December, 64 commits back: before voluntary positioning and long strides (`8b239cc`) and Keep Moving Under Fire (`9dedbdf`) were merged.

**The stillness was already there.** `5f6d839` stands still like master, not like v1.25. The control column is the same-build run of master above.

| Measure | `5f6d839` | Master | Δ | 95% interval | Pairs | Control Δ | Control pairs |
| --- | ---: | ---: | ---: | ---: | :---: | ---: | :---: |
| Sustained stops | 0.39 | 0.41 | +0.02 | −0.01 to +0.04 | 1/1/8 | +0.00 | 6/1/3 |
| Attacker gain along the axis, m | 68.5 | 60.1 | −8.4 | −20.8 to +5.4 | 7/0/3 | −3.3 | 4/0/6 |
| Four or more of a squad advancing at once | 0.09 | 0.07 | −0.02 | −0.05 to +0.01 | 6/2/2 | −0.01 | 5/1/4 |
| Attackers alive at 150 s | 0.86 | 0.80 | −0.06 | −0.17 to +0.03 | 6/0/4 | −0.05 | 5/0/5 |
| Defenders alive at 150 s | 0.10 | 0.18 | +0.08 | −0.00 to +0.15 | 3/0/7 | +0.06 | 3/2/5 |
| Hits from protected positions with a confirmed sighting, per soldier | 0.92 | 1.01 | +0.09 | +0.07 to +0.12 | 0/0/10 | −0.00 | 6/0/4 |
| Cover moves abandoned, per mission | 16.5 | 11.4 | −5.1 | −11.1 to −0.1 | 6/2/2 | −2.4 | 6/2/2 |
| Cover landings screened from the threat | 0.90 | 0.87 | −0.03 | −0.05 to −0.00 | 7/1/2 | +0.01 | 4/2/4 |
| Blind stationary behind cover | 0.14 | 0.14 | −0.00 | −0.04 to +0.04 | 5/0/5 | −0.01 | 5/0/5 |

From the recount, attackers after 20 s, pooled: standing still 0.71 against 0.74 (higher on master in 8 of 10 pairs), on MOVE without a task 0.41 against 0.39 (5/0/5). With six or fewer defenders left, leaders stand on MOVE without a task in 0.46 of their samples against 0.56 (higher on master in 7 of 8 pairs), followers 0.49 against 0.52 (6 of 8). After 90 s fewer attackers move on master in 9 of 10 pairs (0.32 against 0.29). Leader stall episodes after 20 s: 29 (493 s) against 47 (806 s), but 5/0/5 by seconds per mission.

- **The step from v1.25 was in place before this week.** Sustained stops on `5f6d839` read 0.39, master's level in the v1.25 panel.
- **The week's clearest change is in master's favour:** more hits from protected positions with a confirmed sighting, in 10 of 10 pairs, with the same-build control flat.
- **Master's leaders may stand a little more late in the fight.** The difference in late leader stillness averages +0.13 over the eight pairs, against −0.07 (six of seven pairs the other way) between the two sides of the same-build run, and fewer attackers move after 90 s in 9 of 10 pairs against 6 of 10 there. Suggestive, not settled by ten pairs.

### The COMBAT hand-back in a continuous assault

`ab1-cde2b6ef98fa`: master `c95a855` against `claude/combat_handback` `28bd50b`, six mission pairs (three per orientation), 481 s, all healthy. The hand-back gives bCombat's COMBAT order back to a squad on a MOVE waypoint once Arma's alarm has been down for 15 s and nothing has stirred the squad for 45 s. It is on by default on that branch.

**It never acted.** In none of the 36 squad-fights on the hand-back build (18 attacking, 18 defending) was an order given back or a record dropped. Arma's alarm came up for every attacking squad 6 to 8 s after the start and did not lapse once while the squad had a living member, on either build: 0 lapses in 72 squad-fights. It was up in 0.96 of living-squad seconds on both, the rest being the seconds before contact. The hand-back waits for the alarm to be down, so it never became eligible. Its record existed in 0.86 of the attacking squads' seconds on the hand-back build, created whenever bCombat's own escalation came before Arma's alarm.

**Nothing moved that it could have moved.**

| Measure | Master | Hand-back | Δ | Pairs |
| --- | ---: | ---: | ---: | :---: |
| Sustained stops | 0.38 | 0.39 | +0.01 | 2/0/4 |
| Attacker gain along the axis, m | 62.7 | 61.5 | −1.1 | 4/0/2 |
| Attackers alive at 150 s | 0.76 | 0.86 | +0.10 | 0/2/4 |
| Defenders alive at 150 s | 0.14 | 0.22 | +0.08 | 2/0/4 |
| Attackers within 35 m of their objective | 0.02 | 0.09 | +0.07 | 0/2/4 |
| Cover landings screened from the threat | 0.83 | 0.90 | +0.06 | 1/0/5 |
| Blind stationary behind cover | 0.14 | 0.14 | +0.00 | 3/0/3 |

With the alarm up throughout, the branch's code differs from master only in bookkeeping: it notes the squad's earlier orders when bCombat escalates, marks each close shot as a stir and checks the record once per maintenance pass. None of that issues an order. I read the differences in casualties and objective arrival as the spread between runs of the same behaviour, with six pairs and descriptive intervals. Whether the leader was ordered COMBAT at all is itself a race: bCombat's first escalation and Arma's alarm both arrive in the first 8 s, and A3 Support got bCombat's order in 2 of 6 missions on master and 3 of 6 on the branch.

**The stall happens under Arma's alarm.** In the six master missions of this run, Arma's alarm was up in every leader second after 20 s, early and late, still or moving, and in every second of all 20 leader stall episodes. The control run agrees on both builds: in its ten master and ten `5f6d839` missions the alarm was up in every leader second after 20 s and throughout all 47 and 29 stall episodes, and it never lapsed for any squad (0 lapses in 120 squad-fights). Long strides and the hand-back both wait for Arma's alarm to be down, so on this scene neither can reach the leader who stalls. v1.25's alarm was not logged: its two runs used the observer before the squad line.

## Follow-up: prototypes that aim at the late stall

Added 23 December, at the coordinator's request, after the baseline above. Same scene, invocation and readers, from the runner checkout at `6f3fa60`, whose mission is the one used for the hand-back and `5f6d839` runs.

**Answer: (a), the advance-under-contact prototype rarely acts here either.** It bounded 19 times in ten fights, nine of them by attacking leaders, and ended 6 of the 36 leader stalls of 10 s or more. The late-fight leader rows and sustained stops stay within the same-build spread. When it does act it does what it was written to do: the leader runs about 24 m forward to a screened slot, unhit, and ends about 20 m further ahead of the squad, then stands again. The formation-refresh control `5e0656f` acts, on six pairs. Sustained stops fell from 0.40 to 0.36 in 5 of 6 pairs, twice the same-build spread, because followers move more. Its leaders stood on MOVE more, not less, late in the fight (4 of 5 pairs), so it does not reach the stalled leader either.

### The advance-under-contact prototype

`ab1-cfaf130d8e2b`: master `c95a855` against `claude/advance_under_contact` `707a734`, ten mission pairs, seed 20261227, 834 s, all healthy. A soldier on the squad's live MOVE route who has stood without gaining 4 m toward the waypoint for 10 s (a leader) or 8 s (a follower), is not under fire and perceives an enemy is offered a screened cover slot farther along the route in the shared voluntary comparison. If chosen, it runs as a cover task with the trigger `advance`, on by default on that branch. [bounds.py](probes/larger_fights_baseline/bounds.py) counts these bounds from the owner-log entries the observer already logs, so both builds ran the same mission file and master simply logs none.

**How often.** Launched bounds, ten fights, by who and when:

| Who | Bounds | 13+ / 7–12 / 6 or fewer defenders alive | 0–30 / 30–90 / after 90 s |
| --- | ---: | :---: | :---: |
| Attacking leaders | 9 | 0 / 4 / 5 | 0 / 4 / 5 |
| Attacking followers | 7 | 1 / 3 / 3 | 0 / 3 / 4 |
| Defenders | 3 | 1 / 1 / 1 | 0 / 0 / 3 |

It reaches the soldier it was written for: each of the nine leaders had stood free for 6 to 18 s before bounding, and six of the bounds ended a stall episode of 10 s or more. But the prototype's leaders had 36 such episodes, so five in six ended without one. Why the others got no bound is not in these logs. The searches and offers are logged only at bCombat's debug level 30.

**Late-fight rows.** Master / prototype, ten pairs (seven reached six or fewer defenders on both sides). The control is the same-build run of master ([above](#v125-against-master-with-a-same-build-control)).

| Measure | Master | Prototype | Pairs | Control |
| --- | ---: | ---: | :---: | :---: |
| Leader stall episodes of 10 s or more after 20 s, ten missions | 37 (610 s) | 36 (533 s) | 5/0/5 by seconds | 33 (574 s) / 34 (554 s), 3/0/7 |
| Leader still on MOVE without a task, six or fewer defenders | 0.48 | 0.42 | 4/0/3 | 0.56 / 0.51, 6/0/1 |
| Follower still on MOVE without a task, six or fewer defenders | 0.53 | 0.49 | 4/0/3 | 0.52 / 0.52, 4/0/3 |
| Leader still on MOVE without a task, after 90 s | 0.44 | 0.39 | 6/0/4 | 0.52 / 0.49, 7/0/3 |
| Follower still on MOVE without a task, after 90 s | 0.45 | 0.44 | 5/0/5 | 0.50 / 0.47, 5/0/5 |
| Sustained stops | 0.39 | 0.38 | 7/1/2 | 0.38 / 0.39, 6/1/3 |
| Attackers moving after 90 s | 0.29 | 0.30 | 3/0/7 | 0.31 / 0.29, 6/0/4 |
| Four or more of a squad advancing at once | 0.07 | 0.09 | 3/2/5 | Δ −0.01, 5/1/4 |

Shares are means over missions, from the recount's pair table, so they differ a little from the pooled figures earlier in this report. Late leader stillness pooled fell from 0.50 to 0.43. But across the seven pairs that reached six or fewer defenders on both sides, the difference averages −0.00, and the two sides of the same-build run differed by 0.07. Nothing in this table separates from the control.

**Cost side.**

| Measure | Master | Prototype | Δ | 95% interval | Pairs | Control Δ (pairs) |
| --- | ---: | ---: | ---: | ---: | :---: | :---: |
| Attackers alive at 150 s | 0.77 | 0.77 | −0.00 | −0.14 to +0.14 | 4/0/6 | −0.05 (5/0/5) |
| Defenders alive at 150 s | 0.18 | 0.18 | +0.00 | −0.11 to +0.16 | 8/0/2 | +0.06 (3/2/5) |
| Attacker gain along the axis, m | 58.8 | 66.5 | +7.8 | −3.3 to +18.6 | 4/0/6 | −3.3 (4/0/6) |
| Exposed idle | 0.12 | 0.12 | −0.00 | −0.01 to +0.01 | 5/1/4 | −0.01 (5/3/2) |
| Blind stationary behind cover | 0.12 | 0.15 | +0.03 | +0.01 to +0.05 | 1/1/8 | −0.01 (5/0/5) |
| Rounds from protected positions with a confirmed sighting, per soldier | 13.8 | 11.9 | −1.9 | −3.4 to −0.3 | 8/0/2 | −0.3 (5/0/5) |
| Hits from those positions, per soldier | 0.95 | 0.89 | −0.07 | −0.19 to +0.07 | 6/1/3 | −0.00 (6/0/4) |
| Cover moves abandoned, per mission | 12.0 | 9.2 | −2.8 | −5.7 to +0.1 | 6/1/3 | −2.4 (6/2/2) |
| Leader's lead over the squad's mean position, m | 9.0 | 10.7 | +1.7 | | 3/0/7 | −1.3 (6/0/4) |
| Leader more than 5 m ahead | 0.61 | 0.63 | +0.02 | | 5/0/5 | −0.03 (6/0/4) |
| Leader's lead, six or fewer defenders, m | 13.7 | 13.7 | +0.8 | | 3/0/4 | +1.6 (3/0/4) |

Two measures moved against the prototype beyond the control: blind stationary time (8 of 10 pairs) and rounds from protected positions with a confirmed sighting (8 of 10). Nineteen bounds cannot carry them by their own time. Sixteen attacker bounds of about 10 s, with the holds after them, are about 1% of attacker time at most. Two readings remain, and this panel cannot separate them. One is chance across the forty-odd measures. The other is the offers: a soldier who gets one also has ordinary travel valued lower in the comparison, so an offer that loses can still change what wins. The lead over the squad did not change overall.

**What a bound looks like.**

| Bounds by attacking leaders | All (9) | Six or fewer defenders (5) |
| --- | ---: | ---: |
| Run, m | 24 | 18 |
| Gain toward the waypoint, m | 23 | 18 |
| Seconds to landing | 9.7 | 7.6 |
| Reached a hold (others abandoned on the way) | 6 of 9 | 2 of 5 |
| Lead over the squad at start and landing, m | 12 → 32 | 10 → 25 |
| Screened, two or more torso points, at landing | 9 of 9 | 5 of 5 |
| An enemy with a line of sight at landing | 2 of 9 | 2 of 5 |
| Hit or killed during the bound or the next 10 s | 0 | 0 |
| Further gain in the next 10 s, m | 3 | 5 |
| On MOVE without a task 10 s after landing | 7 of 9 | 3 of 5 |

The leader runs forward, lands screened and is not hit. Then it stands again, now far ahead of its squad, and the squad does not close the gap. Twenty seconds after landing the lead was still 12 to 48 m (median about 35) in the eight bounds whose squad was still fighting. Followers' bounds (7) ran 22 m but gained only 7 m toward their slots, and kept their place in the squad (lead −2 → +1 m). Example: `ab1-cfaf130d8e2b` `head-s10.log`, leader uid 0 bounding at 82 s with six defenders left. It covered 28 m in 17 s, from 18 m to 44 m ahead of its squad, screened, with no enemy in sight, then stayed there on MOVE, 45 m ahead 20 s later.

**Frame rate.** This panel shared the machine with other agents' runs; the earlier ones had it alone. Mean server frame rate 30.1 in every mission, `ratiomin` 0.90 to 0.93 (alone 0.91 to 0.92), `simWall` 1.00. Frame time at the 95th percentile averaged 45 to 46 ms (alone 42) and the observer's step 6.0 ms (alone 4.5 to 5.1). `fpsmin` fell to 3.7 to 4.5 in 10 of 20 missions, 6 master and 4 prototype, against 14.9 to 17.9 in all 72 missions run alone. The observer's own frame-time count in those fights has no frame over 85 ms. That does not fit a 16-frame average of 4 fps, so the dip is unexplained. The host had 3 to 16 of 32 logical CPUs busy and 8 to 14 GiB free (`hostcpu.csv`, 15:29 to 15:43). I judged no pair starved, because simulation kept real time and no observed frame was long. I counted every pair: the dipped missions fall on both builds and their measures do not sit apart from the others.

### The formation-refresh control

`ab1-6011643155d6`: master `c95a855` against `claude/advance_under_contact_control` `5e0656f`, six mission pairs (three per orientation), seed 20261228, 484 s, all healthy, on a shared machine. The only change is that bCombat's formation refresh also runs while the group reads COMBAT, with long strides on. On master the refresh is off whenever long strides are on. Six pairs give descriptive intervals only.

| Measure | Master | Control arm | Δ | Pairs | Same-build Δ (pairs, ten) |
| --- | ---: | ---: | ---: | :---: | :---: |
| Sustained stops | 0.40 | 0.36 | −0.04 (−0.07 to −0.01) | 5/0/1 | +0.00 (6/1/3) |
| Standing still, six or fewer defenders | 0.71 | 0.67 | −0.06 | 5/0/0 of 5 | −0.02 (5/0/2 of 7) |
| Attackers moving after 90 s | 0.28 | 0.32 | +0.04 | 1/0/5 | −0.02 (6/0/4) |
| Attacker gain along the axis, m | 57.6 | 74.9 | +17.2 (−4.1 to +40.4) | 2/0/4 | −3.3 (4/0/6) |
| Four or more of a squad advancing at once | 0.07 | 0.10 | +0.03 | 2/0/4 | −0.01 (5/1/4) |
| Leader still on MOVE without a task, six or fewer defenders | 0.48 | 0.51 | +0.07 | 1/0/4 of 5 | −0.07 (6/0/1 of 7) |
| Leader still on MOVE without a task, after 90 s | 0.43 | 0.52 | +0.09 | 1/0/5 | −0.03 (7/0/3) |
| Follower still on MOVE without a task, six or fewer defenders | 0.59 | 0.58 | −0.01 | 3/0/2 of 5 | −0.03 (4/0/3 of 7) |
| Leader stall episodes of 10 s or more after 20 s, six missions | 17 (326 s) | 23 (362 s) | | 3/0/3 by seconds | 3/0/7 |
| Attackers alive at 150 s | 0.84 | 0.81 | −0.03 | 3/1/2 | −0.05 (5/0/5) |
| Defenders alive at 150 s | 0.19 | 0.14 | −0.05 | 4/0/2 | +0.06 (3/2/5) |
| Blind stationary behind cover | 0.15 | 0.17 | +0.02 | 1/1/4 | −0.01 (5/0/5) |
| Rounds from protected positions with a confirmed sighting, per soldier | 12.5 | 11.2 | −1.4 | 4/0/2 | −0.3 (5/0/5) |
| Exposed idle | 0.12 | 0.11 | −0.00 | 4/0/2 | −0.01 (5/3/2) |

**It acts, but not on the leader who stalls.** Sustained stops fell in 5 of 6 pairs, by twice the same-build spread. The squad stood still less late in the fight (5 of 5) and moved more after 90 s (5 of 6). The gain rose by 17 m, inside a wide interval. The leaders went the other way: on MOVE without a task more often late in the fight (4 of 5) and after 90 s (5 of 6), and their stalls did not shorten. The refresh renews followers' formation moves. That would explain followers closing up on a leader who still stands, but it is inferred, not traced. The cost side shows no clear loss: casualties are level, defenders alive fell a little, and blind time and rounds from protected positions moved slightly against the arm, as for the prototype. Six pairs on a shared machine. This is worth a ten-pair panel on a machine with no other runs before anyone reads the sign of the leader rows.

**Frame rate.** Shared, as for the prototype: 30.1 fps in every mission, `ratiomin` 0.91 to 0.93, frame time at the 95th percentile 42 to 43 ms. `fpsmin` fell to 4.0 to 4.8 in 6 of 12 missions (4 master, 2 control arm). The same reading as above applies, and no pair was repeated.

## Implications

These were written with the first study. Where they put leaders first, read the correction at the top.

- **Finding.** The stall the roadmap names is still there on current master, and it has the same shape as on the playtest build: late, on a live MOVE route, without a bCombat task, under Arma's alarm. It was already there on `5f6d839`. Early in contact master's extra stillness is in cover holds, which is intended. *(23 December, evening: only in part. More than half of the held seconds have no fire near the man, see [Followers' cover holds](#followers-cover-holds).)*
- **Interpretation.** *(23 December, evening: this takes the leader as the one to act on. The later counts put most of the gap on followers.)* Nothing this week was meant to reach that soldier, and the measurements agree. A protected next position along the route, or letting the formation refresh run while Arma's alarm is up (the coordinator's cheap control), would have to act on a leader with a MOVE command and no task while defenders are known and few. Whatever acts there acts in COMBAT, so it has to hold up against the reasons COMBAT is cautious. This panel is the measure for either: ten pairs separate a change of the v1.25 gap's size (+0.10 in sustained stops) from the same-build spread (±0.02). Late leader stillness swings by up to 0.07 between two runs of one build, so a change smaller than about 0.1 there needs more pairs.
- **What the cost side shows.** Master's attackers survive as well as v1.25's, fight more from protected positions and abandon fewer cover moves, but leave more defenders alive at 150 s and spend more time blind. Any fix for the stall should keep the first three and be judged on the last two.
- **The hand-back** is for the lull after a fight. A continuous assault never gives it one, so this panel neither supports nor counts against it, beyond showing that it stays out of the way. Its own benchmark, `bench_combat_order` on its branch, is the one to judge it by.
- **What would change the conclusion.** A same-scene result where the extra late stillness is a formation wait or an engine plan the observer misses, an Altis or village panel with the opposite sign, or a playtest where the late pauses read as sensible caution.

## State and what is left

Complete for the question of who stands and in what state.

- **Next for the holds:** why a hold that runs its course lasts 15 to 16 s on master and 10 to 12 s on v1.25. The exit rule reads the same on both, so look at what feeds it: how often he sees or is endangered by an enemy, and extensions at the cap.
- **Next for the measure:** read the hold counts on the coordinator's second same-build control, still queued at 20:05. If they lean again, run one v1.25 panel with the sides swapped.
- **With the late-stall study:** which part of the recovery routine does the work, and a form that respects orders.
- **Not measured:** v1.25's alarm and orders, the return after cover on its own, the other scenes (village, waypointless shift, route edit, Altis), a headless client, and any playtest.
