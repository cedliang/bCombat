# Formation path replay

[Results and limits](../../formation_path.md) · [Historical confirmation](../cover_freeze/confirmation/README.md)

Use the existing [seeded Stable Linux environment](../../../../.agents/skills/bcombat-testing/SKILL.md). Start at this research branch root with full local history. Use a fresh output directory for each series. The scripts never replace an RPT. Keep rejected missions separately and retry the same assignment if needed.

```sh
set -e
fp="$PWD/docs/research/probes/formation_path"
out="$PWD/tmp/formation_path_investigation"
p=docs/research/probes/cover_freeze
mkdir -p "$out/hemtt-data"
git clone --no-hardlinks --no-checkout --quiet . "$out/baseline"
git -C "$out/baseline" checkout --detach 5354485a49bb023f5f463afc5d61984abb235bfb
git archive 534dd9350a094210e008f0d98b8a8fd91cb16609 "$p" | tar -x -C "$out/baseline"
cd "$out/baseline"
export XDG_DATA_HOME="$out/hemtt-data" BCOMBAT_RESEARCH_ENGINE=2.22.154089
hemtt check && hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 -B "$p/test_readout.py"

python3 -B "$fp/experiment.py" "$out" 2 base
python3 -B "$fp/experiment.py" "$out" 2 west east
python3 -B "$fp/experiment.py" "$out" 4 east west base
# Separate timing control
python3 -B "$fp/experiment.py" "$out" 4 late

python3 -B "$p/../records.py" --check-engine "$out"/*/*.rpt
python3 -B "$fp/analyze.py" "$out"
python3 -B "$fp/plot.py" "$out"
```

Keep the Python scripts in the research tree and run them **from the pinned clone** with assertions enabled. [The driver](experiment.py) imports the archived [replay](../cover_freeze/confirmation/replay.py), using absolute output paths and the original candidate builder for gameplay at `7ac4152`. Each panel gets a fresh server, one worker, no pulls, isolated networking and a read-only seed. Check the diagnostics as well as the fixture verdict. The 10 Hz stimulus, setup screens, hearing controls, separation, sweep, original observer and [historical reader](../cover_freeze/summarize.py) stay intact.

## What changes

[The observer](history.sqf) runs in generated mission copies. It records the subject group's creation in a copy of the spawn helper. It attaches to the subject immediately after the helper returns, before the speed hold, partner spawn and leader selection. Events inside creation before attachment are inaccessible. No animation instrumentation is loaded.

Only arms 6–8 change partner placement, relative to the lane start. `base` uses [0,−8], `west` uses [−3,−7.4162], `east` uses [3,−7.4162]. These labels refer to the leader. Every approach runs west. Arms 0–2 are solos and 3–5 leaders with the original partner. In the **separate** `late` mission all placement is original. Only arms 6–8 sleep 0.75 s once in the mission wrapper before the first native travel call. The task deadline, stimulus and native AI continue. This is a diagnostic window only. Do not pool it with the placement series.

## Outputs

[The reader](analyze.py) writes `lanes.csv` and a JSONL trace per rotation and arm next to each RPT. [The plot](plot.py) generates `paths.svg` for arm 8 of the three regular rotation 4 runs, using only Python's standard library. The plotted wall is the reported geometry bounding box rotated 90°. The plot ends at the first hold, arrival or abandonment. It does not show later movement after release.

- JSONL rows preserve append order. `t` is seconds from the fixture clock, `frame` the engine frame number. Do not sort ties. An event and a scheduled read can have different times even in the same frame. `fpGroup` in the RPT records the preceding group creation. Owner times, path events, partner knowledge and screening remain in the original RPT. The original `sample` times already start at contact. Subtract `clock[1]` from absolute times elsewhere.
- `pos`, `peer`, `dest`, `slot`, `goal` and path coordinates use the original lane origin. Use XY in metres. The callback height and ATL height can differ. `dest` is the expected destination, including sentinel values. `slot` is the formation position. `goal` holds the moving owner's target. `leader`, `parent` and `form` encode group leader, formationLeader and formLeader as 0 for self or 1 for partner once paired.
- `extra` on `path` holds all reported points. `selected` records the proposed destination before the cover admission checks. `owner` gives phase and outcome. `enter` and `return` bracket the original travel function. `return` includes its result and requested point. Use `CommandChanged` and the actual owner log for comparison. The reader checks every in-window path against the original callback count and endpoint distance. It rejects ambiguous callbacks inside the call bracket.
- `preEnd` uses the last path before the hold was lifted. `interim` gives endpoints between that release and call entry. `endpoint` uses the first callback after return. `preCornerError` and `cornerError` take each interior path vertex's nearest horizontal distance to a sampled position during the first native leg, then report the largest. This ignores visit order. Blanks include absent paths or no interior vertices.
- `moveStand`, `chosen10`, `chosenStay` and `chosenEnd` retain the [original measures](../cover_freeze/README.md#reading-the-evidence). The replay's console line prints `stand2`, a different clock. `physical` checks the longest completed slow interval following speed above 0.5 m/s on the first owned non-hop MOVE, through faster movement or handoff. It requires at least two seconds at ≤0.5 m/s and no more than 0.4 m horizontal drift. `toEnd` and `left` measure from its start to the first endpoint and goal. `resume` requires motion on that leg. A timeout ends observation of the leg and can censor a longer stop.
