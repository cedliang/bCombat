"""Preserve each regression lane and its untouched control, including failed repeats."""
from collections import defaultdict
import argparse
import json
import math
from pathlib import Path
import re

from audit import check
from qualification import HEADER
from read import dump
from run import PINS

RESULT = re.compile(r'INFO route launch (\d+) (\w+) edit (-?\d+) first (\[.*?\]) peak (\S+) '
                    r'release (.*?) refusal (.*?) result/control (\[.*\]) clean (\[.*\])"')
PHASE = re.compile(r'INFO group transfer (out|back) ([-.\d]+) s, within (\d+) s (true|false)')
RENEWED = re.compile(r'INFO renewed cover (\d+) (\w+) issue (\S+) hop (\w+) first (\S+) at (\S+) by deadline (\w+)')
POINT = re.compile(r'INFO point travel (\d+) (\w+) member (\d+) at (\S+) s gain (\S+) order (\[.*\]) '
                   r'first (\[.*\]) home (\[.*\]) pos (\[.*\])"$')

DUTY = re.compile(r'INFO paired duty (\d+) (\w+) member ([01]) gain (\S+) plan (\[.*?\]) roster (\[.*\])"$')
ORDER_CASES = ("leader", "waiting", "earlier", "personal", "different", "route")


PLAYED = re.compile(r'INFO playing (\d+) (whole|partial) (\w+) time (\S+) stride (\S+) first (\[.*\])"$')
FINISHED = re.compile(r'INFO stride end (\d+) (whole|partial) (\w+) member ([01]) gain (\S+) plan (\[.*\]) roster (\[.*\])"$')
STRIDE_CASES = ("personal", "team", "steady", "refresh")


def strides(root):
    """Keep every assignment, even if the requested animation never played."""
    tags = {v:k for k,v in PINS.items()}
    for path in sorted((root/"checks").glob("*/*.rpt")):
        checkout = path.with_suffix(".log").read_text()
        head = re.search(r"^\+ git rev-parse HEAD\n([a-f0-9]{40})$",checkout,re.M)
        rep, worker = 1, 1
        starts, ends = {}, defaultdict(dict)
        for line in path.read_text().splitlines():
            h = HEADER.match(line)
            if h:
                rep, worker = int(h[1] or 1), int(h[3])
                continue
            if "INFO playing " in line:
                match = PLAYED.search(line)
                check(match,path,line)
                owner,method,case,second,approach,raw = match.groups()
                event = json.loads(raw.replace('""','"'))
                tag = rep,worker,owner,method,case
                check(tag not in starts and case in STRIDE_CASES and event[0]=="hop" and float(approach)>=1,
                      path,tag,"method")
                starts[tag] = dict(played=1,at=second,approach=approach,origin=event[2],target=event[3],shared=int(event[5]))
            elif "INFO stride end " in line:
                match = FINISHED.search(line)
                check(match,path,line)
                owner,method,case,index,amount,raw,roster = match.groups()
                i = int(index)
                plan, team = [json.loads(x.replace('""','"')) for x in (raw,roster)]
                key = rep,worker,owner
                check(case in STRIDE_CASES and (method,case,i) not in ends[key],path,key,line)
                ends[key][method,case,i] = plan,team,float(amount)
        for (rep,worker,owner), trials in ends.items():
            check(len(trials)==16 and head, path, rep, worker, "stride roster")
            for (method,case,i), (plan,team,gain) in trials.items():
                x = 1530+1900*STRIDE_CASES.index(case)
                y = 2450+3650*int(method=="partial")
                fixed = case=="team" or (case=="personal" and i==0)
                goal = [x,y+510] if fixed else [x-400,y+110]
                start = starts.get((rep,worker,owner,method,case),dict(played=0))
                carrier,other = team[i][1:]
                active = (carrier in (0,1) and carrier==other and team[carrier][0]=="MOVE"
                          and plan[1]=="LEADER PLANNED" and math.dist(plan[0][:2],goal)<.1)
                yield dict(folder=path.parent.name,label=path.stem,arm=tags[head[1]],repeat=rep,worker=worker,
                           machine=owner,method=method,case=case,actor=i,**start,point=int(fixed),goal=goal,
                           plan=plan,roster=team,correct=int(active),gain=gain,traveled=int(active and gain>10))
            for method,case,i in trials:
                if i==0:
                    starts.pop((rep,worker,owner,method,case),None)
        check(not starts,path,"unmatched actual stride")


ANCHOR_DUTY = re.compile(r'INFO anchor duty (\d+) (\w+) member ([012]) gain (\S+) plan (\[.*\]) roster (\[.*\])"$')
ANCHOR_CASES = ("same","distinct","route")


SOLO = re.compile(r'INFO solo convention (\d+) (\w+) (detour|control) gain (\S+) goal (\[.*?\]) plan (\[.*\])"$')
SOLO_CASES = ("route","matching","different","replacement","locked")


def solo_duties(root):
    """Reconstruct both the private duty and the proposed editable duty in the solo comparison."""
    for path in sorted((root/"checks/convention_checks").glob("*.rpt")):
        source = path.with_suffix(".log").read_text()
        check("+ git rev-parse HEAD\n"+PINS["Convention"]+"\n" in source, path, "test-only revision")
        rep, worker = 1, 1
        seen = defaultdict(set)
        for line in path.read_text().splitlines():
            part = HEADER.match(line)
            if part:
                rep,worker = int(part[1] or 1),int(part[3])
                continue
            if "INFO solo convention " not in line:
                continue
            m = SOLO.search(line)
            check(m,path,line)
            machine,case,arm,amount,goal,plan = m.groups()
            who = rep,worker,machine
            check(case in SOLO_CASES and (case,arm) not in seen[who],path,line)
            seen[who].add((case,arm))
            x = 875 + SOLO_CASES.index(case)*1850 + 710*int(arm=="control")
            east,turn = [x+330,5440],[x-420,5385]
            original = {"matching":[x,5770],"different":[x+120,5770],"replacement":east}.get(case,turn)
            proposal = turn if case=="matching" and arm=="detour" else original
            actual = json.loads(plan.replace('""','"'))
            check(json.loads(goal)[:2]==proposal, path,line, "designated endpoint")
            planned = actual[1]=="LEADER PLANNED"
            matches = planned and math.dist(actual[0][:2],proposal)<.1
            yield dict(folder=path.parent.name,label=path.stem,build="Convention",repeat=rep,worker=worker,
                       machine=machine,case=case,arm=arm,original=original,proposal=proposal,plan=actual,
                       originalPlan=int(planned and math.dist(actual[0][:2],original)<.1),
                       matches=int(matches),gain=amount,traveled=int(matches and float(amount)>10))
        for batch, rows in seen.items():
            check(len(rows)==10,path,batch,"incomplete solo panel")


def anchor_duties(root):
    """Recalculate the three recipients' goals, allowing different leaders for the two followers."""
    builds = {v:k for k,v in PINS.items()}
    for path in sorted((root/"checks").glob("*/*.rpt")):
        source = path.with_suffix(".log").read_text()
        sha = re.search(r"^\+ git rev-parse HEAD\n([a-f0-9]{40})$", source, re.M)
        rep, worker = 1, 1
        seen = defaultdict(set)
        for line in path.read_text().splitlines():
            part = HEADER.match(line)
            if part:
                rep,worker = int(part[1] or 1),int(part[3])
                continue
            if "INFO anchor duty " not in line:
                continue
            m = ANCHOR_DUTY.search(line)
            check(m and sha,path,line)
            machine,case,index,amount,raw,roster = m.groups()
            who = rep,worker,machine
            i = int(index)
            plan,team = [json.loads(x.replace('""','"')) for x in (raw,roster)]
            check(case in ANCHOR_CASES and len(team)==3 and (case,i) not in seen[who],path,line)
            seen[who].add((case,i))
            x = 1780 + 2500*ANCHOR_CASES.index(case)
            point = case!="route" and i==0
            goal = [x+(90 if case=="distinct" else 0),5990] if point else [x-360,5650]
            parent,other = team[i][1:]
            on_plan = (parent in (0,1,2) and parent==other and team[parent][0]=="MOVE"
                       and plan[1]=="LEADER PLANNED" and math.dist(plan[0][:2],goal)<.1)
            yield dict(folder=path.parent.name,label=path.stem,arm=builds[sha[1]],repeat=rep,worker=worker,
                       machine=machine,case=case,member=i,point=int(point),goal=goal,plan=plan,roster=team,
                       onPlan=int(on_plan),gain=amount,traveled=int(on_plan and float(amount)>10))
        for batch,rows in seen.items():
            check(len(rows)==9,path,batch,"incomplete recipient set")


def duties(root):
    """Recheck the new regression's plans from the actual carrier for both soldiers."""
    builds = {v: k for k, v in PINS.items()}
    for path in sorted((root / "checks").glob("*/*.rpt")):
        source = path.with_suffix(".log").read_text()
        sha = re.search(r"^\+ git rev-parse HEAD\n([a-f0-9]{40})$", source, re.M)
        repeat, shard = 1, 1
        results = defaultdict(dict)
        for line in path.read_text().splitlines():
            part = HEADER.match(line)
            if part:
                repeat, shard = int(part[1] or 1), int(part[3])
            if "INFO paired duty " not in line:
                continue
            m = DUTY.search(line)
            check(m, path, line)
            machine, case, member, gain, plan, roster = m.groups()
            group = results[repeat, shard, int(machine)]
            key = case, int(member)
            check(key not in group and case in ORDER_CASES, path, key)
            group[key] = float(gain), json.loads(plan.replace('""','"')), json.loads(roster.replace('""','"'))
        for (rep, worker, machine), trials in sorted(results.items()):
            check(len(trials) == 2 * len(ORDER_CASES), path, rep, worker, "incomplete duty record")
            for (case, member), (gain, plan, roster) in trials.items():
                private = case in ("personal", "different")
                expected_carrier = member if private else 0
                turn = case == "route" or (private and member == 1)
                x = 920 + 1150 * ORDER_CASES.index(case)
                goal = [x - 380, 6710] if turn else [x + (150 if case == "different" else 0), 7100]
                command, first, second = roster[member]
                check(roster == trials[case, 1 - member][2], path, rep, worker, case, "different rosters")
                actual = trials[case, first][1] if first in (0, 1) else []
                on_plan = (first == second == expected_carrier and roster[first][0] == "MOVE"
                           and actual[1] == "LEADER PLANNED" and math.dist(actual[0][:2], goal) < .15)
                yield dict(folder=path.parent.name, label=path.stem, arm=builds.get(sha[1], "") if sha else "",
                           repeat=rep, worker=worker, machine=machine, case=case, member=member,
                           duty="turn" if turn else "individual" if private else "team", goal=goal, gain=gain,
                           command=command, parents=[first, second], expectedCarrier=expected_carrier,
                           plan=plan, carrierPlan=actual, onPlan=int(on_plan), traveled=int(on_plan and gain > 10))


RECENT = re.compile(r'INFO recent return (\d+) (\w+) initial (.*?) pending (true|false)"$')
NEXT = re.compile(r'INFO recent duty (\d+) (\w+) leader (\S+) movement (\[.*\]) partner (.*?) drift (\S+)"$')


def recent_returns(root):
    """Read the original nine assignments, including the same executable test on the parent."""
    order = ("route","immediate","next","same","distinct","leave","expire","cancel","late")
    builds = {v: k for k, v in PINS.items()}
    for path in sorted((root / "checks").glob("*/*.rpt")):
        log = path.read_text()
        if "INFO recent return " not in log:
            continue
        source = path.with_suffix(".log").read_text()
        sha = re.search(r"^\+ git rev-parse HEAD\n([a-f0-9]{40})$", source, re.M)
        check(sha and sha[1] in builds, path, "recent test checkout")
        rep, worker = 1, 1
        initial, end = {}, {}
        for line in log.splitlines():
            part = HEADER.match(line)
            if part:
                rep,worker = int(part[1] or 1),int(part[3])
            for regex, store in ((RECENT,initial),(NEXT,end)):
                hit = regex.search(line)
                if hit:
                    key = rep,worker,int(hit[1]),hit[2]
                    check(key not in store and key[3] in order,path,key)
                    store[key] = hit.groups()[2:]
        check(initial.keys()==end.keys() and len(end)==len(order)*len({k[:3] for k in end}),path,"missing return")
        for (rep,worker,machine,case), (gain, movement, partner, drift) in sorted(end.items()):
            command, observed = initial[rep,worker,machine,case]
            index = order.index(case)
            x,y = 1250 + 2800*(index%3), 1050 + 2700*(index//3)
            turn = case in ("route","expire","cancel")
            expected = [x-380,y+125] if turn else [x+170*(case=="distinct"),y+500]
            current, plan, target = json.loads(movement.replace('""','"'))
            check(math.dist(target[:2],expected)<.15,path,case,"changed goal")
            matches = current=="MOVE" and plan[1]=="LEADER PLANNED" and math.dist(plan[0][:2],expected)<.15
            yield dict(folder=path.parent.name,label=path.stem,arm=builds[sha[1]],repeat=rep,worker=worker,
                       machine=machine,case=case,first=command,recent=int(observed=="true"),
                       duty="turn" if turn else "personal",goal=expected,command=current,plan=plan,
                       gain=float(gain),leaderOK=int(matches and float(gain)>10),partner=partner,
                       drift=float(drift),partnerOK=int(partner=="STOP" and float(drift)<1))


def group_changes(root):
    path = root / "checks/membership/first.rpt"
    records = []
    expected = [(0, 1), (1, 1), (0, 1), (1, 1), (0, 0), (1, 0)]
    completed = []
    for line in path.read_text().splitlines():
        header = HEADER.match(line)
        if header:
            repeat = int(header[1])
            continue
        if "INFO membership at return " in line:
            raw = line.split("INFO membership at return ", 1)[1].removesuffix('"')
            before, now, n, count, (data,) = json.loads(raw)
            previous, member, frame, local, own, during, roster = data
            check(count == n+1 and frame == before == now and local and own and member not in roster
                  and expected[n] == (previous, member), repeat, data)
            records.append(dict(repeat=repeat, event=n, oldGroup=previous, subject=member,
                                start=before, callback=frame, returned=now, groupDuring=during, oldRoster=roster))
        if "INFO membership final " in line:
            final = json.loads(line.split("INFO membership final ", 1)[1].removesuffix('"'))
            check(len(final) == 6 and [x[2] for x in final] == [r["callback"] for r in records[-6:]], repeat)
            completed.append(repeat)
    check(completed == [1,2,3,4] and len(records) == 24, "missing group probes")
    return records


def cases(root):
    labels = {v: k for k, v in PINS.items()}
    groups, samples, clocks = defaultdict(set), [], []
    timings, travel = [], defaultdict(dict)
    for file in sorted((root / "checks").glob("*/*.rpt")):
        source = file.with_suffix(".log").read_text()
        match = re.search(r"^\+ git rev-parse HEAD\n([a-f0-9]{40})$", source, re.M)
        build = match[1] if match else ""
        repeat, shard = 1, 1
        diagnostic = {}
        mounted = re.search(r'^\{"build": .+?"revision": "([0-9a-f]{40})".+\}$', source, re.M)
        runtime = mounted[1] if mounted else build
        for line in file.read_text().splitlines():
            part = HEADER.match(line)
            if part:
                repeat, shard = int(part[1] or 1), int(part[3])
                continue
            if "INFO renewed cover " in line:
                result = RENEWED.search(line)
                check(result, file, line)
                machine, case, issue, hop, first, at, timely = result.groups()
                timings.append(dict(folder=file.parent.name, label=file.stem, arm=labels.get(runtime, ""),
                                    repeat=repeat, worker=shard, machine=machine, case=case, issue=issue,
                                    hop=int(hop=="true"), first=first, seconds=at, early=int(timely=="true")))
            if "INFO point travel " in line:
                result = POINT.search(line)
                check(result, file, line)
                machine, stage, member, at, gain, *raw = result.groups()
                order, parents, home, position = [json.loads(x.replace('""','"')) for x in raw]
                carrier = home[1] == "MOVE" and home[2][1] == "LEADER PLANNED" and math.dist(
                    home[2][0][:2], order[2][:2]) < 0.1
                check(carrier == home[0], file, line, "different carrier plan")
                records = travel[file, repeat, shard, machine, stage]
                i = int(member)
                check(i not in records and 0 <= i < 5 and len(parents) == 2, file, line, "point recipient")
                records[i] = dict(folder=file.parent.name, label=file.stem, arm=labels.get(runtime, ""),
                                  repeat=repeat, worker=shard, machine=machine, stage=stage, seconds=at,
                                  role=["immediate", "array", "array", "before", "before"][i],
                                  member=int(i in (2,4)), gain=gain, goal=order[2], position=position,
                                  command=order[0], plan=order[1], carrier=home[2], parents=parents,
                                  traveled=int(carrier and all(parents) and float(gain) > 10))
            if "INFO unscheduled start " in line:
                data = line.split("INFO unscheduled start ", 1)[1].removesuffix('"').replace('""', '"')
                owner, lane, answer, first, stride, boundary = json.loads(data)
                item = repeat, shard, str(owner), lane
                check(item not in diagnostic and len(boundary) == 4, file, item)
                probe = dict(hopBoundary=int(boundary[3]), stride=stride, inspected=int(bool(answer)))
                if answer:
                    result, began, age, moved, tick, frame, origin, location = answer
                    check(abs(moved - math.dist(origin[:2], location[:2])) < .025, file, item, "movement")
                    probe.update(hopResult=result, hopBegan=int(began), probeAge=age, probeDistance=moved,
                                 frameTime=tick, checkFrame=frame)
                diagnostic[item] = first, probe
            if "INFO route launch " in line:
                result = RESULT.search(line)
                check(result, file, repeat, line)
                owner, lane, frame, first, peak, handback, veto, pair, cleanup = result.groups()
                a, b = json.loads(pair.replace('""', '"'))
                early, clean = json.loads(cleanup)
                actual = json.loads(first.replace('""', '"'))
                k = (file, repeat, shard, owner)
                check(lane not in groups[k], k, lane)
                groups[k].add(lane)
                samples.append(dict(folder=file.parent.name, label=file.stem, checkout=build, arm=labels.get(runtime, ""),
                                    repeat=repeat, worker=shard, machine=owner, case=lane,
                                    editFrame=frame, first=actual[0] if actual else "",
                                    issuedFrame=actual[2] if actual else "", peak=peak, release=handback, veto=veto,
                                    obeyed=int(a[0]), gain=a[1], control=int(b[0]), controlGain=b[1],
                                    roster=int(a[2] == b[2]), earlyClear=int(early), clean=int(clean)))
                item = repeat, shard, owner, lane
                if item in diagnostic:
                    first, probe = diagnostic.pop(item)
                    check(first == actual, file, item, "conflicting issue")
                    samples[-1].update(probe)
                elif file.parent.name.startswith("issue_") and lane in {
                    "hop", "opening", "hopClear", "openingClear", "fallback", "cross"
                }:
                    check(False, file, item, "missing diagnostic")
            if (match := PHASE.search(line)):
                clocks.append(dict(folder=file.parent.name, label=file.stem, checkout=build, arm=labels.get(runtime, ""),
                                   repeat=repeat, worker=shard, direction=match[1], seconds=match[2],
                                   earlySeconds=match[3], early=int(match[4] == "true")))
        check(not diagnostic, file, "unmatched hop")
    for k, subset in groups.items():
        check(len(subset) == 36, k, "incomplete waypoint panel", sorted(subset))
    for key, records in travel.items():
        expected = 5 if records[0]["arm"] in ("Combined", "Collision") else 3
        check(sorted(records) == list(range(expected)), key, "incomplete point recipients")
        for left in range(1, expected, 2):
            for field in ("goal", "carrier"):
                check(records[left][field] == records[left+1][field], key, left, field, "different team order")
    return samples, clocks, timings, [x for group in travel.values() for x in group.values()]


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("root", type=Path)
    p.add_argument("tables", type=Path)
    args = p.parse_args()
    observations, times, timings, points = cases(args.root)
    dump(args.tables / "edit_starts.csv", timings)
    dump(args.tables / "edit_points.csv", points)
    returns = list(recent_returns(args.root))
    if returns:
        dump(args.tables / "recent.csv", returns)
        print(len(returns), "recent return assignments")
    playing = list(strides(args.root))
    if playing:
        dump(args.tables / "strides.csv", playing)
        print(len(playing), "physical journeys in the stride regression")
    individuals = list(solo_duties(args.root))
    if individuals:
        dump(args.tables / "solo_duties.csv", individuals)
        print(len(individuals), "solo travelers under the editable convention")
    anchors = list(anchor_duties(args.root))
    if anchors:
        dump(args.tables / "anchor_duties.csv", anchors)
        print(len(anchors), "original soldiers in the three-member hand-back exercise")
    records = list(duties(args.root))
    if records:
        dump(args.tables / "duties.csv", records)
        print(len(records), "original soldiers in paired order regressions")
    dump(args.tables / "group_events.csv", group_changes(args.root))
    dump(args.tables / "lanes.csv", observations)
    dump(args.tables / "handover.csv", times)
    print(len(observations), "route checks and controls,", len(times), "one-way group transfers")
