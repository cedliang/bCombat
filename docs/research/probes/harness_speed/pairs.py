"""Paired summary of A/B run directories: per worker pair (rep), mean of each metric over a scenario's trials,
head minus base. Usage: pairs.py SCENARIO METRIC[,METRIC] RUN_DIR... (pools the given runs as one sample)."""
import csv, json, re, sys, statistics as st
from pathlib import Path

def load(run, scenario):
    rows = [r for r in csv.DictReader(open(Path(run) / "rows.csv")) if r["scenario"] == scenario]
    return rows

def perf(run):
    m = json.load(open(Path(run) / "manifest.json"))["metadata"]
    return m.get("frame"), m.get("frame_observed")

def main():
    scenario, metrics, runs = sys.argv[1], sys.argv[2].split(","), sys.argv[3:]
    for metric in metrics:
        diffs, bases, heads = [], [], []
        for run in runs:
            rows = load(run, scenario)
            by = {}
            for r in rows:
                v = r.get(metric, "")
                try:
                    v = float(v)
                except ValueError:
                    continue
                by.setdefault((r["rep"], r["build"]), []).append(v)
            for rep in sorted({k[0] for k in by}, key=int):
                if (rep, "base") in by and (rep, "head") in by:
                    b, h = st.mean(by[(rep, "base")]), st.mean(by[(rep, "head")])
                    bases.append(b); heads.append(h); diffs.append(h - b)
        if not diffs:
            print(metric, "no pairs"); continue
        n = len(diffs)
        sd = st.stdev(diffs) if n > 1 else float("nan")
        pos = sum(d > 0 for d in diffs); neg = sum(d < 0 for d in diffs)
        print(f"{metric:9} n={n:2} base {st.mean(bases):.3f} head {st.mean(heads):.3f} diff {st.mean(diffs):+.3f} "
              f"(sd {sd:.3f}, range {min(diffs):+.3f}..{max(diffs):+.3f}, -/+ {neg}/{pos})")
    for run in runs:
        f, o = perf(run)
        print(Path(run).name, f, {k: (v.get("fps"), v.get("steps", {}).get("p95_max"), v.get("steps", {}).get("max")) for k, v in (o or {}).items()})

if __name__ == "__main__":
    main()
