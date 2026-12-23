"""What bCombat's suppressive bursts fired.

    python3 -I burst_read.py lanes LOG [LOG ...]     the burst lanes (cases/burst*.json) from run.py's logs
    python3 -I burst_read.py fights LOG [LOG ...]    the [BW] rows of burst_watch.sqf from any benchmark's worker logs
"""
import re
import statistics as st
import sys
from collections import Counter, defaultdict
from pathlib import Path

KV = re.compile(r"(\w+)=(\S*)")


def bursts(paths):
    out, refused, totals = [], [], {}
    for path in paths:
        for line in open(path, errors="replace"):
            if "[BW] burst " in line and " id=" in line:
                d = dict(KV.findall(line.split("[BW] burst ")[1]))
                d["path"] = path
                d["rounds"] = [tuple(float(x) for x in s.split(":")) for s in d["shots"].split(";") if s]
                d["unseen"] = float(d["view"]) <= 0.5
                out.append(d)
            elif "[BW] refused" in line:
                refused.append(dict(KV.findall(line)))
            elif "[BW] total" in line:
                totals[path] = {k: int(v) for k, v in KV.findall(line) if k in ("WEST", "EAST")}
    return out, refused, totals


def pct(a, n):
    return f"{100 * a / n:.0f} %" if n else "-"


def age_bin(a):
    a = float(a)
    return "never" if a < 0 else "0-1 s" if a < 1 else "1-2 s" if a < 2 else "2-4 s" if a < 4 else "4-12 s"


def table(rows, key, title):
    print(f"\n{title:34s} {'bursts':>6s} {'silent':>7s} {'rounds':>7s} {'per s':>6s} {'on place':>8s} {'before/s':>8s} {'held s':>6s}")
    g = defaultdict(list)
    for d in rows:
        g[key(d)].append(d)
    for k in sorted(g, key=str):
        v = g[k]
        n = sum(int(d["in"]) for d in v)
        held = sum(float(d["held"]) for d in v)
        on = sum(r[1] <= 3 for d in v for r in d["rounds"] if r[0] <= float(d["held"]) + 0.05)
        before = sum(int(d["before"]) for d in v) / max(sum(float(d["dur"]) for d in v), 0.01)
        print(f"{str(k):34s} {len(v):6d} {pct(sum(int(d['in']) == 0 for d in v), len(v)):>7s} {n / len(v):7.2f} {n / max(held, 0.01):6.2f} "
              f"{pct(on, n):>8s} {before:8.2f} {held / len(v):6.2f}")


def fights(paths):
    b, refused, totals = bursts(paths)
    side = Counter()
    for t in totals.values():
        side.update(t)
    all_rounds = sum(side.values())
    in_burst = sum(int(d["in"]) for d in b)
    print(f"{len(totals)} missions, {all_rounds} rounds in all, {len(b)} bursts ({len(b) / max(len(totals), 1):.0f} a mission), "
          f"{in_burst} rounds in bursts ({pct(in_burst, all_rounds)})")
    un = [d for d in b if d["unseen"]]
    print(f"bursts that begin without a view: {len(un)} of {len(b)} ({pct(len(un), len(b))}); "
          f"rounds in them {sum(int(d['in']) for d in un)}")
    table(b, lambda d: ("unseen" if d["unseen"] else "seen", "mg" if d["mg"] == "true" else "rifle"), "view, weapon")
    table(un, lambda d: (d["from"], "voluntary" if d["vol"] == "true" else "prio " + d["prio"]), "unseen: caller")
    table([d for d in un if d["mg"] == "false"], lambda d: age_bin(d["age"]), "unseen, rifle: age of sighting")
    table([d for d in un if d["mg"] == "true"], lambda d: age_bin(d["age"]), "unseen, mg: age of sighting")
    table(un, lambda d: f"{int(d['range']) // 50 * 50}-{int(d['range']) // 50 * 50 + 50} m", "unseen: range")

    def where(d, k):
        if d[k] == "open":
            return "open"
        a, short = map(float, d[k].split(":"))
        return "within 3 m of him" if a <= 3 else ("near the place" if short <= (6 if k == "hard" else 25) else "between")
    table(un, lambda d: ("rounds: " + where(d, "hard"), "eye: " + where(d, "eye")), "unseen: line to the place")
    print("\nunseen: sees the enemy again while it runs", sum(float(d["seen"]) >= 0 for d in un), "| line-of-fire safety held him",
          sum(d["blocked"] == "true" for d in un), "| place off the enemy, median m", st.median(float(d["off"]) for d in un) if un else "-",
          "| turn to the place, median deg", st.median(float(d["turn"]) for d in un) if un else "-")
    near = [r[2] for d in un for r in d["rounds"] if r[0] <= float(d["held"]) + 0.05 and 0 <= r[2] < 1.5]
    print("rounds of unseen bursts within 1.5 m of a friendly:", len(near))
    print("refused:", Counter((d["from"], "unseen" if float(d["view"]) <= 0.5 else "seen", d["why"]) for d in refused).most_common(10))


def lanes(paths):
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import read
    g, laid = defaultdict(list), {}
    for path in paths:
        for d in bursts([path])[0]:
            laid.setdefault((path, d["who"]), []).append(d)
        for d in read.load(path).values():
            c = d["lane"]
            g[(c["cls"][2:], c["screen"], c["known"], c["rng"], c["age"], c["cmd"])].append((path, d))
    print("rounds a lane in the seconds after the command, and the share within 3 degrees of the place\n"
          f"{'class':13s} {'screen':6s} {'known':5s} {'range':>5s} {'age':>3s} {'command':7s} {'n':>3s} {'0-1.5':>6s} {'1.5-4':>6s} {'4-14':>6s}  on place  laid")
    for k in sorted(g, key=lambda k: (k[0], k[1], k[2], int(k[3]), int(k[4]), ["none", "burst", "task", "pass", "dsfPos"].index(k[5]))):
        v = g[k]
        s = lambda a, b: [read.count(d, a, b) for _, d in v]
        ons = [(max(abs(x[3]), abs(x[4])) <= 3) for _, d in v for x in d["shots"] if 0 <= x[0] < 4]
        n_laid = sum(any(True for b in laid.get((p, d["lane"]["who"]), []) if b["from"] != "x") for p, d in v)
        print(f"{k[0]:13s} {k[1]:6s} {k[2]:5s} {k[3]:>5s} {k[4]:>3s} {k[5]:7s} {len(v):3d} {st.mean(s(0, 1.5)):6.2f} {st.mean(s(1.5, 4)):6.2f} {st.mean(s(4, 14)):6.2f}  "
              f"{pct(sum(ons), len(ons)):>7s}  {n_laid}")


if __name__ == "__main__":
    {"lanes": lanes, "fights": fights}[sys.argv[1]](sys.argv[2:])
