# Fighting from an existing cover position

[Decision roadmap](../decision_roadmap.md#p5a) · [Shared design](using_cover.md#from-arrival-to-the-next-opening) · 18 December 2026 · `codex/fighting_from_cover3` from `4a6fe43` · Candidate `4ddf275`

## Decision and scope

**Test the ordinary rise when a view returns.** A rifleman crouches behind a waist-high barrier. The opponent briefly disappears behind a second obstruction. Checking both heights while that obstruction is in place should let the soldier wait and look again when it clears. A soldier already using an opening should be able to carry on. Increasing exposure needs a credible prospect of participation.

This is an AI-led Initiative in Lulls change, enabled with the existing defaults. No new setting, movement command, cover selection, hold extension, change to the 80 m limit, formation rule, player-led initiative or retuning of [Halt's 45 points](halt_position_value.md). The [walking peek](peek_ownership.md#short-step-arrival) is a separate task. Retain native ATTACK travel and its recovery rules.

## What master does

1. [Maintenance](../../addons/main/lib/maintenance.sqf) reviews rejoin first for a free soldier. A surviving hold permits initiative fire. The claim bars movement alternatives. The last shot, incoming fire and the end of a task, including the approach, all count towards the usual lull. Suppression, task priority, orders and permissions can rule out even a look.
2. [Initiative](../../addons/main/lib/initiative.sqf) favours the engine's engagement target and falls back to a known enemy. At `4a6fe43` it writes a failed attempt **before** checking the heights. With a blocked muzzle, neither a burst nor a move may be possible. Even when nothing ran, the next check can take twice the ordinary delay. A later opening can close before then.
3. Both initiative and [the fire executor](../../addons/main/lib/task.sqf) test hypothetical eyes against the live enemy aim position despite having a perceived point. The executor can raise above a local muzzle block, check for contact as the pose changes and use the normal pause while actually engaging. It clears the weak pose on interruption and ends through [peek_clear](../../addons/main/lib/suppression.sqf). Existing [successful rises](../research/cover_participation.md#vertical-initiative) are real. A marker alone proves little.
4. In the ordinary short lane of the pilot `ab1-280c5dbb8475`, both master actors held at about 3 s and started a peek about 10.5 s. Neither registered a response before withdrawal at 11 s. Both sustained counterparts responded around 14 s. In a separate same-build screen test `ab1-c34b83256286`, both master arms had four of six peek at about 22.6 s after reopening at 12 s, one responder each. Neither had a responder in the 19 s withdrawal arm.

## How the candidate decides

**Trigger.** Keep the normal opportunity, disposition, quiet period and attempt backoff. The existing focus supplies one raw knowledge sample for age and the permitted anchor. Inside a hold, a blocked nominal muzzle within the existing 8 m local opening range rules out ordinary fire through the obstacle. A moving soldier, a spent look without newer personal sight, a running burst, a different assignment or engine focus, or a mission restriction bars the new look. A free muzzle keeps the ordinary current-position fire and burst paths. A genuine holding STOP and a stationary ATTACK over that claim are eligible. The command alone cannot prove either condition.

**Compare.** [The posture read](../../addons/main/lib/cover.sqf) uses one bearing, the actor’s real eye and measured ordinary heights. Require a personal hostile sight stamp inside the 30 s initiative memory, reported error at most 2 m and an unignored contact. Danger cannot renew that stamp. A clear eye line to the estimate is reason to leave the posture alone, even if the nominal muzzle test is pessimistic. This tests the ability to look at an area. It supplies no new sighting. A group report alone earns no rise. A high estimated precision can still be wrong.

Use [utility_best](../../addons/main/lib/utility.sqf) with the cover engagement bonus of 15 as the largest marginal gain. All options share the same site. The 45-point price for avoiding a new trip has no role here. The comparison is over the next ordinary fire opportunity. The values express preferences. They have no probability interpretation.

| Plan | Marginal points | What runs |
| --- | --- | --- |
| Continue | 15 with a current eye line, otherwise 0 | Leave the current pose and native activity alone. Wins a tie. |
| Recover | Suppression × (0.4 − 0.2 × boldness) | Leave stance to suppression and decline exposure. No new duck or timer. |
| Rise | 15 × (1 − personal age / 30) less 3 for crouching or 5 for standing. Standing costs another 4 if the 1.05 m probe clears. | Require local muzzle clearance and a nominal VIEW opening. Offer crouch before stand. The extra sample approximates lost screening. It cannot certify animated torso protection. |

At 2 s and zero pressure, a standing opening behind the taller barrier earns 9. At suppression 40 for a steady soldier recovery earns 12. At 20 s even a sheltered stand ties zero and loses. With a clear view, no higher pose can win. Both continuing and recovering give the existing controllers room to act. A blocked or declined rise does not spend an attempt. Admission stores time, attempt count, action and focus in the ordinary initiative record. As long as that look remains the last attempt, the same target needs a newer sight to justify another rise.

**One executor.** [Command inventory](../command_ownership.md#21-inside-the-task-registry). The admitted fire task carries posture, base pose, perceived point, original order, waypoint and the last incoming timestamp. At startup it rechecks the live situation and price. The half-second peek checks use the permitted estimate for both proposed heights and maintenance of the chosen pose. Ordinary held fire peeks also use the estimate for hypothetical sight. The old out-of-hold paths remain separate. A weak ordinary stance is the only pose command. When unassigned on STOP the actor can watch the estimated point. As with the original fire watch, that watch can outlive the task.

The opening plan cannot issue direct fire on a prediction. The soldier must reach the pose, face the remembered area, see it from the actual eye and pass the existing physical visibility check. Only then does the executor check the visible target is still within 2 m horizontally of the proposed point. The usual fire and friendly-line checks still apply. A physical opportunity on a previously perceived target can precede a new engine sight stamp. It is neither a scripted reveal nor a verified response. No blind burst from this plan. A regular higher-priority reaction can take over in place and follows its own rules.

**Interruption.** Recheck the command, assignment, control, movement, posture permission, waypoint and pressure. An ATTACK look skips the position watch, AUTOTARGET lock, targeting hand-back and speed pause. A direct engagement on STOP can use the ordinary fire pause. Avoid delaying rejoin while a voluntary look occupies the task slot. The same maintenance call still considers all existing releases, and a refresh hands the task back to normal reactive policy. Owners retain responsibility for cleanup. A matching weak pose can reappear on the original machine after transfer. Record only that pose locally for one matching weak AUTO on return. Transfer confers no authority over a STOP. A matching external weak request remains ambiguous.

**Bounds.** At most one local muzzle check, one actual VIEW, two muzzle and two VIEW checks for the alternatives, and one extra screening check. A crouched actor has at most five of these seven queries. Revalidate at issue. Maintaining the peek adds a nominal muzzle and VIEW pair per half-second probe. As on master, contact checks can run on the fire task’s faster poll once raised until contact. No new loop or per-bullet geometry. Geometry comparisons use the focus only. A second shooter can threaten an exposed shoulder or the entire body. Immediate reactions still own that decision.

## Why these limits

The [archived high-kneel comparison](../workpad/cover_participation.md#when-to-end-the-pose) is unusually relevant. I reused the coordinator's count in `tmp/cover_participation_review/counts.txt` in the main checkout. Ordinary rises produced 25/32 responders by eight seconds with two sampled torso points screened. A retained high kneel produced 14/32 later with all three screened. Extending its initiating task yielded no linked response in that pose. The [broader interruption panel](../research/cover_participation.md#can-the-action-end-cleanly) also saw 78 adjusted actors keep the gait on the next order. No fine adjustment, timed step or lateral movement in this build.

### Development controls

All pilot IDs below are local, uncommitted variations from `5ca0e0d` except the last from `290a36a`. Each used a fresh dedicated A/B against master, the same ordinary opening lanes, and an analyzer review. The controls explain discarded choices. Their missions and clocks differ from the final evaluation.

| Run | Intervention and contrary result |
| --- | --- |
| `ab1-87020dcc7e53` | Early look requiring a new fresh fix. Both sustained candidates rose earlier and neither linked a shot. Both baseline actors did. |
| `ab1-8460cf0a4746` | Four-second position watch. No response in three short or three higher-barrier assignments. Kept the original unengaged task duration. |
| `ab1-e1246ff49c93` | Requiring a ray through the estimate to hit the actual opponent, or a fresh fix, left only one of three sustained responders. |
| `ab1-5b838eb3d28b` | Normal physical visibility once raised still lost all four sustained responses when acting early. Assignment could precede fresh observation by seconds. |
| `ab1-fc0801fa7d57` | Longer direct opportunity without a speed pause. Two of three sustained actors regained corroboration but none linked a shot. |
| `ab1-03324e565071` | Discounting pre-arrival shots and holding the direct opportunity longer moved the short peek to 4.43 s. No short responses. Full torso screening fell from 100% to 47%. |
| `ab1-54fdc9c6a419` | An additional burst after direct clearance helped individual early cases but still missed all three short openings. No extra burst in the proposal. |
| `ab1-1fbfefe92059` | Normal timing with blocked checks left available. Two of three responders each after reopening, brief reopening and reopening after pressure against zero in each control. Lower-barrier activity and higher-barrier hits were mixed. The final build also tightens cleanup and revalidation. |

Early placement of a wall could preserve an engine sight stamp through obstruction. In the first regression pilots a teleported target even updated its reported point in the same frame. The test now fixes the **input** for the counterfactual, independently verifies both physical views, and resets the contact before the live interruption. The separate benchmark leaves the opponent hidden. A subsequent test expected no stance at all during active suppression. The trace showed the resolver had reclaimed Middle. The assertion now permits only the active protective owner in that case. No unrelated assertion changed.

## Verification and measurement

The source is [the opening benchmark](../../tools/test_harness/bcombat_test.VR/bench/bench_opening.sqf), [the regression](../../tools/test_harness/bcombat_test.VR/tests/opening_fixture.sqf) and [HC transfer](../../tools/test_harness/bcombat_test.VR/tests/test_hc_locality.sqf). Dedicated Linux Arma 3 2.22.154089, CBA 3.20.0.261124, HEMTT 1.22.0, full detail in the new lanes. HEMTT check, build without binarisation, harness self-test and 55 analyzer tests passed. No human gameplay observations for this revision.

### Measurement

The short opening was the original improvement test. It was unsuccessful. Temporary closure was added after identifying the failed-attempt cost. Treat recovery as a follow-up with its own controls. The benchmark preserves every assignment, including missed approaches, missing shots and changed targets. One pair of missions shares the scenario order and stimuli. Within a mission the lanes are correlated. Six repeats give six mission pairs in each comparison. No damage, forced reveal or movie-like prediction of the opponent's movement.

- **Halt and recovery.** Eight seconds of acquisition precede the 40 s clock. Make a real approach at the ordinary Halt opportunity. Compare the standard H-barrier lowered 23 cm with a 6 cm higher version, a lower obstacle, a solid wall, unseen movement at 4 s, a bearing switch at 11 s, pressure at 4 and 11 s, an early Move and withdrawal at 11 s. The separate recovery panel adds a screen 57 m from the near barrier at 4 s, opening it at 12 or 15 s or leaving it in place. The brief reopening ends at 19 s. A close-pass stimulus calls the existing incoming handler. One pressure lane allows actual return fire from 11 s.
- **ATTACK.** RED groups have a pinned leader. Four subjects start free to approach. Four have the existing owner’s STOP recorded at a fixed position like the native attack control in `test_cover_hold`. Only the engine can give ATTACK. Include a second opponent at a different bearing in the flank lanes. The main opponent, assignment, engine engagement target, current initiative focus, original cover threat, physical motion and command are distinct fields. Contact ends at 25 s unless withdrawn earlier. Give the actor a Move at 28 s, or at 7 s in the early-order controls.
- **Independent truth.** The first obstruction from the actual front opponent’s eye must be the named wall at each animated pelvis, spine2 and spine3 sample. Report three separately from at least two. A distant screen can defeat this near-wall test. A zero can therefore overstate exposure. Joint observation also requires the personal one-second fix, horizontal accuracy within 2 m and actual eye-to-eye or eye-to-aim VIEW over 0.5. A link counts one issued primary round per projectile subsequently registered on that opponent. Protection is sampled at issue. The trace does not establish injury, penetration or survival. None of the observer's positions or links enters the behaviour.
- **Review.** In `rows.csv` filter by scenario and trial or role. Most time columns are fractions of contact samples. `blind` requires a held stop, unconfirmed sight and a personal stamp under ten seconds old. `obey` times the first 3 m gain after the order. `progress` uses final net gain. Missing latencies stay missing. For post-change seconds below, integrate each poll to the next, clipped to that opportunity. Count links by issue time inside the same interval. For first new observation require a sight stamp dated since the change. The per-role raw RPT series use `[opening poll]`, `[opening shot]`, `[opening link]` and `[opening journal]`. The main comparisons keep all lanes, regardless of whether the soldier reached the intended position.

### Running the comparison

The focused A/B uses reversed launch labels. The candidate is **base** in that run. Tables below always show master first. The worker plans, reports, CSV and manifests for the decisive comparison are [archived together](../benchmarks/fighting_from_cover/index.json). The working tree's ignored `tmp/fight/` holds the pilots, test logs, reader, report and timeline. Full runner logs stay under `.hemttout/test/ab/<run_id>/`.

```sh
python3 tools/run_tests.py --hc -j auto
python3 tools/run_tests.py ab --base 4ddf275 --head 4a6fe43 -k bench_opening --repeat 6 -j 12
python3 tools/run_tests.py ab --base 4a6fe43 --head 4a6fe43 -k bench_opening --repeat 6 -j 12
python3 tools/run_tests.py ab --base master --head . -j 18
D=docs/benchmarks/fighting_from_cover
python3 tools/analyze_benchmarks.py "$D/<focused-run>" --noise "$D/<same-build-run>" --baseline 4a6fe43
```

## Human playtest guide

Use the same CBA and mission with master `4a6fe43` and the candidate `4ddf275`. Replace only `@bcombat/addons/bcombat_main.pbo` in a separate test copy. Keep the server, HC and players on matching files. Restart between builds. Use default Initiative in Lulls and AI-led Halt Cover. Stay nearby or use full detail (`-1`) for remote observation. Try live damage after comparing the same starts without it.

1. **A view worth keeping.** Put a rifleman near the end of a concrete wall with a clear crouched view. Try a low barrier he can already shoot over. Expect useful crouched fire or observation. Watch for a wasted stand, rapid up/down cycling or a new trip.
2. **A view that returns.** Let the soldier see an opponent about 75 m away, take cover and crouch behind a waist-high barrier. Screen the opponent briefly with a second obstacle, then remove that screen while the soldier still holds. Look for a rise at the next quiet opportunity, tracking, a shot and a return to cover. Try a full wall and move the opponent out of sight behind another wall. One fruitless look toward the old position is plausible. Tracking the hidden displacement or repeatedly standing into a wall is a failure.
3. **Pressure and orders.** Interrupt the rise with a close pass and then a lull. Switch the firing direction. Give a Move, Stop, new waypoint or return-to-formation order. Check the next actual metres. Watch for a lingering raised gait, a frozen stride, a lost order or firing while held BLUE. Repeat with a fixed mission crouch and a PATH lock.
4. **Engage and transfer.** Watch a RED subordinate under a native ATTACK. Track the assigned enemy and a different firing flank. Check that a stationary response can serve the engagement and that actual travel remains possible. Withdraw both enemies, transfer ownership and issue a new Move. Include player Engage, Zeus takeover, hosted MP and JIP.

Start with local debug levels `7,70` for opening scores, peek entry, clearance, claims and release. Add `3,6,8` for visibility, task admission, escalation and line of fire, or `5,9` for pressure. The debug overlay can expose both sides. Record build, scene, unit, order, target change, approximate time and what happened after the attempted look. Note whether a slower soldier was actually contributing.
