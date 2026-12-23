"""Compares the arms of run.py: read.py OUT_DIR [OUT_DIR ...]

Counts are per squad whose leader fell while a mate lived. "Leaderless" is every time without a living leader and the 5 s after it.
The death of a leader that begins such a time is not counted in it. Intervals: 90%, resampling missions.
"""
from collections import Counter, defaultdict
import json
from pathlib import Path
import random
import re
import sys

LINE = re.compile(r"\[LLF\] ([DKWCHX]) (\d+) (\d+) (\w+) (.*?)\s*$")
ARMS = ["R1", "R2", "L"]
lanes = {}
metas = []
for base in sys.argv[1:]:
    for path in sorted(Path(base).glob("m*.rpt")):
        lines = path.read_text(errors="replace").splitlines()
        meta = json.loads(lines[0])
        if not meta["ok"]:
            print("left out:", path)
            continue
        metas.append(meta)
        for line in lines[1:]:
            m = LINE.search(line)
            if m:
                tag, _, lane, arm, rest = m.groups()
                lanes.setdefault((base, meta["mission"], int(lane)), defaultdict(list, arm=arm))[tag].append(rest)
print(f"{len(metas)} missions, {len(lanes)} squads; " + ", ".join(sorted({f"{m['range']} m {m['mode']} at {m['fps']}, value {m['value']}, {m['build'][:7]}" for m in metas})))


def field(text, name):
    return re.search(rf"\b{name}=(\S*)", text).group(1)


rows = []
kinds = defaultdict(lambda: defaultdict(list))
KINDS = ["past the man ahead", "braked", "no room to blend", "leader moving to cover"]
moves, holds, kept = defaultdict(Counter), defaultdict(Counter), defaultdict(Counter)
for key, lane in lanes.items():
    arm = lane["arm"]
    gaps = []
    for w in lane["W"]:
        start, end, living, named = w.split()
        if int(living) > 0:
            gaps.append((float(start), float(end)))
    deaths = [(float(d.split()[0]), field(d, "lead") == "true") for d in lane["D"]]
    died = {int(d.split()[1]): float(d.split()[0]) for d in lane["D"]}
    for c in lane["C"]:
        head, phase, outcome, reason = (p.strip() for p in c.split("|"))
        if field(head, "led") != "false":
            continue
        if phase == "moving":
            moves[arm][outcome] += 1
            moves[arm]["next hop"] += "next" in reason
            for kind in KINDS:
                if kind in reason:
                    when, who = float(head.split()[0]), int(head.split()[1])
                    kinds[kind][arm].append(0 <= died.get(who, 1e9) - when <= 5)
        if phase == "abandoned" and reason.startswith("nobody leads"):
            moves[arm][reason] += 1
        if phase == "holding":
            holds[arm]["noted"] += 1
    for h in lane["H"]:
        if field(h, "led") != "false":
            continue
        after = field(h, "after")
        if field(h, "alive") != "true":
            state = "dead"
        elif float(field(h, "off")) > 1.5:
            state = "gone from the spot"
        elif field(h, "claim") == "true":
            state = "held"
        else:
            state = "at the spot, hold over"
        kept[arm][f"{after} s: {state}"] += 1
    if not gaps:
        continue
    first = min(g[0] for g in gaps)
    opened = lambda t, lead: lead and any(abs(t - s) < 0.1 for s, _ in gaps)
    inside = [t for t, lead in deaths if not opened(t, lead) and any(s - 0.1 < t <= e + 5 for s, e in gaps)]
    seen, seen_gap = (float(v) for v in lane["X"][0].split()[:2])
    rows.append((key[:2], arm, {
        "deaths while leaderless and 5 s after": len(inside),
        "deaths in the 10 s after the first leader fell": sum(first + 0.05 < t <= first + 10 for t, _ in deaths),
        "deaths in the whole fight": len(deaths),
        "of these before the first leader fell, when the arms do not differ": sum(t < first - 0.1 for t, _ in deaths),
        "deaths after the first leader fell": sum(t > first + 0.05 for t, _ in deaths),
        "ambushers killed": len(lane["K"]),
        "ambushers killed after the first leader fell": sum(float(k) > first for k in lane["K"]),
        "seconds in view while leaderless and 5 s after": seen_gap,
        "seconds in view in the whole fight": seen,
        "seconds without a leader": sum(e - s for s, e in gaps),
    }))
if not rows:
    sys.exit("no leader fell")
missions = sorted({r[0] for r in rows})
by = defaultdict(lambda: defaultdict(list))
for mission, arm, values in rows:
    by[mission][arm].append(values)


def mean(sample, arms, what):
    values = [v[what] for mission in sample for arm in arms for v in by[mission][arm]]
    return sum(values) / len(values) if values else float("nan")


def interval(a, b, what):
    rng = random.Random(1)
    draws = []
    for _ in range(4000):
        sample = [rng.choice(missions) for _ in missions]
        draws.append(mean(sample, a, what) - mean(sample, b, what))
    draws.sort()
    return f"{mean(missions, a, what) - mean(missions, b, what):+.2f} ({draws[200]:+.2f} to {draws[3799]:+.2f})"


print("squads whose leader fell:", {arm: sum(r[1] == arm for r in rows) for arm in ARMS})
for what in rows[0][2]:
    print(f"{what}: " + ", ".join(f"{arm} {mean(missions, [arm], what):.2f}" for arm in ARMS)
          + f" | L against both {interval(['L'], ['R1', 'R2'], what)} | R1 against R2 {interval(['R1'], ['R2'], what)}")
for arm in ARMS:
    print(f"{arm}: moves under a dead leader {dict(moves[arm])}")
    print(f"{arm}: noted as holding {holds[arm]['noted']}; {dict(sorted(kept[arm].items()))}")
for kind in KINDS:
    print(f"{kind}: " + ", ".join(f"{arm} {len(kinds[kind][arm])}, dead within 5 s {sum(kinds[kind][arm])}" for arm in ARMS))
