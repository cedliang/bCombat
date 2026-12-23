# Replaying the time acceleration study

[Findings](../../time_acceleration.md) · [Research guide](../../README.md) · [Harness](../../../../tools/AGENTS.md)

Use the harness, mission and addon at `6eb6de89dcd9373bea6dd5138cb2e51b845c1b1e` with this directory copied into the same location. Build the unmodified checkout first. The [testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md) describes the Linux prerequisites and local seeded volume. Do not use a pool. The study never edits the runtime, startup config or test registry on disk.

## Clock settings

Each mode is speed × frame cap. `1x0` leaves the stock 30 FPS empty server alone. The suffix `h` means an idle Headless Client. On an empty server the cap is `idleFPSLimit` in a temporary server config. With an HC the cap is the server's `-limitFPS` argument. The HC uses the stock client arguments. A batch can specify one cap for connected servers and any number of empty-server caps. The achieved rate matters more than the label.

[run.py](run.py) uses the normal packer, VR startup, settings, sharding admission, Docker launch and verdicts. It snapshots the local build without rebuilding. Each mode and repeat gets a fresh container. Each batch runs all its assignments concurrently subject to normal resource admission. Start small, check other users and load, and run batches sequentially. Cases within a worker share one mission. Benchmarks are selected by exact case, grouped by benchmark and run in their original scenario order. Keep comparisons within the same case sequence. No hidden deadline adjustment, rescaling of addon code or change to an assertion.

[clock.sqf](clock.sqf) installs the same observer on all servers once CBA and the addon are ready. At 1× the observer never calls `setAccTime`. At other speeds it applies the requested factor every frame. It waits for the dummy to join and exchange a message before measuring. Only the server runs faster. The client owns no test soldiers and receives no test orders. Its own clock is read again at the end. These checks cannot validate AI locality transfers.

- `[PACE] case` records test or benchmark name, elapsed mission, wall, server and daylight seconds, frames, CBA mission seconds, sum of `diag_deltaTime`, observer calls, median, 95th percentile and maximum step in mission milliseconds, and count at or above 99.9 ms. Measure between the beginning and end of the original SQF file, including setup and cleanup. Deltas are taken independently. The observer buffers steps, then sorts after the time sample.
- [timers.sqf](timers.sqf) measures `sleep 2`, a one-second `BCT_waitUntil` that never matches, a two-second CBA callback and ten repetitions of three polling sleeps. [retry.sqf](retry.sqf) stages a retry request with the prior attack flag. A wrapper records the arguments at callback entry, checks token identity and forwards to the original check. The actor has no enemy. Only the time guard is at issue. Two other observers use the same nonzero periods as the suppression and line-of-fire handlers.
- `--usage` samples container cgroup v2 cumulative CPU and anonymous memory once a second. [read.py](read.py) uses the first and last samples between clock startup and teardown for CPU (mean logical cores across both processes for an HC container), and the largest sampled anonymous footprint. It excludes startup, does not measure total RSS and may miss shorter peaks. The shell sampler also consumes resources.
- `inputs.json` identifies the build PBO, fixture tree, injected bytes and server configs. `runs.jsonl` includes elapsed worker times from the harness, including startup and shutdown, and the worker verdicts. Keep the original RPTs for review. The reader checks roles, versions, completion, case roster, clock continuity by frame count and row identities. It keeps failed test assertions as observations. Never treat a health check as an equivalence test.

## Reproduction commands

In the repository root, choose a fresh output directory. The checks use Python 3 with assertions enabled. These commands are independent. The runner returns a nonzero status for a failed assertion. Keep that batch, inspect its log, and continue the other cases.

```sh
hemtt check && hemtt build --no-bin
python3 tools/run_tests.py self-test

p=docs/research/probes/time_acceleration
d=$(mktemp -d)
clock_probe() { python3 -B "$p/run.py" "$d/$1" "${@:2}"; }
motion="bench_hop/long_turn bench_hop/moving_turn bench_hop/short_approach bench_hop/sharp_turn bench_throw/frag_static_side bench_throw/frag_mobile_side"
orders="bench_cover_launch/launch_move bench_cover_launch/launch_stop bench_cover_launch/launch_clear"
tests="test_suppression_fsm test_hop_motion test_throwables test_contact_loss test_steady_travel test_lof_safety_crossing"
duel="bench_evasive_cover/live_duel_40m bench_hop/long_turn"
controls=1x0,1x15,1x60,2x0,2x60,4x0,4x120,4x120h
rates=1x0,1x15,1.5x45,2x0,2x60,4x0,4x120,4x120h

clock_probe pilot 4x120 test_timers
clock_probe timers 1x0,1x15,2x0,2x60,4x0,4x120,4x120h test_timers
clock_probe motion1 "$controls" $motion
clock_probe retry1 1x0,2x0,2x60,4x0,4x1000,4x120h,1x15 test_retry
clock_probe formation1 "$controls,1x120h" bench_formation/formation_turn
clock_probe motion2 "$rates" $motion $orders test_retry --seed 116 --usage
clock_probe duel1 1x0,1x60,1x60h,2x60,2x60h,4x60,4x60h $duel --usage
clock_probe duel2 1x0,1x15,1.5x45,2x0,2x60,4x0,4x60,4x1000h $duel --seed 894 --usage
clock_probe tests1 "$rates" $tests --seed 804 --usage
clock_probe steady 1x0,1.5x45,2x60,4x60 test_steady_travel --repeat 3 --seed 1
clock_probe safety 1x0,2x60,4x60 test_lof_safety_crossing --repeat 3 --seed 3
clock_probe turn 1x0,2x60,4x60 test_hop_motion --repeat 3 --seed 11
clock_probe contact 1x0,2x0,2x60,4x60,4x120h bench_contact/open_200m --repeat 2 --usage --seed 18
clock_probe formation2 "$rates" bench_formation/formation_turn --seed 377 --usage
for arm in real scaled
do
    clock_probe "$arm" 1x0,1x15,2x0,2x60,4x60,4x120h bench_hop/long_turn --turn-input "$arm"
done
clock_probe orders 1x0,2x60 $orders --repeat 5 --seed 649 --usage
clock_probe formation3 2x60,2x60h,4x60,4x60h bench_formation/formation_turn --repeat 2 --seed 107 --usage

clock_probe verify 1x0,2x60 test_timers test_retry --usage
python3 -B "$p/read.py" "$d/tables" "$d"/{pilot,timers,motion1,retry1,formation1,motion2,duel1,duel2,tests1,steady,safety,turn,contact,formation2,real,scaled,orders,formation3,verify}
```

Run the shell block in **Bash** for word splitting and brace expansion. In `clocks.csv`, worker elapsed, boot time and the change in the clock gap are worker totals repeated for each case. Count each batch, mode and repeat once for those fields. In `bench.csv` use scenario and trial to preserve the individual lanes. The `timers.csv` arrays follow the order in the two SQF probes.

Keep the two steering diagnostics separate from the stock outcomes. They load a copy of `bcombat_fnc_hop_steer` from the pinned SQF source in the disposable mission. The control multiplies its delta limit by one and the intervention by the requested speed. Both use the same build PBO. The reader identifies diagnostic rows in the `steering` column and checks the marker from the recompiled function's installation.

### Known build difference

[compare.py](compare.py) creates a temporary mission tree and server config before invoking the ordinary A/B runner. The manifests cover the injected files and configuration. Each speed runs a three-pair A/B and two-pair A/A concurrently on the same host. Ten processes can boot together on this machine. The first three modes ran after `formation1` and the last after `formation3`. The script does not require any changes in the harness checkout. Use the printed run IDs, preserving the original folders, for the [standard review](../../../../tools/benchmark_analysis.md#standard-behaviour-review).

```sh
python3 -B "$p/compare.py" 1x0
python3 -B "$p/compare.py" 2x60
python3 -B "$p/compare.py" 4x60
python3 -B "$p/compare.py" 2x0
```

For each mode set `ab` to the three-pair ID and `aa` to its two-pair ID. Confirm the two revisions in the reports. Run `python3 tools/analyze_benchmarks.py ".hemttout/test/ab/$ab" --noise ".hemttout/test/ab/$aa" --report "$d/review-$ab.md"`. Keep separate analyses per speed. Use all eight metrics including the contact and waypoint controls. Check `[PACE] case` and the isolation lines in the worker logs.

### Normal speed and host CPU

For [the follow-up](../../benchmark_frame_rate.md) reuse the Bash variables above. The first comparison adds the missing pilot. Each subsequent pair of invocations constitutes one batch. The `1x50h` exception in **compare.py** omits the server override for the native connected default. The other script, **run.py**, always uses a numeric override with a connected client. Use the analyzer on original artifacts within each configuration. Average the two squads per worker, subtract parent from merged per pair, then compare the two means of three pairs in the same batch. Keep pilots and same-build runs separate.

```sh
python3 -B "$p/compare.py" 1x60
for first in 1x0 1x60 1x0 1x60
do
    second=1x0
    if [[ $first == 1x0 ]]; then second=1x60; fi
    python3 -B "$p/compare.py" "$first" --pairs 3 --noise 0 &
    a=$!
    python3 -B "$p/compare.py" "$second" --pairs 3 --noise 0 &
    b=$!
    wait "$a"
    wait "$b"
done
python3 -B "$p/compare.py" 1x50 --pairs 3 --noise 1 &
a=$!
python3 -B "$p/compare.py" 1x50h --pairs 1 --noise 0 &
b=$!
wait "$a"
wait "$b"
clock_probe empty 1x0,1x50,1x60,1x120,1x1000 test_timers test_retry bench_hop/long_turn bench_contact/open_200m --repeat 2 --seed 440 --usage
python3 -B "$p/read.py" "$d/tables" "$d/empty"
```

The independent [host sampler](host_cpu.py) needs only Linux and Python. Redirect stdout to a text file on the Docker host. It prints a header and flushes a tab-separated row for each interval. It measures aggregate CPU utilization from the change in the first line of `/proc/stat`. Busy includes user, nice, system and interrupt processing. Idle, I/O wait and steal are excluded from busy. UTC is for reading, uptime is for aligning, and `interval_s` gives the actual interval. For a different workload use the sampler alone and choose a duration long enough to cover the complete run.

```sh
python3 -B "$p/host_cpu.py" --seconds 720 --interval 0.1 > "$d/host-series.txt" &
sampler=$!
timed_ambush() {
    clock_probe "$1" "$2" bench_steady_travel/travel_ambush --timeline --repeat "$3"
}
timed_ambush stock 1x0 12
timed_ambush twice 2x60 12
timed_ambush high 1x60 12
timed_ambush four 4x60 12
timed_ambush single 1x0 1
timed_ambush reference 1x50 12
timed_ambush repeat60 1x60 12
wait "$sampler"
folders=("$d"/{stock,twice,high,four,single,reference,repeat60})
python3 -B "$p/read.py" "$d/observed" "${folders[@]}"
python3 -B "$p/cpu_phases.py" "$d/host-series.txt" "$d/profile" "${folders[@]}"
```

`--timeline` inserts phase markers into a temporary copy of the ambush and samples each worker's cgroup v2 CPU and anonymous memory every 250 ms. It requires a common host uptime clock and separate batches. [cpu_phases.py](cpu_phases.py) brackets each event by the surrounding samples in the same server log. It records the interval and estimated UTC in `events.txt`. Log buffering or a late sampler wakeup can add error. `workers.txt` gives estimated per-worker overhead and clock checks. `windows.txt` reports host measurements and summed container CPU seconds per wall second, interpolating cumulative counters at window boundaries. `aligned.txt` includes each original sample, batch, elapsed time, common phase and events at estimated midpoints. Empty phase fields include transition intervals. Aggregate percentages use tick totals. The 95th percentile and peak use individual sampling intervals. For a different fixture the markers and reader need adapting.

### Ordinary suite and HC scheduling check

Use the ordinary launcher on the unmodified test registry. Keep the build fixed. Inspect each failure and skip. The narrow filters below repeat particular cases in fresh missions. They cannot give a passing verdict to a failed full run.

```sh
python3 tools/run_tests.py --hc -j auto --save-log "$d/standard.rpt"
python3 tools/run_tests.py --no-build -j 3 -k test_attack_cover,test_initiative --save-log "$d/rerun.rpt"

python3 tools/run_tests.py --hc -j 1 --no-build -k test_hc_locality --timeout 300 --save-log "$d/locality.rpt" &
a=$!
python3 tools/run_tests.py --hc -j 1 --no-build -k test_settings_init,test_hc_long_strides,test_hc_steady_travel --timeout 300 --save-log "$d/strides.rpt" &
b=$!
python3 tools/run_tests.py --hc -j 1 --no-build -k test_hc_cover_launch,test_hc_cover_convention,test_hc_attack_codex,test_mp_hearing --timeout 300 --save-log "$d/transfer.rpt" &
c=$!
wait "$a"
wait "$b"
wait "$c"
```

Only the first of these three individual invocations includes `test_hc_locality`. Check the actual HC connection and all eight verdicts across the three RPTs. Do not interpret a filtered process exit alone as a green HC suite.
