"""Reject wrong builds, incomplete runs, invalid controls, and malformed rows."""
import json
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from records import expected_engine, parse_rpt_log, verify_engine

BASE = "e98f9f6af9529748967afd24addce7d7419d985a"
EXPECTED_PBO = "11c2aa2e07a97ce0d05c8f4e567b1acaf8f60a658caefb018ac568f403e35ec1"
EXPECTED_CBA = "[3,20,0,261124]"
EXPECTED_MOD = "1.26"
EXPECTED_FSM = r"x\bcombat\addons\main\fsm\danger.fsm"


def read(path):
    path = Path(path)
    text = path.read_text()
    lines = text.splitlines()
    if not lines:
        raise ValueError(f"{path}: empty log")
    meta = json.loads(lines[0])
    verdict = parse_rpt_log(lines)
    counts = (
        verdict.reported_total,
        verdict.reported_passed,
        verdict.reported_failed,
        verdict.reported_skipped,
    )
    if (
        meta.get("timeout")
        or not verdict.suite_started
        or not verdict.is_success()
        or verdict.passed != ["test_probe"]
        or counts != (1, 1, 0, 0)
    ):
        raise ValueError(f"{path}: invalid mission verdict {verdict}")
    if (
        meta.get("topic") != "contact_opportunities"
        or meta.get("baseline") != BASE
        or meta.get("expected_engine") != expected_engine()
        or meta.get("pbo") != EXPECTED_PBO
    ):
        raise ValueError(f"{path}: unexpected metadata {meta}")

    verify_engine(text)
    configs = [s.split("[BCR CONFIG] ", 1)[1] for s in lines if "[BCR CONFIG] " in s]
    if len(configs) != 1:
        raise ValueError(f"{path}: expected 1 [BCR CONFIG], saw {len(configs)}")
    product, fsm, cba, mod = configs[0].split(" | ")
    major, minor, build = expected_engine().split(".")
    expected_prefix = ["Arma 3", "Arma3", int(major + minor), int(build), "Stable", True, "Linux", "x64"]
    if json.loads(product)[:8] != expected_prefix:
        raise ValueError(f"{path}: unexpected productVersion {product}")
    if (fsm, cba, mod.strip()) != (EXPECTED_FSM, EXPECTED_CBA, EXPECTED_MOD):
        raise ValueError(f"{path}: unexpected addon config {configs[0]}")

    bcr_lines = [line for line in lines if "[BCR] " in line]
    for line in bcr_lines:
        size = len(line.encode("utf-8"))
        if size >= 1020:
            raise ValueError(f"{path}: [BCR] line near/at 1023-byte diag_log truncation limit ({size} bytes)")
    rows = [json.loads(line.split("[BCR] ", 1)[1]) for line in bcr_lines]
    if len(rows) < 5:
        raise ValueError(f"{path}: too few [BCR] rows ({len(rows)})")
    if rows[0][0] != "setup" or rows[1][0] != "roster":
        raise ValueError(f"{path}: missing setup/roster header rows")
    if rows[0][1:4] != [meta["scene"], meta["obs"], meta["cycle"]] or rows[0][6] != meta["hc"]:
        raise ValueError(f"{path}: setup does not match header")
    if rows[-1] != ["end", meta["scene"]]:
        raise ValueError(f"{path}: missing end marker, saw {rows[-1]}")
    if rows[-2] != ["rows", len(rows) - 2]:
        raise ValueError(f"{path}: row count mismatch {rows[-2]} vs {len(rows) - 2}")

    # Verify stock roster cleared cleanly (no unexpected ambient units).
    roster = rows[1][1]
    for unit in roster:
        if (
            unit[1] != "B_Soldier_F"
            or unit[3:] != [False, True]
            or sum((p - 1011) ** 2 for p in unit[2][:2]) > 144
        ):
            raise ValueError(f"{path}: unexpected stock unit {unit}")

    # Quiet server runs deliberately install no wrapper and report no counter.
    fallback_rows = [r for r in rows if r[0] == "fallback"]
    quiet = meta["obs"] == "quiet" and not meta["hc"]
    if fallback_rows != ([] if quiet else [["fallback", 0, 0]]):
        raise ValueError(f"{path}: unexpected fallback evidence {fallback_rows}")

    return meta, rows
