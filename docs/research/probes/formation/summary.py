"""Summaries are per actor or cohort within a fresh mission. Arrival and exposure are distinct."""
from collections import Counter,defaultdict
from datetime import datetime
from math import dist
from statistics import median
import sys

from measure import mission,persons,episodes,first


def regroup(actor,leader):
    # Matching sample times are verified by the reader. Time the start of the qualifying interval.
    paired = zip(actor["restart"],leader["restart"])
    good = {a.frame for a,b in paired if a.pos[1]-actor["release"][1] >= 20
            and b.pos[1]-leader["release"][1] >= 20 and a.gap <= 20}
    return next((period[0].t-actor["restart"][0].t for period in
                 episodes(actor["restart"],lambda s:s.frame in good)),None)


def describe(r):
    actors = persons(r)
    for a in actors:
        lead = actors[4*a["site"]]
        sequence = a["samples"]
        pre = a["approach"]
        post = a["restart"]
        late = a["late"]
        clean = [s for s in late if s.slot and not s.alias]
        returned = [p for p in a["pauses"] if p["later"]]
        halted = [s for s in late if s.speed < .3]
        start_motion = first(post,lambda s:s.speed >= .5)
        steady = list(episodes(pre,lambda s:s.wall))
        a.update(run=r["run"],mode=r["mode"],case=r["case"],member=a["actor"]!=0,
                 progress=a["exit"]["north3"], gain20=a["exit"]["north20"],
                 departure=a["exit"]["any3"],regroup=regroup(a,lead),
                 motion=start_motion.t-r["resume"] if start_motion else None,
                 max_gap=max(s.gap for s in post),late_protected=a["wall"]>=.8,
                 wall_still=any(len(w) for w in episodes(pre,lambda s:s.wall and s.speed < .3)),
                 wall_any=bool(steady),pause_count=len(returned),
                 longest=max((p["duration"] for p in returned),default=0),
                 held=bool(halted) and len(halted)/len(late) >= .8,
                 alias_count=sum(s.alias for s in sequence),empty_slot=sum(not s.slot for s in sequence),
                 slot_gap=median(dist(s.pos,s.slot) for s in clean) if clean else None,
                 releases=len([x for x in a["log"] if x[2]=="released"]))
    return actors


def span(values):
    data = [x for x in values if x is not None]
    if not data:
        return "missing"
    return " / ".join(f"{x:.2f}" for x in (min(data),median(data),max(data)))


def show(rs):
    order = sorted(rs,key=lambda r:r["worker"]["start"])
    assert len({r["run"] for r in order}) == len(order)
    for a,b in zip(order,order[1:]):
        assert datetime.fromisoformat(a["worker"]["end"]) <= datetime.fromisoformat(b["worker"]["start"])
    cases = defaultdict(list)
    check = defaultdict(set)
    for r in order:
        mode,case,window,cycles,hc = r["meta"]["params"]
        check[mode,case,window].add(r["meta"]["overlays"])
        cases[mode,r["arm"],case.split("_")[1],window].append(r)
    assert all(len(hashes)==1 for hashes in check.values()), "Separate versions of the fixture"
    for key,missions in sorted(cases.items()):
        print(key, "missions", [(r["run"],r["case"][-1]) for r in missions])
        actors = [a for r in missions for a in describe(r)]
        for near in (False,True):
            for member in (False,True):
                xs = [a for a in actors if a["near"]==near and a["member"]==member]
                print("wall" if near else "open","member" if member else "leader","n",len(xs))
                for name in ("departure","progress","gain20","regroup","max_gap","slot_gap"):
                    ys = [a[name] for a in xs]
                    print(name,len(ys)-ys.count(None),span(ys))
                print("stationary, protected, claimed, searched, resumed after pause, episodes",
                      *(sum(a[k] for a in xs) for k in ("held","late_protected","claim","searched")),
                      sum(a["pause_count"]>0 for a in xs),sum(a["pause_count"] for a in xs))
                print("longest seconds", max(a["longest"] for a in xs),
                      "formationTask",dict(Counter(s.task for a in xs for s in a["samples"])))


if __name__ == "__main__":
    if not __debug__ or len(sys.argv) < 2:
        sys.exit("Use python3 summary.py LOG.rpt ... with assertions enabled.")
    show([mission(f) for f in sys.argv[1:]])
