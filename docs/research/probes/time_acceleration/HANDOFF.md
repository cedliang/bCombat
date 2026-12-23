# Coordinator prompt · bCombat benchmark speed and server load

Please review this investigation as bCombat's coordinator. The maintainer wants shorter feedback cycles and a benchmark environment closer to a live dedicated server. Retrieve the evidence over SSH first. Check the current harness against the tested revision. Give the maintainer three separate recommendations, the smallest useful experiment for each and the criteria you would use to adopt or drop it.

1. **Trial 1× with `idleFPSLimit = 60;` for new no-client benchmarks.** Preserve 30 for historical comparisons and slower-server checks.
2. **Consider opt-in 2× at cap 60 for selected quick checks.** Keep 1× authoritative for decisions, tests and releases.
3. **Investigate staggering server launches at 1×.** Measure throughput and interference. For the regression suite, also consider dividing the long Headless Client (HC) shard.

These are proposals. The investigation changed no production code, harness defaults or registered tests. No scheduling change has been tested in the normal dispatcher. Keep implementation and integration decisions with the maintainer under the existing project workflow.

## Retrieve the evidence

The research machine is called `dev` in the reports. Set `host` to your own SSH alias for it. The source is a detached worktree at `6eb6de89dcd9373bea6dd5138cb2e51b845c1b1e`. The reports and probes are uncommitted. A Git fetch alone will miss them. Retrieve the archive before cleanup of the worktree. Run this in Bash on your machine, outside your working checkout.

```sh
set -e
host=dev
root=.codex/worktrees/9c94/bCombat  # below the login directory
file=bcombat-benchmarks-6eb6de8.tar.gz
dest=$(mktemp -d)
ssh "$host" "cd '$root' && git rev-parse HEAD && ls -lh tmp/$file"
scp "$host:$root/tmp/$file" "$host:$root/tmp/$file.sha256" "$dest/"
cd "$dest"
sha256sum -c "$file.sha256"
tar -xzf "$file"
printf 'Evidence in %s\n' "$dest"
```

Read [the frame-rate and CPU report](../../benchmark_frame_rate.md), [the acceleration study](../../time_acceleration.md) and [the replay guide](README.md). Use the reports at the top level of the extracted tree. Earlier ZIPs predate the final check of a live server and describe the 50 FPS reference. The package includes the pinned analysis tools and fixtures. Keep generated logs, PBOs and local evidence out of Git.

| Relative to the remote worktree and the extraction directory | Contents |
| --- | --- |
| `docs/research/probes/time_acceleration/` | This prompt, Bash replay recipes, Python and SQF probes |
| `.hemttout/test/fps-baseline/` | a numeric extract of the live server's frame rate, `pairs.csv`, `summary.txt`, `runs.json`, cap sweep, CPU traces and `frame-rate-evidence.zip` |
| `.hemttout/test/clock-study/` | `tables/{clocks,timers,bench,usage}.csv`, worker logs, normal-suite and split-HC RPTs, `time-acceleration.zip` |
| `.hemttout/test/ab/` | All 21 original A/B and same-build A/A directories, including manifests, worker logs and mission PBOs for integrity checks |

Linux x64 Arma 3 2.22.154089 Stable, CBA 3.20.0.261124, HEMTT 1.22.0, i5-11400 with 12 logical CPUs and 62.6 GiB RAM. The positive control compares Keep Moving Under Fire's pre-merge parent `72629aa201f42077ff5ad3ac8114bdc24d772f18` to the merged build at `6eb6de8`, using the latter's harness on both sides. The initial speed study used 143 probe missions and 40 comparison missions. The later cap comparisons, 73 CPU runs and ordinary suite have separate denominators. No human gameplay verdict was collected.

## 1. Which baseline represents play?

The test launcher already passes `-limitFPS=1000` to the server. Ordinary A/B workers have no client, so the separate empty-server limit still applies. The [documented idle range](https://community.bistudio.com/wiki?title=Arma_3%3A_Server_Config_File) is 5–60, default 30. Requests of stock, 50, 60, 120 and 1000 measured 30.1, 49.7, 62.0, 62.1 and 62.0 FPS. An idle HC with the launch override removed gave 49.7, consistent with the [connected default of 50](https://community.bistudio.com/wiki/Arma_3_Startup_Parameters). A dummy is unnecessary for 60.

**Why the recommendation changed from 50 to 60.** The maintainer remembered seeing up to 500 FPS. A live dedicated server runs with a 1000 cap on the server and its HCs. Its mission framework writes `ServerFPS` directly from [diag_fps](https://community.bistudio.com/wiki/diag_fps), averaging the last 16 frames. The 299 retained readings from 15–17 December had a median of 70.2 and a range of 22.6–170.2 FPS. 199 exceeded 60. At 200 or more units the median was 59.6. At 300–399 it was 52.5. A 500 reading is possible but unconfirmed. The numeric extract is sufficient. These snapshots describe one server and cannot establish the FPS of an HC running AI.

**Does 60 explain the smaller cover gain at 2×?** In `bench_steady_travel/travel_ambush`, each worker ran two squads of six, each facing four opponents for 45 mission seconds. Average the two squad fractions of closed cover walks reaching hold or arrival. Open walks at cutoff are excluded. The initial three-pair pilots gave +28.2 percentage points at 1×/30 in 94 s, +29.5 at 1×/60 in 95 s, +25.8 at 2×/30 and +15.7 at 2×/60 in 56 s each, and +16.5 at 4×/60 in 37 s.

Four new batches ran both 1× caps concurrently, alternating launch order, three pairs per cap per batch. At 30 the parent and merged results were 73.08% and 94.63% (+21.54 points). At 60 they were 76.00% and 96.42% (+20.42). The gain changed by −1.13 points. One batch gave about +15 at both caps. Dispatch took 97–98 s either way. All lanes reached contact and retained the route. Four batches and noisy A/A results leave small effects uncertain. The higher cap alone did not reproduce the original drop.

**Suggested next step.** Give no-client benchmarks a separate 60 configuration. Check how `tools/test_harness/server.cfg` is shared before changing defaults. Keep ordinary tests and HC settings independently reviewable. Repeat fresh A/A, the positive control and representative movement, fire and timing cases on the current revision. Record actual cadence and step tails alongside config, mission, build, speed and client identity. Match both arms and noise controls. Keep old 30 results reproducible and prevent pooling across configurations.

## 2. Where 2× can save time

The SP `+` key prompted the question. A one-shot `setAccTime` did not sustain acceleration on dedicated multiplayer. Reapplying it every server `EachFrame` **did** on this engine despite the [documented multiplayer limitation](https://community.bistudio.com/wiki/setAccTime). See [clock.sqf](clock.sqf). Install after readiness in the disposable mission, remove at teardown and restore 1×. Measure elapsed `time` divided by elapsed `diag_tickTime`. Changing daylight alone does not test simulation speed.

At 2×/60 we measured 31 frames per mission second, close to the **old** 1×/30 cadence and half the proposed 1×/60 cadence. Matching frame count still leaves three problems.

- **Different clocks.** Mission time and SQF sleep accelerated. `serverTime`, CBA mission time and accumulated `diag_deltaTime` tracked wall time. The real 2.1 s CBA cover retry entered at 2.127 mission seconds at 1× and 4.212 at 2×, outside its [2.05, 4) window. The probe establishes loss of eligibility. Frequency in live fights is unknown. At 1.5× it was already late at 3.16 s.
- **Steering and polling.** Long-turn delay rose from about 0.33 to 0.68 mission seconds at comparable frame counts. An isolated diagnostic scaling the steering delta reduced 0.688 to 0.352. Leave normal addon code untouched. Periodic CBA checks also run less often per mission second. `BCT_waitUntil` uses a wall deadline, allowing late successes at speed.
- **Clients and 4×.** Stock 4× achieved about 3× with 100 ms steps. A dummy HC lifted the cap, sometimes to 939 server FPS, yet the clocks still diverged. One formation test ended about 84 mission seconds apart. The dummy owned zero units and roughly doubled sampled anonymous memory in a matched 2× duel batch. No accelerated locality validation.

**Suggested quick check.** Start with `bench_cover_launch/{launch_move,launch_stop,launch_clear}`. Expected physical outcomes held 60/60 at each rate, with mean worker time 41.3 → 28.7 s. First demonstrate detection of a known failure and repeat A/A and A/B against the chosen 1× baseline. A large ambush signal can prioritize reruns. Small or null fast results cannot rule a change out. Formation distance, shots, throw timing, safety, deadlines, turning, ownership and performance measurements remain 1× work. A 4× lateral bound failed twice. Mixed test sequences also failed at 1×. Use 4× only for exploratory stress.

Keep any fast mode explicit, fresh, no-client and isolated from official verdicts, histories and reference pools. Log achieved speed, frames per mission second, clock drift and step tails on both sides. Fall back to 1× on mismatches and confirm every consequential result there. Keep host watchdogs in wall seconds. Recheck the mechanism after engine or CBA changes.

## 3. What the CPU peaks mean

We reproduced the maintainer's spiky graph with synchronized fresh ambush workers. The screenshot itself lacked timestamps. In the stock batch, nearly 97% of boot CPU was spent before the mission was read. Workers reached game start around 16.4 s, scenario setup around 17 s, contact around 32–35 s, removal around 77–80 s and completion around 95 s. The fight occupies the middle of the trough. Boot consumed about 60% of container CPU through suite completion. A single server started in 7.7 s. Startup varies with concurrency and was similar across speeds at 12 workers.

| 12 servers | Host startup | Approach | Combat mean / p95 | Recovery | Mean worker wall |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1×/30 | 99.8% | 5.3% | 19.2% / 25.4% | 8.2% | 96.75 s |
| 1×/50 | 99.8% | 7.0% | 23.8% / 30.8% | 12.2% | 96.65 s |
| 1×/60 | 99.8% | 8.1% | 25.2% / 32.8% | 14.0% | 96.72 s |
| 2×/60 | 99.8% | 9.8% | 42.0% / 58.0% | 15.3% | 57.79 s |
| 4×/60 | 99.9% | 15.3% | 76.3% / 98.3% | 18.1% | 38.37 s |

Use `repeat60` for the clean comparison. In `high`, other work inflated approach CPU to 19% while container counters accounted for about 7.5% of capacity. Keep that run as a warning about attribution. At 60 the mission used 37% more CPU than stock, about 15% more including boot. There was ample 1× headroom on this fixture. At 4×, 247 of 14,141 simulation steps reached about 100 ms.

**Inspect and reuse the measurement.** Under `fps-baseline/`, open `profile/aligned.txt`, `events.txt`, `windows.txt` and `workers.txt` in the profile directory. `host-series.txt` has 7,467 raw host intervals. [host_cpu.py](host_cpu.py) samples Linux `/proc/stat` independently at 100 ms. [run.py](run.py) with `--timeline` marks ambush phases and reads cgroup v2 counters about every 250 ms. [cpu_phases.py](cpu_phases.py) uses common uptime to bracket 876 events from 73 workers. It retains only intervals wholly in one shared phase for the averages. All 146 lanes reached contact with intact routes. This cannot attribute individual engine or SQF costs.

Reconstruct the saved windows and run a sample analyzer check from the extracted directory without starting Arma.

```sh
p=docs/research/probes/time_acceleration
t=.hemttout/test
d=$t/fps-baseline
scratch=$(mktemp -d)
python3 -B "$p/cpu_phases.py" "$d/host-series.txt" "$scratch/profile" \
    "$d"/{stock,twice,high,four,single,reference,repeat60}
diff -r "$d/profile" "$scratch/profile"
python3 -B tools/analyze_benchmarks.py "$t/ab/ab1-c6535715ef60" \
    --noise "$t/ab/ab1-8e432a740d2b" --report "$scratch/review.md"
```

To record another workload on the Docker host, start `python3 -B docs/research/probes/time_acceleration/host_cpu.py --seconds 720 --interval 0.1 > host-cpu.txt` in a separate terminal before dispatch. Size the duration to cover the run. Follow the [full replay](README.md#normal-speed-and-host-cpu) from a built checkout for marked trials.

**If you trial staggering**, inspect `Admission.acquire` and `ready` in `tools/harness_scheduler.py`, plus `dispatch` and the `SUITE_START` callback in `tools/run_tests.py`. Shared CPU, boot and RAM admission already exist. Compare the existing launch policy with a smaller simultaneous boot budget, for example six process slots instead of twelve, holding the live limit, worker count, case order and rate fixed. Preserve atomic A/B pairs and HC costs. Use a backlog longer than one boot wave. Alternate modes on a quiet host and repeat. Record total makespan, completed pairs per hour, queue and boot latency, memory, frame tails during other boots, coverage, failures and A/A spread. Lower peaks alone do not justify a change.

Staggered workers may share no phase. The existing reader rejects overlapping batches and can omit windows without common coverage. For this trial record per-worker admission, start, ready, contact and exit against the same uptime clock. Count concurrent booting and fighting workers per sample and compare in-mission frame times with and without overlapping boots. Packing compatible cases is another experiment with a mission-history risk.

## Suite status and next decision

HEMTT check and build passed using bundled wiki data. Harness self-test passed. **The ordinary 1× full run failed** with 88/91 passing, no skips or harness script errors. See `clock-study/standard.rpt` for `test_attack_cover`, `test_initiative` and `test_hc_locality`. Attack cover failed again in isolation. Initiative passed. Some focused reruns overlapped the long HC tail.

The HC shard took 351.3 s of 351.6 s. The longest no-client worker took 121.5 s. Three separate simultaneous 1× server/HC pairs passed all eight HC tests in 147.2, 100.2 and 91.3 s, including locality, without the other 17 workers. This was a filtered trial with different mission histories. Validate any proposed split with repeated full runs, confirmed connections, exact roster, no skips and mandatory locality.

Please report which baseline you recommend, which quick checks have enough evidence, and whether launch pacing or HC splitting merits a measured prototype first. Separate measured results from expected gains. Reconcile any harness drift before using these numbers for current decisions.
