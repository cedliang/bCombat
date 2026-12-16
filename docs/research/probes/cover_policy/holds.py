"""Follow a STOP through later cover decisions, including soldiers who finish without a movement claim."""
import argparse
from collections import defaultdict
import csv
import json
from pathlib import Path

from audit import check
from read import dump


LIVE = {"bench_pressure":{"encounter"}, "bench_basis":{"encounter"}, "bench_march":{"battle","column"},
        "bench_town":{"streetsA","streetsB"}, "bench_updates":{"unchanged","refreshing","drifting"}}
KEY = "run pair build side worker rep trial bench scenario member".split()
BUSY = ("ATTACK","ATTACKFIRE","ATTACK AND FIRE")


def observe(r, rows, moves):
    # The journal gives a previous doStop and a second explicit claim. It
    # does not expose the engine's underlying command stack or its author.
    who = {k:r[k] for k in KEY}
    subject = int(r["member"])
    state = dict(who, travel=int(r["traveled"]), endStop=int(r["endStop"]), free=int(r["free"]),
                 firstScreen=int(r["strict"]), firstTime=r["firstGoal"], stoppedAtEdit=r["stopAtEdit"],
                 decisions=0, locked=0, claims=0, replacements=0, overActive=0, overOther=0,
                 issuedAgain=0, arrivedAgain=0, reachedAgain=0, arrivedAndReached=0,
                 againUnderOrder=0, afterWalk=0)
    earlier, claim, request = None, None, -1
    trips = []
    for when, event, data in rows:
        if event=="owner" and data[0]=="cover":
            if data[1]=="requested":
                request += 1
            if data[1]=="released":
                earlier = None
            if data[1] in ("holding","abandoned") and data[2]=="doStop":
                earlier = (when,data[1],claim)
            continue
        if event=="choice" and earlier:
            if data[16][subject][0] in BUSY and earlier[1]=="holding":
                state["decisions"] += 1
                state["locked"] += data[12]=="locked"
            continue
        if event!="claim":
            continue
        state["claims"] += 1
        check(0<=request<len(moves),who,"claim before admission")
        move = moves[request]
        check(float(move["claimAt"])==when,who,"wrong claim")
        claim = data
        if not earlier:
            continue
        mark, phase, previous = earlier
        earlier = None
        cmd = data[4][subject][0]
        stacked = phase=="holding" and cmd in BUSY
        issued = move["first"]!="na"
        logged = move["arrival"]!="na"
        close = bool(int(move["repeatNear"]))
        state["replacements"] += 1
        if stacked:
            state["overActive"] += 1
            state["issuedAgain"] += issued
            state["arrivedAgain"] += logged
            state["reachedAgain"] += close
            state["arrivedAndReached"] += logged and close
            state["againUnderOrder"] += close and state["travel"]
            state["afterWalk"] += any(t["conditionalWalk"]=="1" for t in moves[:request])
        elif cmd in BUSY:
            state["overOther"] += 1
        trips.append(dict(who, previous=phase, stoppedAt=mark, claimAt=when, gap=round(when-mark,3),
                          anchor=previous[0] if previous else "", earlierSaved=previous[2] if previous else [],
                          command=cmd, active=int(stacked), request=request+1, keep=move["saved"],
                          issue=move["first"], method=move["method"], hop=move["hopKind"],
                          arrival=move["arrival"], screen=int(close), near=move["repeatSeconds"],
                          released=move["handedBack"], ended=move["why"], endStop=state["endStop"],
                          free=state["free"], traveled=state["travel"]))
    check(request+1==len(moves) and state["claims"]==int(r["claimCount"]),who,"claim or admission count")
    return state, trips


def records(root):
    def rows(which):
        with (root/(which+".csv")).open() as f:
            for r in csv.DictReader(f):
                if r["scenario"] in LIVE.get(r["bench"],()):
                    yield tuple(r[k] for k in KEY), r
    events, moves = defaultdict(list),defaultdict(list)
    for key,r in rows("events"):
        if r["event"] in ("owner","choice","claim"):
            events[key].append((float(r["sec"]),r["event"],json.loads(r["data"])))
    for key,r in rows("departures"):
        moves[key].append(r)
    for key,r in rows("members"):
        yield observe(r,events.pop(key,[]),moves.pop(key,[]))
    check(not events and not moves,"unmatched decisions in hand-back review")


if __name__=="__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("tables",type=Path)
    t = ap.parse_args().tables
    actors, tasks = [], []
    for actor, history in records(t):
        actors.append(actor)
        tasks.extend(history)
    dump(t/"prior_holds.csv",actors)
    dump(t/"takeovers.csv",tasks)
    print(len(actors),"live actors,",len(tasks),"claims after an earlier recorded stop")
