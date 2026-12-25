"""Compares the arms of a wounded-cover-time run (observe.sqf) on the soldiers whose cover move reached the ordinary limit.

    python3 -I read.py ARM=RUN_DIR:BUILD ... [--wound 1,2]

ARM names the build, RUN_DIR is an `ab` output directory and BUILD is base or head. The first two arms must be the two
copies of the reference build. Repeat an ARM to pool several runs. --wound picks the soldiers by their state at the mark:
0 whole, 1 damage of 0.5 or more, 2 legs of 0.5 or more.
"""
import argparse
import collections
import json
import math
from pathlib import Path
import re
import statistics as st

F = ["who", "wound", "at", "left", "dist", "open", "seconds", "dead", "end", "why", "seen", "still", "went", "near", "rounds", "again", "hidden"]
M = ["who", "trigger", "dist", "wound", "wound_end", "at", "took", "end", "why", "order"]


def fisher(a, n, b, m):
    k = a + b
    p = lambda x: math.comb(n, x) * math.comb(m, k - x) / math.comb(n + m, k)
    here = p(a)
    return sum(p(x) for x in range(max(0, k - m), min(n, k) + 1) if p(x) <= here * (1 + 1e-9))


def load(path):
    marks, moves, deaths = {}, [], 0
    for line in path.read_text(errors="replace").splitlines():
        m = re.search(r"\[WCT\] (\w) (.*)$", line)
        if not m:
            continue
        if m[1] in "FM":
            r = dict(zip(F if m[1] == "F" else M, json.loads(m[2]), strict=True), log=str(path))
            for k, v in r.items():
                if k not in ("who", "why", "trigger", "end", "order", "log") and isinstance(v, str):
                    r[k] = float(v)
            if m[1] == "F":
                r["end"] = float(r["end"])
                marks[r["who"]] = r  # repeated while he is followed
            else:
                moves.append(r)
        deaths += m[1] == "D"
    return list(marks.values()), moves, deaths


def q(values):
    v = sorted(values)
    return "-" if not v else f"{st.median(v):.1f} [{v[int(.1 * len(v))]:.1f}, {v[min(len(v) - 1, int(.9 * len(v)))]:.1f}]"


def dead(marks, window):
    """Those seen for the whole window or dead within it, and how many of them died."""
    known = [m for m in marks if 0 <= m["dead"] <= window or m["seconds"] >= window]
    return sum(0 <= m["dead"] <= window for m in known), len(known)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("arms", nargs="+")
    parser.add_argument("--wound", default="1,2")
    args = parser.parse_args()
    wounds = {int(x) for x in args.wound.split(",")}
    arms = collections.OrderedDict()
    for item in args.arms:
        name, _, where = item.partition("=")
        folder, _, build = where.rpartition(":")
        for log in sorted(Path(folder).glob(f"{build}-s*.log")):
            arms.setdefault(name, []).append(load(log))
    marked = {a: [m for x in runs for m in x[0] if m["wound"] in wounds] for a, runs in arms.items()}
    print("arm | missions | deaths a mission | wounded moves, not superseded | arrived | timed out | died on the way")
    for a, runs in arms.items():
        mv = [m for x in runs for m in x[1] if m["wound_end"] in wounds and m["end"] != "superseded"]
        c = collections.Counter("arrived" if m["end"] in ("holding", "arrived") else m["why"] or m["end"] for m in mv)
        print(f"{a} | {len(runs)} | {st.mean(x[2] for x in runs):.1f} | {len(mv)} | {c['arrived']} ({100 * c['arrived'] / max(1, len(mv)):.0f}%) | {c['timed out']} | {c['died']}")
    print("\nSoldiers whose move reached the ordinary limit, from that moment on")
    print("arm | soldiers | metres left | dead within 10 s | 20 s | 30 s | 60 s | move's end after s | reached the spot in 30 s | s in view of 30 | of them still | first out of view s | rounds")
    for a, ms in marked.items():
        cells = ["{}/{} ({:.0f}%)".format(*(d := dead(ms, w)), 100 * d[0] / max(1, d[1])) for w in (10, 20, 30, 60)]
        full = [m for m in ms if m["seconds"] >= 29.5 or m["dead"] >= 0]
        print(f"{a} | {len(ms)} | {q(m['left'] for m in ms)} | {' | '.join(cells)} | {q(m['end'] for m in ms if m['end'] >= 0)} | "
              f"{sum(m['near'] <= 2.2 for m in ms)} | {st.mean([m['seen'] for m in full] or [0]):.1f} | {st.mean([m['still'] for m in full] or [0]):.1f} | "
              f"{q(m['hidden'] for m in ms if m['hidden'] >= 0)} | {q(m['rounds'] for m in full)}")
        print("   ends:", ", ".join(f"{k or 'still open'} {n}" for k, n in collections.Counter(m["why"] for m in ms).most_common()))
    names = list(arms)
    ref = marked[names[0]] + marked[names[1]]
    print(f"\nreference copies apart: 30 s Fisher p {fisher(*dead(marked[names[0]], 30), *dead(marked[names[1]], 30)):.3f}")
    for a in names[2:]:
        for w in (20, 30, 60):
            x, n = dead(marked[a], w)
            y, m = dead(ref, w)
            if not n or not m:
                continue
            p1, p2 = x / n, y / m
            se = math.sqrt(p1 * (1 - p1) / n + p2 * (1 - p2) / m)
            print(f"{a}: dead within {w} s {100 * p1:.0f}% of {n} against {100 * p2:.0f}% of {m}: {100 * (p1 - p2):+.1f} points "
                  f"[{100 * (p1 - p2 - 1.96 * se):+.1f}, {100 * (p1 - p2 + 1.96 * se):+.1f}], Fisher p {fisher(x, n, y, m):.3f}")


if __name__ == "__main__":
    main()
