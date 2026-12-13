# One cover decision for bCombat

> **Released in v1.25 · 13 December 2026.** The maintainer playtested `codex/unified_cover_decision` at `e6d2c1b`. Merged as `7587ef2` and released as `527e4d9`. Contact Cover remains opt-in. The reviews and earlier handoffs below are historical. Continue from the [decision roadmap](decision_roadmap.md).

## Second review · 13 December 2026

| Change | Commit | Verification target |
| --- | --- | --- |
| Separate startup stalls from plan replacement | `859f10b` | `test_attack_cover` exercises the retry gate at 3.1 s on a changed plan and at 9.4 and 9.5 s on a matching one. Observation, retry limits, mission guards, deadlines and hand-back still apply. |
| Check posture before pricing contact choices | `e824f1a` | `test_contact_cover_guards` verifies that a protected fifth spot receives both checks after four exposed options. Standing skips low tags conservatively. Other poses retain their own height check. |
| Skip engagement work for a certain winner | `91605aa` | `test_cover_decide` checks a guaranteed Stay, a Continue win and ties in both orders. `sheltered_fight_burst` measures actual engagement checks during repeated Fight decisions. |

**Verification.** HEMTT check, build without binarisation, the harness self-test and the full server plus HC suite passed (`d2aeac15`, 52/52, including locality, zero skipped and zero script errors). The existing `a3_characters_f` and animation loop warnings remain. In the first full run (`b162c3fa`, 51/52), the contact fixture failed to establish a moving formation before admission. Fixture commit `9d5bf50` retries the stationary leader's setup order after five seconds without progress within the original 20 s deadline. All three contact tests passed ten repeats each (`b5199178`).

**Master comparison.** The 14-benchmark run against `15b4984` (`826d3598`) finished with one failed fixture on master. In `squad_leader_moves` trial 3, the subject was already in ATTACK during setup. The other three benchmarks on that worker passed. Use the isolated rerun (`1acacd6a`, two repeats, no fixture or script errors on either build) for that scenario. Both builds rejoined in 5/8 trials.

**Focused comparison.** The four-repeat benchmark set against `7344164` ran without fixture or script errors (`88f741de`). All 16 sheltered Fight trials per build stayed protected. Both arms ranked six times per trial, with engagement checks falling from six to zero. Mean adapter time was 1.15 ms in both arms. The shortcut saved checks without a measurable timing benefit in this run.

| Trial | Before | After |
| --- | --- | --- |
| Wall detour arrivals under attack | 3/4 | 3/4 |
| Building detour arrivals under attack | 3/4 | 2/4 |
| Heavy attack, lost moves per soldier | 0.17 | 0.09 |
| Heavy attack, progress | 10.78 m | 10.26 m |
| Initial crouch, raised barrier, protected at least once | 8/12 | 10/12 |
| Initial crouch, raised barrier, progress | 7.85 m | 5.52 m |

The three missed detours on the revised build timed out. None was abandoned as a takeover. In `8db1da0f` the scripted retry cases passed and the live attack test passed 7/10. All three failures were K1 timeouts. Two failed moves had their first retry at about 3.5 and 4.0 s, so shortening the wait alone cannot guarantee arrival. These samples do not establish a general improvement in movement.

The pilot remains disabled by default. The adapter still builds the situation before checking its one-second cache. Choosing a destination and a new posture together remains future work.

## First review follow-up · 13 December 2026

The following changes build on the initial handoff at `c45716f`. The [checkpoint roadmap](checkpoint_roadmap_2026_12.md) has the comparisons under A4, A7, A12 and B4. The [ownership notes](command_ownership.md) cover command handoffs and movement limits.

| Area | Commits | Result |
| --- | --- | --- |
| Search and reactions | `8f3671c`, `fcf27da` | Skip collection when a held option already wins against the derived bound. Re-rank the measured first route, preserve equal scores and spend stance probes only on clear lanes. Reuse compatible protection for up to one second with one confirmation probe. Hits can reopen the ordinary throttle. |
| Requests and contact | `a45ab02`, `01c8f9f` | Require protection at an achievable height. Check voluntary arrivals again in the actual pose. Continue promotes the same walk, Stay keeps the owned stop and a halt can inherit the hold. Contact cover remains off. |
| Movement | `b5a8b1f`, `8c95054` | Preserve evidence when the engine replans. A changed objective requires displacement away from cover and progress toward the replacement. A recorded wall corner behind the soldier is a regression case. Install the order watcher at retry scheduling. |
| Interface and docs | `36c6017`, `8054d04` | Restore the typed alertness default, align the experimental label and list the new modules. |

**Benchmarks.** The initial full run against master (`29bc979d`, 14 benchmarks) exposed the wall corner case. The four-repeat comparison to `c45716f` (`8afe13b1`) and same-build control (`aeb592e5`) cover the burst and pilot changes. After correcting the direction check, six repeats against master (`5e42d1a2`) covered detours and heavy attack. All reports completed without script or fixture errors. Each ID refers to `.hemttout/test/ab/<id>/report.md` in the verification worktree.

**Final verification.** At `8c95054`, HEMTT check, build without binarisation and the harness self-test passed. Full run `5fd38505` passed 52/52, including `test_hc_locality`, with no skipped tests or RPT script errors. The existing `a3_characters_f` startup and animation loop warnings remain.

**Repeated live checks.** Contact admission, the live walk, stop and halt transfers, and alertness each passed 10/10 (`95d0147d`). The movement and fire-bearing fixtures were intermittent. A fresh-server comparison used the original test files and compiled mod from `c45716f` for the baseline (`dda355c7`), with separate runs for the corrected branch. These counts are too small to establish a change in reliability.

| Fixture | Before review | After review | Observations |
| --- | --- | --- | --- |
| Attack cover | 5/10 | 6/10 | In `0f576d0d` three K1 moves timed out and one K2 move never met the mid-run condition. All scripted classifier cases passed. K2 also ran on after preemption in earlier development runs and on the original build. |
| Fire bearing | 10/10 | 9/10 | One of two five-run sets failed F5 at the north wall edge. The same case failed in full run `e7c59631` (51/52, locality passed, zero script errors). The exposure assertion is unchanged. |

**Manual follow-up.** Watch long entrances, attacks that still list the cover point while the soldier runs away, and interrupted moves after hand-back. Compare the disabled and enabled pilot at both ordinary and raised low walls. The new height check avoids voluntary holds at exposed spots but still leaves missed opportunities and inconsistent protection. Keep the original playtest and multiplayer matrix below.

## Initial implementation handoff

The five increments below are on the branch. The [checkpoint roadmap](checkpoint_roadmap_2026_12.md) records the focused comparisons and limitations under each item. The original instructions from planning revision `fe0219f` follow this handoff.

| Section | Commits | Outcome |
| --- | --- | --- |
| 1 · B4, A7 | `cb10066`, `a268fbd` | One comparison for Stay, Continue, Press and eligible destinations. Route shelter and engagement are terms of the compared score. Explicit orders and mission locks still decide eligibility. |
| 2 · A12 | `8898173`, `e159bbf`, `cc1ace2` | Confirmed wall and building detours beyond +5 m. Require sustained displacement toward the attack objective. Allow one reactive reconsideration after release. Delay stationary reissue on an accepted leg still waiting to start. |
| 3 · D1 | `82f4c1d`, `bad5c34` | One gunshot gain per listener with strongest-report coalescing. Friendly sound contributes no enemy fix. Perceived contact validation landed with §2 for the retry. |
| 4 · D7 | `b242d55`, `24da22d`, `fcb0182`, `fe587da`, `b770ee4` | Raw gains, 30 s half-life and suppression recovery preserved. Approved effective minimum of 20 for a precise nearby fix. The test harness records live samples for offline replay. The CSV header fix preserved 160 scripted rows and 7,968 live replay rows. Missing fields in older decision logs use −1. |
| 5 · A4 | `59126cc` | Experimental contact cover defaults off. A low fence often led to a hold without hiding the soldier at chest height. Progress fell in the pilot. |

**Verification.** HEMTT check and build, harness self-test and the full dedicated server + HC run `3e8fa388` passed. All 51 tests ran, including `test_hc_locality`. Zero script errors. The RPT contains the same startup warnings about `a3_characters_f` and two animation loops as master. An initial initiative target hand-back assertion failed once. It passed unchanged in ten fresh HC runs alongside locality, hearing and initiative guards (`6787805a`) and in the final suite. Its cause remains unconfirmed.

**Comparison.** Each report ID refers to a local `.hemttout/test/ab/<id>/report.md` beside `rows.csv` and container logs. The full default comparison `37ddeb98` ran all 14 benchmarks against master `15b4984` with no fixture or script errors. It includes the three original changes from `51210bc`. The earlier aborted run `defda977` hit missing fields in the diagnostic reader and is excluded. The optional contact feature was off outside its explicit on/off trials.

The single full run suggested a drop in normal progress (66.70 → 44.35 m) and higher loose-pass idle time (3.02 → 7.67 s). Neither repeated across six sets of `--scenario advance_normal,choice_loose_pass`. Both follow-ups completed without fixture or script errors.

| Measure | Master against itself (`8e47db28`) | Master against `59126cc` (`4b7e35f4`) |
| --- | --- | --- |
| Normal advance, metres | 51.53 → 55.18 | 58.30 → 59.75 |
| Normal advance with damage, metres | 74.66 → 67.05 | 64.83 → 66.52 |
| Normal idle fraction | 0.37 → 0.31 | 0.28 → 0.32 |
| Loose-pass idle seconds | 6.25 → 4.45 | 4.59 → 3.98 |
| Loose-pass protected fraction | 0.71 → 0.70 | 0.74 → 0.80 |

These runs do not establish an overall progress benefit. They also leave the opt-in contact trial's separate slowdown unresolved.

**Next step.** Playtest the branch with default settings. Check slow attack starts, wall and building detours, normal advances, player Engage and STOP, and quiet contact followed by loss of sight. Separately turn on Contact Cover to compare low and tall cover along the same route. Keep the pilot disabled by default pending a usable protection gain without stalling. SP, hosted MP, Zeus, JIP and UI still need the [manual release matrix](refactor_roadmap.md#L22). No human playtest or release is claimed.

## Original scope

Start from `playtest/alert-route-drag` at `51210bc`, copied to `codex/alert_route_drag_review`. Its shared base with `master` is `15b4984`. The integrated tip already includes route sampling, early abandonment of a cover move and background gunfire alertness. Keep all three as the starting point. Check the actual tip before editing. File anchors below refer to `51210bc`. Follow function names if lines have moved.

**Goal.** Given one soldier's perceived situation, compare all eligible cover responses in the same units, once. The score that selected an option must be the score compared with its alternatives and explained to the player. Execution reports whether the chosen action worked. It cannot silently pick the next action.

| Order | Roadmap | Deliverable | Evidence before accepting |
| --- | --- | --- | --- |
| 1 | [B4](checkpoint_roadmap_2026_12.md#L1233), [A7](checkpoint_roadmap_2026_12.md#L513), [A12](checkpoint_roadmap_2026_12.md#L673) | Shared snapshot, candidate scores, bounded evaluation and one winner | Parity fixtures for extraction, regression tests and A/B for scoring changes |
| 2 | [A12 follow-up](checkpoint_roadmap_2026_12.md#L673) | Distinguish route detours from lost movement, then reconsider once | Engine probe, paired detour and displacement cases, A/B |
| 3 | [D1 follow-up](checkpoint_roadmap_2026_12.md#L1454) | One hearing contribution per event and separate evidence for direction | Event arithmetic, locality tests, A/B for the leader change |
| 4 | [D7](checkpoint_roadmap_2026_12.md#L1559) | Isolated morale curves, traces, a design decision and measured tuning | Baseline parity, maintainer decision, then A/B and playtest for selected changes |
| 5 | [A4](checkpoint_roadmap_2026_12.md#L419) | Opt-in contact cover through the same decision | Mission guards, outcome fixtures, A/B and human go/no-go |

Finish 1 before 2. Work on 3 can be isolated from movement, but integrate it before measuring 4. Start 5 only after 4 has a recorded decision, which may be to retain baseline rates. Use a separate reviewable change for each mechanical extraction and each behaviour change. Do not commit, merge or push without instruction.

## Boundaries for all five changes

Read [project instructions](../AGENTS.md), [SQF conventions](../addons/main/AGENTS.md), [test harness](../tools/AGENTS.md), [documentation rules](AGENTS.md) and the [testing skill](../.agents/skills/bcombat-testing/SKILL.md). Record the scoped plan and resolved engine facts under the relevant checkpoint item before coding. Keep roadmap identifiers in documentation only.

- **Eligibility** belongs to [predicates.sqf](../addons/main/lib/predicates.sqf#L139), [movement.sqf](../addons/main/lib/movement.sqf#L183) and [owner.sqf](../addons/main/lib/owner.sqf#L152). Preserve locality, scope, life state, remote control, mission AI locks, garrison, stance, forced speed, waypoint bounds, explicit orders, grenade evasion and action ownership. Movement permission and permission to fire are distinct. Apply destination constraints before ranking and recheck at dispatch. A mission exclusion can never be overcome with points.
- **Preferences** such as protection, progress, exposure, readiness and commitment belong in the score. A search budget limits measurement. It must never remove a known valid fallback. **Execution** stays in the existing task registry, with claims and release through the owner API. One new action at most per decision. New sensor and scoring helpers issue no commands. Leave pre-existing leader hearing effects in their original handler.
- Use existing functions unless a new domain helper materially simplifies a call site. Keep the hot path synchronous, bounded and free of new loops over all units. Use the project's `CBA_fnc_directCall` convention at scheduled entry points requiring atomic state changes. No persistent situation cache, new scheduler, global path service, squad planner or new group orders.
- This increment covers reactive cover, requests, movement feedback and later contact. Keep the halt trigger and halt-specific leash, epoch and release policy. It uses the shared destination scorer. Smoke, return fire, general initiative, pursuit, throws and rejoin keep their current admission and execution logic. Recording a downstream override is in scope. Making all of those actions compete is a later B4 increment. No route-based smoke rewrite, `calculatePath` rollout, hop redesign or pressure-dependent drag threshold here.
- New state is local, bounded and owned by its module. Clear it on the relevant cancellation, expiry, death, disable, scope exit and [locality loss](../addons/main/lib/unit.sqf#L115). Recheck identity, locality, eligibility and orders after any yield. No engine command on a remote unit. Restore only overrides that bCombat owns.

## 1. Consolidate cover utility

**Starting point.** [evasive_cover](../addons/main/lib/suppression.sqf#L149) constructs options and handles posture, caching, search and dispatch. [utility.sqf](../addons/main/lib/utility.sqf#L26) supplies the comparison, drive, pressure and Press curves. [find_cover_pos](../addons/main/lib/cover.sqf#L792) selects one destination using two rankings. Its Fight comparison retains `_bestFinal` internally but exports `_bestScore` without the Fight adjustment. The [63 shortcut](../addons/main/lib/suppression.sqf#L279) can also discard a move scoring 69 against a Stay of 65. The previous attempt to raise the shortcut lost ducking on throttled calls. See the [recorded regression](checkpoint_roadmap_2026_12.md#L540).

### 1a. Extract without changing behaviour

1. Characterise the existing calls from [bullet_react](../addons/main/lib/suppression.sqf#L636), [eh_hit](../addons/main/lib/event_handlers.sqf#L101), `react_cover` and [halt_try](../addons/main/lib/halt.sqf#L48). Capture fixtures for protected, moving, unprotected, no anchor, bearing only, hit, explicit request, cooldown and order cases. Record the returned string, posture expiry, task and owner, scores, smoke eligibility and reservation. Preserve these in the extraction.
2. Keep `bcombat_fnc_evasive_cover` as the adapter. Move reading inputs, gathering candidates, choosing and applying into separate helpers. Use a decision-local snapshot in `utility.sqf`. Pass expensive geometry to `cover.sqf`. Read the soldier's state once for scoring. Do not read time, disposition, engine orders or unit variables again inside the comparator. Perform live guard checks again before issuing a task.
3. Use the following internal contracts. Names are suggested, fields and units are required. Keep existing public call and return shapes for tests, debug and other modules.

| Record | Contents |
| --- | --- |
| Situation | Unit, time, trigger, priority, position ASL, order and plan including mode, motion, stance and permitted postures, current action, slot and leash, allowed actions, perceived threat ASL with provenance, age and error, proximity, hit flag, suppression and alertness (0–100), disposition, raw drive, heading, pressure, effective drive, previous commitment and search availability |
| Option | Stable key (action plus destination identity), kind `stay` / `continue` / `press` / `cover`, destination if applicable, payload for dispatch, proposed posture, engagement stance, named numeric terms, total and measurement flags. Use distinct keys for different spots. An unchecked term and a measured zero must be distinguishable |
| Result | Winning option, scored alternatives, search status, trigger, relevant inputs and any dispatch override. Keep full precision through comparison. Round only in legacy display fields |

4. Keep the existing cover tuple `[posAGL, object, type, meta]` and `find_cover_pos` wrapper for callers needing just a destination. Share an internal candidate collector and evaluator with the reactive caller. Keep grouping, occupancy, floor separation, reservations, hard/soft cover restrictions, blacklist, building low-slot alternative and terrain fallback. Keep the indoor/outdoor type and coordinate conversions. No per-candidate HashMap allocation for diagnostics in the inner geometry loops. Retain cheap components for shortlisted candidates.
5. Retain `bcombat_cover_decision`'s first five fields for [debug](../addons/main/lib/debug.sqf#L195), tests and [bench_attack](../tools/test_harness/bcombat_test.VR/bench/bench_attack.sqf). Append a compact explanation when debugging. Include trigger, winner key, runner-up, unrounded terms, budget use, rejected/unmeasured reasons and actual dispatch outcome. Keep a single best-cover summary for existing readers. No per-bullet history. Preserve the public `bcombat_evasive_cover` cache layout including index 6 for the posture deadline.

**Exit 1a.** Deterministic fixtures match the input revision, including known anomalies. Retain the old comparator only for the extraction. Remove it when 1b replaces it. Capture search time and counts on the same fixtures before and after extraction as a narrow [H5](checkpoint_roadmap_2026_12.md#L1905) check. Avoid expanding B4 or adding caching without measured need.

### 1b. Make one comparison authoritative

The following are proposed implementation decisions. Introduce and test them separately from 1a. Implement 1b and 1c together so a new score never runs with the old cutoff.

Use this call sequence for the reactive adapter. The names describe responsibilities. Keep all engine writes in the adapter, including reporting and cache updates.

```text
validate caller and resolve mandatory orders or an existing committed task
read situation and check whether the previous answer is still valid
gather eligible non-move candidates and their proposed postures
if a solve is allowed and a move could still win
    collect valid destinations and cheap scores
measure remaining eligible benefits within the shared budgets
compare all available options once, including any measured benefits
revalidate the winning action, apply it once, record the actual outcome
```

The halt adapter requests destination candidates only. It keeps its own no-move criteria. Section 5 adds a caller with the same comparison and narrower eligibility.

1. Compute pressure and drive with the [current curves](../addons/main/lib/utility.sqf#L37). A hit or explicit cover request still forces full pressure. Apply `drive = rawDrive × (1 − pressure)` once. Preserve the current Press weights and fading commitment. Press represents continuing engine behaviour. It never issues an attack command. Keep the old request and unknown-bearing restrictions.
2. Offer Stay and Continue independently whenever each is valid. An explicit protected order remains mandatory. Keep the current body-height probes, 8 m protected destination check and +20 commitment. A mandatory external move bypasses this voluntary competition. Stay has no travel. For an already planned Continue retain its existing no-new-detour valuation in this pass and label it explicitly. No progress or shelter refund for travel that was never charged. Keep a current cover hold's existing ownership and release path.
3. Gather the existing bounded destination set. Every feasible finalist retains its [base terms](../addons/main/lib/cover.sqf#L164). Use `base + bonus + travel + exposure + direction + vertical + slot + path + engage` with signed terms. Keep `exposure` as the existing long-distance surcharge beyond 14 m. Keep `path` at +0.6 per sheltered metre, with the existing short-run cutoff, six-sample cap and perceived anchor. Record exposed metres separately. Mark short, unsampled routes unknown. The estimate describes a straight segment, never confirmed reachability. Preserve the final-metre arrival bonus as a separate reliability benefit.
4. Retain [reactive intent rules](../addons/main/lib/cover.sqf#L34) initially as eligibility for an engagement benefit only. Every feasible spot competes on protection. Where Fight or Hold is permitted and the existing lane, visibility and stance probes succeed, add `15 − (10 if full hard cover else 0)` as a named engagement term. Otherwise add zero. This keeps the protected fallback when no stance works and deliberately removes the old discount on blind full cover. Use the same opportunity test for a feasible protected Stay or Continue when eligible. Keep a rough fire bearing strictly defensive. Never aim or enable engagement using it. Hold fire and mission locks disallow engagement value.
5. Sum once and select the highest total with `bcombat_fnc_utility_best`. Break exact ties in the order Stay, Continue, Press, then original candidate enumeration. No extra winner-specific weights or rounding. The winning destination's `meta.score`, sum of `meta.terms`, score passed to the comparator and logged score before display rounding must agree. No second Fight winner or hidden engagement bonus. Keep only the best destination when passing through the legacy wrapper.
6. Preserve current Press hysteresis. Start it only when Press actually beat available cover. Leave other hysteresis weights unchanged. No new randomness. Defer smoothing the loose-pass threshold and retuning progress. At full drive a sheltered forward metre currently nets +0.6 up to the 10 m progress cap. Cover that intentionally in a test.

### 1c. Bound the work and apply the result

- Remove the fixed `63` shortcut. An early win requires a proven upper bound including every possible positive term for the current context. For anchored incoming cover at current weights, a conservative move bound is `55 + 8 + 0.6 × 10 + 15`. Derive it from the constants and assumptions or omit the shortcut. Compare against actual Press and any other feasible non-move first. Never apply the anchored bound to roof bonuses or an unmodelled input.
- Retain **four route evaluations and four engagement checks per solve**. Keep the best cheap option even when unmeasured. Evaluate the best cheap destination first for route shelter, then allocate remaining checks by optimistic total including possible engagement. Give each type of check its own budget. Count checks for Stay and Continue against the relevant budget. Cache observations within this decision. Unchecked positive bonuses contribute zero. A candidate remains eligible on its known score after either budget runs out. Break early only when remaining bounds cannot win, including tie priority. Do not require finding the exact optimum among unmeasured alternatives.
- Separate the one-second reaction cache and movement-search throttle from posture. Reuse only a still-valid decision. A hit, materially different trigger, lost protection, order change or new threat must invalidate incompatible reuse. If movement is unavailable or throttled, retain valid Stay/Continue and refresh the protective posture through the existing hold mechanism. Never write `bcombat_cover_meta` or request a stance for a losing probe. Revalidate on the next permitted solve. No forced movement on a throttle miss.
- Apply one winner after final admission. Preserve `stay`, `continue`, `press`, `move`, `smoke` and `""` caller semantics, including no-cover fallback. Keep the [existing smoke handoff](../addons/main/lib/suppression.sqf#L350) for reactive moves only. Log both choice and outcome if smoke substitutes or task admission fails. Reserve only after successful `task_set`. Preserve release, hold and rejoin.

**Acceptance fixtures.** Extend `test_cover_decide`, `test_cover_intents`, `test_cover_path` and `test_evasive_cover`. Exercise the production scoring code with synthetic terms and the whole adapter with VR geometry.

- Low spots A = 41 and B = 35, Press = 38. Only B can engage. B wins with 50. Block its lane and A wins with 41. Adding an opportunity cannot lower the best attainable score on this fixed, fully evaluated set.
- Low Stay = 65, sheltered forward cover = 69 with engagement disabled. Search allowed selects the move. Search throttled keeps the protective posture. A later allowed call can reconsider. Isolate the arithmetic with a synthetic snapshot, then use a separate live fixture for ducking during throttling. Full cover, explicit orders and stance locks remain protected by their actual eligibility and scores.
- Four open 14 m routes scoring 34 before bonuses and one open 4 m route scoring 39. The 39 survives optimistic sorting and the cap. Verify both budgets, deterministic ties, term sums, no-anchor fallback and no stale engagement data.
- Recheck hit versus cached Press, no move on failed admission, smoke fallback, existing hold replacement, no fighting from an inferred bearing, and no regression of the halt-only path. Compare `cover_intents`, `route_exposure`, `attack`, `evasive_cover`, `halt_cover` and `advance`. Watch `choice_loose_pass` for lost posture and a town scene for solver cost.

## 2. Separate movement failure from the next choice

**Starting point.** [task.sqf](../addons/main/lib/task.sqf#L1584) tracks the minimum horizontal distance, aborts at +5 m under `ATTACK`, then separately checks destination mismatch to reissue the move. [owner_move_intact](../addons/main/lib/owner.sqf#L283) deliberately tolerates an underlying attack. It cannot prove that the leg is following the intended route. [Cleanup](../addons/main/lib/task.sqf#L1857) writes a future check time. The [reader](../addons/main/lib/suppression.sqf#L286) imposes another second. This is approximately two seconds of retry delay and no scheduled evaluation.

### 2a. Collect evidence before changing the classifier

1. Extend [BCB_traceMoves](../tools/test_harness/bcombat_test.VR/bench/helpers.sqf#L163) in the harness only. Record leg identity, type (indoor/outdoor), position and height over time, distance to spot, command, expected destination and mode, time since issue, movement, completion/failure, reissue count, ending and subsequent decision. Keep the pre-move engine destination distinct. Count how often +5 m was crossed **even on successful moves**. A metric defined by the same cutoff as the abort cannot validate the cutoff.
2. Add one outdoor control, one long wall with an offset entrance and one enterable building with a confirmed indirect route. Run each with a normal move and with an underlying engine attack. Use an actual `buildingPos` and confirm on the trace that a baseline run reaches it after increasing its horizontal distance by at least 5 m. Include a case where the underlying attack demonstrably retakes the plan. In the probe only, disable just the early abort to observe full trajectories. A fixture that never detours or never loses a move supplies no evidence for that case.
3. **Verify** whether `expectedDestination` remains tied to the final cover spot on a bend, shows an intermediate point, or changes to the engine objective. Check startup, reissues and the period after cleanup. [Existing probes](command_ownership.md#L257) show startup lag and a stale destination after `doStop`. Never treat a single mismatch as proof. If the observations cannot discriminate, retain the existing failure/completion/deadline checks and disable the ambiguous early abort for that class of movement. Record the limitations.

### 2b. Change only execution and its feedback

- Extract a pure leg classifier in `task.sqf`. Feed it sampled observations, never the soldier's temperament or morale. Track leg start, last issue, closest distance, whether the plan has ever matched, mismatch duration and last progress in one task-local record. Reset on a new leg or switch from `doMove` to `moveTo`. Reissuing the same leg restarts its startup test. Do not let repeated issues extend the overall deadline.
- Preserve preemption, locality, mission-order, arrival, engine failure, completion and timeout precedence. Only an active `moveTo` under `ATTACK*` can be classified as dragged. Treat +5 m as suspicion. Initial probe hypothesis for confirmation is a previously established cover destination, then a persistent replacement toward the separately observed attack plan, increasing distance and no recovery for 1 s after the existing 2 s startup grace. Use the existing 2.5 m destination tolerance. Require the probe to support this interpretation before enabling it. A stale, absent or intermediate point alone is insufficient. Share the observation between reissue and abandonment so they cannot disagree within a tick. Preserve bounded reasserts and the indoor travel allowance.
- Log one terminal reason and measured evidence. A confirmed drag releases the soldier's reservation and leaves the spot available. Keep existing policies for failure, short completion and timeout. Preserve [cleanup](../addons/main/lib/task.sqf#L1085), buried STOP hand-back and [task_self_clear](../addons/main/lib/task.sqf#L92). No added `doStop`, `doFollow` or changes to group behaviour.
- **One reconsideration.** Initially only a confirmed drag of a reactive cover move (incoming or hit) may request it. A halt, request, contact or reconsidered move must not start this chain. Capture the original trigger and perceived threat identity before cleanup. After the original task clears and rejoins, enqueue one local, cancellable check through [CBA_fnc_waitAndExecute](../addons/main/lib/task.sqf#L1150). Use a unique pending token, an explicit earliest time (~2 s, respecting the existing strict cooldown comparison) and expiry at 4 s after failure. No repeating timer. Check the actual cooldown and consume the token before evaluation.
- Invalidate on a newer reaction or successful task admission, owner/order change, scope loss, locality change or death. Recheck group, AI eligibility, movement admission, no current task/claim, no grenade evasion, continued engine attack and fresh perceived threat information (same hostile target, valid anchor, age in [0, 10) s, usual reactive error bound). Use the existing knowledge helpers here and share that validation when §3 lands. Skip a stale callback silently except for debug. Bypass stale choice reuse, never mission guards. Use current suppression, alertness, heading and position. Discard a stopped leg's stale target as an attack heading. No synthetic hit, extra suppression, replayed bullet, smoke or repeated alert. An absent fresh anchor returns control to the engine. A new move uses the usual registry and cannot schedule a second reconsideration. A genuine new incoming event can start a new decision.
- Keep the token in one unit-local variable separate from the released movement claim. Clear it on newer admissions and locality teardown. A delayed callback must compare its own token before clearing anything. The [group CommandChanged handler](../addons/main/lib/owner.sqf#L218) cannot identify the member from its event payload. Validate the individual unit's live command before invalidating anything, and never issue commands inside that handler.

**Acceptance.** Extend [test_attack_cover](../tools/test_harness/bcombat_test.VR/tests/test_attack_cover.sqf#L254). Keep K6 as cleanup coverage. Its forced negative threshold cannot test classification. Add deterministic sample sequences for transient divergence, sustained takeover, an entrance detour, stale startup and missing evidence. Add live checks for one re-evaluation without another bullet, cancellation by a new order/HC transfer, no retry chain, no stale claims, restored AI state and no blacklisting on drag. A/B `attack` including `attack_red_heavy` and the new detour scenarios. Compare actual arrivals, elapsed time under lost movement, false abandonment of proven detours and the next decision. Watch town fights and player-issued Engage in hosted play.

## 3. Give hearing one contribution and keep direction separate

**Starting point.** [soundalert](../addons/main/lib/hearing.sqf#L99) gives all listeners background gain, then some leaders receive a second `bcombat_alert_noise` gain from the same report. Friendly and own reports pass `objNull` into [get_threat_anchor](../addons/main/lib/geometry.sqf#L62), which can substitute the nearest known enemy. This conflates a readiness cue with new directional evidence. [alert_raise](../addons/main/lib/fsm.sqf#L96) stores both in the last-event record.

### 3a. Extract event handling

1. Separate the pure distance/loudness/side calculation, window update, level accumulation and leader side effects. First prove parity. Preserve existing shooter relay throttling, [MP event payloads](../addons/main/XEH_postInit.sqf#L42), local listener ownership, `HEARING` lock, configured range, existing silenced-shot handling and the 0.5 friendly factor. For the background term preserve the current falloff, loudness cap, minimum gain and order of operations in [alert_gunfire](../addons/main/lib/hearing.sqf#L71). No B5 network redesign.
2. Give the internal listener function an explicit event kind from the two existing handlers. Zero loudness alone cannot distinguish a silent report from a grenade relay. Keep existing direct-call fixtures compatible. Preserve grenade handling, including the existing leader behaviour, outside the gunshot merge. Keep the leader's pre-reveal precision check, reveal, escalation, investigation and posture window independent of the scalar gain.

### 3b. Correct semantics

- On a gunshot calculate `background` as today. Calculate `leaderNotice` only when the existing enemy-leader detection and low-suppression guards pass. Use `max(background, leaderNotice)` once per listener, then apply the existing one-second strongest-report window and diminishing returns. Preserve the incremental excess rule for a later stronger report. Apply the legacy posture window once under its previous conditions even when no additional scalar gain is due. A zero background setting leaves the independently configured leader notice available. From zero, simultaneous eligible gains of 8 and 10 must produce level 10. With leader notice disabled, the same background report gives 8 without a leader posture window. Document the two settings and check their zero combinations.
- Keep `alertness` a pure numeric read. Keep `alert_source` as the cause and perceived fix of the last contributing event. A friendly or own shot and an unplaceable enemy report carry an empty anchor and error −1. Never ask the generic anchor helper for the nearest enemy on a friendly report. Preserve the source label expected by existing consumers. Log side separately when useful.
- Add one read-only **perceived contact** helper in [geometry.sqf](../addons/main/lib/geometry.sqf#L12) for 4 and 5. Input is unit and an explicit candidate enemy. Return validity, identity, perceived ASL point, age in seconds and uncertainty in metres. Reject null, non-hostile, dead, ignored, unknown, unknown age and unusable fixes. Use `get_target_knowledge` and the existing anchor quality checks. Never derive freshness from the last alert time. A later friendly cue cannot refresh or erase independently known contact. Keep bearings out of this API. Avoid duplicating the engine's knowledge in a second long-lived store.

**Acceptance.** Extend `test_alertness`, `test_mp_hearing`, `test_danger_queue` and `test_settings_init`. Include a leader eligible for both gains with a known initial value, a non-leader, equal and stronger reports, friendly/own fire while another enemy is already known, missing fixes, disabled hearing, zeros and grenade relays. Show that background gain alone changes neither suppression nor posture. Preserve independent leader posture. Check server/HC ownership before and after transfer. Compare `contact` and `attack` for leader/member alertness, Press and cover choices. Do not retune weights during this change.

## 4. Make morale evolution measurable, then decide its shape

**Scope.** The [D7 brief](checkpoint_roadmap_2026_12.md#L1559) explicitly reserves the curve choice for a design discussion with Cedric. The deliverable before that decision is a trace, an executable comparison of candidate curves outside production and a recommendation. Keep current gameplay defaults until that choice is recorded. A decision to retain them is a valid outcome. Keep harness experiments out of the shipped addon.

### 4a. Establish the baseline and explore alternatives

1. Trace the current code before extracting helpers. [Alertness](../addons/main/lib/fsm.sqf#L68) decays on read with a 30 s half-life. A gain `g` adds `(100 − level) × min(g, 100) / 100`. [Suppression accumulation](../addons/main/lib/fsm.sqf#L20) rounds up, and [recovery](../addons/main/lib/suppression.sqf#L930) carries fractional remainder on a [one-second schedule](../addons/main/lib/suppression.sqf#L1093). Capture when zero-penalty posture events reset `next_recover` and when a closer pass adjusts an existing window. Neither the stance deadlines nor the bullet coalescing timestamp is a reliable last-positive-gain clock.
2. Add harness-only, per-soldier samples at 1 Hz plus event markers for heard reports, perceived contact, hits, suppression gains, posture windows and recovery. Include level before/after, actual elapsed time, perceived contact age and error, current cover tier, effective drive, pressure, Press contribution, winner and margin. Use no new production getter on the baseline side of an A/B. Use the same sampled event streams for all candidate curves.
3. Compare baseline with at least the following models independently for each channel. Use pure helpers and explicit time in harness code. Treat constants below as experiment inputs.
   - Alertness A keeps exponential decay and overlays a temporary minimum of 20 for a known enemy within 150 m with a valid recent fix (<10 s and within the same error bound as §5). Calculate the minimum at decision/read time from cached, timestamped perceived evidence. It must expire even if maintenance stops refreshing. Do not write the floor back as a fresh sighting.
   - Alertness B holds the decayed level for 5 s after a qualifying positive cue and then resumes the same exponential. Compare a visible but silent opponent explicitly. A hold alone may fail that case.
   - Suppression A retains the existing curve and starts recovery 3 s after the last positive incoming event. Suppression B keeps current onset and changes only the proportional component (try 0.75× and 1.25×). Preserve cover multiplier, floor, fractional remainder, zero-recovery freeze and the separation from pose timers. Include baseline gain and an isolated gain sensitivity run. Do not change gain and recovery together when attributing a result.
4. Replay single contact, watched silent enemy under hold fire, friendly-only activity, isolated and sustained reports, repeated close passes, single hit, a lull, interrupted recovery and loss of knowledge. Compare peak, time above pressure thresholds 20 and 65, time to half and to settle, changes of winner, and alertness remaining after evidence expires. Capture `bench_lull`, `bench_contact` and `bench_attack` traces as well as scripted timelines.
5. Present a short table under D7 with observed shortcomings, candidate trade-offs, affected events, constants and the recommendation for each channel. Settle both accumulation and decay with Cedric before adopting a model. Do not infer approval from the examples above.

### 4b. Implement the chosen model

- Extract pure time/level maths from the existing functions and prove baseline equality first, including rounding and partial recovery. Then implement only the selected change per channel. Keep one production curve per channel. Preserve lazy alertness reads and the current suppression handler cadence. No per-frame contact scans, new random factors, skill remapping, stance changes, unrelated Press tuning or new sliders.
- If a hold is chosen, record its deadline on a qualifying event. Settle the prior decayed level before applying a new gain and refreshing the deadline. Ignore duplicate/zero signals for the hold. If a knowledge floor is chosen, keep raw and effective values distinct and use the same effective value in scoring and the overlay. Expire stale or ignored evidence. Preserve the ability to disable configured gains. Reset new temporal state in the correct lifecycle, including [suppression_reset](../addons/main/lib/suppression.sqf#L1003) for suppression only.
- Keep both levels in [0, 100]. Suppression never reduces alertness. Holding drive and disposition fixed, raising pressure cannot improve Press, and full pressure removes all alertness-driven advance. Check the low-suppression dead zone separately. Comparing the two maximum coefficients alone does not prove the response to small events.

**Acceptance.** Extend `test_alertness` and `test_t9_suppression` or split a short `test_morale_recovery`. Test exact boundary times, re-reads at the same time, no refresh from a duplicate, knowledge expiry, no hostile information gained from own shots, zero recovery, fractional carry, locality and no alteration to posture expiry or suppression skill restoration. For each adopted change compare `contact`, `lull`, `attack` and `advance`. Check whether squads remain alert through a quiet contact and calm down when it ends. Record the human assessment before finalising rates.

## 5. Offer Fight cover on fresh contact

**Pilot scope.** [A4](checkpoint_roadmap_2026_12.md#L419) and [question 1](checkpoint_roadmap_2026_12.md#L2099) leave the default open. Start with one global CBA checkbox `bcombat_allow_contact_cover`, default **off**, under the existing Cover feature category. This is a proposed trial, not a release-default decision. AI-led on-foot subordinates in COMBAT following a moving formation only. Exclude leaders, player-led groups, independent `ATTACK` orders, halted groups and AWARE patrols for this increment. No contact-triggered group escalation, hidden enemy tracking, new cover mode or group threat cache.

### 5a. Build contact options through the shared evaluator

1. Add a small contact entry point beside [halt_try](../addons/main/lib/halt.sqf#L48) or in `lib/contact.sqf` compiled before maintenance in [XEH_preInit.sqf](../addons/main/XEH_preInit.sqf#L60). Use the existing [maintenance tick](../addons/main/lib/maintenance.sqf#L207), after halt admission and before initiative. Reuse its candidate enemy. Skip the hand-back tick and any active task, claim or scout. Consult live ownership again after previous maintenance actions. Ensure halt and contact are mutually exclusive by group state, even if halt cover is disabled. Do not rely on `formationTask`.
2. Use `is_ai_unit`, detail range, `can_move_to_cover`, current formation membership, member cover mode, `owner_may_act` with initiative priority and movement resource, `may_open_fire` and mission fire locks. Respect orders and `AUTOCOMBAT`. Skip grenade evasion, current reaction, hits or nearby incoming fire in the last 2 s, suppression above 25 and a pending movement reconsideration. Use a real timestamp for hits if the current bullet window does not cover them. Never move from a held STOP, explicit move or a mission stance that cannot support the candidate. Put any new shared guard in `predicates.sqf`.
3. Require a live, hostile and placeable personal or group contact from §3, age in [0, 10) s, error no greater than `max(2 m, 0.2 × perceived range)`, between 15 m and the existing range helper's limit. Use only perceived positions. Ambient alertness, friendly fire, a nearby casualty or a rough bearing alone never supplies contact. Do not require the rare first-contact event. Compute readiness from the effective alertness established in §4.
4. Allow one search per eligible soldier per 5 s, including failed searches. No loop of new attempts within one maintenance tick. Use a contact-only timestamp so later reactive cover is never throttled by this search. Never write the incoming-fire cooldown or cache on a contact decision. Respect the usual reservation and occupancy tests. Intersect the valid formation-slot area (use the member radius from `leash_area "hold"`) with the mission area from `leash_area "fight"` and `can_move_to_cover(unit, position)`. Missing slot means no contact move. Keep straight-line destination distance within 3–10 m, using the halt constants, and reject out-of-bounds candidates before selection.
5. Use trigger `"contact"` and its own context in §1. It is neither an incoming round nor an explicit request. Derive drive from the existing plan and pressure from current suppression. Do not invoke the request path that forces pressure to 1. Keep Stay, Continue and Press as applicable. Only offer a new contact move to hard cover with a verified engagement stance. Skip the contact move if the current position already protects the soldier against that contact. No trigger-specific movement command.
6. Apply a named **switch cost** to contact moves only. Start with `15 + 10 × (1 − alertness / 100)` points, so a less alert soldier requires a larger improvement. These are proposed pilot constants. Preserve the existing alertness term on Press and log both effects. Compare with the best available non-move through §1, with ties favouring the current action. No second post-selection margin, die roll, artificial suppression or Press timestamp from a maintenance poll. Test the net effect at low and high drive before tuning.

### 5b. Execute and release

- Dispatch through `task_set` at `bcombat_task_prio_initiative` with `[cover, threat, "contact", -1]`. Reserve after admission. Keep the existing cover claim, hand-back anchor, task cleanup and [bounded non-halt hold](../addons/main/lib/task.sqf#L1889). Do not assign a halt epoch or inherit its long hold. On loss of contact, group or formation eligibility, a new explicit order or mission lock, release through the normal owner path. Recheck the moving slot and mission bounds during travel. Formation membership is an admission test. The owned move itself can replace the formation command. During execution use the recorded group and anchor, live leash and ownership checks. Do not fail the move solely because `in_formation` turned false. Use the existing hold exit path to release when the slot moves on. Never cancel an intervening order.
- This is a deliberate formation adjustment. For this trigger only, bypass the [evasive sprint overrides](../addons/main/lib/task.sqf#L1466), forced speed, forced travel stance, travel watch and direct hops. Keep TARGET/AUTOTARGET untouched. Issue a normal owned movement leg. Do not upgrade it into an attack-specific leg if an independent attack takes over. Reuse ordinary in-cover stance and peek behaviour on arrival. No new aim, targeting or firing command.
- Handle reactive preemption explicitly. [evasive_cover](../addons/main/lib/suppression.sqf#L158) currently treats any running cover move as the answer. An incoming event during a contact move must reach the shared decision with the live destination as a possible Continue. If still best, retain the leg and prevent repeated dispatch. Otherwise yield only the contact task through registry cleanup before applying the reactive winner. The [registry refresh](../addons/main/lib/task.sqf#L181) is specific to fire tasks. Handle Continue without another `task_set`. For a new reactive leg use the registry’s higher-priority handoff with the inherited anchor. During this decision recognise the contact task’s own `MOVE` by its claim, so it cannot be mistaken for an explicit order. Preserve ordinary committed reactive moves. A grenade, player order, death or locality change keeps existing priority.
- Update [command ownership](command_ownership.md), [settings](../addons/main/config.sqf), [readme](../readme.md), [changelog](../changelog.txt) and settings tests. Keep the feature disabled pending review. Defer player opt-in, AWARE contacts, leader movement, squad-wide knowledge caching and cover-to-cover bounding.

**Acceptance.** Add `test_contact_cover` and a separate guards fixture. Verify opt-out parity, contact before incoming fire, no move on noise alone, stale/ignored/uncertain information, protected current position, too-small improvement, advancing slot, competing halt and initiative, mission locks and player orders. Observe actual arrival, retained AI features, one move per commitment, clean reactive takeover, recovered formation and release on locality or scope loss. Add a pre-fire contact benchmark with the same moving formation with and without a useful nearby spot. Compare feature off and on on the same build, plus master, using harness-only configuration. Measure time protected before first incoming fire, exposed time, movement interruptions, forward progress, idle time, slot separation and clean rejoins. Recheck `advance`, `lull` (especially `teams_150m_red`), `contact`, `attack` and `halt_cover`. Keep the pilot off if gains rely on stalling the squad, regress ordered movement or cannot be distinguished from noise.

## Verification and hand-off for each change

1. For mechanical changes prove deterministic input/output parity and run the three tiers below. A new or changed preference, eligibility rule, state update, cancellation or timing is behavioural even if implemented during refactoring. Run A/B for those changes. Avoid adjusting unrelated weights to recover old aggregates.
2. Follow [tools/AGENTS.md](../tools/AGENTS.md). Register tests and benchmarks separately in [initServer.sqf](../tools/test_harness/bcombat_test.VR/initServer.sqf), add test weights to [run_tests.py](../tools/run_tests.py) and preserve HC placement. Isolate fixtures, restore globals and clean up. Use bounded condition waits. Repeat changed live cases ten times on fresh servers, for example `python3 tools/run_tests.py --no-build -k cover_decide --repeat 10 --timeout 500` after a current build. Include `--hc` and the locality test for HC cases. Require 10/10 and diagnose flakes. Bench scenarios must work against both refs, use independent exposure measurements and assert fixture sanity only.
3. From the implementation checkout stop any warm pool used for iteration, then run the following in order. Require suite completion, zero failed tests, an explicit `test_hc_locality` pass and zero RPT script errors or warnings.

```sh
hemtt check
hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 tools/run_tests.py --hc -j auto
```

4. For behavioural work run the full comparison below. For attribution, also use focused runs against the immediate preceding clean revision or a harness-controlled on/off comparison. The integrated branch contains three changes absent from master. A master delta alone cannot isolate the latest one. Do not create commits just to obtain a comparison ref. Example focused runs for §1 follow.

```sh
python3 tools/run_tests.py ab --base master --head .
python3 tools/run_tests.py ab --base 51210bc --head 51210bc -k cover_intents,route_exposure,attack --repeat 6
python3 tools/run_tests.py ab --base 51210bc --head . -k cover_intents,route_exposure,attack --repeat 6
```

5. For live scenes run A/A on the matching baseline with the same fixtures and repeats, then compare both directions of risk. Preserve the expected scripted outcomes. Investigate reproducible regressions beyond baseline variation in posture, progress, exposure, idle time, restoration or test cost. Report ambiguous measurements as inconclusive. Keep the table, ref IDs, settings, fixture limitations and report paths under the relevant roadmap item. Never use a single noisy survival result as a gate.
6. Before declaring any stage complete, update the checkpoint status table and the specific item with branch status (reserve “released” for an actual release), deviations, remaining *verify* facts and tests. Note any manual checks outstanding against the [release matrix](refactor_roadmap.md#L22), including SP, hosted MP, Zeus, player orders, JIP and UI. Record playtest observations separately from automated results. Leave a short hand-off naming the next stage and any unresolved design decision.
