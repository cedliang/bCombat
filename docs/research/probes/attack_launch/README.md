# Replaying uninterrupted cover travel

[Findings and stopping rule](../../attack_launch.md) · [Testing prerequisites](../../../../.agents/skills/bcombat-testing/SKILL.md) · [Analyzer](../../../../tools/benchmark_analysis.md)

Use Linux and a local repository containing all three Git objects below. Use this probe directory from the study branch. The [stager](stage.py) creates **new disposable repositories** with no push remote. It fetches the named objects locally, checks out the runner, restores only the pinned VR mission there, then applies the overlay. It refuses a pre-existing output directory. It never writes to the parent mission, server config or addons. No recovered checkout, Git pointer, credentials or cleanup script is required.

| Input | Commit |
| --- | --- |
| A/B runner, builder and analyzer | `80981489783ef70dcf991b51c2dc90b2c79fa459` |
| Release (R) | `9ad144b48a22e056dc0c54e07a79a71dbecd2601` |
| Candidate (C) and VR mission before overlay | `23b407c0533b89c8ca6e15c3facfe11c5a8486ce` |
| Study sources | Recovered scene at `9981fbf`, buffered and trace missions at `b941655`, CPU launcher at `15b7c16`, trace measurements at `aaf8eb0` |

## Short replay

From the root of the study checkout, use Bash or Zsh. Set `D` to a new private directory outside any worktree you plan to remove. Change the example if the host already has that directory. Check available capacity and other jobs. Use only the existing offline test image and seeded test volume. No pool or reuse of running servers.

```sh
P="$PWD/docs/research/probes/attack_launch"
D="$HOME/Projects/bCombat/tmp/attack_launch_replay"
R=9ad144b48a22e056dc0c54e07a79a71dbecd2601
C=23b407c0533b89c8ca6e15c3facfe11c5a8486ce
export PYTHONDONTWRITEBYTECODE=1
python3 "$P/stage.py" plain "$D/plain"
cd "$D/plain"
hemtt check && hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 tools/run_tests.py ab --base "$R" --head "$C" -k bench_attack_check --repeat 1 -j 1
AB="$PWD/.hemttout/test/ab"
```

Use the printed run directory. After **every** run, review the entire bundle, including exclusions and health. Check that each plan entry represents a distinct fresh mission pair and that both builds received the same mission. A dirty runner checkout is expected. Identify builds by Git SHA and mounted digest. Keep each original directory intact including the worker logs and packed PBO. The following assumes that the only run in this new staging directory is calibration.

```sh
python3 tools/analyze_benchmarks.py "$AB"/ab1-* --baseline "$R" --report "$D/calibration.md"
python3 "$P/read.py" "$D/calibration" "$AB"/ab1-*
```

## Measured runs

Use a fresh output name per analysis. Keep calibration, workloads and observer modes separate. In a staged checkout run the following for each R/C block. Swap the two commits for C/R. For R/R use R twice. Always keep the A/A comparison in original head-minus-base order.

```sh
python3 tools/run_tests.py ab --base "$R" --head "$C" -k bench_attack_check --repeat 8 -j 16
```

Substitute the actual IDs in this example. Review each separately first. The grouped analyzer averages across runs. The [reader](read.py) independently checks the plan, original rows, script verdict, engine and mod banners, isolation, mission bytes and owner outcomes. It exports all attempted lanes and a wide table of independent pairs, including zero-overlap pairs. Each pair with overlap has the same weight. Use one fixture and one job count per invocation. Each output directory must be new.

```sh
forward="$AB/ab1-FORWARD"
reverse="$AB/ab1-REVERSE"
same="$AB/ab1-CONTROL"
python3 tools/analyze_benchmarks.py "$forward" "$reverse" --noise "$same" \
  --baseline "$R" --candidate "$C" --report "$D/comparison.md" --json "$D/comparison.json"
python3 "$P/read.py" "$D/pairs" "$forward" "$reverse" "$same"
```

The matched sample uses requested lanes in both missions at the same site. A launch, a particular method and a successful physical follow-up are never required for membership. For light logs, no request means the selected actor's retained log had no request. The exact reason is unknown. `left` is residual distance at mission end, possibly long after release or at a site that never qualified. Do not use it as an arrival count. The reader uses 10,000 resamples of whole pair differences (seed 913), then of whole equal-sized blocks where possible. The ranges describe the observed sample. One pair or one block provides no estimate of variation at that level.

### Choose one fixture

Repeat the staging and self-test steps using the name in column one. Staging always uses Git builds, and no arm reads data from another. Repeat counts below are fresh mission pairs per invocation. The same-release block normally separates the two orders. See the [report](../../attack_launch.md) for the actual order and exceptions.

| Stage | What changes | Repeats and requested jobs |
| --- | --- | --- |
| `plain` | Original [light.sqf](light.sqf), existing 150-entry owner log, no new observation hooks | Eight blocks of eight A/B pairs, four blocks of eight A/A, 16 jobs. Also 8+8 A/B and 8 A/A at four jobs |
| `full` | Reconstructed original full observer with [attack_watch.sqf](attack_watch.sqf), shorter possible window and default log size | 6+6 and 6 A/A, 12 jobs |
| `buffer` | Original 54 s window, same log and selection as plain, extra [history and physical sampling](observe.sqf) | 8+8 and 8 A/A at 16 jobs and separately at four |
| `native` | Buffer with Direct Cover Hops disabled throughout | 8+8 and 8 A/A, 16 jobs |
| `trace` | Buffer with [extra markers](instrument.py) and [actual controller results](trace.sqf) | 8+8 and 8 A/A, 16 jobs |
| `steady`, `shallow` | Strictly moving rifleman, fixed 16 m at ±90° or ±30° to prior displacement, request only, no hops | Each 8+8 and 8 A/A, 16 jobs |
| `still` | Same role, stationary with a nearby plan, fixed 16 m east or west, request only, no hops | 4+4 and 4 A/A, eight jobs |
| `stock` | No overlay on the pinned candidate VR mission | Use the stock checks below |

**Mission identity.** Compare the stager output and the analyzer manifest's `mission_sha256` with the table. Both historical scenes include the dormant live scenario wiring. The stager checks those two digests and the recovered full script SHA. Container PBO dates may change even when file contents agree.

<details>
<summary>Source trees and mounted gameplay PBOs on the test host, SHA-256</summary>

| Stage or build | Digest |
| --- | --- |
| `plain` | `59f7121636955ee1b71c3f810f40da0ac328fb21358cd77d15ae1dfceef16c5d` |
| `full` | `d92979bd3eb888d15a3c1d28844f876136a1481291d67a38a4e2e1aa159f6587` |
| `buffer` | `118fe11de3d0c85c45851d7ccc89136c6525a385aa6925defa9648e26f59ad55` |
| `native` | `3509a9e69d88afc54e3325828b46b51ad5f69214898682c98cca915467853a49` |
| `trace` | `4e8fbc216df9e5b560714d24a0707a9084ee05ae90666afff7fcf25c0c554b65` |
| `steady` | `394a96bb583e07476f4b6670251e2a6f4e685aed36f5481c6a1d80625cb04777` |
| `shallow` | `1377a8ed170b22d69df7899944fbea68d115d7bc976b296e6875b4946d4c7929` |
| `still` | `0c55b11f882599edff1e50a9367c7048a9cc4bc084638b0a7247c3c77ec01916` |
| `stock` | `e4218856044ed9621310e71b1f5694f2ed1f7a35ae9786fc79fdf37a44f71c1b` |
| R PBO | `19c6369cca3799f9d80d20159858eece0cf5f834ca2550e5d0d02a9355339c18` |
| C PBO | `264bf29b3c634d491ef93eee121639b202a9a6ed1c8b65497b909855d03d3230` |

</details>

**Separate CPU limit.** In the plain checkout use `taskset -c 2-7,18-23 python3 "$P/limited.py" ab` in place of `python3 tools/run_tests.py ab`. Select twelve permitted logical CPUs on six cores with `lscpu -e` on another host. [limited.py](limited.py) applies that affinity to each test container's launching shell before it runs the server. Check the `Cpus_allowed_list` lines on every worker. Keep one serial calibration separate, then 8+8 and 8 A/A with 16 requested workers. Neither the manifest nor a parent process's affinity proves server placement. Analyze these runs separately.

**Quiet-host confirmation.** Use the exact `plain` fixture with four workers and eight repeats, C/R then R/R then R/C. Before each block take seven observations five seconds apart. Require no other bCombat slots or test containers throughout, aggregate non-idle CPU ≤5% across the interval and final one-minute load below 2.5 on this 32-thread host. Record two-second CPU, job and slot samples through the run. Flag any subsequent overlap. This is a separate check after the four-worker warning, with no attempts discarded on the basis of load or outcome.

### Reading physical and timing evidence

* `[PLAIN]` lines are printed after the window. The stored first field is mission time. The full observer uses `[AIX]` and a different time origin. To export that observer's request rows as well, use `python3 "$P/aix.py" "$D/full.csv" "$forward" "$reverse" "$same"` on the full runs. It measures early closure after the first native issue, including a possible handoff. Filter by the assigned lanes when comparing long request-only trips.
* The new observer prints `[AL_COUNT]` and buffered `[AL]` records as [site, phase, time, frame, detail]. Its pending polls count actor observations. `offer` records slot, role, position, velocity, facing, command, engine point, goal, pressure, assignment and the ends of the preceding history. `admission` records the result of the real task call. Validate the last offer against the request and retain all rejected offers. `before` holds the individual history samples for the controlled panels. The [measurements](measure.py) give the schema and checks.
* Sample position at nominal 0.1 s through 21 s from request. `onset` and `displaced` require 0.4 and 1 m from the offer position, `gain` and `closed` require that much closure. Neither subtracts pre-existing momentum. Trace and AIX `displaced1` and `closed1` instead use a one-second window and origin at the first native issue. `minActive` ends at the terminal owner entry. `visit` is the first sample within 2.2 m by 21 s, even after the task.
* `dwell` requires 0.5 s within 3 m and `screened` additionally requires no exposed line to any living opponent in that lane using the stock FIRE check. A gap over 0.25 s restarts the dwell. `dwellOwned` and `screenedOwned` count samples with the movement claim up to its first logged release. No post-task visit earns a controller success. Enemy-side barriers can occlude open ground.
* `trace` compiles arm-specific copies from the pinned task and hop sources in the mission and rebinds the registry entry for that mission only. Marker calls follow the operation. A scheduled yield can separate them. `decision` saves the classifier's original inputs and copied result before mutation. Read every `reissue`, including those absent from the owner log. `clock` precedes the one-time attack extension. `progress` and `decision` include the extended deadline. See the event order, first frames and `canSuspend` bits together. The hold can survive the task. A surviving hold at the observation cutoff alone is not a leak.
* On long incoming-fire trials, read `openingResult` (the proposal), `openingReturn` (only the call tagged `" launch"`), `openingStride` and `openingNative` together. `running` represents an empty result at return. A first stride followed by native movement differs from falling straight back to native. `no launch` summarises unsuccessful proposals. Individual rejected probe lengths are not recorded. An ordinary owner line can omit a refused opening hop. For positions at the native log, clock, progress initialisation and first controller read, `Step` and `Closure` use metres from the first native issue. `Turn` is the unsigned angle between that displacement and the cover direction. Steps below 0.1 m have no angle. The markers do not record instantaneous velocity. The offer and periodic samples do.

## Ordinary play and safety controls

Use `-k bench_attack --scenario attack_red_damage` instead of `-k bench_attack_check` in the A/B command. The original observed treatment uses the `plain` checkout, **with** the dormant attack watcher now active, 6+6 and 6 A/A with 12 jobs. Use `python3 "$P/aix.py" --live "$D/live.csv" "$forward" "$reverse" "$same"` on those bundles. The unwrapped comparison uses `stock`, 4+4 and 4 A/A with eight jobs. Review total requests, arrivals, losses, exposure, living counts and cutoffs. There is no matched individual in a free encounter.

For stock detours use `-k bench_detour --scenario detour_normal`. For late Move, Stop and uninterrupted controls use `-k bench_cover_launch`. Use 3+3 and 3 A/A with six jobs per comparison. Inspect the appropriate analyzer tables rather than passing stock scenarios to the nine-lane reader. For cancellation use `python3 tools/run_tests.py -k test_cover_launch -j 1` on a **clean candidate checkout**. The staged runner's default working-tree addon is v1.26.

## Run ledger

The new evidence lives under `tmp/attack_launch_research/` in the main checkout on the research host. Start with its `index.html`. For example, the reverse-order trace is in `runs/t03/ab1-730b761167d8/`. Each label below identifies one invocation. Order is base then head. Worker numbers refer to separate pairs within a run. Do not count the second copies in the private staging checkouts or the selective exports as additional evidence.

| Comparison, requested jobs | First | Second | Third |
| --- | --- | --- | --- |
| Calibration | `cal01` RC `ab1-d878bc55ae93` | `cal02` RC `ab1-cb1264f16d06` | `cal03` CR `ab1-eb4127ba7132` |
| Calibration | `cal04` RC `ab1-99c0f3d098d1` | `cal05` CR `ab1-fe32c3b8eeeb` | `cal06` RC `ab1-733f66e48eb4` |
| Owner logs, 16 | `h01` RC `ab1-62b720006d5f` | `h02` RR `ab1-073201704f82` | `h03` CR `ab1-55d9df3a9808` |
| Owner logs, 16 | `h04` CR `ab1-ab8824a00af5` | `h05` RR `ab1-b6854708a588` | `h06` RC `ab1-5f57522d59b7` |
| Owner logs, 16 | `h07` CR `ab1-6875b41305b9` | `h08` RR `ab1-cb93169721e8` | `h09` RC `ab1-3c7422c01de2` |
| Owner logs, 16 | `h10` RC `ab1-ddcfc918a2bd` | `h11` RR `ab1-0b3d98f125d8` | `h12` CR `ab1-90321f1697d9` |
| Owner logs, 4 | `l01` RC `ab1-cee23cddea4c` | `l02` RR `ab1-54921bba31f6` | `l03` CR `ab1-6d2a0a165efa` |
| Quiet start, 4 | `u01` CR `ab1-065a138245f7` | `u02` RR `ab1-2d25efdfd43f` | `u03` RC `ab1-990d2bbfdae8` |
| Twelve CPUs, 16 | `p01` RC `ab1-b9589a55aa34` | `p02` RR `ab1-7ffc5a5c6542` | `p03` CR `ab1-f1bb838a455e` |
| Replayed observer, 12 | `f01` CR `ab1-f402dddf5c97` | `f02` RR `ab1-ead4a7430b77` | `f03` RC `ab1-6c5b03bb55c3` |
| Buffered, 16 | `b01` CR `ab1-bffec3713399` | `b02` RR `ab1-7b3d7a24d498` | `b03` RC `ab1-ae09a6a1d09c` |
| Buffered, 4 | `q01` CR `ab1-b110c201296b` | `q02` RR `ab1-2530e297379f` | `q03` RC `ab1-d9e8bd3161c9` |
| Controller trace, 16 | `t01` RC `ab1-4cd07d987a4a` | `t02` RR `ab1-732f6fd07a15` | `t03` CR `ab1-730b761167d8` |
| No hops, 16 | `n01` CR `ab1-080355d5dfb4` | `n02` RR `ab1-83b01b1c78b0` | `n03` RC `ab1-3487f5a391fa` |
| 90° approach, 16 | `m01` CR `ab1-8980fbac0d79` | `m02` RR `ab1-65627a5ec553` | `m03` RC `ab1-1da169be7f27` |
| 30° approach, 16 | `a01` RC `ab1-95c50b5e99c1` | `a02` RR `ab1-339a86d4b795` | `a03` CR `ab1-c3d121d0c1f8` |
| Stationary, 8 | `s01` RC `ab1-44221436f8df` | `s02` RR `ab1-0475531fb29a` | `s03` CR `ab1-de7859446d21` |
| Live unwrapped | `w01` CR `ab1-cded1fda4902` | `w02` RR `ab1-383c7735c441` | `w03` RC `ab1-31e5e22d6504` |
| Live observed | `v01` RC `ab1-21009332ebbd` | `v02` RR `ab1-ec1e60248f8d` | `v03` CR `ab1-99c87ef6d308` |
| Detour | `d01` RC `ab1-6e0e2d6051fd` | `d02` RR `ab1-9ea3df48a460` | `d03` CR `ab1-45228d7c0f4b` |
| Late orders | `g01` CR `ab1-fea3d13c90b9` | `g02` RR `ab1-43d0fc132aa0` | `g03` RC `ab1-697f0073eb0b` |

Calibration was one pair and one requested worker each, successively plain, buffer, steady, trace, still and CPU-limited plain. The live, detour and launch commands use the counts in the section above. The launch comparison put the three interventions in each fresh mission. Keep comparisons and A/A separate even when the command lines differ only by SHA. The actual invocation order was

```text
cal01 h01 h02 h03 cal02 cal03 cal04 cal05 h04 h05 h06
b01 l01 q01 h07 m01 b02 q02 l02 h08 m02 q03 l03 b03 h09 m03
cal06 h10 f01 t01 n01 h11 f02 t02 n02 h12 f03 t03 n03
u01 u02 u03 p01 p02 p03 a01 a02 a03 s01 s02 s03
w01 w02 w03 v01 v02 v03 d01 d02 d03 g01 g02 g03
```

In the retained archive, `cells.json` and each `spec.json` record the intended and executed combinations. `analysis/<panel>/` has the whole-run reviews and worker metadata. For controlled cases use `attempts.csv` including missing observations and `pairs.csv` for the sampling unit. In the trace, `stages.csv` records the first occurrence of each phase. Use its frame and mission time to order the events. The native issue can follow an opening stride and precede a later snap. For live encounters, `analysis/game/aix.csv` contains individual observed requests. Keep deaths, cutoffs and repeated subjects. The archive also contains the clean replay checkout, exact staged mission trees and independent recalculation scripts.
