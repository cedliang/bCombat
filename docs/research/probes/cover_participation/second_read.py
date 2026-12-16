"""Recount the second study and test sensitivity to the first sample of the old benchmark."""
import argparse
from collections import Counter, defaultdict
import csv
from hashlib import sha256
import json
from math import dist
from pathlib import Path
import statistics as st

from checks import require, verify_engine
from historical import checked, first_screen
from study import harness

# Source fingerprints from 2ac6e9b33b4cdcf71bd7aa8f84ea2d97dfe6eec6.
# The second branch used the same paths. Never import or execute its saved files.
SOURCES = {
    "j_overlay.sqf": "27a340405d862b92e1647b338060ac2019e79e30a40eb56484c70852a2c27496",
    "launch.py": "7b45a8b0e552e4e4a4ef358a7f7c4fea3306752a24e62a51a54a4d57f8c9d103",
    "observer.sqf": "21f3b64a36b5c38f22be1cdaba8440ffa9960975570599858aa6b0c3f71946cc",
    "probe.sqf": "2f2c9249bf79bde44d24fa2c93a2721bd021db01c0e63647ff8b5c3da496384d",
    "scene_aj_diag.sqf": "c94d28f542c69851bec44ec9177933bc55be428310910fd19ccc75a60f1cd062",
    "scene_calibrate.sqf": "89b369f0c6fbe46a3ffcf2d96712d61011c61b3cae6b008e33d7e6f3b6ca37aa",
    "scene_posture_combat.sqf": "788cf01b45f721ad49e0167b39a1dd47a47091184427c012014a8f0de6af1d78",
    "scene_posture_neutral.sqf": "fa3e7861e0c7b0c296d7cfc65f825e4b708c08c74f947b044181e7e1bf00096a",
    "scene_same_wall_approach.sqf": "ee06f864e09bd3c6643d7c67931a6c6c7bd69cf88f79d89fefc8f31982482d71",
    "scene_same_wall_matched.sqf": "4a719427baa5dd176cd7a47d6352043af2f6e4f47fda0e7010a9bda9b59f22c7",
    "scene_same_wall_rest.sqf": "ce8d75c76fe0c954122dd5de81042cecf2f9b2f7bdbeafdffc1994e9a87c149d",
    "scene_same_wall_restrictions.sqf": "3171328e75c5999e85fbebd7c839584b87a1555ec6d0cb7febf2d7b423019c18",
}
MANIFEST = "3c17ed4bba8be30e33e7f3bf369541c16afe65a92f100878830a6642a7f3a9bf"


def integrity(source):
    manifest = source/"SHA256SUMS"
    require(sha256(manifest.read_bytes()).hexdigest()==MANIFEST,"different manifest")
    for line in manifest.read_text().splitlines():
        digest,name = line.split("  ",1)
        require(sha256((source/name).read_bytes()).hexdigest()==digest,name)


def write(out,name,rows):
    with (out/name).open('x',newline='') as f:
        c=csv.DictWriter(f,fieldnames=list(rows[0]))
        c.writeheader()
        c.writerows(rows)


def raw(f):
    txt = f.read_text()
    lines = txt.splitlines()
    v = harness.parse_rpt_log(lines)
    require(v.suite_started and v.is_success() and v.passed==["test_probe"],str(f))
    verify_engine(txt)
    return json.loads(lines[0]),[json.loads(s.split('[BCR] ',1)[1]) for s in lines if '[BCR] ' in s]


def get(rows,tag,i):
    return [r for r in rows if r[:2]==[tag,i]]


def metrics(rows, i, start, end):
    # Half open on the game clock. _prot low, torso, head are fields 5..7 of a shot.
    ss=[s for s in get(rows,"shot",i) if not s[3] and start<=s[2]<end]
    obs=get(rows,"obs",i)
    intervals=[(min(end,p[3])-max(start,r[3]),r) for r,p in zip(obs,obs[1:]) if p[3]>start and r[3]<end]
    def seconds(cond):
        return round(sum(dt for dt,o in intervals if cond(o)),4)
    def shots(cond):
        return sum(bool(cond(s)) for s in ss)
    return dict(shots=len(ss),clear05=shots(lambda s:s[9]>.05 and s[10]==1),
        clear50=shots(lambda s:s[9]>.5 and s[10]==1),held=shots(lambda s:s[11]),
        low=shots(lambda s:s[5]==1),torso=shots(lambda s:s[6]==1),head=shots(lambda s:s[7]==1),
        noScreen=shots(lambda s:s[5:8]==[0,0,0]),lowVisibleClear=shots(lambda s:s[5]==1 and s[9]>.5 and s[10]==1),
        torsoVisibleClear=shots(lambda s:s[6]==1 and s[9]>.5 and s[10]==1),
        torsoClearAnyView=shots(lambda s:s[6]==1 and s[10]==1),
        duration=seconds(lambda o:True),torsoSeconds=seconds(lambda o:o[18][1]==1),
        torsoView=seconds(lambda o:o[18][1]==1 and o[21]>.5),
        torsoFreshView=seconds(lambda o:o[18][1]==1 and o[21]>.5 and o[19][1] and 0<=o[19][2]<=1 and o[19][5]<=2 and o[19][5]>=0),
        torsoViewStale=seconds(lambda o:o[18][1]==1 and o[21]>.5 and not (o[19][1] and 0<=o[19][2]<=1)),
        openStill=seconds(lambda o:o[18][:3]==[0,0,0] and o[8]<.3),
        eye=seconds(lambda o:o[21]>.5),eyeFresh=seconds(lambda o:o[19][1] and 0<=o[19][2]<=2),
        hold=seconds(lambda o:o[17][3] and o[14]=='STOP'))


def review(source,out):
    integrity(source)
    lanes,teams,adds,shot_rows=[],[],[],[]
    modes,source_diffs=Counter(),Counter()
    files=sorted(source.rglob('*.rpt'))
    require(len(files)==64,"expected 64 logs")
    for f in files:
        meta,data=raw(f)
        panel=meta['panel']
        require(data[0][0]=="roster" and data[-1][0]=="end","incomplete")
        modes[(meta['mode'],meta['build'].get('pbo_sha256'))]+=1
        if meta['mode']=='detail':
            require(meta['build']['pbo_sha256']=='11c2aa2e07a97ce0d05c8f4e567b1acaf8f60a658caefb018ac568f403e35ec1', 'PBO mismatch')
        for name in ['probe.sqf','observer.sqf','launch.py','scene_'+panel.removesuffix('_aa')+'.sqf']+(['j_overlay.sqf'] if panel.startswith('aj_') else []):
            ar=f.parent/'fixture'/name
            if not ar.exists() or sha256(ar.read_bytes()).hexdigest()!=SOURCES[name]:source_diffs[(panel,name)]+=1
        if meta['light']:continue
        if panel=="posture_combat":
            for lane in [r for r in data if r[0]=='lane']:
                i=lane[1]
                obs=get(data,'obs',i)
                at0=obs[0]
                at13=next(o for o in obs if o[3]>=13.9)
                stat=metrics(data,i,3,14)
                order = get(data,"order",i)
                later = [o for o in obs if o[3]>=17]
                delta = dist(later[0][5][:2],later[-1][5][:2]) if order else None
                for event in get(data,"shot",i):
                    if event[3] or not 3<=event[2]<14: continue
                    shot_rows.append(dict(run=meta["run"],label=lane[2],id=i,at=event[2],low=event[5],torso=event[6],
                                          head=event[7],legacy=event[8],view=event[9],clear=event[10],
                                          claimed=event[11],x=event[15][0],y=event[15][1]))
                lanes.append(dict(postOrder=round(delta,3) if delta is not None else None,
                                  cleared2m=int(delta>=2) if delta is not None else None,run=meta['run'],label=lane[2],id=i,startX=at0[5][0],endX=at13[5][0],initialKnows=at0[19][1],initialAge=at0[19][2],**stat))
        if panel not in ('aj_diag','aj_diag_aa'):continue
        for lane in [r for r in data if r[0]=='lane']:
            _,i,_,team,arm,mirror,role,_=lane
            obs=get(data,'obs',i)
            s=metrics(data,i,0,46)
            require(obs[0][3]==0,"missing start")
            s.update(startLegacy=obs[0][18][3],startLow=obs[0][18][0],startTorso=obs[0][18][1],
                     startHead=obs[0][18][2],legacyStart=role>=2)
            teams.append(dict(run=meta["run"],panel=panel,id=i,team=team,arm=arm,role=role,**s))
            for a in get(data,'jAdd',i):
                choice=next((c for c in get(data,'choose',i) if c[2]>=a[2]),None)
                owners=[o for o in get(data,'owner',i) if o[2]>=a[2]]
                req=next((o for o in owners if o[3][2]=='requested'),None)
                stop=next((o[2] for o in owners if o[2]>a[2] and o[3][2]=="requested"),56)
                held=next((o for o in owners if o[2]<stop and o[3][2]=="holding"),None)
                if held:
                    stop=min(stop,next((o[2] for o in owners if o[2]>=held[2] and o[3][2]=="released"),56))
                start=held[2] if held else None
                def match(p):
                    return bool(p) and len(p)>=2 and dist(a[6][:2],p[:2])<.05
                adds.append(dict(run=meta['run'],id=i,add=a[2],point=a[6],choice=choice[10] if choice else '',
                    choiceAt=choice[2] if choice else None,win=bool(choice and match(choice[12])),
                    requestAt=req[2] if req else None,request=bool(req and match(req[5])),
                    heldAt=held[2] if held else None,endAt=stop if held else None,liveSeconds=round(max(0,min(46,stop)-start),3) if held else None))
    require(source_diffs=={("calibrate","observer.sqf"):2,("calibrate","launch.py"):2,
                           ("aj_diag","j_overlay.sqf"):2},"unexpected fixture discrepancy")
    print(modes,source_diffs)
    write(out,"combat_events.csv",shot_rows)
    write(out,"combat.csv",lanes)
    write(out,'teams.csv',teams)
    write(out,'additions.csv',adds)
    # Use each mission as the unit here. Equal-sized teams occupy fixed sites
    # in both the comparison and the same-build controls.
    actor_file = source/"results/p4/actors.csv"
    actors = list(csv.DictReader(actor_file.read_text().splitlines()))
    contrasts = []
    for run in sorted({r["run"] for r in teams}):
        recorded = [r for r in teams if r["run"]==run]
        table = [r for r in actors if r["run"]==run]
        require({int(r["aid"]) for r in table}=={r["id"] for r in recorded} and
                len(table)==len(recorded)==24,"actor membership")
        def delta(rows,key):
            def value(parity):
                return st.mean(float(r[key]) for r in rows if int(r["team"])%2==parity)
            return round(value(1)-value(0),5)
        contrasts.append(dict(run=run,panel=recorded[0]["panel"],
            reportedTorso=delta(table,"torso_prot_s"),reportedRecent=delta(table,"torso_eye5_s"),
            reportedLive=delta(table,"torso_live_eye_s"),commonTorso=delta(recorded,"torsoSeconds"),
            commonLive=delta(recorded,"torsoView")))
    write(out,"missions.csv",contrasts)
    for label in sorted(set(r['label'] for r in lanes)):
        g=[r for r in lanes if r['label']==label]
        print(label,*[sum(r[k] for r in g) for k in ('shots','clear05','clear50','held','low','torso','head','noScreen','lowVisibleClear','torsoVisibleClear')],*[round(st.mean(r[k] for r in g),3) for k in ("torsoSeconds","torsoView","torsoFreshView","openStill","eyeFresh","hold")])
    for panel in ('aj_diag','aj_diag_aa'):
        for parity in (0,1):
            g=[r for r in teams if r["panel"]==panel and r['team']%2==parity]
            print(panel,parity,len(g),'{:.3f}'.format(st.mean(r['torsoSeconds'] for r in g)),{k:sum(r[k] for r in g) for k in ('shots','low','torso','head','held','lowVisibleClear','torsoVisibleClear','torsoClearAnyView','startLegacy','startLow','startTorso')})
    print("added",len(adds),Counter((a['win'],a['request'],a['heldAt'] is not None)for a in adds))
    print('rear',Counter((r['legacyStart'],r['startLegacy'],r['startLow'],r['startTorso']) for r in teams))


def load_legacy(base,out):
    res=[]
    for m in csv.DictReader((base/"v126/catalog.csv").read_text().splitlines()):
        if m['series']!='openVerified':continue
        path=base/'v126'/m['path']
        require(sha256(path.read_bytes()).hexdigest()==m["digest"],"historical checksum")
        meta,rows=checked(path)
        samples=defaultdict(list)
        for s in rows:
            if s[0]=='live':samples[s[1]].append(s)
        for i,seq in samples.items():
            require(len(seq)==240 and seq[0][3]==0,"legacy clock")
            def openStill(t0):
                return sum(max(0,t-max(s[3],t0)) for t,s in zip([q[3] for q in seq[1:]]+[60],seq) if s[10] and s[7]<.3)
            res.append(dict(run=meta["run"],scene=m["scene"],shadow=int(m['detail']),id=i,role=i%10,
                arm="AJJA"[(i//10+int(m["rotation"])-1)%4],screenAtZero=int(not seq[0][10]),
                sustainedFromZero=int(first_screen(seq)==0),firstOpenTime=next((s[3] for s in seq if s[10]),None),
                **{f'openStillAfter{t}':round(openStill(t),4) for t in (0,1,3,5,10)}))
    write(out,'legacy.csv',res)
    for flag in [True,False]:
        g=[r for r in res if (r["role"]>=2)==flag]
        print('rear' if flag else 'front',len(g),'first poll screen',sum(r['screenAtZero'] for r in g),
              'sustained from zero',sum(r["sustainedFromZero"] for r in g), 'first open median',st.median(r['firstOpenTime']for r in g if r['firstOpenTime'] is not None))
    for scene in ('lots','lotsAA'):
        for shadow in (0,1):
            g=[r for r in res if r['scene']==scene and r['shadow']==shadow]
            print(scene,shadow,'open still seconds delta excluding 0, 1, 3, 5, 10',*[round(st.mean(r[f'openStillAfter{t}']for r in g if r['arm']=='J')-st.mean(r[f'openStillAfter{t}']for r in g if r['arm']=='A'),3) for t in (0,1,3,5,10)])

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("archive",type=Path)
    p.add_argument("out",type=Path)
    args = p.parse_args()
    args.out.mkdir(parents=True)
    review(args.archive/"handoff/comparison",args.out)
    load_legacy(args.archive,args.out)


if __name__=="__main__":
    main()
