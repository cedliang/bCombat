"""Run the 24 against 24 scenes with count.sqf in them. Arguments are passed on to `run_tests.py ab`.

    python3 docs/research/probes/finished_order/run.py --repeat 3 --randomize-order --order-seed 26121 -j auto

Both sides of the A/B run are the same build. The mission source is read from a
copy, so nothing under tools/ is changed. It queues itself like any run.
"""
from pathlib import Path
import shutil
import sys
import tempfile

SCENES = ("broken_ground", "village", "waypointless_shift", "route_edit")
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[3] / "tools"))
import run_tests as harness  # noqa: E402


def main():
    args = sys.argv[1:]
    with tempfile.TemporaryDirectory(prefix="bcombat-finished-order-") as temp:
        mission = Path(temp) / harness.MISSION_SRC_DIR.name
        shutil.copytree(harness.MISSION_SRC_DIR, mission)
        shutil.copy(HERE / "count.sqf", mission / "bench")
        bench = mission / "bench" / "bench_teamfight.sqf"
        text = bench.read_text()
        for anchor, extra in (
            ('call compile preprocessFileLineNumbers "bench\\teamfight_layouts.sqf";\n',
             'call compile preprocessFileLineNumbers "bench\\count.sqf";\n'),
            ("	if !([_name] call BCB_runScenario) then { continue; };\n", "	FO_scene = _name;\n"),
        ):
            if text.count(anchor) != 1:
                raise SystemExit(f"bench_teamfight.sqf no longer has the line {anchor!r}")
            text = text.replace(anchor, anchor + extra)
        bench.write_text(text)
        harness.MISSION_SRC_DIR = mission
        sys.argv = ["run_tests.py", "ab", "--base", ".", "--head", ".", "-k", "bench_teamfight", *args]
        if "--scenario" not in args:
            sys.argv += ["--scenario", ",".join(f"={scene}_24v24_{side}" for scene in SCENES for side in "we")]
        return harness.main()


if __name__ == "__main__":
    sys.exit(main())
