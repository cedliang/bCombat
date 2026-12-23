# Handoff: what v1.25 did for the standing leader

Rewritten 23 December 2026 after the experiment. The report is [`docs/research/late_stall_origin.md`](../../late_stall_origin.md), with every number and its denominator. The first author's handoff, with the dead ends of the log-only phase, is this file at `e7770df`.

## Where it stands

- **The command is settled, at both caps:** a personal `doMove` to a standing leader ends his long stands. `doFollow` himself does nothing.
- **The effect on the attack:** with the whole routine restored, the force stands less at 30 fps, by about 70% of v1.25's advantage. At 60 fps that is unproven. Curing the leader alone changes nothing that can be told from [master's distance from itself](../../late_stall_origin.md#the-floor-how-far-master-is-from-itself).
- **Neither half does it alone.** The followers-only arm moves neither the leader's stall nor the squad's standing beyond the floor. At 30 fps the effect needs the leader's `doMove` too, probably because that is what frees the men the routine then sends on.
- **The holds:** the routine does bring back endings by "order resumed", through men who lead themselves. That explains 0.6 of the 2.8 s by which arm A's holds were shorter at 30 fps, and the 2.8 s is itself inside the floor. v1.25's own difference has more to do with "anchor too far", which no arm restores.
- **The costs:** a leader alone in front, and obedience. After a moved waypoint most v1.25 soldiers, three in ten with the routine restored and two in ten with the leader-only `doMove` go on to the old goal.
- **Waiting for:** the maintainer, on whether any of this pace is worth that price. Nothing here should be merged.

## Arms

Two pushed branches, both cut from `39c1998`, both off by default, neither for merging:

| Branch | Tip | Switch |
| --- | --- | --- |
| `claude/late_stall_legacy_recovery` | `36e45fc` | `bcombat_debug_legacy_recovery` (everybody), with `bcombat_debug_legacy_recovery_followers` (never the squad's leader) |
| `claude/late_stall_leader_resume` | `6a2d8da` | `bcombat_debug_leader_resume`: 1 `doMove` to his planned point, 2 `doFollow` himself |

The A/B harness has no setting override. To run an arm, commit the flipped default in `addons/main/XEH_preInit.sqf` locally and pass that sha as `--head`. The flips used, in this worktree only and never pushed: `343083a` everybody, `4be99c6` followers only, `edc78eb` leader `doMove`, `6f3dd61` leader `doFollow`.

## Runs

All from the runner checkout `tmp/runner` at `7f4778e`, against `c95a855`, in `.claude/worktrees/agent-ad80ebe8889e63311/tmp/runner/.hemttout/test/ab/` of the main checkout. All after the machine's upgrade at 17:00 on 23 December. Do not pool their timings with older panels.

| Arm | Cap 30 | Cap 60 | Moved waypoint, cap 30 |
| --- | --- | --- | --- |
| Everybody | `ab1-e1f3d1e1a562` | `ab1-b8560240b10e` | `ab1-7b63085ea63a` |
| Followers only | `ab1-4441c6a9f52f` | `ab1-f3820401bee9` | `ab1-51c753bd2fce` |
| Leader, `doMove` | `ab1-299a997db727` | `ab1-d9da31511851` | `ab1-5ce785b09a83` |
| Leader, `doFollow` | `ab1-7f4ee8f9ed61` | `ab1-730c8941f53d` | `ab1-edc6643030f5` |
| v1.25 `527e4d9` | `ab1-8555fe01baf0` | `ab1-f9be1517fd04` | `ab1-91d391337dcf` |
| Master against itself | `ab1-c8d34a056de8` | `ab1-c0f857f2c312` | |

The first two v1.25 runs (v1.25 is the *base* there, master the head) and the control are the coordinator's, in `tmp/ov/runner_hs/.hemttout/test/ab/` of the main checkout. The runs of the log-only phase are listed in [the report](../../late_stall_origin.md#data).

## If you take this further

1. **Do not run more arms on the leader.** Both commands are answered at both caps, and so is the split between leader and followers.
2. **A charter-consistent version is described, not built**, in [the report](../../late_stall_origin.md#a-version-consistent-with-the-charter). Start with a plan in `docs/plans/`, and first count how often a follower would find a protected hop ahead inside the leash. No arm shows that it would make a squad stand less.
3. **Always run the moved-waypoint fight** beside the panel for anything that gets soldiers walking by a personal order. The panel alone rewards ignoring the mission.
4. **The holds** belong to the teamfight study. `holds_end.py` gives the endings per arm. Start with "anchor too far": one v1.25 hold in five, after 3 to 4 s, and almost none on master.

## Where I would doubt this work

- **Arm A at 60 fps** missed the pair rule, 5 of 10, and is inside the floor. The leader-only arm, 10 of 10 at the same cap, shows the leader's part is real there. The whole force's part is not shown by anything at 60.
- **"It takes both halves"** rests on 0.063 against a sum of 0.033 (0.020) at one cap. The counts of who was commanded support it, but no run was designed to test it.
- **The floor rests on one control pair per cap.** The coordinator queued a second. Rerun `floor.py` with it.
- **Ten pairs do not resolve losses.** Arm A looks better at 30 fps and worse at 60. Do not quote either.
- **The hit comparison is loose.** Master's log cannot say which of its standing men the routine would have picked.
- **The threshold on leader stall** was met by an arm that does not improve the fight. It was the right test of the candidate and is the wrong target for a feature.

## What cost time

- `hemtt check` rejects `[0, 1] select bool` in new code (L-S07). Use `parseNumber`.
- `rows.csv` pairs on `rep` and `trial`, not on a `repeat` column.
- Two caps run at once from one runner checkout without trouble if the second starts 20 s later.
- `fpsmin` near 4 with a normal `fps` and `ratiomin` is the loading frame.
