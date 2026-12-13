"""First check the ordinary release benchmark on the same idle host."""
from collections import defaultdict
import csv
from hashlib import sha256
import json
from pathlib import Path
from statistics import mean
import sys

from measure import quiet, ledger
from reliability.check import TEST_OUT_DIR, BENCH, verify, parse_bench_rows

SCENES = ("runner_20m_pass", "sheltered_burst", "sheltered_fight_burst")


def check(path):
    a, b = ledger(Path(path))
    assert a["run"] == b["run"] and a["mission"] == b["mission"]
    folder = TEST_OUT_DIR / "ab" / a["run"]
    pbo, = folder.glob("*.pbo")
    assert sha256(pbo.read_bytes()).hexdigest() == a["mission"]
    assert json.loads((folder / "plan.json").read_text()) == [{BENCH + "/" + s: 1 for s in SCENES}]
    assert (folder / "report.md").read_text().count("`527e4d9` (527e4d9 Release v1.25)") == 2
    with (folder / "rows.csv").open() as stream:
        exported = list(csv.DictReader(stream))
    assert len(exported) == 24
    for role, obs in (("base",a), ("head",b)):
        quiet(obs)
        assert obs["label"] == role + "-s1" and obs["passed"] == obs["tests"] == [BENCH]
        text, status = verify(folder / (role + "-s1.log"))
        assert status.is_success() and status.passed == [BENCH] and "[BCRA]" not in text
        raw = parse_bench_rows(text.splitlines())
        assert [(r["scenario"],int(r["trial"])) for r in raw] == [(s,i) for s in SCENES for i in range(4)]
        table = [r for r in exported if r["build"] == role]
        assert len(table) == 12
        by_name = defaultdict(list)
        for r, original in zip(table, raw):
            assert {k:v for k,v in r.items() if v} == dict(original, build=role, rep="1")
            by_name[r["scenario"]].append(r)
        for name, rows in by_name.items():
            if name == SCENES[0]:
                print(obs["worker"], name, "moved", [r["moved"] for r in rows],
                      "covered", [r["coverTask"] for r in rows], "protected", [r["protected"] for r in rows])
                continue
            assert all(r["protected"] == "1" and float(r["exposedFrac"]) == 0 for r in rows)
            calls = sum(int(r["calls"]) for r in rows)
            assert calls > 0
            print(obs["worker"], name, "n", calls,
                  "ms/call", round(sum(float(r["meanMs"])*int(r["calls"]) for r in rows)/calls,4),
                  "mean calls to pool, evaluation, fight, engagement",
                  *(mean(int(r[k]) for r in rows) for k in
                    ("collections","rankings","fightRankings","engagementChecks")))


if __name__ == "__main__":
    if not __debug__ or len(sys.argv) < 2:
        sys.exit("Use python3 stock.py LEDGER.jsonl ... with assertions enabled.")
    for name in sys.argv[1:]:
        check(name)
