# How long a maintenance sweep takes in a large fight

[Research queue](README.md) · Last updated 24 December 2026 · Tested ref `00bf89f` (`ab` runs) · [Probe](probes/sweep_and_routes/README.md)

## Answer

**The sweep's pace is a small part of why soldiers stand.** In a fight of 24 against 24 a sweep takes 0.3 to 0.5 s at 30 frames a second and 0.15 to 0.2 s at 50 to 60, on a server and on a Headless Client alike. A soldier whose cover hold should end waits 1.5 to 1.6 s for his next visit. Nearly all of that is the clock of three seconds, and the sweep's own length adds an eighth at 30 and a twentieth at 60. Over a fight it comes to **0.7 to 1.1 s a soldier minute**.

**Soldiers who have been visited and are not let go cost at least as much: 0.8 to 1.9 s a soldier minute.** They fall on few men, for a long time. Either the leader is dead and the engine has named no other, or the leader is in a hold himself.

**One direct fault of the length.** The second look at an expiring cover was refused to one soldier in thirteen because the sweep came late by its own length. [Fixed on the branch](../plans/cover_reassessment.md#the-sweeps-own-length).

Limits: one scene in VR, damage on, both sides bCombat. The counts per mission are small, and the split into causes varies between missions by a factor of two and more.

## Question and scope

`bcombat_fnc_maintenance_tick` visits every local soldier in one scheduled loop and then sleeps `bcombat_features_clock`, 3 s by default. So a visit comes every 3 + S seconds, where S is the length of the loop. S grows with soldiers, with other scripts and with a lower frame rate. The question was how large S gets in a fight, what the pace decides, and what a soldier loses by it. Changing the pace was out of scope.

## Reproduction

Commands and files are in the [probe's README](probes/sweep_and_routes/README.md). The probe wraps bCombat's functions, four times a second asks for each holding soldier whether his hold is due, and leaves no state behind. That shadow check costs about 11 ms a second.

- Scene `broken_ground_24v24_w`, 150 s, at caps of 30 and 60 frames a second at the same moment. Beside it the same fight with the lighter observer, because the benchmark's observer shares the scheduler with the sweep.
- Two launches, eight missions a scene and cap in all, every one at its full rate (`ratiomin` 0.92 to 0.95): `ab1-28aa76641781` and `ab1-88a09404d70e` at 30, `ab1-6d134dd2ee6c` and `ab1-7ad376745ae2` at 60. The first launch did not yet split the waiting into its two parts.
- The same fight with all 48 soldiers on a Headless Client at 50 frames a second, 16 missions, no script errors.
- Later, for the [check on the branch](../plans/cover_reassessment.md#the-sweeps-own-length), four missions a build and cap on master and the branch: `ab1-a543965e4701` at 30, `ab1-cee4532534f1` at 60.

## Results

**Length.** Median, 90th percentile and longest over the two launches.

| | 30, light observer | 30, full | 60, light observer | 60, full | Headless Client, 50 |
| --- | --- | --- | --- | --- | --- |
| Sweeps | 348 | 342 | 375 | 372 | 747 |
| S, median of each launch, s | 0.33, 0.40 | 0.40, 0.47 | 0.15, 0.18 | 0.18, 0.18 | 0.18 |
| S, 90%, s | 0.60, 0.63 | 0.64, 0.75 | 0.21, 0.33 | 0.28, 0.33 | 0.30 |
| S, longest, s | 1.43 | 1.49 | 0.53 | 1.11 | 0.47 |
| S with more than 40 soldiers, median | 0.43, 0.50 | 0.50, 0.63 | 0.18, 0.24 | 0.21, 0.24 | 0.26 |
| A follower's gap between two visits, median | 3.38, 3.46 | 3.44, 3.56 | 3.17, 3.20 | 3.20, 3.22 | 3.22 |

The benchmark's observer lengthens S by about 0.07 s at 30. Decisions take about 16 ms a sweep. The rest of S is the scheduler sharing its 3 ms a frame.

**What the pace decides.**

| | 30 | 60 | Headless Client |
| --- | --- | --- | --- |
| First looks at an expired hold, refused as late because of the pace | 6 of 59 | 4 of 77 | 1 of 77 |
| Refused because a task ran past the cap | 0 | 5 | 5 |
| Followers let go at "max hold reached", wait for the visit, median | 1.2 to 1.4 s | 1.3 to 1.8 s | 1.8 s |
| Voluntary looks at another position, spacing in one hold, median | 3.3 s | 3.1 s | 3.3 s |
| Of those, more than 5 s apart | 98 of 439 | 149 of 621 | 163 of 816 |
| Voluntary actions the sweep started, a soldier minute | 0.2 | 0.1 to 0.3 | 0.2 |

The first row is what arithmetic predicts. The rule allowed 3 s after the cap, visits are 3 + S apart, so S/(3 + S) of the first looks come too late: 12% at 30, 5% at 60 and on the client.

**What a soldier loses.** Seconds a soldier minute in a hold that was already due, second launch and Headless Client.

| | 30, light | 30, full | 60, light | 60, full | Headless Client |
| --- | --- | --- | --- | --- | --- |
| Not asked yet | 0.78 | 0.86 | 0.90 | 1.05 | 1.12 |
| Asked and kept, leader dead | 0.81 | 1.21 | 0.84 | 0.49 | 0.81 |
| Asked and kept, leader in a hold | 0.34 | 0.44 | 1.05 | 1.01 | 0.65 |
| Share of all hold time | 19% | 21% | 21% | 17% | 18% |

The eight later missions on master fit in: not asked yet 1.01 at 30 and 0.79 at 60, leader dead 0.41 and 0.32, leader in a hold 0.61 and 0.49.

Not asked yet, a soldier minute, among those who held at all (quartiles, 90%, most):

| | 25% | Median | 75% | 90% | Most | Soldiers |
| --- | --- | --- | --- | --- | --- | --- |
| Followers at 30 | 0.27, 0.37 | 0.94, 1.01 | 1.57, 1.84 | 2.50, 2.91 | 5.20, 4.88 | 96, 101 |
| Leaders at 30 | 0.19, 0.59 | 1.16, 1.20 | 2.13, 1.66 | 2.51, 1.97 | 2.78, 2.51 | 14, 13 |
| Followers at 60 | 0.43, 0.36 | 1.06, 0.91 | 1.84, 1.89 | 2.75, 2.95 | 4.10, 8.41 | 112, 111 |
| Leaders at 60 | 0.27, 0.51 | 0.88, 1.31 | 1.34, 1.96 | 2.17, 2.65 | 2.79, 3.16 | 15, 16 |
| Followers on the client | 0.54 | 1.20 | 2.04 | 3.21 | 8.47 | 440 |
| Leaders on the client | 0.44 | 1.14 | 2.02 | 3.29 | 4.94 | 58 |

**Kept behind a leader in his own hold.** 94 men in 16 missions, median 7 s, longest 83 s. The rule is `bcombat_fnc_cover_handback_target`. A follower leaves cover by following his anchor, or else his leader, and neither may be in a STOP or a hold, because following a stopped man leaves the follower stopped for good. So he stays until one of them goes, and is let go at the visit after that. The leader's hold was itself due in only 2% of that time. He was entitled to his cover. The followers wait for his decision, not for the sweep.

**Kept under a dead leader.** 44 men in 16 missions, median 31 s at 30 and 16 s at 60, longest 93 s. See [a squad whose leader has just died](leaderless_squad.md).

## Implications

- *Confirmed:* the sweep is short enough at the sizes measured. Shortening it would win about 0.05 to 0.1 s a soldier minute.
- *Rejected for now, with the figures, so that the question need not be asked again:*
  - **Waking a hold's end on mission time**, as the retry after a failed move does. It saves at most the "not asked yet" row, 0.7 to 1.1 s a soldier minute, spread thinly at 1.5 s a time. Releases would then happen between sweeps, each at its own moment and cost.
  - **A shorter clock.** Half the clock halves the same row, and doubles all other work of the sweep.
  - **A budget for each soldier.** Decisions take 16 ms a sweep. There is nothing to ration.
- *Would change this:* a larger battle on one machine. S grows with the soldiers and with the frame time, so 100 soldiers at 25 frames a second would reach about 1 to 1.5 s (extrapolated, not measured).
