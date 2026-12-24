# Moving through a leader’s pause

[Movement fluidity](../decision_roadmap.md#movement-fluidity) · Merged in `8b239cc`, released in v1.29 · 22 December 2026 · `codex/movement_fluidity` from `0aa4540` · [Long strides](long_strides.md) replace it while that setting is on

## Before implementation

The maintainer misses seeing several members advancing together. In [earlier trials](perceived_evidence/timing.md#what-happened-in-town), reissuing follow regardless of leader speed helped open travel but hurt some urban stragglers. On this base, [maintenance](../../addons/main/lib/maintenance.sqf) can refresh a follower already moving when its leader exceeds 1 m/s, but always excludes paused leaders and assignments. The separate unstuck helper declines active MOVE. Existing [formation tests](../../tools/test_harness/bcombat_test.VR/tests/test_formation_refresh.sqf) protect an edited waypoint, personal orders, locks and claims.

## Plan

Compare continuing an existing stride with renewing the same formation relationship. Try requiring a measured break, then opening a longer opportunity on a useful forward leg through a pause or missed start. Test one short FORMATION PLANNED destination toward that leg in isolation. Verify body progress and the next order before crediting it. Reproduce the old helper only on disposable test AI. Never hand a route point back as a private order.

| Situation | Expectation |
| --- | --- |
| Live forward formation plan and leader pausing | More concurrent travel and fewer missed starts |
| Active shooter, usable view, high suppression, ATTACK | Leave the engagement alone |
| Assignment without a view, previous fight over | Reconsider progress without clearing the assignment |
| Wrong duty, route edit, owner, player, locality or mission lock | No command based on that plan |

Use the existing unscheduled background admission and recheck at dispatch. No movement claim, persistent order, animation, saved AI override, new tick or change to cover decisions. If a local progress sample helps, expire it on a stale observation and discard on locality loss. Test these boundaries live, including the edited route. Run HEMTT, offline tests, dedicated server with HC and a paired benchmark with same-build control. Trace progress through open ground, obstacles, contact, reassignment and a turn. A frequent command with no useful motion, lost orders or newly idle shooters calls for a different choice. Leave human judgement of pace and spacing open.

## Playable candidate

**Playtest the assertive renewal first.** Gameplay `79c812f` is on by default on this branch. No new setting. The benchmark is in `671b1a6` and `1778692` adds a regression for the assigned lane. Only `79c812f` changes gameplay. The change is confined to [predicates](../../addons/main/lib/predicates.sqf) and the existing [maintenance issuer](../../addons/main/lib/maintenance.sqf). It can be removed without any cover-side changes.

Two observations changed the choice. Waiting for a measured break left too many soldiers stationary. Giving Arma a short destination on each pause made strides less choppy but gave up progress on the turn. Renewing the existing relationship produced a conspicuous change without borrowing movement. The cost is visible in stops and a much higher command count. A straight-line win does not establish smoother animation. Watch it from ground level.

### Decision and delivery

- The soldier must already follow the same native leader by both queries, under MOVE and FORMATION PLANNED. The leader must also have MOVE and LEADER PLANNED matching an active MOVE waypoint within 3 m, with over 40 m and the completion radius left. Require local group, active local AI, COMBAT, no forced speed, AUTOCOMBAT, reposition permission and background movement admission for both.
- Carry on if the follower’s planned leg is at most 8 m. Otherwise renew if the leg would cut distance to the active goal by over 5 m. This compares projected gain against a fixed margin for interrupting the engine. Preserve the old longer-leg option through a bend with leader speed above 1 m/s and plan over 20 m. At equal thresholds, keep the current stride. This uses the actual formation destination, which can be much farther away than the current physical slot.
- Yield above suppression 25, with an attack focus, in the three seconds after a shot, or during a continuing burst. For an assignment require no personal sighting in the last three seconds and a usable perceived anchor with a closed VIEW ray. Missing evidence protects the assignment. At most one extra ray, after the ordinary checks. Neither colour changes the rule. Never clear a target.
- The [existing unscheduled issuer](../command_ownership.md#22-outside-the-task-registry-side-systems) gives one same-leader `doFollow` per eligible maintenance pass, also during a leader pause or a missed start. The old unstuck helper stays guarded. No leader command, speed or AI override, route replay, task, trigger, claim or stored progress. Release and locality need no cleanup. The hand-back pass still skips refresh. The next pass must see a live formation route from scratch. The new policy cannot recover a leader, a self-led straggler, an unresolved ATTACK or a jam that needs new pathfinding. It makes no claim to identify an unobservable remote order.

## Paired trial

[The fixture](../../tools/test_harness/bcombat_test.VR/bench/bench_stride.sqf) sends six original west actors in COMBAT north over open ground, around staggered walls or against two fixed east defenders at 170 m. All four lanes run concurrently in one mission, 3 km apart. Contact uses a supplied sighting in each direction. Units are invulnerable. At 24 s remove the opponents, then move the current waypoint east at 47 s and sample until 75 s. No forced leader pause. Use the natural stops in every trial. The tactical choices and cover settings remain on ordinary defaults. This is a VR pilot without casualties or a real-town test.

```sh
python3 tools/run_tests.py ab --base master --head master -k bench_stride --repeat 3 -j 6
python3 tools/run_tests.py ab --base master --head . -k bench_stride --repeat 3 -j 6
AB=.hemttout/test/ab
python3 tools/analyze_benchmarks.py "$AB/ab1-4cd02764730e" --report tmp/fluidity/aa.md
python3 tools/analyze_benchmarks.py "$AB/ab1-6ad132b07f24" --noise "$AB/ab1-4cd02764730e" --report tmp/fluidity/ab.md
```

Both runs were clean. The analyzer accepted 13/13 metrics, 12/12 trials measured for each side and metric, with matching A/A coverage and no exclusions. Each repeat is one pair of fresh missions. Master was `0aa4540`, mounted mod digest beginning `1e1cdbecd8e6`. The A/A fixture was staged in a dirty `9d94e84` checkout, with the identical mission digest `00620c904634` as clean `79c812f` supplying A/B. Candidate mod digest `f3de7840ab6d`. Arma 2.22.154089, CBA 3.20.0.261124. These ranges describe three repeats on a shared host.

| Per squad, master → prototype | A/B | Range of paired mean change | A/A mean change |
| --- | --- | --- | --- |
| At least four northbound above 1 m/s before the turn | 12.9 → 23.4% | +5.6 to +17.5 points | −0.8 points |
| Mean north gain | 54.3 → 58.7 m | +0.4 to +8.0 | +2.1 |
| Slowest north gain | 40.6 → 46.3 m | −1.0 to +13.5 | +3.3 |
| Mean east gain after edit | 24.8 → 35.6 m | +8.0 to +12.8 | −3.2 |
| Slowest east gain | 8.2 → 12.5 m | +3.0 to +6.0 | −1.7 |
| Formation renewals over 75 s | 22.3 → 57.5 | +31.8 to +37.0 | −0.9 |
| Time to gain 1 m after 24 s, capped at 23 s | 7.5 → 6.5 s | −1.8 to −0.08 | −0.7 |

After the edit both leaders’ plans matched in all 12 trials per side. Of 72 original actors per side, 68 → 70 gained at least 5 m east and 51 → 60 gained 15 m. A correct plan still leaves a poor tail. The mean of each soldier’s longest continuous stride changed little, 21.8 → 22.4 m.

| Lane, 3 squads per side | Four northbound | Slowest north (m) | Gain from 24 to 47 s (m) | East (m) | Shots per squad |
| --- | --- | --- | --- | --- | --- |
| Open | 30 → 53% | 70.6 → 91.8 | 40.5 → 51.7 | 21.9 → 30.1 | 0 → 0 |
| Walls | 15 → 29% | 55.6 → 68.1 | 31.2 → 41.4 | 13.4 → 36.6 | 0 → 0 |
| YELLOW contact | 6 → 11% | 33.0 → 29.2 | 29.6 → 34.0 | 29.2 → 36.1 | 151 → 157 |
| RED contact | 1 → 1% | 3.0 → −3.8 | 16.9 → 6.6 | 34.6 → 39.4 | 150 → 157 |

**Contact remains mixed.** RED members showed ATTACK in 538/792 → 575/792 actor samples between opponent removal and the edit. The first candidate renewal in each RED squad appeared only at 46.35–46.61 s, so a bad early outcome does not establish that the intervention delayed them. In YELLOW, the third master mission advanced farther before the turn than the prototype. Only one candidate issue coincided in the sampled traces with a target assignment. These trials say little about the value of the new assignment gate itself. The separate blocked and open regression tests exercise it directly.

### Are extra starts useful?

The replay uses approximately half-second samples with positions rounded to 0.1 m. These additional counts use the rounded tracks. They can differ slightly from full precision. Keep all frames and actors nested in each mission.

- After north speed over 1 m/s within the last seven seconds, a leader gaining or losing under 0.3 m/s north counted as paused. Three followers still advancing occurred in 119/291 → 149/282 such samples. Around the walls alone, 36/95 → 60/107. Lateral travel can look like a pause.
- Four advancing for three consecutive intervals rose from 44/1,056 to 80/1,056 squad samples. The same-build sides had 50 and 51. After slower starts, 61/77 → 101/115 observed renewals were followed by at least a metre north by the first sample more than three seconds later. This counts issues before 43 s with no interval above 1 m/s in the preceding two or three samples. The 14 candidate misses matter. An issue can coincide with spontaneous recovery.
- Between 1.5 and 45.5 s, a single sample at or below 1 m/s north between faster samples occurred 28 → 85 times, including 22 → 72 in the two quiet lanes. That is 2.90 → 7.74 per 100 seconds advancing or 0.78 → 2.19 per 100 metres advancing. The issue counter rose in that or the preceding sample for 22/28 → 72/85, mostly in the preceding one. Some are short interruptions or turns. Sampling cannot prove a full stop, an animation defect or causation.

## Separate diagnostic controls

`python3 tmp/fluidity/controls.py` put mission-only overlays into a temporary copy of the harness. Run `ab1-9cc20093aa0a` used `79c812f` on both sides, two repeats and four workers. Analyzer review `python3 tools/analyze_benchmarks.py .hemttout/test/ab/ab1-9cc20093aa0a --report tmp/fluidity/control.md` accepted 14/14 metrics with 32/32 measured on each side. No exclusions. Each of four missions has 16 squads. This fixture has a different digest `f3dfe0da5f42` and fixed sites per variant. Compare its variants within it only. Never count it as more repeats of the paired trial.

| Four missions, 16 squads per policy | Four moving | Mean / slowest north | Mean east | Edited leader plan |
| --- | --- | --- | --- | --- |
| Prototype | 18.3% | 55.6 / 45.4 m | 35.9 m | 16/16 |
| Wait for speed below 0.5 m/s and less than 2 m displacement since a recent check on the same route | 7.4% | 48.8 / 37.5 m | 28.4 m | 16/16 |
| During a pause request an 8 m FORMATION PLANNED leg toward the current formation plan | 15.7% | 54.7 / 40.7 m | 30.4 m | 16/16 |
| `25f808d` unstuck function with modern formation refresh withheld | 18.7% | 58.2 / 38.5 m | 11.1 m | 4/16 |

The short-leg control made 406 requests. It had 40 single-sample breaks to the prototype’s 78 in this diagnostic. This does not prove Arma accepted the leg or arrived. The old helper did better at the walls, gaining 85.5 m north against 67.7 m. All four such leaders missed the edit. For the 12 lost turns across open, wall and YELLOW lanes, all 60 nearby followers changed formation leader between the samples around their leader’s first recovery command. The historical test deliberately ran those personal orders on disposable actors only. The prototype never issues them.

### Protecting a running stride

A final mission-only comparison tested a 5.5 s gap between renewals while moving faster than 1 m/s and a stricter refusal at that speed. Neither restricts the first call on an idle soldier. `python3 tmp/fluidity/protect.py` ran `79c812f` twice with two repeats and four workers from `1778692` with local documentation changes. A separate standalone cover test ran alongside it. `python3 tools/analyze_benchmarks.py .hemttout/test/ab/ab1-ecb3571de936 --report tmp/fluidity/protect.md` verified the same PBO on both sides, fixture `d9e3c9a3588f`, 13/13 metrics and 24/24 measurements each with no exclusions. Each of four missions contributed four squads per policy. Keep these results separate from the earlier fixtures.

| Policy | Four advancing | Four for three intervals | Brief breaks per 100 m advancing | Mean slowest north / east |
| --- | --- | --- | --- | --- |
| Prototype | 22.7% | 109/1,404 | 1.77 | 47.4 / 16.3 m |
| 5.5 s gap while moving | 15.0% | 87/1,404 | 0.61 | 41.0 / 9.7 m |
| No renewal above 1 m/s | 9.4% | 34/1,404 | 0.21 | 39.6 / 6.6 m |

All 48 leader plans matched after the edit. Protecting every stride cost much of the desired overlap, particularly in the open. In the YELLOW contact lane the stricter condition actually had more concurrent movement, 10% to 4% on the prototype, in four samples of the scenario. Keep the 5.5 s alternative for a future comparison if the ground-level playtest finds the extra interruptions distracting.

## Checks and handoff

```sh
hemtt check
hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 tools/run_tests.py --no-build -k formation_refresh --repeat 5 --timeout 500
python3 tools/run_tests.py --hc -j 6 --save-log tmp/fluidity/full.rpt
python3 tools/run_tests.py --hc -j 6 --save-log tmp/fluidity/full2.rpt
python3 tools/run_tests.py --no-build -k test_perception,test_attack_codex --repeat 3 -j 2 --timeout 500
python3 tools/run_tests.py --no-build -k test_attack_cover -j 1
```

HEMTT and self-test passed. HEMTT used `XDG_DATA_HOME=$PWD/tmp/fluidity/hemtt`. The expanded formation test passed **10/10** fresh copies in two batches of five (`78af006f`, `b45446f5`). Before the added sightline check, `85a74ca2` also passed 5/5. The test covers fresh same-frame personal Move and Stop, changed and retained waypoint orders, ownership on both actors, the hand-back pass, locks, suppression, shots, continuing fire and the same assigned contact with and without a screen.

**Both full suites failed at 83/85.** Both passed HC locality and the formation test, with no skips or RPT script diagnostics. The same PBO ran throughout.

- `233641d6` saw a personal sighting on the screened friend in `test_perception`, so group-only contact failed. In `test_attack_codex` the required simultaneous native engagement failed to appear.
- `2865d7c4` passed perception. It again missed the engagement prerequisite. In `test_attack_cover` K2, the interrupted `moveTo` reached within 0.8 m despite a recorded stop and release. An interrupted cover trip running on is a real adverse observation. Preserve it for the cover owner.
- The perception actors have MOVE disabled. Both ATTACK cases have no MOVE waypoint and a PATH-disabled leader. None can admit the modified refresh. This rules out a direct command from this policy there, without resolving why those observations occurred.

The independent copies `c1f93a07` passed both `test_perception` and `test_attack_codex` 3/3 per test. The standalone cover trial `94b240ed` also passed. All isolated runs were clean. These successful copies do not erase the failures or determine their cause.

### Local delivery

The worktree’s ignored `tmp/fluidity/` holds the two checked ZIPs, logs, analyzer reports, readers and observer. The playtest ZIP `bCombat-movement-playtest-79c812f.zip` contains the unsigned mod, `PLAYTEST.md` and standalone `motion.html`. SHA-256 of `playtest/@bcombat/addons/bcombat_main.pbo` is `48831e7d7a2f613d00e393374287f3bad819969d6ce4dbfe8660d06ea804c1a6`. The replay exercised every scene, comparison and mission in Chromium. Inspect **Staggered walls / Old helper / Run 1** through the edit and **Contact · Red / Master / Run 2** for the slow restart. `bCombat-movement-evidence-79c812f.zip` retains the original run IDs, the readers and offline analyzer.

**Next decision** — Compare these crossings in human play against master. Check whether brief stops and gaps distract more than simultaneous progress helps. Keep a distinct personal order and an edited route in the review. SP, hosted play, Zeus takeover, JIP, transfers during a real fight and the combination with changes to cover remain open. No human play, release, push or integration.
