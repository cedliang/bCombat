# Reconsidering an expiring cover hold

**Integrated on master in `3092c49` · released in v1.29.** See the [combined playtest and integration record](attack_tactical_authority_synthesis.md#integration-on-master). The original branch notes and measurements follow.

[Leaving cover](../decision_roadmap.md#leaving-cover) · Experiment · 20 December 2026 · `codex/cover_reassessment` from the [combined playtest](fire_pause_ownership.md#combined-playtest), `b1d5b96ff0027f1299602767c6d6741939cd93e1`

**In the [opposed wall controls](#what-changes-under-return-fire), 36 early incoming hits fell to zero.** Soldiers recovered more before moving and gave up some return fire. The benefit reversed for followers over 50 seconds. A staged leader at a working opening sometimes gets additional screened hits. In ordinary fights all six extra intervals were for recovery and none produced a shot. [Field results](#longer-squad-encounters) and [verification](#verification-and-handoff) give the reasons for caution.

## Question

A rifleman crouches behind a wall on the way to a MOVE. He has recovered some composure but would have to leave the screen now because time ran out. Is the remaining protection or opportunity to fight worth more than the progress he can make by resuming? Try one bounded change inside the existing hold. Keep leaders and ordinary members separate because a leader's STOP can delay many other hand-backs.

The local study at `38b6c5a`, `docs/research/hold_exit_value.md`, recounts the separate routed observations at `5a48c4a`, `docs/research/routed_departures.md`. At least 12 of 14 original expiry cycles still had a reason to wait. All 25 expiry and threat-loss cycles lacked a working view at release, as did all 22 in the follow-up on this parent. These are selected cases. An intervention may simply shift a costly trip later. Existing [task_rejoin](../../addons/main/lib/task.sqf) already waits to the cap in those cases. An earlier passive check would change nothing.

## Choice and limits

- Keep the original hold, minimum, cap, reservation, movement claim and return duty. At first ordinary expiry, allow at most one extra interval ending **ten seconds from the original cap**. Reconsider at existing checks. Do not lend a fresh ten seconds from a late tick. Ignore a first check later than a normal default maintenance interval, with an allowance for [the sweep's own length](#the-sweeps-own-length), or deferred by another task. Burn eligibility on refusal, an interrupted grant, an observed duty change or a blocked hand-back. Nobody safe to follow remains a release problem for the existing owner.
- Record a witnessed native formation or aligned editable MOVE at launch. Match group, leader and waypoint identity and geometry at checks, the actual duty on the hold and a feasible ordinary hand-back. Exclude other prior orders, interrupted searches, inherited, adopted or refreshed activities, fixed posts, player control, native ATTACK, movement, features, speed locks, active competing tasks and mission or safety conflicts. Preserve ordinary release, including threat loss, the 80 m ceiling and all cleanup paths. A coincident private order can be indistinguishable under the existing route convention. Do not claim general proof of authorship.
- Compare the next opportunity in the opening comparison's units. Credit resuming for progress and catching up, recovery for outstanding suppression behind effective nearby cover against fresh perceived danger, and participation for a screened personal opening usable by ordinary fire. Resume on ties, missing evidence, lost protection or an independent reason to go. Check one perceived bearing at a time. Do not infer a firing lane from group knowledge, a falling suppression score or a projected stance. Rises remain for ordinary initiative under its own permissions. No extra move, pose, task, lock, free-Halt walk or new information.
- Keep the state inside the [owner](../../addons/main/lib/owner.sqf). Command changes, superseding claims, death and locality loss discard the opportunity with the claim. Existing rejoin issues the hand-back. Distinguish the tactical cutoff, first legal hand-back and physical travel.

| Check | Expected result |
| --- | --- |
| Same wall, suppressed versus recovered with no view | Brief recovery versus resume |
| Screened personal firing lane versus blocked lane at low pressure | Retain the useful opening only while justified |
| Exposed soldier, stale threat, expired or already deferred hand-back, changed order or lock | No extra interval |

## Evaluation planned before coding

1. Exercise admission, scoring reversals, hard negatives, rechecks, absolute cutoff, release, waypoint edits and later orders in VR. Check transfer through the dedicated server and HC. Run HEMTT, harness self-test, focused repetitions and full suite.
2. Use identical harness scenarios for the parent A/A and A/B with followers and leaders separately. Keep release master separate. Observe both controlled opportunities and longer 12 versus 3 encounters, including damage and later movement orders. Distinguish claims, releases, travel, renewed trips, actual three-point protection, lower suppression, personal sight and linked fire. Keep misses, casualties, contributors, progress and dispersion. Follow beyond the ten-second grant. Preserve decisive comparisons using the [archive policy](../benchmarks/README.md).
3. Seek less cumulative exposure or more useful recovery or screened participation beyond same-build variation, with actual subsequent action. A ten-second shift alone, recurring lost orders or a new stranded STOP fails the test. Avoid promoting a role on sparse uncontrolled differences. Retain contrary results and separate automated observations from human checks. No integration or release decision here.

## Implementation

[Order guards](../../addons/main/lib/predicates.sqf) capture group, leader, formation anchor or shared MOVE, current waypoint index, count, type, point, radius and completion state. Admission must witness a native formation plan or a self-led plan aligned with an active MOVE under the existing route convention. Only a first `incoming fire` claim can carry the evidence. Launch must agree with admission. The group origin watcher retires evidence on a leader change or departure. Maintenance also checks during travel and fire, and [rejoin](../../addons/main/lib/task.sqf) rechecks the snapshot. An edit and reversal entirely between observations, replacement of a waypoint with an indistinguishable one, or a coincident private Move can escape detection. A distinct private point never qualifies.

[Owner state](../command_ownership.md#21-inside-the-task-registry) is optional and local. Deleting it spends the opportunity. The original maximum is still 15 s for a saved point and 30 s for an anchor. A first check later than the lesser of one configured maintenance interval and 3 s, plus 1.5 s for [the sweep's own length](#the-sweeps-own-length), or a task ending at or after the deadline, cannot grant. Rejoining normally, waiting for a squadmate to cover the exit, or being unable to issue the hand-back consumes the opportunity. The ordinary log still records `max hold reached` when that rule releases the unit. A new owner never recreates the review.

- The soldier needs COMBAT, full detail, stationary visible STOP, no active task, no competing movement or speed override, ordinary feature and fire permissions and the original duty. The anchor must be in range. A formation follower must have somebody safe to follow now. At suppression 25 or less, preserve even the start of a covered rejoin. A quiet shared MOVE independently releases at that pressure. A useful opening alone cannot override that release. A later check finding an active fire task ends the extra interval. The fire task keeps its own command, timing and interruption rules.
- Read one initiative focus, with the usual nearest fallback. Require a credible estimated position and under-ten-second contact. Measure three animated torso rays to that estimate, all hard-screened within 8 m. Recovery needs outstanding suppression above 25, running recovery and a nonzero rate. A working opening requires a personal sight fix at most one second old, clear VIEW to the estimate, a ready in-range primary weapon, compatible assignment and the existing friendly-fire check. A projected rise earns no credit. Existing initiative may use the remaining time for an ordinary look under its own permissions. No release decision issues a shot or posture request.
- The [comparison](../../addons/main/lib/utility.sqf) values resuming at the existing quarter-drive movement and boldness terms, plus one point per additional metre of anchor gap up to ten. The opening gets 15. Recovery uses the existing suppression times `0.4 − 0.2 × boldness` term. These are experimental weights on the opening scale. A single position can support both, so take the higher value once. Ties favour resuming, then the opening. Reconsider against the same absolute cutoff. The one wake-up checks the original review by reference before asking the owner to hand back. An independent task, blocked return or engine motion may still delay travel.
- At `601fac0` the null anchor comparison rejected every controlled shared return. The personal edge had a second problem. The first pilot passed over all three follower lanes. In a calibration lane a centreline muzzle-height estimate was blocked despite a clear view and three-point screen. Across three nearby leader controls, nine rounds still linked while screening the recipient after ordinary release. At `a681ac6` the shared return uses SQF object equality including the null case and the opening credits observation. Firing and initiative still check their own permissions. At `7094277` positive remote-control evidence on a leader or movement anchor also excludes extra time. The curator control test supplies the module ownership marker. No human Zeus session was run.

## Measurements

The [benchmark](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_reassessment.sqf) runs the same scenario declaration on both sides. The mission vetoes grants for the other role only and keeps that veto through later orders. All playback builds use full detail. Neither the parent nor release contains this grant function. No other code path is switched off by the veto.

**Staged controls.** Three lanes more than 3 km apart, one soldier per lane and a stationary passive opponent. The follower's group leader is offset from the wall and cannot walk or fire. The shared route control uses the acting leader alone. The fixture supplies duty history and an accelerated deadline at a STOP. Arma controls sight and ammunition. The opponent is in BLUE. This comparison cannot test incoming hits prevented. A real wall appears after acquisition. The blind cases start at nominal suppression 65. The edge cases start at 10 with recent pressure. No firing task is injected. All assignments stay in the denominator for 35 seconds. Measure suppression at ten seconds, first displacement over 3 m, cumulative open time, personal sight, impacts, and gain toward the northern route. Follower gain in this scene is geometric only. The duty is to rejoin a stationary leader.

**Squad encounters.** Each row is one twelve-rifleman squad on an editable MOVE. Three opponents initially stand 120 m north. Use the higher barriers without damage. With damage, lower four barriers and add a fresh wave of three at 38 seconds including a flanking Move. In the pilot, opponents could all die before a follower reached the deadline. Keep ordinary smoke, no supplied knowledge, fleeing disabled. Track the original squad for 100 s, then give a living subordinate a personal Move east, preferring a cover holder. Edit the route west at 110 s, remove the opposition at 116 s and check plans and progress through 145 s. The private recipient, current leader and opportunities can differ between runs. A matching plan at cutoff and travel toward that plan are separate outcomes.

- Poll at about 0.2 s. Observation time counts live actors with a live opponent. Open means three unobstructed torso rays to at least one living opponent. Fully screened means the placed walls were first on all three rays from each living opponent. A joint view needs a personal fix within 2 m, clear eye or aim VIEW and screening of that opponent at one poll. Credit sampled suppression drops under full screening, a gross recovery measure. Renewed pressure can offset them. Use endpoint levels too in the controlled cases.
- A primary round links once to an opposing HitPart. A screened link must have the recipient screened at shot issue. A contributor needs a link. A repeat trip is a new claim within 20 s of a release after displacement over 3 m. It does not require another incoming pass or a successful landing. The first 100 s of squad observations use durations clipped at 100 s. Events, decision counts, casualties, dispersion and progress stop at the first poll at or after that boundary. Rejection counts and timing come from the `[expiry]` records before the orders. Claims can survive past the observation window.
- First offers count calls with an intact review for the tested role. `caps` counts actual releases logged by the maximum rule. Some grants or refused releases are still open. Some caps never had review evidence. Neither number is the denominator of the other. Costs use `diag_tickTime` around the decision only and exclude the general duty checks and observer.

## Parent comparison

Initial local calibrations `ab1-1fb4bbc28eec` and `ab1-d684742000a5` exposed the shared-anchor and muzzle issues at `601fac0`. Local pilot `ab1-1a981416b438` verified that both roles could get a grant after revision. These changing-fixture checks are excluded from the estimates.

Run `ab1-df73d2986c10` compared `b1d5b96` and `a681ac6` with the clean benchmark checkout `b9c5f17`. Four repeats, 64 rows per side, no exclusions. The candidate includes both roles, isolated in the mission. All elapsed times below are seconds. Report per-row means for time, suppression and distance, totals for events. Keep the 35 s controls separate from the squad fights.

### Controlled opportunities

Each cell contains 12 assignments per build across four missions, parent → candidate. Every actor eventually displaced over 3 m. The later open column uses the portion of the same mission window from +10 to +35. This is still a finite window. The two builds have different amounts of travel time after release.

| Role and scene | Grants | Open 0–35 | Open 10–35 | Joint sight | All links | Screened links | Gain, m |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Follower recovering | 12 | 29.17 → 16.85 | 23.09 → 16.85 | 0.15 → 0.05 | 253 → 109 | 0 → 0 | 6.14 → 2.38 |
| Leader recovering | 12 | 22.04 → 14.34 | 18.83 → 14.34 | 0.02 → 0 | 90 → 59 | 0 → 0 | 21.34 → −10.80 |
| Follower at edge | 11 | 29.84 → 30.40 | 24.10 → 24.33 | 0.65 → 0.67 | 207 → 243 | 11 → 7 | 10.75 → 7.45 |
| Leader at edge | 10 | 28.76 → 26.47 | 24.93 → 24.80 | 1.82 → 4.28 | 230 → 246 | 26 → 44 | 44.26 → 38.93 |

**Lower suppression accompanied fewer linked shots.** Followers crossed 3 m at 3.28 → 13.18 and leaders at 5.62 → 13.86. Their suppression at crossing fell 61.00 → 48.25 and 58.17 → 48.17. Some of this reflects crossing later. At the common ten-second mark the differences were smaller, 55.83 → 52.00 and 54.83 → 52.50. By 35 s the levels were 38.25 → 32.08 and 35.25 → 32.00. Suppression was lower at all three measurements in each repeat for both roles. Across both roles, 148 primary shots were recorded while extra time was active, without any screened link or joint sight. The observer did not record projectile strikes on the wall. Sight time fell from 29.23 to 15.80 per follower and 21.96 to 14.27 per leader. Leaders lost ground relative to the parent in all four repeats.

Three parent leaders in recovery repeat 3 had no settled STOP at measurement and no measured release. Retain them in the assignment table. In the three matched repeats with settled starts, leaders had 22.86 → 14.42 open seconds, suppression 55.00 → 52.44 at ten seconds, 7.89 → 4.11 links per actor and 23.61 → −13.70 m gain. The direction survives this check.

**Only the staged leader edge showed more screened participation.** Nine of twelve candidate leaders linked a screened shot during extra time, 32 links in 85 primary shots. The total number of leaders linking at least once screened through 35 s fell from twelve to eleven. Joint sight improved in all four repeats and the total number of screened links improved in three, tying in one. All ten grants ended on a later reassessment, four for loss of screening, three for a changed comparison and three during an active fire task. Existing engagement took precedence. Followers linked seven times in 42 extra-time shots, from five actors. All eleven grants ended on lost screening. At initial placement only nine parent and eight candidate follower openings screened the actual opponent, before the final settling interval. An estimated screen at decision can also differ from the one measured from the opponent's eye.

### Longer squad encounters

Four fights per side in each row. The open column is total soldier-seconds per mission. Links and hits count outgoing and incoming impacts. Contributors are distinct shooters with a link within each mission, summed over missions. Gain and gap sum over survivors in each mission and are then averaged. Deaths are friendly / opposing soldiers summed at 100 s.

| Role eligible | First checks / grants | Open | Claims / repeat trips | Links / hits | Contributors | Gain / gap, m | Deaths |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Followers | 29 / 3 | 417 → 358 | 160/52 → 155/43 | 43/212 → 85/175 | 20 → 26 | 122/257 → 116/319 | 0/0 → 0/0 |
| Leaders | 8 / 2 | 387 → 368 | 165/61 → 163/41 | 81/107 → 61/179 | 32 → 21 | 152/407 → 143/275 | 0/0 → 0/0 |
| Followers, damage | 0 / 0 | 326 → 325 | 90/18 → 107/17 | 73/14 → 61/44 | 30 → 22 | 1121/507 → 396/232 | 0/24 → 14/18 |
| Leaders, damage | 2 / 1 | 294 → 373 | 64/15 → 88/20 | 63/27 → 59/33 | 33 → 32 | 1093/409 → 789/306 | 7/22 → 11/18 |

**Scarce intervention.** Across 16 candidate fights only five had a grant. Six grants accounted for 45.5 sampled seconds, 30 gross suppression points lost under all screens, zero joint sight and zero primary shots. All six started for recovery. In the damage case suppression rose from 40 at the decision to 46 and was still 41 at the last recheck. A gross drop cannot establish net improvement. Only eight of 39 first checks reached scoring. Thirteen lacked a safe hand-back, ten had uncertain contact, five no focus, two an existing release reason and one insufficient screening. Two scored choices resumed. There were 52 decisions including rechecks, about 7 ms total measured time at coarse clock resolution. This cost omits the duty checks on other holds.

In the follower test, the first two undamaged candidate squads already gave less exposure without any grant. The two with grants had 419 and 362 open seconds against 470 and 369. The mean leader advance in the leader test fell 26.10 → 5.23 m, with leader exposure increasing 25.60 → 35.93. The two candidate leaders that did get extra time gained 33.61 and 1.67 m. A held leader can also delay several subordinates at once. Neither role shows a reliable squad benefit from the raw averages.

The damage scenarios put one opponent on a flanking Move in every fight. Initial squad survival and how long the opposition remained alive differed. Observed soldier-seconds were 621 → 720 in the follower test and 530 → 659 for leaders. Most notably, the follower death difference occurred without a single first check. Keep those casualties in the record without attributing them to extra shelter.

**Orders and physical follow-through.** In undamaged fights all eight candidate recipients and all eight candidate leaders had the right final plan, against six and eight respectively on the parent. All eight candidate recipients advanced over 10 m toward the point. One candidate leader in follower repeat 3 ended 1.50 m farther from the edit. A parent leader also went backwards. One candidate follower scenario and one leader scenario ended with one and two STOPs respectively, versus none on the parent. A final command alone cannot establish the issuer, age or whether anybody was stranded.

With damage, six of eight candidate recipients had the intended plan versus eight on the parent. Neither miss had a living squad leader observed at 100 s. Both involved a personal Move to a held soldier and no later group turn. The recipient gained 19.77 m in the fight without a grant and lost 12.56 m in the fight with an earlier leader grant. All six observed candidate turns and all eight parent turns ended with the right plan. Deaths, leadership and the recipient can change. These order misses remain unresolved. The isolated ownership tests below answer a narrower question.

### Variation and replay

[Selected evidence](../benchmarks/cover_reassessment/index.json) includes both original bundles. The analyzer validated 348/348 metrics with matching same-build evidence, measurable outcomes on both sides and no excluded bundles. Check availability per metric, including the setup and leadership misses above. Run `ab1-c0b9116ab736` used three repeats on the same parent for 48 rows per side. Both comparisons used the identical clean benchmark tree at `b9c5f17`, mission source SHA-256 beginning `c08043d2f1ea`. Parent and candidate mounted mod and main PBO prefixes respectively were `672aba35537f` / `1e498b1ee3c2` and `15d6a7b02522` / `3a947631cc41`. Arma 3 2.22.154089, CBA 3.20.0.261124 and HEMTT 1.22.0.

- Same-build differences in suppression at first crossing were −1.89 for followers and +0.11 for leaders. At ten seconds they were −1.22 and −0.33. The controlled recovery differences exceed those values in each role. But even on the parent alone, follower open time moved from 28.28 to 19.06 s and links from 20.56 to 10.56 per actor. Avoid crediting all lost exposure or fire to the interval.
- The leader edge on identical builds went from 2.34 to 1.53 joint seconds and 2.56 to 1.56 screened links per actor. Joint time differences by repeat ranged from −2.42 to +0.44, against +0.79 to +3.84 for the candidate. Its improvement in screened links is less clear. Open time changed by −2.63 s on identical builds, more than the candidate's decrease.
- In identical-build squad fights without damage, follower scenarios averaged 392 → 382 open seconds and 31 → 20 linked rounds per mission, leader scenarios 426 → 403 and 30 → 21. One soldier ended in STOP. In the damage scenarios there were seven more final STOP observations and two missing personal plans among living recipients. The follower scenario showed 1155 → 461 m of summed squad gain on the same build. These differences are comparable to some of the apparent effects with the intervention.

For the first two commands use the fixture checkout at `b9c5f17`. For the last two use `7094277` with master at `bfc8925`. Keep both comparisons separate. Parent work on fire timing and test fixtures also differs from master.

```sh
python3 tools/run_tests.py ab --base b1d5b96 --head a681ac6 -k bench_cover_reassessment --repeat 4 -j 12 --timeout 1500
python3 tools/run_tests.py ab --base b1d5b96 --head b1d5b96 -k bench_cover_reassessment --repeat 3 -j auto
A=docs/benchmarks/cover_reassessment
python3 tools/analyze_benchmarks.py "$A/ab1-df73d2986c10" --noise "$A/ab1-c0b9116ab736" --baseline b1d5b96
python3 tools/run_tests.py ab --base master --head . -k bench_cover_reassessment,bench_cover_hold --scenario recovery,opening,squad_sustained --repeat 2 -j 8
python3 tools/run_tests.py ab --base master --head master -k bench_cover_reassessment,bench_cover_hold --scenario recovery,opening,squad_sustained --repeat 2 -j 8
```

### Independent route replay

The coordinator replayed the [original observer](../research/probes/cover_departures/README.md) with its local `38b6c5a` additions, using the same mission bytes as that investigation. Six separate 105 s dedicated-server encounters per build, three on each barrier layout. Damage and fleeing were disabled. Each 12-person group had a northbound MOVE against three stationary riflemen. A new personal Move arrived at 62 s, the route turned west at 72 s and opponents were removed at 78 s. No role restriction in the candidate. Read each build as an independent panel. Repeats and even soldiers in a squad are not matched trajectories.

| Through 62 s | Parent, archived | Parent, fresh | Candidate |
| --- | ---: | ---: | ---: |
| Mean seconds per soldier with all three torso rays open to at least one opponent | 21.90 | 21.82 | 20.15 |
| Same-opponent screened personal sight, mean seconds | 0.77 | 1.12 | 1.18 |
| Mean northbound progress, m | 14.71 | 12.81 | 12.28 |
| Linked outgoing primary rounds, total | 120 | 134 | 121 |
| Linked incoming primary rounds, total | 149 | 158 | 146 |
| Mean seconds per mission with leader stopped under cover claim and at least three other owned STOPs last waiting for a free teammate | 6.17 | 5.29 | 11.37 |

Both parent panels used `b1d5b96`. The candidate used `a681ac6`. The initial `601fac0` replay gave no grants. A separate debug overlay had a clock logging error and was excluded. Its corrected three-mission repeat confirmed shared-route claims losing eligibility before the null-anchor correction. The main observer was unchanged. Observer digest `0c2737835ea4d10996ea65845d85c26e00f246b2812bad456abe3c539abe1370` at the original research pin. The archived higher and lower sets were `79d788f92155` and `805067bafeee`, the new parent sets `e3f39b3404d2` and `5793efd8dba5`, the corrected candidate sets `29116418e173` and `3cc96440b77a`.

Four candidate missions supplied six extensions, four leaders and two other soldiers. All six had an aligned waypoint. They spent 47.85 extra seconds behind the three measured screens. No sampled personal sight, primary shot or linked incoming hit during the extra intervals. Suppression went down in five but remained above 25 in all six. One leader went from 95 to 100 under eleven incoming near passes or impacts. In a different mission a leader's 9.76 s extension coincided with no squad shooting. At every sampled leader extension before 62 s, at least three other stopped soldiers had last logged a wait for a free teammate. This association cannot tell us how many would have moved on an earlier release. The two fresh panels each ended with all six leaders and all six private recipients on their intended plans and over 10 m closer to the respective point. No extension coincided with its actor's new order or the group edit.

### What changes under return fire?

The coordinator repeated the four controlled cases at `7094277`, with a 50 s observation window and the opposing rifleman allowed to fire at the decision. The earlier BLUE trials measure opportunities foregone against a passive opponent. This check measures incoming primary impacts too. Damage remained disabled. The controlled leader is alone. A follower has a stationary leader with firing disabled who can attract fire. These roles differ in geometry and duties. Each row is three missions of three actors per build. The [archived comparison and same-build control](../benchmarks/cover_reassessment_opposed/index.json) cover all 188 metrics, with no excluded runs.

| Parent → guarded | Suppression at first 3 m, mean | Incoming hits first 10 s | Incoming hits over 50 s | Outgoing linked rounds over 50 s | Screened outgoing links |
| --- | ---: | ---: | ---: | ---: | ---: |
| Leader behind wall | 60.44 → 48.44 | 20 → 0 | 42 → 25 | 7 → 0 | 0 → 0 |
| Follower behind wall | 60.33 → 48.78 | 16 → 0 | 26 → 33 | 12 → 7 | 0 → 6 |
| Leader at opening | 11.22 → 10.78 | 9 → 7 | 26 → 23 | 19 → 26 | 17 → 24 |
| Follower at opening | 6.33 → 5.89 | 3 → 15 | 17 → 39 | 22 → 6 | 9 → 3 |

All 18 solid-wall assignments per side had an initial sighting before the wall appeared, plus a settled STOP and a screen at setup. Every candidate crossed 3 m. Leaders crossed at 13.70 s on average against 3.76 s on the parent, followers at 13.24 against 3.89. The suppression advantage at crossing held in all six mission pairs. Same-build differences were under one point in both roles. By 50 s the leader advantage in incoming hits held in all three pairs, while the follower reduction had reversed. The identical-build totals moved 45 → 49 and 25 → 23 respectively. Seven candidate followers finished in STOP versus one parent. Each of those seven had released around 10 s, crossed 3 m and claimed another trip. One later hold earned its own interval. The first grants had ended. The exact cause of each later STOP remains uncertain. Both roles lost opportunities to respond in these controls.

The opening starts were less consistent. Only six leader and two follower pairs matched on all three preconditions. Keep the full rows above. In the six matched leader pairs protected sight averaged 4.49 → 3.52 s. In the two follower pairs it was 10.47 → 0.42 s. Identical builds yielded 14 → 20 and 0 → 61 screened links. There is no robust opening advantage against opposition in this sample. Hit counts with damage disabled do not measure survival.

Replay from a disposable checkout of `7094277`. Apply the [controlled mission delta](../benchmarks/cover_reassessment_opposed/fixture.diff) with `git apply --unidiff-zero`. This only changes the benchmark. The resulting SQF SHA-256 is `c5019835527a7965f6adf712428cf3765fb83007b0a75eb0aa4e8d18a86e2f5e`. Run `python3 tools/run_tests.py ab --base b1d5b96 --head 7094277 -k cover_reassessment --scenario opposed_ --repeat 3 -j 6`, repeating with `--head b1d5b96` for same-build variation. The extra hit and link columns use event time, with the early window ending at ten seconds, and late counts beginning at 35 s. The original observer still owns all screening and assignment checks.

## Separate release check

`ab1-45c712948431` and `ab1-1dc60d4893ca` used master `bfc8925` and the clean working build at `7094277` for the former, master twice for the latter. The A/A checkout was marked dirty during documentation work. Both used the same mission digest `eef883a2ef3b`. Release and experiment mounted mod and main PBO prefixes were `cb8c138fd9da` / `c38e7775d306` and `bbb1a387ca13` / `8fd7c1d42aa4`. All 171 metrics had matching A/A evidence, 32 rows per side per run and no exclusions. These are diagnostic comparisons, retained locally in the runner's output.

- All eight sustained-fire control actors per arm and run held, rejoined and finished out of STOP. In the staged recovery cases, six per arm and role, suppression at 3 m fell 61.50 → 48.50 for followers and 59.00 → 48.50 for leaders, versus same-build changes of −0.50 and +1.00. Follower links fell 122 → 37 and leader links 59 → 45. Same-build follower links rose 103 → 125 and leader links 40 → 56.
- Leader edge links with a screen rose 13 → 40, compared with 13 → 18 in A/A. Three of six release leaders missed the settled STOP, as did three on the second A/A side. The small unbalanced sample limits this comparison. At the follower edge, screened links fell 5 → 2 against 3 → 2 in A/A.

## Verification and handoff

The final experimental binary is fixed at `7094277386aee76185eaa18f80fca771bbacf042`. PBO SHA-256 `8fd7c1d42aa46dc74c8117f7fb223bb758ee6215247c795cb234f6be9d53fa94`. The primary benchmark predates only the extra control veto in gameplay. There is no change to the control surface or advertised version. Both individual roles are enabled in this experimental binary.

- HEMTT check and build without binarisation, harness self-test and 55 analyzer tests passed. The archived primary comparison reproduced the original analysis byte for byte. The [focused regression](../../tools/test_harness/bcombat_test.VR/tests/test_cover_reassessment.sqf) and [fixture](../../tools/test_harness/bcombat_test.VR/tests/expiry_fixture.sqf) passed 10/10 fresh copies on the final version in `9eb6f1d7`. An earlier fixture also passed ten copies in `6c91a67e`. The cases use accelerated clocks and supplied launch histories. They cover a later Move, route edit, deletion, observed edit and reversal, repeated calls, a later PATH lock and unlock, expiry bounds, an intervening claim and guard changes. Actual player, Zeus, hosted multiplayer and joining-in-progress checks remain open.
- First full dedicated-server plus HC run `bc65221c` passed **81/83**, zero skips or harness script diagnostics. In [test_attack_cover](../../tools/test_harness/bcombat_test.VR/tests/test_attack_cover.sqf) K1 the explicit request issued `moveTo`, gave it again and timed out 20.9 m away, then logged `doFollow anchor` for `move ended`. There was no incoming claim or established hold to reassess. In isolation run `27b2b971` passed 2/3 with another K1 failure at 26.6 m. Similar [failures on the parent and release](fire_pause_ownership.md#integrated-checks) predate this experiment.
- [HC locality](../../tools/test_harness/bcombat_test.VR/tests/test_hc_locality.sqf) failed the existing edge fixture's physical stride check before transfer. After three seconds the log showed 0 m, `issued=true`, the peek task active, owned STOP, MOVE and PATH enabled, forced speed −1 and physical speed zero. The HC still reported a clean handoff. The fixture supplies a Halt with 60 s remaining, outside this experiment. [Earlier independent checks](cover_test_reliability.md) also missed edge strides. The new transfer used a separate site at [650,4800], over 3.7 km from the edge site at [1060,1050]. It restored the three modified settings and deleted the groups and wall but inserted a delay and simulation work between older checks. At `a78cb4c` the expiry transfer runs after the original locality cases, leaving their sequence and checks unchanged. This removes an avoidable interaction without identifying the cause.
- Isolated run `1f7f62ff` with the revised fixture order passed 2/2 copies of `test_hc_locality`, no script diagnostics. Both edge actors moved 0.241 m at the qualifying poll. Both expiry actors transferred under the `screened recovery` decision. The receiving HC reported no inherited review or claim. After transfer back, both had the new MOVE plan at +10.5 s, with 33.77 and 45.28 m remaining from about 51 m at setup. This tests a fresh order after transfer. It does not establish transfer of a pre-existing mission order.
- Full dedicated-server and HC rerun `fc9426ca` on the reordered fixtures passed **83/83** in 235.4 s, no skips or harness script diagnostics. The harness allowlists the usual pre-mission Linux `a3_characters_f` notice. The existing ATTACK and edge checks both passed this time. The edge stride was 0.241 m. The HC again received no stale expiry authority. At +11.70 s the actor had the new plan and 48.80 m left. Passing reruns do not erase the two earlier misses.

```sh
hemtt check && hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 tools/test_analyze_benchmarks.py
python3 tools/run_tests.py --no-build -k test_cover_reassessment --repeat 10 --timeout 500
python3 tools/run_tests.py --hc --no-build -j 1 -k hc_locality --repeat 2 --timeout 500
python3 tools/run_tests.py --hc -j auto
```

### Turn under fire

In the coordinator's guarded headless observation mission, two waypoint edits came during the leader's extra interval and two during a follower's. All four observations tracked the leader's plan and travel. With damage disabled and sustained opposition through 90 s, all four original grants ended within about two seconds of the edit. Each new point appeared in the leader's plan at a poll. Two leaders gained over 3 m at some point. None finished over 3 m closer at cutoff. Continued pressure and new cover activity were present. This cue lacks a parent comparison. The experiment does not establish a regression, and rapid relinquishment of the old hold does not guarantee useful movement.

Keep this as a human playtest priority alongside leader-induced delays to teammates, fire into a solid wall, re-entering STOP after moving out and the cost to a follower of losing an opening. Compare a personal withdrawal with moving the group's waypoint. Follow the next actual journey through renewed pressure and compare against the parent on the same mission. Reject a new lost order or stuck override. A short reduction in hits alone cannot settle the trade.


### Decision

The coordinator cleared both roles on `codex/cover_reassessment` for **diagnostic human playtesting only**. The controlled short-term reduction in incoming hits and lower suppression justify seeing the trade in play. The small number of natural opportunities, lost fire, mixed longer-term costs and unresolved order outcomes preclude a gameplay recommendation. Compare the fixed PBO above with `b1d5b96`. No human playtest, merge, release or change to the roadmap or workpad occurred here.

## The sweep's own length

24 December 2026 · `claude/sweep_and_routes` · merged in `9ce69fa`

**Problem, measured.** A soldier is visited every 3 s *plus the time the sweep takes*. The rule refused a first check more than 3 s after the cap, so the length of the sweep alone refused some. In 24 against 24, 6 of 59 first checks at 30 frames a second and 4 of 77 at 60 were refused that way ([the sweep's length](../research/maintenance_sweep.md)). Such a soldier gives up his cover without the comparison this plan is about.

**Change.** The first check may come 1.5 s later still (`bcombat_cover_reassessment_sweep`). The longest of 1437 sweeps took 1.49 s. The extra interval ends ten seconds after the original cap as before, so a later look lends nobody more time. A check that comes later than that, for example after a pause in the scheduler, is still refused.

**Check.** The cutoff case in `expiry_fixture.sqf`: 4.4 s after the cap he gets the comparison, 4.51 s after it he does not. The first of these fails on master.

**In fights.** Broken ground, 24 against 24, four missions a build and cap at the same moment (`ab1-a543965e4701` at 30, `ab1-cee4532534f1` at 60): 1 of 38 first checks was refused because of the pace on master, none of 26 on the branch. That is too rare to show in fights. The gain is what arithmetic and the test say: 12% of the first checks at 30 frames a second and 5% at 60.
