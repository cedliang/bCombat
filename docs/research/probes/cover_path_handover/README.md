# Cover path handover replay

[Findings](../../cover_path_handover.md) · [Formation observer and original field definitions](../formation_path/README.md) · [Group confirmation](../cover_freeze/confirmation/README.md)

Use full local history and the existing [seeded Stable Linux environment](../../../../.agents/skills/bcombat-testing/SKILL.md). Start at the research branch root with a fresh output directory. Keep the new scripts here and invoke them from the historical clone. Keep Python assertions enabled. One worker, fresh offline servers, read-only seed. The launcher refuses existing RPT paths. Set rejected runs aside and retain their logs.

```sh
set -e
out="$PWD/tmp/cover_path_handover"
cpdir="$PWD/docs/research/probes/cover_path_handover"
p=docs/research/probes/cover_freeze
export XDG_DATA_HOME="$out/hemtt-data" BCOMBAT_RESEARCH_ENGINE=2.22.154089
mkdir -p "$XDG_DATA_HOME"
git clone --quiet --no-hardlinks --no-checkout . "$out/baseline"
git -C "$out/baseline" checkout --detach 5354485a49bb023f5f463afc5d61984abb235bfb
git archive b695a58bfd303e8a13cd5cdca9d57dc15d9d72a9 docs/research/probes/cover_freeze docs/research/probes/formation_path | tar -x -C "$out/baseline"
cd "$out/baseline"
git rev-parse HEAD 7ac4152
hemtt check && hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 -B "$p/test_readout.py"

# First check for a three-point path and a physical stop in the original panel.
python3 -B docs/research/probes/formation_path/experiment.py "$out/reference" 4 base
python3 -B "$cpdir/read_study.py" "$out"
cat "$out/reference.csv"

# Direction comparison, original leader
python3 -B "$cpdir/run_study.py" "$out" westward 4 base
python3 -B "$cpdir/run_study.py" "$out" eastward 4 base
python3 -B "$cpdir/run_study.py" "$out" eastward 2 base
python3 -B "$cpdir/run_study.py" "$out" westward 2 base

# Separate ordinary snap observation
python3 -B "$cpdir/run_study.py" "$out" observe 2 west base
python3 -B "$cpdir/run_study.py" "$out" observe 4 base west
python3 -B "$cpdir/read_study.py" "$out"

# Separate feasibility checks after observing exhausted attempts
python3 -B "$cpdir/run_study.py" "$out" dry 2 west
python3 -B "$cpdir/run_study.py" "$out" dry 4 base
python3 -B "$p/../records.py" --check-engine "$out"/*/*/*.rpt
python3 -B "$cpdir/read_study.py" "$out"
python3 -B "$cpdir/plot.py" "$out"
```

[The launcher](run_study.py) imports the archived formation overlay and confirmation replay. It installs a hash-checked copy of the gameplay task only in the generated mission's registry, restoring the original on exit. All panels use VR `detail suddenGroupOn`. Arms 6–8 are subordinates. A path under `westward/base` refers to an order direction. A path under `observe/west` refers to a leader placement.

## Direction

Selection, original claim, hop refusal, task target and reservation all stay west. The order experiment reflects only the X displacement at dispatch about the subject, retaining the original Y and distance. After issue, owner logging and normal speed handling, the diagnostic task sleeps six seconds before polling in **both** directions. No replacement orders are added. Its original deadline continues. Assess the native response only within the confirmed window. Ignore the mirrored task's later verdicts and its inherited west-target metrics.

[The reader](read_study.py) checks the original fixture and frame records and writes a CSV per study plus per-subordinate JSONL beside the RPT. `goal` in the direction CSV is the travel argument. `original` and the frame's `goal` are the accepted cover point. During isolation frame `extra` contains same task, move claim held, actual issued point, MOVE enabled and PATH enabled. The active window ends on the first mismatched command, plan, point, permissions, claim, task, hop, new travel call, owner phase or polling resumption. `activeStart` and `activeLast` bound the retained frames. `minX` and `maxX` are displacements from dispatch. `firstStep` requires 0.8 m horizontal displacement. Coordinates elsewhere are relative to the scene start.

## Final hop

[Instrumentation](instrument.py) adds [buffered reads](snap.sqf) to the ordinary task. All times in the CSVs are seconds from contact unless marked as durations. The RPT retains absolute times for events.

- `polls.csv` includes each normal poll at the snap branch. Poll details contain the existing done flag. The gate row records stalled, recent suppression and slow booleans after delay, distance and retry guards. A try marks passage of the complete gate. Results record refusal, leg count, first-leg heading difference and acceptance. Finish records the hop result, start failure if any and handoff. A fourth try sets the used flag before planning.
- `attempts.csv` joins each try to its result. `left` is the unused numerical allowance even if acceptance ends the search. `corner` is permission to try a bend. A negative leg angle means there was no plan. `samples.csv` keeps the original 10 Hz exposure and state samples. As in the original fixture, `d` measures to the 14 m reference. Use the chosen point or `metres` for goal distance.
- `observe.csv` and `dry.csv` retain the [historical outcomes](../cover_freeze/README.md#reading-the-evidence). `slowAt` starts the longest completed interval at ≤0.5 m/s after movement on the first native leg. `lastMinusSlow` compares the last result with that onset. `screenAtOutcome` and `screenAtRelease` use the first sample at or after the event. Blank means unobserved. `afterReleaseShots` counts subject `BCR_rounds` events at or after release and before the observation cutoff. A blank means no release was recorded. `screenEnd` ignores distance. `chosenEnd` also requires proximity.
- Only the [dry observer](dry.sqf) calls the planner again. One scheduled check after four failed tries requires another live poll, cooldown elapsed, ≥1.5 s since the last 0.4 m progress update, within 8 m, MOVE and ≤0.5 m/s. `feasibility.csv` includes probe time, motion, result and read-only start checks. `valid` checks context before and after, independently of the refusal or pass. No plan is executed. The probe can warm the animation cache and consume script time.
- [Plotting](plot.py) produces standalone `orders.svg` and `attempts.svg` from the completed comparison. Both charts require all six member lanes per condition, while the reader accepts incomplete series for inspection. No external Python packages are needed.
