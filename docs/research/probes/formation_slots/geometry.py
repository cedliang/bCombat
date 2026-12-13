"""Test a geometric prediction made from the pilot. Keep exceptions to the proposed fit."""
from collections import Counter
from math import cos, sin, radians, hypot
from pathlib import Path
import sys

from measure import mission as intervene
from formation.measure import mission as travel


def axes(a, b, bearing):
    """Return the vector from b to a in the leader's formation axes."""
    x,y = a[0]-b[0], a[1]-b[1]
    theta = radians(bearing)
    return cos(theta)*x-sin(theta)*y, sin(theta)*x+cos(theta)*y


def classify(team, i):
    leader, unit = team[0], team[i]
    parent = team[i-2] if i >= 3 else leader
    if any(x.formation_leader != 0 or x.form_leader != 0 for x in (leader,unit,parent)):
        return "split", None, None
    if not unit.slot:
        return "empty", None, None
    right = 5 if i % 2 else -5
    bearing = leader.bearing
    x,y = axes(unit.slot,parent.pos,bearing)
    _,forward = axes(parent.pos,leader.pos,bearing)
    correction = .66*max(0,5-abs(forward+10)) if i >= 3 else 0
    residual = hypot(x-right,y+5-correction)
    gx,gy = axes(unit.slot,leader.pos,bearing)
    factor = 2 if i >= 3 else 1
    rigid = hypot(gx-factor*right,gy+factor*5)
    kind = ("fit" if residual <= .01 else "nominal" if rigid <= .01 else "other")
    return kind, residual, rigid


def cohorts(r):
    for site in r["sites"].values():
        yield from zip(*(site["actors"][j] for j in range(4)))


def show_travel(r):
    groups = list(cohorts(r))
    print(r["run"],r["mode"],r["case"],len(groups),"group snapshots")
    for actors in ((1,2),(3,)):
        records = [classify(team,i) for team in groups for i in actors]
        errors = [e for _,e,_ in records if e is not None]
        gap = [d for _,_,d in records if d is not None]
        print(actors,dict(Counter(label for label,*_ in records)), "peak residual and nominal error",
              *(round(max(v),4) if v else None for v in (errors,gap)),
              "nominal > 8 m", sum(d>8 for d in gap))


def show_intervention(r):
    print(r["run"],r["mode"],r["case"])
    for g in r["groups"].values():
        obs = g["obs"]
        i = g["mover"]
        target = 4 if i==2 and g["size"]==5 else 3
        print(g["size"],i,g["step"],g["parts"],
              *[classify(team,target)[0] for team in obs.values()],
              "peak errors on shift",*[round(v,3) if v is not None else None
                                        for v in classify(obs["shift"],target)[1:]])


if __name__ == "__main__":
    if not __debug__ or len(sys.argv) < 3 or sys.argv[1] not in ("travel","intervene"):
        sys.exit("Use python3 geometry.py travel|intervene LOG.rpt ... with assertions enabled.")
    for name in sys.argv[2:]:
        if sys.argv[1] == "travel":
            show_travel(travel(Path(name)))
        else:
            show_intervention(intervene(Path(name)))
