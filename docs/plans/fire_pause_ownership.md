# Returning fire from a cover stop

**Integrated on master in `3092c49` · released in v1.29.** See the [combined playtest and integration record](attack_tactical_authority_synthesis.md#integration-on-master). The original branch notes and measurements follow.

[Replacement Move](../decision_roadmap.md#what-to-do-next) · 20 December 2026 · Base `bfc8925` (v1.28) · `codex/fire_pause_ownership` · Playtest candidate

**[Revised results](#revised-implementation)** · A soldier can obey a Move sooner while the same engagement continues. Withdrawing riflemen and machine gunners also landed far fewer rounds. Judge that loss in play before accepting the change.

## Decision and scope

A soldier who receives a personal Move while firing from an established stop may acknowledge it immediately and still wait several seconds to move. Compare keeping the ordinary fire engagement on its existing timer with acquiring an additional speed lock. The chosen action is still return fire. Only its execution changes.

[Earlier controls](../workpad/after_1_28.md#when-the-soldier-owes-a-move) implicated the active fire task. A movement study (local ref `fc81209`, `docs/research/move_response.md`) restored speed during a personal withdrawal while leaving the engagement and targeting alone. Among nine cases per treatment the median time to displace three metres fell from 9.60 to 3.38 seconds. The experiment required recognising a changed order, and a later pause could take speed again. In a further v1.28 mission experiment the coordinator omitted the speed write at entry. Median time to displace three metres on withdrawal went from 8.77 to 4.82 seconds in nine cases per treatment, with 56 versus 21 linked rounds after issue. These induced encounters do not measure frequency. The same change could cost useful fire, especially when withdrawing.

## What changed

At the first eligible pause of a reactive fire task, keep the full duration without taking speed when the soldier is visibly in STOP under a cover claim, holding still below 0.5 m/s. Require an established hold, no lean or outstanding stop state and no overwatch. An ATTACK above a STOP, a travelling soldier, a short pause, a voluntary task and its later promotion keep the existing code. Check the command after targeting. Leave fire permission, line checks, movement locks, the choice to pause and weapon-specific timing with their current owners.

The [fire task](../../addons/main/lib/task.sqf) keeps the decision through refresh, target changes and sight loss. It may update its ordinary contact and inactivity checks without moving its hard end. Keep the physical stop flags and snapshot exclusive to an actual speed write. Sidesteps still require their own permission and cannot restore an unowned speed. The same cleanup drops the task on interruption, preemption or transfer. A successor decides afresh. Leave cover release, initiative, native targeting and other speed claims alone. No command classifier, new order, global cooldown or task cancellation on MOVE.

At `1a91508`, the priority on admission determines whether the task began as a reaction, even after a same-frame promotion. Recheck the actual stop at the first eligible pause. This can happen when sight returns after an initially blocked view. A prior physical pause leaves its `pauseKind` on the task through a sidestep, so it cannot switch to cover timing later. A lean in use or awaiting restoration excludes entry. The recorded hold needs a hold deadline as well as the movement claim. The [ownership inventory](../command_ownership.md#21-inside-the-task-registry) records the two lifetimes.

## Verification

HEMTT check, build with `--no-bin` and the harness self-test passed. The [focused test](../../tools/test_harness/bcombat_test.VR/tests/test_fire_pause_ownership.sqf) at `c67aa7c` passed its pilot and 10/10 fresh copies in two batches of five (`d0752366`, `fb8a6401`). It checks the 2.25 m/s mission limit, contact beyond the engagement minimum, same-frame escalation before entry, refresh and retarget after a Move, unchanged hard end, preemption, an independent successor on LIMITED, a later mission zero and a promoted voluntary engagement.

The full dedicated-server run `dbb95743` at `c67aa7c` passed **81/82** including `test_hc_locality`, with no skips or harness script diagnostics. The harness allowlists the Linux pre-mission `a3_characters_f` notice. [Player-squad Halt G](../../tools/test_harness/bcombat_test.VR/tests/test_halt_player_squad.sqf) reported “replacement needs a pending Halt” with sight age 32.074 s and `searched=false`. The [existing eligibility check](../../addons/main/lib/halt.sqf) requires under 30 s. The fixture uses BLUE and an unarmed enemy. The missing setup gives no result about a replacement during fire. No Halt change here. The unchanged Halt fixture passed 2/2 in isolation on the revised gameplay (`8b705e17`).

[Revised regression](../../tools/test_harness/bcombat_test.VR/tests/test_fire_pause_ownership.sqf) at `a2e3295`, gameplay `1a91508`. A real wall blocks initial sight for an automatic rifleman. Removing the wall lets the same stopped soldier engage with the five-second contact delay and no physical pause. Giving a Move before removing the wall restores the ordinary LIMITED pause and subsequent speed restoration. Both additions and all original cases passed the pilot (`6b469a58`) and 10/10 fresh copies in batches of 2, 2, 2 and 4 (`ed59975d`, `57d369cc`, `5b85ccb6`, `b6f181a8`). The revised build passed the static checks, build and offline self-test. Full verification of the revised code with the other playtest changes belongs to the coordinator.

## Comparing movement and fire

The first comparison at `c28eea0` and revised comparison at `1a91508` use the same [scenarios](../../tools/test_harness/bcombat_test.VR/bench/bench_fire_pause_ownership.sqf). Three missions per build with three lanes per scenario, 3.1 km apart. Each scenario uses a fresh site. Results retain all nine assignments per build, including soldiers who never moved. The mission supplies a cover stop by a wall and requests ordinary return fire against an invulnerable passive opponent. The cover minimum extends beyond observation. Full detail throughout. Voluntary initiative and automatic Halt Cover disabled for isolation. The comparison tests the command interaction given a settled hold. It cannot measure how often the interaction happens or the effect of incoming fire.

The Move or no-Move control comes three seconds after the request. The script samples roughly every 0.1 s for another 13 s. The times below are medians among successes, measured by reduction of distance to the requested point. A plan is the first matching planned or direct leader destination within 0.1 m horizontally. A linked round is a primary projectile fired strictly after the stimulus and matched once to an opponent’s HitPart by impact before cutoff. It can land on either opponent in the retarget trial. Damage was disabled.

### Variation on the unchanged release

Same-build control `ab1-bc5484baec1a` used v1.28 on both sides. Median time to gain three metres on withdrawal was 8.58 s (8/9) and 9.97 s (9/9), with 53 and 56 links. Forward medians were 7.98 and 7.77 s, 9/9 each, with 65 and 78 links. Mean exposed stationary fractions forward were 6.0% and 13.3%. The retarget panel had only one three-metre success per side, with 89 links on each. Neither side’s machine gunners gained three metres, with 80 and 90 links. All nine per side lost a later mission zero. With no order, all 18 stayed in the hold, with 116 and 112 links. Small link differences need caution. Only three missions supply each side’s nine actors.

### First implementation

At `ed1ce05`, only the first direct engagement at task startup could use cover timing. Comparison `ab1-844c6959f763` used the same gameplay at clean `c28eea0`. One support lane exposed a missed case.

| Order | Median to gain 3 m, v1.28 → first implementation | Median to gain 10 m | Primary rounds | Linked rounds |
| --- | --- | --- | --- | --- |
| Withdraw | 9.66 → 3.85 s, all nine each | 11.85 (7) → 6.28 s (9) | 120 → 21 | 66 → 14 |
| Forward | 7.45 → 1.96 s, all nine each | 10.87 (6) → 7.69 s (9) | 137 → 113 | 53 → 47 |
| Withdraw with refresh and retarget | 11.27 (4) → 8.11 s (5) | 8.56 (1) → 9.37 s (4) | 168 → 128 | 73 → 52 |
| Machine gunner withdraws | None → 4.17 s (6) | None → 6.54 s (6) | 465 → 164 | 80 → 25 |
| Mission writes zero before withdrawing | 8.23 s (8) → none | 10.36 s (7) → none | 97 → 212 | 54 → 96 |

**The price of moving sooner.** With no target change, the two rifle orders had a matching plan in 9/9 per build. The median to first reach 1 m/s fell from 7.47 to 1.69 s withdrawing and from 6.35 to 0.64 s going forward. For three metres of progress each mission’s median improved. On withdrawal the individual mission medians ranged from 9.08 to 9.89 s on release and 3.82 to 5.55 s here. Forward they ranged from 6.78 to 8.36 and 1.76 to 2.96 s. Only two candidate links forward and none withdrawing came from shots at 1 m/s or faster. Going forward, the average fraction of polls stationary below 0.5 m/s with an exposed chest rose from 12.1% to 37.6%. The soldier can leave the wall and stop again in the open. That exposure measure is a single FIRE ray from the original opponent.

**Repeated fire can still delay departure.** The retarget scene asks for the first target again 0.35 seconds after the Move and a second at 0.75 seconds. All nine per build retained the task through the target change. Every candidate saw the new plan and avoided another physical pause. Four moved less than a metre over the window and together linked 34 rounds. The regression explicitly requires that an independent successor can pause.

**Why the first implementation changed.** In every mission support lane 0 lacked sight at assignment. Those three candidates showed a physical pause at order time, stayed still and fired 151 rounds for 23 links. The six who had sight used cover timing and all gained ten metres but only two of 13 rounds linked. This was ordinary machine-gun fire. None of the nine were on overwatch. The sight check is at assignment, before the scheduled body, so it suggests why that lane differed without proving the event sequence.

**An independent lock remains effective.** All nine candidates kept the mission’s zero throughout the observed withdrawal and stayed put. The task ended at a median of 0.10 s as movement permission disappeared. All nine release actors lost that zero. Restoring the earlier snapshot cannot distinguish a subsequent mission write of the same value. The ambiguity remains in other physical pauses.

**Without a Move** all nine per build kept the hold without displacement, with 211 to 208 primary rounds and 119 to 120 links. Median remaining task life was 5.62 to 5.91 seconds. A hold alone cannot predict travel under ATTACK.

**Native attack.** When a subordinate’s group switched to RED at the reference time, all had entered on a settled stop. ATTACK appeared after the switch for nine release and eight candidate actors. Two and zero displaced three metres and the two sides linked 119 and 125 rounds. With RED enabled earlier, ATTACK was already visible at assignment for **0/9 release and 4/9 candidate**. Those four lacked cover timing, and their original tasks were already gone by the reference time. Six release and nine candidate soldiers displaced three metres. All kept the claim and ATTACK appeared in all 18 after the reference. The different starts preclude a matched test of established ATTACK.

### Revised implementation

At `1a91508`, taking speed is decided at the first actual pause, even if sight came later. Comparison `ab1-34c5114c2644` repeated the same stimuli against a fresh release run. All nine automatic riflemen now used the hold without taking speed. In lane 0, the three who lacked sight at assignment all gained ten metres in 6.47 to 6.62 seconds while scoring only two links on six primary shots. The focused regression isolates the delayed visibility transition.

| Order | Median to gain 3 m, v1.28 → revised | Median to gain 10 m | Primary rounds | Linked rounds |
| --- | --- | --- | --- | --- |
| Withdraw | 7.60 (8) → 3.88 s (9) | 9.97 (8) → 6.27 s (9) | 87 → 10 | 49 → 4 |
| Forward | 7.91 → 2.02 s, all nine each | 11.03 (6) → 8.26 s (9) | 139 → 124 | 66 → 47 |
| Withdraw with refresh and retarget | None → 7.23 s (7) | None → 9.66 s (7) | 203 → 71 | 99 → 25 |
| Machine gunner withdraws | None → 4.15 s (9) | None → 6.47 s (9) | 450 → 19 | 76 → 5 |
| Mission writes zero before withdrawing | 7.80 s (9) → none | 10.27 s (9) → none | 80 → 214 | 35 → 124 |

All 45 orders per side had a matching plan. All 45 revised soldiers entered cover timing. The mission zero remained in every poll for all nine affected candidates, and all nine release soldiers lost that zero. On the ordinary rifle withdrawal, mission medians to gain three metres ranged from 7.18 to 8.41 s on release and 3.79 to 3.92 s on the revision. Median time to reach 1 m/s was 5.75 and 1.69 s. Only three withdrawing riflemen linked a round on the revision, down from all nine. Going forward, the mean fraction of exposed stationary polls rose from 12.95% to 32.72%, increasing in all three missions. No projectile fired at or above 1 m/s linked in the five ordered scenes on either build.

All retarget requests kept the original task on both sides. Even without a physical pause, one revised soldier stayed in place firing for ten links and a second gained only 2.66 m. Another release soldier displaced three metres while gaining less than that towards the order. The two comparisons' different retarget success counts caution against attributing the full change to the delayed-contact correction.

**No new order.** Both sides remained in all nine holds with zero measured drift and similar shot counts (211 and 209). Links fell from 131 to 107, lower on the revision in all three missions. The first comparison had a slight increase. Retain the possibility of a firing cost even without a Move.

**Native attack.** Early RED again gave different starts. One release and three revised soldiers already showed ATTACK at the request. Of those three, two had a physical pause at the reference time and one showed cover timing. That last soldier displaced up to 21.9 m with the claim still present at cutoff. The request can refresh an existing task and the command can change before first engagement. The benchmark did not record which command the first pause saw. This case cannot establish how a soldier entering under ATTACK behaves. With the later RED switch all 18 showed ATTACK, none displaced three metres, and links were 118 and 112. Keep an eye on closing distance, assigned targets and resumed duties in play.

## Reproduction and handoff

The [archived inputs](../benchmarks/fire_pause_ownership/index.json) include both comparisons and the common same-build control. The analyzer verified all manifests without exclusion. The original mission digest begins `781e4b226532` in all three, with 72 rows per side per run. All 229 metrics had matching coverage and A/A evidence. The first comparison measured values on both sides for 217 and the revision for 216. A missed distance remains a miss and contributes no time. The tables use medians of non-`na` times in each scenario and build, sums of shots and links, and original repeat numbers for mission comparisons. The analyzer reports means.

Arma 3 2.22.154089 and CBA 3.20.0.261124. Mounted mod and main PBO SHA-256 prefixes respectively were `cb8c138fd9da` and `c38e7775d306` for v1.28, `7cbe523fddcc` and `11712dc59f82` for the first version, `43d451098700` and `1e498b1ee3c2` for the revised version. To repeat the original commands use the clean checkouts named above with master pointing to `bfc8925`. The new regression at `a2e3295` changes the test mission digest after these benchmark inputs were frozen.

```sh
hemtt check && hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 tools/run_tests.py --no-build -k test_fire_pause_ownership -j 1 --repeat 2 --timeout 500
python3 tools/run_tests.py --hc -j 6
python3 tools/run_tests.py ab --base master --head . -k bench_fire_pause_ownership --repeat 3 -j 6
python3 tools/run_tests.py ab --base master --head master -k bench_fire_pause_ownership --repeat 3 -j 6
A=docs/benchmarks/fire_pause_ownership
python3 tools/analyze_benchmarks.py "$A/ab1-844c6959f763" "$A/ab1-34c5114c2644" --noise "$A/ab1-bc5484baec1a" --baseline bfc8925
```

**For the combined playtest.** Use gameplay `1a91508` and regression `a2e3295`. The branch has no setting change. The coordinator owns integration and the combined checks. This work used automated dedicated-server observations only. Human checks remain open for actual player and Zeus orders, uninterrupted fire from a held opening, interrupted peeks, reassignment during fire, movement on a continuing route, renewed danger, multiplayer transfer and joining in progress. Especially compare a rifleman and a machine gunner leaving under pressure with one ordered to stay. Reconsider if the loss of effective fire, the extra exposed pauses or unintended departures outweigh the gain in obedience.

## Combined playtest

The evaluation combines the fire change and [opening test improvements](cover_test_reliability.md). Start from `codex/cover_response_evaluation`. The release reference remains v1.28. The evaluation has no new switch or version change. Master, the route hand-back decision and Native Lean's default are unchanged. Human acceptance is pending.

### Integrated checks

- The gameplay PBO SHA-256 is `1e498b1ee3c2a868062bc2e228879a7a7c84d5eab407811c74d2e92ad3621840`. HEMTT check and build without binarisation, harness self-test and 55 analyzer tests passed. The 200 inputs in `addons/`, `.hemtt/` and `tools/` were compared byte for byte with the staging run. The runner used the same PBO.
- The earlier combination of `c28eea0` and `e5ee1c7` passed 81/82 in `0fd21c40`, including locality, with no script errors. The K3 native ATTACK moveTo timed out before establishing a hold. The earlier gameplay-only suite also missed a player-led Halt setup where knowledge was 32.07 s old against a 30 s gate. Keep both observations alongside the [v1.28 verification](fighting_from_cover.md#verification-on-the-release-build).
- Revised full suites `c250acd6` and `53c7d3ef` each passed **81/82**, including HC locality, with zero script diagnostics. Both failed `test_attack_cover` K2. The soldier did not get running in the required window before the intended interruption. The v1.28 run `c3dfe818` recorded this same failure.
- Five fresh isolated runs on each PBO gave **4/5** on v1.28 (`bd435b4a`) and **2/5** on the candidate (`601e4c11`). The release missed the K1 arrival or abandonment check once. The candidate missed it twice, and once the K2 soldier stopped only 3.3 m short of the destination after interruption. These checks exercise native ATTACK travel before an established hold. The changed firing branch requires an established hold. The sample cannot settle whether travel reliability changed. Keep the original deadlines and the failures visible.
- In an additional dedicated server → HC → server check, three actors transferred while their reactive task was using the cover STOP for timing. Two had a replacement Move and one retained STOP. The HC saw no stale fire task, speed snapshot or AUTOTARGET lock. It read unrestricted speed even for the actor whose server had a 2.25 m/s cap. On return, all three had their original server speeds, including 2.25, and gained 17–22 m toward fresh orders in 12 s. This does not establish that Arma transfers mission speed limits or existing orders between machines.
- The observation kit's six setups all reached held direct fire in a headless check (`a5ce2776`). A screen initially hid the automatic rifleman's target. In the first candidate he received MOVE but stayed under a zero cap. On the revision he gained 18.1 m in 14 s. Both the no-order actor and the actor given a Move under a mission zero stayed put. In the retarget scene the soldier did not advance even without a speed limit. These are individual observations. The single-player camera and action menu need a client.

### Wider comparison

The comparison used the unmodified benchmark checkout at `bfc8925` with one run per side and same-build reference `ab1-ca027ec660d1`. In `ab1-3c1f70c45d9d` the initial gameplay at `c28eea0` completed 23 scenarios, including the hold, opening, edge, lean, lull, advance and ATTACK cases. The analyzer found 798/798 metrics with comparable coverage. Even the same-build NORMAL advance varied from 98.55 to 46.80 m per west soldier. Read live differences alongside the controlled tests.

After the delayed-contact correction, `ab1-60d74f1fb80c` compared `1a91508` against the same release on twelve scenarios including the three RED attack cases, damage-enabled NORMAL advance, sustained fire, openings, edges, ordinary approaches with the lean enabled and a YELLOW team engagement. The analyzer verified all 378 metrics against the same-build control. No excluded scenarios. The two edge panels and lean approach retained 27/27 successful follow-up orders per side. Neither side stepped in the ordinary edge encounter. In the damage-enabled advance, mean progress was similar (57.05 → 58.90 m), but exposure rose from 17% to 29%. RED attack results varied in both directions. The wider panels give no consistent estimate of a field gain. Watch for exposure as well as firing lost to a faster departure.

**Do soldiers still fire if the order never comes?** The revision's first comparison recorded 131 → 107 linked rounds with similar shot volume. I repeated the [steady scenario](../benchmarks/held_fire_without_order/index.json) alone on the clean `1a91508` checkout with the same original fixture and PBO as that comparison. In six fresh missions per build, all 18 assignments per side retained the hold. Primary rounds were 424 → 425 and linked rounds 242 → 234. Linked rounds fell in three pairs, rose in one and tied in two. This narrows the concern about lost fire when stationary but cannot establish equivalent accuracy. Damage was disabled. For replay, use `--scenario steady --repeat 6 -j 6` with the focused benchmark and compare against the archived same-build reference above.

### What to play

1. At a steady stop with a working opening, watch a rifleman and an automatic rifleman return fire. They should still hold and contribute when no order arrives.
2. During that engagement give a personal Move away from the wall, then try an advance past it in another encounter. Compare time to make ground, exposure and fire delivered. Repeat when a second target appears. Watch the soldier's actual movement even if the command changes immediately.
3. Try a shot initially blocked by the wall, a later mission speed lock, a normal walking fire pause, native ATTACK and an edited group waypoint. Include player and Zeus orders, before and after transfer. An unrelated STOP, overwatch and voluntary peeks must retain their own rules.
4. Filter RPT levels 6 and 70 on the AI owner for task and command history. Add 7 and 8 for stance and fire. Record whether the unit saw the target, which task held speed, what it actually did and which order it followed next.
