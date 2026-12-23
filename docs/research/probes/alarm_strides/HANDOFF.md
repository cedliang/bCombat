# Handoff: long strides under Arma's alarm, 23 December 2026

Written at the wind-down before the host's memory upgrade, for a successor who starts cold. Brief: `/home/ced/Projects/bCombat/tmp/ov/briefs/alarm_strides.md`, rules: `RULES.md` beside it. Record: [`docs/plans/alarm_strides.md`](../../../plans/alarm_strides.md). Worktree: `/home/ced/Projects/bCombat/.claude/worktrees/agent-aac539b821c43d4aa`, branch `claude/alarm_strides`.

## Where it stands

1. Question: under Arma's alarm a stopped leader plans only 25 m trips. Does switching off his `AUTOCOMBAT` for the planning moment give him a long path, and does that shorten the late-fight leader stall in the 24 v 24 panel at an acceptable cost?
2. Engine answer: **yes**, confirmed by probe at 30 fps on open VR ground. 114 of 143 treated stops got a path to the waypoint within the second, median 0.07 s. He keeps walking about 87 m in COMBAT, against 25 m untreated.
3. Cost: **the squad is left behind** in that probe: leader +450 m in 150 s, slowest man +200 to 281 m. Cohesion is the open design question, and a leash is the first thing to try.
4. Change of machine: confirmed safe. `disableAI "AUTOCOMBAT"` is local to the machine and does not travel (16 of 16). Nothing has run in a real fight yet: the panel never started.
5. Code at `40d06fe` (plus a setting-text change at the tip) builds and passes `hemtt check` and self-test. **No guard test has passed yet.** Both guard tests failed in their setup on an earlier revision, and `40d06fe`'s fixes are unverified.

## Results

| Claim | Evidence (run, command, denominator) | Frame rate | Trust |
| --- | --- | --- | --- |
| AUTOCOMBAT off makes an alarmed leader ordered AWARE read AWARE and get a path to the waypoint | `tmp/as/b1`, 7 missions. `python3 -I docs/research/probes/alarm_strides/read.py tmp/as/b1`: `ac` AWARE 114/143 paths, median 0.07 s, first path 235 m, 159/159 AWARE paths end within 5 m of the waypoint | fps rows 29.9–30.3, min 27.0–29.4 | clean single run per case, shared machine not starved |
| Ordered COMBAT needs both AUTOCOMBAT off and borrowed AWARE; either alone does nothing | same, `acnb` 0/17 and `aware` 0/16 paths, both 25 m trips | same | clean, small n |
| The long path survives the restore: 87 m to the next stop after 22 s, against 25 m after 17 s | same, "Next stop" and "Walked to it" columns, `ac` n=143, control n=87 | same | clean |
| Giving it back inside `PathCalculated` is as good as a frame later; 3 s off adds nothing | same, `accb` 13/16 and 13/16, `ac3` 14/17 | same | clean, small n |
| Squad left behind: leader 423–457 m, slowest 200–281 m in 150 s (control 160–209 and 114–168) | same, Squads table, 24 treated squads, 18 control | same | open ground with no cover or fire, extreme case |
| Treating followers too gains little cohesion: slowest 302 against 270 m | same, case `-none-all`, 6 squads; follower paths 26 m against 7 m | same | small n, one mission |
| Round, hit or a new enemy 1.5 s into the walk: same as untreated | same, Stimulus table, 18 per arm, 9 control | same | clean, tests the walk, not the moment |
| `disableAI "AUTOCOMBAT"` does not travel to a new owner; the old machine's setting reapplies when he returns | `tmp/as/h1`, 16 trials (8 delays × 2). `read.py tmp/as/h1`: HC reads 111 in 16/16; server back reads A off in 2/2 transfers made while off | not logged | clean |
| Quiet strides unchanged; alarm lanes gain | `.hemttout/test/ab/ab1-60fcc0c52810` (`bench_stride`, base c1302e7, head 40d06fe, 3 repeats). Per-lane means from rows.csv: lane 0 83.3/83.3, lane 1 61.3/72.2 (noise range), lanes 2/3 39.2→43.4, 9.2→15.2 | PERF fps 30.1, fpsmin 16.7–27.0, ratiomin 0.92–0.93 | one run, no A/A, shared machine |
| Baseline cohesion: a leader spends 0–1.6 s per mission 50 m+ ahead on master, 11.3 s on v1.25; 25 m+ ahead 21–35 s against 62 s | `python3 -I docs/research/probes/alarm_strides/fights.py <run>` on `/home/ced/Projects/bCombat/.claude/worktrees/agent-a35d4d84388214fc2/.hemttout/test/ab/ab1-f6a503c2a9af` (base v1.25, head master) and `ab1-56e41edb9bf2` (master A/A), 10 missions per column | 30 fps no-client | clean, baseline's own runs |
| Guard tests on 40d06fe | not run | – | open |

## Dead ends

- **Borrowed AWARE alone under the alarm**, the merged long strides' treatment, changes nothing: he reads COMBAT (probe `aware` arm).
- **AUTOCOMBAT off alone** for a soldier ordered COMBAT changes nothing (`acnb`).
- **A longer window (3 s)** gives nothing more (`ac3`).
- **`formation_engaged` as merged** held every leader in the guard test's fixture. Arma keeps an attack target (`getAttackTarget`) and an assigned target for minutes under the alarm, and the merged rule also counts a target without a usable perceived position. For the alarm branch only, `40d06fe` adds a lenient flag: a held target holds him only if he saw it in the last 3 s or can see where he believes it is (`bcombat_fnc_target_holds`). Quiet strides keep the old rule, unchanged. Whether this is right in a fight is untested. See "Where I would doubt this work".
- **Low walls (`Land_Stone_8m_F`) do not screen a perceived position.** `anchor_from_knowledge` clamps it to 1.5 m above the ground, so it showed over the wall. The tests now use `Land_CncWall4_F` and re-reveal the opponent inside the ring.
- **First handoff run was invalid** (`tmp/as/h1_bad`): `[[a, b, c], code] remoteExec ["spawn"]` spawns with `_this = [a, b, c]`, so `params ["_units"]` took `a`. Wrap the list once more.
- **The stride probe's squad summary** used `_forEachIndex` inside `apply` and errored in all 7 missions. The runner then writes no rows.csv. Fixed now, and `read.py` reads `[ROW]` lines from the RPTs.

## What cost you time

- Queue: until 14:50 every run was exclusive, and waits of 30 to 60 min were normal. Small slots are a race between every waiting agent, polled every 2 s. A `solo` run holds everything back. For a run you need soon, submit it early.
- The RPT cuts a line at about 1 kB. `[PATHS]` lines lose their tail, and `read.py` parses them leniently. Keep `[ROW]` lines short.
- `run.py --build DIR` freezes the mod a probe runs, so a test run's `hemtt build` in the same worktree cannot race it (`tmp/as/probe_build` = base build from 13:39, bCombat excluded anyway).
- `run.py` drops any mission with a script error from rows.csv, even if its rows are fine.
- `server.cfg` is mounted per checkout. For a 60 fps run use the scratch checkout `tmp/fps60` and add `idleFPSLimit = 60;` there. Never commit it.
- A test's failure message is the only cheap diagnostic: the guard tests print `[leader] call bcombat_fnc_stride_alarm_refusal` ("refused: engaged attack", "walking", "speed"…).

## Runs

**Finished and usable:** `tmp/as/b1` (stride probe), `tmp/as/h1` (handoff probe), `.hemttout/test/ab/ab1-60fcc0c52810` with `tmp/as/stride_40d06fe.log` (bench_stride).

**Finished, on superseded code (failed setups, kept for the record):** `tmp/as/t1.log`/`t1.rpt`, `tmp/as/t2.log`/`t2.rpt` (guard tests on the 15:37 working tree). The first runs on `02c8cfc` were overwritten.

**Never run.** All go through `/home/ced/Projects/bCombat/tmp/overnight/arma_run.sh <kind> <script>` from the worktree. The heavy and big scripts read the revision from `tmp/as/GO`. **Put the branch tip in `tmp/as/GO` first**: it still holds `40d06fe`, and the tip only differs in a setting text and documentation.

1. Guard tests, small, about 10 min: `N=3 arma_run.sh small tmp/as/tests2.sh` (`run_tests.py -j 2 -k test_alarm_strides,test_long_strides,test_settings_init`, then `--no-build --hc -j 1 -k test_settings_init,test_hc_alarm_strides,test_hc_long_strides`). Output `tmp/as/t1_3.*`, `tmp/as/t2_3.*`.
2. Cohesion probe, small, about 9 min: `arma_run.sh small tmp/as/probe3.sh`. Cases `AWARE-control.ac.acl25.acl50.domove` and the same `-none-all`, 2 rotations each, window 150, output `tmp/as/b3`. Read it with `python3 -I docs/research/probes/alarm_strides/read.py tmp/as/b3` (the Cohesion table is new). The new arms (`acl25`, `acl50`, `domove`) and the cohesion rows are untested: they compile, `hemtt check` gave no errors.
3. 24 v 24 panel, heavy, 15 to 20 min: `arma_run.sh heavy tmp/as/heavy_panel.sh`. It runs from `tmp/tf` (detached at `claude/teamfight_harness` `9dcc7c4`): `python3 tools/run_tests.py ab --base c95a855 --head $(cat tmp/as/GO) -k bench_teamfight --scenario broken_ground_24v24_w,broken_ground_24v24_e --repeat 5 -j 4 --fresh-missions --randomize-order --order-seed 20261227`. Log `tmp/as/panel_<rev>_20261227.log`. Run it whole on the upgraded machine.
   Read it with `python3 tools/analyze_benchmarks.py <run>` and, from `tmp/tf`, `python3 tools/teamfight_analysis.py <run> --report <md> --json <json>`. Add `python3 -I tmp/as/readers/recount.py <run>` (the baseline's recount at `a6c0a38`) and `python3 -I docs/research/probes/alarm_strides/fights.py <run>`, plus `--stand 10`. fights.py gives strides by role and phase, refusals by reason, the target Arma kept, cohesion by phase, and the 10 s after each stride and each long stand. Compare with the baseline runs named in Results.
4. Full suite, big, about 10 min: `arma_run.sh big tmp/as/big_suite.sh` (`python3 tools/run_tests.py --hc -j 4`, refuses if `addons`/`tools` differ from GO).
5. Test repeats, heavy, about 10 min: `arma_run.sh heavy tmp/as/heavy_rep.sh` (`--no-build -k test_alarm_strides --repeat 10 --timeout 500`, then `--no-build --hc -j 1 --repeat 5 -k test_settings_init,test_hc_alarm_strides --timeout 900`). Needs the build from step 4.
6. `test_hc_long_strides` on base and branch, heavy, about 10 min each: `python3 tools/run_tests.py --no-build --hc -j 1 --repeat 5 -k test_settings_init,test_hc_long_strides --timeout 900`, here and in a `c1302e7` checkout.
7. 60 fps, small, about 5 min: `git -C tmp/fps60 checkout --detach <tip>`, append `idleFPSLimit = 60;` to `tmp/fps60/tools/test_harness/server.cfg`, `arma_run.sh small tmp/as/fps60_probe.sh`, then `git -C tmp/fps60 checkout -- tools/test_harness/server.cfg`. Confirm about 60 on the fps rows. Do the same with the panel if it decides anything.

## The remaining plan

1. Guard tests (1). If G9 or S fail, the message names the refusal: fix the fixture if the cause is the fixture, the code if not. If H1–H3 find AUTOCOMBAT off on the HC, that contradicts the handoff probe: stop and investigate before anything else.
2. Cohesion probe (2). Compare `acl25` and `acl50` with `ac` on leader gain, mean and slowest gain and the lead (Cohesion table). If a leash keeps the lead near its bound and keeps most of the mean gain, add the smallest such leash to `can_stride` as a hard permission: no alarm stride while the leader is more than L m ahead of his living followers' centre along the route. Squadmates' positions are not enemy knowledge, so the charter allows it. If `domove` gives the same gain with better cohesion, record it as the second mechanism (see below). Do not ship it: it is a re-issued order.
3. Panel (3) on the build chosen in 2. Judge on the cost rows as much as the stall rows. The stride is good only if late leader stall seconds fall clearly beyond the master A/A spread (per-pair median ±26 s in the baseline) and several conditions hold:
   - the 10 s after a stride show no more hits, deaths or exposure than the 10 s after a long stand on master (fights.py);
   - attacker losses and defenders alive at 150 s are not worse;
   - leader seconds 50 m+ ahead stay at or below v1.25's 11.3 per mission.

   If the stall falls but leaders are hit after strides, it fails ("a stride that gets leaders shot is a failure"). If strides are rare, read the refusal reasons before changing anything.
4. Full suite and repeats (4–6), then update the record, the README and the changelog (not yet written for this setting) and push.

**Cohesion, as far as it is known.** It was measured only in the stride probe, `tmp/as/b1`: open VR ground, a 500 m MOVE route, 150 s, alarm up, no fire. Why the followers do not come is inferred, not probed. Under the alarm their trips are short (7–11 m against 26 m when planned in AWARE, paths table) and they stop 8–10 s between them. Their formation slot is relative to the leader. So the leader's 87 m strides with short pauses outrun them. Treating them at every stop (`-all`) still leaves the slowest 150 m behind. First leash to try: **25 m ahead of the followers' centre** (`acl25`), then 50 m. On master's panels a leader is 25 m+ ahead for only 21–35 s per mission, so a 25 m leash would rarely bind there. Its cost in progress is what probe 2 measures.

**A second way to move the same leader (open).** A static study on `claude/late_stall_origin` attributes v1.25's shorter stands to its recovery routine, which re-issued the leader's `doMove` to his own waypoint every 3 s until v1.26 stopped it. The two mechanisms differ:
- **Long strides give no order.** The leader's command stays the group waypoint's. Only his behaviour reading changes, for under a second, so Arma's own planner plans the long path and a waypoint edit still reaches him.
- **A re-issued `doMove` is an order.** It replaces his command with a personal move to a copied position, so a moved waypoint no longer reaches him until it is replaced (the loss the long strides plan avoided). It is re-issued, against "decide once", and it plans in COMBAT.

No arm of `tmp/as/b1` is effectively that. Probe 2's `domove` arm is: a `doMove` to the waypoint after 3 s stood, repeated every 3 s while he stands. It shows path length, walk and cohesion for comparison. v1.25 had better cohesion than this probe's alarm strides but worse than master: 11.3 s per mission 50 m+ ahead, against 0–1.6 s.

**AUTOCOMBAT ownership as built.** Full text in the record. Switched off only by `stride_try`, through `save_ai_state` (`bcombat_stride_ai_state`), and only if it is on. A mission lock is never touched (G5). It stays off until the first path, 1 s, or the first incoming round or hit (`stride_interrupt`). `stride_end` restores it from the moment's own wait, whatever happened. Exits tested in `test_alarm_strides`: bCombat off (E2), a change of group (E3), death (E4), a round in the moment (E1). A change of machine is tested in `test_hc_alarm_strides` H1–H3: the departing machine keeps the snapshot and `on_unit_local` restores it on return, while the new owner has it on because the switch is local. Deletion and a player takeover are untested. Not one of these tests has passed yet (step 1).

## Where I would doubt this work

- **The lenient target rule** is my weakest call. A leader whose attack target is out of view may still be held for a reason the engine has, such as waiting for the squad. A stride may walk him into a fight he was holding back from. Check in the panel: the planning entries name the target Arma kept (`leader attack`, `leader assigned`). fights.py splits the 10 s after a stride by it. If `attack` strides end hit or exposed more than `none`, restore the strict rule for an attack target.
- **The probe is the extreme case.** It is open ground with no cover, no fire and a hidden enemy. The panel's stall may come from other refusals, such as tasks, the quiet check or the plan check. The refusal reasons in the panel answer this.
- **The `test_hc_long_strides` failure** (`tmp/as/t2.log`, one follower AWARE 3 s after a transfer at 0) is attributed to the merged strides' known race by inference only. My change does not touch that path, but I have not proven it (step 6).

## State

- Branch `claude/alarm_strides`, pushed. Tip: see `git log -1`. The code revision for runs is `40d06fe`; later commits change only documentation and the setting text. Earlier push `28e1d7d`.
- Raw output under `tmp/as/` (scripts, logs, probe output, `probe_build`, `readers/recount.py`, `GO`) and `.hemttout/test/ab/ab1-60fcc0c52810`, all ignored by git.
- Scratch worktrees inside this worktree: `tmp/tf` (detached `9dcc7c4`, clean, the panel's fixture) and `tmp/fps60` (detached `02c8cfc`, clean, server.cfg restored). Both are registered in `git worktree list`.
- README and changelog are not updated for the new setting. It is on by default on this branch only.
