"""Trace a stale six-member formation plan to the earlier detour that could have supplied it."""
import argparse
from collections import defaultdict
import csv
import json
import math
from pathlib import Path

from audit import check
from read import dump

ID = "run pair side build worker bench scenario rep trial".split()


def previous(team, frame, owner, point):
    """Tentative peer observations from other journals. No ordering assumption inside an engine frame."""
    anchored, attached, others, tied = [], [], [], []
    for i, log in enumerate(team):
        if i == owner:
            continue
        history = [(f, kind, data) for _,f,kind,data in log if f <= frame]
        if not history:
            continue
        last, kind, claim = history[-1]
        if last == frame:
            tied.append(i)
        elif kind == "claim":
            if claim[0] == owner:
                anchored.append(i)
            elif claim[3] and claim[2][:2] == point[:2] and claim[4][owner][1:3] == [i,i]:
                attached.append(i)
            else:
                others.append(i)
    return dict(anchored=anchored, priorLeader=attached, other=others, tied=tied,
                named=int(bool(anchored)), led=int(bool(attached)),
                related=int(bool(anchored or attached)))


def carriers(root):
    def rows(name):
        with (root / (name+".csv")).open() as f:
            for r in csv.DictReader(f):
                if r["bench"] in ("bench_march","bench_town") and r["scenario"] != "battle":
                    yield tuple(r[k] for k in ID), r
    wanted = {k:r for k,r in rows("groups") if int(r["oldCarriers"])}
    crews = defaultdict(list)
    events = defaultdict(lambda: [[] for _ in range(6)])
    for k, m in rows("members"):
        if k in wanted:
            crews[k].append(m)
    for k, e in rows("events"):
        if k not in wanted or e["event"] not in ("claim","owner"):
            continue
        data = json.loads(e["data"])
        if e["event"]=="owner" and (data[0]!="cover" or data[1] not in ("released","abandoned")):
            continue
        events[k][int(e["member"])].append((float(e["sec"]), int(e["logFrame"]), e["event"], data))

    for k, g in wanted.items():
        crew = crews[k]
        check([m["member"] for m in crew] == list("012345"), k, "roster")
        count = n = 0
        for i, m in enumerate(crew):
            followed = json.loads(m["carryingOld"])
            if not followed:
                continue
            count += 1
            n += len(followed)
            observed = json.loads(m["destination"])
            check(m["command"]=="MOVE" and m["mode"]=="LEADER PLANNED" and all(
                crew[j]["form"] == crew[j]["formation"] == str(i) and
                crew[j]["endResult"]=="old goal instead" for j in followed), k, "supplying plan")
            row = dict(zip(ID,k,strict=True), member=i, leader=int(i==0), point=observed,
                       recipients=followed, people=len(followed), replays=m["replayed"], flip=m["flip"])
            log = events[k][i]
            ends = [j for j,(_,_,e,d) in enumerate(log) if e=="owner" and d[1:3]==["released","doMove prior move"]]
            check(len(ends)==int(m["replayed"]), k)
            row["replayMatches"] = 0
            if ends:
                end = ends[-1]
                claims = [j for j,(_,_,e,d) in enumerate(log[:end]) if e=="claim"]
                check(claims, k, "replay without claim")
                j = claims[-1]
                t, frame, _, claim = log[j]
                saved = claim[2]
                row.update(at=t, frame=frame, replayAt=log[end][0], saved=saved, shared=int(claim[3]),
                           size=claim[4][i][3], laterClaim=int(any(e=="claim" for _,_,e,_ in log[end:])))
                if saved and math.dist(saved[:2],observed[:2]) < .15:
                    back = [s for s,_,e,d in log[:j] if e=="owner" and d[1:3]==["released","doFollow self"]]
                    row.update(replayMatches=1, sinceSelf=round(t-back[-1],3) if back else "",
                               recent=int(bool(back and t-back[-1] < 10)),
                               **previous(events[k],frame,i,saved))
            yield row
        check(count == int(g["oldCarriers"]) and n == int(g["turnToOld"]), k, "coverage")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("tables", type=Path)
    args = cli.parse_args()
    out = list(carriers(args.tables))
    dump(args.tables/"carriers.csv",out)
    print(len(out), "obsolete plans for",sum(x["people"] for x in out),"original actors")
