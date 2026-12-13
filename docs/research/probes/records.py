"""Read complete research logs. Never count a failed mission as a successful trial."""
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "tools"))
from run_tests import parse_rpt_log


def read(path):
    lines = Path(path).read_text().splitlines()
    verdict = parse_rpt_log(lines)
    if not verdict.is_success() or verdict.passed != ["test_probe"] or verdict.skipped:
        raise ValueError(f"{path}: invalid mission {verdict}")
    rows = [json.loads(line.split("[BCR] ", 1)[1]) for line in lines if "[BCR] " in line]
    meta = json.loads(lines[0])
    if len([r for r in rows if r[0] == "setup"]) != 1 or rows[0][1:5] != meta["params"][:4]:
        raise ValueError(f"{path}: setup mismatch")
    return meta, rows
