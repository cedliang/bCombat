# After the memory upgrade: what the coordinator does first

[Workpad](README.md) · **Done on 23 December from 17:00: see [the successor round](successor_round.md).** Kept as the record of the plan. · Written 23 December 2026 about 16:20, before the shutdown for the memory upgrade. A copy is in the main checkout on dev2 at `tmp/ov/AFTER_BOOT.md`. The session is resumed by the maintainer. All agent contexts are gone. Everything needed is on disk and on origin.

## 1. Restore and check (10 minutes)
- `tmp/ov/snapshot_tmp.sh restore` puts back what was in /tmp (scratchpad, harness temp dirs). `git worktree prune` afterwards if a scratch worktree is reported missing.
- `free -h` (expect about 62 GiB), `zramctl`, `nproc`. Ask the maintainer what speed both sticks trained at and whether a memory test pass ran. `journalctl -k -b | grep -iE "mce|edac|hardware error"` should be empty.
- `docker ps`: the maintainer's other services are back; no `bcombat-test-*` leftovers (`docker ps -a | grep bcombat-test`).
- Compare with `tmp/ov/before_upgrade.txt`. Scheduler limits: `python3 -c "import sys; sys.path.insert(0,'tools'); import harness_scheduler as h; c=h.Capacity(*h.resources()); print(c.cpus,c.live,c.automatic)"`.
- Claude Code is now 2.1.354 or later: `opus` is Opus 5.6 without the pin. Confirm with one probe agent, then tell the maintainer the `env` block in `~/.claude/settings.json` can go.

## 2. Calibrate before anyone measures (30 minutes, machine to itself)
- Restart the host log: `python3 tmp/overnight/hostcpu_log.py tmp/overnight/hostcpu_after.csv 7000` in the background.
- Same-build pair from before the upgrade, same command: `python3 tools/run_tests.py ab --base c95a855 --head c95a855 -k bench_steady_travel --repeat 5 -j 4` (before: reached cover 0.98 / 0.95, run `ab1-a344fc27500b` in the planner worktree).
- The scene that starved: `bench_first_contact --scenario _fix --repeat 4 -j 8` from the first-contact worktree's checkout. Before: 26 of 32 logical CPUs in the last case, `fpsmin` 18.2. Does dual channel change it?
- Then widen `tmp/overnight/arma_run.sh` lanes from what memory and CPU show (before: small 3, big 1, heavy 1; memory wall at 15 servers). Record the boundary in the workpad. Never pool same-build spread across it.

## 3. Successors, one at a time, model `opus`, effort xhigh, isolation worktree
Each brief = the original brief (tmp/ov/briefs/) + RULES.md or RULES_STATIC.md + the branch's HANDOFF.md + "review first": recount the headline numbers from raw output in the old worktree, list what it would not sign, report disagreements to the coordinator, 45 minutes at most, then follow the handoff's remaining plan. Before launching, detach the branch in the old worktree (`git -C <old> switch --detach`) so the successor can check it out. Old worktrees keep the raw output: never delete them.

| Branch (tip) | Old worktree `.claude/worktrees/agent-…` | Handoff on the branch | First for the successor |
| --- | --- | --- | --- |
| claude/late_stall_origin (e7770df) | a409afab4928f5be5 | docs/research/probes/late_stall_origin/HANDOFF.md | Build arm A (v1.25 recovery restored behind a switch) and arm B (leader only, doFollow himself). Run A against c95a855 on the 24v24 panel, ten pairs, matching its logged commands to the ends of stands. At 60 fps the tick lock is gone, so a split formation is now the likelier mechanism: if A fails, bisect v1.25 to v1.26, then test a676d6a. HIGHEST VALUE |
| claude/alarm_strides (2972cc9) | aac539b821c43d4aa | docs/research/probes/alarm_strides/HANDOFF.md | Guard tests, cohesion probe (leash 25/50 m, re-issued doMove), then the panel with cohesion measures |
| claude/teamfight_harness (61e02ee) | a35d4d84388214fc2 | docs/research/probes/larger_fights_baseline/HANDOFF.md | Log the real leader in the observer; reconcile the 60 fps recount; rerun both prototype panels on a quiet machine. Could be merged with the late-stall successor: same panel, same question |
| claude/harness_speed (d69ec48) | aa25ea32e0e6c4349 | docs/research/probes/harness_speed/HANDOFF.md | Panel at both caps in one batch; same-build spread and suites at both caps; every machine measurement again as before/after |
| claude/route_planner_agent (d2be75c) | adf1bf25e58d0a7e3 | docs/research/probes/movement_execution/HANDOFF.md | probe_planner_reveal (6 min, never run); then branch the shortening cap alone off master |

Finished, to review and recount, no successor needed unless a check is scheduled: claude/fire_effect 4b7ddca (check bcombat_fnc_suppress against a hidden enemy), claude/first_contact 50794ac (quiet-machine cover_200_lethal run), claude/late_orders 9680a17 (re-issue timing at 30 and 60), claude/frame_rate_audit 5d0d39f (score the prediction at 1c485b0 against harness_speed; forced-long-frame probe), claude/framework_compatibility b7d7cfd (surrender probe with a no-bCombat control; flashbang skill probe; guard a2850f5 is not run and incomplete).

## 4. Owed to the maintainer
- Review and recount each finished branch before recommending anything for merge. Nothing from this round is verified by the coordinator beyond "on origin, scope as stated".
- Waiting on him: play claude/combat_handback_playtest 3df95bc; merge decisions on claude/teamfight_harness and the route-shortening cap; whether the benchmark-speed reports may name his Antistasi deployment; which Antistasi Ultimate version his server runs.
