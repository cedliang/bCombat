"""`run_tests.py ab` with a log-only observer in every worker mission. Nothing in the mission folder changes.

    python3 probe_ab.py observer.sqf|paths.sqf ab <the usual options of ab>

The observer goes in through the generated manifest file, like the frame observer of --step-trace. Its lines are in the
worker logs. The run's manifest does not know about it, so never use such a run as a reference for a stock one.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[3] / "tools"))
import run_tests as harness  # noqa: E402

observer = (HERE / sys.argv[1]).read_bytes()
plain = harness.frame_overrides


def with_observer(*args, **kwargs):
    files = plain(*args, **kwargs)
    files["test_manifest.sqf"] = b'call compile preprocessFileLineNumbers "log_only_observer.sqf";\n' + files["test_manifest.sqf"]
    files["log_only_observer.sqf"] = observer
    return files


harness.frame_overrides = with_observer
sys.exit(harness.main(sys.argv[2:]))
