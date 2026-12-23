"""Reads the log of test_probe_locality_states: python3 -I read_states.py LOG [lane ...]

One block per pass and state, one line per distinct history with the number of soldiers that had it. A history lists the
values of each machine at five moments: the origin just before the soldier left, the origin just after, the other machine
when he arrived and when he left it, and the origin when he was back, then at the end.
"""
import collections
import json
import re
import sys

FIELDS = ["local", "grouplocal", "cap", "off", "stance", "command", "behaviour", "unitmode", "target", "tag", "restore", "records", "danger"]
SHOWN = ["cap", "off", "stance", "command", "behaviour", "unitmode", "target", "tag", "restore", "records"]


def rows(path):
    pattern = re.compile(r"INFO locality pass=(\S+) lane=(\S+) on=(\S+) t=([\d.]+) f=(\d+) (\[.*\])\"?\s*$")
    for line in open(path, encoding="utf-8", errors="replace"):
        match = pattern.search(line)
        if match:
            text = match[6].replace('""', '"')
            value = json.loads(text)
            yield match[1], match[2], match[3], float(match[4]), int(match[5]), value


def main():
    log, wanted = sys.argv[1], sys.argv[2:]
    history = collections.defaultdict(list)
    for name, lane, who, at, frame, value in rows(log):
        history[name, lane, who].append((at, frame, value))
    blocks = collections.defaultdict(collections.Counter)
    for name, lane in sorted({key[:2] for key in history}):
        kind = lane.split("#")[0]
        if wanted and kind not in wanted:
            continue
        origin = "client" if name.startswith("client") else "server"
        other = "server" if origin == "client" else "client"
        out = {}
        for who in (origin, other):
            states = [(t, v) for t, _, v in history[name, lane, who] if v[0] not in ("Local event", "Shot")]
            spans, last = [], None
            for t, v in states:
                if v[0] != last:
                    spans.append([])
                    last = v[0]
                spans[-1].append((t, v))
            out[who] = spans
        here, there = out[origin], out[other]
        if len(here) < 3 or len(there) < 3:
            blocks[name, kind][f"incomplete: {len(here)} and {len(there)} spans"] += 1
            continue

        def show(value):
            named = dict(zip(FIELDS, value))
            return " ".join(f"{k}={named[k] if named[k] != '' else 'none'}" for k in SHOWN)

        moments = [("origin, set", here[0][-1]), ("origin, gone", here[1][0]), ("origin, last while gone", here[1][-1]),
                   ("other, arrived", there[1][0]), ("other, last", there[1][-1]), ("origin, back", here[2][0]), ("origin, end", here[2][-1])]
        blocks[name, kind]["\n".join(f"    {label:24} {show(value)}" for label, (_, value) in moments)] += 1
    for (name, kind), counter in blocks.items():
        print(f"{name} {kind}")
        for text, count in counter.most_common():
            print(f"  {count} soldiers\n{text}")


main()
