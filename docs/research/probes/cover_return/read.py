"""Audit the worker journals against analyzer inputs. Export episodes and member outcomes."""
import argparse
import csv
from collections import defaultdict
import json
import math
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT / "tools"))
from benchmark_analysis.manifest import read_manifest, file_digest

# Only the tested combinations. The local build is an export with anchor.sqf.
BUILDS = {
    "445da94faaaf3f3ae8f332da91d2e590fa25884e37068887073ed508775e4f5d": (
        "release", "9ad144b48a22e056dc0c54e07a79a71dbecd2601", "19c6369cca3799f9d80d20159858eece0cf5f834ca2550e5d0d02a9355339c18"),
    "49d6095a3b7f884ca18ae7a61e6735dd0260a6f27027844f8ff965475b76b8b9": (
        "parent", "7bde7bfdfd2d5e95b1862b217be6cb19ce0d8eed", "0226fb0c4e38d505040cdabe5f84d5d4d9ee98314f828f79746d151c8203d06b"),
    "d972e467661e5f4331b19670a27a56d27e02600132bd1fa35852e0f7896e0c71": (
        "merged", "cfe279992dcd8304f523191efba15fa5abc588da", "11c2aa2e07a97ce0d05c8f4e567b1acaf8f60a658caefb018ac568f403e35ec1"),
    "5f7bc7a7076aeb452edea9138c666f04aff7f8017d10dcade9342f3827708253": (
        "anchor", "", "c2190694e68d197bae996e7e7ba384114c01e705a072d115c1c7869e8f5aaea9"),
}
MISSIONS = {"47dc5ca0d531519e2a53c45742d8b145a5151d2b80a8ebd4d11e62873bab3f55": "main",
            "10f814b58242a2595b57ea23ae66b19427a14220b864c72ffac353dbd1a0c705": "confirmation"}


def check(test, label):
    if not test:
        raise ValueError(label)


def read_events(path):
    events = defaultdict(list)
    log = path.read_text()
    check('PASS bench_return"' in log and 'SUITE_DONE total=1 passed=1 failed=0 skipped=0' in log, path)
    for line in log.splitlines():
        if "[RETURN] " not in line:
            continue
        data = line.split("[RETURN] ", 1)[1]
        scenario, trial, member, index, entry = json.loads(data.removesuffix('"').replace('""','"'))
        seq = events[scenario,trial,member]
        check(index == len(seq) and (not seq or entry[1] >= seq[-1][1]), (path, line))
        seq.append(entry)
    return events


def of(events, kind):
    return [(t, data) for t, _, name, data in events if name == kind]


def one(events, kind):
    result, = of(events, kind)
    return result


def towards(start, end, goal):
    return round(math.dist(start[:2], goal[:2]) - math.dist(end[:2], goal[:2]), 3)


def episode(row, events, members, choices):
    name, trial = row["scenario"], int(row["trial"])
    team = [events.pop((name, trial, i)) for i in range(int(row["members"]))]
    leader = team[0]
    start, (case, role, _, north, turn, point, keep, initial) = one(leader,"start")
    edit, (before, clean) = one(leader,"edit")
    check((case, role, str(int(keep))) == (name, row["role"], row["point"]), row)
    check(all(clean) == bool(int(row["clear"])), row)
    key = {k: row[k] for k in ("run", "side", "worker", "build", "scenario", "trial", "rep", "role", "point")}
    focus = float(row["focus"])
    live = role == "live"
    duration = 35 if live else 12
    partner = team[1] if len(team) > 1 else []
    issued = [p[1] for _,p in of(partner, "issue")]
    cues = of(leader,"cue")
    # A claim can precede actual detachment. Insist on both relationships,
    # a real earlier partner command, and a matching, eligible code path.
    prior = any(t < focus for t in issued)
    # When a task ends before the second pass, a pre-existing veto can no
    # longer be inferred from the current command or from the new winner.
    first = cues[0][1] if cues else []
    canceled = (len(cues) > 1 and cues[0][0] < focus and first[8] == 1
                and not any(p[1] < focus for _,p in of(leader,"issue"))
                and not any(t < focus for t,_ in of(leader,"claim")))
    row.update(initialCover=int(bool(first) and first[6]=="cover"), initialAdmit=int(bool(first) and first[8]>0),
               noStartBefore=int(canceled), initialAttached=int(len(team)>1 and initial[1][1:3]==[0,0]))
    at = [data for t,data in cues if t == focus]
    apart = bool(at and prior and initial[1][1:3] == [0,0] and at[0][10][1][1:3] == [1,1] and at[0][1])
    got_back = bool(at and prior and initial[1][1:3] == [0,0] and row["left"] == "1" and row["back"] == "1"
                    and at[0][10][1][1:3] == [0,0])
    releases = [d[2] for _,d in of(leader,"owner") if d[:2] == ["cover", "released"]]
    claims = of(leader,"claim")
    check(int(row["replay"]) == int("doMove prior move" in releases), key)
    first_claim = next((d for t,d in claims if t >= focus), None)
    methods = [d[0] for _,d in of(leader,"issue") if focus <= d[1] < focus + duration]
    veto = canceled and any(cues[0][0] <= t < focus and d[:4] == ["cover", "abandoned", "none", "waypoint return changed"]
               for t,d in of(leader,"owner"))
    options = of(leader,"choice")
    matched = [d for t,d in options if t == focus and d[8:11] == ["ready",True,True] and d[11] == 1]
    flags = [t for t,d in options if d[12] == "isolated"]
    later = any(t > min(flags) and d[3] for t,d in claims) if flags else False
    direct = any(t >= focus and not d[3] and d[2] and math.dist(d[2][:2],north[:2]) < .1
                 and d[4][0][1:4] == [0,0,1] for t,d in claims)
    for t,d in options:
        trigger, source, age, _, pressure, intent, speed, task, search, aligned, alone, peer, status, winner, scores, smoke, roster = d
        choices.append(dict(**key, at=t, trigger=trigger, source=source, age=age, pressure=pressure, intent=intent,
                            speed=speed, task=task, search=search, aligned=int(aligned), alone=int(alone), anchor=peer,
                            status=status, winner=winner, options=" ".join(x[0] for x in scores),
                            smoke=" ".join(smoke), parents=" ".join(f"{x[1]}/{x[2]}" for x in roster)))
    actual = bool(apart and at[0][0] and at[0][2] and at[0][3] and at[0][10][0][1:3]==[0,0])
    linked = [(t,d) for t,d in options if d[8:11]==["ready",True,True] and d[11] == 1]
    strict = [(t,d) for t,d in linked if any(s<t for s in issued) and d[16][1][1:3] == [1,1]]
    row.update(opportunity=int(actual), seconds=round(focus-start,3), anchored=int(bool(strict)),
               offeredMove=int(any(any(k=="cover" for k,v in d[14]) for _,d in strict)),
               selectedMove=int(any(d[13]=="cover" for _,d in strict)),
               focusSearch=int(bool(at) and at[0][9] > 0), busyAtEdit=int(any(not x for x in clean)),
               newClaims=sum(t>=focus for t,_ in claims), exposedAtFocus=int(bool(at) and at[0][0]),
               heldAfter=sum(t >= focus and d[:2] == ["cover", "holding"] for t,d in of(leader,"owner")),
               firstDecline=int(bool(matched) and matched[0][12]=="isolated"),
               protectedMove=int(bool(methods) and float(row["approach"]) >= 2 and int(row["safe"])==1))
    row.update(cues=len(cues), beforeEdit=round(edit-start,3), priorIssue=int(prior), apart=int(apart),
               attachedAgain=int(got_back), qualified=int(apart and bool(matched)), vetoBefore=int(veto),
               linkedEver=int(int(row["linked"])>0), excludedEver=int(bool(flags)), laterShared=int(later),
               firstMethod=methods[0] if methods else "-", shared=int(first_claim[3]) if first_claim else "na",
               saved=int(direct), released=" / ".join(releases), returned=int("doFollow self" in releases),
               gained=int(float(row["approach"]) >= 2), held=int(any(d[:2] == ["cover", "holding"] for _,d in of(leader,"owner"))),
               smokeOffers=sum("offered" in d[15] for _,d in options), shots12=0, holdShots=0, mateShots12=0,
               movedAll=int(float(row["least"])>10), groupOK=int(row["obeyed"]=="1" and row["together"]=="1" and float(row["least"])>10))
    for i, seq in enumerate(team):
        finish, (last, gain, free, counts, stance, suppression) = one(seq,"end")
        stats = dict(counts)
        check(len(of(seq,"issue")) == stats["starts"] and len(of(seq,"shot")) == stats["shots"]
              and len(of(seq,"choice")) == stats["decisions"] and finish - edit > 19, key)
        if not i:
            check(all(float(row[k]) == v for k,v in counts), key)
            check((last[0] == "MOVE" and last[4][1] == "LEADER PLANNED" and
                   math.dist(last[4][0][:2], (point if keep else turn)[:2]) < .1 and gain > 10)
                  == bool(int(row["obeyed"])), key)
        shots = [d for t,d in of(seq,"shot") if focus >= 0 and focus <= t < focus + duration]
        if i == 0:
            row["shots12"] = len(shots)
            row["holdShots"] = sum(d[1] for d in shots)
        if i == 1:
            row["mateShots12"] = len(shots)
        members.append(dict(**key, member=i, before=before[i][0], command=last[0], form=last[1], formation=last[2],
                            mode=last[4][1], destination=last[4][0], clear=int(clean[i]), clean=int(free),
                            gain=gain, westGain=towards(before[i][5],last[5],turn),
                            northGain=towards(before[i][5],last[5],north), dx=round(last[5][0]-before[i][5][0],2),
                            dy=round(last[5][1]-before[i][5][1],2), stance=int(stance), suppressed=int(suppression),
                            focusShots=len(shots), **stats))
    row.update(eligibleRetry=int(veto and actual), t1stamp=round(at[0][4],3) if at else "na",
               finalPeers=" ".join(f"{one(seq,'end')[1][0][1]}/{one(seq,'end')[1][0][2]}" for seq in team),
               mateReplay=int(bool(partner) and dict(one(partner,"end")[1][3])["replay"]==1),
               partnerProgress=int(bool(partner) and one(partner,"end")[1][0][1:3]==[0,0] and
                               one(partner,"end")[1][1]>10),
               westGain=members[-len(team)]["westGain"], northGain=members[-len(team)]["northGain"],
               dx=members[-len(team)]["dx"], dy=members[-len(team)]["dy"])
    return row


def load(run, members, choices):
    meta = read_manifest(run)["metadata"]
    panel = MISSIONS[meta["mission_sha256"]]
    check(meta["server_cfg_sha256"] == "0d64c55dd1b303ed51d90977edeae570cc321b830f4d4c18375cf42aea03a1ef", run)
    check(not meta["checkout"]["dirty"], run)
    check("Run health: every container finished with no fixture failures and no script errors." in
          (run/"report.md").read_text(), run)
    env = meta["environment"]
    check(set(env["arma"]) == {"2.22.154089"} and set(env["cba"]) == {"3.20.0.261124"}, run)
    builds = {}
    for side,b in meta["builds"].items():
        label, rev, pbo = BUILDS[b["mod_sha256"]]
        check((b["revision"] or "") == rev and b["pbo_sha256"] == pbo, (run,b))
        builds[side] = label
    pair = "-".join(sorted(builds.values()))
    workers, journals, expected = {}, {}, set()
    files = {file_digest(p) for p in run.glob("*.VR.pbo")}
    check(files == set(meta["worker_pbos"]), run)
    for i, plan in enumerate(json.loads((run/"plan.json").read_text()),1):
        for k, rep in plan.items():
            sc = k.split("/")[1]
            workers[sc,rep] = i
            for side in builds:
                for j in range(meta["scenarios"][k]["trials"]):
                    expected.add((side,sc,rep,j))
        for side in builds:
            journals[side,i] = read_events(run / f"{side}-s{i}.log")
    with (run/"rows.csv").open() as f:
        for r in csv.DictReader(f):
            side, sc, rep = r["build"], r["scenario"], int(r["rep"])
            expected.remove((side,sc,rep,int(r["trial"])))
            worker = workers[sc,rep]
            r.update(build=builds[side], side=side, run=run.name, worker=worker, pair=pair, panel=panel)
            yield episode(r, journals[side,worker], members, choices)
    check(not expected and all(not x for x in journals.values()), run)


def write(path, rows):
    with path.open("x", newline="") as f:
        headers = list(rows[0]) if rows else (
            "run side worker build scenario trial rep role point at trigger source age pressure intent "
            "speed task search aligned alone anchor status winner options smoke parents").split()
        writer = csv.DictWriter(f, fieldnames=headers)
        writer.writeheader()
        writer.writerows(rows)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("output", type=Path)
    p.add_argument("runs", type=Path, nargs="+")
    args = p.parse_args()
    members, choices = [], []
    check(len(set(r.name for r in args.runs)) == len(args.runs), "duplicate run")
    rows = [row for run in sorted(args.runs) for row in load(run, members, choices)]
    # Pair before aggregating. Matching an observed state is diagnostic.
    # Unmatched assignments still contribute to every unconditional total.
    lanes = defaultdict(list)
    for r in rows:
        lanes[r["run"], r["rep"], r["scenario"], r["trial"]].append(r)
    for key, lane in lanes.items():
        check(len(lane) == 2 and lane[0]["role"] == lane[1]["role"] and lane[0]["point"] == lane[1]["point"], key)
        for r in lane:
            r["matchedVeto"] = int(all(x["eligibleRetry"] for x in lane))
            r["matchedOffer"] = int(all(x["qualified"] and x["opportunity"] for x in lane))
    args.output.mkdir(parents=True)
    for name, table in (("groups",rows),("members",members),("choices",choices)):
        write(args.output / f"{name}.csv",table)
        print(name,len(table))
    groups = defaultdict(list)
    for row in rows:
        arm = row["side"] if row["pair"] == f'{row["build"]}-{row["build"]}' else row["build"]
        groups[row["panel"],row["pair"],arm,row["scenario"],row["role"],row["point"]].append(row)
    table = []
    for k, series in sorted(groups.items()):
        counts = {}
        for field in ("matchedVeto matchedOffer opportunity anchored selectedMove protectedMove mateReplay partnerProgress linkedEver excludedEver laterShared vetoBefore apart attachedAgain qualified saved gained safe "
                      "replay returned clear clean obeyed movedAll together groupOK shots12 mateShots12 holdShots "
                      "decisions searches admits displaced cut smoke smokeOffers deny").split():
            counts[field] = sum(int(r[field]) for r in series)
        for field in ("gain", "least", "screen", "heldTime", "visibleTime"):
            counts[field] = round(sum(float(r[field]) for r in series)/len(series),3)
        table.append(dict(zip(("panel", "pair", "arm", "scenario", "role", "point"),k), n=len(series), **counts))
    write(args.output / "counts.csv",table)


if __name__ == "__main__":
    main()
