# Replaying the benchmark acceleration experiment

[Results](../../benchmark_acceleration.md) · [Decision rules](../../../plans/accelerated_benchmarks.md) · [Mission table](missions.csv)

## Reproduce the figures without Arma

From the repository root with Python 3.10 or newer, no additional packages. Each command prints that step's costs, cadence, exclusions, effect and same-build comparison. The two 24v24 measures are printed separately.

```sh
p=docs/research/probes/benchmark_acceleration
python3 "$p/review.py" 1
python3 "$p/review.py" 2
python3 "$p/review.py" 3
```

Each row is one attempted fresh server. `aa` pairs use the same build twice and `ab` pairs compare builds. Match on step, mode, arm and wave. `pair` is the worker number in the saved run, independent of shuffled launch order. The first 12 digits identify revision, mounted PBO digest and digest of the compensation census (empty object at 1×). `reason` marks only the offending mission, so drop the partner too when reading a pair. A clock rejection leaves the original measurements in the file. `value` is the number unanswered out of 120, mean squad arrival fraction, or whole-fight attacker sustained-stop share in steps 1–3 respectively. `after20` uses replay frames after 20 s.

Times are seconds except the step distribution in milliseconds. Speed = mission_s / real_s. Frames per mission second = frames / mission_s. `lag_s` includes network reply latency. Cost uses the mean Docker elapsed time including startup and shutdown, container CPU and peak memory up to the last sample before teardown (1 MiB = 1,048,576 bytes), with both processes for C and E. Cgroup peak includes charged file cache. `workers` is an estimate for that mode alone, using the available RAM snapshot when reserving the block. Subtract the 8 GiB reserve and divide by 1.35 GiB per process, rounding down. Cap at 32 logical CPUs for acceleration or the harness's ordinary live limit at 1×. Divide by two, rounding down, for a client. Other workers may already hold CPU slots. The experiment imposes the stricter CPU limit on the entire mixed block.

## Inspect the original runs locally

The raw bundles and logs remain in ignored storage. The collector checkout was `22c96bc` for step 1, `223e0b0f` for step 2 and `07c0f60b` for step 3. Use the current extractor for all three. Files named by mode and arm in each index contain a single run ID. The extractor checks the manifests and trial coverage, reads the scenario markers and schedule, checks overlap within each block, invokes the standard analyzer individually and checks the [teamfight reader](../../../../tools/teamfight_analysis.py) and [historical measure](../larger_fights_baseline/who_stands.py). Output is written separately for comparison.

```sh
p=docs/research/probes/benchmark_acceleration
ab=.hemttout/test/ab
python3 "$p/extract.py" tmp/recount.csv tmp/step1 tmp/step2 tmp/step3
cmp "$p/missions.csv" tmp/recount.csv
python3 "$p/defaults.py" "$ab/ab1-bb2f4d5c13fa" "$ab/ab1-52513643e1be"
python3 tools/analyze_benchmarks.py "$ab/fast1-a282e738a440"
python3 tools/analyze_benchmarks.py "$ab/fast1-97fc28183ee9"
python3 tools/analyze_benchmarks.py "$ab/fast1-a91aa4affdd2"
for key in Baa Bab Daa Dab Eaa Eab; do
    python3 tools/teamfight_analysis.py "$ab/$(cat "tmp/step3/$key")"
done
lscpu | grep -E '^(Model name|CPU\(s\)|Core\(s\) per socket|Thread\(s\) per core|Socket\(s\))'
docker info --format '{{.NCPU}} {{.MemTotal}}'
```

## Run new panels

Use the [test environment](../../../../.agents/skills/bcombat-testing/SKILL.md). Every command below queues itself behind the machine's other Arma runs ([queue](../../../../.agents/skills/arma-queue/SKILL.md)). The panels of the report were collected at the recorded collector revisions, before that queue existed, by the admission rule of the time: no more server processes than logical CPUs on the machine while a fast worker lived. On the queue an accelerated run takes the quiet mode instead, and **the collector has not been run on it**. For the panels as they were, use a clean checkout of the recorded revision. Start each step only after the preceding step finishes. Use new output directories. The machine must have space for a complete block, including 14 processes for routes, 28 for the ambush and 16 for 24v24.

```sh
p=docs/research/probes/benchmark_acceleration
hemtt check && hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 tools/test_analyze_benchmarks.py
python3 tools/test_teamfight_tools.py
python3 tools/test_benchmark_clock.py --live
python3 tools/run_tests.py --hc -j auto
python3 tools/run_tests.py ab --base ee20d0a --head ee20d0a -k bench_steady_travel -j 6
python3 -u "$p/collect.py" 1 tmp/new1
python3 -u "$p/collect.py" 2 tmp/new2
python3 -u "$p/collect.py" 3 tmp/new3
python3 "$p/extract.py" tmp/new.csv tmp/new1 tmp/new2 tmp/new3
for step in 1 2 3; do python3 "$p/review.py" "$step" --csv tmp/new.csv; done
```

The collector calls the A/B parser and runner for each entry in `commands.json`. The synchronized dispatch reserves the full block before launching any process. After step 1 the collector acquires tickets one process at a time to avoid starvation when slots free gradually. Each run uses the same shuffled pair order. No mode can advance to the next pair while another is running. It uses the regular launcher, health parser, worker limits, mission clock, artifacts and offline readers. Only C adds a connected 60 FPS control, through the research driver. The public `--server-fps 60` always runs without a client. The [seeded original probe](../sweep_and_routes/routes.sqf) is copied into a temporary benchmark for step 1. It skips open and crowd trials, retains the patient planner, runs only on the server and emits the course checksum and unanswered count. Fresh runs will differ.
