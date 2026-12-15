# Animation queue probe

[Findings](../../animation_queue.md) · [Original group confirmation](../cover_freeze/confirmation/README.md)

Use the existing [seeded Linux test environment](../../../../.agents/skills/bcombat-testing/SKILL.md) and a full local history containing `5354485`, `7ac4152` and `8098148`. Start at the research branch root. These commands assume a **fresh** output directory. For another attempt use a new subdirectory under `tmp/animation_queue_research/`. Preserve failed missions separately. Never overwrite a log.

```sh
set -e
aq="$PWD/docs/research/probes/animation_queue"
out="$PWD/tmp/animation_queue_research"
mkdir -p "$out/hemtt-data"
git clone --no-hardlinks --no-checkout --quiet . "$out/baseline"
git -C "$out/baseline" checkout --detach 5354485a49bb023f5f463afc5d61984abb235bfb
git archive 80981489783ef70dcf991b51c2dc90b2c79fa459 docs/research/probes/cover_freeze | tar -x -C "$out/baseline"
cd "$out/baseline"
export XDG_DATA_HOME="$out/hemtt-data" BCOMBAT_RESEARCH_ENGINE=2.22.154089
p=docs/research/probes/cover_freeze
hemtt check && hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 -B "$p/test_readout.py"

python3 -B "$aq/experiment.py" "$out" calibrate
python3 -B "$aq/experiment.py" "$out" reference 2
python3 -B "$aq/experiment.py" "$out" observe 2 4

python3 -B "$p/../records.py" --check-engine "$out"/calibration.rpt "$out"/reference/*.rpt "$out"/observe/*.rpt
python3 -B "$aq/readout.py" "$out" > "$out/lanes.csv" 2> "$out/calibration.txt"
python3 -B "$aq/readout.py" "$out" --trace 2 4 > "$out/02-4.jsonl"
python3 -B "$aq/readout.py" "$out" --trace 2 8 > "$out/02-8.jsonl"
```

The separate clone keeps build products beside the logs. Keep this probe in the research tree and run its Python files **from the pinned clone**, with assertions enabled. The driver imports the archived [confirmation replay](../cover_freeze/confirmation/replay.py) and supplies absolute output paths. Calibration uses the historical runner without addons. The group runs use its candidate builder with gameplay pinned by the confirmation replay. The older launcher's default candidate is different. Each invocation uses one worker, fresh servers, no pulls, isolated networking and the seed mounted read-only. Review diagnostics as well as the verdict. A Python exception or fixture rejection requires inspection.

## Read the outputs

- [Calibration](probe.sqf) samples three local controls for nine seconds. The command records include the immediate queue after each call. `calibration.txt` shows changes of state or queue relative to command time. The RPT retains all frames.
- [The driver](experiment.py) runs the unchanged reference first when invoked as above. Observation adds [one frame handler](frames.sqf) and two hooks in disposable copies of the group mission. It buffers the extra rows through the measurement window. The original stimulus and 10 Hz reader stay on their original clock. No production function is rewritten.
- [The reader](readout.py) calls the historical reader and checks observer counts, frame continuity, locality, callback agreement and dispatch counts. Use `moveStand` in the CSV for the group criterion. The historical replay's console summary prints `stand2`, which starts at contact. See [original measures](../cover_freeze/README.md#reading-the-evidence). Blanks denote unobserved or inapplicable values. A soldier's timeout is an outcome.
- For a qualified pause, the reader finds the frame nearest its midpoint and follows contiguous speed ≤0.5 m/s on an owned non-hop MOVE in both directions. `slow` begins this interval. `resume` is the first faster frame on that move, `step` its horizontal displacement from the preceding frame. Check `drift` during the interval, `edge` for censoring and the actual owner history for changes. `primary` counts frames with any primary entry. `gaitQueued` and `firstPending` use the four observed upright gait prefixes. `firstActive` uses the same test on the current animation while still slow. `path` uses the first callback at or after the owner's moving record (1 ms tolerance). `lastPath` uses the last callback within the slow interval.
- `--trace ROTATION ARM` interleaves raw frame, callback, dispatch and cover owner rows, prefixing each JSON array with seconds from contact. Arm is the zero-based assignment, independent of site. The remaining fields are as recorded in the RPT. Equal times do not establish order. The engine can expose different mission times to a callback and an observer with the same frame number.

| Row | Fields after tag and arm |
| --- | --- |
| `aq` | Mission time, frame, relative ATL position, speed (m/s), heading (degrees), command, unit state, full expected destination, animation, both queues, full moves info, gesture, stance, knowledge scalar, hop, local, relative live cover goal, relative expected point |
| `dispatch` | Entry and return [time, frame] around the original travel call, returned command type, relative goal, current command and knowledge on return |
| `route` | Time, frame, point count, final point relative to the start. Compare horizontal components only. |
| `event` | Original owner log key and record, including request, movement and outcome |

Raw group `sample` times already start at contact. Subtract `clock[1]` from absolute event times. Keep the original RPT for recognition, partner knowledge, exposure and all callbacks, including events during setup. The fixed 14 m fixture reference and the chosen point differ. Use the live cover goal when measuring travel.
