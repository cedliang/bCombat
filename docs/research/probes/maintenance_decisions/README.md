# Replaying the maintenance study

[Findings and caveats](../../maintenance_decisions.md) · [Testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md)

These missions use the gameplay, harness, benchmark helpers and log reader of the completed P2 candidate. The executable identifies the loaded mod as 1.25. Use the Git pin to identify the code. This launcher leaves the existing v1.25 research runner and the test registry intact. The fixture revisions below are local commits on the research branch.

## Set up

Start at the root of the **report** checkout with HEMTT, Python 3, Docker and the seeded `bcombat_arma3_test` volume. The standard image must be available locally. Choose a quiet host. Each invocation starts fresh dedicated servers serially, one worker, no HC. The launcher checks for other bCombat workers, records load and mounts the game volume read-only. The baseline smoke check uses a real HC.

```sh
set -e
report=$(git rev-parse --show-toplevel)
scratch=$(mktemp -d)
topic=docs/research/probes/maintenance_decisions
out="$scratch/results"
mkdir "$out"
git worktree add --detach "$scratch/runtime" c4c192626997d7969818e45b014b2ad421cff423
git worktree add --detach "$scratch/fixture" fc44d4f3499b6a241144dd5f98599dab5a3d52eb
cd "$scratch/runtime"
git status --short --branch
git diff --exit-code 6d6039c HEAD -- addons tools
hemtt check
hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 tools/run_tests.py --no-build --hc -j 1 -k test_settings_init,test_hc_locality,test_halt_,test_cover_hold,test_initiative,test_ownership_fight,test_recovery_measurements --timeout 900 --save-log "$out/stock.rpt"
probe="$scratch/fixture/$topic/launch.py"
reader="$report/$topic/summarize.py"
```

## Run the comparisons

Stay in the pinned runtime. Switch only the **fixture** checkout. Each directory must be new. The first line of every probe RPT contains the case, both pins, SHA-256 of the actual overlay, run ID and timing metadata. Timing and engine RNG vary. Keep the RPTs outside Git. A case name combines the scene, arm and observation level.

- `on` and `off` set ordinary Halt Cover with initiative enabled. The optional opening controls `neither` and `haltOnly` switch initiative off at the end of warm-up. Compare neighbouring cells that differ by one feature.
- `trace` instruments the real sweep and samples the scene. `plain` runs the pinned mod without those patches, polls or detailed shot handler. It retains scene triggers, trial isolation handlers, endpoint reads and the benchmark shot counter in active scenes. `sample` keeps recurring samples and shot observations without patching the sweep.
- The report reader also reads older traces. Use the latest reader with the exact **launch** revisions below. The optional initial calibration predates the pre-request snapshot and uses a later group departure sample. Keep it separate from the comparisons.

```sh
python3 -B "$probe" "$out/wall" wall_on_trace wall_off_trace wall_off_plain wall_on_plain wall_off_trace wall_on_trace
python3 -B "$probe" "$out/group" group_off_trace group_on_trace group_on_plain group_off_plain group_on_trace group_off_trace

git -C "$scratch/fixture" switch --detach 02ca8ddbfb72ea60e183ec2d76ea280fd0bfa8e8
python3 -B "$probe" "$out/opening2" window_on_trace window_off_trace
python3 -B "$probe" "$out/route" route_on_trace route_off_trace route_off_trace route_on_trace

git -C "$scratch/fixture" switch --detach b44156f60976bd43f5112f3c21552f3e6ce1cc7c
python3 -B "$probe" "$out/ready1" ready_on_trace ready_off_trace

git -C "$scratch/fixture" switch --detach fc44d4f3499b6a241144dd5f98599dab5a3d52eb
python3 -B "$probe" "$out/lull" lull_on_trace lull_off_trace lull_off_plain lull_on_plain lull_off_trace lull_on_trace

git -C "$scratch/fixture" switch --detach b44156f60976bd43f5112f3c21552f3e6ce1cc7c
python3 -B "$probe" "$out/ready2" ready_off_trace ready_on_trace
python3 -B "$probe" "$out/ready3" ready_neither_trace ready_haltOnly_trace ready_on_plain ready_off_plain ready_on_trace ready_off_trace ready_off_trace ready_on_trace ready_haltOnly_trace ready_neither_trace

git -C "$scratch/fixture" switch --detach 849533bdea01641b4486c15d700d03f1520fbfc1
python3 -B "$probe" "$out/watch" watch_on_trace watch_off_trace

git -C "$scratch/fixture" switch --detach b6a48a8d67f659b9020169b5d9e39e596cc57759
python3 -B "$probe" "$out/low" low_on_trace low_off_trace low_neither_trace low_haltOnly_trace low_on_plain low_off_plain lowRev_off_plain lowRev_on_plain lowRev_haltOnly_trace lowRev_neither_trace lowRev_off_trace lowRev_on_trace

git -C "$scratch/fixture" switch --detach 78e95e739a6afd97237e9ea7417f18b7a8b0dfd7
python3 -B "$probe" "$out/stack" stack_on_trace stack_off_trace stackRev_off_trace stackRev_on_trace

git -C "$scratch/fixture" switch --detach c917bec36827ed8598b3f07e858ec7d95f328c81
python3 -B "$probe" "$out/stackLow" stackLow_on_trace stackLow_off_trace stackLowRev_off_trace stackLowRev_on_trace
```

### Which scene to use

| Scene | Input | Main readout |
| --- | --- | --- |
| `wall` | Alternating single AI leaders. Matching Move underway when the benchmark close pass fires. | Approach via resumption, visit, ready stop, actual second claim, wall screening and final distance. |
| `group`, `route` | Four four-person LINE groups, BLUE, unarmed stationary opponent. At 24 s the leader gets an individual Move or the group gets a MOVE waypoint. | Follow, net south, actual slot and member displacement, first long pause and travel after it. |
| `lull` | Two 4v4 fields with the YELLOW team settings. | Actual claims, gate and timing counts, activity and exposure. |
| `window` | Short BLUE lead, sole unarmed target 120 m north. At 6 s restore the shutter 4 m in front of the target. Replacement Move at 12 s to (−24,−6). | Mission Stop, free, low and requested ATTACK roles. |
| `ready`, `watch` | Longer BLUE preparation with COVER disabled. The last role has shelter behind. Only `watch` includes a temporary explicit watch. | Same-state overlap and an opening lost or used at either place. |
| `low`, `lowRev` | Four low barriers. Actors 0 and 3 have 10 s in `low` and 6 s in `lowRev`. Actors 1 and 2 have the other duration. | The `low` list in the mission summary gives each pre-check, opening and outcome. |
| `stack`, `stackRev` | Four RED actors, same side wall. Actors 0 and 2 receive a Move in `stack`, 1 and 3 in `stackRev`. Withdraw passive opponents at 16 s. | The `orders` list distinguishes active commands, group events, a matching plan, progress and arrival. Protection ends at withdrawal. |
| `stackLow`, `stackLowRev` | As for `stack` and `stackRev`, with the local side wall replaced by the low barrier directly ahead. | Check whether a real Halt hold is active before the replacement and the subsequent order state. |

The short and longer lead-ins use a gate, a preparatory reveal and a natural targetless maintenance sweep to seed disposition. The trial does not seed an initiative, halt or personal shot timer. `wall` uses the pinned benchmark's standard scripted pass, including its suppression reset. Geometry is observer evidence. No call feeds the true lines or the shutter timing to a decision.

## Inspect the evidence

```sh
python3 -B docs/research/probes/records.py --check-engine "$out"/stock.rpt "$out"/*/*.rpt
python3 -B "$reader" "$out"/*/*.rpt
python3 -B "$reader" --actors "$out"/wall/*_trace.rpt "$out"/route/*_trace.rpt
python3 -B "$reader" --sweeps "$out"/lull/*_trace.rpt
python3 -B "$reader" --claims "$out"/lull/*_trace.rpt
python3 -B "$reader" --trace 0 "$out"/wall/01-wall_on_trace.rpt
```

The first command checks build headers and lists diagnostics for review. The reader requires the candidate root, unmodified runtime and helpers, passing probe assertions, matching setup and complete events. It prints JSON lines by mission, actor, sweep or Halt request. `--trace N` prints the chronological non-poll events for actor N. The team summary's `afterIdle` counts the first three seconds after each task-free idle check by command state, as defined in [the report](../../maintenance_decisions.md#what-happened-after-an-idle-check). Actor indices start at zero. Lull actors 0–3 and 8–11 are west, the other eight east. One team per side per field. Opening roles are side, low, requested attack and Stop (or rear), in that order.

### Event key

Each event records tag, seconds from observation start, actor number, engine frame, maintenance sweep number and fields. Engine clocks in the payload are absolute. Subtract `clock[1]` in the RPT for relative time. An asynchronous event sharing a sweep number may be unrelated. Check ordering, owner and target. XY positions are relative to each scene's origin, search and request points remain in world coordinates.

- `s`, `departure`, `end` give XY, speed, plan, ownership, protection, stance, benchmark idle, leader XY, slot XY, native follow flag, leader and formation leader IDs, assigned target, suppression, next search, initiative memory, behaviour, alive and local. A plan contains command, ready, destination mode and point. Protection gives chest and eye blocked, chest and eye blocked specifically by scene cover, then distance to the last chest hit. A closing shutter is never credited as local cover.
- `enter` precedes rejoin. `before`, `choice`, `offer` sample after rejoin and scout expiry, before Halt and after a real successful search just before request. They record plan, ownership, XY, speed, cached hold, release, nearest ID, knowledge, near cover, movement permission, suppression and its time, disposition, next search, initiative state, last activity, reconstructed initiative, two combat modes, idle and observer time in ms. Ownership gives task, priority, move claim, trigger, method, scout and hop.
- The reconstruction returns a stopping reason or an attempt with target ID, first opening height, direct view, burst available, tested shift point, expected action, shift permission, prior failures, lull, range and target age. `epoch`, `searched`, `attempt`, `opening` and `peek` record actual checks. The attempt count includes attempts without a task. An unchecked destination or shift is unknown. `recovery` includes search permission computed before recovery. `issued` records actual recovery or pursuit commands.
- `task` gives name, priority, target, destination, previous owner state, accepted and new state. `transition` gives owner log entry, plan, XY, ownership and protection. `shot` gives primary flag, command, speed, task, move claim, XY, assigned and attack targets, then view to the sole opponent in opening trials. A visibility check can support a usable opening. It cannot prove a hit. `owner` is the rolling end log and counters. Only traces can count all transitions.
- The withdrawal trials record the last pre-order `departure`, the post-command `order` (including whether one was issued), the pre-withdrawal `cut` at 16 s and `command` events on the single-soldier group. The reader prints absolute seconds from observation start for a matching Move, advance and visit in `orders`. A missing plan makes the two later fields unknown. The independent physical checks `bestGain` and `reached` still report any approach. In other opening trials `--actors` prints elapsed time from replacement, testing each stage independently.

To reproduce the early trace pilots, switch the fixture to `6821ca1936f34d1e27c38ec48bb7741e8ca9f76e` and run `wall_on_trace group_on_trace lull_on_trace` in a separate directory. The initial sampling-only development files were not pinned. The rejected pilot at `05fa4a7` produced non-JSON records. Exclude it from every batch.

When finished, return to the report checkout. Remove only the disposable worktrees if clean. The results stay in `$out`.

```sh
cd "$report"
git worktree remove "$scratch/fixture"
git worktree remove "$scratch/runtime"
```
