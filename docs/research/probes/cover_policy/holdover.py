"""Verify the previous-hold exercise against the original state samples and both physical journeys."""
import argparse
from collections import defaultdict
import csv
import json
import math
from pathlib import Path
import re

from audit import check
from holds import BUSY
from read import dump, gain

ROW = re.compile(r'\[HANDOVER(_END|_PARENTS|_LOG|_EXTRA)?\] (\[.*\])"$')


def route(state, goal):
    plan = state[7]
    return state[0]=="MOVE" and plan[1]=="LEADER PLANNED" and math.dist(plan[0][:2],goal[:2])<.15


def observe(d, tables):
    workers = defaultdict(dict)
    with (tables/"other.csv").open() as f:
        for r in csv.DictReader(f):
            if r["bench"] in ("bench_holdover","bench_stack"):
                key = r["run"],r["side"],r["worker"]
                lane = int(r["trial"])
                check(lane not in workers[key],key,"duplicate case")
                workers[key][lane] = r
    for (run,side,worker), trials in sorted(workers.items()):
        src = d/"runs"/run/f"{side}-s{worker}.log"
        sample = defaultdict(dict)
        log = defaultdict(list)
        for line in src.read_text().splitlines():
            if "[HANDOVER" not in line:
                continue
            m = ROW.search(line)
            check(m,line)
            lane,*values = json.loads(m[2].replace('""','"'))
            if m[1]=="_LOG":
                check(values[0]==len(log[lane]),lane,"owner record order")
                log[lane].append(values[1])
            else:
                check(m[1] not in sample[lane],src,lane,"duplicate")
                sample[lane][m[1]] = values
        check(set(trials)==set(sample)==set(range(9)),src,"lanes")
        for i,r in sorted(trials.items()):
            role, before, withdrawal, after, check_order = sample[i][None]
            name, turning, end, leader, clean, origin, turn, point, issue = sample[i]["_END"]
            parents, = sample[i]["_PARENTS"]
            check(role==name==r["role"] and len(parents)==len(clean)==2,src,i)
            lead = gain(origin[0],leader[6],turn)
            change = gain(origin[1],end[6],point if role=="point" else turn)
            drift = math.dist(origin[1][:2],end[6][:2])
            check(abs(lead-float(r["leaderGain"]))<.15 and abs(change-float(r["gain"]))<.15
                  and abs(drift-float(r["drift"]))<.15,src,i,"displacement")
            ok = lead>10 and route(leader,turn)
            if role=="point":
                kept = parents[1][1:]==[1,1] and route(end,point) and change>10
            elif role=="stop":
                kept = end[0]=="STOP" and drift<1.5
            else:
                kept = parents[1][1:]==[0,0] and route(leader,turn) and change>10
            seen = (role=="stop" and check_order[0]=="STOP" and not check_order[1]
                    or role=="point" and route(check_order,point))
            for field, value in (("leader",ok),("follower",kept),("both",ok and kept),("stopped",end[0]=="STOP"),
                                 ("issue",bool(issue)),("visible",seen),("busy",before[0] in BUSY),
                                 ("owned",before[1] and before[2]>3),("former",before[0] in BUSY and before[1] and before[2]>3)):
                check(int(r[field])==int(value),src,i,field)
            fields = "run bench pair build side worker scenario rep trial role busy owned former mayMove admitted issue visible stopped leader follower both free gain leaderGain drift".split()
            history = [event[2:] for event in log[i] if event[1]=="cover"]
            step = "original panel"
            extra = ["",""]
            if r["bench"]=="bench_stack":
                step = ["untreated","hold","second"][i//3]
                check(r["role"]==["repeat","stop","point"][i%3],src,i,"assessment")
                check(not (step!="second" and int(r["admitted"])),src,i,"unexpected submission")
                extra, = sample[i]["_EXTRA"]
                check(len(extra)==2 and all(bool(causes)!=bool(clean[j]) for j,causes in enumerate(extra)),src,i,"cleanup")
            yield dict({k:r[k] for k in fields}, setup=step, leadDetails=extra[0], memberDetails=extra[1], atStart=before[0], atWithdrawal=withdrawal[0],
                       atNext=after[0], afterInput=check_order[0], atTurn=turning[0], final=end[0],
                       method=issue[0] if issue else "", log=history,
                       initialPlan=before[7], laterPlan=check_order[7], finalPlan=end[7], leadPlan=leader[7],
                       roster=parents, leaderFree=int(clean[0]), memberFree=int(clean[1]),
                       stranding=int(role!="stop" and end[0]=="STOP" and not end[4]))


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("archive",type=Path)
    p.add_argument("tables",type=Path)
    args = p.parse_args()
    rows = list(observe(args.archive,args.tables))
    dump(args.tables/"holdover.csv",rows)
    print(len(rows),"previous hold assignments and controls")
