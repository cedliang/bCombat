"""Paired comparison of bench_covering_fire runs: the mean over a mission's crossings, head against base, per repeat.

    python3 docs/research/probes/unseen_fire/panel.py ROWS.csv [ROWS.csv ...] [--metrics a,b] [--pool]

--pool reads all the files as halves of one comparison. Crossings without contact are left out. Pairs that lack a mission on either side are dropped and counted. Prints, for
each scene and metric, the two means over pairs, the difference, its standard error over the pairs, the difference in
standard errors and how many pairs lie on its side. The last lines count what the safety rule is about.
"""
import csv
import statistics as st
import sys
from collections import defaultdict

METRICS = ("sCover sPoint cShots cNear sShots sPre sNear sFiring eShots eNear hits parts eLevel sLevel exposed took "
           "hidden plain drift").split()


def main():
    args = sys.argv[1:]
    metrics = METRICS
    if "--metrics" in args:
        i = args.index("--metrics")
        metrics = args[i + 1].split(",")
        del args[i:i + 2]
    pool = "--pool" in args
    if pool:
        args.remove("--pool")
    files = []
    for i, path in enumerate(args):
        rows = list(csv.DictReader(open(path)))
        for r in rows:
            r["rep"] = str(int(r["rep"]) + 1000 * i)
        files.append((path, rows))
    if pool:
        files = [(" + ".join(args), [r for _, rows in files for r in rows])]
    for path, rows in files:
        print(f"## {path}")
        for scene in dict.fromkeys(r["scenario"] for r in rows):
            cells = defaultdict(list)
            for r in rows:
                if r["scenario"] == scene and r["contact"] == "1":
                    cells[(r["build"], r["rep"])].append(r)
            reps = sorted({k[1] for k in cells}, key=int)
            pairs = [k for k in reps if ("base", k) in cells and ("head", k) in cells]
            n = {b: sum(len(cells[(b, k)]) for k in pairs) for b in ("base", "head")}
            seen = {b: sum(r["scenario"] == scene and r["build"] == b for r in rows) for b in ("base", "head")}
            print(f"# {scene}: {len(pairs)} pairs of {len(reps)}, crossings with contact {n['base']} of {seen['base']} base, "
                  f"{n['head']} of {seen['head']} head")
            for m in metrics:
                def mean(b, k):
                    v = [float(r[m]) for r in cells[(b, k)] if r[m] not in ("na", "")]
                    return st.mean(v) if v else None
                p = [(mean("base", k), mean("head", k)) for k in pairs]
                p = [x for x in p if None not in x]
                if len(p) < 2:
                    continue
                d = [h - b for b, h in p]
                se = st.stdev(d) / len(d) ** 0.5
                mid = st.mean(d)
                side = sum((x > 0) == (mid > 0) and x != 0 for x in d)
                print(f"  {m:8s} base {st.mean(b for b, _ in p):7.2f} head {st.mean(h for _, h in p):7.2f} diff {mid:+7.2f} "
                      f"SE {se:5.2f} {mid / se if se else 0:+5.1f} pairs {side}/{len(d)}")
        for b in ("base", "head"):
            q = [r for r in rows if r["build"] == b]
            tot = {m: sum(float(r[m]) for r in q) for m in ("cShots", "ffCover", "ffLine", "ffRunner", "ffHits")}
            most = max((float(r["cShots"]) for r in q), default=0)
            print(f"  {b}: all {len(q)} crossings: " + ", ".join(f"{k} {v:.0f}" for k, v in tot.items()) + f", most cShots in one crossing {most:.0f}")


if __name__ == "__main__":
    main()
