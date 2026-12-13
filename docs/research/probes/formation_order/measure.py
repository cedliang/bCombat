"""Require matched active waypoint plans and one frame around the intervention sequence."""
from math import dist
from pathlib import Path
import sys
from typing import NamedTuple

sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from records import read
from reliability.check import ledger,BASE

MARKS = ("before","repeat","follow1","follow2","follow3","next","later")


class State(NamedTuple):
    label:str
    arm:str
    frame:int
    t:float
    index:int
    uid:str
    formation_leader:int
    form_leader:int
    task:str
    command:str
    ready:bool
    state:str
    mode:str
    error:float
    distance:float
    velocity:list
    waypoint:int


def mission(path):
    path = Path(path)
    worker, = ledger(path.with_suffix(".jsonl"))
    meta,rows = read(path)
    assert meta["topic"]=="formation_order" and meta["baseline"]==BASE and meta["checkout"]==worker["ref"]
    assert worker["tests"]==worker["passed"]==["test_probe"] and not worker["failed"]
    mode,case,window,cycles,hc = meta["params"]
    assert mode=="native" and case in ("orderA","orderB") and not hc and cycles==1 and 2<=window<=25
    text = path.read_text()
    assert text.count("[BCR CONFIG] ")==1 and '[BCR CONFIG] ["Arma 3","Arma3",222,154089,"Stable",false,"Linux","x64"' in text
    assert " | - | [] | " in text and rows[0][-1]==[] and rows[1][0]=="roster"
    assert len(rows)==7+16*len(MARKS)
    label,start,n,players,bad,shots = rows[2]
    assert label=="summary" and n==16 and not players and not bad and not shots
    arms = ["control","retry","forward","reverse"]
    if case=="orderB":
        arms.reverse()
    dx,dy = (0,45) if case=="orderA" else (-27,36)
    states = {arm:{label:[] for label in MARKS} for arm in arms}
    wp = {}
    for i,(label,arm,owner,form,fire,origin,goal,kind,radius,current,index) in enumerate(rows[3:7]):
        assert label=="waypoint" and arm==arms[i] and owner==2 and form=="WEDGE" and fire=="BLUE"
        assert origin==[3000+300*i,3100,0] and dist(goal[:2],[origin[0]+dx,origin[1]+dy])<.1
        assert kind=="MOVE" and radius==2 and current==index
        wp[arm] = index
    stamps = {}
    ids = {}
    for i,row in enumerate(rows[7:]):
        assert row[0]=="orderState"
        s = State(*row[1:])
        assert s.label==MARKS[i//16] and s.arm==arms[(i%16)//4] and s.index==i%4
        assert stamps.setdefault(s.label,(s.frame,s.t))==(s.frame,s.t)
        assert ids.setdefault((s.arm,s.index),s.uid)==s.uid and s.uid
        assert s.formation_leader in range(-1,4) and s.form_leader in range(-1,4)
        if s.label=="before":
            assert s.command=="MOVE" and s.waypoint==wp[s.arm] and s.distance>25, s
            if s.index==0:
                assert s.mode=="LEADER PLANNED" and not s.ready and 0<=s.error<=1, s
        states[s.arm][s.label].append(s)
    assert len(set(ids.values()))==16
    first,t = stamps["before"]
    assert all(stamps[k]==(first,t) for k in MARKS[:5])
    assert start<t<start+6.2 and 1<=stamps["next"][0]-first<=3
    assert window-.001<=stamps["later"][1]-stamps["next"][1]<window+.3
    return dict(run=worker["run"],worker=worker,case=case,start=start,states=states,stamps=stamps)


def brief(r):
    print(r["run"],r["case"],r["start"],r["stamps"]["before"],r["stamps"]["later"])
    for arm,seq in r["states"].items():
        def field(name):
            return ["".join(str(getattr(s,name)) for s in seq[tag]) for tag in MARKS]
        print(arm,*field("formation_leader"),"other query",*field("form_leader"),
              "ready",*["".join(str(int(s.ready)) for s in seq[tag]) for tag in MARKS])


if __name__=="__main__":
    if not __debug__ or len(sys.argv)<2:
        sys.exit("Use python3 measure.py LOG.rpt ... with assertions enabled.")
    for path in sys.argv[1:]:
        brief(mission(path))
