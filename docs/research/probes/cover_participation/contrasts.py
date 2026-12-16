"""Match equal rotations and count independent missions before summarising effects."""
from collections import defaultdict
import csv
from pathlib import Path
from statistics import mean, median
import sys

from checks import require
from readout import write

METRICS = ("screen two shoulders stillOpen screenFresh corroborated joint joint2 jointHalf "
           "jointShoulders gap hold heldJoint peek stand fired used hits fullUse shelteredHits "
           "strictHits heldHits near opposing received").split()


def table(path):
    with path.open(newline="") as source:
        return list(csv.DictReader(source))


def comparisons():
    # (left and right panel, left and right roles, window). Delta = right minus left.
    for panel in ("station","cold","walk","duel","arrival","loose","precision"):
        for a,b in (("deep","edge"),("high","low")):
            yield panel,panel,a,b,"opening"
        if panel!="precision":
            yield panel,panel,"edge","repeat","opening"
    for a in ("deep","edge","high","low"):
        yield "precision","precision",a,a+"Near","opening"
    for a in ("start165","start215","start235","start255","start265","start295","start315"):
        yield "alignment","alignment",a,"start275","opening"
    for panel in ("select","posture","negative","natural","cost"):
        for mode in ("halt","evade" if panel=="negative" else "fight"):
            roles = [""] if panel=="select" else ["0","1"] if panel in ("posture","negative") else ["Raised","Low"]
            for suffix in roles:
                for phase in ("opening","late"):
                    yield panel,panel,mode+"stock"+suffix,mode+"wide"+suffix,phase
            if panel=="select":
                for arm in ("stock","wide"):
                    name = mode+arm
                    yield panel,panel,name+"0",name+"1","opening"
    for panel in ("interrupt","lateral"):
        for a,b in (("blind","right"),("freeSame","free")):
            yield panel,panel,a,b,"adjust"
            if panel=="lateral":
                yield panel,panel,a,b,"returned"
    for a,b,phases in (("stay","settle",["opening","away","back"]),
                       ("retained","existing",["encounter","later"]),
                       ("pressureOff","pressure",["before","opposed","quiet","encounter"]),
                       ("quiet","vertical",["opening","reopen"]),
                       ("still","step",["encounter"])):
        for phase in phases:
            yield a,b,"*","*",phase


def index_of(data):
    groups = defaultdict(lambda:defaultdict(list))
    for r in data:
        names = [r["name"]]
        if r["panel"]=="select" and r["name"]!="wall":
            names.append(r["name"][:-1])
        for name in names:
            groups[r["panel"],name,r["phase"],r["light"]][int(r["rotation"])].append(r)
    return groups


def matched(rows):
    groups = index_of(rows)
    for a,b,x,y,phase in comparisons():
        for light in ("0","1"):
            names = sorted(n for p,n,t,l in groups if p==a and t==phase and l==light)
            for left,right in ([(n,n) for n in names] if x=="*" else [(x,y)]):
                first,second = (groups.get((p,n,phase,light)) for p,n in ((a,left),(b,right)))
                if not first and not second:
                    continue
                require(first and second and first.keys()==second.keys(),f"unequal {a} {b} {left} {right}")
                yield dict(base=a,arm=b,first=left,second=right,phase=phase,light=light,
                           within=int(a==b)),first,second


def contrasts(data):
    for key,first,second in matched(data):
        for metric in METRICS:
            pairs = []
            for i in sorted(first):
                x,y = first[i],second[i]
                require(len(x)==len(y) and len({r["run"] for r in x+y})==(1 if key["within"] else 2),
                        "reused mission or missing duplicate")
                if not all(r[metric] for r in x+y):
                    continue
                u,v = (mean(float(r[metric]) for r in group) for group in (x,y))
                pairs.append((i,u,v))
            if not pairs:
                continue
            require(len(pairs)==len(first),"partially observed metric")
            deltas = [v-u for i,u,v in pairs]
            odd,even = (mean(v-u for i,u,v in pairs if i%2==j) for j in (1,0))
            yield dict(**key,metric=metric,rotations=len(pairs),
                       a=mean(u for _,u,_ in pairs),b=mean(v for _,_,v in pairs),delta=mean(deltas),
                       median=median(deltas),minimum=min(deltas),maximum=max(deltas),
                       lower=sum(d<0 for d in deltas),higher=sum(d>0 for d in deltas),odd=odd,even=even)

def winners(data):
    groups = defaultdict(dict)
    for r in data:
        if int(r["winner"]):
            k = r["run"],r["name"]
            require(r["variant"] not in groups[k],"two winners")
            groups[k][r["variant"]] = r
    for by in groups.values():
        stock = by["stock"]
        key = {k:stock[k] for k in ("run","panel","rotation","name","id","mode","assigned")}
        def same(a,b):
            return all(by[a][k]==by[b][k] for k in ("action","position","model"))
        diff = {k:int(not same("stock",k)) for k in ("priced","wide","full","path","view")}
        yield dict(**key,**diff,extra=int(not same("wide","full")),ablate=int(not same("wide","view")),
                   before=stock["position"],after=by["wide"]["position"],observed=stock["engage"],
                   restored=by["wide"]["engage"],bonus=by["wide"]["bonus"],
                   costA=stock["pathCount"],costB=by["wide"]["pathCount"],
                   sightsA=stock["stanceCount"],sightsB=by["wide"]["stanceCount"])


def main(out):
    current = out/"current"
    write(current,"comparisons",list(contrasts(table(current/"subjects.csv"))))
    write(current,"switches",list(winners(table(current/"prices.csv"))))


if __name__=="__main__":
    main(Path(sys.argv[1]))
