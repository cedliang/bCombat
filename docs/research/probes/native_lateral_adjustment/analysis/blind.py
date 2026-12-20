"""Summarise [nb] rows from lean_blind.sqf. Usage: python3 blind.py <rpt>... [--lanes]

Per lane: shots fired between the wall (8 s) and the lean, how many of those first struck the wall within 4 m of
the muzzle, the personal last-seen age at the wall, at the first shot and at the lean, the lowest age in the three
seconds after the lean (a renewed sighting reads near zero), and the first shot and first link after the lean.
Per arm: the same, as counts and medians.
"""
import sys
from collections import defaultdict
from statistics import median
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from sqfrows import rows

WALL = "Land_CncWall4_F"


def load(paths):
    lanes = {}
    for n, path in enumerate(paths):
        data = defaultdict(lambda: {"p": [], "shot": [], "impact": [], "link": [], "act": []})
        meta = {}
        for shard, r in rows(path, "nb"):
            if not isinstance(r, list) or not r:
                continue
            key = (n, shard, r[1])
            if r[0] == "lane":
                meta[key] = (r[2], r[3])
            elif r[0] in data[key]:
                data[key][r[0]].append(r)
        for key, m in meta.items():
            lanes[key] = (m, data[key])
    return lanes


def age_at(polls, t):
    near = [p for p in polls if p[2] <= t + 1e-6]
    return near[-1][7] if near else None


def lane_summary(m, d):
    arm, (fire_at, lean_at) = m
    polls = sorted(d["p"], key=lambda r: r[2])
    shots = sorted(r[2] for r in d["shot"])
    impacts = {r[2]: (r[3], r[4]) for r in d["impact"]}
    links = sorted(r[2] for r in d["link"])
    stop = lean_at if lean_at >= 0 else 1e9
    before = [s for s in shots if 8 <= s < stop]
    into_wall = [s for s in before if impacts.get(s, ("", 99))[0] == WALL and impacts[s][1] < 4]
    first_after_fire = next((s for s in shots if fire_at >= 0 and s >= max(fire_at, 8)), None)
    out = {
        "arm": arm, "fire": fire_at, "lean": lean_at,
        "pre8": len([s for s in shots if s < 8]),
        "blind": len(before), "wall": len(into_wall),
        "age8": age_at(polls, 8.05), "ageFirst": age_at(polls, first_after_fire) if first_after_fire else None,
        "ageLean": age_at(polls, lean_at) if lean_at >= 0 else None,
        "leanAnim": next((a[4] for a in d["act"] if a[3] == "lean"), ""),
        "tasks": sorted({p[10] for p in polls if p[10]}),
    }
    if lean_at >= 0:
        after = [p for p in polls if lean_at + 0.3 <= p[2] <= lean_at + 3]
        out["renew"] = min((p[7] for p in after), default=None)
        post = [s for s in shots if s >= lean_at]
        lk = [s for s in links if s >= lean_at]
        out["firstShot"] = round(post[0] - lean_at, 2) if post else None
        out["shots"] = len(post)
        out["links"] = len(lk)
        out["firstLink"] = round(lk[0] - lean_at, 2) if lk else None
        out["leaned"] = any(p[3].startswith("aadj") for p in polls if p[2] >= lean_at)
    else:
        out["shots"] = len([s for s in shots if s >= 8])
        out["links"] = len([s for s in links if s >= 8])
    return out


def main(argv):
    paths = [a for a in argv if not a.startswith("--")]
    lanes = load(paths)
    rows_out = [lane_summary(m, d) for _, (m, d) in sorted(lanes.items())]
    if "--lanes" in argv:
        for r in rows_out:
            print(r)
    by = defaultdict(list)
    for r in rows_out:
        by[r["arm"]].append(r)
    print(f"{'arm':6} {'n':>2} {'fire':>4} {'lean':>4} {'blind':>9} {'wall':>9} {'age@8':>6} {'age@lean':>8} {'renew<1s':>8} "
          f"{'linked':>6} {'1st shot':>8} {'1st link':>8} {'shots':>9} {'links':>9}")

    def med(xs):
        xs = [x for x in xs if x is not None]
        return f"{median(xs):.2f}" if xs else "-"

    def rng(xs):
        xs = [x for x in xs if x is not None]
        return f"{min(xs)}-{max(xs)}" if xs else "-"
    for arm in sorted(by, key=lambda a: (a[0], by[a][0]["lean"])):
        rs = by[arm]
        leaned = [r for r in rs if r["lean"] >= 0]
        print(f"{arm:6} {len(rs):>2} {rs[0]['fire']:>4} {rs[0]['lean']:>4} {rng([r['blind'] for r in rs]):>9} "
              f"{rng([r['wall'] for r in rs]):>9} {med([r['age8'] for r in rs]):>6} {med([r['ageLean'] for r in rs]):>8} "
              f"{(str(sum(1 for r in leaned if r['renew'] is not None and r['renew'] < 1)) + '/' + str(len(leaned))) if leaned else '-':>8} "
              f"{(str(sum(1 for r in leaned if r['links'] > 0)) + '/' + str(len(leaned))) if leaned else '-':>6} "
              f"{med([r.get('firstShot') for r in rs]):>8} {med([r.get('firstLink') for r in rs]):>8} "
              f"{rng([r['shots'] for r in rs]):>9} {rng([r['links'] for r in rs]):>9}")


if __name__ == "__main__":
    main(sys.argv[1:])
