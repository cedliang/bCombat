# Testing the opening after an order or owner change

**Integrated on master in `3092c49` · released in v1.29.** See the [combined playtest and integration record](attack_tactical_authority_synthesis.md#integration-on-master). The original branch notes and measurements follow.

[Roadmap](../decision_roadmap.md#what-to-do-next) · [Release checks](fighting_from_cover.md#verification-on-the-release-build) · 20 December 2026 · `codex/cover_test_reliability` from `bfc8925`

## Scope and evidence

The opening investigation at `416723d` in `docs/research/opening_reliability.md` found a refused right lean on a lane shared with the preceding edge walk. The projected eye was blocked. The obstruction remains unidentified. Four transfers on a fresh lane at the original offset all restored. The receiver can restore the pose before the group becomes local. Two independent edge strides also failed in the investigation.

A separate local replacement Move missed the distance check with cleanup complete, MOVE and the right plan visible, and no speed cap. The soldier crossed 0.231 s after scoring. Keep that miss observable alongside any future task or plan failure.

## Test plan

- Run [the lean fixture](../../tools/test_harness/bcombat_test.VR/tests/lean_fixture.sqf) on a fresh site for each HC switch setting. Preserve the right offset, admission, shot, hold count, hand-back and local refusal cases. Require a settled lean at handoff and a recorded adjusted body on the receiver. Check the guard, final pose, cleared records and switch restoration. A missing setup fails and cannot earn a restoration.
- Retain the single local Move, cleanup checks and original final poll in [the opening fixture](../../tools/test_harness/bcombat_test.VR/tests/opening_fixture.sqf). Buffer the order, plan, task, locks, pose and measured progress. After a miss, keep the verdict and observe briefly for late movement. Report [edge stride](../../tools/test_harness/bcombat_test.VR/tests/edge_fixture.sqf) separately.
- Verify the unchanged addon digest, HEMTT checks, harness self-test, ten fresh focused repetitions and a full HC suite on the combined build. This is test work only. No gameplay, setting defaults, benchmark or common harness changes.

## Reading the diagnostics

[HC locality](../../tools/test_harness/bcombat_test.VR/tests/test_hc_locality.sqf) runs sequential transfers because the receiver switch applies to the whole machine. The two wall centres are [1460,1050] and [1860,1050]. Both keep [2.35,−1.9] relative to the wall. A refused offer logs projected VIEW, muzzle clearance and both torso counts when there is an estimated point. No second attempt is made. `[lean transfer]` distinguishes a missing handoff (`sent=false`) from a failed restore. The receiver reports locality, its first adjusted sample with the public record, any missing record, guard history, final state and setting history. The final four values give the previous setting, its value at exit, whether it stayed as requested and the value after restoration. The observer acknowledges before entry and restores its setting even on actor deletion or expiry of its 50 s watchdog. The existing transfer and restoration deadlines still decide success.

For the local Move, the observer samples every 0.05 s and keeps changes and progress at roughly quarter-second intervals. A failed interruption or distance check prints `[opening Move]` with the goal, start of the distance check, result and owner log. Each row records phase, elapsed time since the pre-order read, state, remaining distance, position, heading and speed. State lists command, plan, task, owned STOP, peek, fire state present, forced speed, PATH, MOVE, unit and group locality, animation, unit posture, stance tag, attack and assigned target matches and primary shot count. Brief changes between samples can be missed. Only a distance failure adds up to six seconds of observation after the verdict.

## Verification and handoff

Test revision `e5ee1c7` on Arma 3 2.22.154089 x64 and CBA 3.20.0.261124. HEMTT check, build without binarisation and all three harness self-tests passed. The addon SHA-256 matched v1.28 at `c38e7775d3061c6343d8e1bde65847d5537fff6368a6f9ec3cad7e6e5d0c11b2`. These were fresh Docker missions on a shared host with up to five Arma processes for this branch. The coordinator owns the full suite on the combined build. No gameplay A/B or human playtest was performed here.

- Dedicated server, `python3 tools/run_tests.py --no-build -j 1 -k test_opening,test_lean,test_edge_response --timeout 500` with one pair (`--repeat 2`) and eight singles. Each test passed 10/10 with zero script diagnostics. The local replacement miss did not recur.
- Two separate fault controls used ignored copies with MOVE locked immediately before the distance check. Both failed only “move away from the wall on the replacement order” and had no script diagnostics. Both were 21.16 m away at the score. One stayed there. The other was placed 16 m away after scoring and logged a late crossing 0.33 s later. This tests the verdict and reporting only.
- Dedicated server plus HC, `python3 tools/run_tests.py --hc --no-build -j 1 -k hc_locality --repeat 2 --timeout 500` in five batches. All 10 missions passed with zero script diagnostics. The HC saw the recorded adjusted pose before group locality 20/20 times. The disabled guard restored 10/10 and the orphan guard restored 10/10. Each ended with both records clear and the switch back at false. No edge stride failure occurred. These runs cannot establish why the old site failed or rule out intermittent failures.

Ignored evidence in this worktree is under `tmp/cover_test_reliability/`. The verified `reliability-e5ee1c7.zip` contains the logs, fault-control diffs and a per-mission recount with digests. A separate passing HC pilot on an earlier edit is labelled separately and excluded from the ten repetitions.
