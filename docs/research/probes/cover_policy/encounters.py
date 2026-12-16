"""Keep unprompted encounter confirmations and their order separate from discovery."""
import argparse
from collections import defaultdict
import csv
from pathlib import Path

from audit import check
from read import dump


def collect(tables):
    def rows(kind):
        with (tables / (kind + ".csv")).open() as f:
            yield from csv.DictReader(f)

    names = {r["run"]: r for r in rows("ledger")}
    pairs = defaultdict(dict)
    for r in rows("groups"):
        if r["bench"] not in ("bench_return","bench_pressure") or r["scenario"] != "encounter":
            continue
        k = r["run"], r["worker"], r["rep"], r["side"]
        lane = int(r["trial"])
        check(lane not in pairs[k], k, lane)
        pairs[k][lane] = r
    result = []
    for (run, worker, rep, side), groups in sorted(pairs.items()):
        record = names[run]
        other = pairs.get((run,worker,rep,"head" if side=="base" else "base"), {})
        check(sorted(groups) == sorted(other) == list(range(9)), run, worker, rep, "encounter lanes")
        label = record["label"]
        phase = ("confirmation" if label.startswith("confirm_live_") else
                 "recent" if label.startswith("direct_") else
                 "discovery" if label.startswith(("wave_", "closeup_")) else "earlier")
        detailed = groups[0]["bench"] == "bench_pressure"
        joint = "bothOK" if detailed else "bothOrder"
        row = dict(run=run, label=label, phase=phase, detail=int(detailed), worker=worker, rep=rep, side=side,
                   build=groups[0]["build"], base=record["base"], head=record["head"], n=len(groups))
        for field, metric in (("leaders","strict" if detailed else "leader"),
                              ("partners","pStrict" if detailed else "partner"),
                              ("obedient","groupOK"), ("joint",joint), ("changedToReplay","flip")):
            row[field] = sum(int(g[metric]) for g in groups.values())
            row[field+"Delta"] = row[field] - sum(int(g[metric]) for g in other.values())
        row["gains"] = sum(groups[i][joint] == "1" and other[i][joint] == "0" for i in groups)
        row["losses"] = sum(groups[i][joint] == "0" and other[i][joint] == "1" for i in groups)
        check(row["gains"] - row["losses"] == row["jointDelta"], row, "gains")
        result.append(row)
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tables", type=Path)
    args = parser.parse_args()
    result = collect(args.tables)
    dump(args.tables / "encounters.csv", result)
    print(len(result) // 2, "independent pairs of unprompted missions")
