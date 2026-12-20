# Testing the opening after an order or owner change

[Roadmap](../decision_roadmap.md#what-to-do-next) · [Release checks](fighting_from_cover.md#verification-on-the-release-build) · 20 December 2026 · `codex/cover_test_reliability` from `bfc8925`

## Scope and evidence

The opening investigation at `416723d` in `docs/research/opening_reliability.md` found a refused right lean on a lane shared with the preceding edge walk. The projected eye was blocked. The obstruction remains unidentified. Four transfers on a fresh lane at the original offset all restored. The receiver can restore the pose before the group becomes local. Two independent edge strides also failed in the investigation.

A separate local replacement Move missed the distance check with cleanup complete, MOVE and the right plan visible, and no speed cap. The soldier crossed 0.231 s after scoring. Keep that miss observable alongside any future task or plan failure.

## Test plan

- Run [the lean fixture](../../tools/test_harness/bcombat_test.VR/tests/lean_fixture.sqf) on a fresh site for each HC switch setting. Preserve the right offset, admission, shot, hold count, hand-back and local refusal cases. Require a settled lean at handoff and a recorded adjusted body on the receiver. Check the guard, final pose, cleared records and switch restoration. A missing setup fails and cannot earn a restoration.
- Retain the single local Move, cleanup checks and original final poll in [the opening fixture](../../tools/test_harness/bcombat_test.VR/tests/opening_fixture.sqf). Buffer the order, plan, task, locks, pose and measured progress. After a miss, keep the verdict and observe briefly for late movement. Report [edge stride](../../tools/test_harness/bcombat_test.VR/tests/edge_fixture.sqf) separately.
- Verify the unchanged addon digest, HEMTT checks, harness self-test, ten fresh focused repetitions and a full HC suite. Limit these runs to five concurrent Arma processes including HC. This is test work only. No gameplay, setting defaults, benchmark or common harness changes.
