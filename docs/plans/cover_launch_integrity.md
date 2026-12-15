# Protect orders through the first cover movement

[Cover launch](../decision_roadmap.md#cover-launch) · 15 December 2026 · `codex/cover_launch_revision`

**Held for coordinator review.** The movement study superseded the original playtest recommendation. Uninterrupted ATTACK travel is still a separate decision. The waypoint record below describes the fixed parent. See the [cooldown correction](#cooldown-correction) for the separate follow-up.

## Cooldown correction

**Scope and plan, 15 December 2026.** `codex/cover_launch_cooldown` starts at `7bde7bf`. Master `2c6a12f` differs from `8098148` only under research and the workpad. Keep both launch checks. No change to routes, utility, selection, hop policy, ATTACK travel or settings. The [writer audit](#current-writers-and-readers-at-3ffd508) still holds. Losing 16 wall and 16 smoke opportunities after a veto motivates the change. This comparison alone cannot tell whether the soldier was doing something better.

**Decision.** Keep the one-second charge for a ready search and the independent smoke budget. Dispatch supplies an absolute deadline to the task. Store it in the normalized launch arguments, with an explicit issued state even for uncharged contact, halt and raw moves. Consume it on the live handle in the unscheduled final claim shared by native issue and accepted hops. No fallible hop checks remain there. A rejected hop leaves the first issue to the fallback. Snap, reissue and handoff do not acquire movement again. Task clearance or locality loss discards pending state. A timestamp cannot identify a task. Refunding it could erase a later writer or restore an obsolete cooldown.

Continue on a live contact move uses adoption time plus ten. Defer it for a pending walk, publish immediately for an issued walk. Keep normal held options, explicit requests, hits, smoke fallback, queued statistics and reservation handling. Guard the separate ATTACK failure write with the current handle and locality. Preserve its replacement deadline and existing one-shot retry. No reconsideration on a timer after a launch veto.

**What could disprove this.** Exercise the [original matrix](#smallest-correction-to-try-separately) on the parent and correction. Look for a changed successful deadline, lost probe budget, extra issue, preempted writer, leaked STOP or revived task after transfer. Compare true search, dispatch, control, travel and sustained protection on fresh cues inside and outside one second, at nine seconds and after expiry. With ordinary responses permitted, repeat moderate pressure with and without recurring interference. Count displaced activity, shots, response times, refusals and shelter. Turn the route again after a renewed detour, including an isolated leader. A later lost order or a useful action repeatedly cut short warrants a separate assessment before broadening this change.

Verify with the [testing workflow](../../.agents/skills/bcombat-testing/SKILL.md), repeated regressions and identical fixtures against the parent and master. Check both comparison orders and same-build noise for variable results. Archive decisive evidence selectively. Leave human checks, acceptance and integration open.

## Waypoint revision

**Handoff.** Review `3ffd508` with the independent ATTACK results before selecting a playtest build. Keep the late-order protection. Yield when the same eligible plan gains or loses its active MOVE match, or a still-matching point would now need a different return. No new movement command. No changes to later travel, recovery or cooldowns.

- [Orders](#original-candidate-against-the-revision). Both the held guard and revision blocked 64/64 visible late conflicts. The held guard took 1/24 decisive second turns and the revision 24/24. Every one of 120 clear detours on each build launched and arrived. Both lost an equal new team Move with no change in the observed relationship.
- [Protection](#what-the-extra-return-check-costs). With imposed joins and splits the extra check cost 128/128 protected detours against alignment alone and prevented 64 lost orders. In two-person groups reacting to separate cues, it declined 5/64 leader moves. All five leaders remained exposed. Their partners obtained shelter. Different partner actions on the other build prevent an exact attribution.
- [Second reaction](#a-second-incoming-reaction-after-refusal). Nine seconds after admission, the timestamp left by refused launches still suppressed 16 wall and 16 smoke opportunities that untouched soldiers took. The [separate proposal](#separate-proposal-for-coordinator-review) defers the long charge until first issue. No change in this branch.
- [Live fights](#repeating-the-flagged-live-scenarios). Progress was mixed. At LIMITED speed, soldiers strayed farther from their formation slots than on the original guard. Heavy ATTACK progress was lower against master. Neither comparison isolates a cause.
- [Automated checks](#final-verification) passed. [Human play](#proposed-combined-playtest) is outstanding. These deliberately concentrated cases do not estimate how often a player will encounter the conflict.

### Diagnosis and scope

Origin confirmed v1.26 `9ad144b`, master `8098148`, the held candidate `23b407c` and study `ab65841`. Master and v1.26 share addon tree `133bf193`. The topic merge `28a1fba` retained master's roadmap, guide and tools and matched the candidate's addon tree `2895c13c` and mission files.

Replayed the [shortest challenge](../research/probes/movement_authority/README.md#shortest-replay-of-the-waypoint-failure) in a fresh, clean `ab65841` worktree on Linux 2.22.154089, one worker, default quiet observer. In dedicated missions `0f2ec2cd5d` / `427e2fea27` then `fa69696e45` / `a00e5bfd2f` (release first then reversed), edit, deletion with successor and explicit advancement all reached native issue in the edit frame with the old plan. All six actors per build started east. After another edit, v1.26 took the turn **6/6** (74–84 m west) and the candidate **0/6** (73–81 m north). On a matching team Move, **0/2** vs **2/2** kept the private point. Both kept 2/2 individual points. The candidate already refused both settled edits and turned. These are imposed timing windows, with several cases per mission.

The candidate defers its claim until first issue, correctly leaving new Stops and Moves visible. But `order_intact` still accepts the old planned point when the waypoint has already moved. `leads_waypoint_move` then reads the new objective. The task saves the old point as private and eventually issues `doMove` there. Taking the return decision earlier loses the team case. Unconditional follow, replay and an issuer inferred from events or follower counts have [counterexamples](../research/movement_authority.md#same-point-different-obligations). A fixed wait costs responsiveness and has no reliable end condition.

### Proposed change and falsification

First turn the decisive failures into VR regressions on the held source. Pin the exact frame at the unscheduled issue boundary in tests. Retain scheduled comparisons. Separate mechanical extraction from changed permissions.

After preemption cleanup, capture the active MOVE relationship alongside the order and existing STOP. Compare at final issue for a local unit and group, the same AI-led MOVE with both formation parents self, LEADER PLANNED and no owned STOP. Decline if identical planned XY gained or lost a match (strictly under 0.1 m). Do not veto index or radius alone. Preserve the separate formation refresh tolerance and normal hand-back. Use the existing executor before ordinary travel, ATTACK `moveTo`, whole and opening hops or native fallback.

Reject stale starts, lost obligations that abstaining preserves, needless suppression of steady controls, bypassed permissions or leaked ownership. Keep utility, the follower veto, hop geometry, travel, recovery and release rules. Measure first commands, actual movement, subsequent turns or private points, all members' commands and parents, refusals, cleanup and lost opportunities. Run all three tiers, ten focused repeats, controlled and same-build comparisons and the full master A/B. Investigate the [post-veto search](../research/movement_authority.md#through-the-real-dispatcher) separately. Leave ATTACK attribution to the independent study.

### Regression before the change

The quiet replay's two extra disposable checks ran as `0dc83e2c19` (walk) and `d423d3ab68` (forward). All six missions and the rejection checks passed the study audit. Both arms of the walk panel reached the original comparison with matching flags in 13/14 pairs. Agreement with the untouched direction and roster improved from 5 to 12 of 14 overall, at a cost of eight starts. In the forward panel it improved from 10 to 12 of 14, with 12 comparable pairs. Every actual start in that panel was a hop. The injected rule in those two probes is the older, wider check. Equal team orders and sibling splits still escaped. The separate HC replay `5ae8a13d00`, `703886c044`, `1174914e9e`, `70c102aa41` passed the audit and also gave 6/6 vs 0/6. Another session's A/B overlapped this HC batch.

The [new VR test](../../tools/test_harness/bcombat_test.VR/tests/test_cover_launch_waypoints.sqf) edits both groups on entry to the final unscheduled check. Only one group receives a fixed spot via real dispatch. The [shared fixture](../../tools/test_harness/bcombat_test.VR/tests/cover_waypoint_helpers.sqf) observes native travel and the first animated stride independently. It compares the intended later plan, over 10 m physical progress after the second edit and each member's final command and two formation parents. Refusals must be clean before reservation expiry. The [benchmark](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_waypoint.sqf) instead edits on return from the scheduled probe, or independently on the next frame.

With the held PBO `264bf29b…3230`, dedicated pilot `0bc3f9c7` and both copies of `f6eea2c7` (also [on HC](../../tools/test_harness/bcombat_test.VR/tests/test_hc_cover_launch.sqf)) failed as intended with no script errors. In each 27-pair panel the 14 alignment changes all started, ten actors missed their later objective and an eleventh kept the team point but split the group. Both interrupted forward hops started then aborted. The private point matched either way. All eleven clear controls started and took the later turn. The settled and out-of-area HOLD cases already yielded. With two extra cases in `b4f49f21`, the 5 cm edit retained the route but the 15 cm edit replayed the old point.

A further HC replay on the same untouched checkout ran alone after waiting for the other workers to finish (`124f9266ed`, `34816be98e`, `17f699edd6`, `99dec33b94`). All four passed the pinned audit and challenge. All 12 immediate edit, replacement and advancement offers reached issue in the edit frame with the old plan. Release turned 6/6, gaining 74–77 m west. The candidate replayed the point 6/6, gaining 75–80 m north. The opposite team result also repeated.

### Implementation

`860b347` added the failing test and first paired comparison. `e0d93ef` extracted the waypoint observation. On that extraction `80a13770` passed the older launch, refresh and shared-route tests. All 29 new cases matched `b4f49f21` on first method, frame offset, return, later outcome, roster and cleanup. The regression still failed.

In `4f3760e`, [task admission](../../addons/main/lib/task.sqf) requires group locality before preemption. After cleanup it stores order, STOP ownership and alignment in slots 4–6. Slot 3 retains the halt epoch. The [observation](../../addons/main/lib/predicates.sqf) compares the planned XY with the active MOVE. A missing waypoint is a non-match. An ineligible plan supplies no observation. Both formation parents must be self.

Startup and issue require local unit and group. Unit loss belongs to the Local handler. A local task in a remote group uses normal refusal cleanup. Only the unscheduled issue call compares the relationship. One bounds-checked [waypoint read](../../addons/main/lib/movement.sqf) serves area, alignment and return. Ordinary order and area checks win first. A match flip at identical XY logs `waypoint alignment changed` before the claim, travel overrides or stride. Any surviving STOP stays with its existing owner.

### A counterexample with no waypoint edit during launch

Stopping all other members while a leader's launch was pending still lost a subsequent turn. In `ab1-1aa080fea7b2` (full master vs `4453f6d`) the release rejoined and turned. Both the original guard and alignment alone replayed the point in all eight copies each in `ab1-182e853609ef` and `ab1-c595165d55ae`. The [study](../research/movement_authority.md#test-of-a-narrow-veto) also recorded this case. An independent `ab1-0e800f1aa4bf` (master vs `1b5a9fc`, four repeats of seven roles) confirmed **4/4 vs 0/4**. Both lost the equal new team order 4/4. Alignment alone matched all 20 other roles.

The leader's command, parents, plan and waypoint still agreed. Only the return choice had changed. Before touching the addon again, test a veto if the **existing** return choice flips on the same, still-aligned nonzero point. Challenge loss and gain of followers against both a route and a private point. Include one remaining follower, a partner going to cover, a new equal order and an unaligned point. Require a demonstrated loss in each direction and quantify lost shelter. No veto for a mere change of membership that leaves the return choice intact. Never use the earlier choice to force a return.

### Result of the second experiment

The expanded [VR panel](../../tools/test_harness/bcombat_test.VR/tests/test_cover_launch_waypoints.sqf) failed on both owners before the change (`10db19e1` with 35 pairs, then `a138757b` with 36). The alignment-only leader missed the turn if the last follower stopped or took cover. It lost the private point and split the group if followers rejoined. Three other cases with a real change of return method already succeeded.

- `ab1-d2ff7ef04642`, master vs `1b5a9fc`, fixture `6cf8b51`, two repeats. When the others stopped, the release kept 2/2 routes but lost both team points. When they rejoined, it lost both routes and kept both private points, splitting the team. Alignment alone gave the opposite actor results. Both builds screened 12/12 real incoming reactions.
- `ab1-75f3638528bb`, same builds, `10e7200`, four repeats. Give both members cover requests in one frame, in either order. On both builds the follower left before the leader issued and the leader missed the later edit 8/8 times.
- **Retain the second invalidation** in `d5fae1d`. The observation adds the existing shared-route test as a Boolean. A still-aligned nonzero point switching return method logs `waypoint return changed`. Alignment takes priority. This affects only a pending request. After pause cleanup the live plan still determines how a successful detour ends.
- `ab1-9c90c3b0b927`, `1b5a9fc` vs `d5fae1d`, fixture `321f305`, three repeats. Of 24 extra refusals in 27 fixed pairs, 15 improved later results including roster. On actual incoming choices, obedience improved 20/27 → 27/27 and sustained screening fell 27/27 → 11/27. Imposed joins and splits cost twelve protections, an equal new personal Move cost three. The remaining difference was one of six two-person simultaneous reactions. There the partner never issued on the other build. Its one missed turn occurred in a different lane. Keep this pilot separate from the final counts.

### Test controls and calibration

- [Launch](../../tools/test_harness/bcombat_test.VR/tests/test_cover_launch.sqf) simulates player leadership, late Move or Stop, takeover, a free follower and promotion. It changes waypoint type inside preemption cleanup and restores MOVE before the next script runs. An earlier snapshot would miss both changes.
- Pilot `0a0568f1` failed to get two simultaneous eligible attackers. Use the same actor twice, first with a late COVER lock and then without. All three pilots in `9f1afb81` issued `moveTo` and gained 3.13–3.52 m east.
- [Transfer](../../tools/test_harness/bcombat_test.VR/tests/test_hc_locality.sqf) checks both actors' progress on the new owner. In ten natural Local returns unit ownership preceded group ownership but the unit was also ineligible. The controlled callback now runs normal unit setup while the group is still remote if needed. Eligible admission was refused in `153752c3`.
- `ab1-48a67f280cf9` (clean `860b347`, master vs held, 37 pairs per build). Eight scheduled objective cases fell from 7/8 to 2/8 matches including roster. Independent next-frame edits gave 3/8 on each. All eight unchanged controls passed.
- `ab1-d5ec8c952a9f` (dirty `4f3760e`, new reaction fixture) first measured a lost response. `ab1-c6305e822480` and `ab1-d3be237162aa` (dirty `aaa6d99`, wall fixture) compared held vs alignment alone. A 19 m wall outside the moving 14 m search produced only 2/8 and 4/8 cover choices. At 12 m both admitted 16/16. Screening in twelve changed cases fell 9 → 0. Suppression still owned stance at +40 s, so the final panel separates travel and suppression cleanup.
- Exclude reaction results on `4453f6d` from the final counts. Smoke could block VIEW in a subsequent scenario despite an open FIRE ray. `1b5a9fc` separates the sites by 480 m and checks visibility and smoke eligibility. In `ab1-7346922075b5` (two sequential copies per build), the revised waypoint refusal cost both cover tasks and both smoke releases at nine seconds. All four fresh post-expiry subjects acted.

### Final verification

Tested `3ffd508d5472958ef3d60026beced0287fd9c0f5`, including the test mission. The [production change](../../addons/main/lib/task.sqf) last moved at `d5fae1d`. Addon tree `393a975c`, mission harness tree `3e4a0ad1`. Linux dedicated server and HC, Arma 3 2.22.154089, CBA 3.20.0.261124, HEMTT 1.22.0 and Python 3.14.10. Fresh processes, shared worker scheduler. Host has 32 logical CPUs. Other benchmark work could overlap. No claim of CPU isolation.

```sh
hemtt check
hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 tools/test_analyze_benchmarks.py
python3 tools/run_tests.py --hc -j auto --save-log .hemttout/test/suite-3ffd508.rpt
python3 tools/run_tests.py --no-build --hc -k test_cover_launch,test_hc_cover_launch,test_hc_locality \
  --repeat 10 --timeout 500 --save-log .hemttout/test/ten-3ffd508.rpt
```

All three tiers passed. Analyzer tests 55/55. Full suite `bb3a7060` 69/69 on eight shards, no skips. Focused `d0aa9953` 10/10 fresh repeats of all four tests. Zero harness script errors or warnings including HC. The raw logs include the allowlisted Linux pre-init `a3_characters_f` message and engine animation notices. The transfer check actually observed an eligible unit before its group on all ten returns and refused all ten offers.

Each owner had **360/360** later plans with more than 10 m of progress in the intended direction and the control's final command and both formation parents for every member. These are 36 related cases in each of ten missions per owner. Thus each owner had 150 alignment refusals, 60 return refusals, 20 existing settled-order or HOLD refusals and 130 uninterrupted starts. All 230 refusals per owner had no first travel or replay and were clean at 1.5 s. All actors were clean at the end. The original three edits (move, replace, advance) turned 30/30 per owner, gaining 60–71 m west. Individual, team and reverse alignment cases kept the point 30/30 per owner. Small approaches after refusal include normal route motion.

All 20 whole hops across owners made 6.47–6.92 m toward the spot while running the requested forward animation above 1 m/s. The 20 opening hops made 6.50–7.84 m during that run and ultimately approached by 18.31–18.97 m. The 20 cross-stride requests walked, with zero measured first-hop progress and 6.38–7.88 m approach. The measure excludes later snaps and braking.

**ATTACK observation only.** Each repeat lost COVER after validation, then ran an unlocked control under the same native ATTACK. The lock blocked the first call and the second actually issued `moveTo` unscheduled 10/10. The test sampled at 3 m east or after eight seconds. Nine of ten had gained 3.16–3.49 m. One ended 7.19 m **west of the start**. Its task logged `dragged off by the attack`, closest 19.0 m, then 27.2 m away. No arrival claim or attribution from this test. The independent investigator owns that comparison. The only new movement-order check concerns MOVE.

### Reading the controlled comparisons

Each build pair used the same mission from `3ffd508` (SHA-256 `af3f5aaa4b04f78bfad65ace280bc0ef11aa464a5f4f4af21ff12c13737901a2`, server configuration `0d64c55dd1b3…`). The comparisons used below passed full manifest, worker, plan, table and coverage checks in the [standard analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review). The full run uses a clean working tree. Its PBO and mounted bytes equal the pin used for Git builds. Keep its label separate. No pooling across fixture revisions. Run IDs and SHA-256 prefixes identify the inputs.

| Build | Role | Main PBO | Mounted mod |
| --- | --- | --- | --- |
| `8098148` | Master, v1.26 gameplay | `19c6369cca37` | `ee13274b68da` |
| `23b407c` | Original held guard | `264bf29b3c63` | `f1cdac7e56e5` |
| `1b5a9fc` | First revision, alignment alone | `742cea644f96` | `d011cc0ebbd8` |
| `3ffd508` | Both invalidations | `0226fb0c4e38` | `49d6095a3b7f` |

- [Late orders](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_launch.sqf) include a 19 m walk, an 8 m whole hop, a 19 m request with a short opening hop and a speed cap forcing native fallback. Count starts from the decision log. Independently require less than 1 m east before going more than 3 m west or remaining stopped within 1 m. A clear control must go over 3 m east.
- [Fixed routes](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_waypoint.sqf) use a 320 m objective and 15 s before another turn, then 14 s to demonstrate direction and the matching plan. Count success only with the control and every member's final command and both formation parents. Subsequent displacement alone cannot establish obedience. Both groups receive the partner's request in the two-person lanes. The capped fallback has a speed treatment on the offered actor only. A start can end before an animated stride. Delay is unmeasured on a non-start.
- [Actual incoming choices](../../tools/test_harness/bcombat_test.VR/bench/waypoint_shelter.sqf) use passive moving AI groups, one measured pass per reacting soldier, suppression 100, cover radii 40/25 m, walls 12 m away and smoke off. No forced choice. Sustained shelter means at least one continuous second with the FIRE ray blocked within the first 12 s. The second turn comes at +26 s, scoring at +40 s. Score the actor separately from the fixed group's stricter roster outcome. Stance can still belong to suppression. Record travel cleanup first, then test normal suppression release. These settings concentrate conflicts and opportunities. Neither pass frequency nor survival in ordinary play is measured.
- Match by run, repeat, scenario and trial. For the extra cost of a veto require an old start and the specified new refusal, a valid control on both sides for fixed routes, and exposure, admission and a scheduled probe on both sides for shelter. For the return check also require the same transition in attached status. For simultaneous passes also require partner exposure, admission and an observed travel or animation call in each build. Count a protection loss only when the original screened and the revision did not. Report unmatched outcomes separately. A refusal with no observed return benefit may still prevent a first step over an order. Several groups share a mission within each repeat.

#### Full comparison with master

`python3 tools/run_tests.py ab --base master --head .` on clean `3ffd508` produced `ab1-41629ff47870`. Ten workers, five build pairs, one repeat, 25 benchmarks, 131 scenarios and 473 rows per side. No exclusions. All 2,923 metric comparisons had matching coverage, 2,770 had values on both sides. Missing values include delays on refused moves, partner observations on solo tests and outcomes never reached.

- All eight late Moves or Stops started over the mission order on master. The revision started none, with no eastward displacement. Physical obedience rose from 2/4 to 4/4 on Moves and 0/4 to 4/4 on Stops. Both started and progressed on all four clear requests. Median log delay 33 ms on each.
- Later fixed-route and roster matches **28/45 → 44/45**. Both took the three decisive turns. Master started and returned by self-follow. The revision declined before issue. All fifteen clear routes launched and matched on both. The thirteen without an imposed settlement delay had median 33 ms on both. Independent next-frame edits and their controls gave 3/8 → 8/8. The equal new array Move still escaped. All 90 offered actors were clean at the end. Both builds also held and resumed by self-follow on 8/8 existing [during and after cover turns](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_route.sqf).
- In the 17 incoming choices, sustained screening fell **16/17 → 6/17**, later obedience increased **12/17 → 17/17**. The three simultaneous lanes and three unchallenged or unaligned controls retained all six starts and protections. This one repeat mixes the original guard, alignment and return change. The separate comparisons below isolate those effects.

**Same-build control.** `ab --base master --head master -j 10`. Excluded the whole of `ab1-ed8f9768534c`. The [cover hold](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_hold.sqf) start check failed on head shard 5, `squad_sustained_20s` trial 3. The subject showed ATTACK with slot error 0.0 m and failed the group or formation requirement. No fixture change. Fresh `ab1-c2430b0b82f5` passed all 131 scenarios with the identical worker plan and compatible A/A evidence on all 2,923 metrics. In the full A/B both builds held and rejoined in all 12 cover-hold trials. After cover, the mean maximum distance from the leader grew 19.1 → 26.2 m in four trials. Master against itself varied by 10.2 m.

**Live cross-check.** Use the existing advance, ATTACK and route benchmarks. Include clear and interrupted launches and `brief_excluded`, where the full comparison recorded a first visible shot during the brief opening in 4/4 vs 0/4 cases with the tested side excluded from bCombat. The full A/B had only two trials per advance or ATTACK scenario. Under normal advance, west gained 35.5 → 28.1 m in contact, then 84.1 → 101.1 m during the withdrawal window. A/A differences were −10.5 m and +10.8 m respectively. In RED without damage the share with an empty command rose by 0.435. The same-build gap was 0.370. With damage, requests per soldier fell 1.585 → 0.835 and arrivals 1.25 → 0.585. This is different from measuring arrivals given an uninterrupted ATTACK launch.

#### Repeating the flagged live scenarios

`ab1-d65d828b337f`, then reversed `ab1-f0dcea79e20a`, three repeats each. The 12 unmodified scenarios produced 108 rows per side in each run. All 48 mission-order interruptions launched on master and none on the revision. Both builds moved on 24/24 clear controls. All 48 edits during and after cover per build hit their intended phase. Both builds rejoined every time with no final leader STOP. Mean progress of the least advanced member was 65.30 → 65.36 m during and 53.96 → 55.61 m after cover. First shots in the excluded awareness case occurred in 14/24 → 12/24. The full run's complete absence on the revision did not repeat.

For the 12 trials per side per live fight, compare requests and arrivals per west soldier separately. A lower arrival count can accompany fewer requests. Six repeat differences per scenario, including two trials in each repeat.

Same-release control `ab1-33d3902376d4`, three repeats with the same six-worker assignments. All 172 metrics comparable with A/A evidence. 168 had measurements on both sides. The four unavailable contrasts were first or second opening task time in the excluded group and the two interrupted launch delays. Each A/A mean below has six trials per side. The sign count is the number of paired repeats with a lower value on the revision out of six. A/A is head minus base.

| Measurement | Master → revision | Lower on revision | A/A difference |
| --- | ---: | ---: | ---: |
| NORMAL advance under contact, m | 51.73 → 51.08 | 3 | −6.42 |
| NORMAL gain after withdrawal, m | 111.8 → 118.7 | 2 | −6.93 |
| NORMAL advance with damage, m | 54.41 → 49.33 | 4 | −10.67 |
| LIMITED advance, m | 52.27 → 44.39 | 5 | +4.98 |
| RED, no damage, share under ATTACK | 0.876 → 0.596 | 5 | +0.087 |
| RED, no damage, requests / arrivals | 0.68 / 0.54 → 0.43 / 0.32 | 5 / 4 | −0.03 / +0.03 |
| RED with damage, requests / arrivals | 0.56 / 0.46 → 0.68 / 0.47 | 2 / 3 | +0.06 / +0.25 |
| Heavy RED advance, m | 20.30 → 13.04 | 5 | +2.48 |
| Heavy RED requests / arrivals | 0.82 / 0.52 → 0.60 / 0.36 | 4 / 4 | +0.14 / +0.28 |

NORMAL advance changed direction when the builds were reversed (−13.52 m, then +12.22 m). LIMITED fell in both orders (−11.27 m and −4.50 m), while the full run favoured the revision by 10.35 m. Its stationary exposed share rose 0.108 → 0.152 in the repeats.

Heavy RED progress fell in both orders. Survivor counts went in opposite directions across runs and changed by two soldiers in the A/A. The RED no-damage cover loss fraction was available in 12/12 vs 9/12 trials, heavy RED in 10/12 vs 12/12. These are whole fights, with varying requests, threat exposure and survival. They cannot isolate uninterrupted native ATTACK travel or identify a waypoint refusal. Keep this evidence with the coordinator's independent comparison. No ATTACK travel or threshold changes here.
**LIMITED against the original guard.** To check the adverse result, repeat just this lane with `23b407c` as baseline. `ab1-b5cf82e8d332` then reversed `ab1-64efb99cb725`, each with three repeats, two trials per side per repeat. A/A `ab1-158264207484` matched all 14 metrics. Progress rose 43.14 → 47.50 m (+8.50 m, then +0.22 m). A/A rose 3.53 m. The loss against master did not repeat against the held guard. There was more spacing. Average distance from formation slot rose **7.47 → 9.23 m** in aggregate and increased in all six paired repeats, vs +0.30 m in A/A. The fraction over 20 m rose 0.052 → 0.094. Sustained screening rose 0.576 → 0.632. Check whether this separation is useful in play. The unchanged live fixture does not identify which launches were vetoed.

#### Original candidate against the revision

`ab1-75e67e58d059` then reversed `ab1-c4f26a971bfb`, four repeats each. Each run had 360 rows per build in 13 scenarios. No run excluded. Same-candidate control `ab1-9b3b152c4935`, four repeats. All 212 metrics have compatible A/A evidence, 208 have measured values on both comparison sides. Non-starts explain the other four timing metrics.

**Release control.** On the same final mission, `ab1-c56f9209c36d` ran four repeats of `route_edit,route_roles,route_returns,route_pending` on master and the original guard. Both had 124 valid controls. Including roster, agreement fell 56/124 → 40/124. Master followed the three same-frame edits 12/12 and kept the later turn in all eight split or delayed two-person cases. The guard went 0/12 and 0/8. But in the scheduled team case the release lost the personal point 4/4 and the guard retained it 4/4. Both split the team. The independent next-frame panel matched only 12/32 on each build.

| Fixed intervention | Held | Revised |
| --- | ---: | ---: |
| Stale starts over late Moves and Stops | 0/64 | 0/64 |
| Clear launches with physical progress | 32/32 | 32/32 |
| Later route or point **and roster**, all fixed waypoint cases | 178/360 | 352/360 |
| Included above, edit, deletion with successor or advancement | 1/24 | 24/24 |
| Independent next-frame edits and controls | 24/64 | 64/64 |
| Clear route controls, including index or radius alone | 120/120 | 120/120 |
| New team Move with no change in visible relationships | 0/8 | 0/8 |

All 64 interruptions per build passed the physical check with zero eastward peak. All 120 clear detours started and arrived. On the 104 without a scripted settlement delay the median to first issue was 33 ms on each build. All 720 fixed waypoint actors were clean. Each repeat matched 22 or 23 of 45 on the held build and 44/45 on the revision. The A/A gave 88/180 vs 90/180 with 0/12 decisive turns on either side. The eight misses per build in the last row still split the team. A command or endpoint alone cannot protect them.

The decisive held failure occurred at same-frame issue in **23/23** starts. Each replayed the point. On the remaining edit, the ordinary order check caught up. The revision yielded 23 times for alignment and once for an already changed plan on a different trial. It gained 59–69 m west. In the scheduled benchmark a short forward request could walk. The revision recorded 3/8 genuine uninterrupted whole hops, 8/8 opening hops and 0/8 cross-stride hops. The candidate gave 0/8, 7/8 and 0/8. All reached the spot. The tighter VR controls above separately require a real animated run.

**Cost among comparable requests.** There were 152 intended alignment changes, including earlier independent edits. The ordinary vetoes just described exclude two pairs from the incremental count. Of 150 held launches with an additional alignment veto, 133 preserved a result otherwise lost. Eight private points already survived. Nine earlier hops ended before arrival but still returned correctly. Of 64 additional return vetoes, 40 improved the result. In total, **173 improvements in 214 comparable refusals**, with 41 showing no later advantage. The original reached the spot in 205/214. These are supplied spots.

**Actual screening.** In `route_shelter` both builds chose cover on all 48 changed offers. The held build refused two edits by the ordinary check. On the 46 remaining pairs, sustained protection fell **33/46 → 0/46**, later actor agreement rose **28/46 → 46/46**. Twelve held starts logged movement without reaching either the native call or the observed hop animation. None of those twelve screened. In 17 of the 33 cases that lost protection the actor gained later obedience. In the other 16 the actor already succeeded. Eight of those sixteen still benefited as a team. On all eight team orders both siblings ended under member 1 on the held build and under the lead actor on the revision. The 16 steady and appended routes retained screening and obedience. The next comparison isolates the additional cost of the return check.

#### What the extra return check costs

Compare **alignment alone** `1b5a9fc` with **both checks** `3ffd508` on the same final mission. `ab1-6795d08afda2` then `ab1-a8a4a20e1b39` with the builds reversed, eight repeats each. Four workers, `route_returns,return_shelter`. Then `ab1-ef6a17df0cb3` and reversed `ab1-b4080df6d0ce` ran only `return_shelter` on fresh servers, again eight repeats each. This tests the same scenario without first running the fixed panel. In total 144 fixed-spot pairs and 288 incoming episodes per build. All 49 metrics had comparable coverage and compatible A/A evidence.

**Fixed requests.** All 144 controls met the physical and plan criteria. Including final roster, agreement improved **64/144 → 144/144**. With alignment alone all 144 started and arrived. The extra check declined 128. Of those, 80 saved a later result and 48 gave no measured improvement. The 16 unaligned personal points all started and survived. The partner logged a start in both groups of every two-person comparison. The fixed panel does not measure the partner’s stride. That includes 32 pairs with simultaneous fixed requests, 16 in each submission order. The unguarded leader replayed the old point in all 32. These tests supply a fixed destination to each soldier.

**Incoming reactions.** Each of the two soldiers in the simultaneous tests independently chooses how to respond on an ordinary MOVE. No waypoint edit, forced membership change, chosen destination or delay at launch. The same-frame cues, walls and high pressure are imposed. The later edit is the challenge. All leaders and reacting partners in the table were exposed and admitted. A choice is not an issued command.

| History | Trials per side | Extra refusals | Leaders screened | Leaders kept obligation |
| --- | ---: | ---: | ---: | ---: |
| Stop all followers of a route | 32 | 32 | 32 → 0 | 0 → 32 |
| Stop all followers of a team Move | 32 | 32 | 32 → 0 | 32 → 32 |
| Followers join a route | 32 | 32 | 32 → 0 | 32 → 32 |
| Followers join a private Move | 32 | 32 | 32 → 0 | 0 → 32 |
| New equal personal Move | 32 | 32 | 32 → 0 | 32 → 32 |
| Unaligned personal point, followers stopped | 32 | 0 | 32 → 32 | 32 → 32 |
| Two independent reactions, leader cued first | 32 | 0 | 32 → 32 | 32 → 32 |
| Two independent reactions, partner cued first | 32 | 5 | 32 → 27 | 23 → 32 |
| Two independent reactions with a third soldier | 32 | 0 | 32 → 31 | 32 → 32 |

**Imposed changes.** Gaining or losing followers cost a protected detour in **128/128** matched aligned cases. The leader had averaged 7.48 s screened over the first twelve seconds. The refusals protected 64 obligations and gave no eventual advantage in the other 64. An equal private re-order cost another 32/32 with no improvement on the later measure, although bCombat avoided moving over a fresh order. The unaligned control lost no protection.

**Independent reactions.** In two-person groups the leader yielded **5/64** times (3/32 in the main runs, 2/32 in the separate repeats), always with the partner cued first. Both requests were admitted each time. In all five the partner went to cover, the leader stayed exposed and took the later turn, and the partner ended attached. At the [movement threshold](../../addons/main/lib/utility.sqf) of 1.5 m/s the revised leader was already moving in 21/64 trials and refused 2/21. The other three refusals were among 43 slower actors. Partner speed was not recorded. With a third soldier, 0/32 extra refusals. One leader lost protection after a launch. In the separate fixed sibling control a follower actually stopped while another remained attached, and the leader still launched.

**What can be attributed.** In the two-person comparison, 51 → 48 partners reached native travel or the hop animation call, 43 → 40 obtained sustained screening and 43 → 35 groups screened both members. All 128 groups ended with both formation parents pointing to the leader. A partner call was observed in both builds in 37/64 trials. No paired trial showed the same follower departure before issue on both builds. In those five comparisons the other build’s partner reached `hop_play` four times. In the fifth we observed neither travel nor an animation call. These observations establish that the animation was requested. The stride measurement belongs to the separate hop panel. The five lost starts and exposures are real. **How many of those five would have obtained protection remains unmeasured.**

There is evidence that the opportunity is valuable. On the ten alignment-only launches with the same observed departure, all ten leaders and partners achieved protection. Nine leaders replayed the point and missed the turn. One abandoned when the order changed and turned successfully. These ten cases are descriptive, separate from the five refusals. Membership at the scheduled probe can differ from membership at the animation call. A hop can commit to turning first. The owner decision and the recorded hand-back matter here.

**Variation.** `ab1-d281a89250e8` ran eight repeats on `1b5a9fc` twice. Fixed agreement was 32/72 on each. Screening was 72/72 on each across the nine incoming histories. In two-person groups the leader lost the last follower before launch 3/16 vs 4/16 times. All seven replays missed the turn. Both soldiers obtained screening in 13/16 vs 11/16. Across all four A/B runs the deliberately mixed incoming total was 215/288 → 288/288 obedient and 288/288 → 122/288 screened. Each of the 32 repeats improved obedience and reduced shelter. Both builds cleared travel resources on all 288 and passed cleanup after suppression release. Partner cleanup was measured on the 96 simultaneous reactions per side and passed throughout.

#### Could more cover be retained?

The original guard can replay a stale waypoint. The alignment check corrects those cases, including solo and acting leaders. The extra return check protects **only** a pending launch whose matching point would now use a different return. It introduces the loss measured against `1b5a9fc`.

- Keeping just alignment would preserve all the successful detours on the matching split and join cases. It also repeats the release regression when the last follower stops, and erases a private point on reattachment.
- Dropping just the loss direction strands the route. Dropping just the gain direction loses the private Move. Only checking leaders with followers misses solo, isolated and newly separated soldiers. Exempting a follower's own cover task fails the two-person controls, including the same-frame requests with no artificial delay. Exempting hops also fails. Three of the ten alignment-only launches with an observed follower departure logged a direct hop first, replayed the point and missed the turn.
- Retaining the old return choice saves a known waypoint and can erase a private point. The actor, destination, command and final formation alone cannot select the correct return. The paired histories and [earlier collisions](../research/movement_authority.md#same-point-different-obligations) are counterexamples. A new team order with no change in the tested signals remains a failure. A rejection based on any formation event would also hit the surviving-follower control.

I found no less restrictive **tested** alternative preserving all demonstrated obligations. This is a choice to protect orders during a specific change, with real lost cover. It gives no guarantee for an edit already complete at admission, a later edit with a stable ambiguous starting plan, a radio command still hidden at issue, the existing STOP watcher’s grace interval or an order hidden underneath ATTACK. The veto does not authorise a follow, resubmit an old destination or solve the separate follower veto. It makes no estimate of incidence in play.

### A second incoming reaction after refusal

[Reaction panel](../../tools/test_harness/bcombat_test.VR/bench/bench_launch_reaction.sqf), same two held-comparison runs. Even trial numbers get only the mission change. Odd twins also get an actual 19 m dispatch. Either lock PATH on both and remove it at +1.5 s, or move both active waypoints to a short leg at probe return. At +4 s place the next opportunity relative to each soldier. At +9 or +11.5 s send a fresh measured close pass through `bullet_incoming`. Use different actors at each delay. Neither search stamp is reset. The [pass helper](../../tools/test_harness/bcombat_test.VR/bench/helpers.sqf) resets `bcombat_suppression_time` to open one fresh bullet window, with pressure set to 100. This does not test a burst. Verify the new opener, decision and task. Count an actual smoke release via FiredMan. Require at least a second of reduced VIEW to both eye and aim point while FIRE remains open.

All revised actors were stationary, eligible, exposed and initially clear to VIEW. All smoke lanes had a proposal. All 64 offered actors were clean after refusal with a stamp exactly ten seconds after admission. Each cell below is **untouched → offered** out of eight pairs per cause and delay, no exclusions.

| Cause and actual delay | Wall task and sustained screening | Smoke task and release | Sustained VIEW denial |
| --- | ---: | ---: | ---: |
| PATH, 9.00–9.19 s | 8 → 0 | 8 → 0 | 7 → 0 |
| Waypoint, 9.00–9.19 s | 8 → 0 | 8 → 0 | 6 → 0 |
| PATH, 11.50–11.70 s | 8 → 8 | 8 → 8 | 7 → 5 |
| Waypoint, 11.50–11.70 s | 8 → 8 | 8 → 8 | 5 → 6 |

At nine seconds every offered reaction reported throttling. The controls obtained 16/16 sustained wall protections and 13/16 sustained smoke screens. After expiry no offered actor was throttled. Smoke release did not guarantee protection. The original candidate also lost all eight wall and eight smoke opportunities after PATH refusal. Its waypoint subjects instead started the first move 32/32 and none passed the early cleanup check. Exclude them from claims about a **refused** launch. The unchanged PATH result distinguishes an inherited dispatch defect from its increased reach on this revision.

### Separate proposal for coordinator review

**No timer changes on this branch.** The held candidate inherited a commitment on admission. The new refusals expose it on more paths. The [reaction comparison](../../tools/test_harness/bcombat_test.VR/bench/bench_launch_reaction.sqf) demonstrates a lost opportunity, without testing a replacement timer policy.

#### Current writers and readers at 3ffd508

| Site | What it owns |
| --- | --- |
| [`evasive_cover`](../../addons/main/lib/suppression.sqf) after choice | Writes `bcombat_move_to_cover_checktime = time` only for a ready search. A real smoke probe has its own `bcombat_smoke_grenades_checktime = time`. The charges stand even on stale results, rejected admission or an alternative winning. |
| `cover_dispatch` after `task_set` | Reserves the position, writes `time + 10` and counts a queued move. Includes explicit requests, the stored fallback after smoke admission loss, and eligible reconsideration. Raw task calls, [halt](../../addons/main/lib/halt.sqf) and voluntary [contact](../../addons/main/lib/contact.sqf) bypass this writer. |
| [`task_adopt_cover`](../../addons/main/lib/task.sqf) | **Continue** promotes the same contact walk in place and writes `time + 10`. Stay, a retained hold and halt adoption use other paths with no such write. Choosing another cover spot uses dispatch. |
| `task_move_to_cover` failure | A timeout, short `moveTo`, failure to reach cover or being dragged away under ATTACK writes `time + 1`. This replaces the previous stamp. It can shorten a recent commitment or impose a new delay after a later failure. |
| [`cover_situation` and `cover_choose`](../../addons/main/lib/utility.sqf) | Ordinary re-entry requires more than one second past the movement stamp. A hit can reopen the search once the stamp is no longer in the future. Contact uses its own permission. A throttled search also removes smoke from the comparison. Smoke probe limits and actual grenade cooldowns are independent. |
| [`cover_retry_check`](../../addons/main/lib/task.sqf) | Checks its own array by reference, consumes it once, requires over one second past the stamp and rechecks group, task, ATTACK, permissions and knowledge. A qualifying dragged incoming or hit leg can ask once at about +2.1 s, within +2.05 to under +4 s. Reconsider cannot chain. |

#### Smallest correction to try separately

1. Leave selection, probe budgets, reservations, queued statistics and the running-task guard in place. Replace the dispatcher's long write with a task argument carrying the **absolute deadline** `admission time + 10`. For example, normalize slot 7 after alignment to `[pending, deadline]`. Start pending, with no deadline for raw, halt or contact tasks. The dispatcher sets it explicitly. Trigger names cannot distinguish direct requests from dispatch.
2. In the unscheduled `cover_launch` first-issue call, after final validation, require the current handle, local unit and group and the pending state in the **live** arguments. At the movement claim consume this state once and publish any deadline. For native travel this is the block issuing `doMove` or `moveTo`. For a hop this is committed control of MOVE, PATH and steering, even if interrupted before [`hop_play`](../../addons/main/lib/hop.sqf). A rejected hop that never commits can still start its validated walk. Preserve the admission deadline on success. No second charge on a snap, handoff or reissue.
3. Keep the existing +10 from **adoption time** for Continue on an intact, issued contact walk. If adopted while pending, put that deadline on the same task for first issue. [`cover_moving`](../../addons/main/lib/owner.sqf) starts at admission and an empty command can pass `owner_move_intact`. Absence of `issuedMove` alone cannot prove pending either, since cleanup removes it. Check the task phase and live contact move. A held option can win without a new search. In that case a veto must preserve the exact prior stamp or absence. Stay and a replacement follow their own normal paths.
4. A veto, cancellation, preemption, death or locality loss before issue discards the task without a timer write. Never refund by timestamp equality. Two tasks can have identical deadlines. Normal re-entry exits while running. Keep the later ATTACK +1 assignment and one-shot token. Its scheduled write precedes the final self-clear identity check. Guard it with current handle and locality against a displaced script. Do not take a maximum or minimum of deadlines. [Local loss](../../addons/main/lib/unit.sqf) clears task, retry and smoke probe. The existing local movement scalar can outlive a round trip. Keep that separate policy intact. No pending state travels to another owner or back.
5. A refused launch creates no retry or fresh decision. Keep normal event coalescing, the one-second search budget, hit exception, explicit requests, held options and smoke limits. New evidence can enter through the existing decision. No replay, extra polling or timer-triggered dispatch.

**Falsify before integration.** In [smoke decision](../../tools/test_harness/bcombat_test.VR/tests/test_smoke_decision.sqf) replace the synchronous +10 fallback expectation with probe-only while pending and the same original deadline on successful first issue. Include a real initial search. The fixed dispatch here bypasses it. In [contact cover](../../tools/test_harness/bcombat_test.VR/tests/test_contact_cover.sqf) try promotion before issue with its +20 sentinel intact, then compare veto, actual issue and promotion during travel.

Count openers, collections, admissions and first commands over a burst, just inside and outside one second, at +9 and after +11. Test a hit over the ordinary budget, a second shooter, persistent and lifted locks, same-frame replacement, transfer out and back, older STOP ownership, hops, fallback and the existing [retry controls](../../tools/test_harness/bcombat_test.VR/tests/test_attack_cover.sqf). Require no search loop, cancelled order resurrection, delayed recovery or altered successful deadline. Verify protection on genuine new evidence and issue another route edit after the next detour. A now-isolated leader could still replay a stable point. The +11.5 s cohort cannot rule out that loss or repeated refusals after quicker re-entry.

### Evidence and replay

Three collections preserve the comparisons, including adverse results, and their same-baseline controls. See the [original candidate and release](../benchmarks/cover_launch_revision/index.json), the [cost of the extra check](../benchmarks/cover_return_cost/index.json) and the [repeated live controls](../benchmarks/cover_launch_live/index.json). Use the [archive guide](../benchmarks/README.md) to verify the original inputs. The archive holds 4,244 rows in 15 runs. All files matched the original bytes and the collection hashes. Repeating the reviews on the archived inputs produced identical analyzer JSON. Runtime logs and routine full runs stay in the ignored test directories.

Use a clean `3ffd508` checkout. Substitute `8098148` for master if it has moved. Also run the first, second, fourth and fifth commands in reverse and with the baseline on both sides. Repeat the second without `route_returns,` in both directions for the independent shelter series. Only the historical study uses `ab65841`.

```sh
python3 tools/run_tests.py ab --base 23b407c --head 3ffd508 \
  -k bench_cover_launch,bench_cover_waypoint,bench_launch_reaction --repeat 4 -j 8 --timeout 1400
python3 tools/run_tests.py ab --base 1b5a9fc --head 3ffd508 \
  -k bench_cover_waypoint --scenario route_returns,return_shelter --repeat 8 -j 4 --timeout 600
python3 tools/run_tests.py ab --base master --head 23b407c \
  -k bench_cover_waypoint --scenario route_edit,route_pending,route_returns,route_roles --repeat 4 -j 8 --timeout 660

python3 tools/run_tests.py ab --base master --head 3ffd508 \
  -k bench_cover_route,bench_advance,bench_attack,bench_cover_launch,bench_close_awareness \
  --scenario turn_in_cover,turn_after_cover,advance_normal,advance_limited,attack_red,launch_,brief_excluded \
  --repeat 3 -j 6 --timeout 1500

python3 tools/run_tests.py ab --base 23b407c --head 3ffd508 \
  -k bench_advance --scenario advance_limited --repeat 3 -j 6 --timeout 600

A=docs/benchmarks/cover_launch_revision
python3 tools/analyze_benchmarks.py "$A/ab1-75e67e58d059" "$A/ab1-c4f26a971bfb" \
  "$A/ab1-c56f9209c36d" "$A/ab1-b5cf82e8d332" "$A/ab1-64efb99cb725" \
  --baseline 23b407c --noise "$A/ab1-9b3b152c4935" --noise "$A/ab1-158264207484"
B=docs/benchmarks/cover_return_cost
python3 tools/analyze_benchmarks.py "$B/ab1-6795d08afda2" "$B/ab1-a8a4a20e1b39" \
  "$B/ab1-ef6a17df0cb3" "$B/ab1-b4080df6d0ce" --baseline 1b5a9fc --noise "$B/ab1-d281a89250e8"
C=docs/benchmarks/cover_launch_live
python3 tools/analyze_benchmarks.py "$C/ab1-d65d828b337f" "$C/ab1-f0dcea79e20a" \
  --baseline 8098148 --noise "$C/ab1-33d3902376d4"
```

For the return-cost table, filter `return_shelter` by trial or `case`. Trials 0–3 impose the two opposite split and join histories, 4 is a new individual Move, 5 the unaligned control, 6–7 the pair, 8 the trio. For `refusal_path` and `refusal_waypoint`, compare adjacent even and odd trials within the same build and repeat. Lanes 0–1 and 4–5 test walls, 2–3 and 6–7 smoke. Trial numbers 4–7 use the later delay.

The full run overlapped other bCombat workers at startup (including `ab1-ae09a6a1d09c`), with first launches staggered from 08:25:40 to 08:26:47 UTC. Only our batch was visible in samples at 08:29, 08:32 and 08:39. The next external batch started about eight seconds before the last pair finished. This is a sample of shared-host activity. Neither CPU isolation nor identical AI scheduling can be assumed. Checked active workers, CPU pressure and memory pressure. The host’s load average alone cannot measure queueing.

After the overlap request, the next two large external campaigns (`ab1-3c7422c01de2`, `ab1-1da169be7f27`) and a final worker finished before the quiet HC replay began at 08:46 UTC. The final focused batches and the full A/A runs were staggered. Each began only after checking for no other live bCombat workers. The scheduler still applied throughout.

The reversed 12-scenario comparison ended at 10:30:21 UTC. The next external batch appeared at 10:30:27, so the matching live control waited for a gap and started at 10:42:36. Only its six workers were visible at 10:44 and 10:54. The single-scenario LIMITED comparison found a gap at 10:56:45. Another batch (`ab1-3487f5a391fa`) began a second later. The scheduler started our six workers at 10:57:52–53. Two external workers remained at 10:58:10, none at 10:58:31. The reverse and its A/A started on a clear host.

### Proposed combined playtest

For the coordinator after reviewing the independent ATTACK result. No human playtest of this revision yet. Compare v1.26 and a fixed combined build on the same mission. Begin on defaults, repeat the short and long approaches with Direct Cover Hops off. Use owner debug levels `6,30,70`, the [optional human recorder](../research/probes/movement_authority/manual.md) and short clips of the first few metres. Mark when the owner first saw each order.

1. **Two turns.** In Eden, lead an AI patrol toward a distant MOVE past a wall. In Zeus or by a timed mission edit, move the active point across the route as the leader breaks for cover. Repeat just before the break and during the hold. Redirect it again after the patrol has resumed. Watch the leader and the last member through both turns. Check that a default uninterrupted group still reaches shelter and resumes. Repeat solo and with the original leader stopped while another member leads. Run two soldiers past separate cover on one MOVE. Give both a reason to react together. Compare a third soldier staying in formation. Note who reached cover, whether anyone was left exposed and whether all still turned.
2. **Private order.** Pair the patrol with one under an individual or team Move to the original point. Leave a twin unchallenged. Try both an edit away and an edit onto the personal point. Check each member's final command, physical travel and formation parents against the twin. Also give an equal new order with no waypoint change to expose the remaining ambiguity.
3. **Player squad.** In SP and hosted MP, have a human leader issue Move across the approach, Stop, Return to Formation and Engage. Include an unchanged follower and the player-squad opt-out. Watch for a first step the wrong way, lost personal order, stuck stance or stranded stop. Distinguish a visible replacement before launch from a radio order that appeared after it. Confirm an actual forward dash and a walk after a refused hop.
4. **Response after refusal.** Repeat on a server and HC, with fresh contacts at roughly 9 and 12 seconds, an exposed wall and an open smoke opportunity. Compare fresh protection, exposure, hesitation and any excessive repeat searches. During a second request from a halt, impose and release a temporary PATH lock. Check that the original hold still releases with the group.
5. **Ownership.** Transfer the AI group while a task is pending, then give a fresh order once both group and unit are local. Repeat with a Zeus takeover and release, and a human joining in progress. Check speed, posture, overrides and absence of a stale launch on both peers. Complete the [manual release matrix](../../tools/AGENTS.md#manual-release-matrix) and the separate uninterrupted ATTACK checks on the same build.
6. **Advance.** Compare NORMAL and LIMITED speed under contact, then remove opposition. Check both leader progress and the slowest follower, time spent standing exposed and distance from formation slots. Record whether extra spacing bought any protection and whether the group closed up after the threat ended.

Flag a missed second turn, a lost private point, an unwanted first command over a visible restriction, a group split that the untouched group avoids or a persistent override. Also report a meaningful protection loss in ordinary play even when the new order survives.

## Original candidate at 23b407c

Historical record of the first guard. The results below predate the waypoint study and the revision.

### Decision

A soldier accepts cover to the east. The mission orders him west or stops him while the route is being checked. Yield before the first step. If the original order still permits cover, launch promptly and preserve the usual return to formation, personal Move or shared route.

This is an execution guard. Keep the choice of cover, formation veto, hop geometry, speed, braking, later legs, recovery and release policy. Leave follower waits and orders hidden by ATTACK to their separate investigations.

### Reproduction on v1.26

The [original test](../../tools/test_harness/bcombat_test.VR/tests/test_cover_launch.sqf) passed on Linux dedicated Arma 3 2.22.154089. It intervenes before the task starts. The extension gives a real mission command as the scheduled `hop_probe` returns, after validation but before travel. It leaves the plan unchanged and adds no sleep. Incoming fire permits an 8 m opening hop toward the 19 m spot. For fallback, the mission caps speed at 1.5 m/s just after a valid 8 m probe.

Three fresh missions ran the extension with the unchanged addon. All 27 interrupted launches issued stale movement. All 15 controls used the expected first method and travelled east. Distances below are peak eastward displacement during up to ten seconds.

| Case | Mission Move 50 m west | Mission Stop |
| --- | --- | --- |
| Ordinary 19 m | 19.0–19.2 m east | 17.9–19.3 m east |
| Whole 8 m hop | One went 8.1 m east before turning west. Two went west directly. | 8.1 m east |
| Partial hop then walk | All three went west despite starting a hop. | 18.4–19.0 m east |
| Rejected hop, native fallback | 6.4–6.6 m east | 6.6–6.7 m east |
| Replace a planned personal Move north | Command still MOVE, changed non-formation plan visible. 17.9–18.8 m east and holding STOP. | Untested |

**Natural scheduling check.** A disposable mission queued 96 spaced solo requests together, cycling ordinary, whole and partial travel and alternating Move and Stop. An external per-frame observer acted only on a live claim with no issued movement, hop or travel log yet. No addon hooks or forced yields. One pilot caught a stale hop that went west. In ten more missions all eight observed gaps led to stale hops. One whole hop went 7.7 m east under MOVE. A whole and a partial hop went 7.7 and 18.9 m east under STOP. Five went west without measurable eastward travel. Ordinary-only batches caught no gaps in ten missions of 96 and five of 240. As in the [earlier investigation](perceived_evidence/movement.md#a-real-order-can-also-arrive-too-late-for-the-first-check), actors shared each mission's timing. These conditional results cannot estimate frequency in play.

### Execution and cleanup

1. After preemption, [task_set](../../addons/main/lib/task.sqf) keeps the halt epoch in slot 3 and stores an order snapshot and prior STOP ownership in slots 4 and 5 for every cover trigger. The pending task owns the requested position, reservation and any startup stance. An old hold keeps its order watcher. Claiming movement now would let `can_reposition` excuse a foreign STOP and `can_move_to_cover` bypass player orders.
2. `cover_launch` checks the captured task handle, locality, AI eligibility, destination, player orders and the original group, leader and command. The [order comparison](../../addons/main/lib/movement.sqf) permits formation updates but rejects a changed non-formation MOVE point or plan mode. Contact also requires formation and current evidence. An already held STOP needs continuous ownership. A pending STOP still showing the old MOVE vetoes the launch without discarding the watcher's grace period.
3. Check once at startup and again **in the same unscheduled execution as the first movement**. On success, take the [movement claim](../command_ownership.md#21-inside-the-task-registry) and travel overrides. The task and hop handoff share the accepted anchor and prior Move. Native travel calls `cover_travel` for `doMove` or ATTACK's `moveTo`. A whole or opening hop calls the guard inside [hop_start](../../addons/main/lib/hop.sqf) after its eligibility checks and before its first stride. Route probes stay scheduled. A plan that goes stale again at handoff counts as a refusal. A refusal allows a newly checked native fallback. A hop that ended before the caller resumed still counts as started.
4. A veto releases this reservation and stance through task cleanup. It bypasses failed arrival and rejoin, so neither `doStop` nor a hand-back overwrites the new order. [owner.sqf](../../addons/main/lib/owner.sqf) drops a superseded claim and restores a surviving hold's trigger, halt epoch and contact group. A cancelled or remote script yields to the task and locality handlers. The old owner also drops its travel stance tag without changing the remote unit.

### Verification

The failing regression is `5681af2`. Gameplay is `fdf340a` plus `e3b9bf5`. The [extended VR checks](../../tools/test_harness/bcombat_test.VR/tests/test_cover_launch.sqf) in `b7d895e` cover late PATH, MOVE and COVER locks, zero speed, cancellation, a replacement task with only a position request, a new Move during the scheduled re-probe, interruption just after a successful start and an existing halt STOP under a lock or replacement order.

The first [HC transfer](../../tools/test_harness/bcombat_test.VR/tests/test_hc_locality.sqf) left the old owner's startup stance tag behind. Cleanup now drops that tag. The first immediate Move on HC1 also failed to progress 3 m. The test now waits for both group and unit ownership and four frames, then gives the subject and an untouched control matching orders. Both progressed 3.5 m west in the first recheck. Ten fresh HC and launch repeats passed together on `fdf340a`. Movement immediately during transfer remains unverified.

The first full run passed 65 of 67 tests, including HC, with zero script errors. Two corrections followed. Both fixtures and the launch checks then passed together in three fresh missions.

- [test_contact_cover_hold](../../tools/test_harness/bcombat_test.VR/tests/test_contact_cover_hold.sqf) models an accepted voluntary arrival using the same STOP. Rolling back every `cover_begin` undid that acceptance. Only a pending task admitted from an owned STOP now saves the previous release rules.
- [test_task_invariants](../../tools/test_harness/bcombat_test.VR/tests/test_task_invariants.sqf) Lead7 dispatched cover on the first visible MOVE. A disposable dedicated probe saw `[0,0,1e+09]` and `DoNotPlan` change to `[0,0,0]` and `LEADER PLANNED` at startup twice. A separate Move to `[7470,5000,0]` followed the same sequence. The guard yielded in all three. A fresh personal Move settling at that point can therefore cost a cover opportunity. The fixture now asserts the intended planned zero before dispatch, then still requires a claim, an empty return point and a valid squad anchor.

**Ten fresh dedicated missions on the corrected build** (`--no-build -k test_cover_launch --repeat 10 --timeout 500`) had zero stale starts in 90 interrupted cases. All 50 Moves ended 5.0–21.9 m west with at most 0.2 m eastward excursion at log precision. All 40 Stops held. All 50 controls used the expected method and went 6.0–19.3 m east. Every lock, hold, replacement and cleanup check passed.

**Final checks.** HEMTT check and build and the harness self-test passed. Fresh `--hc -j auto` passed all 67 tests across eight shards, including HC locality, route edits, formation, halt, contact, ATTACK and hop coverage. No skips, script errors or script warnings. The RPT includes stock animation loop warnings and the harness-excluded pre-mission Linux `a3_characters_f` message.

The [controlled A/B](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_launch.sqf) ran three fresh server pairs against `9ad144b`, eight seconds per scenario. Each pair exercised ordinary, whole, partial and capped fallback travel. A Move needed over 3 m westward progress, a Stop needed STOP within 1 m, and neither allowed a 1 m eastward excursion. Uninterrupted controls needed over 3 m east. On both builds the median time from request to the first travel log was 33 ms, with means of 44 and 47 ms. Actual animation onset needs observation in play.

| Result | v1.26 | Trial |
| --- | ---: | ---: |
| Stale cover starts | 24/24 | 0/24 |
| Mission Moves obeyed physically | 6/12 | 12/12 |
| Mission Stops obeyed physically | 0/12 | 12/12 |
| Uninterrupted controls moved | 12/12 | 12/12 |

The full A/B (`ab --base master --head . -j 26`) passed all 26 fresh servers, 23 benchmarks, 121 scenarios and 790 rows. Stale starts fell from 8/8 to 0/8. All four controls moved on both builds, with mean travel log delays of 41 and 42 ms. Both builds resumed all eight edited routes without replaying the old point or ending in STOP. Live ATTACK travel and arrival results varied in both directions over two trials per scenario. These small samples cannot establish a general change in combat outcomes.

Two timing differences in that run reversed in four more repeats (`--scenario sharp_turn,halt_then_move --repeat 4`). Time below 1 m/s on sharp native turns rose from 0.41 to 0.80 s in the full run and fell from 0.65 to 0.58 s on repeat. All 12 repeat turns per build arrived and stayed in the area. Time until all three followers moved 3 m after a halt rose from 2.33 to 2.82 s, then fell from 2.52 to 2.29 s across 16 groups per build. No consistent slowdown appeared.

The [combined playtest protocol](#proposed-combined-playtest) supersedes the original manual checklist.
