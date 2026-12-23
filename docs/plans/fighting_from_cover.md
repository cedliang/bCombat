# Fighting from a cover hold

**Released in v1.28.** The maintainer accepted the full build including the [edge walk](cover_edge_response.md) and [optional native lean](native_lateral_adjustment.md). See [integration and verification](#release-and-integration). The comparison below records the original synthesis on `4a6fe43`. [Using cover](using_cover.md#from-arrival-to-the-next-opening) · [Roadmap](../decision_roadmap.md#p5a) · [Command ownership](../command_ownership.md#21-inside-the-task-registry)

## What to play

A soldier sees someone, goes behind a barrier and crouches. Another obstruction closes the view, then clears. Can the soldier check the opening in time, take part in the fight and still leave on the next order? The other half of the test is a soldier already observing safely who should keep that position. A successful rise can expose more of the torso. Count what the soldier gained while taking that risk.

### The three deliveries

All three started at `4a6fe43`. Their individual records share this file name on separate branches. Read them with `git show <revision>:docs/plans/fighting_from_cover.md`. Their executable builds matched the PBO digests in the handoffs. The original comparisons used different missions, timing and definitions of protection.

| Source and code | Kept | Left on the original branch |
| --- | --- | --- |
| `codex/fighting_from_cover` · `9dfdb95` / `5ee3608` | Current animated torso checks shared with Halt, estimating the cost of losing protection, checking a refused weak command, remembering an inspected focus on the cover owner. Retained its geometry and approach scenarios. | Shorter quiet period, deferring threat loss and reconsidering rejoin in a single maintenance pass, extended engagements and a general rewrite of suppression and fire. The controlled high kneel at `cdaa941` gave up useful responses without a reliable gain in fully screened shooting. |
| `codex/fighting_from_cover2` · `7e28454` / `36efc2b` | Estimate the change in torso screening, give a voluntary shot an explicit dependency on the existing hold and test actual travel on an interruption. | Charging blocked checks as attempts, using danger to renew evidence for another look, replacing ordinary initiative away from cover. A boolean alone cannot tell the executor which posture won. |
| `codex/fighting_from_cover3` · `9832ae1` / `4ddf275` | The existing lull, letting a blocked opening clear, a personal sight timestamp, exact selected posture, physical confirmation before direct action, rejoin while looking, locality cleanup and the reopening experiment. | A single fixed-height estimate of exposure and coupling a spent view to the very last initiative action. A voluntary look alone no longer sets a watch on the position. |

**Independent comparison.** The first attempt `ab1-8f5a4036d6e4` failed its exposed-start check in the approach fixture. Exclude it. Lock PATH during staging in that fixture and restore it at the approach order. Keep the exposed-start assertion. Remove build-specific timing calls in the geometry panel. Add a separate link for a shot **issued after the shutter lifted, while the STOP was owned, with at least two of three points screened**, and subsequently recorded on the front opponent by HitPart. This excludes responses before closure or after release.

See the archived [first versus third](../benchmarks/held_openings_sources/index.json) and [master versus second](../benchmarks/held_openings_attempts/index.json) inputs. The corrected checkout `bcf305a` ran the three panels below three times per build, 126 assignments on each build, using `-j 16`. The two comparisons used different missions. Treat comparisons across rows as descriptive.

| Paired run | Builds in run order | Responders in the three actual reopening lanes | Linked shots meeting all three conditions |
| --- | --- | --- | --- |
| `ab1-aebe07236781` | master, second delivery | 0/9, 0/9 | 0, 0 |
| `ab1-a2f1f18245b0` | first, third | 3/9, 6/9 | 14, 31 |

The fourth lane stayed shut. Nobody scored a protected response there. The first delivery also made better use of some sustained positions. Behind the H-barrier in the approach panel it produced 20 two-point links across six assignments against zero on the third delivery. It spent about 91% versus 45% of samples holding there, with actionable blindness at 63% versus 38%. That result warrants a separate trial of timing against actual arrivals. Changing the hold lifetime would obscure the posture question. On the second delivery the order lane moved earlier on average than master (2.4 versus 4.3 seconds). Only two and one of those three orders respectively interrupted a live peek. Keep the order guard even though those means alone cannot isolate it.

## Decision and ownership

- **When.** Use the existing [initiative check](../../addons/main/lib/initiative.sqf) after ordinary maintenance and rejoin. Require an eligible stationary AI-led combatant, the normal quiet window and backoff, weapon, permissions, priority and no running suppressive burst. An owned STOP may coexist with native ATTACK. Its recorded stop alone does not prove the soldier is standing still. Leave player-led Halt, accepted Halt movement scoring, cover travel, the 80 m leash, contact rules, walking peeks and release timing alone.
- **What can work.** Keep normal initiative fire or suppression through a clear lane. A local hard obstacle within 8 m at current nominal muzzle height rules those actions out. A voluntary shift or hand-back cannot borrow this movement claim. Compare leaving the current posture alone, recovering and feasible ordinary rises. An unobstructed current eye line to the estimate is enough to keep observing. A soldier can still miss a shot if the muzzle test was pessimistic.
- **Evidence.** Derive the current initiative focus and perceived anchor from one knowledge sample. A rise needs personal hostile sight under 30 seconds old, reported error at most 2 m, a compatible assignment and engine focus, and a permitted stance. A group report, a new danger clock or a changed unseen true position cannot buy another look. Use the focus bearing for the price of losing shelter. Protection from a second direction, including an earlier cover threat, is uncertain. The target may move and the estimate may drift.
- **Cost.** The [geometry read](../../addons/main/lib/cover.sqf) tests a possible muzzle and eye to the permitted estimate. Only feasible rises need three current and three vertically translated torso samples. Translate by the change in nominal eye height. This is a cost estimate. A prone body does not simply translate upwards. Use the actual animated points separately in the outcome measures. Never credit projected improvement. Missing bones pay the maximum penalty.
- **Comparison.** In [utility](../../addons/main/lib/utility.sqf), continuing is worth the existing 15-point engagement bonus for a clear eye line or zero otherwise. Recovery is suppression times (0.4 − 0.2 × disposition). Neither issues commands. A rise gets 15 × (1 − personal age / 30), less 3 for crouching or 5 for standing, less up to 4 in proportion to the three points lost. Prefer continuing on ties and offer the lower pose first. These values are design preferences. The accepted value of avoiding a trip is common to all options here.
- **Commit.** A sealed or declined opening spends no attempt. Admission starts the existing backoff. An accepted weak request records the issue time per focus in the current [cover claim](../../addons/main/lib/owner.sqf). Fresh personal sight after that issue can justify another opportunity. An intervening action or target switch cannot erase it. Release, replacement or locality loss retires it. A raised request, an achieved pose, a view, a fire order and a linked shot are separate events.
- **Execution.** The [fire task](../../addons/main/lib/task.sqf) carries the selected posture, base, estimate, order, waypoint and last incoming timestamp. Reprice at launch. Recheck on the normal task and posture clocks. Cancel on a changed order, target conflict, incoming fire, lost permission, lost opening or expired hold. Once physically raised, require facing, eye clearance to the estimate, actual visibility and agreement within 2 m before the normal direct engagement and safety checks. Looking alone issues no target, watch, blind burst, sidestep or speed pause. During a held ATTACK even the direct action skips the AUTOTARGET lock, doTarget and speed pause. Ordinary direct fire can leave a watch. A genuine reaction refreshes the task in place and supersedes voluntary restrictions. Existing releases continue during a voluntary look.
- **Exit.** Leave normal stance cleanup to the fire task and suppression. A strong mission crouch can mask a rejected weak rise until the mission returns to AUTO. Withdraw the refused weak request immediately. On locality loss forget the task, claim and observations. The old owner can withdraw a matching weak pose once on return. A coincident external weak pose is indistinguishable. No new controller, movement order, setting or persistent adjusted gait.

## Verification

Gameplay and initial fixtures at `99b8986`, PBO SHA-256 `f82e3e024d65fd5fe71e9a682963b615418ebc637b2ba15a0b107042b7b5a6cb`. Master PBO `cf8ce7ddbc1322fe34dda80ac00b94ff90bb226ae8ac2bb65a68989c5f4b58e4`. Dedicated Linux Arma 3 2.22.154089, CBA 3.20.0.261124, default behaviour with detail forced locally by each fixture. Observer truth, hit linkage and scripted stimuli stay in the test mission. Treat assignments within one mission as related.

### Reproducible comparisons

Use the [testing skill](../../.agents/skills/bcombat-testing/SKILL.md) and [standard analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review). The harness takes the scenario files from the checkout even when both gameplay builds are pinned.

```sh
# Checkout bcf305a for the contributor pairs, 99b8986 for the synthesis pair.
cases=bench_opening,bench_hold_posture,bench_fighting_from_cover
python3 tools/run_tests.py ab --base 4a6fe43 --head 7e28454 -k "$cases" --repeat 3 -j 16
python3 tools/run_tests.py ab --base 9dfdb95 --head 9832ae1 -k "$cases" --repeat 3 -j 16
python3 tools/run_tests.py ab --base 4a6fe43 --head 99b8986 -k "$cases" --repeat 6 -j 24
python3 tools/run_tests.py ab --base 4a6fe43 --head 4a6fe43 -k "$cases" --repeat 4 -j 24
```

- [Opening](../../tools/test_harness/bcombat_test.VR/bench/bench_opening.sqf) starts with natural acquisition, includes a normal approach, and also tests RED with four installed stops. It records physical protection against the front opponent and checks fresh personal evidence independently. Filter by `role`. Count assignments with `recoveredLinks > 0` separately from the sum of those links. A shot qualifies by circumstances at issue. No damage is required. A link can come from native fire or a higher-priority reaction. A task marker alone never identifies the cause of the shot.
- [Approach](../../tools/test_harness/bcombat_test.VR/bench/bench_hold_posture.sqf) supplies a destination and observes actual travel, holding and orders. Its `coverViewS` uses line of sight while holding, regardless of personal confirmation. Its order is triggered by a peek or a deadline. Its delay is time to one metre of displacement. The opening panel requires three metres of progress toward the new goal.
- [Geometry](../../tools/test_harness/bcombat_test.VR/bench/bench_fighting_from_cover.sqf) combines some installed holds and supplied knowledge with separate real approaches. Its hit counters do not require a continuing hold. Keep results separate.

### What changed

[Six comparison missions per scenario and four master pairs](../benchmarks/held_openings/index.json), `ab1-b58aa1bd9d8d` and `ab1-339c827ca19c`. Each build had 252 assigned trials in the comparison. Six missions supplied the 18 main reopening opportunities. The temporary screen was separate from the near barrier. Keep the never-reopened control out of the opportunity denominator.

| Opening case | Master | Synthesis | Meaning |
| --- | ---: | ---: | --- |
| Reopens at 12 s, target stays to 25 s | 0/6 | 6/6 | Protected response after reopening on the owned STOP |
| Reopens at 12 s, target leaves at 19 s | 0/6 | 4/6 | Same test under a shorter opportunity |
| Reopens at 15 s | 0/6 | 0/6 | Too late in these encounters |
| Remains shut | 0/6 | 0/6 | No protected response |
| Reopens after a close pass | 2/6 | 6/6 | Separate pressure stimulus |
| Low barrier reopens | 3/6 | 4/6 | Same held response criterion |
| Uninterrupted, standard and higher barriers | 11/12 | 11/12 | Any two-point linked shot in the encounter |
| Opponent leaves at 11 s | 0/6 | 0/6 | No solution to the original short opportunity |
| Close passes at 4 and 11 s | 6/6 | 2/6 | Two-point responder, even outside a hold |
| All nine ordinary lanes | 23/54 | 20/54 | Two-point responders, includes the preceding three rows |

The three actual reopenings gained **10/18 responders and 66 linked shots**. Every one of those shots retained exactly two screened points. The mean fraction of contact samples with all three points protected fell from 58% to 42%. Standing rose from 3% to 19%. Fresh sight with two or more points screened rose from 0.3% to 16.3%. These fractions include approach and time behind the second screen. They cannot establish survival under damage.

On brief trial 1, the candidate held crouched by 2.8 s, the screen closed at 4 s, the voluntary plan appeared at 13.5 s and the actor stood by 13.8 s. Direct fire state appeared before the observer confirmed fresh personal sight at 14.4 s. The actor hit with four of ten shots. Trial 2 reached a direct order too, yet fired nothing. After the hidden target moved at 4 s, the six candidate soldiers each looked once, with no direct orders or shots. Seven earlier shots all preceded the move. It still cost time standing in the wrong place.

Renewed fire is a real trade. In close-pass trials 1 and 2 the fire task continued after losing the voluntary plan and both linked shots. In trials 4 and 5 the soldier rose but lost the plan just after the second pass and had no links. Trials 3 and 6 never showed the plan. A threat can justify dropping. Human observation must decide whether the soldier then gives up too easily.

Looking only at the scheduled open windows (12–25 s, 12–19 s and 15–25 s), responders by mission were 2, 1, 2, 1, 2, 2. The mean share of samples with fresh sight and at least two points screened rose from 0.5% to 35.5%. Screening all three points fell from 94.2% to 57.0%. Standing rose from 5.6% to 43.8%. These are per-assignment means of the raw polls inside each opportunity. The master A/A arms both had zero protected responders in twelve such assignments. In contrast, the ordinary panel varied 12/36 versus 15/36 on the same build. Pressure alone varied 2/4 versus 3/4. The reopening result is stronger than any claim about the general response rate.

### Movement and ATTACK

Both sides made the next three metres toward the new order in 90/90 non-RED opening assignments. In RED the result was 31/48 for each, with master A/A 13/32 versus 17/32. A new label is insufficient. Three candidate RED failures to progress had previously shown the new plan. They ended with ATTACK and no movement claim. No actor in this panel had a firing peek tag at cutoff. The RED protected responders were 5/48 versus 3/48 (A/A 5/32 on each side). The initial stop and front enemy case was 4/6 versus 3/6.

On master, 14/48 RED assignments had at least one simultaneous held stop and ATTACK sample, versus 12/48 here. Only one candidate assignment showed ATTACK overlapping the new plan. In `stop` trial 2 both appeared together for a single sample. A separate three-mission timing control supplied a quiet initiative opportunity on the first stationary native ATTACK with an installed STOP. It moved the last-task timestamp into the past and removed the routine initiative trigger, without commanding ATTACK. Of 24 actors, eight entered ATTACK, four qualified, three rose with the flank contact selected by the engine while the initial cover threat was in front. None of the three showed a speed pause or AUTOTARGET disable during that overlap. None reached direct fire state then either. This supports eligibility only. There is no demonstrated ATTACK win.

### Why the approach test changed

The original matched run suggested a large loss in time holding a usable angle. The sight check had already differed at the start, with personal knowledge on 44/48 master versus 37/48 candidate assignments. The fixture supplied a real enemy eye point even when the actor had yet to acquire it. Keep that result visible (5.91 → 2.45 s of two-point view during holds) and do not treat the entire difference as a policy effect.

At `6fa9a17`, the start allows up to six extra seconds to acquire. Without personal evidence the fixture issues no approach request. The trial remains in the table. A requested move uses only the soldier's perceived anchor. The production PBO is unchanged. Use that checkout for the [corrected paired evidence](../benchmarks/held_approaches/index.json).

```sh
python3 tools/run_tests.py ab --base 4a6fe43 --head 6fa9a17 -k bench_hold_posture --repeat 8 -j 16
python3 tools/run_tests.py ab --base 4a6fe43 --head 4a6fe43 -k bench_hold_posture --repeat 4 -j 8
```

All 64 assignments per build in `ab1-0520e0271677` had personal evidence, a request and a hold. The following measures refer to all episodes in a mission. They can include a later hold. The fixture accumulates 0.1 s per sample, so the durations are approximate.

| Measure | Master | Synthesis |
| --- | ---: | ---: |
| Held time, eight lanes combined | 19.98 s | 23.11 s |
| Held with a view and at least two torso points screened | 6.19 s | 5.53 s |
| Blind with recent knowledge during a hold | 13.35 s | 15.10 s |
| View from two-point protection, low barrier | 23.3 s | 25.3 s |
| Same measure, sustained opposition | 12.23 s | 6.24 s |
| Standing under suppression above 30, sustained opposition | 1.89 s | 0.06 s |
| Delay to displace a metre after Move | 4.60 s (7/8) | 2.15 s (8/8) |

A peek was active at the order in five of eight master and seven of eight candidate assignments. All seven observed pairs moved earlier with the candidate. This direction agrees with the second delivery. Movement away from the start does not establish later route compliance. The opposed lane shows why standing less can be too conservative. A higher rate of fire under pressure does not establish that exposing the soldier was wise either.

The master A/A `ab1-9b31eda031ee` had 6.41 versus 5.68 s of protected view overall, a similar decrease to the A/B. Under sustained opposition alone the controls had 9.70 versus 11.15 s, while the candidate lost about six seconds. The order delays also differed on master (5.45 versus 4.28 s). This supports testing the direction of the order effect without promising a fixed latency improvement. In the attack lane the mean hold increased 18.23 → 29.70 s. Master alone ranged from 16.83 to 39.23 s between arms. No causal conclusion from that increase.

### Transfer diagnosis

The first full `--hc -j auto` run `3534c7d6` passed 78/79. The soldier returned with AUTO, no leftover bCombat fire task or speed lock, then failed the progress assertion. The original log did not establish group locality at issue.

A disposable control (`roundtrip-9b32ea37`) ran four transfers in each of three missions, alternating an immediate request with waiting for both localities and 0.5 s. Five of six immediate orders worked. In the failure the server already owned the soldier, while `local _grp` was false. MOVE appeared without a destination. About 0.4 s later the group was local, the command was empty and the engine still had no destination. It stayed that way for the full 12 s. PATH and MOVE were enabled. There was no task, forced speed or active weak pose. All 11 orders issued while both were local worked, including the six delayed controls. This is evidence of a sufficient timing hazard. It cannot retrospectively prove the precise cause of the first miss.

At `8a99cf3`, keep the immediate return and cleanup assertions. Require the unit and its group to be local before giving one Move. Keep the same destination, distance and 12 s test. There is no artificial delay or gameplay retry. A mission ordering a soldier midway through a transfer can still lose that order. Also check a returned STOP without a replacement order in play.

### Regression checks and limits

- HEMTT check and build, harness self-test and all 55 analyzer tests passed. [Opening regression](../../tools/test_harness/bcombat_test.VR/tests/opening_fixture.sqf) covers cost, unknown bones, ties, existing views, a blocked opportunity, fresh evidence, hidden movement, changing focus, task refresh, locks, strong mission stance, an edited route, interrupted startup, physical rise and a replacement Move. The focused run `a654bc39` passed all five tests including [HC locality](../../tools/test_harness/bcombat_test.VR/tests/test_hc_locality.sqf).
- A first test with a strong crouch failed in all three repetitions of `9d2b9308`. Arma retained the weak Up request under the strong pose. Releasing the strong order revealed Up despite no peek tag. Weak AUTO on refusal fixed this. The opening test passed three repeats after the correction. One separate Halt check observed two of three points screened on the fixture actor before the decision. Isolated repeats passed 8/8 on the master PBO and 8/8 on the candidate. Leave that one-off geometry miss unattributed.
- The opening read in the focused server and transfer fixtures took about 12 ms for 100 consecutive artificial crouch reads. Up to nine probes on a crouched offer in addition to the initial muzzle test, up to fourteen from prone if both options are feasible. The higher cost only occurs after the usual lull and eligibility checks. This measurement is not a frame budget for whole squads.
- The corrected transfer test passed three focused runs (`ff690cbc`) and the next automatic suite (`5ca99478`). The latter finished 78/79. In `test_fire_bearing`, the first live shot produced no bearing record. Dependent assertions indexed the missing record and produced 111 harness diagnostics. The actor had MOVE and PATH disabled and the group was in BLUE. The new posture logic was ineligible. This test and the fire-bearing implementation are unchanged. It passed three fresh runs each on the master and candidate PBOs. The reason for the missing record is unresolved.
- Final complete run `9678f6a8` on a quiet host with `--hc -j 6 --timeout 600` passed 79/79, no skips or script diagnostics. It included the original fire-bearing check and the corrected HC transfer. The playtest kit contains the same PBO as the tested build. The viewer was checked against the logs and its controls exercised programmatically across all 138 pairs. Visual rendering in a browser and human gameplay remain unverified.

### General behaviour

The broad `python3 tools/run_tests.py ab --base master --head . -j 16 --timeout 1500` run `ab1-99fefffb0c55` used clean `6fa9a17` and the same gameplay binary. All 159 scenarios across 33 benchmarks completed, 652 assignments per build, 3,528 comparable metrics with 3,369 measured on both sides. The analyzer verified the manifest. Treat the single broad comparison as descriptive. The focused A/A is not a control for unrelated scenarios.

Ordinary walking peeks responded on every visible and screened arrival on each build and never after a replacement. Player-squad Halt recorded zero cover moves when off and three when enabled on both builds. The RED fight without damage fell from 19.10 to 8.15 west shots per soldier while the damaged and heavy encounters rose from 13.60 to 15.65 and 16.40 to 21.50. Limited-speed advance gained 30.5 m with shots falling from 26.4 to 8.0. YELLOW team shots dropped from 43.6 to 19.0. The damage case against vanilla opposition fell from 46.25 to 18.90. None of these results identifies which shooter had a posture choice.

### Follow-up firefights

The [repeat comparison and same-build controls](../benchmarks/held_field_checks/index.json) on checkout `c6d46b4` used `ab1-82f29da09925` and `ab1-a45dacb71936`. Replay each with the following filter. Use head `4a6fe43` for the A/A pair.

```sh
python3 tools/run_tests.py ab --base 4a6fe43 --head 99b8986 \
  -k bench_attack,bench_advance,bench_lull \
  --scenario attack_red,advance_limited,teams_200m_yellow,vanilla_180m_damage \
  --repeat 3 -j 18
```

The table gives mean shots per west soldier across two trials in each of three missions per scenario. Keep the first, single-pair differences above alongside these repeats.

| Encounter | Master | Candidate | Master A/A |
| --- | ---: | ---: | ---: |
| Limited advance | 16.78 | 13.82 | 12.57 / 19.57 |
| RED | 16.07 | 18.30 | 19.95 / 20.55 |
| RED, damage | 10.00 | 12.92 | 13.70 / 11.55 |
| RED, heavy | 19.03 | 20.78 | 18.12 / 19.63 |
| YELLOW teams | 31.37 | 28.50 | 33.50 / 30.82 |
| Damage against vanilla opponents (up to v1.29 these were still stopped to fire by the danger fallback; build against build is unaffected) | 19.00 | 24.55 | 26.82 / 20.50 |

The initial large reductions do not establish a general loss of participation. YELLOW paired differences were +2.95, −14.90 and +3.35 shots. The RED no-damage result and the vanilla-opponent result changed direction. In damage-enabled RED, west shot more and also spent a greater fraction of samples exposed in all three pairs (mean 17% → 31%). The master A/A exposure shift was similar in magnitude in the opposite direction (39% → 26%). Neither shots nor exposure alone demonstrates better fighting from cover. Retain the short and opposed openings as the more direct concerns.

## Playtest decision

These were the checks proposed before the two follow-ups. The release decision covers the combined build.

Compare this one candidate against master with **Initiative in Lulls** on. Start with the ordinary crouched barrier. Then add a brief obstruction, rising fire, a second direction, a different assignment and a new Move. Try a working edge, lower wall and full wall. Watch the actual transition and time back in action, exposure under damage, oscillation, reaction to new fire, separation and return to the edited route. Include player orders, Zeus, hosted MP, JIP and HC handover. In debug levels `7,70`, compare `opening`, `peek enter`, `peek refused`, `peek clear` and movement ownership. Add `3,6,8` for sight, task and fire safety.

A useful check from behind a wall should not turn into routine standing in front of a live gun. Conversely, repeated disengagement on a light pass deserves attention. The third contributor’s earlier light-pass exception at `0a5b5bc` failed to improve the pressure panel. Keep posture selection and movement release separate until there is evidence that a different trade improves the fight. No high kneel, cover-to-cover travel or general release adjustment here.

The local replay files live under `tmp/synthesis/` in the synthesis worktree. `view.py` reads the original worker logs, checks shot and link counts and writes the 23-scene viewer. `recount.py matched noise` measures the opening windows. `outcomes.py matched noise lanes lanesNoise` prints the assignment counts. `native.py` and `roundtrip.py` are local diagnostic overrides. The archived four-file comparisons can be analyzed without those logs. Only the maintainer can accept gameplay or authorise integration.

## Release and integration

On 20 December 2026 the maintainer confirmed the **full playtested build** for v1.28. This covers the synthesis `4cae5aa`, [edge walk](cover_edge_response.md) `6123611` and [native lean](native_lateral_adjustment.md) `6a85e8e`. The last revision built the same PBO as `978a05c`. Merge `29bd512` has the same tree. Release preparation `400184a` changed the version, settings test and descriptions, with no change to gameplay or defaults. The [previously accepted Halt, movement and peek changes](using_cover.md#combined-playtest-and-integration) also ship here.

Ordinary rises and the right-edge walk use the existing opening comparison. Native Lean and the stopped-round trigger are **off by default**. Acceptance applies to the build. No separate human results were supplied for either switch position, damage, other weapons, remote appearance, interruption by Zeus, JIP or transfer before the first stride. Monitor actual exposure, displacement and compliance after orders.

### Verification on the release build

HEMTT check, build without binarisation and the three harness self-tests passed. The dedicated server and HC ran the full suite twice with six workers and once with twelve. Logs are local under `tmp/release_128/`.

- `a9210756` passed 80/81 including locality, with zero script diagnostics. In `test_attack_cover` K1, a moveTo issued twice timed out after 18 s with 14.4 m left. This run failed.
- Three isolated repeats per build passed 2/3 on each. Pre-merge `4a6fe43` (`36369a78`) reproduced K1 with 18.2 m left. The release build (`4d432a8e`) failed K2 once when the preempted soldier continued from 3.1 to 1.5 m short. The [earlier controls](../research/benchmark_reliability.md) and the same stopping failure on `6123611` (`28f92317`, two of three) establish prior occurrences. Rates remain uncertain.
- `c3dfe818` passed 78/81 with zero script diagnostics. K2 did not get running. The HC fixture failed to offer a right lean before transfer, a previously seen setup failure. In the separate local `test_opening`, the task, owned STOP, peek and speed cap cleared but the actor missed the replacement Move distance criterion within 12 s. The latter failure recurred once in six isolated missions (`9325393d`). Keep it separate from a still-active fire pause.
- `72982b39` passed 80/81 with zero script diagnostics. Both movement tests passed. Only the same HC setup failed. The three full runs recorded the same settled start, STOP, permission and fresh sight, but only the first offered LeanR. The two missed offers provide no evidence of restoration during an actual lean transfer. All three full runs failed overall.
- A local diagnostic copy of the opening fixture (`f6cf2093`, same PBO) added half-second observations after the Move. All ten passed. All 144 samples showed MOVE, no forced speed and no owned STOP. One successful sequence still had 17.67 m left at 10.47 s against a requirement to get within 17 m in 12 s. The original miss remains unexplained.
- In the final focused repeats (`30dd58ea`) both opening and ATTACK passed 3/3. HC locality passed 2/3. The other run again offered no lean before transfer. No script diagnostics. All three times the fixture established a lean across these six full and focused runs, locality passed. The absence of an offer in the other three still leaves a coverage gap. Preserve both the refusal and the restoration checks.
- The maintainer authorised release of this build. The decision retains the intermittent results above. No gameplay or assertion was changed to obtain a pass. All 55 offline analyzer tests and the 12 archived file checksums passed.

The [archived comparisons](../benchmarks/release_1_28/index.json) used clean checkout `400184a` for the missions. Each scenario ran once per side on separate servers. The offline analyzer verified all manifests and found no excluded runs. Counts below follow original base → head. With `--baseline 400184a` the analyzer reverses the A/B order. Actors in the same mission share events.

| Test | Earlier build → release | Release against itself |
| --- | --- | --- |
| Opening recovered while holding, at least one linked shot with two torso points screened | 0/6 → 3/6 | 4/6 and 3/6 |
| Edge encounter, protected responders | 0/9 → 4/9 | 2/9 and 1/9 |
| Changing threats at the edge, protected responders | 0/9 → 1/9 | 0/9 and 1/9 |
| Three metres towards the order in the RED opening panel | 4/8 → 4/8 | 5/8 and 3/8 |

- Defaults against `4a6fe43` in `ab1-d617aafe909a`, same-build `ab1-8e84cef2a4ba`. Run `tools/run_tests.py ab` with `-k opening,edge_response -j 10`. All 15 non-RED opening assignments per side made the next three metres. Across the whole encounter, assignments with a protected link fell from 3/9 to 1/9 in opening_hold and 3/8 to 1/8 in opening_attack. One release actor ended the latter with STOP and a movement claim. The new opportunities carry exposure and no general ATTACK improvement is established.
- Optional lean against corrected `f8f392b` in `ab1-c8b321779009` (`-k lean -j 8`, no matching A/A). The fixture enables lean on both builds and requires functions absent from pre-merge master. When the wall appeared with firing permission, protected responders rose from 1/9 to 6/9 and wall shots fell from 133 to five. With the wall already up both scored 6/9. No leans on ordinary approaches (4/9 → 3/9 protected responders) or crossings (3/9 each). Keep the narrow timing effect separate from ordinary incidence.
- Earlier independent checks on `6a85e8e` implicated lingering smoke in loss of contact at reused sites. Personal acquisition fell to 19/27 on reuse versus 27/27 after a 400 m shift. All 12 misses across four treatments followed a throw with VIEW blocked and FIRE clear. Keep the failed observations. Use fresh sites for independent comparisons.

HEMTT 1.22.0 produced `releases/bcombat-1.28.0.zip` with `release --no-bin`. Verified the signature against the included public key, the PBO against the test build, all nine files against the release directory, ZIP CRCs, latest copy and SHA-256 sidecar.

| File | SHA-256 |
| --- | --- |
| bcombat_main.pbo | `c38e7775d3061c6343d8e1bde65847d5537fff6368a6f9ec3cad7e6e5d0c11b2` |
| bcombat-1.28.0.zip | `1eaf5e82dc6c35c78337bbd1b1063c3d2bf654120df7cafb8709745f0153118c` |
