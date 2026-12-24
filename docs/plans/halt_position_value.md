# Keeping a working opening at a free halt

[Decision roadmap](../decision_roadmap.md#p4a) · [Shared design](using_cover.md#first-implementation-at-a-free-halt) · Original candidate, 17 December 2026 · Base `c9f0af4` · `codex/halt_position_value`

**Accepted on master · 18 December 2026.** The maintainer playtested the combined build at `f913181` and approved [integration in `aa68412`](using_cover.md#combined-playtest-and-integration). The original contributor results below describe earlier builds. Released in v1.28.

## Decision and scope

**Initial comparison at `c93e7d5`.** Keeping the crouched opening improved protected observation and effective responses in both comparisons. It also exposed a shoulder and drew more fire. Automatic posture and prompt resumption after a contact changes remain open questions.

A crouched soldier can see around the end of a wall with their torso screened. Will another few metres of cover justify losing that opportunity? The [position panel](../research/position_value.md) found that the ordinary Halt trip often traded observation and effective response for better shoulder protection. A blind mark a metre away had similar obstruction but no clear line out. A soldier behind a lower barrier gained a useful rise **after** moving. The [squad observations](../research/cover_departures.md) found few ordinary Halt requests and many blind holds. This experiment only addresses a fresh Halt trip.

On the original build, [halt_try](../../addons/main/lib/halt.sqf) charges one search after the existing eligibility checks. [find_cover_pos](../../addons/main/lib/cover.sqf) rejects close protection and compares destinations only. A missing winner or one outside the travel or mission bounds already produces no command. The candidate preserves those results, the ordinary candidate set, the existing executor, the opt-in player path and the ATTACK movement policy. No changes to reactive choices, Contact, holds, initiative, order handling during travel, settings or pose.

## Implementation

1. **Characterise the search.** `0146573` added a [live fixture](../../tools/test_harness/bcombat_test.VR/tests/test_halt_position.sqf) and [Halt benchmark lanes](../../tools/test_harness/bcombat_test.VR/bench/halt_openings.sqf). An initial BLUE actor lacked a fresh fix and a diagnostic attempted VIEW with an empty point. The test now acquires naturally under YELLOW before the wall appears and guards the measurement. Stock admitted the 5.25 m detour at 42.82 ± 0.10 despite three-point torso screening and an actual view. Single run `66eac1d7` and four repeats `f80f8973` passed. The stock pilot `ab1-62c1d489cfbe` predates the complete owner journal in `354e528` and is excluded.
2. **Share the existing reading.** Mechanical commit `0bd1f9f` takes an optional destination snapshot with an output array for the low hit. The call to `unit_in_cover` stays inside the ordinary search. Its close veto still applies with or without that output. Existing two-field snapshots in the reactive solver retain their own current-position rules. Tests compared the complete ordinary and shared destination tuples, including unrounded price, geometry terms and budget statuses. Geometry, intent, Contact guards, cover decision and opening checks passed before changing the winner.
3. **Compare once.** At `c93e7d5`, the existing nearest opponent supplies one raw sample. The ordinary defensive age and anchor still use `knowledge_from_raw` and `anchor_from_knowledge`. The [utility comparison](../../addons/main/lib/utility.sqf) uses the ordinary winner's final score, unchanged area, path and engagement caps. Only a permissible 3–10 m trip scoring at most 45 can be displaced. Require a measured low hit within 8 m, personal `sight_fix`, current VIEW above the existing threshold from the real eye to the permitted anchor, then nearby FIRE obstruction to the animated pelvis, spine2 and spine3 from the same bearing. Ignore people and reject missing positions or unmeasured torso distances. Spend at most one extra view and three body rays on that actor and threat. No nominal posture, history, shot or firing-lane credit. A danger timestamp cannot renew a personal sighting.
4. **Commit the result.** Continuing enters `utility_best` first at the existing low hard-cover price of 45. It wins a tie. A higher score, a closed view or incomplete evidence leaves the ordinary move. Player squads skip the comparison. A live ATTACK keeps ordinary movement even if the optional diagnostic favours continuing. Recheck order and assignment, group, halt epoch, search deadline, pressure, task, owner, locality and destination after the scheduled search. Also check the nearest enemy and current slot if the clock advanced. The original observation stays dated. A refusal at task admission leaves no new reservation. Continuing spends only the ordinary Halt search retry and takes no task, claim, command, memory or commitment. A new reaction, order or initiative action is free to intervene. [Ownership and release](../command_ownership.md) are unchanged.

Use local debug levels `4,70` to match the Halt choice to later requests, movement, holding and release. The read gives its reason, VIEW (−1 if skipped) and measured torso distances (−1 on a miss). A new request can still lose the task before movement. The last reactive decision remains independent.

**Revalidation boundary.** The final unscheduled block checks whether the soldier and the ordinary destination are still admissible. It does not recollect geometry, resample the soldier's target knowledge, retest destination occupancy, reread group reservations for scoring or refresh a proposed firing lane. The low hit and destination terms still date from the search. A changed estimate for the same target between frames can therefore go unnoticed. The current-eye and torso tests, if needed, use the original permitted point. The later `cover_launch` checks retain their existing scope. Neither path certifies that the landing will be free, that the way is still clear or that a shot is safe.

## Verification

HEMTT 1.22.0 checked and built with `--no-bin`. Harness self-test passed. Direct checks include a stale sight with fresh danger, absent personal evidence, ignored, friendly or imprecise data, the eight-metre limit, a better unrounded option, a changed bearing, partial torso exposure, no new reservation on refusal, no change to the reactive cache, a repeated request and an actual replacement Move after the search. The fixture forces the ATTACK predicate on the same edge. The separate attack suite exercises Arma's command. Ten fresh opening missions passed (`95599254`, `--no-build -k halt_position --repeat 10 --timeout 500`). Full `python3 tools/run_tests.py --hc -j auto` passed 74/74 in 164 s (`5f522946`, locality passed, zero skips or harness script diagnostics).

The regression injects the replacement Move after a genuine offer inside the search wrapper. A separate **scheduled target check** (`tmp/halt/cross.py`, `crossf5fa90`) delayed return by eight frames (0.265–0.267 s) in four fresh missions. Both unchanged BLUE controls at the blind mark admitted one ordinary move and made one reservation. In the other two cases the fixture introduced and revealed a nearer enemy during the delay. The original remained alive, strict order and assignment still matched, and the nearest contact changed. Both yielded with `threat changed` before pricing. No replacement choice, task, reservation or claim. This probes a known change of identity with scripted knowledge. The bearing tests below change the position of the same opponent.

The full HC suite did not force an ownership transfer inside this new check. Player tests use stand-ins. Human Move, Stop, Return to Formation, Engage and Zeus transitions and a natural target change during play still need observation.

The release gameplay at `c9f0af4` mounted PBO `25a651b3628f…`, candidate `c93e7d5` mounted `fb59619cdcad…`. Full and targeted comparisons use the clean candidate checkout for both sides' fixtures, Linux dedicated Arma 3 2.22.154089, CBA 3.20.0.261124. Fresh servers, shared host, no warm pool. Local reports and logs are under `tmp/halt/` and `.hemttout/test/ab/<run_id>/` in this worktree.

### Controlled lanes

The eight separated lanes use ordinary maintenance, full detail, live personal acquisition, fixed enemy positions except for one scripted change, no damage, no scripted knowledge and no observer feedback. The opening phase allows eight seconds for acquisition before the measured clock. Blind and low walls are introduced at zero. Opposed actors face return fire from 12 s. The turning lane's opponent moves abruptly at 12 s. Remove all opponents at 30 s and issue a Move five seconds later. Report progress at 50 s. Count every assigned actor in its original lane. Repeats are separate missions. Several outcomes within a mission can move together.

Joint time is the fraction of samples with the named wall first from the real enemy eye to three animated torso points, a current personal fix within 2 m horizontally and actual VIEW to the enemy eye or aim position above 0.5. Early joint uses the fixed six seconds at 4–10 s. Eligible shot links match a primary issue to an opponent HitPart by shooter and projectile, counting at most once per projectile. Screened links require all three points at issue. A link from partial screening can still matter. The first sustained screen needs one continuous sampled second anywhere. Shoulder coverage requires both shoulders as well. This measures opportunities and physical exposure with damage disabled.

### Focused comparison

[Archived runs and hashes](../benchmarks/halt_position_value/index.json) · `python3 tools/run_tests.py ab --scenario halt_openings --repeat 6 -j 6` with `--base master --head master` for A/A `ab1-6f7a8276a528` and **reversed** `--base c93e7d57950c39461da03436af4fa19300122dcc --head master` for `ab1-f36569be5e98`. The analyzer accepted all 19 metrics with matching control, no exclusions, mission SHA-256 `920c1d6be5e0…`. For the archive use `--baseline c9f0af4 --candidate c93e7d5` and `--noise` with the A/A directory. Use `--trial` for a single lane. The ordinary and adverse starts answer different questions.

Six measured/emitted actors per side in each row, all 30 seconds before removal, **stock → candidate**. Counts sum across repeats, including subsequent trips. Parentheses give early joint percentages.

| Trial | Halt requests | Joint samples % (early) | Torso % | Both shoulders too % | Screened responses |
| --- | --- | --- | --- | --- | --- |
| 0 Working | 6 → 1 | 8.5 → 88.4 (7.1 → 90.5) | 100 → 100 | 86.4 → 7.3 | 15 → 167 |
| 1 Blind | 6 → 6 | 0 → 0 (0 → 0) | 100 → 100 | 100 → 100 | 0 → 0 |
| 2 Exposed BLUE | 6 → 6 | 0 → 0 (0 → 0) | 92.7 → 92.4 | 92.7 → 92.4 | 0 → 0 |
| 3 Opposed | 5 → 0 | 16.1 → 54.4 (24.2 → 48.2) | 100 → 100 | 64.8 → 23.0 | 30 → 83 |
| 4 Turning | 4 → 5 | 8.6 → 20.5 (18.1 → 53.5) | 88.0 → 94.1 | 65.2 → 59.3 | 21 → 35 |
| 5 Rise | 6 → 6 | 0.2 → 0.5 (0 → 0) | 73.6 → 65.2 | 73.0 → 64.7 | 0 → 0 |
| 6 Partial | 9 → 8 | 3.6 → 0.1 (8.5 → 0) | 69.1 → 82.9 | 58.7 → 80.3 | 4 → 0 |
| 7 Opposed AUTO | 6 → 2 | 4.5 → 15.6 (0 → 23.9) | 100 → 90.9 | 94.6 → 50.4 | 14 → 55 |

- Joint fraction rose in 6/6 working (+44.6 to +96.1 points) and 6/6 opposed MIDDLE pairs (+7.8 to +54.7). Corresponding A/A ranges were −3.9 to +26.1 and −25.9 to +26.5. Early opposed joint fell in one pair. Five incoming requests followed on the candidate opposed lane against one on stock. AUTO joint rose in four pairs and fell in two. Exposed BLUE stayed silent, with mean first sustained screen at 2.21 → 2.24 s.
- Partial starts gained protection but lost activity. Other linked responses also fell from 54 to 40. On the rise, other links rose from 35 to 52 while partial screening rose from 26.4% to 34.8%. The low-barrier response total did not improve in the independent panel. All 48/48 actors on each build gained at least 3 m on the later Move, with no residual claims.
- Keep the contrary same-build mission. On A/A head repeat 4, all eight requested Halt and none reached a Halt hold. Seven made no progress on the later Move. First sustained screening was missing for BLUE, partial and AUTO on that side (45/48 vs 48/48 measured overall). Isolation and harness health passed. Cause unknown. Treat those actors as one affected mission.

### Independent check of the original scene

The coordinator repeated the [position study](../research/probes/position_value/README.md) with Halt enabled on both builds. The two panels `review-f38e903846` and `review-bf6e4378e6` each used eight paired rotations, alternating startup order. `review-ebe582d1a5` added two stock pairs. The observer followed each actor for 44 seconds of contact in a 68-second mission. I checked the offers, follow-up and outcomes in the tables. The coordinator retains these under `tmp/implementation_review/` separately from the benchmark archive. Durations are means and responses are totals at issue. Each role has 16 actors per build. Read stock → candidate.

| Opening | First Halt admissions / searches | Joint seconds | Both shoulders and torso screened, s | Screened responses | Incoming impacts |
| --- | --- | --- | --- | --- | --- |
| Working edge, MIDDLE | 16/16 → 0/16 | 5.04 → 39.69 | 35.06 → 0 | 84 → 619 | 0 → 0 |
| Opposed MIDDLE | 16/16 → 0/16 | 4.51 → 21.90 | 36.81 → 16.98 | 85 → 350 | 0 → 3 |
| Opposed AUTO | 16/16 → 13/16 | 2.49 → 3.70 | 39.06 → 33.54 | 78 → 105 | 0 → 7 |
| Blind interior | 16/16 → 16/16 | 0 → 0 | 44.01 → 44.02 | 0 → 0 | 0 → 0 |
| Exposed BLUE | 16/16 → 16/16 | 0 → 0 | 40.02 → 40.09 | 0 → 0 | 0 → 0 |
| Low wall, AUTO | 16/16 → 16/16 | 0.07 → 0.06 | 34.31 → 33.98 | 0 → 0 | 0 → 0 |
| Changing bearing | 13/13 → 5/12 | 3.86 → 7.79 | 31.25 → 23.78 | 74 → 138 | 0 → 0 |

**A real opening, with an exposure cost.** In the six seconds after the first search, ending at departure beyond 0.30 m, mean joint seconds were 0.17 → 6.00 quiet and 0.20 → 5.93 opposed at MIDDLE. Screened responses were 0 → 99 and 0 → 100. During actual opposition (12–34 s) MIDDLE delivered 13 → 177 screened responses and 0.88 → 12.29 joint seconds. The torso stayed screened for about 22 seconds on both builds while both-shoulder screening fell from 21.03 to 9.29 seconds. Opposing primary issues over the encounter rose from 4 to 128. Two impact links preceded the reactive trip, one arrived during a hop. The two stock pairs gave 5.35 → 9.16 opposed joint seconds over the encounter and 13 → 23 screened responses.

**AUTO warrants caution.** Only three initial decisions changed. During return fire, screened responses were 1 → 0. Opposing primary issues rose from 3 to 55 over the encounter, while torso screening fell from 43.94 to 42.67 s. All seven impacts involved the two soldiers who initially declined in the first panel (rotations 6 and 8), after a later incoming response launched. Five occurred during travel and two during a subsequent stop. The second panel saw no incoming impacts on either posture. These traces cannot locate the wound or establish the damage a stationary soldier would take. No history bonus was tried.

**A blind stop remains unresolved.** The interior stayed blind after moving. A low-ray-only comparison would also have retained all 16 candidate interior and all 16 low-barrier starts. Every low-wall trip produced an actual standing peek and later return. It allowed 107 → 106 responses from less than three-point screening. BLUE stayed silent, gained sustained screening at 4.00 → 3.93 mean seconds and had 3.40 → 3.33 stationary exposed seconds.

**A lost view and the next Move.** In the changing-bearing lane six of seven early continuations led to an ordinary admission at 15.01–15.32 s after the line closed at 12 s. Neither build restored joint sight during the 12–34 s interval. One continuation (second panel, rotation 1) had no further Halt search, 38.74 m peak displacement, 12.81 s stationary in the open and a final gap of 31.48 m to the new duty. Across all turning actors mean torso screening fell from 39.11 to 35.84 s. All mobile actors on both builds matched the later plan and gained at least 3 m (112/112). Visits within 1.5 m fell from 109 to 106, with 13 → 11 in the turning lane and 16 → 15 on opposed AUTO. No residual claims. No ATTACK commands were observed here.

The coordinator checked all eight turning-lane misses. By 15.11–15.41 s each had an unclaimed MOVE with a LEADER PLANNED point within 2 m of the former opponent position. Seven saw no Halt search. Only the second panel's rotation 1 case followed a Halt comparison. This is consistent with pursuit. The observer has no issuer tag, so attributing the missed visits to the new choice or to pursuit would exceed the evidence.

### Full regression comparison

`python3 tools/run_tests.py ab --base master --head . -j 6` produced `ab1-20e3f40f1f79`. All 139 scenarios and 522 rows per side completed. The [analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review) validated the manifest and found 3,094 comparable metrics, with 2,934 measured on both sides. One broad repeat. Keep live differences descriptive.

- Ordinary hold and leader departure gave three movement entries per trial and 0.00 reported exposed fraction during the hold on both builds (4/4 each). Stand-in player Halt off gave no moves. On gave three moves and holds per trial, no AI-only combat offers and no final claims (4/4 each). The follow threshold with player Halt on was reached in 3/4 stock vs 4/4 candidate trials, and in 0/4 with it off on both.
- In `advance_normal` soldiers gained 46.45 → 58.90 m during the first phase but 129.05 → 82.80 m relative to the cutoff later. Leader gain during the first phase was 52.65 → 78.15 m. In `attack_red_damage` ATTACK sample share fell from 0.78 to 0.42, cover moves per soldier from 0.50 to 0.17 and advance from 45.65 to 41.10 m. Each of these means has only two trials per side. The share of lost cover moves was 0.50 among 2/2 vs 1/2 measured trials. The second opening in the stationary close-awareness control recorded a task in 3/4 → 0/4 trials despite a measured response in 4/4 on both sides. No matching broad A/A here. Neither successful controls nor these changing fights establish ordinary-play incidence or attribution.

### Cost and limits

An isolated two-actor calibration `haltcost99388e` used four fresh mission pairs and the regression's working edge. Each measured count found one proximity check, one path and one destination engagement. Hard probes went from six to nine, with one additional real-eye VIEW. A successful candidate trace gave low 5.85 m, torso 5.89/5.78/5.74 m, VIEW 1 and scores 45 vs 42.8202. For timing, repeat maintenance on the same frame, reset only the Halt retry between calls, suppress competing pursuit, initiative and combat actions and decline task admission. Each mission timed four blocks of 20 sweeps with level 4 off, on, on, off. Across 160 sweeps per condition and build, means in ms were 0.744 → 0.869 with tracing off and 0.694 → 0.906 with tracing on. This deliberately selects one eligible search per sweep on a shared host. It excludes actual movement and is no estimate of ordinary frame cost. First pilot `haltcost27ca97` excluded because stock did not enter the current-cover check. The final probe requires the same nearest enemy. Local inputs and logs live alongside `tmp/halt/cost.py`.

## Original recommendation and handoff

**Original playtest question.** Is preserving the opening worth the extra exposure? It recognises a genuine opening and preserves the ordinary trip from the exposed BLUE and useful-rise controls. The repeated gain under opposition came with much less shoulder protection. AUTO under return fire remains a weak case. The changing-bearing misses merit watching even where an unclaimed Move took over. The later combined playtest was positive. Damage-enabled outcomes at these specific openings remain unconfirmed.

Compare `c93e7d5` with `c9f0af4` at a quiet wall, then allow opposing fire against MIDDLE and AUTO. Watch the first shot after the opening closes, the shoulder left out, later incoming movement, blind pauses and response to an edited order or departing leader. Check player squads with Halt off and on and the [manual release matrix](../../tools/AGENTS.md#manual-release-matrix). Reconsider the price if the extra return fire overwhelms the response gain or a voluntary trip is repeatedly missed. Leave history, other postures and changes to existing holds for separate decisions.

The [combined verification](peek_ownership.md#coordinator-verification-of-short-arrivals) includes the short-arrival correction and checks of the original Halt controls.
