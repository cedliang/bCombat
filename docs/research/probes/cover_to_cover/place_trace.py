"""Reads the trace of places (PLACE and SPOT lines of level 2, addons/main/lib/places.sqf) against the plan's four stop rules.

    python3 -I docs/research/probes/cover_to_cover/place_trace.py .hemttout/test/ab/<run> [...] [--by scene|block|mode]

1. Of the looks at a soldier who is hidden from the enemy his squad knows best and has had no view for 3 s: how many have a
   place within 15 m that shows an enemy's place and hides him from that enemy when he is down. The same for a step of up to 3 m to
   the side of a place, where a wall ends: a view he gets beside his cover and not behind it. Also the strict count, where no enemy
   weighed has him open, and the count by worth: a gain above the margin.
2. The forecast on the place he is in: standing on one spot for the next 12 s without a view now, does he get one? Asked apart for
   places that should show an enemy and places that should not.
3. The trips he would have made, followed on paper with the steady rules: trips a soldier and minute, and trips back.
4. Milliseconds of a search and of a judgement.

The worth is the mod's own rule written again here, so that other weights can be tried without new runs (--margin, --open, ...).
Looks come every three seconds, searches every six, so they are no independent events.
"""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
import re
from statistics import mean, median

LINE = re.compile(r'\[BC_ACT\] (\["(?:PLACE|SPOT)",.*\])')
SCENE = re.compile(r'\[BTF_META\] (\[.*\])')


def looks(folder):
    """Each PLACE line with its places, by fight and soldier, in order of time."""
    for path in sorted(Path(folder).glob("*-s*.log")):
        men, scene, number = defaultdict(list), "?", 0
        for line in path.read_text(errors="replace").splitlines():
            if "[BTF_META]" in line and "diag_log" not in line:
                found = SCENE.search(line)
                if found:
                    if men:
                        yield f"{path}:{number}", scene, men
                    men, number = defaultdict(list), number + 1
                    scene = json.loads(found[1].replace('""', '"'))[0]
                continue
            found = LINE.search(line)
            if not found:
                continue
            try:
                row = json.loads(found[1])
            except ValueError:
                continue
            if row[0] == "PLACE":
                _, _, at, who, body, block, xy, against, views, here, count, clock = row
                men[who].append({"t": at, "red": body[0], "leader": body[1], "command": body[2], "stance": body[3], "level": body[4],
                    "shot": body[5], "fired": body[6], "still": body[7], "covered": body[10], "block": block, "xy": xy, "against": against,
                    "views": views, "here": here, "count": count, "clock": clock, "places": []})
            elif men.get(row[3]) and men[row[3]][-1]["t"] == row[2]:
                men[row[3]][-1]["places"] += row[4]
        if men:
            yield f"{path}:{number}", scene, men


class Rule:
    def __init__(self, options):
        self.o = options

    def points(self, answers, ages, sides, views=None, blind=0):
        fights, risks = [], []
        for i, answer in enumerate(answers):
            fresh = 1 - ages[i] / 45
            if answer in (1, 2, 3):
                seen = views[i] if views else -1
                trust = 1 if 0 <= seen < 3 else 0.25 if views and blind >= 12 else self.o.doubt
                fights.append(fresh * trust * (0.5 if answer == 1 else 1))
            risks.append(fresh * [self.o.open, self.o.open, 0.56, 0.56, 0.2, 0.1][answer])
        fight = sum(f * w for f, w in zip(sorted(fights, reverse=True), (1, 0.5, 0.25)))
        risk = (2 - sides) * 0.3 * self.o.open + sum(r * (1 if i == 0 else 0.5) for i, r in enumerate(sorted(risks, reverse=True)))
        return self.o.fight * fight - 10 * risk


def distance(a, b):
    return ((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2) ** 0.5


def sees(look):
    return any(0 <= v < 3 for v in look["views"])


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("runs", nargs="+")
    parser.add_argument("--margin", type=float, default=2.5)
    parser.add_argument("--doubt", type=float, default=0.6)
    parser.add_argument("--open", type=float, default=2)
    parser.add_argument("--fight", type=float, default=16)
    parser.add_argument("--blocks", default="", help="comma list of blocks counted as his to decide, besides none")
    o = parser.parse_args()
    rule = Rule(o)
    free = {""} | {b for b in o.blocks.split(",") if b}
    tally = defaultdict(Counter)
    forecast = defaultdict(Counter)
    clocks, gains, seconds, trips, backs, dist = [], [], Counter(), Counter(), Counter(), []
    reasons = Counter()
    for run in o.runs:
        for name, scene, men in looks(run):
            scene = re.sub("_[we]$", "", scene)
            for who, rows in men.items():
                blind_since, paper, left, last_trip = {}, None, [], -99
                previous = None
                for i, look in enumerate(rows):
                    tally[scene]["looks"] += 1
                    tally[scene, "block"][look["block"] or "his to decide"] += 1
                    if previous:
                        seconds[scene] += min(look["t"] - previous["t"], 6)
                    previous = look
                    if not look["against"]:
                        tally[scene]["no enemy known"] += 1
                        continue
                    ages = [a[1] for a in look["against"]]
                    answers, sides, step = look["here"]
                    if isinstance(step, list):
                        step, _, others = step
                        if answers[0] >= 2 and not view and 0 < step <= 3 and len(ages) > 1:
                            tally[scene]["steps with others known"] += 1
                            tally[scene]["steps open to another"] += others > 0
                    view = sees(look)
                    if view:
                        blind_since[who] = look["t"]
                    # Two: the forecast here.
                    after = [r for r in rows[i:] if r["t"] <= look["t"] + 12.5]
                    if not view and after[-1]["t"] >= look["t"] + 8 and all(distance(r["xy"], look["xy"]) < 1 for r in after):
                        says = "shows" if any(a in (1, 2, 3) for a in answers) else "does not"
                        forecast[scene, says]["n"] += 1
                        forecast[scene, says]["view"] += any(sees(r) for r in after[1:])
                    clocks.append(look["clock"])
                    if look["clock"][1] <= 0 and not look["places"]:
                        continue
                    hidden = answers[0] >= 2
                    key = f"{'hidden' if hidden else 'open'}, {'a view' if view else 'no view'}"
                    tally[scene]["searches"] += 1
                    tally[scene][key] += 1
                    blind = min(look["still"], look["t"] - blind_since.get(who, -99))
                    here = rule.points(answers, ages, sides, look["views"], blind)
                    short = [p for p in look["places"] if p[0] <= 15]
                    if hidden and not view:
                        if any(any(a in (2, 3) for a in p[3]) for p in short):
                            tally[scene]["1 place shows and hides"] += 1
                        if any(any(a in (2, 3) for a in p[3]) and min(p[3]) >= 2 for p in short):
                            tally[scene]["1 strict, no enemy has him open"] += 1
                        if 0 < step <= 3:
                            tally[scene]["1 a step of 3 m at his own place shows"] += 1
                        elif any(p[7][0] if isinstance(p[7], list) else p[7] for p in short):
                            tally[scene]["1 only one at another place within 15 m does"] += 1
                        elif any(p[7][0] if isinstance(p[7], list) else p[7] for p in look["places"]):
                            tally[scene]["1 only one at a place within 25 m does"] += 1
                        if any(rule.points(p[3], ages, p[4]) - p[5][0] - here > o.margin for p in short):
                            tally[scene]["1 by worth"] += 1
                    # Three: on paper. He is where the last paper trip took him, or where he really is once he has walked himself.
                    if look["block"] not in free or look["leader"] or look["level"] > 25 or look["shot"] < 2 or look["fired"] < 2:
                        continue
                    if paper and distance(look["xy"], paper["from"]) > 3:
                        paper = None
                    at = paper["at"] if paper else look["xy"]
                    now = here
                    if paper:
                        same = [p for p in look["places"] if distance(p[1], at) < 1.5]
                        if same:
                            paper["answers"], paper["sides"] = same[0][3], same[0][4]
                        n = min(len(paper["answers"]), len(ages))
                        now = rule.points(paper["answers"][:n], ages[:n], paper["sides"])
                    if look["t"] - last_trip < 12 or (not paper and view and look["against"][0][2] < 100):
                        continue
                    left = [(xy, t) for xy, t in left if look["t"] - t < 45]
                    reach = 25 if look["red"] else 15
                    best = None
                    for p in look["places"]:
                        metres = distance(p[1], at)
                        if not 3 <= metres <= reach or any(distance(p[1], xy) < 2.5 for xy, _ in left):
                            continue
                        near = 0.45 * max(p[6], 0) if look["red"] else 0
                        gain = rule.points(p[3], ages, p[4]) - p[5][0] + near - now
                        if best is None or gain > best[0]:
                            best = (gain, p, metres)
                    if best and best[0] > o.margin:
                        gain, p, metres = best
                        trips[scene, "RED" if look["red"] else "YELLOW"] += 1
                        gains.append(gain)
                        dist.append(metres)
                        everywhere = [xy for xy, _ in (paper or {}).get("all", [])]
                        if any(distance(p[1], xy) < 3 for xy in everywhere):
                            backs[scene] += 1
                        was = "open" if answers[0] < 2 else "a view" if view else "blind"
                        reasons[was if not paper else "paper place"] += 1
                        seen = (paper or {}).get("all", []) + [(at, look["t"])]
                        left.append((at, look["t"]))
                        paper = {"from": look["xy"], "at": p[1], "answers": p[3], "sides": p[4], "all": seen}
                        last_trip = look["t"] + p[5][1]
    for scene in sorted(k for k in tally if isinstance(k, str)):
        t = tally[scene]
        print(f"\n{scene}: {t['looks']} looks, {t['no enemy known']} with no enemy known, {t['searches']} searches")
        blocks = tally[scene, "block"]
        print("  " + ", ".join(f"{k} {n / t['looks']:.0%}" for k, n in blocks.most_common(9)))
        print("  searches: " + ", ".join(f"{k} {t[k] / max(t['searches'], 1):.0%}" for k in ("hidden, no view", "hidden, a view", "open, a view", "open, no view")))
        n = max(t["hidden, no view"], 1)
        for k in ("1 place shows and hides", "1 strict, no enemy has him open", "1 by worth", "1 a step of 3 m at his own place shows",
                  "1 only one at another place within 15 m does", "1 only one at a place within 25 m does"):
            print(f"  {k}: {t[k]} of {n} = {t[k] / n:.0%}")
        if t["steps with others known"]:
            print(f"  1 of the steps at his own place with more than one enemy known, open to another as well: "
                  f"{t['steps open to another']} of {t['steps with others known']} = {t['steps open to another'] / t['steps with others known']:.0%}")
        for says in ("shows", "does not"):
            f = forecast[scene, says]
            print(f"  2 his place {says} an enemy: a view within 12 s in {f['view']} of {f['n']} = {f['view'] / max(f['n'], 1):.0%}")
        minutes = seconds[scene] / 60
        both = trips[scene, "RED"] + trips[scene, "YELLOW"]
        print(f"  3 on paper {both} trips in {minutes:.0f} soldier minutes = one in {60 * minutes / max(both, 1):.0f} s, "
              f"RED {trips[scene, 'RED']}, back to a place left {backs[scene]}")
    if gains:
        print(f"\ntrips on paper: gain median {median(gains):.1f}, metres median {median(dist):.1f}, from " + ", ".join(f"{k} {n}" for k, n in reasons.most_common()))
    asked = [c[0] for c in clocks]
    found = [c[1] + c[2] / 2 for c in clocks if c[1] > 0]
    if found:
        # Two groups of places are judged in the trace, one in a search.
        print(f"4 ms: his own place mean {mean(asked):.2f}, a search mean {mean(found):.1f}, longest {max(found):.0f}, collecting {mean(c[1] for c in clocks if c[1] > 0):.1f}, "
              f"over 8 ms {sum(f > 8 for f in found)} of {len(found)}")


main()
