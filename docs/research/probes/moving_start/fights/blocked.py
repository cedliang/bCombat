"""How often a hop to cover ends as "blocked" and the engine has to walk him on. From fights with action records, no new runs.

    python3 -I docs/research/probes/moving_start/fights/blocked.py RUN[:arm] [RUN[:arm] ...]

RUN is the folder of an `ab` run of bench_teamfight. "From his cover": his last run arrived and he is asked again within
1.5 m of where it ended, by the observer's place once a second.
"""
import argparse
from collections import Counter, defaultdict
import json
from math import hypot
from pathlib import Path
import re
from statistics import mean, median

LINE = re.compile(r"\[(BC_ACT|BTF_\w+)\]\"? +(\[.*\])\"?\s*$")


def fight(path):
    runs, uid, ticks, own = {}, {}, defaultdict(list), defaultdict(list)
    for line in path.open(errors="replace"):
        m = LINE.search(line)
        if not m:
            continue
        tag, body = m.groups()
        a = json.loads(body if tag == "BC_ACT" else body.replace('""', '"'))
        if tag == "BC_ACT" and a[0] == "OPEN":
            runs[a[1]] = dict(t=a[2], net=a[3], d0=a[9][4], legs=[], end=None)
        elif tag == "BC_ACT" and a[0] == "LEG":
            runs[a[1]]["legs"].append((a[2], a[4], a[5], a[6]))
        elif tag == "BC_ACT" and a[0] == "CLOSE":
            runs[a[1]].update(end=a[2], result=a[3], hits=a[8])
        elif tag == "BTF_ROSTER":
            uid.update({u[6]: u[0] for u in a})
        elif tag == "BTF_EVT" and a[1] == "own":
            own[a[2]].append((a[0], *a[3]))
        elif tag == "BTF_TICK":
            for u in a[2]:
                ticks[u[0]].append((a[0], u[1], u[2]))
    runs = sorted((r for r in runs.values() if r["net"] in uid and r["end"]), key=lambda r: r["t"])
    # The two clocks are lined up on the requests both log (as in ../../called_off/fights.py).
    votes = Counter(round(r["t"] - t, 1) for r in runs for t, act, phase, *_ in own[uid[r["net"]]] if act == "cover" and phase == "requested" and 0 <= r["t"] - t < 60)
    shift, last = votes.most_common(1)[0][0] if votes else 0, {}
    for r in runs:
        def place(t, some=ticks[uid[r["net"]]]):
            k = min(some, key=lambda k: abs(k[0] - t + shift), default=None)
            return k if k and abs(k[0] - t + shift) <= 1 else None
        before = last.get(r["net"])
        a, b = place(r["t"]), before and before["result"] == "arrived" and place(before["end"])
        r["own"] = bool(a and b and hypot(a[1] - b[1], a[2] - b[2]) <= 1.5)
        last[r["net"]] = r
    return runs


def kind(r):
    note = r["legs"][0][3]
    return ("route" if "route" in note else "straight") + (", corner" if "corner" in note else "")


def ended(r):
    m = re.search(r"after (?:hop|launch) \((.*)\)", r["legs"][1][3]) if len(r["legs"]) > 1 else None
    return m.group(1) if m else ""


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("runs", nargs="+")
    fights, runs = 0, []
    for name in parser.parse_args().runs:
        folder, _, arm = name.partition(":")
        for path in sorted(Path(folder).glob(f"{arm or 'base'}-*.log")):
            fights += 1
            runs += fight(path)
    hops = [r for r in runs if r["legs"] and r["legs"][0][1] == "direct hop"]
    print(f"{fights} fights, {len(hops)} runs that began with a hop; followed by another order because it ended as", dict(Counter(ended(r) for r in hops if ended(r)).most_common()))
    print("\n| | Hops | Blocked | of these in the first 2.5 s | Begun at his own cover | Blocked |\n| --- | ---: | ---: | ---: | ---: | ---: |")
    of = lambda n, s: f"{n} ({n / s:.0%})" if s else "-"
    for k in ("straight", "straight, corner", "route", "route, corner"):
        s = [r for r in hops if kind(r) == k]
        b, mine = [r for r in s if ended(r) == "blocked"], [r for r in s if r["own"]]
        print(f"| {k} | {len(s)} | {of(len(b), len(s))} | {sum(r['legs'][1][0] - r['legs'][0][0] <= 2.5 for r in b)} | {len(mine)} | {of(sum(ended(r) == 'blocked' for r in mine), len(mine))} |")
    print("\n| Hops round a corner | Runs | Way, m | Arrives | Dies on the way | Takes, of 3 m or more, s | Seconds a metre | Hits on the way |\n| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |")
    for name, s in (("not broken off", [r for r in hops if "corner" in kind(r) and not ended(r)]), ("blocked", [r for r in hops if "corner" in kind(r) and ended(r) == "blocked"])):
        there = [r for r in s if r["result"] == "arrived" and r["d0"] > 3]
        print(f"| {name} | {len(s)} | {median(r['d0'] for r in s):.1f} | {mean(r['result'] == 'arrived' for r in s):.0%} | {mean(r['result'] == 'dead' for r in s):.0%} | "
              f"{median(r['end'] - r['t'] for r in there):.1f} | {median((r['end'] - r['t']) / r['d0'] for r in there):.2f} | {mean(r['hits'] for r in s):.2f} |")


if __name__ == "__main__":
    main()
