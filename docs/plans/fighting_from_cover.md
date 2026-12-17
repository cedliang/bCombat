# Fighting from an existing cover position

[P5a](../decision_roadmap.md#p5a) · [From arrival to the next opening](using_cover.md#from-arrival-to-the-next-opening) · 18 December 2026 · Contributor candidate · Base `4a6fe43` · Work `codex/fighting_from_cover2`

## Decision and scope

A soldier who has reached cover should fight from it. Under heavy fire it stays down. As the pressure falls it becomes more willing to act. If its crouch is blind to the threat it perceives, it rises to the posture that recovers the opening without leaving the spot. Then it observes, engages, ducks when threatened and stays responsive to orders.

The first version works only inside an existing hold, at the initiative opportunities that already exist. It compares continuing in the current posture, staying protected while recovering, a burst from the current posture and the ordinary firing peek. Engagement that already worked at the base is preserved.

**Unchanged.** Destinations, chained moves, release policy, hold durations, the 80 m separation limit, formation, selector J, lateral relocation and the P4a weights. No setting, controller, timer or command site is added. The order of existing discretionary decisions is unchanged. The high kneel is not implemented (see [below](#the-high-kneel)).

**Maintainer decision.** None blocks the playtest. A first build credited the engine's attack target. The measured cost under a native ATTACK led to its removal (see [results](#results-and-handoff)).

## Evidence before implementation

- **Confirmed at `4a6fe43`.** A holder could already stand up. The maintenance tick passed "holding cover" to `initiative_try`. The initiative fire option started `task_fire` whenever the enemy's `aimPos`, or the perceived anchor with a burst allowed, showed from the current or a higher stance. The task's peek then rose. In the base benchmark the rise lane averaged 0.8 peek entries. Suppression above `30 + 30 × boldness` cut initiative off entirely, so a holder could not choose to recover. Nothing weighed exposure, the age of the knowledge or a repeat look.
- **Confirmed at `4a6fe43`.** Both the initiative fire option and the peek tested the enemy's actual `aimPos`. A soldier would rise to look at an enemy that had moved away unseen, and decline to rise when its perceived position showed but the real enemy did not.
- **Confirmed at `4a6fe43`.** The fire pause holds a stationary soldier with `forceSpeed 0` for 5–10 s and does not look at orders. A Move that replaced the hold's STOP during a look waited for the pause to end before the soldier moved.
- **Verify, now confirmed by VR probe (December 2026, removed after use).** `targetKnowledge` last-seen stays about 0.03 s old for **6.5–12.5 s after line of sight is lost**, even behind a concrete wall. During that window the perceived position follows the real target, including a same-frame teleport. A sighting before the cover went up gave 6.5 s. When the engine had just set the attack target it gave about 12.5 s. An "unseen" move is therefore only unseen once the engine has stopped following. The tests wait for that before moving the enemy.
- **Verify, confirmed in tests.** After a rise re-sighted the enemy, the engine issued ATTACK in 9 of 10 copies in an attack-enabled group (6 of 10 in the final P4 copies). A scripted `doMove` under that ATTACK left the soldier in place in 1 of 10 copies.

## Change

### One perceived situation

`bcombat_fnc_hold_situation` (in [utility.sqf](../../addons/main/lib/utility.sqf)) collects only what the soldier perceives:

- the current stance, and whether it **works**: `bcombat_fnc_stance_opening` clears the muzzle probe at that stance's height and has a view from its eye height to the **perceived threat anchor**;
- the **rise**, the lowest higher stance that works, considered only if the current one does not, the current muzzle is blocked, the stance is not Up and the mission has not pinned it with `setUnitPos`;
- **screen**, the pelvis, spine2 and spine3 points hidden from the anchor by hard cover within the opening range, now and at the rise's eye height;
- knowledge age and the newest evidence time from `targetKnowledge`, suppression level and time since incoming fire, the quiet window, boldness, whether a burst is allowed, and how far the anchor has moved away since arrival.

### One comparison

`bcombat_fnc_hold_choice` scores every eligible option in the cover score's units. The highest wins and continuing wins a tie (`bcombat_fnc_utility_best`).

| Option | Score | Eligible |
| --- | --- | --- |
| Continue | 45 (`bcombat_cover_hard_low`, as Halt values a working opening) if the posture works, else 15 + 20 × (1 − boldness) | Always |
| Recover | 0.8 × suppression + 30 × the unexpired fraction of the quiet window since the last incoming round | Always |
| Suppress | 40 | A burst is allowed and the posture does not work. This keeps the base holder's burst. |
| Rise | 35 × (1 − age / 60) + 10 with a burst + 15 × boldness − (4 + 0.4 × suppression) per screen point lost − 30 for a repeat look within 20 s at a point less than 5 m away with no newer evidence − 5 per metre of anchor gap | A rise exists and suppression ≤ 60 (above that the peek refuses) |

Continuing with a working posture fires from where the soldier is, like the plain fire option. The suppression cut-off no longer applies to holders, since recovery is now an option they weigh. Non-holders keep the cut-off.

| Situation | Expected result | Reason |
| --- | --- | --- |
| Kneeling blind behind a barrier a standing soldier sees over, quiet | Rise | The look is worth more than patience. The barrier still screens most of the torso. |
| Same, suppression 50 with fire 5 s ago | Recover | Pressure outweighs the look and the exposure cost rises with suppression. |
| A low barrier the crouch already sees over | Fire from the crouch, no peek | Continuing with a working posture. |
| A full wall | Continue, no task | No posture has the opening. |
| No opening, the muzzle line is open up to the enemy's new cover | Suppress | Keeps the base behaviour. |
| Mission `setUnitPos` | No rise | Mission stance is a hard permission. |
| Hold fire | Nothing, no choice recorded | The existing gate. |
| The enemy moves unseen after tracking ends | Every input unchanged | Perceived knowledge only. |

### Execution and ownership

`bcombat_fnc_hold_try` (in [initiative.sqf](../../addons/main/lib/initiative.sqf)) runs the winner through `task_set` of `task_fire` at initiative priority. It adds no command site. The existing peek, engage and burst issue everything. Carrying on and recovering issue nothing. Every holder opportunity counts as an initiative attempt whatever it chooses, as on master. That back-off also keeps the next opportunity from following a hand-back at once (see [results](#a-chained-shift-after-the-hand-back)). The fire state records `fromHold`. The task's loop ends at its next check once the hold's `"move"` claim is gone, so a new order that replaces the hold's STOP also ends the fire pause. A more urgent fire request clears `fromHold` and keeps the engagement. `bcombat_hold_choice` (diagnostic) and `bcombat_hold_look` (the repeat-look memory) are per-unit local state cleared on locality loss. See [command ownership](../command_ownership.md).

The peek and the non-holder fire option use `bcombat_fnc_stance_opening` with the perceived anchor too, in a separate commit. The peek's in-progress sight check also aims at the anchor.

### Withdrawn: a look before leaving

A first build offered one look just before a discretionary release. In a four-repeat run it never fired. The brief forbids extending a hold to make room for the feature and allows reordering existing decisions only if an opportunity consistently disappears before evaluation. It was removed along with its plumbing and test.

### The high kneel

Not implemented. In the [timing comparison](../research/cover_participation.md#how-long-did-it-take-to-use-the-opening) at one barrier, the high kneel with a normal return gave 0/32 linked responses before 22 s against 25/32 for the ordinary rise. Extending the task restored sight for 27/32 but still gave no linked responses. Only a later conditional return reached 14/32. That later return requires leaving the adjusted pose beyond the task, which this version avoids. [Interruption](../research/cover_participation.md#exit-and-interruption) left soldiers travelling with an adjusted gait after orders. Mean time to gain 3 m was 15.06 s for the fine rise against 9.72 s ordinary. None of the cases tested here showed a decision that the high kneel would change and the ordinary rise could not. It remains a separate, reviewable experiment.

## Implementation and verification

| Step | Functions or files | Check and expected outcome |
| --- | --- | --- |
| Perceived anchor | `geometry.sqf` `bcombat_fnc_stance_opening`, `task.sqf` peek, `initiative.sqf` fire option | U1, U2: unchanged inputs and a rise that never sees the moved enemy |
| Posture choice | `utility.sqf` situation and choice, `initiative.sqf` `hold_try`, `task.sqf` `fromHold`, `unit.sqf` | P1–P6, R1–R7 |
| Locality | `unit.sqf` | `test_hc_locality` |
| Behaviour | `bench_hold_posture` | A/B and A/A below |

**VR regressions.**

- `test_hold_posture`:
  - **P1** blind kneel, no engine ATTACK: rises, stands, re-sights, the task ends, the peek clears, the hold continues on its STOP at the same spot (< 1 m).
  - **P2** low barrier: fires from the kneel with no peek.
  - **P3** full wall: continue, no task.
  - **P4** as P1 with native ATTACK allowed: only the hold's STOP and the engine's ATTACK appear, with no bCombat command against it. The claim stays underneath.
  - **P5** heavy fire then recovery: recover first, then rise.
  - **P6** burst without an opening.
- `test_hold_posture_rules`:
  - **R1** mission stance.
  - **R2** hold fire.
  - **R3** a replacement Move during the look: released within 1 s, moving more than 3 m within 12 s, the task ends and no peek remains.
  - **R4** threat lost: releases at once with no look.
  - **R5**, **R6** the enemy is killed or deleted while the soldier stands in the peek: the look ends, the peek clears and nothing follows.
  - **R7** behind a full wall the holder carries on. When the hold ends on a lost threat, an opportunity in the same frame finds the back-off and chains no shift onto the hand-back. It fails on `fafd2ce` with the chained `task_peek` and passes on `12b1e4f`.
- `test_hold_posture_unseen`:
  - **U1** holder: all perceived inputs identical before and after the unseen move. It rises to the old anchor and never sees the enemy. The task ends and the repeat-look memory stops a second look.
  - **U2** a free soldier gets the same treatment from the plain fire option.
- `test_hc_locality` checks the new state is dropped on transfer.

Short and sustained opportunities come from the benchmark lanes rather than separate VR cases. In the opposed lane renewed fire cuts each look short. In the rise lane the opening lasts until the hold ends. A changed bearing comes from U1 and the moved lane: the enemy moves 30 m east behind its own wall.

**Benchmark.** `bench_hold_posture` puts real soldiers through an approach and landing behind a 6 m HBarrier sunk 0.17 m (crouch blind, standing sees), 0.65 m (crouch sees) or a concrete wall. There are eight lanes: rise, low, wall, moved (unseen, after tracking ends), opposed (renewed fire), renew (four close passes from 20 s, usually after the first hold, so a fresh hold under renewed fire), order (a replacement Move during the first look from the hold, or at 16 s) and attack (RED, attack enabled, so the engine may give a native ATTACK). Observer ground truth (screen points and view from the eyes to the enemy) is computed separately from any decision input. The header in the [benchmark](../../tools/test_harness/bcombat_test.VR/bench/bench_hold_posture.sqf) defines every metric.

## Results and handoff

### Commits

| Commit | Change |
| --- | --- |
| `debf322` | Peek and initiative fire option aim at the perceived threat anchor (`bcombat_fnc_stance_opening`) |
| `606c39b` | Hold posture choice: situation, choice, `hold_try`, `fromHold` |
| `e7c7c76` | Tests P1–P6, R1–R4, U1–U2, locality and `bench_hold_posture` |
| `6b4317a` | R5, R6: target killed or removed during a look |
| `6ebb996` | Removes the attack-target term from the rise |
| `fafd2ce` | Benchmark order lane issues its Move during the first look |
| `12b1e4f` | Every holder opportunity counts as an initiative attempt. Adds R7 |
| `36efc2b` | Renames the look value constant to `bcombat_hold_look_value`, apart from the per-soldier `bcombat_hold_look` record. No behaviour change |

### Benchmark runs

Hold benchmark runs: `python3 tools/run_tests.py ab -k bench_hold_posture --repeat 10`, scenario `hold_lanes`, eight lanes per mission. The [wider comparison](#wider-gameplay-comparison) lists its own runs. Run IDs are under `.hemttout/test/ab/` in the worktree. Means are over all repeats. Permutation p-values (two-sided, 10,000 shuffles) compare repeats pooled across runs of the same pair.

| Run | Base → head | Purpose |
| --- | --- | --- |
| `ab1-a4bd2aff9b99`, `ab1-589cdea0ed94` | `4a6fe43` → `e7c7c76` | First build, with the attack term |
| `ab1-25894a1c2676` | `e7c7c76` → `e7c7c76` | A/A of the first build |
| `ab1-10b321a3b9a6`, `ab1-8d8c3f8fe759` | `4a6fe43` → working tree with the term at 0 | Attack-term variant |
| `ab1-d995f998bced` | `4a6fe43` → `fafd2ce` | New order lane |
| `ab1-c4aa0840c904` | `fafd2ce` → `fafd2ce` | A/A |
| `ab1-9837cb84bd6f`, `ab1-30ab9120e2be` | `4a6fe43` → `12b1e4f` | **Final A/B, 20 + 20 repeats** |
| `ab1-4477741bb8f3` | `12b1e4f` → `12b1e4f` | **Final A/A** |

### Final comparison, `4a6fe43` → `12b1e4f`

Twenty repeats per build. The A/A column gives the two halves of the same-build run. Seconds are within the 60 s window. Hits include shots fired after the hold ended, which dominate and swing between about 0 and 80 per repeat in every lane.

| Lane | Metric | Master | Candidate | p | A/A |
| --- | --- | ---: | ---: | ---: | --- |
| order | Seconds from the Move to 1 m of movement | 5.6 | **2.3** | < 0.01 | 2.2 / 2.2 |
| order | Metres moved 10 s after the Move | 7.0 | **10.5** | < 0.01 | 9.7 / 8.8 |
| rise | Seconds of clear view while holding | 3.0 | 2.5 | 0.52 | 2.2 / 2.5 |
| rise | Seconds to the first view during a hold | 10.2 | 14.2 | 0.01 | 9.7 / 9.9 |
| rise | Holds with no look at all | 3/20 | 5/20 | | 3/20 |
| low | Seconds of clear view while holding | 25.0 | 25.4 | 0.69 | 25.5 / 24.8 |
| wall | Hits (all after the hold) | 18.2 | 22.5 | 0.54 | 9.0 / 23.6 |
| moved | Seconds of clear view while holding | 1.7 | 2.6 | 0.15 | 2.2 / 1.9 |
| opposed | Seconds exposed while holding | 9.4 | 8.7 | 0.68 | 6.2 / 7.0 |
| opposed | Seconds standing while holding under suppression above 30 | 1.8 | **0.5** | 0.06 | 0.0 / 0.0 |
| opposed | Hits | 4.2 | 5.9 | 0.21 | 4.8 / 5.7 |
| renew | Seconds of clear view while holding | 7.4 | 8.0 | 0.83 | 8.1 / 5.3 |
| attack | Seconds blind while holding | 10.2 | 13.3 | 0.02 | 10.1 / 10.6 |
| attack | Seconds holding | 24.7 | 31.1 | 0.08 | 22.9 / 27.1 |
| attack | Drift while holding (m) | 8.1 | 8.6 | 0.86 | 4.6 / 7.1 |
| attack | Hits | 19.9 | 18.4 | 0.76 | 27.9 / 30.8 |

Posture changes, torso exposure and the enemy's shots show no difference beyond the A/A spread in any lane. Standing time differs only under a native ATTACK (below). Standing under suppression above 30 occurs only in the opposed lane, where it fell.

**Read the result.** On real landings the posture choice preserves master's engagement. Master already rose from a hold through the plain fire option. The decisive gain is order compliance: when the Move arrives during a look from the hold (8/10 repeats on each side in `ab1-d995f998bced`), the candidate starts to obey in about 2 s instead of the 5–9 s that master's fire pause holds it. Under renewed fire the candidate stood less while suppressed (opposed lane, 1.8 → 0.5 s, p 0.06). Otherwise its exposure was level. The VR cases, not the benchmark, establish the perceived-knowledge, pressure, mission-stance and repeat-look behaviour. Across the other benchmarks the candidate gained under heavy fire and after contact, and lost shots after damage on a loaded host ([wider comparison](#wider-gameplay-comparison)).

**Contrary results kept.**

- In the rise lane two of the candidate's 20 first looks came only in a second hold, at 32.5 and 39.9 s, and five holds had no look against three. The candidate's own A/A showed neither outlier and three holds with no look. A cautious soldier with no burst available is meant to wait. Watch for idle crouching in play.
- Under a native ATTACK the candidate held about 6 s longer (24.7 → 31.1 s, p 0.08). It was blind for about 3 s more of the hold (10.2 → 13.3 s, p 0.02, A/A 10.1 / 10.6) and standing for about 2 s more (3.8 → 6.1 s, p 0.06, A/A 3.8 / 4.3), both beyond the A/A spread. Torso exposure stayed within the A/A spread (13.1 → 15.1 s, A/A 10.4 / 16.1). Drift and hits were level.

### Wider gameplay comparison

`ab1-a8ecd2ae028b` ran every benchmark once, `4a6fe43` → `12b1e4f` (`python3 tools/run_tests.py ab --base 4a6fe43 --head 12b1e4f`). Every trial passed on both sides. The analyzer compared 3,360 metrics with matching coverage. Each change it flagged came from a single repeat, in `bench_advance`, `bench_attack`, `bench_cover_intents` and `bench_lull`. Those four were run again:

| Run | Base → head | Purpose |
| --- | --- | --- |
| `ab1-104209d6f0cb` | `4a6fe43` → `36efc2b` | The four flagged benchmarks, 8 repeats |
| `ab1-1ef9c13c7f2d` | `36efc2b` → `36efc2b` | A/A of the same, 8 repeats |
| `ab1-4c970c159637` | `4a6fe43` → `36efc2b` | `attack_red_damage` alone, 8 repeats |
| `ab1-edec6024f353` | `36efc2b` → variant | `attack_red_damage` alone: a look that does not end with the hold |
| `ab1-f229e009c3ae` | `36efc2b` → variant | `attack_red_damage` alone: the free soldier's fire option restored to master's test |

The noise is large. Over per-repeat means, the A/A found 20 of 301 metrics with p < 0.05 and the A/B only 2 of 297. Host load also matters. The four-benchmark runs keep many servers busy at once, and a scenario run alone behaves differently. A difference is reported below only when every candidate sample lies on the same side of both master samples, the standard run and the A/B.

| Scenario | Metric | Master (standard, A/B) | Candidate (standard, A/B, A/A halves) |
| --- | --- | --- | --- |
| `advance_normal` | Metres gained north in the 50 s after the opposition stops | 96.8, 84.5 | 119, 108, 102, 111 |
| `attack_red_heavy` | West rounds per soldier | 14.6, 17.8 | 26.5, 24.2, 19.6, 20.1 |
| `attack_red_heavy` | West survivors of six | 1.0, 2.5 | 2.5, 3.75, 3.31, 3.0 |
| `attack_red_damage` | West rounds per soldier | 28.5, 16.5 | 8.3, 13.4, 10.8, 13.0 |

The candidate squad takes up its advance again more readily once the contact ends, and under heavy fire it fires back more and loses fewer soldiers. A likely reason for the heavy-fire gain, not traced, is that master's suppression cut-off stopped a holder acting at all, where the candidate fires from a posture that already has the opening.

**Contrary: fewer shots after damage on a loaded host.** In the loaded runs of `attack_red_damage` the candidate also spent less of the fight under the engine's ATTACK (0.45–0.65 of samples against 0.74–0.75), more with no command (0.28–0.39 against 0.17–0.21) and more idle with knowledge (0.34–0.51 against 0.25–0.29). Idle time while holding cover did not rise, so the difference lies outside holds. Survivors and enemy losses were level. Run alone, master and the candidate were level over 8 repeats (`ab1-4c970c159637`): 16.1 against 15.7 rounds, ATTACK 0.82 against 0.79 and idle 0.25 against 0.27. Neither diagnostic variant changed anything against the candidate in its own matched run. Because the deficit did not appear when the scenario ran alone, these runs do not rule out either mechanism under load. Open.

**Contrary, weak: losses in `advance_normal_damage`.** West survivors were 5.5 and 5.62 on master and 5.5, 4.56, 5.06 and 5.25 on the candidate. In 4 of the candidate's 16 A/B trials the squad walked 74–122 m towards the enemy while firing 2–9 rounds per soldier, and lost up to all six. Master's A/B had the same kind of trial, a squad that hardly fired, twice (0 and 5.7 rounds).

**No consistent difference** elsewhere. In `bench_lull` the candidate's idle time with knowledge in `teams_200m_yellow` ranged from 0.52 to 0.88 across samples, and its A/B half matched master. In `bench_cover_intents` engagement, exposure and protection stayed within the spread. In the A/B, 3 of 32 candidate subjects in `live_choice_100m` were standing at the end and none on master. The A/A had none. The other benchmarks of the standard run showed only single-repeat changes.

### What changed along the way

**The attack-target term was removed.** The first build added 10 to the rise when `getAttackTarget` was the enemy. In 40 repeats per build the attack lane lost hits (27.7 → 20.9, p 0.09) and drifted further while holding (6.0 → 8.1 m). The same build was run in the A/A and the term-free variant. With the term at zero, 20 repeats matched master on hits (24.4, p 0.50) and drift (6.1 m, p 0.98). `getAttackTarget` is the engine's ordinary target choice, not proof of an ATTACK order. [Using cover](using_cover.md#attack-is-a-continuing-objective) already warns against inferring a live ATTACK from target identity alone. A trace showed the cause of the drift: after a look re-sighted the enemy, the engine's ATTACK walked the soldier round the barrier's end to fire while the hold's claim stayed underneath. It went east on one side and west on the other in matched repeats, sometimes before any bCombat task. That is native progress, left alone.

#### A chained shift after the hand-back

The second build recorded an initiative attempt only when a holder acted. Behind the full wall the holder carried on at every opportunity, so nothing backed off the opportunity after release. In the maintenance tick that handed the hold back, initiative found a free soldier and started a shift peek. That chained a move onto the release before Arma returned the soldier to its slot, often to a worse spot. A shift followed the release in 17 of 30 candidate repeats against 0 of 30 on master, and wall-lane hits fell from 30.9 to 17.4 (p 0.02). `12b1e4f` records every holder opportunity as an attempt, as master does. R7 fails on `fafd2ce` with the chained `task_peek` and passes after the fix. No shift followed a release in the 40 later repeats. The earlier reduction in exposure under renewed fire (opposed lane 9.0 → 6.6 s, p 0.03) came from the faster re-evaluation and did not survive the fix.

**The benchmark order lane was reissued.** Holds end by 17–20 s, so an order at 20 s measured the response after the hold. The order now comes during the first look from the hold, or at 16 s.

### Verification

`36efc2b` is the tested head. It differs from `12b1e4f` only by the constant's name.

- **Tier 1.** `hemtt check` and `hemtt build --no-bin` are clean on both, using HEMTT 1.22.0.
- **Tier 2.** `python3 tools/run_tests.py self-test` passes on both.
- **New tests.** `--no-build -k hold_posture --repeat 10`: `test_hold_posture`, `test_hold_posture_rules` and `test_hold_posture_unseen` each passed 10/10 on `12b1e4f`. The earlier 10/10 runs are superseded. On `36efc2b` each passed in the full suite.
- **Tier 3.** `python3 tools/run_tests.py --hc -j auto`, suite done, zero script errors and `test_hc_locality` passed with HC on both. `12b1e4f`: 78 passed, 3 failed. `36efc2b`: 79 passed, 2 failed. Each failure was repeated on this branch, and on master `4a6fe43` where shown:

  | Test | Failed in | This branch | Master | Failure |
  | --- | --- | --- | --- | --- |
  | `test_perception` | `12b1e4f` | 10/10 | — | A squadmate with no weapons and `disableAI "ALL"` gained a personal sighting. Initiative cannot act on such a soldier. |
  | `test_cover_launch_waypoints` | `12b1e4f` | 8/10 | 6/10 | Same messages on both: "hop pending plan at actual first issue", "duoCover now has followers" |
  | `test_hc_cover_launch` (`--hc`) | both | 2/5 | 1/5 | Same waypoint-panel messages on both |
  | `test_cover_followers` | `36efc2b` | 10/10 | 10/10 | The stop case: no claim while waiting, and a leader `doMove` on interruption. Passed in the `12b1e4f` suite |

  The launch and HC launch failures reproduce on master at a similar or higher rate. The perception and follower failures did not recur in isolation, the follower test on either build. Their cause under full-suite load is not established.
- **Standard comparison.** See the [wider gameplay comparison](#wider-gameplay-comparison).

### Risks and open checks

- **Native ATTACK.** The engine can walk a holder away from its cover after a look re-sights the enemy while the claim remains. This happens on master too. The final build neither adds to it nor fights it. Measured drift is high on both builds, 8.1 and 8.6 m. A related [open item](using_cover.md#attack-is-a-continuing-objective) stays open.
- **Cautious soldiers can stay blind.** The rise has to beat patience. A cautious soldier who cannot lay a burst may wait out a hold without looking. That is the intended temperament, but play should decide whether it reads as idle.
- **Fewer shots after damage under load.** On a loaded host, RED soldiers in `attack_red_damage` fired less and spent less time under ATTACK outside cover holds, with losses level. Run alone, the two builds were level. The cause is not found. See [contrary results](#wider-gameplay-comparison).
- **Engine tracking.** The perceived anchor follows an unseen enemy for 6.5–12.5 s after line of sight is lost. That is engine knowledge, not bCombat's. The tests wait it out.
- **Multiplayer.** Locality cleanup is tested on a dedicated server with HC. No human multiplayer, Zeus or JIP check has been made.
- **Not covered by the benchmark.** Sustained heavy fire on a quiet holder, a moving shooter during a look, and buildings.

### Human playtest

Use the PBO built from `36efc2b` with `hemtt build --no-bin` (`bcombat_main.pbo`, SHA-256 `a69653bf62f7decea0a5a4b4619fe224e4f1beba120bcd83d5b276b7a089bc36`) with CBA. Defaults: **Initiative in Lulls** and **Suppressive Fire** on, Cover on. The behaviour applies to soldiers in AI-led squads who are holding cover that bCombat chose.

1. **Low wall, quiet spell.** An AI squad engages from behind waist-high walls, sandbags or HESCO, at 50–150 m against an enemy team in the open. After the first exchange, watch the soldiers who reached cover. A soldier who cannot see over the wall should stand to look and fire, then crouch when the look ends without leaving the wall. Note whether anyone crouches blind for the whole hold while the enemy is known.
2. **Heavy fire, then recovery.** Pour sustained fire onto one cover position, then stop. Soldiers should stay down under fire and resume looking within several seconds of the fire stopping.
3. **Already able to see.** Use a lower wall that a crouching soldier can see over. Soldiers should fire from the crouch without standing up.
4. **Full wall.** Cover too high to see over. No standing up and no repeated bobbing.
5. **Enemy relocates unseen.** Let the enemy team move behind a building while the squad is in cover. Soldiers may look once towards the old position, but should not keep looking there without new information, and should not track the enemy's new position through the building.
6. **Orders during a look.** While a soldier is standing to look over the wall, give the group a new waypoint by Zeus or script, or a `doMove` or `doStop` to that soldier. The soldier should start obeying within about 2 s. Also try a HOLD waypoint and hold fire (blue).
7. **Mission stance.** `setUnitPos "MIDDLE"` on one soldier. They never stand up to look.
8. **Native ATTACK.** An Engage-at-Will (RED) AI group. Watch whether soldiers leave cover after a look and compare with v1.27.1. This is engine behaviour. Report how it plays. With damage on and a busy server, also note whether soldiers outside cover stand about without firing more than on v1.27.1.
9. **Locality.** On a dedicated server with HC, transfer a group mid-fight. No errors, no stuck stance and no stuck STOP.

Record the build, settings, mode (SP, hosted, dedicated, Zeus), what you saw, and whether it felt smart, decisive and fair. Follow the [manual release matrix](../../tools/AGENTS.md#manual-release-matrix) for multiplayer, JIP and Zeus.

**Next action** — Tested branch head and PBO in the coordinator handoff. Next is a human playtest of the scenes above. If cautious soldiers read as idle, the first lever is `bcombat_hold_patience`, re-checked against the opposed and renew lanes. If RED soldiers idle after damage in play, trace `attack_red_damage` on a loaded host before changing anything. The high kneel stays a separate experiment. The ATTACK departure stays with the [using cover](using_cover.md#attack-is-a-continuing-objective) record.
