"""Compare same-snapshot winners while removing one shortlist or measurement limit."""
import argparse
from collections import Counter
from math import dist
from pathlib import Path

from evidence import one, require
from measure import checked, write_table, paths_from

BUDGETS = ("stock","price","old","estimate","confirm","slots","objects","verify")
PAIRS = [("stock","price"),("price","old"),("stock","old"),("stock","estimate"),
         ("estimate","confirm"),("estimate","slots"),("slots","objects"),("objects","verify"),
         ("estimate","verify"),("confirm","verify")]


def winners(rows, scene):
    snapshot = one(rows,"snapshot")
    require(snapshot[2:7] == ["knowledge","evade","ready",False,False] and snapshot[8][0], "bad situation")
    results = {}
    for label in BUDGETS:
        audit = one([r for r in rows if r[0] == "audit" and r[2] == label], "audit")
        options = [r for r in rows if r[0] == "auditOption" and r[2] == label]
        require(audit[5] == len(options) and audit[7] == snapshot[9] and
                [r[3] for r in options] == list(range(audit[5])), "missing options or shifted snapshot")
        bound = 0 if label in ("stock","price","old") else 16 if label in ("objects","verify") else 1
        require(len(audit) == 11 and len(audit[10]) <= bound and
                len(audit[10]) == len(set(tuple(p) for p in audit[10])), "expansion limit")
        if scene == "refPair":
            require(len(audit[10]) == min(2,bound), "two-object control")
        require(0 <= audit[8] <= 3*len(audit[10]) and 0 <= audit[9] <= audit[8] and
                (label == "verify" or audit[8] == 0), "confirmation count")
        require(audit[4][1] == 0 and audit[4][0] == sum(o[4] == "cover" and o[11] == "sampled" for o in options),
                "wrong scoring budget")
        if label in ("stock","estimate","confirm"):
            require(audit[4][0] <= 4, "budget violation")
        else:
            require(all(o[4] != "cover" or o[11] != "budget" for o in options), "incomplete exhaustive reference")
        win = options[audit[3]]
        require(win[5] == max(r[5] for r in options), "wrong winner")
        results[label] = win
    return results


def validate(meta,data):
    require(one(data,"referenceEnd")[1] == 0, "unexpected shots")
    for i in range(4):
        rows = [r for r in data if r[1] == i]
        for stage in ("before","after"):
            r = one(rows,stage)
            require(r[4] < .20 and r[5] < .25 and r[6] and r[8] == "CROUCH" and r[16:] ==
                    [0,True,True,True,True], f"reference controls {r}")
        winners(rows,meta["params"][1])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("inputs", type=Path, nargs="+")
    args = parser.parse_args()
    args.out.mkdir(parents=True,exist_ok=False)
    summary = Counter()
    records, ids = [],set()
    for path in paths_from(args.inputs):
        meta, data = checked(path)
        _,scene,_,r,_ = meta["params"]
        require((scene,r) not in ids, "duplicate rotation")
        ids.add((scene,r))
        for site in range(4):
            results = winners([row for row in data if row[1] == site],scene)
            for a,b in PAIRS:
                x,y = results[a],results[b]
                shift = dist(x[6][:2],y[6][:2]) if x[4] == y[4] == "cover" else 0
                change = x[4] != y[4] or shift > .15
                spatial = change or (x[4]==y[4]=="cover" and dist(x[6],y[6])>.15)
                if change:
                    summary[scene,a,b] += 1
                records.append(dict(run=meta["run"],scene=scene,rotation=r,site=site,a=a,b=b,first=x[4],second=y[4],
                    fromPos=x[6] if len(x)>6 else None,toPos=y[6] if len(y)>6 else None,
                    firstScore=x[5],secondScore=y[5],shift=shift,change=int(change),spatial=int(spatial)))
    print(len(ids),"missions")
    for key in sorted(summary):
        print(*key,summary[key])
    write_table(args.out/"comparisons.csv",records)


if __name__ == "__main__":
    main()
