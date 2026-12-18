"""Summarise [lo] rows from lean_order.sqf. Usage: python3 order.py <rpt>... [--timeline <kind>]

Per lane kind, the median, minimum and maximum seconds from the Move until: the lean record clears, the animation
leaves the adjusted family, the forced speed is released, the task ends, a movement animation starts, and the
soldier is 0.5, 3 and 10 m from his hold. Shots are counted before and after the Move.
"""
import sys
from collections import defaultdict
from statistics import median
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from sqfrows import rows

MOVING = ("mtac", "mwlk", "mrun", "meva", "mspr")


def adjusted(anim):
    return anim.startswith("aadj") or "_aadj" in anim


def lanes(paths):
    out = {}
    for n, path in enumerate(paths):
        samples, orders, shots = defaultdict(list), {}, defaultdict(list)
        for shard, r in rows(path, "lo"):
            samples[(n, shard, r[0])].append(r)
        for shard, r in rows(path, "lo order"):
            orders[(n, shard, r[0])] = r[1]
        for shard, r in rows(path, "lo shot"):
            shots[(n, shard, r[0])].append(r)
        for key, s in samples.items():
            if key in orders:
                out[key] = (sorted(s, key=lambda r: r[1]), orders[key], shots.get(key, []))
    return out


def first(s, order, pred):
    return next((round(r[1] - order, 2) for r in s if r[1] >= order and pred(r)), None)


def measure(s, order, shots):
    before = [r for r in s if r[1] < order]
    leaned = any(adjusted(r[3]) for r in before)
    return {
        "leaned": leaned,
        "record": first(s, order, lambda r: r[4] == ""),
        "restored": first(s, order, lambda r: not adjusted(r[3])),
        "released": first(s, order, lambda r: r[7] != 0),
        "task end": first(s, order, lambda r: r[8] == ""),
        "move anim": first(s, order, lambda r: any(m in r[3] for m in MOVING)),
        "0.5 m": first(s, order, lambda r: r[6] >= 0.5),
        "3 m": first(s, order, lambda r: r[6] >= 3),
        "10 m": first(s, order, lambda r: r[6] >= 10),
        "shots before": sum(1 for x in shots if x[1] < order),
        "shots after": sum(1 for x in shots if x[1] >= order),
        "paused at order": next((r[10] for r in s if r[1] >= order), None),
        "hold order at order": next((r[9] for r in s if r[1] >= order), None),
        "task at order": next((r[8] for r in s if r[1] >= order), None),
    }


def main(argv):
    timeline = None
    if "--timeline" in argv:
        i = argv.index("--timeline")
        timeline = argv[i + 1]
        argv = argv[:i] + argv[i + 2:]
    data = lanes(argv)
    by_kind = defaultdict(list)
    for key, (s, order, shots) in sorted(data.items()):
        kind = key[2].split("#")[0]
        by_kind[kind].append((key, measure(s, order, shots)))
        if timeline == kind:
            print("timeline", key)
            prev = None
            for r in s:
                state = (r[2], r[3], r[4], r[5], r[7], r[8], r[9], r[10], r[12])
                if state != prev and order - 1 <= r[1] <= order + 8:
                    print(f"  {r[1] - order:6.2f} cmd={r[2]} anim={r[3]} lean={r[4]} peek={r[5]} d={r[6]:.2f} "
                          f"speed={r[7]} task={r[8]} hold={r[9]} paused={r[10]} dest={r[12]}")
                prev = state
    keys = ["record", "restored", "released", "task end", "move anim", "0.5 m", "3 m", "10 m"]
    for kind, items in by_kind.items():
        print(f"{kind}: n={len(items)} leaned={sum(m['leaned'] for _, m in items)} "
              f"shots before={sum(m['shots before'] for _, m in items)} after={sum(m['shots after'] for _, m in items)} "
              f"paused at order={sum(bool(m['paused at order']) for _, m in items)} "
              f"hold order at order={sum(bool(m['hold order at order']) for _, m in items)} "
              f"tasks={sorted(set(m['task at order'] or '' for _, m in items))}")
        for k in keys:
            vals = [m[k] for _, m in items if m[k] is not None]
            miss = len(items) - len(vals)
            if vals:
                print(f"  {k:>10}: median {median(vals):5.2f}  min {min(vals):5.2f}  max {max(vals):5.2f}"
                      + (f"  ({miss} never)" if miss else ""))
            else:
                print(f"  {k:>10}: never")


if __name__ == "__main__":
    main(sys.argv[1:])
