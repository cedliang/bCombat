"""Validate serial v1.25 A/A pairs and isolated attack-cover test logs before analysis."""
import csv
from datetime import datetime
from hashlib import sha256
import json
from pathlib import Path
import re
from statistics import mean
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from records import diagnostics
from run_tests import TEST_OUT_DIR, parse_rpt_log, parse_bench_rows

BASE = "527e4d969801b751566ffc311f150317ab97b534"
BENCH = "bench_evasive_cover"
TEST = "test_attack_cover"
LIVE = "live_duel_40m"
ORDER = "ordered_move_past_shelter_pass"
SCENARIOS = (LIVE, ORDER)


def ledger(path):
    data = [json.loads(line) for line in path.read_text().splitlines()]
    for x in data:
        assert x["baseline"] == BASE and not x["hc"] and not x["timed_out"] and not x["errors"], x
        assert x["worker"].startswith("bcombat-test-" + x["run"])
        assert x["elapsed"] > x["boot"] > 0 and x["samples"] > 0
        assert x["max_slots"] == 1, f"Review possible contention before including {path}"
    for x, y in zip(data, data[1:]):
        assert datetime.fromisoformat(x["end"]) <= datetime.fromisoformat(y["start"])
    return data


def verify(path, total=1):
    text = path.read_text()
    assert "Arma 3 Console version 2.22.154089 x64" in text
    assert text.count("VERSIONING:cba=3.20.0.261124") >= 1
    assert "[bcombat] role=DEDICATED version=1.25 config=CBA enable=true" in text
    assert text.count("[BCOMBAT_TEST] INFO bcombat_init_done=true hc1_connected=false") == 1
    assert text.count("[BCOMBAT_TEST] SUITE_START") == text.count("[BCOMBAT_TEST] SUITE_DONE") == 1
    report = parse_rpt_log(text.splitlines())
    assert report.suite_started and report.suite_done and not report.script_errors, path
    assert report.reported_total == total and report.reported_skipped == 0 and not report.skipped
    # The remaining messages still require review, including text after SUITE_DONE.
    return text, report


def test_result(path):
    """A failed assertion is a result, not a replacement opportunity."""
    prior = ["test_suppression_fsm"] if path.stem.startswith("post") else []
    text, result = verify(path, 1 + len(prior))
    if path.stem.startswith(("test", "post")):
        assert "[BCRL]" not in text, "keep leg observations separate"
    assert (result.passed == prior + [TEST] and not result.failed) or (
        result.passed == prior and len(result.failed) == 1 and result.failed[0].startswith(TEST + ":"))
    assert (len(result.passed), len(result.failed)) == (result.reported_passed, result.reported_failed)
    sidecar = path.with_suffix(".jsonl")
    obs = {}
    if sidecar.is_file():
        obs, = ledger(sidecar)
        assert obs["tests"] == prior + [TEST] and obs["passed"] == result.passed and obs["failed"] == result.failed
    if prior:
        marker = "[BCOMBAT_TEST] PASS " + prior[0]
        assert text.index(marker) < text.index(" " + TEST, text.index("[BCOMBAT_TEST] SUITE_START"))
    begin = "PASS test_suppression_fsm" if prior else "SUITE_START"
    start, done = [int(h)*3600 + int(m)*60 + int(s) for h, m, s in re.findall(
        rf'^(\d+):(\d+):(\d+) "\[BCOMBAT_TEST\] (?:{begin}|SUITE_DONE)', text, re.M)]
    return dict(tag=path.stem, result="pass" if result.is_success() else "fail",
                details=result.failed, elapsed=(done-start) % 86400,
                drag="INFO K1 the engine attack dragged" in text, worker=obs)


def pair(path, scenarios=SCENARIOS, root=TEST_OUT_DIR / "ab"):
    """Check identity, order, coverage and values against RPTs and the exported rows."""
    base, head = ledger(path)
    assert base["run"] == head["run"] and base["mission"] == head["mission"]
    folder = root / base["run"]
    pbo, = folder.glob("*.pbo")
    assert sha256(pbo.read_bytes()).hexdigest() == base["mission"]
    manifest = json.loads((folder / "plan.json").read_text())
    assert manifest == [{BENCH + "/" + key: 1 for key in scenarios}]
    report = (folder / "report.md").read_text()
    assert report.count("Run health: every container finished") == 1
    assert report.count("`527e4d9` (527e4d9 Release v1.25)") == 2
    with (folder / "rows.csv").open() as stream:
        exported = list(csv.DictReader(stream))
    assert len(exported) == 8 * len(scenarios)
    runs = []
    for obs, role in zip((base, head), ("base", "head")):
        assert obs["label"] == role + "-s1" and obs["tests"] == obs["passed"] == [BENCH]
        log = folder / (obs["label"] + ".log")
        text, result = verify(log)
        assert result.is_success() and result.passed == [BENCH] and result.reported_passed == 1
        if path.stem.startswith(("pair", "solo")):
            assert "[BCRA]" not in text, "separate observed runs from the stock sample"
        if LIVE in scenarios:
            isolation = f"trial isolation {BENCH} {LIVE} hearing=0 assignedTarget=0 suppressed=0 hit=0"
            assert text.count(isolation) == 1, log
        raw = parse_bench_rows(text.splitlines())
        assert [(r["bench"], r["scenario"], r["trial"]) for r in raw] == [
            (BENCH, s, str(i)) for s in scenarios for i in range(4)]
        rows = [r for r in exported if r["build"] == role]
        assert len(rows) == len(raw)
        for r, q in zip(rows, raw):
            assert {k: v for k, v in r.items() if v} == dict(q, build=role, rep="1")
            for metric in ("coverTask", "fireTask", "endExposed", "protected"):
                assert r[metric] in ("0", "1")
            assert (r["tProtected"] == "na") == (r["protected"] == "0")
            assert all(0 <= float(r[key]) <= 1 for key in ["exposedFrac", "proneFrac"])
            if r["scenario"] == ORDER:
                assert r["reachedOrder"] in ("0", "1")
            else:
                assert all(int(r[key]) >= 0 for key in ("shotsSubject", "shotsShooter"))
                assert 0 <= float(r["maxIdleS"]) <= float(r["idleS"]) <= 30.1
        runs.append(dict(worker=obs, log=log, rows=raw, tag=path.stem))
    return runs


def describe(path):
    if path.suffix == ".rpt":
        result = test_result(path)
        print(path.stem, result["result"], result["elapsed"], result["drag"], str(result["details"])[:400])
        return [path]
    scenarios = SCENARIOS
    if path.stem.startswith("solo"):
        scenarios = (ORDER,)
    elif path.stem.startswith("live"):
        scenarios = (LIVE,)
    runs = pair(path, scenarios)
    for r in runs:
        obs = r["worker"]
        live = [int(x["shotsSubject"]) for x in r["rows"] if x["scenario"] == LIVE]
        order = [int(x["reachedOrder"]) for x in r["rows"] if x["scenario"] == ORDER]
        print(path.stem, obs["worker"], round(obs["elapsed"], 1), live, mean(live) if live else "-", order)
    return [r["log"] for r in runs]


if __name__ == "__main__":
    if not __debug__ or len(sys.argv) < 2:
        sys.exit("Use python3 check.py TEST.rpt PAIR.jsonl ... with assertions enabled.")
    logs = [p for name in sys.argv[1:] for p in describe(Path(name))]
    for message, n in diagnostics(logs).most_common():
        print(n, message)
