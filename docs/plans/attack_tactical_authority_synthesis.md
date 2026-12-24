# Native ATTACK during cover travel and holds

**Merged in `3092c49` · released in v1.29.** Built on [cover reassessment](cover_reassessment.md) at `ceb886e`. Fits [ATTACK as an objective](../decision_roadmap.md#attack-as-an-objective). [Integration on master](#integration-on-master) supersedes the original candidate recommendation.

## Evidence and plan

[Codex](attack_tactical_authority_codex.md) at `1be8860` found that even a same-frame cancellation can cost pursuit. In the short withdrawal fixture, 15/16 regained sight on the parent, 1/16 with broad cancellation and 13/16 with selective cancellation. Its eligible holds in the main field comparison bought recovery alone. Gemini at `4e27efe` found that losing sight should favour leaving blind cover as fire subsides, that low barriers can support participation, and that a new order can still be hidden on the first frame. Its large survival gain came from two repeats of an earlier build. Compare both sets of scenarios on one build before inferring benefits.

Keep Codex's selective first planner leg, synchronous inspection and restoration, exact-speed snapshot, player protections and single hold callback chain. Bring across Gemini's distinction between a position and a cleanup obligation, low-cover participation, decay of shelter value, evidence on retry timing and controlled fixtures. Avoid repeated cancellations, blind restraint, mid-leg guesses at authorship, or a new controller that competes with the existing opening and fire tasks.

## Decision and ownership

- Only an AI-led fresh reactive trip can interrupt on a hit, a high-pressure or long incoming-fire leg, or reconsideration after confirmed drag. Keep quiet short legs, completed hops, later planner interruptions and player-led engagement on the existing paths. Recheck live permissions. Yield to any uncovered duty. Keep cooldown accounting tied to a real commitment.
- During a hold, compare native manoeuvre, recovery and fighting from current perceived shelter. Require actual firing clearance for a working position. Use the existing opening owner to improve the view. Restraint has to earn its time, loses on ties and cannot extend the ordinary hold.
- Retire positional benefits after departure while preserving buried STOP cleanup. Release speed on expiry, task or control change, displacement, lost opportunity, new duty, or ownership loss. Leave external speed changes alone. Keep the accepted editable waypoint policy.

## Verification plan

Exercise quiet travel, interruption, concealed orders, exposed and protected holds, release after lost contact, and restoration. Run HEMTT, harness self-test, dedicated and HC tests, repeated focused checks and paired benchmarks with same-build controls. Evaluate travel, shots and reacquisition alongside exposure, pace, order response and results with damage. Check radio, visual quality, player and Zeus control, real terrain and multiplayer in play.

## Combined candidate

Gameplay commit `ed376d9` follows the Codex delivery. Both agents independently reproduced immediate individual BLUE, read and restore. A brief command change can have a much longer effect on pursuit. The policy spends it only on the first necessary planner leg, including after an incomplete initial hop. We retained the existing native fallback for an ATTACK that starts over an already issued move. On the first frame, a buried Move of our own and an intervening private Move can have identical stale plans. This candidate never assumes the former.

- [Travel](../../addons/main/lib/task.sqf) still works inside the existing unscheduled launch or hop handoff. Before interruption, check the task’s original TARGET and AUTOTARGET permissions, current AI control, orders, duty, group and unit fire permissions, locality and speed. A hit or confirmed-drag reconsideration qualifies. For incoming fire require suppression above 25 or more than the 12 m hop limit remaining. Restore the individual mode immediately. A newly visible order vetoes bCombat travel, including a MOVE with an unsettled destination. Release the claim and reservation. A hop already spent the cooldown. For native travel the deadline becomes visible immediately before issue, after the veto.
- Adapted Gemini’s pre-cleanup ATTACK observation from `cb0cc95`. A cleanup doStop can briefly show STOP. Keep the evidence for the existing shortened cooldown and one retry after confirmed drag. The later callback still requires live authority, a continuing attack and a fresh contact.
- [Position and ownership](../../addons/main/lib/owner.sqf) now diverge explicitly. Record the body position once on arrival. At an observed departure beyond 3 m forget the position and any expiry review without issuing a command. The old wall can no longer justify a voluntary rise, a tactical pause or an extension. A hold may still owe normal hand-back. Passing the wall again cannot reclaim it. Checks are sampled and can miss a short excursion.
- [Eligibility](../../addons/main/lib/predicates.sqf) and [value](../../addons/main/lib/utility.sqf) share the Codex owner and the expiry scale. Within 1.5 m at less than 0.5 m/s, check during the first four seconds of ATTACK overlap. A usable personal sighting needs a precise perceived point, live view, estimated muzzle clearance, a usable weapon, range and friendly-fire checks. Two screened torso points suffice. A screened pelvis alone requires separate nearby low cover and an actual firing opportunity. Never infer a useful lane from recent shots. The existing fire owner can still find an opening. A speculative future rise earns no pause.
- Without sight, require two screened torso points, the original threat, active suppression above 25 and recent incoming fire. Apply Gemini’s gradual loss of recovery value after two quiet seconds, still subject to the original quiet window. Ordinary expiry keeps its prior scoring. Native movement wins ties. Activating either intervention spends the discretionary extension opportunity.
- Keep the one-shot 0.01 m/s local cap for at most three seconds of ordinary hold time. Recheck at 0.2 s intervals, ending early on changed authority, duty, focus, loss of value, displacement or expiry. Never reassert speed. The normal task owner can take over cleanly, and an eligible fire task can use the existing timing without adding a second cap. A mission setting exactly the same cap remains indistinguishable. A player-led or remotely controlled squad leader excludes these interventions.

## Interpreting the independent evidence

- Codex’s `a5a92aa` attack-at-claim field visits were 28/48 versus 40/61 on the parent. Only four interruptions occurred in its main panel. All eight pauses were recovery. One entirely immobile damage fixture affected the comparison. Its short-trip withdrawal experiment is stronger evidence for preserving pursuit than the field totals are for a general arrival gain.
- Gemini’s travel and hold study at `e198a5a` reported controller arrivals of 7/8 versus 3/8 on long controlled trips. Its heavy RED benchmark gave 5 versus 2.75 west survivors on average across four trials per side. It used broader interruption, extra travel time, a finishing movement and a different hold controller. Small live samples cannot establish the contribution of any single mechanism. The later cleanup correction and final binary were distinct from that benchmark. The unpublished Gemini implementation is preserved locally at `4e27efe`. The adapted [controlled comparison](../../tools/test_harness/bcombat_test.VR/bench/bench_attack_authority.sqf) runs on both sides using the same checkout.
- The combined build keeps both interventions enabled with no new configuration setting. The optional native lean keeps its existing setting. There is no group policy change, repeated cancellation, or remote combat-mode write. A private command that remains hidden during ordinary STOP cleanup can still be lost.

## Verification and qualification

- The gameplay, `ed376d9`, produces `bcombat_main.pbo` SHA-256 `a15c3f4a3529fc2e690aaab36bda02c85fe736cc53be5bb7d8f197f7a9d9d3fc`. Independent HEMTT builds from an export and the checkout matched. HEMTT check, build without binarisation, harness self-test and 55 analyzer tests passed.
- Initial combined commit `f3ac854` passed 84/85. Its cooldown was recorded just after command issue, too late for an observer running synchronously inside the call. The correction sets the deadline after the veto and before issuing movement. The original test is unchanged. On `ed376d9`, the full dedicated and HC run `872f01f4` passed 85/85, including HC locality, zero skips and zero script diagnostics.
- Ten focused repetitions (`c0d2a011`) passed 10/10 each for cover launch, waypoint edits and the new ATTACK checks. The older attack-cover fixture passed 9/10. One stationary Halt case never requested movement (K3). See also [previous Halt and preemption intermittency](cover_policy.md). Five isolated copies passed 4/5. One interrupted moveTo ran on after doStop and doFollow (K2), as did one of six isolated copies on the identical parent PBO used for comparisons. Both used the explicit request path, outside cancellation eligibility. These observations establish a shared issue and leave its incidence unresolved.
- First corrected comparison `ab1-b012aaafa98a` was interrupted and excluded. The first control `ab1-5cebfd3875ed` used the earlier regression mission. The analyzer rejected it as a match after the test changes. Both original records remain separate. Use the fresh matched comparisons below.

### Playtest checks

1. Against a withdrawing opponent, compare obtaining shelter with time to actually find another angle after short and long trips. A renewed ATTACK label is insufficient. Listen for radio calls when a soldier cancels an attack.
2. Compare a working low barrier with a blind wall. Watch for firing into cover, prolonged idle shelter and movement after the threat shifts. Level 70 logs `attack interrupted`, `attack yielded`, `attack paused`, `attack resumed` and `cover departed`. Level 30 logs the comparison.
3. Compare aggressive waypointless RED encounters, ordinary YELLOW patrols and FULL assaults. Edit a waypoint, give a personal order and use player Engage, Stop and regroup. Check in hosted play and with Zeus, JIP and real ownership changes. Scripted controls cannot establish human acceptance.

### Controlled comparisons

The test checkout at `704cd4e` has the gameplay and fixtures of `ed376d9`. Compare the parent `ceb886e` and that candidate with two repetitions each. The same-build control uses the parent on both sides. The reported changes are descriptive. A/B health does not establish improvement.

```sh
focus=attack_red,attack_openings,travel_native_attack,travel_hop_attack,hold_tall_blind,hold_low_productive,hold_contact_loss,buried_order_compat,player_engage_compat,advance_full,advance_normal_damage,squad_leader_moves
python3 tools/run_tests.py ab --base ceb886e --head ed376d9 -k bench_attack,bench_advance,bench_cover_hold --scenario "$focus" --repeat 2 -j 12
python3 tools/run_tests.py ab --base ceb886e --head ceb886e -k bench_attack,bench_advance,bench_cover_hold --scenario "$focus" --repeat 2 -j 16
```

| Scenario and observation | Parent | Combined |
|---|---:|---:|
| Long planner trip, ATTACK at start | 8/8 | 8/8 |
| Long trip with an arrival entry | 5/8 | 6/8 |
| Long trip, samples with two torso points screened | 16.1% | 61.4% |
| First full screen, seconds among observed cases | 16.68 (5/8) | 6.96 (6/8) |
| Blind wall, two points screened under fire | 82.4% | 94.2% |
| Personal sight beyond 3 m after fire stopped | 3/8 | 6/8 |
| Moved after the contact shifted | 8/8 | 8/8 |
| Opening, linked rounds with two points screened | 22 of 97 | 23 of 82 |
| Opening, sight recovered after the obstacle | 16/16 | 15/16 |
| Moving leader, rejoined | 8/8 | 7/8 |

The long-trip screen fraction improved in both repeats. An arrival entry can reflect another attempt and is distinct from physical screening. Blind-wall idle hold fraction increased from 0.316 to 0.360. Time with sight and protection in the established-opening fixture averaged 2.03 versus 1.98 seconds across 16 assignments per side. Only three candidate assignments registered the new pause there. The main build has no evidence of a general improvement in protected engagement.

Do not treat every staged trip as an ATTACK interruption. Only 0/8 parent and 1/8 candidate hop actors were already attacking, as were 1/8 and 2/8 in the private-order fixture. Seven of eight simulated player-led candidate assignments began attacking. None registered the new speed cap or an interruption. The explicit hidden-order and locality regressions are stronger checks than the benchmark setup.

Ordinary RED without damage was less convincing. Idle share rose 0.267 to 0.375 and shots fell 20.0 to 16.2 per soldier. In RED with damage, arrivals increased 0.293 to 0.625 per soldier and shots rose 12.6 to 19.5, but exposure rose 0.245 to 0.365. Heavy RED west survival changed by −1.5 and +2.5 across repeats. FULL and damage-enabled NORMAL advance differed by about a metre or less on average with opposing repeat directions. Each of these cells had four trials per side. Judge whether a slower or interrupted assault earns its delay in play.

Keep the earlier three-repeat comparison at `f3ac854` separate. Long trips showed 7/12 versus 12/12 controller arrivals, but ATTACK was present initially in only 6/12 and 4/12. Early opening drift fell 5.96 to 4.22 m and protected linked rounds rose 17 to 29 across 24 assignments per side. Heavy RED west survival fell 3.50 to 2.17 in six trials per side. Neither that survival result nor the earlier Gemini gain was reliable across builds.

[Main comparison and same-build inputs](../benchmarks/attack_tactical_authority_synthesis/index.json) include `ab1-7d7834d21e21` and pilot `ab1-ac6455ea0d2c` with `ab1-7b7667bd243c`. The analyzer verified compatible coverage and same-build context for 180/180 metrics per candidate. The matching control alone varied by −28.2 percentage points in long-trip screening, −2/8 in long-trip arrivals and one west survivor under heavy RED fire. Treat observed directions as playtest leads.

### Low barriers need a human check

On a low H-barrier the fraction of samples with sight and at least two torso points screened decreased in **all seven repeats**. The pilot changed from 4.4% to 2.0%, the final main panel from 17.7% to 15.1%, and the [separate low-wall check](../benchmarks/attack_low_cover/index.json) from 20.5% to 14.3%. Both builds had ATTACK at the start of all main and follow-up low-wall assignments. The matching controls themselves varied by +0.8 and +5.5 percentage points. Each repeat contained four assignments. The encounters share setup and timing, so these are not seven independent estimates of field incidence.

The low-wall firing event initially referenced the scenario loop’s local name. Avoid using that shot classification from the original panel. Test-only commit `d8c012b` gives the firing event the screening threshold directly. Run the above builds and a same-parent control with `-k bench_attack_authority --scenario hold_low_productive --repeat 2 -j 4` using that checkout. Runs `ab1-6cbc6f252b6c` and `ab1-34fc137f2043` matched on 9/9 metrics. In eight assignments per build, mean rounds fired with at least one screened point increased from 2.50 to 5.38. Repeat changes opposed each other and the control varied by +8.50. Partial cover may permit useful fire but cannot establish good protection or sustained observation.

**Decision for playtest.** Keep the selective travel mechanism and the single reversible pause together for evaluation. Pay particular attention to the one-point low-barrier allowance, firing at the soldier’s own wall, and whether a soldier maintains an angle under real damage. If the extra time is unproductive, isolate the low-cover allowance and the pause before changing pursuit. The later maintainer decision follows below.

## Integration on master

**22 December 2026 · merged, unreleased.** The maintainer playtested the synthesis and authorised `24f5542` for master. Merge `3092c49` has parents `bfc8925` and `24f5542`. Its tree matches the accepted branch exactly. It includes [fire timing and ownership](fire_pause_ownership.md), the [opening test changes](cover_test_reliability.md), [expiry reassessment](cover_reassessment.md) and the ATTACK work. No new setting, tag or release. v1.28 remains the released baseline.

**Human observations.** The maintainer saw fewer unwanted formation breaks in YELLOW, reasonable attacks in RED and squad waypoint obedience in both. A soldier could remain behind a fence in YELLOW after the fire stopped. The cause is unresolved. The three-second pause by itself cannot account for every long hold. Check the ordinary and Halt deadlines, threat age, original duty, availability of a follow target and actual command and displacement before attributing it. Test [the next decision during a hold](../workpad/fluidity_and_cover.md#fight-from-the-next-position) alongside the wider movement concern. Preserve player-led, Zeus, hosted audio, JIP and transfer checks as open until observed.

**Integration checks.** HEMTT check and unbinarised build, harness self-test and 55 analyzer tests passed. The master build and a separate export both matched the tested PBO above. The first full dedicated and HC run `9857f4de` passed 83/85 with locality and zero script errors or skips. The server ATTACK setup missed its native engagement prerequisite and the older K1 request timed out 11.1 m short after two moveTo issues. The new server fixture passed 10/10 fresh repetitions. The older fixture passed 3/5 with one more K1 timeout and a K2 run-on to 1.1 m after cancellation. Both occurred on the existing explicit request path. Retain the [earlier history](../research/benchmark_reliability.md) and the pilot failures above.

The unchanged full rerun `83893f8e` from the separate export passed **85/85** with HC locality, zero skips and zero script diagnostics. The rerun confirms this build can pass the suite. The inconsistent travel and engagement setup above remain open. [Movement controls](../workpad/fluidity_and_cover.md#movement-controls-on-master) pin the same executable for follow-up.
