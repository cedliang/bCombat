"""Read complete research logs. Never count a failed mission as a successful trial."""
from collections import Counter
import json
import os
from pathlib import Path
import re
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "tools"))
from run_tests import parse_rpt_log


def expected_engine():
    expected = os.environ.get("BCOMBAT_RESEARCH_ENGINE", "2.22.154089")
    if not re.fullmatch(r"[1-9][0-9]*\.[0-9]{2}\.[1-9][0-9]*", expected):
        raise ValueError(f"Invalid BCOMBAT_RESEARCH_ENGINE={expected!r}, expected e.g. 2.22.154089")
    return expected


def verify_engine(text, *, loaded=None):
    """Match the explicit comparison build. Stock suite logs only have the console banner."""
    expected = expected_engine()
    banners = set(re.findall(r"Arma 3 Console version (\S+) x64\b", text))
    if banners != {expected}:
        raise ValueError(f"Expected Arma 3 {expected} x64, saw {sorted(banners)}")
    if loaded is None:
        return
    major, minor, build = expected.split(".")
    prefix = ["Arma 3", "Arma3", int(major + minor), int(build), "Stable", loaded, "Linux", "x64"]
    configs = re.findall(r"\[BCR CONFIG\] (.*)", text)
    if len(configs) != 1:
        raise ValueError(f"Expected one probe build header, saw {len(configs)}")
    product, fsm, cba, mod = configs[0].split(" | ")
    if json.loads(product)[:8] != prefix:
        raise ValueError(f"Expected {prefix}, saw {product}")
    addons = (r"x\bcombat\addons\main\fsm\danger.fsm", "[3,20,0,261124]", "1.25") if loaded else ("-", "[]", "")
    if (fsm, cba, mod.strip()) != addons:
        raise ValueError(f"Unexpected addon configuration in {configs[0]}")


def read(path):
    text = Path(path).read_text()
    lines = text.splitlines()
    verdict = parse_rpt_log(lines)
    summary = (verdict.reported_total, verdict.reported_passed, verdict.reported_failed, verdict.reported_skipped)
    if (not verdict.suite_started or not verdict.is_success() or verdict.passed != ["test_probe"]
            or verdict.skipped or summary != (1, 1, 0, 0)):
        raise ValueError(f"{path}: invalid mission {verdict}")
    rows = [json.loads(line.split("[BCR] ", 1)[1]) for line in lines if "[BCR] " in line]
    meta = json.loads(lines[0])
    params = meta["params"]
    loaded = params[0] != "native"
    verify_engine(text, loaded=loaded)
    if "expected_engine" in meta and meta["expected_engine"] != expected_engine():
        raise ValueError(f"{path}: recorded engine expectation differs from this comparison")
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
        sys.exit("Usage: python3 records.py [--check-engine] LOG [LOG ...]")
    paths = sys.argv[1:]
    if paths[0] == "--check-engine":
        paths = paths[1:]
        if not paths:
            sys.exit("Supply one or more logs to check.")
        for path in paths:
            text = Path(path).read_text()
            if text.startswith("{") or "[BCR CONFIG]" in text:
                read(path)
            else:
                verify_engine(text)
    for message, count in diagnostics(paths).most_common():
        print(count, message)
