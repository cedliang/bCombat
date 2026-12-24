"""Runs to cover in 24 against 24: the wait before the first step, and what becomes of the runs that are called off.

    python3 -I docs/research/probes/called_off/fights.py RUN[:arm] [RUN[:arm] ...]

RUN is the folder of an `ab` run of bench_teamfight with action records; arm is base (default) or head. The records
([BC_ACT], docs/plans/funnel_logging.md) say when a run was asked for, ordered and ended, and when he was 0.5 and 2 m
nearer. The observer's lines say what happened around it: hits, deaths, the decision log, and once a second each man's
place, speed and command, the squad's leader, and how many of three points of his torso the likeliest enemy cannot see.
"Open" is fewer than two of the three. Counts and medians over runs, no comparison of arms.
"""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
import re
from statistics import mean, median, quantiles

LINE = re.compile(r"\[(BC_ACT|BTF_\w+)\]\"? +(\[.*\])\"?\s*$")
FAR = 2.8  # nearer than this counts as at the cover elsewhere in the mod's own arrival test


def num(v):
    return v if isinstance(v, (int, float)) else None


def fight(path):
    runs, uid, death = {}, {}, {}
    ticks, hits, own, lead = (defaultdict(list) for _ in range(4))
    for line in path.read_text(errors="replace").splitlines():
        m = LINE.search(line)
        if not m:
            continue
        tag, body = m.groups()
        a = json.loads(body if tag == "BC_ACT" else body.replace('""', '"'))
        if tag == "BC_ACT":
            if a[0] == "OPEN":
                s = a[9]
                runs[a[1]] = dict(t=a[2], net=a[3], trigger=a[5], stance=s[0], speed=s[1], d0=s[4], legs=s[7], hurt=s[6] >= 0.5 or s[7] >= 0.5, orders=[], end=None)
            elif a[0] == "LEG":
                runs[a[1]]["orders"].append((a[2] - runs[a[1]]["t"], a[4], a[6]))
            elif a[0] == "CLOSE":
                r = runs[a[1]]
                r.update(end=a[2] - r["t"], result=a[3], reason=a[4], half=num(a[5][1]), two=num(a[5][2]), left=num(a[6]), hits=a[8])
        elif tag == "BTF_ROSTER":
            uid.update({u[6]: u[0] for u in a})
        elif tag == "BTF_EVT":
            t, what, who, more = a[:4]
            if what == "hit":
                hits[more[0]].append(t)
            elif what == "kill":
                death[who] = t
            elif what == "own":
                own[who].append((t, *more))
        elif tag == "BTF_LEAD":
            for u in a[5]:
                lead[u[0]].append((a[1], a[3], a[4]))
        elif tag == "BTF_TICK":
            for u in a[2]:
                ticks[u[0]].append(dict(t=a[0], v=u[4], hidden=u[12]))
    runs = [r for r in runs.values() if r["net"] in uid and r["end"] is not None]
    # The observer's clock starts with the fight, the records' with the mission: line them up on the requests both log.
    votes = Counter()
    for r in runs:
        votes.update(round(r["t"] - t, 1) for t, act, phase, *_ in own[uid[r["net"]]] if act == "cover" and phase == "requested" and 0 <= r["t"] - t < 60)
    shift = votes.most_common(1)[0][0] if votes else 0
    last = max(v[-1]["t"] for v in ticks.values())
    runs.sort(key=lambda r: r["t"])
    for i, r in enumerate(runs):
        who = uid[r["net"]]
        r["ask"], r["z"], r["over"] = r["t"] - shift, r["t"] + r["end"] - shift, last
        r["death"] = death.get(who)
        r["after"] = sum(r["z"] < h <= r["z"] + 10 for h in hits[who])
        r["again"] = next((o["t"] - r["t"] - r["end"] for o in runs[i + 1:] if o["net"] == r["net"]), None)
        r["ticks"] = [(k["t"] - r["z"], k) for k in ticks[who] if -6 <= k["t"] - r["z"] <= 12]
        # The observer names a squad's leader once a second, -1 while he is dead: no order is taken then
        # (docs/research/leaderless_squad.md).
        def unled(t, some=lead[who]):
            k = min(some, key=lambda k: abs(k[0] - t), default=None)
            return k is not None and abs(k[0] - t) <= 1.5 and k[1] == -1

        def changed(t, what, some=lead[who]):
            return len({k[what] for k in some if t - 4 <= k[0] <= t + 1.2}) > 1
        first = r["orders"][0][0] if r["orders"] else 0
        r["unledAsk"], r["unledEnd"] = unled(r["ask"] + first), unled(r["z"])
        r["fell"], r["waypoint"] = changed(r["z"], 1), changed(r["z"], 2)
    return runs


def at(r, when, off=1.0):
    k = min(r["ticks"], key=lambda k: abs(k[0] - when), default=None)
    return k[1] if k and abs(k[0] - when) <= off else None


def med(values, digits=1):
    v = [x for x in values if x is not None]
    return f"{median(v):.{digits}f}" if v else "-"


def mid(values):
    q = quantiles(values, n=4)
    return f"{q[1]:.1f} [{q[0]:.1f}, {q[2]:.1f}]"


def share(values):
    v = list(values)
    return f"{100 * mean(v):.0f}%" if v else "-"


def dead(some, s=10):
    return share(r["death"] is not None and r["death"] - r["z"] <= s for r in some if r["death"] is not None or r["z"] + s <= r["over"])


def table(title, head, rows):
    print(f"\n### {title}\n\n| " + " | ".join(head) + " |\n| --- |" + " ---: |" * (len(head) - 1))
    for row in rows:
        print("| " + " | ".join(str(c) for c in row) + " |")


def order(r):
    """The first order, with the reason a walk was given in place of a hop."""
    method, note = r["orders"][0][1:]
    if method == "direct hop":
        return "hop"
    why = re.search(r"no hop \((.*?)\)", note)
    why = why.group(1) if why else "far or in cover"
    return "walk, " + (why if why in ("wounded", "far or in cover", "no room to blend") else "other reasons")


def place(r):
    if r["left"] <= 1:
        return "within 1 m"
    if r["left"] <= FAR:
        return "1 to 2.8 m short"
    return "farther, under way" if r["left"] < 0.85 * r["d0"] else "farther, not begun"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("runs", nargs="+")
    everything, fights = [], 0
    for name in parser.parse_args().runs:
        folder, _, arm = name.partition(":")
        for path in sorted(Path(folder).glob(f"{arm or 'base'}-*.log")):
            fights += 1
            everything += fight(path)
    runs = [r for r in everything if r["orders"]]
    off = [r for r in runs if r["result"] == "called off"]
    came = [r for r in runs if r["result"] == "arrived"]
    print(f"{fights} fights, {len(everything)} requests, {len(runs)} runs with an order")

    reasons = [k for k, _ in Counter(r["reason"] for r in off).most_common()]
    table("How the runs end", ["End", "Runs", "Share", "After, s", "At first, m", "Left, m", "Dead 10 s later", "Asks again within 10 s"],
          [[n, len(s), f"{100 * len(s) / len(runs):.1f}%", med(r["end"] for r in s), med(r["d0"] for r in s), med(r["left"] for r in s), dead(s) if n != "dead" else "-",
            share(r["again"] is not None and r["again"] < 10 for r in s) if n != "dead" else "-"]
           for n, s in [("arrived", came), ("dead", [r for r in runs if r["result"] == "dead"])] + [("called off: " + k, [r for r in off if r["reason"] == k]) for k in reasons]])

    head = ["Run", "Runs", "Open at the end", "3 s later", "10 s later", "Hits in 10 s", "Dead in 10 s"]
    sight = lambda some, when: share(k["hidden"] < 2 for r in some for k in [at(r, when)] if k)
    row = lambda n, s: [n, len(s), sight(s, 0), sight(s, 3), sight(s, 10), f"{mean(r['after'] for r in s):.2f}", dead(s)]
    # The test that refuses him a hop, at the request or at an order.
    hurt = lambda r: r["hurt"] or any("wounded" in o[2] for o in r["orders"])
    rows = [row("arrived", came), row("arrived, wounded", [r for r in came if hurt(r)])]
    for reason in reasons[:3]:
        for p in ("within 1 m", "1 to 2.8 m short", "farther, under way", "farther, not begun"):
            s = [r for r in off if r["reason"] == reason and place(r) == p]
            if len(s) >= 10:
                rows.append(row(f"{reason}, {p}", s))
    table("Where a run that is called off leaves him", head, rows)
    replaced = [r for r in off if r["reason"] == "order replaced"]
    table("The same by the squad's leader at the end", head,
          [row(f"{n}, leader {'dead' if u else 'alive'}", [r for r in s if r["unledEnd"] == u]) for n, s in (("arrived", came), ("order replaced", replaced)) for u in (False, True)])

    groups = defaultdict(list)
    for r in runs:
        groups[order(r), {"STAND": "stands", "CROUCH": "crouched", "PRONE": "prone"}.get(r["stance"], "other"), "moving" if r["speed"] >= 0.5 else "still"].append(r)
    table("The wait: from the request to nearer the cover, medians", ["First order, posture, motion", "Runs", "Order out, s", "0.5 m nearer, s", "2 m nearer, s", "Called off", "Dead on the way"],
          [[", ".join(k), len(s), med((r["orders"][0][0] for r in s), 2), med((r["half"] for r in s), 2), med((r["two"] for r in s if r["d0"] >= 3), 2),
            share(r["result"] == "called off" for r in s), share(r["result"] == "dead" for r in s)]
           for k, s in sorted(groups.items()) if len(s) >= 60])

    late = [r for r in off if r["reason"] == "timed out"]
    rows = []
    legs = lambda r: r["legs"] >= 0.5
    kinds = (("wounded legs", lambda r: hurt(r) and legs(r)), ("wounded, legs sound at the request", lambda r: hurt(r) and not legs(r)), ("the others", lambda r: not hurt(r)))
    for name, kind in kinds:
        some = [r for r in late if kind(r)]
        pace, need, on, there = [], [], 0, 0
        for r in some:
            v = [k["v"] for t, k in r["ticks"] if -4 <= t <= -0.2]
            if not v:
                continue
            pace.append(median(v))
            need.append(r["left"] / max(median(v), 0.3))
            # The rule of claude/wounded_cover_time: on while he comes nearer, about 0.25 m/s, for 25 s at most. The place
            # of the cover is not in these lines, so his pace stands for the way he came nearer.
            if median(v) >= 0.4:
                on += 1
                there += r["end"] + need[-1] <= 25
        n = len(pace)
        if n < 4:
            continue
        rows.append([name, len(some), mid([r["d0"] for r in some]), mid([r["left"] for r in some]), mid(pace), mid(need), f"{on} of {n}", f"{there} of {n}"])
    table("Out of time", ["", "Runs", "At first, m", "Left, m", "Pace in the last 4 s, m/s", "Needs, s more", "Still walking", "and there within 25 s"], rows)
    for name, kind in kinds:
        some = [r for r in runs if kind(r)]
        print(f"{name}: {len(some)} runs, cover {mid([r['d0'] for r in some])} m off, over 12 m {share(r['d0'] > 12 for r in some)}, out of time {share(r in late for r in some)}, a fight {len(some) / fights:.1f}")

    table("Under a dead leader", ["Runs", "", "Leader dead at the order", "Leader dead at the end", "Leader fell or changed in the last 4 s", "The squad's waypoint changed"],
          [[n, len(s), share(r["unledAsk"] for r in s), share(r["unledEnd"] for r in s), share(r["fell"] for r in s), sum(r["waypoint"] for r in s)]
           for n, s in [("all", runs), ("arrived", came), ("dead", [r for r in runs if r["result"] == "dead"])] + [(k, [r for r in off if r["reason"] == k]) for k in reasons[:3]]])
    under = [r for r in runs if r["unledAsk"]]
    print(f"\nordered under a dead leader: {len(under)}, {len(under) / fights:.1f} a fight, first order {dict(Counter(order(r) for r in under).most_common())}, ends {dict(Counter(r['result'] if r['result'] != 'called off' else r['reason'] for r in under).most_common())}")


if __name__ == "__main__":
    main()
