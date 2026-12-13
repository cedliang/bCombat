"""Check whether a reported destination follows a recent slot and measured velocity."""
from collections import Counter
from math import dist, hypot, isfinite
from pathlib import Path
import sys
from typing import NamedTuple

sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from records import read
from reliability.check import ledger,BASE

GOALS = {"north":[0,55],"eastward":[33,44],"westward":[-33,44]}


class Frame(NamedTuple):
    frame:int
    t:float
    actor:int
    pos:list
    velocity:list
    slot:list
    plan:list
    mode:str
    formation_leader:int
    form_leader:int
    bearing:float
    command:str
    state:str
    task:str
    ready:bool
    waypoint:int


def mission(path):
    path = Path(path)
    worker, = ledger(path.with_suffix(".jsonl"))
    meta,rows = read(path)
    assert meta["topic"]=="formation_plan" and meta["baseline"]==BASE and meta["checkout"]==worker["ref"]
    assert worker["tests"]==worker["passed"]==["test_probe"] and not worker["failed"]
    mode,case,window,cycles,hc = meta["params"]
    assert mode in ("native","normal","detail") and case in GOALS and not hc and cycles==1 and 15<=window<=60
    text = path.read_text()
    native = mode=="native"
    version = '["Arma 3","Arma3",222,154089,"Stable",' + str(not native).lower() + ',"Linux","x64"'
    assert text.count("[BCR CONFIG] ")==1 and "[BCR CONFIG] "+version in text
    assert (" | - | [] | " if native else r" | x\bcombat\addons\main\fsm\danger.fsm | [3,20,0,261124] | 1.25") in text
    assert rows[0][-1]==([] if native else ["true"]*4+["-1" if mode=="detail" else "1250","[]"])
    assert rows[1][0]=="roster"
    controls = []
    if rows[2][0]=="before":
        controls = rows[2:4]
        rows = rows[:2]+rows[4:]
        assert controls[1][0]=="after"
    assert native or controls
    label,end,count,bad,peak,shots,total = rows[2]
    assert label=="summary" and total==5 and not bad and not shots and 0<=peak<25
    assert count==len(rows)-3 and (count-1)%4==0 and (count-1)>window*80
    label,start,frame,n,players,form,owner,fire,wp,current,goal,kind,radius,actors,enemy = rows[3]
    assert label=="order" and n==5 and players==0 and owner==2 and form=="WEDGE" and fire=="BLUE"
    assert wp==current and kind=="MOVE" and radius==2 and dist(goal,GOALS[case])<.1
    assert len(actors)==4 and len({x[0] for x in actors})==4 and all(uid and west and k>=3.9 and not ac for uid,west,k,ac in actors)
    assert enemy[:2]==[True,2] and dist(enemy[2],[0,126])<.3 and window-.001<=end-start<window+.3
    for tag,people in controls:
        assert [a[0] for a in actors]==[p[0] for p in people]
        for uid,init,scope,cache,events in people:
            assert init==scope==bool(not native) and events>=0
            assert not cache or (mode=="normal" and not cache[0] and cache[2]==1250)
    frames = []
    for k in range(4,len(rows),4):
        slice_ = rows[k:k+4]
        assert all(x[0]=="line" for x in slice_)
        team = [Frame(*x[1:]) for x in slice_]
        assert [s.actor for s in team]==list(range(4))
        assert len({(s.frame,s.t,s.waypoint) for s in team})==1
        for s in team:
            assert len(s.slot) in (0,2) and len(s.plan) in (0,2) and len(s.pos)==2 and len(s.velocity)==3
            assert all(isfinite(v) for v in s.slot+s.plan+s.pos+s.velocity)
            assert s.formation_leader in range(-1,4) and s.form_leader in range(-1,4)
        frames.append(team)
    assert frame<=frames[0][0].frame<=frame+2 and start<=frames[0][0].t<=start+.2
    assert 0<=end-frames[-1][0].t<.2
    for a,b in zip(frames,frames[1:]):
        assert a[0].frame+1==b[0].frame and 0<b[0].t-a[0].t<.2
    return dict(run=worker["run"],worker=worker,mode=mode,controls=controls,case=case,frames=frames,start=start,peak=peak,goal=goal)


def fitted(team,member,via,point):
    """Prediction fitted in the northbound pilot. Return an error, not an eligibility test."""
    slot = team[member].slot
    vx,vy = team[via].velocity[:2]
    speed = hypot(vx,vy)
    scale = max(5,50/(3*speed)) if speed>2/3 else 5
    return hypot(slot[0]+scale*vx-point[0],slot[1]+scale*vy-point[1])


def observations(frames,member,lookback=10,*,minimum=3):
    # Keep the velocity and slot simultaneous, and count a point once when it changes.
    via = 1 if member==3 else 0
    for i in range(lookback,len(frames)):
        q = frames[i][member]
        old = frames[i-1][member]
        if q.mode!="FORMATION PLANNED" or not q.plan or not q.slot or dist(q.plan,q.slot)<=minimum:
            continue
        if old.mode==q.mode and old.plan and dist(old.plan,q.plan)<=.03:
            continue
        history = frames[i-lookback:i+1][::-1]
        if any(s.form_leader!=0 or s.formation_leader!=0 or not s.slot
               for team in history for s in (team[member],team[via],team[0])):
            continue
        def error(team,subject,scale):
            p = team[member].slot
            v = team[subject].velocity
            return hypot(p[0]+scale*v[0]-q.plan[0],p[1]+scale*v[1]-q.plan[1])
        def best(subject,scale):
            return min((error(team,subject,scale),j) for j,team in enumerate(history))
        residual,lag = best(via,5)
        # Separate the revised two-frame model and matched alternative references.
        def revised(subject):
            return min((fitted(team,member,subject,q.plan),m) for m,team in enumerate(history[:2]))
        error2,frame = revised(via)
        # Timing control using the two oldest observations in the same eligible history.
        earlier = min(fitted(team,member,via,q.plan) for team in history[-2:])
        yield dict(i=i,actor=member,residual=residual,lag=lag,
                   fit=error2,frame=frame,earlier=earlier,other=revised(member)[0],group=revised(0)[0],
                   advance=dist(q.plan,q.slot),
                   now=error(history[0],via,5),self=best(member,5)[0],leader=best(0,5)[0],
                   four=best(via,4)[0],six=best(via,6)[0],slot=best(via,0)[0])


def brief(r):
    frames = r["frames"]
    print(r["run"],r["mode"],r["case"],len(frames),"peak ms",r["peak"],"last",frames[-1][0].pos)
    if r["controls"]:
        print("owner log lengths at end",[a[-1] for a in r["controls"][-1][1]])
    for j in (1,2,3):
        obs = list(observations(frames,j))
        broad = list(observations(frames,j,minimum=-1))
        print(j,len(obs),{k:sum(s[k]<.01 for s in obs) for k in ("residual","now","self","leader","four","six","slot")},
              "matching lags",dict(Counter(s["lag"] for s in obs if s["residual"]<.01)))
        still = [q for q in (team[j] for team in frames)
                 if q.slot and q.plan and q.mode=="FORMATION PLANNED" and hypot(*q.velocity)<.3
                 and dist(q.pos,q.slot)<2 and dist(q.pos,q.plan)>5]
        print("near slot with far plan",len(still),"max distance",max((dist(q.pos,q.plan) for q in still),default=0))
        print("revised",dict(Counter(s["frame"] for s in obs if s["fit"]<.01)),
              "self",sum(s["other"]<.01 for s in obs),"leader",sum(s["group"]<.01 for s in obs),
              "oldest pair",sum(s["earlier"]<.01 for s in obs),
              "all offsets",sum(s["fit"]<.01 for s in broad),"/",len(broad))


if __name__=="__main__":
    if not __debug__ or len(sys.argv)<2:
        sys.exit("Use python3 measure.py LOG.rpt ... with assertions enabled.")
    for path in sys.argv[1:]:
        brief(mission(path))
