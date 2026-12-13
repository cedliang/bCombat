"""Read complete research logs. Never count a failed mission as a successful trial."""
from collections import Counter
import json
from pathlib import Path
import re
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "tools"))
from run_tests import parse_rpt_log


def read(path):
    lines = Path(path).read_text().splitlines()
    verdict = parse_rpt_log(lines)
    summary = (verdict.reported_total, verdict.reported_passed, verdict.reported_failed, verdict.reported_skipped)
    if (not verdict.suite_started or not verdict.is_success() or verdict.passed != ["test_probe"]
            or verdict.skipped or summary != (1, 1, 0, 0)):
        raise ValueError(f"{path}: invalid mission {verdict}")
    rows = [json.loads(line.split("[BCR] ", 1)[1]) for line in lines if "[BCR] " in line]
    meta = json.loads(lines[0])
    params = meta["params"]
    loaded = params[0] != "native"
    if (sum(r[0] == "setup" for r in rows) != 1 or rows[0][0] != "setup"
            or rows[0][1:7] != [*params[:4], 2, params[4]] or rows[0][8:11] != [loaded] * 3):
        raise ValueError(f"{path}: setup mismatch")
    return meta, rows


def diagnostics(paths):
    """Show distinct messages for manual review, including stock startup noise."""
    pattern = re.compile(
        r"warn|error|missing|failed|not found|not supported|exception|cannot|undefined"
        r"|invalid|update is ignored|denied|could not|out of range|overflow|mismatch|does not exist",
        re.I,
    )
    messages = Counter()
    for path in paths:
        for raw in Path(path).read_text().splitlines():
            if "[BCR] " in raw or "[BCOMBAT_TEST]" in raw or "[BCOMBAT_BENCH]" in raw:
                continue
            if pattern.search(raw) or "[BCR CONFIG]" in raw:
                message = re.sub(r"^\s*\d+:\d+:\d+ ", "", raw).strip()
                messages[message] += 1
    return messages


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit("Usage: python3 records.py LOG [LOG ...]")
    for message, count in diagnostics(sys.argv[1:]).most_common():
        print(count, message)
