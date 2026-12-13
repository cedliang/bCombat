"""Join observed maintenance calls to formation snapshots on one dedicated process."""
from collections import Counter, defaultdict
from itertools import groupby
from pathlib import Path
import sys
from typing import NamedTuple

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from formation.measure import mission as travel


class Visit(NamedTuple):
    serial: int
    phase: str
    t: float
    frame: int
    uid: str
    index: int
    roster: list
    leader: int
    local: bool
    alive: bool
    mode: str
    remaining: float
    velocity: list
    state: list
    info: list

    def leaders(self):
        return tuple(s[1] for s in self.state)


def mission(path):
    r = travel(path,audit=True)
    audit,*rows = r["visits"]
    assert audit[0] == "audit" and audit[1] == (r["arm"]=="bypass") and audit[3]
    rosters = {tuple(site["ids"][:4]): i for i,site in r["sites"].items()}
    assert all(row[0]=="visit" for row in rows)
    readings = [Visit(*row[1:]) for row in rows]
    calls = []
    times = defaultdict(list)
    for a,b in zip(readings,readings[1:]):
        assert a.t <= b.t and a.frame <= b.frame
    for serial,series in groupby(readings,lambda x:x.serial):
        steps = list(series)
        assert serial == len(calls)+1
        first,last = steps[0],steps[-1]
        assert [x.phase for x in steps] in (["entry","exit"],["entry","site","exit"])
        site = rosters[tuple(first.roster)]
        for s in steps:
            assert s.index in range(4) and s.alive and s.local and s.leader == 0
            assert s.roster == first.roster and s.uid == first.uid == s.roster[s.index]
            assert len(s.velocity) == 3 and len(s.state) == 4
            assert all(len(st)==4 and st[0] in range(-1,4) and st[1] in range(-1,4) for st in s.state)
            if s.phase == "site":
                assert not audit[1] and len(s.info)==2 and s.info[0] in ("retry","member","sentinel","near")
            else:
                assert not s.info
        if r["start"] <= first.t < r["end"]:
            times[site,first.index].append(first.t)
        calls.append((site,steps))
    assert len(calls) == audit[2] and len(times)==8
    for dates in times.values():
        assert dates[0]-r["start"]<4 and r["end"]-dates[-1]<4
        assert all(2.8 <= b-a < 4 for a,b in zip(dates,dates[1:]))
    # During the scheduled flush one more maintenance pass may occur before cleanup.
    r["calls"] = [(i,v) for i,v in calls if r["start"] <= v[0].t < r["end"]]
    r["outside"] = len(calls) - len(r["calls"])
    return r


def brief(r):
    calls = r["calls"]
    actions = [(i,s) for i,s in calls if len(s)==3]
    changes = [(i,s) for i,s in calls if s[0].leaders()!=s[-1].leaders()]
    print(r["run"],r["case"],"calls",len(calls),"outside",r["outside"],"across frames",sum(v[0].frame!=v[-1].frame for _,v in calls),
          "commands",dict(Counter(v[1].info[0] for _,v in actions)),"different leaders",len(changes))
    print("same-frame leader changes",sum(v[0].frame==v[-1].frame for _,v in changes),
          "outside command sites",sum(len(v)==2 for _,v in changes),
          "changed before site",sum(v[0].state!=v[1].state for _,v in actions))
    for i,site in r["sites"].items():
        rows = zip(*(site["actors"][j] for j in range(4)))
        history = [(t[0].t,tuple(a.form_leader for a in t)) for t in rows]
        epochs = [(round(t-r["start"],2),v) for k,(t,v) in enumerate(history)
                  if k==0 or v!=history[k-1][1]]
        print("wall" if site["near"] else "open",epochs)
    for i,steps in changes:
        first,last = steps[0],steps[-1]
        print("change",i,first.index,round(first.t-r["start"],2),first.frame,last.frame-first.frame,
              steps[1].info,first.mode,round(first.remaining,2),first.leaders(),last.leaders(),
              last.mode,round(last.remaining,2))


if __name__ == "__main__":
    if not __debug__ or len(sys.argv) < 2:
        sys.exit("Use python3 measure.py LOG.rpt ... with assertions enabled.")
    for name in sys.argv[1:]:
        brief(mission(name))
