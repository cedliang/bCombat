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
    return samples, clocks


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("root", type=Path)
    p.add_argument("tables", type=Path)
    args = p.parse_args()
    observations, times = cases(args.root)
    dump(args.tables / "group_events.csv", group_changes(args.root))
    dump(args.tables / "lanes.csv", observations)
    dump(args.tables / "handover.csv", times)
    print(len(observations), "route checks and controls,", len(times), "one-way group transfers")
