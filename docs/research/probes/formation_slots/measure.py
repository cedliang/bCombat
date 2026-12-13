"""Read the independent position perturbations. Keep the same-frame intervention and later response separate."""
from collections import defaultdict
from math import dist
from pathlib import Path
import sys
from typing import NamedTuple

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from records import read
from reliability.check import ledger, BASE

MARKS = ("before","shift","next","held","reset","last")


class Read(NamedTuple):
    label: str
    site: int
    index: int
    frame: int
    time: float
    pos: list
    slot: list
    formation_leader: int
    form_leader: int
    task: str
    command: str
    state: str
    ready: bool
    velocity: list
    bearing: float
    plan_mode: str
    plan: list
    move: bool
    path: bool
    behaviour: str
    claim: bool


def shift(a,b):
    if not a or not b:
        return ()
    return tuple(y-x for x,y in zip(a,b))


def mission(path):
    path = Path(path)
    worker, = ledger(path.with_suffix(".jsonl"))
    meta, rows = read(path)
    assert meta["topic"] == "formation_slots" and meta["baseline"] == BASE and meta["checkout"] == worker["ref"]
    assert worker["tests"] == worker["passed"] == ["test_probe"] and not worker["failed"]
    mode,case,window,cycles,hc = meta["params"]
    assert mode in ("native","normal","excluded","detail") and case in ("slotsA","slotsB")
    assert 3 <= window <= 20 and cycles == 1 and not hc
    native = mode == "native"
    text = path.read_text()
    version = '["Arma 3","Arma3",222,154089,"Stable",' + str(not native).lower() + ',"Linux","x64"'
    assert text.count("[BCR CONFIG] ") == 1 and "[BCR CONFIG] " + version in text
    assert (" | - | [] | " if native else r" | x\bcombat\addons\main\fsm\danger.fsm | [3,20,0,261124] | 1.25") in text
    if native:
        assert rows[0][-1] == []
    else:
        assert rows[0][-1] == ["true"]*4+["-1" if mode == "detail" else "1250",
                                           "[CIV]" if mode == "excluded" else "[]"]
    assert rows[1][0] == "roster"
    assert len(rows) == 315
    _,step,units,players,before = rows[2]
    assert rows[2][0] == "groups" and units == 50 and players == 0 and before >= window
    assert step == ([4,8,0] if case == "slotsA" else [-4,-8,0])
    assert rows[14] == ["summary",50,50,0,0]
    variants = [(size,mover) for size in (4,5) for mover in range(-1,size)]
    if case == "slotsB":
        variants.reverse()
    names = set()
    groups = {}
    for k, (label,index,size,mover,base,formation,owner,fire,actors) in enumerate(rows[3:14]):
        assert label == "site" and index == k and variants[index] == (size,mover)
        assert base == [2000+300*(index%4),2600+300*(index//4),0] and len(actors) == size
        assert formation == "WEDGE" and owner == 2 and fire == "BLUE"
        for uid,local,actor_owner,alive,init,scope in actors:
            assert local and actor_owner == 2 and alive and init != native and scope == (mode in ("normal","detail"))
            assert uid and uid not in names
            names.add(uid)
        groups[index] = dict(size=size,mover=mover,obs=defaultdict(list))
    stamps = {}
    keys = [(i,j) for i,(size,_) in enumerate(variants) for j in range(size)]
    for k,r in enumerate(rows[15:]):
        assert r[0] == "read"
        s = Read(*r[1:])
        assert s.label == MARKS[k//50] and keys[k%50] == (s.site,s.index)
        assert s.move and s.path and s.behaviour == "COMBAT" and not s.claim, s
        assert len(s.velocity) == 3 and len(s.pos) == 2 and len(s.slot) in (0,2)
        assert stamps.setdefault(s.label,(s.frame,s.time)) == (s.frame,s.time)
        groups[s.site]["obs"][s.label].append(s)
    a,b,c,d,e,f = (stamps[label] for label in MARKS)
    assert before <= a[1] and a == b and d == e
    assert 1 <= c[0]-b[0] <= 3 and 1 <= f[0]-e[0] <= 3
    assert .435 <= d[1]-c[1] <= .63 and b[1] < c[1] < d[1] < f[1]
    for g in groups.values():
        idx = g["mover"] if g["mover"] >= 0 else 1
        obs = g["obs"]
        for i in range(g["size"]):
            p = obs["before"][i].pos
            expect = step[:2] if i == g["mover"] else [0,0]
            assert dist(shift(p,obs["shift"][i].pos),expect) < .02, (g["mover"],i,p,obs["shift"][i])
            restore = p if i == idx else obs["held"][i].pos
            assert dist(obs["reset"][i].pos,restore) < .02
    return dict(run=worker["run"],worker=worker,mode=mode,case=case,meta=meta,step=step[:2],groups=groups,stamps=stamps)


def brief(r):
    print(r["run"],r["mode"],r["case"],r["step"],list(r["stamps"].values()))
    for g in r["groups"].values():
        o = g["obs"]
        def diff(label):
            return [round(dist(a.slot,b.slot),2) if a.slot and b.slot else None
                    for a,b in zip(o["before"],o[label])]
        print(g["size"],g["mover"],diff("shift"),diff("next"),diff("reset"))


if __name__ == "__main__":
    if not __debug__ or len(sys.argv) < 2:
        sys.exit("Use python3 measure.py LOG.rpt ... with assertions enabled.")
    for name in sys.argv[1:]:
        brief(mission(name))
