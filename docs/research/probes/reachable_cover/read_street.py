"""Opportunity and consequences in moving formations. Keep arrivals separate from screening."""
import argparse
from collections import Counter, defaultdict
from math import dist
from pathlib import Path
from statistics import mean

from design import assignments, ARMS
from evidence import require, one
from measure import checked, first, write_table, paths_from


def validate(meta, data):
    scene = meta["params"][1]
    design = meta["design"][3]
    require(meta["world"] == "Altis" and design == assignments(scene,meta["params"][3],ARMS[:4]), "street plan")
    _,zero,start,early,shadow,damage = one(data,"field")
    _,end,n,shots = one(data,"fieldEnd")
    require(shadow == meta["design"][2] and damage == (scene=="streetDamage") and start <= zero, "wrong live control")
    require(n==240 and 60 <= end-zero < 61 and sum(r[0]=="fired" for r in data)==shots, "clock or shot count")
    for site,arm,group in design:
        rows = [s for s in data if s[0]=="spawn" and s[2]==site]
        require([s[1] for s in rows] == list(range(10*site,10*site+9)) and
                all(s[6]==damage and s[3]==(arm if s[1]%10<6 else "A") for s in rows), "actor layout")
        for actor in range(site*10,site*10+6):
            seq = [r for r in data if r[:2]==["live",actor]]
            require([s[2] for s in seq] == list(range(n)) and all(s[15] for s in seq if s[4])
                    and all(0 < b[3]-a[3] <= .5 and a[4]>=b[4] for a,b in zip(seq,seq[1:])), "bad live samples")
    shadows = [s for s in data if s[0]=="shadow"]
    require(shadow or not shadows, "unexpected replay")
    keys = {(r[1],r[2]):r for r in data if r[0]=="choose"}
    for row in shadows:
        choice = keys[row[1],row[2]]
        require(choice[3]>=zero and choice[4]==choice[5]==row[7]==row[8]
                and (row[3] == design[row[1]//10][1]) == (scene == "streetAA")
                and choice[8] in ("dominated","ready") and row[9], "replay frame, arm or reservation drift")
    if shadow:
        expected = {(r[1],r[2]) for r in keys.values() if r[3]>=zero and r[1]%10<6 and
                    r[8] in ("ready","dominated") and r[7] in ("incoming fire","hit","reconsider")}
        require(expected <= {(r[1],r[2]) for r in shadows}, "missing same-frame replay")


def decisions(meta, data):
    zero = one(data,"field")[1]
    by_id = defaultdict(list)
    for r in data:
        if r[0] in ("choose","apply","option","shadow","live","owner"):
            by_id[r[1]].append(r)
    for actor in sorted(by_id):
        if actor < 0 or actor%10 >= 6:
            continue
        lane = actor//10
        arm = meta["design"][3][lane][1]
        rows = by_id[actor]
        for r in rows:
            if r[0] != "choose" or r[3]<zero:
                continue
            same = [s for s in rows if s[0] in ("shadow","option","apply") and s[2]==r[2]]
            other = first(same,lambda s:s[0]=="shadow")
            applied = first(same,lambda s:s[0]=="apply")
            changed = None if not other else int(r[17] != other[4] or
                          bool(r[19] and other[6] and dist(r[19][:2],other[6][:2]) > .15))
            opts = [o for o in same if o[:1]==["option"] and o[3]=="cover"]
            dest = first(opts,lambda s:s[5] == r[19])
            elapsed = r[3]-zero
            # Require at least one living opponent for an independent screen.
            observations = [s for s in rows if s[0]=="live" and s[3] >= elapsed-.001 and s[3] <= elapsed+11.1]
            protected = None
            if dest:
                since = None
                protected = 0
                for s in observations:
                    if not s[4] or s[11]==0:
                        break
                    if s[10] or dist(r[19][:2],s[5][:2])>2.2:
                        since = None
                    elif since is not None:
                        if s[3]-since >= .999:
                            protected = 1
                    elif s[3] <= elapsed+10:
                        since = s[3]
            yield dict(run=meta["run"],scene=meta["params"][1],rotation=meta["params"][3],site=lane,id=actor,
                arm=arm,at=round(elapsed,3),trigger=r[7],order=r[11],speed=r[13],source=r[10],search=r[8],
                choice=r[17],score=r[18],goal=r[19],outdoor=sum(o[6]==2 for o in opts),
                smoke=r[22],smokeOption=int(any(s[0]=="option" and s[3]=="smoke" for s in same)),
                building=sum(o[6]==1 for o in opts),newOffered=sum(o[8]>=0 for o in opts),
                newChosen=int(bool(dest and dest[8]>=0)),chosenType=dest[6] if dest else None,
                otherChoice=other[4] if other else None,otherGoal=other[6] if other else None,changed=changed,
                outcome=applied[4] if applied else None,admission=applied[5] if applied else None,
                ms=r[6],frame=r[4],sustain=protected,observed=int(bool(observations and
                observations[-1][3]-elapsed>=10.75 and observations[-1][4] and observations[-1][11]>0)))


def teams(meta, data, choices):
    zero = one(data,"field")[1]
    rotation = meta["params"][3]
    for site,arm,positions in meta["design"][3]:
        rows = [r for r in data if r[0] in ("pass","fired","live","dead","owner","spawn")
                and r[1]//10==site and r[1]%10<6]
        seq = [s for s in rows if s[0]=="live" and s[4]]
        alive = [s for s in seq if s[11]>0]
        advances = []
        for actor in range(site*10,site*10+6):
            observations = [s[6] for s in seq if s[1]==actor]
            if observations:
                advances.append(observations[0]-observations[-1])
        scores = [s for s in choices if s["site"]==site]
        replay = [s for s in scores if s["changed"] is not None]
        owners = [e[2] for e in rows if e[0]=="owner" and e[2][0]>=zero]
        group = (site+rotation-1)%4
        yield dict(run=meta["run"],scene=meta["params"][1],rotation=rotation,site=site,set=positions,arm=arm,
              contrast=["A","G","G","A"][group],shadow=int(meta["design"][2]),roster=6,aliveSamples=len(seq),
              opposed=len(alive),exposed=sum(s[10] for s in alive),exposure=mean(s[10] for s in alive) if alive else None,
              still=sum(s[7]<.3 and s[10] for s in alive),separated=sum(s[9]>20 for s in seq),
              gain=mean(advances) if advances else None,observed=len(advances),
              noStimulus=int(not any(s[0]=="pass" for s in rows)),passes=sum(s[0]=="pass" for s in rows),
              dead=sum(s[0]=="dead" for s in rows),early=sum(s[0]=="fired" and s[2]<zero for s in rows),
              shots=sum(s[0]=="fired" and s[2]>=zero and not s[3] for s in rows),
              decisions=len(scores),replays=len(replay),changed=sum(s["changed"] for s in replay),
              searched=sum(s["search"]=="ready" for s in scores),outdoor=sum(s["outdoor"]>0 for s in scores),
              added=sum(s["newOffered"]>0 for s in scores),selected=sum(s["newChosen"] for s in scores),
              move=sum(s["outcome"]=="move" for s in scores),smoke=sum(s["outcome"]=="smoke" for s in scores),
              requested=sum(e[2]=="requested" for e in owners),arrived=sum(e[2] in ("arrived","holding") for e in owners),
              timedOut=sum(e[5]=="timed out" for e in owners),lost=sum(e[2]=="abandoned" for e in owners),
              released=sum(e[2]=="released" for e in owners),cutoff=sum(s[2]==239 and s[12] for s in seq))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out",type=Path)
    parser.add_argument("inputs",type=Path,nargs="+")
    args = parser.parse_args()
    args.out.mkdir(parents=True,exist_ok=False)
    decisions_all, teams_all, seen = [],[],set()
    for path in paths_from(args.inputs):
        meta, data = checked(path)
        key = (meta["params"][1],meta["params"][3],meta["design"][2])
        require(key not in seen,"duplicate input")
        seen.add(key)
        choices = list(decisions(meta,data))
        decisions_all.extend(choices)
        teams_all.extend(teams(meta,data,choices))
    write_table(args.out/"decisions.csv",decisions_all)
    write_table(args.out/"teams.csv",teams_all)
    pairs = []
    print(len(seen),"missions")
    for scene,shadow in sorted({(s["scene"],s["shadow"]) for s in teams_all}):
        subset = [s for s in teams_all if (s["scene"],s["shadow"])==(scene,shadow)]
        for run in sorted(set(s["run"] for s in subset)):
            first_set = [s for s in subset if s["run"]==run and s["contrast"]=="A"]
            second_set = [s for s in subset if s["run"]==run and s["contrast"]=="G"]
            row = dict(scene=scene,shadow=shadow,run=run)
            for k in ("gain","exposure","dead","shots","arrived","move","changed","selected"):
                if all(s[k] is not None for s in first_set+second_set):
                    row[k] = mean(s[k] for s in second_set)-mean(s[k] for s in first_set)
                else:
                    row[k] = None
            pairs.append(row)
        print(scene,shadow,len(subset),{k:sum(s[k] for s in subset)
              for k in ("noStimulus","dead","shots","searched","outdoor","replays","changed","added","selected","move","arrived")})
    write_table(args.out/"pairs.csv",pairs)


if __name__ == "__main__":
    main()
