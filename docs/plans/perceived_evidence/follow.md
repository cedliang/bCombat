# How often should a follower receive doFollow?

[Investigation index](../perceived_evidence.md#investigation-index) · [First follower trial](movement.md#what-f6-does) · [Production build and timing](timing.md) · [Later release tests](release.md)

**Historical comparison.** All three candidate variants were mission experiments on `6d6039c`. L denotes the initial group leader. F6 was a key in those missions. It has no meaning in a normal Zeus session. The later production choice was Moving leader.

**14 December 2026 · Arma 3 2.22.154089**

[Variants](#which-checks-changed) · [Overlap](#how-much-overlap-comes-back) · [Tick intervals](#where-the-extra-calls-stop-paying-off) · [Stragglers](#a-follower-can-be-far-away-for-different-reasons) · [Contact](#how-much-of-this-survives-contact) · [Towns](#the-slowest-soldier-in-towns) · [Order conflicts](#conflicting-orders)

The trial favoured **Moving leader** on the normal three-second maintenance tick, with the existing recovery guard. A second clock bought little. The case for refreshing a follower when the leader stopped was weaker in towns than on open ground.

There are three different answers to “closest to master”.

- **By command count**, Original F6 is closest. It averaged 1.83 follow calls per follower in the measured minute. Master issued 2.02 from recovery. Most master calls went to another subordinate. Copying their count reproduces little of the old pace.
- **By movement**, Moving leader is closest across the whole group. It took 5.79 calls per follower per minute to recover almost all the overlap, and the slowest member outperformed master. L did less of the old sprint ahead. The best faster clock for mean distance checked roughly every two seconds. It gave more simultaneous movement than master and more brief stops.
- **By ownership**, there is no universally safe frequency. Keeping recovery from reissuing personal destinations addresses the demonstrated distant ATTACK-point replay. A separate way of resuming an earlier move on leaving cover can still split a group, including a follower who never received one trial refresh. Frequency cannot fix that.

| Open ground across independent comparisons | Groups | Calls / follower / min | Group m | Slowest m | Four advancing | Brief stops / follower | Edited point reported by L | Gain after edit |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Full master | 48 | 2.02 | 125 | 99 | 40% | 0.54 | 0/48 | −4 m |
| Current candidate | 48 | 0 | 74 | 64 | 10% | 0.37 | 48/48 | +36 m |
| Original F6 | 72 | 1.83 | 97 | 85 | 20% | 0.50 | 72/72 | +47 m |
| Moving leader | 96 | 5.79 | 119 | 103 | 39% | 2.24 | 96/96 | +54 m |
| Any leader pace | 48 | 10.28 | 129 | 113 | 52% | 4.06 | 48/48 | +62 m |

These totals pool the same treatment where it appeared across different experiments. They exclude the duplicate F6 noise control. The matched comparison with F6 across 36 fresh missions gave Moving leader an extra 22 m on average, range +18 to +26 m. It also improved the slowest by 18 m, range +14 to +21 m, and increased overlap by 19 percentage points, range +17 to +22. Four advancing increased in all 36 matched missions. The full master comparison is a separate experiment. I would attach more weight to the direct comparison on the same candidate, shown below.

## Which checks changed

The addon stayed byte-for-byte as supplied in the earlier Windows bundle. The control uses master at [25f808d](https://github.com/cedliang/bCombat/commit/25f808d8f49814171aad8b687e584fed43f02f7f). The candidate is [6d6039c](https://github.com/cedliang/bCombat/commit/6d6039c6fe3d6db28be1b4b7cec8a81198fb4491), with the same addon sources as c4c1926. All changes run in individual diagnostic missions. The earlier human observation is that the original F6 trial looked like an improvement. The comparisons below are automated.

I started with the current recovery guard. In the original F6 trial a follower moving below 0.1 m/s could receive **doFollow on his existing group leader** if the leader was moving faster than 1 m/s. Moving leader drops the follower speed condition. Any leader pace drops both speed conditions. Only the last two can interrupt someone already moving.

The rest of the rule is shared.

- Both are eligible local AI infantry, able to reposition, in COMBAT under MOVE. The group is local and AI-led. Both must have AUTOCOMBAT enabled, no forced speed, no task and no conflicting movement ownership.
- Both formation leader queries for the follower must already give the group leader. The follower must have a FORMATION PLANNED destination over 20 m away, no assigned or attack target and suppression at most 25. Measure the 20 m to the current formation plan. Leader spacing is a separate quantity.
- The waypoint must be a MOVE. The leader's LEADER PLANNED point must match it within 3 m, with more than 40 m and more than its radius left. This is evidence of alignment. It cannot prove ownership of a coincident mission order.
- The experiment gives no destination, issues nothing to the leader and does no later recall. For the three Windows variants it gets a chance at the existing maintenance call to fast_move. The default interval is three seconds plus scheduling and loop time. The tests with shorter and longer clocks run extra checks inside the sampler for comparison only. They do not speed up the addon.

A follow order can alter native progress, including the movement of other actors. The test checks current assignment on the recipient. A different member, including the leader, may be engaged. Production would also have to respect the existing same-tick exclusion for a just-released movement owner. The temporary hook alone does not establish that guarantee.

## Master needs the personal move to create this pattern

I removed each of the two types of command independently from [master's recovery routine](https://github.com/cedliang/bCombat/blob/25f808d8f49814171aad8b687e584fed43f02f7f/addons/main/lib/maintenance.sqf#L7). All other addon behaviour remained active. On open ground, across 12 fresh missions and 48 groups per row, the first recovery command in **48/48** unmodified groups was a personal doMove on L, under MOVE and LEADER PLANNED. The median time was 0.57 s. The first follow came at a median 7.21 s. In some groups the two happened within the same simulation frame.

| Recovery enabled on master | Group m | Slowest m | Four advancing | L on edited goal | Group gain after edit |
| --- | ---: | ---: | ---: | ---: | ---: |
| Neither command | 77 | 67 | 10% | 48/48 | +38 m |
| Original doFollow alone | 77 | 68 | 10% | 48/48 | +38 m |
| Personal doMove alone | 106 | 73 | 28% | 0/48 | +22 m |
| Both, as on master | 125 | 99 | 40% | 0/48 | −4 m |

With both enabled, there were 438 personal recovery commands in the first 66 s, including 226 to L. Of 537 follow calls, 188 targeted L and 349 targeted another follower. No self-follow appeared in that phase. The 60 s measurement window excludes the initial six seconds and contains 484 follow calls. With only the old follow sites enabled there were **zero** recovery follow calls before the edit in all 48 fields. Those sites can still run under other conditions, including in the contact test.

Master's routine enters when a stopped soldier is his own formLeader. It can select an earlier nearby group member or reissue a destination. The personal order changes the conditions under which followers subsequently qualify. A same-leader refresh on a member who remains in formation is a different intervention. These observations explain why merely omitting master's personal reissue also costs so much pace.

The apparently positive average after editing with personal orders alone is misleading. The slowest member lost 30 m on average. At the end 37 followers were more than 100 m from the coordinate-wise group median, against one with both recovery commands. The old follow path could help a broken formation cohere while the leader himself continued along the wrong route.

## How much overlap comes back?

These open fields all use the candidate. The old-recovery row runs just master's old recovery body on it. It reproduced the pace and the missed turn of full master. The measurement follows the original six actors under COMBAT, YELLOW and NORMAL. They have a northbound MOVE for 550 m. At 66 s the active waypoint changes east. We then observe another 44 s.

| Same candidate, 24 groups each | Calls per follower | Group m | Slowest m | Four advancing | Brief stops per follower | L on edited point | After edit, group / slowest m |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Unchanged | 0 | 72 | 63 | 9% | 0.38 | 24/24 | +36 / +13 |
| Original F6 | 1.89 | 98 | 85 | 21% | 0.63 | 24/24 | +44 / +18 |
| Identical F6 repeat | 1.78 | 99 | 87 | 20% | 0.56 | 24/24 | +51 / +24 |
| Stopped follower, check about every second | 5.65 | 105 | 92 | 25% | 1.16 | 24/24 | +47 / +21 |
| Stopped follower, check about every half second | 17.08 | 95 | 78 | 15% | 4.84 | 24/24 | +46 / +21 |
| Moving leader | 5.79 | 119 | 105 | 39% | 2.18 | 24/24 | +51 / +26 |
| Any leader pace | 10.12 | 129 | 114 | 51% | 3.91 | 24/24 | +59 / +32 |
| Old recovery | 2.19 | 125 | 99 | 40% | 0.59 | 0/24 | −5 / −31 |

The duplicate F6 rows estimate A/A noise. Their paired difference was 1.5 m, with a 95% resampling range of −3.7 to +7.7 m and six signs each way. Moving leader gained 21.9 m over F6, range +15.8 to +28.9. The slowest gained 19.8 m, range +14.0 to +26.6. Four advancing increased by 18.7 percentage points, range +14.3 to +23.2. Each of the three comparisons favoured Moving leader in all 12 missions.

**The same number of commands can have very different effects.** One-second checks on stationary members generated 678 calls during the measured minute, beside 695 with Moving leader. With the one-second clock, 362 calls came within 3.6 s and 3 m of the last. Moving leader did that 113 times. With checks twice per second on stationary members that rose to 1,790 of 2,049 calls. The extra calls increasingly find the same person still in place.

For Moving leader the median follower received five commands in the measured minute, the 90th percentile nine, the maximum ten. The closest pair were 3.24 seconds apart. An average of 5.8 per minute is **not** a recommendation for a ten-second timer. For comparison, full master's median was two, 90th percentile three and maximum seven. Any leader pace reached a median of ten, 90th percentile twelve and maximum thirteen. In the measured minute, 497 of its 1,214 calls were made while L was at or below 1 m/s.

## Why a faster group can look less smooth

In a separate randomised experiment I waited for the first eligible follower over 2 m/s while L exceeded 1 m/s, from 6 s until 23 s. At that moment the mission either called doFollow once or recorded the opportunity without intervening. No subsequent trial calls were possible. There were 91 eligible intervention fields and 80 eligible controls out of 96 assigned to each. That imbalance arose before treatment. The result pertains to eligible encounters. Sampling gaps were at most 0.20 s.

| Outcome for that follower | Observed only | One refresh |
| --- | ---: | ---: |
| Sample below 0.3 m/s within 1 s | 7/80 | 84/91 |
| Northward gain at 1 s | 3.5 m | 1.8 m |
| At 3 s | 9.2 m | 9.3 m |
| At 6 s | 12.0 m | 18.9 m |
| At 12 s | 19.6 m | 25.7 m |

The six-second gain was +6.8 m after weighting each mission equally, range +5.1 to +8.5. The leader gained an extra 14.8 m by ten seconds. The command directly touched only the selected follower. This is why I would compare both the squad and one actor in close view. A sampled pause can be obvious in a motion trace and invisible in animation, or it can look like repeated braking. There is no animation verdict from a server.

## Where the extra calls stop paying off

The open-ground timing sweep gave the group the same conditions as Moving leader. It used a common test loop for all seven explicit intervals and compared them with the real maintenance opportunity. Each had 24 groups on 12 fresh servers. The loop has its own phase and samples the group together. For the ordinary hook, each soldier is visited through the existing maintenance code.

| Requested check | Observed interval | Actual calls per follower per minute | Group m | Slowest m | Four advancing | Brief stops per follower |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 s | 1.12 s | 15.93 | 116 | 98 | 44% | 6.03 |
| 1.5 s | 1.67 s | 11.55 | 119 | 103 | 43% | 4.14 |
| 2 s | 2.14 s | 10.07 | 123 | 106 | 46% | 3.83 |
| 2.5 s | 2.60 s | 7.68 | 122 | 107 | 46% | 2.94 |
| 3.3 s | 3.41 s | 5.20 | 110 | 96 | 34% | 2.01 |
| 4.5 s | 4.61 s | 3.34 | 106 | 91 | 29% | 1.15 |
| 6.6 s | 6.72 s | 2.92 | 112 | 96 | 34% | 0.93 |
| Ordinary maintenance | Nominal 3 s | 5.62 | 117 | 104 | 39% | 2.13 |

All 192 leaders ended with the changed destination. None of the 960 followers ended over 100 m from the middle. This was a quiet turn. Only the ordinary tick has both the full town and conflicting-order comparisons. The two-second trial increased group travel over the ordinary opportunity by 5.9 m, range +1.0 to +10.2 m. The slowest gained 1.9 m, range −0.7 to +4.9 m. The two-and-a-half-second trial used fewer calls and had similar results. The sweep cannot resolve a precise optimum. The non-monotone results and the gap between a nominally similar separate clock and the actual maintenance loop argue against inferring behaviour from interval alone.

A different 12-mission test allowed even faster checks with moving followers. At roughly half a second it reached **24.17 calls per follower per minute**, up to 47 on one person. It gained only 98 m, with 79 m for the slowest and 18% overlap. Of 2,900 calls, 2,585 arrived within 3.6 seconds and 3 m of the previous one. At roughly one second it gained 113 m, with 95 m for the slowest and 39% overlap at 15.49 calls per follower. The normal opportunity in the same missions gained 119 m, with 102 m for the slowest and 40% overlap at 5.78 calls. The half-second case is the fastest I measured. It is a useful upper stress case and a poor movement policy.

Letting only already-moving soldiers refresh gained 104 m. Requiring at least 1 m/s gave 97 m. Dropping the 20 m destination threshold to 3 m on stopped followers gave 96 m. A further 12-mission comparison limited the follower to below 1, 2 or 3 m/s. Those versions gained 101–103 m and had 0.68–0.88 brief stops per minute. A ten-second wait since the previous command before refreshing a moving person gained 102 m. The ordinary Moving leader comparison in those missions gained 118 m with 2.35 brief stops. The combination of permitting a moving member and still allowing a stopped one is important to the result.

## A follower can be far away for different reasons

### A stale point from ATTACK

Under a controlled contact, the engine sometimes reports a distant LEADER PLANNED destination for a follower under ATTACK. Master's recovery can replay it with doMove. The engine supplied the point. The replay is bCombat's command. In one group where the waypoint never changed, M1 and M5 received the same point, about 456 m west and 424 m south of the origin, at 64.79 and 64.83 s. Both were still travelling there after the opponents disappeared. Their current assignment was empty. The original goal was 400 m north.

I rotated eight fields in each of 12 fresh master missions, with an initial report, 75 s of contact and 105 s of follow-up. Half of each arm turned east and half kept the original route. I tracked the six original identities. To avoid labelling every lagging follower as lost, I counted a final MOVE with a LEADER PLANNED destination within 3 m of a sampled group member's earlier ATTACK point. That point had to be 260–1,600 m from the origin and more than 200 m from the initial goal. I also counted matches to that individual’s logged recovery reissue, the actual separation, and the effect on the rest of the group.

| Recovery enabled on master | Followers seen with a remote ATTACK point | Still on one at +105 s | Also over 100 m from middle | Groups with any split over 100 m |
| --- | ---: | ---: | ---: | ---: |
| Neither | 4 | 0 | 0 | 10/24 |
| Follow alone | 25 | 0 | 0 | 7/24 |
| Personal moves alone | 21 | 8 | 8 | 15/24 |
| Both | 31 | 10 | 7 | 9/24 |

There were 120 followers in each row. Nine of the ten final matches on master also matched that follower's own logged recovery reissue under ATTACK. This is a narrower claim than explaining all remote moves. I cannot identify the precise cause of the human M2 incident from a description. It has a credible reproduction.

The follow-only row still had three groups split three against three among its twelve edited routes. Counting distance to the median treats both sides of a split as stragglers. I also connected members within 50 m of one another, including transitive links, to distinguish a 3+3 split from one isolated soldier. A 100 m flag here describes a measurement. It would be a poor general recall rule.

### The old waypoint returns after cover

The [cover task](https://github.com/cedliang/bCombat/blob/6d6039c6fe3d6db28be1b4b7cec8a81198fb4491/addons/main/lib/task.sqf#L1608-L1643) can save a prior MOVE when the soldier appears to be acting independently. The [release path](https://github.com/cedliang/bCombat/blob/6d6039c6fe3d6db28be1b4b7cec8a81198fb4491/addons/main/lib/task.sqf#L1103-L1143) can then issue the prior point as doMove. That can be correct when it really was a mission's personal order. If it was a group route it can strand the soldier before or after the edit.

I ran 16 more missions, each with eight fresh groups. I crossed four follow policies with two ways of releasing L from cover. All 128 routes turned east. In half the groups the test mission used information it knew by construction. When L would resume the original group waypoint as a personal move, it used doFollow self instead. There was no original personal mission order in these cases. This is a diagnostic control, and the Windows missions retain ordinary release.

| Policy | Leaders over 100 m out, ordinary / known | Mean gain, ordinary / known | Slowest gain, ordinary / known |
| --- | ---: | ---: | ---: |
| Original F6 | 11 / 0 | 162 / 243 m | −32 / 211 m |
| Moving leader | 12 / 0 | 158 / 235 m | −29 / 207 m |
| Any leader pace | 8 / 0 | 202 / 248 m | 37 / 222 m |
| Moving leader with one-second checks | 11 / 0 | 136 / 248 m | −39 / 218 m |

Each cell compares 16 groups per side. Across policies the diagnostic increased average gain toward the new point by 79 m, range +53 to +104, and the slowest member's gain by 230 m, range +171 to +285. These comparisons include fields where the special release never ran. Which leaders happened to take cover varied between runs. The row counts are too small to select a follower policy on the basis of those differences.

Of 64 ordinary releases, 42 groups had at least one replay of the old point by L. The last replay came before the turn in 27 and after it in 15. **All 42 leaders lost ground toward the new goal and ended more than 100 m from the middle.** In 23 the reported destination nonetheless matched the eastward point at the end, first matching 80–103 seconds after the edit. None came within 15 m of the eastward goal. The other 22 leaders and all 64 in the controlled arm gained ground and reported the edit within 20 s. Their correct destination alone would still be insufficient to measure recovery.

The same thing can happen to a subordinate. Across the 640 followers here, 14 resumed the original point personally on cover release. All 14 lost ground and finished over 100 m from the middle. Nine last did it after the edit. **None of these 14 received a trial follow at any time.** They could be their own formation leaders and thus fall outside the rule.

The clearest case is M4 in keep-cg-3, field 7. L was released at 73.09 s. The waypoint changed at 75.23 s. At 76.26 s the cover path gave M4 the previous northbound point. By the end he had gone 239 m north, lost 46 m toward the new goal and was 262 m from his nearest teammate. That was the sole distant follower in the 64 groups with the special leader release. No distant ATTACK point is needed to explain it.

**Why the guard stayed.** A mission can give L a personal move to the very same coordinate as a group waypoint. In the earlier native comparison all 12 such leaders kept that order on an edit when left alone, and all 12 turned when told to follow themselves. The same command that helps the known group order erases a genuine personal order. Coordinate equality, even with the same visible command and plan mode, cannot authorise that rewrite. See the [earlier native comparison](movement.md#why-turning-can-still-fail-on-the-candidate).

These results motivated the [subsequent cover entry and release tests](release.md). Preserve positive evidence of a formation relationship where the addon can establish it. Test the case where the leader's detour itself temporarily changes the follower's apparent role. Put a conflicting personal order, including one to the same point, on either side of that interruption. Where these states remain indistinguishable, keep the existing order intact. No blanket self-follow, repeated waypoint command, squad recall or distance-based regrouping is justified by these data.

## How much of this survives contact?

In the candidate counterpart to the 12 master contact missions, no final personal MOVE matched a distant former ATTACK point among the 480 followers. There were 26 individuals with at least one such point sampled during contact. The 24 Moving leader fields account for seven of the 26 opportunities, with no final match among 120 followers. The separate 128 edited-route comparisons also had zero matches among 640 followers. This is strong evidence against reintroducing the specific master failure in these trials. It cannot rule out rare failures or different causes of separation.

During contact itself, Moving leader averaged three follow calls **per group in 75 seconds**, far below its open-ground rate. Mean travel was 55 m, beside 54 with F6, 49 with Any leader pace and 43 unchanged. Against F6, the paired difference was +1.1 m, range −5.6 to +7.7. The slowest gained 32 versus 29 m. The groups averaged 75 versus 82 firing events, with a wide range for the difference. In the separate 128 edited encounters, the slowest actually gained less with Moving leader, 24 versus 31 m, difference −7.8 m and range −19.8 to +4.6. The geometric exposure sample was 18% versus 20%. That is an obstruction measurement in a scripted scene. It cannot establish the quality or safety of cover-taking.

The contact comparison with the production release path reproduced the return problem separately. Of the 48 edited routes, 31 leaders resumed the old point on release. All 31 lost ground toward the new goal. All 17 without that replay gained ground. There were eight followers with the same old-point release. All eight lost ground and none received a trial refresh. Even unmodified candidate groups can split this way. A faster cadence cannot reach an independently travelling soldier without first breaking the protections we want to keep.

### Contact ends but the original route stays in place

This comparison contradicted the open-ground result. In the first twelve groups per policy, Moving leader gained only 238 m on the unchanged route during the 105-second follow-up, beside 335 m for F6. The paired shortfall was 97 m, range 51 to 143. Unchanged gained 261 m and Any leader pace 313 m. All six members in every group gained over 10 m. The observed difference concerned pace. No remote-point match appeared in these groups.

At 30 s, Moving leader and F6 had gained almost the same distance, 35.5 and 36.4 m. By 60 s they had gained 120 and 167 m. At that point six of the twelve Moving leader groups were still in COMBAT and none of the twelve F6 groups were. In two of the slow Moving leader groups there was no trial refresh after removal. More time in COMBAT can itself create more opportunities for a call. Counting the calls cannot identify the direction of that relationship.

I challenged that result in 16 new missions with 128 fresh groups. The choice before removal and the choice afterward were independently assigned, two groups per combination in each mission. Every group retained the northbound route. Switching at removal was a diagnostic intervention only.

| During contact | After removal | Mean gain after 30 s | After 105 s | Slowest after 105 s | Still in COMBAT near 60 s |
| --- | --- | ---: | ---: | ---: | ---: |
| Original F6 | Original F6 | 36 m | 257 m | 242 m | 13/32 |
| Original F6 | Moving leader | 37 m | 286 m | 268 m | 8/32 |
| Moving leader | Original F6 | 37 m | 248 m | 230 m | 14/32 |
| Moving leader | Moving leader | 38 m | 268 m | 248 m | 12/32 |

**The large disadvantage failed to repeat.** Comparing the two unchanged policies gave Moving leader +11 m, range −20 to +41. Averaged over both initial assignments, enabling Moving leader after removal gave +24 m, range +3 to +45. The slowest gained 22 m, range −2 to +45. Assigning it during contact changed the later gain by −13 m, range −42 to +16. These trials do not justify special logic that reacts to an enemy disappearing.

The strongest descriptive difference was the behaviour the engine reported. The 81 groups outside COMBAT around 60 s averaged 335 m of recovery. The 47 still in COMBAT averaged 143 m. All 47 still showed COMBAT near the end. Twenty-four of the 47 received no follow refresh after removal. This is an outcome of the scenario and cannot be used as a randomised treatment. A longer time in COMBAT permits more calls, and both engine behaviour and existing addon escalation can affect that time. I did not change or isolate their causes.

All 128 groups had over 10 m gained by every member and none ended with a remote ATTACK-point match. One follower finished over 100 m from the middle. In that group the leader had resumed the original point, no trial refresh happened in either phase and the slowest member still gained 65 m. A gap alone does not establish an abandoned order.

## The slowest soldier in towns

The Altis runs balanced five street sites and two mirrored placements. The clock ran for 152 seconds before a route edit and 44 afterward. I looked for a continuous minute during which at least five of the same six stayed within 5 m of their individual starting positions, with the original waypoint active and L still at least 40 m from it. The window can begin after the group has started moving.

| Candidate, 30 groups each | Mean gain | Slowest | Minute-long pause | Two-minute pause | Calls per group before edit | Slowest after edit |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Unchanged | 60 m | 50 m | 9 | 1 | 0 | −1 m |
| Original F6 | 60 m | 50 m | 7 | 1 | 9 | +3 m |
| Moving leader | 71 m | 61 m | 4 | 2 | 21 | +3 m |
| Any leader pace | 51 m | 34 m | 9 | 2 | 66 | +3 m |

Moving leader gained 11.3 m over unchanged, range +2.2 to +21.2. The slowest gained 10.9 m, range +0.7 to +21.3. Any leader pace lost 16.4 m for the slowest, range −21.4 to −10.3. That loss appeared in every block. Over half its calls came within 3.6 s and 3 m of the last one. All 120 leaders ended with the edited destination, yet the slowest made little progress toward it. The engine displaced eight requested points by at least 5 m. I scored against the accepted coordinates.

Most of the positive result came from **Lakka west**. Moving leader averaged 82 m there, beside 37 unchanged and 43 with F6. Remove that one street and the advantage over unchanged drops to 3.0 m, range −2.1 to +9.1. Across the three Neochori sites alone it was 50 m beside 49 unchanged. Four fields had jumps of at least 3 m in a sample. Excluding those four still gave 71 m versus 56 m overall. The two-minute count did not improve. These are site-sensitive results.

Two recorded runs illustrate the variation.

- Neochori east, Moving leader. M2 covered 39 m of path in the sampled trace from second 50 to 152 and ended 1.9 m from his position at second 50. All six refreshes in that field came before second 20. This is a good reproduction of local movement during a group wait. It does not establish which member Arma required to move before the group could advance.
- Lakka west, Moving leader. One group travelled just 7 m, with a two-minute pause and zero calls. In another pass from the same layout it travelled 104 m with 36 calls. The condition that L must move can prevent a refresh entirely. The present rule cannot guarantee release of a frozen group.

The default game pathfinding, formation assignments and mission waypoint semantics remain in charge. The comparison provides no reason to remove the leader-motion condition in response to a town stall.

## Fresh contact and attention

Across 24 fresh missions I introduced a single crossing actor ahead or off to one side after the approach. The cue used the then-current group centre to position the stimulus. All six had a clear opening visibility sample in all 192 fields. No prior knowledge or foreign assignment was recorded. A positive last-seen timestamp anywhere in the group is a detection proxy. It does not identify a personal eyewitness or prove that the follower had ignored a visible actor.

| 48 groups per mode | Moving at appearance, out of 6 | Positive timestamp by 6 / 18 s | Firing event by 6 / 18 s |
| --- | ---: | ---: | ---: |
| Unchanged | 2.17 | 20 / 35 | 12 / 21 |
| Original F6 | 2.62 | 18 / 32 | 12 / 20 |
| Moving leader | 2.65 | 21 / 36 | 13 / 22 |
| Any leader pace | 3.62 | 19 / 32 | 10 / 20 |

The six-second detection difference for Moving leader versus unchanged was +2 percentage points, range −6 to +13. The 18-second range was −13 to +15. This sample offers little support for a large, consistent advantage from either approach. In the side appearances the first six seconds had a firing event in 1/24 Any leader pace fields against 6/24 unchanged and 4/24 Moving leader. The 18-second counts were 10, 10 and 11. Treat the early difference as a warning to check visually.

No Moving leader call in the first 18 s found an assigned or current attack target on the recipient, as required. Of 270 refreshes with a preceding post-cue sample in that interval, 59 followed a positive timestamp somewhere in the group. There was no positive personal-knowledge flag for the recipient in those preceding samples. They were up to 0.20 s old. A quiet recipient is compatible with a group which is already responding. No individual-speed rule alone guarantees uninterrupted attention.

## Conflicting orders

The most permissive normal-tick policy was challenged immediately before or after 16 different actions, alongside untreated controls. There were five fresh fields per combination, 240 total. A second waypoint edit west followed 12 s later. The device under test was allowed to keep trying when eligible. The following checks are specific to those conditions.

- The personal eastbound move and the queued eastbound move still supplied the reported destination at the end in all 15 cases each. Both direct and queued stops persisted in all 15 each. An existing PATH lock, leader MOVE lock or stop, forced speed, HOLD, or a personal leader move closed the immediate opportunity. A personal order to the same point as the group waypoint survived the later edit in all 15 cases. This confirms the ownership ambiguity.
- Radio commands were briefly invisible to the check. In all five immediate-after cases for each queued move and queued stop, a refresh was still issued. The queued command prevailed and no later trial call hit that person. Stronger guarantees require testing further asynchronous and multiplayer cases.
- For a personal order to the follower's current formation destination, all 15 came within 1 m before any later refresh. In the peer-follow comparison the actor already showed the group leader as parent even in the control. It did not establish protection of a lasting independent peer relationship. A turn alone allowed refreshes to resume on the new plan.
- All checks concerned local AI groups. They do not authorise changes to player-led groups, locality handovers, ongoing cover moves, mission-owned stops or existing personal orders.

## Windows comparison and single-run variation

The four missions in `bcombat-follow-trials.zip` used the original control and guarded addon. The selection applied only inside the mission. The maintainer preferred both Moving leader and Any leader pace to the guarded build and took Moving leader into a separate Zeus playtest.

1. Open ground. Restart with F6 once for Original F6, twice for Moving leader and three times for Any leader pace during the countdown. No press gives Unchanged. Check the selected name before the clock runs out. Reverse the order on a second pass. Compare master with the same mission. Look at the amount of movement happening at once and whether anyone still pauses to watch. In the close camera, watch several members for recurring stride resets or small repeated stops. Use V to change views and F7 to select the actor.
2. Neochori and Lakka. Do the same with the two town missions. Distinguish a member going around a building from one walking in a small circle while everyone waits. Record a minute with no headway, the member involved, the refresh count and the slowest soldier's direction after the turn. The town edit can happen early near the goal. Compare the same elapsed time, then line up the edits in the viewer.
3. Contact. Watch who stays with the fight while others move, including whether attention seems to suffer. After 75 s the opposition disappears and the waypoint turns east. Watch **all six** for a further 105 s. A purposeful detour can be reasonable. A person who repeatedly leaves the group toward the old route after a cover move deserves a trace. A correct final destination label cannot clear that case.
4. H toggles the mission panel and labels on key release. F8 toggles the separate developer display when available. The mission panel's four-moving count includes any direction at 0.3 m/s. The study's four-advancing metric uses progress north faster than 1 m/s over an interval. These numbers answer different questions.
5. One-second replay samples can miss brief braking. The original comparison kept each restart separate.

The monitored examples included an open-ground case where the stronger option travelled **less** in the first 66 seconds, 97 m versus 104 m. In the one Lakka scenario Moving leader gained 150 m in 200 s while Original F6 and Any leader pace each gained 7 m. In Neochori the corresponding figures were 25, 27 and 79 m. The examples show why a lucky or unlucky pass is insufficient to judge a policy.

## Reading the measurements

The unit of comparison is a six-person group. Within each field I keep the original identities, independent of any formation reassignment. For open-ground comparisons, travel is the first-to-last sampled northward displacement averaged over the six in seconds 6–66. Slowest is the minimum displacement of those same six, then averaged across groups. Four advancing means at least four each making more than 1 m/s north over the same four sample steps, roughly a second. A separate one-second check is included in the tables. Short stops count sampled spans below 0.3 m/s shorter than a second, excluding the first and last stop in the interval. These measurements can miss very brief events. Later gain measures change in horizontal distance to the waypoint actually accepted by Arma.

The missions rotate sites, group layouts and treatment assignment. For the main open trials there are 16 groups per fresh server. For contact there are eight fields per server, separated by at least 3,050 m between starting centres. The actors cannot die or flee. The contact and appearance controls are diagnostic scenes, and neither encounter rates nor firing counts establish survivability or fighting quality. In the town comparison five groups share a map. Six blocks of four fresh missions balance all four policies at every site. The reported uncertainty ranges are 95% percentile bootstrap ranges over matched mission means, or matched four-mission blocks for towns, with 5,000 resamples. Individual soldiers and frames do not count as independent replicates. Ranges measure repeatability in these conditions. They are exploratory across many tests and cannot demonstrate equivalence or a universal safety limit.

## Scope of verification

The 215 fresh Linux dedicated-server missions comprise 191 diagnostic runs and 24 monitored scenario checks. Each of the four playable missions ran with CBA alone, the control, the unchanged candidate and the three candidate options. The checks include build detection, the key handlers, route edit, trace completion and restoration of the original function. The played PBO contents match the included Eden sources. Monitored variants add a server observer and a test header. The offline page was exercised with a scripted page model, including all measures and replay controls. I re-ran the offline scoring against the filtered recordings. All 51 motion CSVs and both standalone HTML pages reproduced byte-for-byte. Visual rendering in Arma on Windows remains open.

The harness found no script errors. The existing server startup notices for a3_characters_f and two animation loops preceded the tests. The instrumented windows had no warnings or errors. Temporary hooks, logging and simultaneous fields limit inference about live client cost, locality, player orders, Zeus and frameworks. The [later production checks](../perceived_evidence.md#moving-leader-implementation-and-controls) used the actual addon.

Original evidence bundles were `follow-evidence.zip` and `follow-recordings.zip`. The [earlier trials](movement.md) explain the stale destinations and formation changes.
