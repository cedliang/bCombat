# When to refresh a follower

[Investigation index](../perceived_evidence.md#investigation-index) · [Follower comparisons](follow.md) · [Release controls](release.md) · [Implemented policy](../perceived_evidence.md#moving-leader-implementation-and-controls)

**Decision.** After these trials and further playtesting, the maintainer accepted Moving leader at the default interval for its predictability. The figures below predate the shared route fix. Its [verification](../perceived_evidence.md#verification-of-the-shared-route-fix) has a separate comparison against this build.

14 December 2026 · bCombat · Arma 3 dedicated server 2.22.154089 · Candidate [9ede222](https://github.com/cedliang/bCombat/commit/9ede2227c369b8fe9a840212113f328b47089903)

**Moving leader at three seconds** gave up some simultaneous travel on open ground to Any leader pace. It improved the slowest member's progress in town with fewer brief stops. The difference repeated on new groups. No rule fixed the worst long stalls. A separate cover-release problem could still take a leader or follower the wrong way after a route edit.

The addon used Moving leader. Alternative policies were temporary mission changes. The maintainer judged both trial variants better than the prior branch. All measurements below come from dedicated-server runs.

[Triggers](#what-else-could-trigger-a-refresh) · [Towns](#what-happened-in-town) · [Frequency](#is-three-seconds-the-right-interval) · [Stride interruption](#does-refreshing-actually-interrupt-the-stride) · [Native movement state](#checking-the-native-movement-state) · [Contact](#what-changed-under-pressure)

## What the field build does

The soldier can be moving already. At the usual maintenance opportunity a follower may renew the existing formation leader with one doFollow. Arma retains responsibility for the route. There is no leader command, waypoint construction, order replay or later recall in this mechanism. The prior recovery guard is intact.

The [admission check](https://github.com/cedliang/bCombat/blob/9ede2227c369b8fe9a840212113f328b47089903/addons/main/lib/predicates.sqf#L277-L304) requires compatible local AI on both sides, no competing movement owner or forced speed, COMBAT, MOVE and the appropriate AI features. The follower has no assigned or attack target and suppression at most 25. Both formation queries already identify the same group leader. Its planned formation point must be over 20 m from the follower. That is a destination distance. Squad spacing can be much smaller. The native leader plan must match the MOVE waypoint within 3 m and have over 40 m and over the completion radius left. The [command](https://github.com/cedliang/bCombat/blob/9ede2227c369b8fe9a840212113f328b47089903/addons/main/lib/maintenance.sqf#L143-L177) checks again without suspension and skips the recipient's cover hand-back pass.

The leader's speed magnitude has to exceed 1 m/s. A leader moving across the route or in a circle can qualify. A paused leader cannot. This is a useful proxy, with no claim to diagnose pathfinding. The policy doesn't attempt to hold back a group that is already moving.

## How close to master?

I ran the permanent formation benchmark first on master twice, then paired the previous guarded branch with the new addon. Each side had six fresh missions, four six-person groups per mission. After six seconds of settling the group travelled north for about one minute. I moved the active waypoint 190 m east of the current leader and observed another 44 seconds.

| Addon | Mean / least north | Four or more advancing | Mean / least east | Leader plan on new point | Final gap over 100 m |
| --- | ---: | ---: | ---: | ---: | ---: |
| Master, two independent batches | 129 / 104 and 125 / 97 m | 41 and 39% | about 0 / −6 and 1 / −3 m | 0/48 | 17/48 |
| Previous guarded build | 80 / 71 m | 8% | 36 / 8 m | 24/24 | 0/24 |
| Moving leader | 121 / 108 m | 39% | 57 / 26 m | 24/24 | 0/24 |

Compared with the guarded branch, mean north progress improved 33 to 48 m across the six paired missions. Even the least gain increased by 29 to 42 m. In master against itself mean north varied by −10 to +2 m across pairs. The mean of the largest final gaps increased from 43 to 47 m on the new branch. The change varied from −13 to +14 m. The largest final gap in those 24 Moving leader groups was 62 m. The smaller full benchmark sample gave 111 m north and 33% simultaneous travel on the candidate against 124 m and 38% on master. Expect variation.

## What else could trigger a refresh?

The open screen compares the same formation of six over 60 s, with 16 groups in each of 16 fresh missions. The main four rules each have 32 groups, the others 16. I randomized assignments within each mission. These are interventions on the pushed addon after identical ownership checks. Moving leader goes through the actual addon function. “Moving” always means faster than 1 m/s. “Least” takes the least gain of the six in each group and averages that across groups. “Four” counts the fraction of roughly one-second windows with at least four members gaining over 1 m/s north. Calls and brief stops are per follower during that minute. A brief stop is an interior spell below 0.3 m/s lasting under a second. At roughly four samples per second I can miss short dips.

| Condition | Mean / least | Four | Calls | Brief stops |
| --- | ---: | ---: | ---: | ---: |
| Refresh withheld | 79 / 67 m | 12% | 0 | 0.3 |
| Moving leader | 114 / 100 m | 37% | 5.5 | 2.4 |
| Any leader pace | 128 / 115 m | 50% | 9.5 | 4.2 |
| Either soldier moving | 126 / 113 m | 48% | 8.0 | 3.8 |
| Moving leader or aligned plan | 128 / 117 m | 51% | 9.5 | 4.3 |
| Moving leader or over 30 m behind along the route | 128 / 116 m | 52% | 8.8 | 3.8 |
| Moving leader or follower displaced 5 m | 128 / 114 m | 50% | 8.8 | 4.0 |
| Either displaced 5 m since last call | 125 / 112 m | 47% | 8.7 | 3.9 |
| Moving leader and follower displaced 5 m | 113 / 97 m | 34% | 4.6 | 2.0 |
| Moving leader or six seconds since last call | 119 / 104 m | 39% | 7.4 | 2.7 |
| Moving leader or aligned plan with follower displaced 5 m | 127 / 112 m | 49% | 9.0 | 3.8 |
| Moving leader or aligned plan with moving follower | 131 / 118 m | 53% | 8.6 | 4.0 |

Any leader pace gained 13.6 m over Moving leader (mission resampling interval +8.5 to +18.9) and added 1.8 brief stops per follower (+1.5 to +2.1). All 256 leaders ended with the new point. An aligned plan means following the existing formation leg cuts distance to the waypoint by at least 95% of the length of that leg. The distance-since-call rules allow a first issue and reset on a changed route or leader. Tiny differences among the faster rules do not justify extra stored state.

## What happened in town?

Thirty groups per rule. Each of three Neochori and two Lakka sites had six starts per rule, split between the two mirrored layouts. The trial used clear street placements, no enemies and a live edit after 152 s. Gain is the reduction in distance to the current waypoint. The pause count requires the same five or six members to remain within 5 m of their own starting positions for the interval, with the leader still over 40 m from an active route point. The two-minute count is a subset of the one-minute count. Calls here are for the whole group in 152 s.

| Condition | Mean / least | At least 60 / 120 s paused | Calls | Calls after under 3 m net movement | Final gap after edit |
| --- | ---: | ---: | ---: | ---: | ---: |
| Moving leader | 61 / 51 m | 8 / 3 | 20 | 5 | 32 m |
| Any leader pace | 53 / 34 m | 10 / 3 | 62 | 32 | 47 m |
| Either soldier moving | 57 / 42 m | 12 / 2 | 38 | 12 | 42 m |
| Moving leader or aligned plan | 55 / 44 m | 9 / 2 | 26 | 9 | 39 m |

Moving leader gained 17.5 m for the slowest soldier over Any leader pace (+4 to +29 m), winning five of six matched blocks and averaging more at all five sites. The mean group difference of 8.2 m was much less certain (−3 to +19 m). The difference in the incidence of long stalls is inconclusive. Any leader pace yielded slightly better average progress toward the edited waypoint over the next 44 seconds (17 versus 16 m). All leader plans eventually matched, yet the slowest gained no ground or went backwards in 20/30 Moving leader groups and 19/30 Any leader pace groups. This short town window alone cannot classify a detour as a lost order.

- Dropping Lakka west, where the earlier trial found most of the advantage, still left the slowest at 50.5 versus 38.0 m. Removing two matched site blocks with a sampled step over 3 m gave 52 versus 30 m. Groups stayed at least 11 m apart in sampled positions. Nearby groups could still affect each other.
- On Lakka east, mean progress was nearly identical, 106 versus 109 m. The slowest averaged 93 versus 73 m. That is why the slowest and the leader gap carry weight here.
- One Lakka west pair hardly moved. The leader speed gate admitted zero calls in one group. The other policy issued six and still stalled. Neither speed gate provides a general solution to a circling member.

The urban result weighs against allowing every paused-leader opportunity. The simpler “either moving” option and the geometry test both lost part of the slowest-member advantage. There is little evidence to justify a terrain classifier or a new state machine.

## Is three seconds the right interval?

**Keep the shared interval at 3 s.** In this setup, 2 or 2.5 seconds bought little extra travel. If the Zeus version still feels conservative, 2.5 seconds is an informative second trial under the same conditions. If the problem is repeated stride interruptions, try 3.5 seconds instead. Changing the slider alters other maintenance work, including cover hand-backs and pursuit. A change in play cannot be attributed solely to follow calls. I would not add a separate clock on this evidence.

The timing test used the actual maintenance setting in a disposable mission, with four missions per setting, 16 groups per rule and 512 groups in total. Each mission had 96 local units and instrumentation. “Observed” is the mean across groups of the median spacing between checks on the first follower. A check costs no order when the soldier is ineligible. Calls and brief stops are per follower in the measured minute.

| Set / observed | Moving mean / least | Four | Calls | Brief stops | Any mean / least | Four | Calls | Brief stops |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0.5 / 0.99 s | 110 / 93 m | 33% | 16.4 | 6.3 | 95 / 80 m | 35% | 30.8 | 15.8 |
| 1.5 / 2.01 s | 119 / 106 m | 43% | 9.5 | 3.7 | 129 / 115 m | 58% | 17.3 | 8.2 |
| 2 / 2.52 s | 120 / 100 m | 44% | 7.5 | 3.6 | 129 / 115 m | 57% | 13.3 | 6.9 |
| 2.5 / 3.01 s | 119 / 103 m | 41% | 7.0 | 2.8 | 131 / 117 m | 56% | 11.7 | 5.6 |
| 3 / 3.52 s | 117 / 100 m | 41% | 5.7 | 2.6 | 129 / 116 m | 53% | 9.5 | 4.4 |
| 3.5 / 4.01 s | 116 / 101 m | 35% | 4.4 | 2.0 | 125 / 110 m | 46% | 8.4 | 3.9 |
| 4.5 / 5.02 s | 110 / 92 m | 32% | 3.3 | 1.4 | 119 / 106 m | 38% | 6.1 | 2.5 |
| 6 / 6.52 s | 116 / 103 m | 36% | 3.6 | 1.3 | 112 / 97 m | 34% | 4.8 | 1.9 |

Compared with 3 seconds, Moving leader at 2.5 gained 1.4 m on average. The four paired changes varied from −11.9 to +13.8 m. At 2 seconds the advantage was 2.7 m (−3.0 to +5.4 m), with more short stops in all four pairs. At the 0.5 s setting both policies got slower despite many more calls. Six seconds gave a surprisingly good mean on Moving leader but less overlap. There is no reliable sharp optimum. All 512 groups ended with the edited route and every original member advanced at least some distance east. No member was sampled over 100 m from the leader in either leg. These were quiet fields. Street trials and contact are separate below.

An interesting comparison is Any leader pace at 4.5 seconds. It averaged 119 m with 38% overlap and 2.5 brief stops per follower. That matches much of the open-ground feel on paper, at the cost of delaying the whole maintenance pass. I did not test that interval in town or under pressure. It would need to perform better in those settings to justify that cost.

## Does refreshing actually interrupt the stride?

In the policy screen roughly 70% of calls made to a moving follower were followed by a brief speed dip. Normal bounding also produces stops. I isolated individual calls in 10 additional open-ground missions, 160 groups. After the first six seconds the first eligible follower at each opportunity was randomly assigned to receive a refresh or have it withheld. I allowed no other refresh in that group for at least 2.95 seconds. The assignment used a pre-generated random sequence per group. All other code ran normally. This is a diagnostic control outside the addon.

Of 4,713 opportunities, about 43% involved the first follower. The result applies to this order of eligibility, a sparse schedule and these quiet fields. “Moving” means over 1 m/s at the decision. “Slow” includes stationary. A dip means a sampled speed under 0.3 m/s between 0.24 s and 0.85 s later. Progress uses the last sample by 2.84 s, on average 2.72 s after assignment. The table shows unweighted per-event means. Intervals below give each mission equal weight.

| Initial leader / follower | Skip / send | Dip if already moving, skip → send | Follower m, skip → send | Other five mean m, skip → send |
| --- | ---: | ---: | ---: | ---: |
| Moving / moving | 374 / 377 | 9 → 68% | 8.29 → 9.26 | 4.38 → 4.50 |
| Slow / moving | 579 / 522 | 12 → 71% | 8.44 → 8.65 | 3.53 → 3.39 |
| Moving / slow | 563 / 555 | — | 3.74 → 3.41 | 4.97 → 5.14 |
| Slow / slow | 903 / 840 | — | 4.26 → 3.71 | 3.60 → 3.67 |

When both moved, the dip rate rose by 60 percentage points (54 to 67), yet progress rose by 0.94 m (0.56 to 1.34) for the follower and 0.25 m (0.11 to 0.38) per member. When both were slow the follower lost 0.55 m (−0.91 to −0.18) with almost no group difference (−0.02 m, −0.10 to +0.07). The natural idea of waking a stationary soldier can backfire. With a moving leader and slow follower the follower lost 0.30 m while the leader gained 1.26 m. This is one way a leader can look faster while the rest get left behind.

A longer trial can rank these choices differently. A rule changes which opportunities occur later. The immediate group effect also depends on the actions taken on subsequent passes. Speed dips are measured in simulation. Whether the interruptions look objectionable on a Windows client remains a human question.

### Checking the native movement state

I tried to falsify the tempting interpretation that both soldiers should already be moving. In eight fresh open missions, that requirement cut progress to 92 m versus 117 m on Moving leader. Requiring only the follower to move gave 108 m. This is why it is important to test a whole policy. Denying every call to a slow follower changed the next minute of opportunities.

Combining either soldier moving with a veto on PLANNING gave 126.7 m and 3.91 brief stops per follower in the eight-mission screen. In the randomized check, only 332 of 4,713 readings reported PLANNING. Skipping that state on Moving leader yielded 114 m with 2.24 brief stops in the fresh screen, beside 117 m and 2.27. The open signal was stronger for using only the native BUSY state at any leader speed. It kept mean progress close to Any leader pace (127 versus 128 m) with about a third fewer calls (6.4 versus 9.6 per follower) and 3.9 versus 4.5 brief stops. The difference in travel was −0.8 m (−7.4 to +6.7). The meaning of BUSY is taken only from these measured effects. It is not treated as evidence the engine has stalled or as permission to override a personal command.

I tested BUSY against Moving leader in four new matched blocks across the five street sites (20 groups per rule). Moving leader gave 61.7 m mean and 49.5 m least, beside BUSY at 59.4 m and 46.0 m. One Lakka site favoured BUSY by 40 m. Averaged across all sites, it took 36 versus 21 refreshes per group and 5.0 versus 2.9 brief stops per follower over 152 s. Nine groups had a minute-long pause versus three, with more such pauses under BUSY in all four blocks. After the edit, the slowest gained an extra 1.9 m under BUSY (−1.4 to +5.2 m). Four blocks are a small check. I would keep Moving leader.

## What changed under pressure

The full addon comparison had four advance scenarios. In NORMAL, moving into contact without damage, mean progress was 56 m on master and 62 m on the playtest build. All 12 per build gained another 10 m after removal. The mean time to do so rose from 8.7 to 10.6 s. Six of six releases were followed by measured progress on master and two of five here. In FULL, progress fell from 59 to 44 m. In NORMAL with damage it fell from 65 to 51 m. This is one pass of two trials per condition, with many differences between addons.

I repeated the last two conditions four times per build. Comparing master with itself produced paired differences of −8.8 to +12.6 m in FULL and −30.2 to +11.5 m with damage. Changing only from guarded to Moving leader gave +0.2, +8.5, +6.4 and +4.6 m in FULL. With damage the four changes were −6.8, −5.4, −5.1 and −19.7 m. Average survivors dropped from 5.63 to 5.25 of six, while stationary share was 68% and 67%. The trial records all six original positions. A death can change the mean directly and affect leadership. These results warranted a separate run with the same PBO.

In 16 new paired missions I alternated the enabled lane in balanced random order while running identical code and scoring the same NORMAL damage benchmark. All 32 rows passed the isolation checks. Refresh enabled gained 50.2 m versus 48.8 m with it withheld. The paired difference was +1.3 m (−5.2 to +8.3), with eight wins. **Only one enabled group received a single refresh.** Only two of the other 16 had an opportunity. This contradicts a consistent nine-metre loss from the policy here. It offers too few actual calls to claim safety or benefit under pressure.

### What the refresh can and cannot do

In a separate controlled contact, each mission held eight six-person groups. Each of four rules had one group that continued north and one given a new route east at 75 seconds. Twelve missions per condition. The groups started AWARE, opposition stayed in place and damage was disabled. The mission gave leaders identical initial information. The opposing groups were removed at 75 s. This is a deliberately abrupt change. The scenario records commands, shots and movement for another 105 s.

| Rule | Mean / least before removal | First shot | Calls during per group | Gain after, same route | Gain after, edit | Leader over 100 m out after edit |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Moving leader | 51 / 27 m | 17.2 s | 2.5 | 263 m | 162 m | 8/12 |
| Any leader pace | 55 / 30 m | 17.6 s | 4.0 | 249 m | 216 m | 6/12 |
| Either moving | 52 / 34 m | 15.7 s | 2.5 | 281 m | 171 m | 9/12 |
| Aligned plan | 50 / 22 m | 13.8 s | 2.7 | 309 m | 204 m | 7/12 |

The mean advantage of Any leader pace during contact was +3.5 m, with a mission resampling interval of −2.5 to +9.8 m. First-shot difference was +0.5 s, interval −12.7 to +12.4 s. The scenario does not resolve the earlier human detection question. A shot can follow acquisition by a variable delay, and the starting information was controlled. Do not rank the policies by the post-edit averages. A different command site was decisive.

### A route can look correct while the leader walks the wrong way

The problem is reproducible even without refresh. In the 48 edited groups, 30 leaders received a personal move back to the original north point from the cover release path. The last such issue preceded the edit in 19 groups and came after it in 11. All 30 ended over 100 m from the component-wise median group position, after at least 15 s of separation. They gained 325 m north and only 8 m east on average. **Twenty of the 30 showed the edited point in the final plan.** The other 18 leaders gained 253 m east on average. None ended that far from the group. Six followers received their own personal return to the previous point and averaged 335 m north.

There were zero follower refreshes after the edit in those 30 separated groups, and no refresh anywhere in the trial for 16 of them. Reanalysis of twelve earlier edited groups on the guarded addon with refresh off reproduced 10 personal leader returns and 10 separated leaders. The other two stayed together. Those historical controls are listed separately in the data. In the previous isolation with known waypoint ownership, suppressing personal replay for that case also removed the leader outliers. This corroborates an existing issue. It does not establish that every straggler has this cause, or that a rule has no indirect influence on who chooses cover.

The [saved move](https://github.com/cedliang/bCombat/blob/9ede2227c369b8fe9a840212113f328b47089903/addons/main/lib/task.sqf#L1615-L1643) and [release](https://github.com/cedliang/bCombat/blob/9ede2227c369b8fe9a840212113f328b47089903/addons/main/lib/task.sqf#L1103-L1143) deserve their own ownership test before merge. Checking only for an edited waypoint at release would miss the 19 early issues. An identical point can also be a legitimate private mission order. A blanket recall would cancel that order. Compare group travel, deliberate personal movement to the same point and a changed point before and after release. Require physical turning by all six as well as preservation of genuine personal orders. This path was unchanged at `9ede222`. See the [subsequent ownership tests](release.md).

## What the Moving leader Zeus test asked

1. Use CBA and the Moving leader addon alone. Leave Maintenance Tick Interval at 3 s. In a fresh Zeus mission, observe a six-person AI-led group on foot in COMBAT, YELLOW, NORMAL. Give it a distant MOVE. In open ground, look at an individual moving follower as well as the group. Watch for the short hiccup or a sudden change of pace during a run. Repeat with no opposition in Neochori and Lakka.
2. Edit the point about 90° while advancing and while the leader is paused. Track each member for at least a minute. Give one member a separate Move or Stop as an ownership control. Look for actual new travel, long separation or looping. A brief pause is normal.
3. Separately, add contact and edit the route just before or just after a return from cover. Record who went to cover, where the leader actually walks and who stays at the old point. A 100 m separation, persistent march on the former route or ignored personal order is a warning. The most useful evidence is a short clip with the route edit and the lead-up to it. Rate the feel of advancing and the experience of one soldier separately.

## Evidence and limits

The server addon is the playtest PBO, SHA-256 `33d2d3984593f79f7edfa49b603d963d14a74d85e68e15548bb38a89e838bd8d`. HEMTT check, build without binarisation and the offline self-test passed. The new live fixture passed ten of ten repeats. The first full HC run passed 65/66. The existing attack-cover interruption fixture missed its running phase. The unchanged build passed all 66 on the full repeat with no script diagnostics and HC locality passed both times. In six additional instrumented runs on each addon the same fixture passed five on the prior and four on the new one. It reproduced the missed start on the prior build. The new command boundary issued zero orders in 614 checks in those reproductions. Nothing was relaxed. The [branch record](https://github.com/cedliang/bCombat/blob/9ede2227c369b8fe9a840212113f328b47089903/docs/plans/perceived_evidence.md) includes the complete master comparison and run identifiers.

The original `movement-trial-data.zip` and `movement-trial-recordings.zip` held the measured rows and mission scripts. Replay examples illustrated specific events and were selected for that purpose.

- The open, extra and phase tables use group gains along the original north axis and then east. The rate files use the same protocol. The road and roadmoving_busy tables use radial gain in the first leg and the eastGain and eastSlow columns toward the edited point. The pressure table uses a different 75 + 105 s protocol. In edited-routes and members, names beginning with chase identify the earlier guarded controls. The damage table shows the balanced within-mission comparison. In pulse, fast refers to the recipient and leader indicates whether the leader moved faster than 1 m/s. Each row is one randomized opportunity.
- The additional 110 observational and experimental missions comprise 16 open, 8 movement-state, 32 interval, 32 town, 12 contact and 10 random-assignment runs, plus a separate 16 damage checks. These are isolated measurements with scripted initial conditions and live engine simulation. The branch contains none of their overrides. Comparisons share host resources. Outcomes are correlated within missions. I used 6,000 bootstrap resamples of paired mission means for the quoted descriptive 95% ranges, or matched site blocks for streets (six blocks of four missions in the first comparison and four blocks of two in the BUSY follow-up). Small block counts and multiple exploratory comparisons limit precision. No claim of exact equality, equivalence or a tuned optimum.
- Timing in the tables is simulation time. Interval tests alter the real shared maintenance setting in their own missions. Instrumentation, 96 local actors, server load, scheduling and client performance can all affect the measured spacing. These runs do not benchmark Windows frame times. The measurements describe this build only.
