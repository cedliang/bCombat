"""The lean funnel of bench_lean A/B runs: how many assignments reach each stage, and what it cost.

usage: funnel.py <ab run dir> [<ab run dir> ...] [--roles] [--scenario NAME]

Each run directory is read from its rows.csv. Stages, per assignment (one soldier in one repeat):
  1 opportunity   the observer found a lean that would see the opponent's actual position, screened, while the
                  neutral kneel does not (opp > 0; opp checks run at 2 Hz in a held neutral kneel)
  2 perceived     at such a moment his own sighting was young enough for a lean (oppFresh > 0)
  3 eligible      at such a moment the mechanism itself offered a lean against his estimate (oppEligible > 0)
  4 selected      a lean was entered (owner log), any trigger; struck = by the round-stopped trigger
  5 posed         the adjusted kneel was observed (leaned > 0)
  6 fired         rounds from the lean (leanShots > 0)
  7 reached       a protected hit-linked shot on the owned STOP (responded)
  8 protected     share of samples exposed to the opponent's view, hits taken
  9 restored      restores equal leans, 3 m towards the Move, never leaned at or after it
Costs are means per assignment over the build's rows.
"""
import csv
import sys
from collections import defaultdict
from pathlib import Path


def num(v):
    try:
        return float(v)
    except (TypeError, ValueError):
        return None


def main(argv):
    roles = "--roles" in argv
    scen = None
    if "--scenario" in argv:
        scen = argv[argv.index("--scenario") + 1]
    dirs = [a for i, a in enumerate(argv) if not a.startswith("--") and (i == 0 or argv[i - 1] != "--scenario")]
    groups = defaultdict(list)
    for d in dirs:
        with open(Path(d) / "rows.csv", newline="") as f:
            for r in csv.DictReader(f):
                if scen and r["scenario"] != scen:
                    continue
                key = (r["scenario"], f"{Path(d).name}:{r['build']}", r["role"] if roles else "")
                groups[key].append(r)
    for key in sorted(groups):
        rows = groups[key]
        n = len(rows)
        g = lambda m: [num(r.get(m)) or 0 for r in rows]
        has = lambda m: sum(1 for v in g(m) if v > 0)
        mean = lambda m: sum(g(m)) / n
        firsts = [num(r.get("first")) for r in rows if num(r.get("first")) is not None]
        obeys = [num(r.get("obey")) for r in rows if num(r.get("obey")) is not None]
        restored = sum(1 for r in rows if (num(r.get("restores")) or 0) >= (num(r.get("leans")) or 0))
        print(f"{key[0]:18} {key[1]:28} {key[2]:12} n={n}")
        print(f"  1 opportunity {has('opp'):3}/{n}  opp s/assignment {mean('opp') * 0.5:5.2f}  episodes {mean('oppEpisodes'):4.2f}")
        print(f"  2 perceived   {has('oppFresh'):3}/{n}  s {mean('oppFresh') * 0.5:5.2f}")
        print(f"  3 eligible    {has('oppEligible'):3}/{n}  s {mean('oppEligible') * 0.5:5.2f}   offered anywhere {has('eligible')}/{n} s {mean('eligible') * 0.5:5.2f}")
        print(f"  4 selected    {has('leans'):3}/{n}  leans {mean('leans'):4.2f}  struck looks {mean('struckLooks'):4.2f} struck leans {has('struckLeans')}/{n}")
        print(f"  5 posed       {has('leaned'):3}/{n}  leaned share {mean('leaned'):5.3f}")
        print(f"  6 fired       {has('leanShots'):3}/{n}  lean shots {mean('leanShots'):5.2f}  seen leaned {mean('seenLeaned'):5.3f}")
        fm = f"{sum(firsts) / len(firsts):5.2f} ({len(firsts)})" if firsts else "   na"
        print(f"  7 reached     {has('protectedLinks'):3}/{n}  protected links {mean('protectedLinks'):5.2f}  full {mean('fullLinks'):5.2f}  first {fm}")
        print(f"  8 protected   exposed {mean('exposed'):5.3f}  open {mean('open'):5.3f}  opposition {mean('opposition'):5.2f}  incoming {mean('incoming'):4.2f}")
        om = f"{sum(obeys) / len(obeys):4.2f}" if obeys else "na"
        print(f"  9 restored    {restored:3}/{n}  obeyed {has('obeyed'):3}/{n} in {om} s  leaned at order {has('orderLeaned')}  shiftX {mean('shiftX'):+5.3f}")
        print(f"    blind       shots {mean('shots'):5.1f}  wall shots {mean('wallShots'):5.2f}  links {mean('links'):5.2f}  usable {mean('usable'):5.3f}")


if __name__ == "__main__":
    main(sys.argv[1:])
