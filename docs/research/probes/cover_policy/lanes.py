"""Preserve each regression lane and its untouched control, including failed repeats."""
from collections import defaultdict
import argparse
import json
from pathlib import Path
import re

from audit import check
from qualification import HEADER
from read import dump
from run import PINS

RESULT = re.compile(r'INFO route launch (\d+) (\w+) edit (-?\d+) first (\[.*?\]) peak (\S+) '
                    r'release (.*?) refusal (.*?) result/control (\[.*\]) clean (\[.*\])"')
PHASE = re.compile(r'INFO group transfer (out|back) ([-.\d]+) s, within (\d+) s (true|false)')


def cases(root):
    labels = {v: k for k, v in PINS.items()}
    groups, samples, clocks = defaultdict(set), [], []
    for file in sorted((root / "checks").glob("*/*.rpt")):
        source = file.with_suffix(".log").read_text()
        match = re.search(r"^\+ git rev-parse HEAD\n([a-f0-9]{40})$", source, re.M)
        build = match[1] if match else ""
        repeat, shard = 1, 1
        for line in file.read_text().splitlines():
            part = HEADER.match(line)
            if part:
                repeat, shard = int(part[1] or 1), int(part[3])
                continue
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
                samples.append(dict(folder=file.parent.name, label=file.stem, checkout=build, arm=labels.get(build, ""),
                                    repeat=repeat, worker=shard, machine=owner, case=lane,
                                    editFrame=frame, first=actual[0] if actual else "",
                                    issuedFrame=actual[2] if actual else "", peak=peak, release=handback, veto=veto,
                                    obeyed=int(a[0]), gain=a[1], control=int(b[0]), controlGain=b[1],
                                    roster=int(a[2] == b[2]), earlyClear=int(early), clean=int(clean)))
            if (match := PHASE.search(line)):
                clocks.append(dict(folder=file.parent.name, label=file.stem, checkout=build, arm=labels.get(build, ""),
                                   repeat=repeat, worker=shard, direction=match[1], seconds=match[2],
                                   earlySeconds=match[3], early=int(match[4] == "true")))
    for k, subset in groups.items():
        check(len(subset) == 36, k, "incomplete waypoint panel", sorted(subset))
    return samples, clocks


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("root", type=Path)
    p.add_argument("tables", type=Path)
    args = p.parse_args()
    observations, times = cases(args.root)
    dump(args.tables / "lanes.csv", observations)
    dump(args.tables / "handover.csv", times)
    print(len(observations), "route checks and controls,", len(times), "one-way group transfers")
