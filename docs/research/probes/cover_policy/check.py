"""Exercise the offline reader with known comparisons and damaged copies."""
import argparse
from collections import Counter
import json
import math
from pathlib import Path
import shutil
from tempfile import TemporaryDirectory

from audit import check, HERE, journal, verified
import read
import rebuild
import run


def rejects(fn, detail):
    try:
        fn()
    except (ValueError, KeyError, IndexError):
        return
    raise AssertionError("accepted " + detail)


def historical(paths, pins):
    """Recompute the prior reference from the logs and manifest, including opposite orders."""
    rows = read.collect(paths, pins)["groups"]
    direct = [r for r in rows if r["pair"] in ("A-B", "B-A")]
    actual = Counter()
    for r in direct:
        prefix = (r["scenario"], r["build"])
        if r["scenario"] == "activity" and r["point"]:
            continue
        actual[prefix + ("n",)] += 1
        for field in ("leader", "partner", "groupOK", "bothOrder", "order", "flip"):
            if r[field] != "na":
                actual[prefix + (field,)] += r[field]
        actual[prefix + ("issued",)] += int(r["pStart"] != "na" and r["pStart"] > 0)
        actual[prefix + ("lostAfterFlip",)] += int(r["flip"] and not r["order"])
    for build, overlap, live in [("A", [54, 42, 45, 43, 31], [50, 44, 4]), ("B", [52, 33, 36, 43, 22], [45, 44, 7])]:
        for case, fields, expected in (
            ("overlap", "n leader partner issued groupOK bothOrder", [54, *overlap]),
            ("encounter", "n order groupOK lostAfterFlip", [54, *live]),
            ("activity", "n order", [36, 3]),
        ):
            got = [actual[case, build, k] for k in fields.split()]
            check(got == expected, build, case, fields, got, expected)
            print("Prior", build, case, fields, got)


def damage(path, pins):
    """No file in a measured directory should be touched by a negative control."""
    with TemporaryDirectory() as temp:
        copy = Path(temp) / path.name
        shutil.copytree(path, copy)
        def load():
            return list(verified(copy, pins))
        check(load(), path)
        for file in ("rows.csv", "base-s1.log", "plan.json"):
            f = copy / file
            save = f.read_bytes()
            f.write_bytes(b"")
            rejects(load, "empty " + file)
            f.write_bytes(save)
        pbo = next(copy.glob("*.VR.pbo"))
        data = pbo.read_bytes()
        pbo.write_bytes(data[:-1])
        rejects(load, "truncated PBO")
        rejects(lambda: rebuild.contents(pbo), "bad PBO checksum")
        pbo.write_bytes(data)
        rejects(lambda: read.collect([copy, copy], pins), "duplicate run")
        output = Path(temp) / "derived"
        rejects(lambda: read.convert([copy, copy], pins, output), "partial extraction")
        check(not output.exists(), "left tables from a failed conversion")
        read.convert([copy], pins, output)
        for tag, rows in read.collect([copy], pins).items():
            if rows:
                expected = Path(temp) / f"{tag}.csv"
                read.dump(expected, rows)
                check(expected.read_bytes() == (output / expected.name).read_bytes(), tag, "streamed data changed")
        rejects(lambda: journal(['[X] ["probe",0,0,1,[1,2,"cue",[]]]'], "[X] "), "journal gap")
        entry = json.dumps(["field", 0, 0, 0, [1, 2, "long", ["a" * 1000]]])
        chunks = ["[CP_PART] " + json.dumps([len(entry), i, list(map(ord, entry[i:i+160]))])
                  for i in range(0, len(entry), 160)]
        check(journal(chunks, "[POLICY] ")["field", 0, 0][0][2] == "long", "long entry")
        rejects(lambda: journal(chunks[:-1], "[POLICY] "), "missing last block")
        rejects(lambda: journal(chunks[1:], "[POLICY] "), "missing first block")
    print("Negative controls passed")


def endpoint_sensitivity(archive, pins):
    """Print the old unprompted comparison twice. Never add the inconsistent copy to read.collect."""
    for label in ("direct_return_CEH_Resume","direct_return_Resume_CEH","direct_return_Resume_CEH_repeat"):
        file = archive / "commands" / (label+".json")
        if not file.is_file():
            continue
        source = json.loads(file.read_text())["run"]
        excluded = label=="direct_return_Resume_CEH"
        path = archive / ("calibration" if excluded else "runs") / source
        counts = {}
        disagreements = []
        for key, row, team in verified(path, pins):
            case, _, _, _, turn, _, keep, _ = read.one(team[0],"start")[1]
            check(case=="encounter" and not keep and len(team)==2,path,"expected unprompted pairs")
            start, _ = read.one(team[0],"edit")[1]
            end = [read.one(q,"end")[1] for q in team]
            leader = end[0][0]
            united = all(s[0][1:3]==[0,0] for s in end)
            on_plan = leader[0]=="MOVE" and leader[4][1]=="LEADER PLANNED" and math.dist(leader[4][0][:2],turn[:2])<.15
            both = row["safe"]==row["pSafe"]=="1"
            scores = counts.setdefault(key["build"],Counter())
            scores["n"] += 1
            measured = []
            for j, (state, recorded, *_) in enumerate(end):
                computed = read.gain(start[j][5],state[5],turn)
                if abs(recorded-computed)>=.25:
                    disagreements.append((key["side"],key["worker"],key["trial"],j,recorded,computed))
                measured.append([recorded,computed])
            for kind, distance in zip(("reported","positions"),zip(*measured)):
                order = on_plan and united and min(distance)>10
                scores[kind+"Order"] += order
                scores[kind+"Both"] += order and both
        check(set(counts)=={"CEH","Resume"} and all(v["n"]==54 for v in counts.values()),path)
        check(bool(disagreements)==excluded,path,"calibration changed")
        print("Sensitivity only",label,counts,"discrepancies",disagreements)


def callback_timing(archive, pins):
    """Check the actual two-machine diagnosis against both independent server controls."""
    check(pins["builds"]["ReturnTrace"] == pins["builds"]["RecoveryInitial"], "diagnostic gameplay")
    check(pins["builds"]["Convention"] == pins["builds"]["CEH"], "convention gameplay")
    for label in ("join","independent"):
        path = archive / "checks/trace_route" / (label+".rpt")
        check(run.PINS["ReturnTrace"] in path.with_suffix(".log").read_text(), path)
        returned, changes, legs = {}, {}, {}
        repeat = 1
        for line in path.read_text().splitlines():
            if line.startswith("===== REPEAT "):
                repeat = int(line.split()[2].split("/")[0])
            if "INFO return input " in line:
                vals = json.loads(line.split("INFO return input ")[1][:-1].replace('""','"'))
                owner,frame,t,case,stage,cmd,current,plan,observation = vals[:9]
                k = (repeat,case)
                if stage=="returned":
                    check(owner==2 and current=="JOIN" and frame==observation, k)
                    returned[k] = frame,t,plan
                    changes[k] = []
                if stage=="before" and k in returned:
                    initial,start,old = returned[k]
                    if t-start < 1:
                        changes[k].append((cmd,frame-initial,round(t-start,4),plan[:2]==old[:2]))
            if "INFO departure " in line:
                vals = json.loads(line.split("INFO departure ")[1][:-1].replace('""','"'))
                owner,frame,_,case,member,stage,cmd = vals[:7]
                k = repeat,owner
                if case!="peers" or member!=2:
                    continue
                if stage=="sent" and vals[15]:
                    legs[k] = [frame]
                if k in legs and stage in ("native","check"):
                    legs[k].append((frame-legs[k][0], vals[13][1], cmd))
        for rep in (1,2):
            ordinary = changes[rep,"route"]
            check([event[0] for event in ordinary]==["JOIN","NO CMD"],label,ordinary)
            _,frames,seconds,same = ordinary[1]
            check(same and 0<seconds<=0.12 and (frames>1)==(label=="join"),label,ordinary)
            for case in ("immediate","next","same"):
                check(any(r[0]=="MOVE" for r in changes[rep,case]),label,case)
            print(label, rep, "simulation seconds and frames to JOIN clear",seconds,frames)
        hosts = (2,4) if label=="join" else (2,)
        check(set(legs)=={(i,j) for i in (1,2) for j in hosts},path,legs)
        for (rep,owner),(_,instant,settled) in legs.items():
            empty = label=="join" and owner==2
            expected = (1,"DoNotPlan",-1) if empty else (1,"LEADER PLANNED",2)
            check(instant == expected,label,instant)
            check(settled[1]=="LEADER PLANNED",label,settled)
        print(label,len(legs),"independent second departures checked")


def excluded_positions(archive, pins):
    """Show each failed historical endpoint independent of the experimental branch and print threshold crossings."""
    for path in sorted((archive / "calibration").glob("ab1-*")):
        meta = run.runner.artifacts.read_manifest(path)["metadata"]
        if meta["mission_sha256"] != run.RETURN:
            continue
        missed = []
        for key, _, group in verified(path,pins):
            case, role, _, _, turn, point, keep, _ = read.one(group[0],"start")[1]
            before, _ = read.one(group[0],"edit")[1]
            for i, events in enumerate(group):
                final, recorded, *_ = read.one(events,"end")[1]
                goal = point if keep and (i == 0 or role not in ("individual","offpoint")) else turn
                computed = read.gain(before[i][5],final[5],goal)
                if abs(recorded-computed)>=.25:
                    missed.append((key["side"],case,key["worker"],key["trial"],i,
                                   recorded,computed,(recorded>10)!=(computed>10)))
        check(missed, path, "unexplained displacement exclusion")
        print("Excluded historical endpoints", path.name, "reported, from positions, crosses 10 m",missed)


def late_screen(archive,pins):
    """The last actual destination remains observable after a different proposal was refused."""
    path = archive/"runs"/"ab1-e73e39d18ba6"
    if not path.exists():
        return
    case, = [(key,row,team) for key,row,team in verified(path,pins)
             if key["side"]=="head" and key["scenario"]=="streetsB" and key["worker"]==3 and key["trial"]==0]
    from collections import defaultdict
    result = defaultdict(list)
    read.episode(*case,result)
    key,_,team = case
    actor = result["members"][1]
    tickets = [r for r in result["departures"] if r["member"]==1]
    check(actor["build"]=="A" and actor["strict"]==actor["gapScreen"]==1 and not actor["screenArrival"]
          and len(tickets)==2 and all(r["firstScreen"]=="na" for r in tickets)
          and tickets[1]["first"]=="na" and tickets[0]["release"]<tickets[1]["sec"]<actor["firstGoal"],
          key,"uncredited late screen")
    for name in ("issue","sample","requested","closing"):
        def remove(kind,data):
            return (kind==name or (kind=="owner" and data[0]=="cover" and
                    (data[1]==name or name=="closing" and data[1] in ("abandoned","released"))))
        stripped = [q for q in team[1] if not remove(*q[2:])]
        rejects(lambda: read.screen_credit(stripped,key,actor.copy(),tickets), "missing "+name)
    print("Separate physical screen after timeout and fresh veto verified")


def setups(pins):
    """No observer that wraps initialization may run twice on a server."""
    for panel in sorted(run.ONE_SCENARIO):
        with TemporaryDirectory() as tmp:
            root, _ = rebuild.mission(panel, Path(tmp) / "mission")
            digest = run.runner.artifacts.tree_digest(root)
            check(pins["missions"][digest]["panel"] == panel, panel, "observer fixture")
            cases = run.runner.load_bench_scenarios(["bench_" + panel], mission_dir=root)
            for repeat in (1, 2, 3):
                slots = len(cases) * repeat * 2
                expected = run.runner.plan_bench_repeats(cases, repeat, slots)
                check(all(len(s) == 1 for s in expected) and len(expected) == slots // 2, panel)
                for jobs in (1, 8, 12, slots):
                    check(run.independent_servers(cases, repeat, jobs) == expected, panel, jobs)
    print(len(run.ONE_SCENARIO), "observers with independent server assignments")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("archive", type=Path)
    args = p.parse_args()
    catalog = json.loads((HERE / "pins.json").read_text())
    setups(catalog)
    callback_timing(args.archive,catalog)
    late_screen(args.archive,catalog)
    endpoint_sensitivity(args.archive,catalog)
    excluded_positions(args.archive,catalog)
    historical(sorted((args.archive / "prior" / "runs").glob("ab1-*")), catalog)
    damage(next(iter(sorted((args.archive / "prior" / "runs").glob("ab1-*")))), catalog)
