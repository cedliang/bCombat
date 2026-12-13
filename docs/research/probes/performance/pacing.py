"""Distinguish the engine field from directly timed EachFrame entry and exit intervals."""
from math import isfinite
from pathlib import Path
from statistics import mean, median
import sys

from measure import setup, single, q

PATTERN = (0,3,2,2,1,3,0,1,0,0,3,1,2)


def compare(stamps):
    # n labels a callback. The two interval predictors end on callback n or n-1.
    delta = stamps["delta"]
    errors = {}
    for name in ("entry","exit","sim"):
        readings = stamps[name]
        for lag in (0,1):
            errors[name,lag] = [abs(delta[i] - (readings[i-lag]-readings[i-lag-1]))
                                for i in range(2,len(delta))]
    return errors


def mission(path):
    path = Path(path)
    obs, meta, rows, before, after, dispatch, clock, registered = setup(path)
    _, case, window, cycles, _ = meta["params"]
    scene, size, meter, pace = case.split("_")
    n = int(size)
    assert scene == "m16" and n in (4,8) and cycles == 48 and not dispatch and not registered
    assert meter in ("plain","idle") and pace in ("periodic","irregular","even")
    first, start, total, (last, stop, elapsed), slow, shots, actors, scheduled = single(rows, "run")
    assert not scheduled and actors == n*2 and shots == 0 and 0 < elapsed <= window*1000 and stop > start
    assert last - first == total == 4*cycles and 0 <= slow < 3
    frames = [r[1:] for r in rows if r[0] == "frame"]
    edges = [r[1:] for r in rows if r[0] == "edge"]
    assert len(frames) == total and len(edges) == total+1
    assert len(rows) == 8+2*n+len(frames)+len(edges)
    assert frames[0][1:3] == [start,0]
    assert [row[0] for row in edges] == list(range(first,last+1))
    assert edges[-1][2] == stop and edges[-1][4] <= elapsed <= edges[-1][5]
    for i,(a,b,s,t,entry,exit_time,delta,after_delta) in enumerate(edges):
        assert a == b and s == t and entry <= exit_time
        # Zero is an outcome for this field. Require independent, strictly advancing clocks.
        assert delta == after_delta and isfinite(delta) and delta >= 0
        if i:
            previous = edges[i-1]
            assert s > previous[2] and entry > previous[4] and entry >= previous[5]
    sizes = []
    batches = []
    for i,(frame,tick,offset,delta,batch,out,counts,costs,work,extra) in enumerate(frames):
        edge = edges[i]
        assert first+i == frame and tick == edge[2] and not extra
        assert edge[4] <= offset <= edge[5] and edge[6] == delta
        assert 0 <= batch <= edge[5] - offset + .01
        assert not counts and not costs
        phase = PATTERN[(i//4) % len(PATTERN)] if pace == "irregular" else 0
        jobs = n//4 if pace == "even" else n if i%4 == phase else 0
        assert out == (["idle"] if meter == "idle" else ["cover"])*jobs
        assert work == ([0]*10 if jobs else []) and (jobs or not batch)
        sizes.append(jobs)
        batches.append(batch)
    assert sum(sizes) == cycles*n and slow == sum(x > 40 for x in batches)
    stamps = dict(entry=[e[4] for e in edges], exit=[e[5] for e in edges],
                  sim=[e[2]*1000 for e in edges], delta=[e[6] for e in edges])
    intervals = [b-a for a,b in zip(stamps["entry"], stamps["entry"][1:])]
    return dict(case=case, run=obs["run"], meta=meta, worker=obs, clock=clock, edges=edges, stamps=stamps,
                errors=compare(stamps), batches=batches, sizes=sizes, intervals=intervals,
                active=[x for x,s in zip(intervals,sizes) if s], passive=[x for x,s in zip(intervals,sizes) if not s],
                fps=total*1000/sum(intervals))


def brief(r):
    fields = r["stamps"]["delta"][2:]
    print(r["run"],r["case"],"field min/max/zeros",min(fields),max(fields),fields.count(0),
          "entry min/median/p95/max",*(round(f,2) for f in (
              min(r["intervals"]),median(r["intervals"]),q(r["intervals"],.95),max(r["intervals"]))),
          "fps", round(r["fps"],3))
    print("mean abs ms for interval ending here / one callback earlier",
          " ".join(f"{name} {mean(r['errors'][name,0]):.3f}/{mean(r['errors'][name,1]):.3f}"
                   for name in ("entry","exit","sim")))


if __name__ == "__main__":
    if not __debug__ or len(sys.argv) < 2:
        sys.exit("Use python3 pacing.py LOG.rpt ... with assertions enabled.")
    for f in sys.argv[1:]:
        brief(mission(f))
