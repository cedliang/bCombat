# Voluntary positioning and the next advance

22 December 2026 · [Coordinator desk](README.md) · [Product direction and design decisions](coordinator_handoff.md)

**Accepted and merged in `8b239cc` on 22 December, together with [long strides](long_strides.md). Unreleased.** The maintainer played `codex/voluntary_positioning_synthesis` in Zeus, then the combined `claude/positioning_strides_playtest` at `0f287bd`, which played well. The [integration record](../plans/voluntary_positioning_synthesis.md#integration-on-master) has the checks. What follows is the branch map and evidence from before the merge. The stalled assault it describes is still the next decision. No release authorised.

## Build map

The release is v1.28 (`e70e63d`). The [accepted ATTACK synthesis](../plans/attack_tactical_authority_synthesis.md#integration-on-master) landed in `3092c49`. `0aa4540` and `5f6d839` have that same gameplay. Use the latter as the common integration point with the new playtest. The workpad handover changes documentation only.

| Delivery | Revision | Disposition |
| --- | --- | --- |
| `codex/movement_fluidity` / `codex/successive_cover` | `7596316` / `635fa43` | Published standalone controls. [Original results](prototype_review.md). |
| `codex/fluidity_cover_playtest` | `3266f6e`, code `f65a95a` | Both controls combined. Full HC 86/86. Immediate parent for comparisons. |
| `codex/voluntary_positioning_kestrel` | `89bf391` | Shared comparison inherited by the synthesis. |
| `codex/voluntary_positioning_claude_q7` | `89bc2a7` | Published alternative. Adapted anchor and route safeguards. |
| `codex/voluntary_positioning_gemini_p1` | `a67bf7b` | Local review ref and bundle. Adapted observation and wall samples. Heavy search and chained hops left out. |
| `codex/voluntary_positioning_synthesis` | `9c64f6f`, gameplay `a08a80d` | Pushed playtest only. Read `docs/plans/voluntary_positioning_synthesis.md` **on this branch**. |
| `codex/teamfight_benchmarks` | `bcfa7f0` | Delivered separately, local review ref and bundle. Used as frozen harness. No origin head at handoff. Review and decide integration separately. |
| `claude/combat_strides` | `dab6cb5`, gameplay `e687c6a` | Pushed. [Long strides](long_strides.md) on `f65a95a`. |
| `claude/positioning_strides_playtest` | `0f287bd` | The candidate with long strides merged in. Played, accepted and merged into master as `8b239cc`. |

The candidate already contains the standalone branches, their combination and Kestrel. Do not queue those merges again. The archived alternatives and [older experiments](prototypes.md) are controls. If authorised to integrate the synthesis, review the full inherited diff, including test registration, commands and permissions. Its older copies of `docs/workpad/README.md` and `prototype_review.md` conflict with this checkpoint. Keep the latest workpad and reconcile the evaluation record. The ATTACK, expiry, pause and earlier fighting-from-cover components are already accounted for.

```sh
git show 9c64f6f:docs/plans/voluntary_positioning_synthesis.md
git show 3266f6e:docs/plans/fluidity_cover_playtest.md
git show refs/review/teamfight_benchmarks:docs/plans/teamfight_benchmarks.md
git diff --stat 5f6d839...9c64f6f
git diff 3266f6e..9c64f6f -- addons/main/lib
```

## What the maintainer is trying

Initiative in Lulls, Halt Cover, Reactive Cover Under Fire and Direct Cover Hops use existing defaults. Contact Cover stays off. The banner still says 1.28. Verify PBO SHA-256 `acec57a4740f008ce5b4b65f9024b64cb3d8858bffd9c2a988a5ca6e26d45cba`. Debug level 30 shows offers, winner and admission. Check the owner journal and physical movement next.

At `a08a80d` start with `voluntary.sqf`, `position.sqf`, `initiative.sqf` and `maintenance.sqf` under `addons/main/lib/`. Free wide searches require a settled waypointless AI-led halt. Eligible holds can transfer with the original duty and area. The earlier two-trip limit and 10 m local horizon no longer describe this build. A new observation can permit another move. The shared comparison also takes local Halt and optional Contact candidates, pursuit and discretionary return. Native travel, formation refresh and urgent reactions have their own gates. Check `predicates.sqf`, `owner.sqf` and `task.sqf` for actual control.

- Against `3266f6e`, fresh sight behind the long wall improved from 0/12 to 11/12 and held, screened hit actors from 0 to 5. The mixed short-fence trial fell from 11/12 to 4/12. Seven of eight candidate misses had no initial sight. With each short scene first on a new server, recovery was 17/18 versus 18/18 and screened hit actors 1 versus 7. Preserve both observations.
- In the independent wall challenge all four simultaneous choices took the longer sheltered route. All four closing cases landed twice without firing near either landing. A bare edge let four of four hit, at 77% observed exposure versus 8% on the parent. Two mid-trip edits got the right plan quickly yet lost physical ground. Parent controls also reproduced that delay.
- In the initial 24v24 comparison with `3266f6e`, all 15 tagged requests occurred in the waypointless scenes. Nine reached a hold and saw and fired within the observed window. Only four of 19 bursts had at least two screened torso points at the preceding sample. Watch how much body the soldier gives up. Check pursuit after contact shifts, repeated empty trips, long straight animations, damage, urban clutter, player and Zeus commands, locality, JIP and human pacing.
- HEMTT, harness self-test and focused checks passed. Both full HC runs recorded 86/87, zero script diagnostics and passing locality. The first runner stopped early. All six servers finished and the retained logs were parsed. Screened squadmate sight failed there and native ATTACK setup failed on the uninterrupted rerun. Both tests passed 3/3 separately on each build. Neither full run was green. Investigate a repeatable regression before treating it as noise.

## The direct comparison with v1.25

Use `527e4d9` for v1.25. No tag is required. The final comparison used **that release against the playtest**, with both sides running the same build in each mission. This estimates whole-build behaviour. It cannot isolate any individual change or estimate what the new positioning code added over master.

Fresh 150 s dedicated-server VR missions with damage, fleeing disabled and full detail. Three eight-person squads per side. Ten mirrored broken-ground pairs (`ab1-e1a6bc5cdf23`), four edited-route pairs (`ab1-4905657a846b`). All 28 missions passed. Use mission pairs for inference. The earlier four-pair contrast of `0aa4540` with v1.25 suggested a much larger movement gap. Even the archived `0aa4540` same-build lag fractions averaged 7.6% and 10.7% in the rows, higher than the handoff summary. These older controls give context only.

| Broken ground | v1.25 | Playtest |
| --- | ---: | ---: |
| Mean attacker gain / slowest squad survivor gain | 63.4 / 46.3 m | 61.6 / 45.2 m |
| At least four advancing / mean concurrent | 9.5% / 1.49 | 7.7% / 1.38 |
| Forward movement by free followers during a leader pause | 17.2% | 16.8% |
| Sustained stop samples among living attackers | 30.2% | 39.2% |
| Laggard fraction / ever near objective | 12.3% / 9.5% | 6.8% / 2.8% |
| Cover movement showing physical progress / screened arrival events | 66.6% / 80.0% | 79.6% / 89.3% |
| Protected rounds / linked impacts per original soldier | 10.30 / 0.74 | 13.74 / 0.94 |
| Blind stationary / exposed idle samples | 7.5% / 15.1% | 11.6% / 11.6% |

The last three rows pool both sides. Physical progress means moving 2 m after the movement event within the observer window. It need not reach cover. The observer counts lagging living members relative to original roster slots. Objective proximity includes the support squad's nearer first goal. Support accounted for 19 of 23 proximity successes on v1.25 and all seven on the candidate. No squad objective was held at the end on either build.

Four advancing and mean progress each favoured the prototype in six pairs. The old build had exceptional high tails. Sustained stops increased in **all ten pairs**. The observer increments this measure once its stationary clock reaches four nominal seconds. The 95% paired bootstrap interval for the increase was about 6–12 percentage points. On route edits, leader samples with the planned destination within 25 m of the new goal rose from 5.8% to 62.3%, physical gain along the edited axis from 13.8 to 26.8 m. That small panel still had more prolonged stopping.

### The next concrete experiment

The live replay suggests a late restart problem. In the first 30 s, living attackers moving at least 0.8 m/s averaged 35.5% versus 38.4%. In the final minute this was 35.4% versus 27.5%. In that minute stationary, screened attackers without fresh sight, recent fire or measured suppression recovery rose from 16.7% to 25.6% of living attacker samples. Those also in a recorded cover hold fell from 3.4% to 2.8%. Those with **no recorded task and native MOVE** rose from 10.7% to 19.2%.

Across the whole fight, consecutive sampled episodes of the latter lasting at least ten seconds rose from **12 across 11 soldiers to 47 across 43**. Of the 47, 41 began at or after 90 s, 23 had a plausible reported destination over 8 m away throughout and 12 also had the same rounded point throughout. Only five had a recent recorded cover release as their last owner event within ten seconds. In West attack repeat four, `head-s7.log`, soldier 0 released cover around 82 s, moved at 110 s then stopped from 112–136 s while the correct destination remained about 87 m ahead. Inspect this case alongside good native recoveries. No proof that the earlier release caused it.

These are post-hoc observations with rounded, staggered sampling. Task code zero does not exclude a claim, mission lock, formation wait, transient action between samples or native tactical purpose. The replay cannot prove authorship or distinguish every engine state. All 20 tagged positioning requests on this candidate in the ten broken-ground attacks belonged to **defenders**. The attackers' lack of an offer is itself worth testing.

1. **Diagnose with a playable intervention in reach.** Start with the episode list. Separate actual leaders, formation followers, changing slots, attained positions, orders, obstructions, quiet overwatch and real failures to progress. Look at the old helper in `527e4d9` and [its previous ablations](fluidity_and_cover.md#movement-through-a-pause). In the synthesis the remaining unstuck call needs a null nearest enemy. Formation refresh needs a fitting MOVE relationship. Measure who can actually use either. Neither observation proves the cause.
2. **Give one owner the restart and tactical choice.** Compare native continuation, an assertive old-style diagnostic control on test AI, and using recent progress and a still-live duty to resume or renew once. Compare an eligible protected next step along that same duty against staying, fighting here and ordinary travel in the shared voluntary decision. Keep moving Contact opt-in. Preserve editable turns, personal and player orders and real fire. No second independent anti-stall loop. Use a control that recovers motion but loses orders to identify the mechanism. Keep it out of production.
3. **Judge the result in motion.** Measure time to useful metres, simultaneous sustained advances, screened participation, exposure, interruptions, stragglers and correct actual turns. Use parent and same-build controls, repeated multi-squad fights, withdrawal and real terrain. Keep a representative good and bad replay. Let the maintainer's current playtest change the priority.

### Recount by how far the fight had got

22 December, by the incoming coordinator, from the same frozen logs of the ten pairs. Attackers only, after 20 s.

| Defenders alive | Forward speed, m/s, v1.25 | Playtest | Standing still, v1.25 | Playtest | Blind, still and without a task, v1.25 | Playtest |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 13 or more | 0.22 | 0.19 | 73% | 77% | 2.0% | 2.8% |
| 7 to 12 | 0.27 | 0.21 | 63% | 75% | 5.2% | 9.4% |
| 3 to 6 | 0.68 | 0.50 | 60% | 69% | 17.5% | 23.5% |
| 0 to 2 | 0.93 | 0.60 | 54% | 71% | 37.6% | 39.7% |

- **Part of the rise is a longer late phase.** Blind standing without a task was 8.6% of attacker samples on v1.25 and 13.5% on the playtest. With the playtest's rates at v1.25's mix of phases it is 11.4%. About two fifths of the rise comes from playtest fights spending longer with few defenders left.
- **The stall is a soldier on his route, not in a hold.** With six or fewer defenders alive, standing with a MOVE command and no task was 43% of attacker samples on v1.25 and 52% on the playtest. Standing in a recorded hold was 4% and 5%.
- **Leaders carry it.** After 90 s a leader stood on MOVE without a task in 34% of his samples against 43%. Leaders free and still for 10 s or more with the destination over 25 m away: 5 episodes and 55 s against 17 episodes and 280 s. Followers moved less whether their leader was still (34% against 27%) or moving (38% against 29%).
- **The surviving restart cannot run here.** It needs an empty command. Attackers reported one in 0.03% of samples. v1.25's helper re-issued a personal move every 3 s to a stopped self-led soldier.

Missions last 150 s with the objective 166 m away, and both builds gained about 62 m. The script and its output are in the main checkout on dev2 under `tmp/coordinator_takeover_2f85167/`. It reads the logs and changes nothing.

### What the Zeus session could show

The maintainer played the candidate in Zeus, with some squads given no command. Read from the gates at `a08a80d`, not confirmed inside Zeus:

- **A squad given a Zeus Move** has an active waypoint and a MOVE command. `bcombat_fnc_position_free` refuses both, so its soldiers were never offered a free trip. They could still transfer between holds.
- **A squad left alone** was eligible once halted, with a fresh personal sighting and little suppression. In the automated fights such trips were rare: 15 in two waypointless 48-soldier fights.
- **Bounding forward under a route was not tested by anyone.** No build offers it.

## Evidence on dev2

In the main checkout, open `tmp/field_handoff_9c64f6f/README.md`. This ignored, checksummed snapshot preserves both unpublished bundles, PBO and kit, the two generations of field comparisons, raw logs, decision trials, viewers and the derived episode list. The original harness checkout is detached at `bcfa7f0`. Use `refs/review/teamfight_benchmarks` and `refs/review/voluntary_positioning_gemini_p1` in this repository. Check before fetching. Never import a wildcard into local heads with pruning enabled. A previous import pruned local branch refs. All pre-existing pointers were restored and verified, with three recent branch histories reconstructed from checkout reflogs. No remote heads were lost.

For the direct runs, at `bcfa7f0` use `python3 tools/run_tests.py ab --base 527e4d9 --head a08a80d -k bench_teamfight --fresh-missions --randomize-order --order-seed 20261222`. Append `--scenario broken_ground_24v24_w,broken_ground_24v24_e --repeat 5 -j 10` or `--scenario route_edit_24v24_w,route_edit_24v24_e --repeat 2 -j 4`. Adjust concurrency to host capacity. Use the [standard analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review), then `tools/teamfight_analysis.py` and `tools/teamfight_replay.py` on the same harness. A rerun is a fresh sample.

The snapshot has a relative file manifest. Check it from the snapshot root with `sha256sum -c SHA256SUMS`. Its own SHA-256 is `50c6e05f99a3388dfeb159d332c16d8f16797e556d58c7cb9164f0f5b8d1f7d0`. The 59 rows of `field/fluid_review/episodes.csv` identify both builds by log, soldier and time. `field/fluid_review/advance.html` and `fights.html` are offline viewers. Keep this direct comparison separate from `trial/teamfights.html`, which compares the synthesis to its immediate parent.
