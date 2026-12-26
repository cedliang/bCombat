"""Paired town comparison for the two parts of Dev: Cover."""
import argparse
from collections import Counter, defaultdict
import json
from math import dist, sqrt
from pathlib import Path
from statistics import mean, stdev

import arms
from read import require
from run import HALT_ARMS, ORIGINS, PANEL


def interval(values):
    """95% Student interval on twelve fight values or twelve paired changes."""
    require(len(values) == 12, "need twelve matched slots")
    centre = mean(values)
    radius = 2.201 * stdev(values) / sqrt(len(values))
    return centre, centre - radius, centre + radius


# Direction of harm and minimum size, fixed before starting the panel.
LIMITS = {"gain": (-1, 10), "stops": (1, 5), "dead": (1, 1.5)}


def harm(key, differences):
    direction, limit = LIMITS[key]
    _, low, high = interval([direction * x for x in differences])
    if low > limit:
        return "established"
    return "excluded" if high < limit else "unresolved"


def render(values):
    return "%.3f [%.3f, %.3f]" % interval(values)


def handbacks(r, lines):
    """Look for a recorded release before the next cover request and subsequent movement."""
    events, ticks, dates = defaultdict(list), defaultdict(list), {}
    leaders, positions = {}, {}
    for line in lines:
        if not any(label in line for label in ("[BTF_EVT]", "[BTF_TICK]", "[BTF_LEAD]")):
            continue
        row = json.loads(line[line.index("] [") + 2:line.rindex("]") + 1].replace('""', '"'))
        if "[BTF_TICK]" in line:
            for sample in row[2]:
                if sample and sample[11]:
                    ticks[sample[0]].append((row[0], sample[1:3]))
                    positions[row[0], sample[0]] = sample
        elif "[BTF_LEAD]" in line:
            dates[row[0]] = row[1]
            leaders[row[0], row[2]] = row[3]
        elif row[1] == "own" and row[3][0] == "cover" and row[3][1] in ("requested", "released"):
            events[row[2]].append((row[0], *row[3][1:]))
    for uid, arrival, start in r.personal_holds:
        release = next((e for e in events[uid] if e[0] >= arrival - .01), None)
        if not release or release[1:3] != ("released", "halt"):
            r.losses["return"]["next request or other policy" if release else "no event"] += 1
            continue
        when, _, _, reason = release
        r.losses["return"][reason] += 1
        if reason == "anchor too far":
            nearest = min(dates, key=lambda i: abs(dates[i] - start))
            unit = positions.get((nearest, uid))
            leader = positions.get((nearest, leaders.get((nearest, uid // 8))))
            if unit and leader and abs(dates[nearest] - start) < 1:
                r.n["far sampled"] += 1
                r.n["far attack"] += unit[7] == 3
                r.n["far already"] += dist(unit[1:3], leader[1:3]) > 80
        if reason not in ("leader moved off", "covered", "squad moving"):
            continue
        sample = [(dates[i], pos) for i, pos in ticks[uid] if i in dates]
        before = [pos for t, pos in sample if when - 1.5 <= t <= when]
        after = [pos for t, pos in sample if when < t <= when + 10]
        if before and any(when + 10 <= t <= when + 12 for t, _ in sample):
            r.n["follow observed"] += 1
            r.n["follow moved"] += any(dist(before[-1], pos) >= 2 for pos in after)


def panel(root, variants=HALT_ARMS, audit=None):
    expected = {(town, slot) for town in arms.SITES for slot in arms.SLOTS}
    groups, builds = {}, set()
    for arm in variants:
        pairs = {}
        for path in (root / arm).glob("*.rpt"):
            f = arms.observe(path, arm, audit)
            if not audit and f.personal_holds:
                handbacks(f, path.read_text(errors="replace").splitlines())
            key = f.town, f.slot
            require(key not in pairs and key in expected, f"unexpected or repeated slot {key}")
            require(f.build[1:] == (ORIGINS[f.town], PANEL[f.slot - 1]), f"wrong site or direction in {path}")
            builds.add(f.build[0])
            pairs[key] = f
        require(pairs.keys() == expected, f"incomplete {arm}")
        groups[arm] = pairs
    require(len(builds) == 1, "mixed addon builds")
    return groups


def changes(pairs, base, key):
    return [f.value(key) - base[slot].value(key) for slot, f in pairs.items()]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    groups = panel(parser.parse_args().root)
    print("PBO", next(iter(groups["off"].values())).build[0])
    for arm, pairs in groups.items():
        fights = list(pairs.values())
        n = arms.combined(fights)
        print(arm, n["seconds"], "contact seconds")
        print("pooled", " ".join(f"{k} {100*n[k]/n['seconds']:.3f}%" for k in arms.SHARES))
        print("events", " ".join(f"{k} {n[k]}" for k in
                                 ("offers", "seats", "turns", "fired", "dated", "own", "dated candidate", "own candidate",
                                  "date tries", "date issued", "own issued")))
        print("Halt", " ".join(f"{k} {n['halt', k]}" for k in (
            "charged", "request", "admitted", "start", "arrived", "landed", "hold seconds",
            "offered seconds", "turn seconds", "open request", "open landed", "open hold seconds")))
        for source in ("ordinary", "date", "own", "both"):
            print("via", source, " ".join(f"{k} {n[source, k]}" for k in
                                          ("request", "start", "arrived", "hold seconds", "offered seconds", "turn seconds")))
        print("losses", sum((f.losses["halt"] for f in fights), Counter()).most_common())
        print("personal releases", sum((f.losses["return"] for f in fights), Counter()).most_common(),
              "moved", n["follow moved"], "of", n["follow observed"])
        print("far exits at request", n["far sampled"], "attack", n["far attack"], "beyond 80", n["far already"])
        print("new holds", sum((f.gates["new holds"] for f in fights), Counter()).most_common())
        arms.funnel("halt", fights)
        for town in arms.SITES:
            town_n = arms.combined([f for f in fights if f.town == town])
            print(town, " ".join(f"{k} {100*town_n[k]/town_n['seconds']:.2f}%" for k in ("open", "hold", "turn")),
                  "starts", town_n["halt", "start"], "arrivals", town_n["halt", "arrived"])
        for k in ("fps", "rate", "peak"):
            values = [f.value(k) for f in fights]
            print(f"{k} {min(values):g}..{max(values):g}")
        for k in ("alive", "dead", "gain", "stops", *arms.SHARES, ("halt", "start"), ("halt", "arrived"),
                  ("halt", "hold seconds"), "offers", "seats", "turns", "fired"):
            print(k, render([f.value(k) for f in fights]), end="")
            if arm != "off":
                delta = changes(pairs, groups["off"], k)
                print(" change", render(delta), "up", sum(v > 0 for v in delta), "down", sum(v < 0 for v in delta), end="")
                if k in LIMITS:
                    print(" harm", harm(k, delta), end="")
            print()


if __name__ == "__main__":
    main()
