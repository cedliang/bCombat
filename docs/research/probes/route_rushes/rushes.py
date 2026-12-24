"""Reads the looks of rushes.sqf against the rule of docs/plans/route_rushes.md, and tells what such soldiers do today.

    python3 -I docs/research/probes/route_rushes/rushes.py .hemttout/test/ab/<run> [...] [--by-fight] [--chain]

A look is one soldier under a move order who is shot at or whose squad knows an enemy, once every 4 s. Free looks are those at which
no order of Arma's or anybody's, no fire pause, no run to cover and no dead leader stands in the way. The rule is read on them.
Positions come from the observer, one a second. Progress is measured along the line from the soldier to his squad's waypoint.
"""
import argparse
from collections import Counter, defaultdict
import json
from math import hypot
from pathlib import Path
from random import Random
import re
from statistics import mean, median

LINE = re.compile(r'"?\[(RRL|BTF_META|BTF_ROSTER|BTF_EVT|BTF_TICK|BC_ACT)\] (\[.*\])')
PACE, START = 3.4, 1.4      # m/s of a trip, seconds to its first 2 m


def fights(folder):
    for path in sorted(Path(folder).glob("*-s*.log")):
        fight = None
        for line in path.read_text(errors="replace").splitlines():
            found = LINE.search(line)
            if not found or "diag_log" in line:
                continue
            tag = found[1]
            try:
                row = json.loads(found[2] if tag in ("BC_ACT", "RRL") else found[2].replace('""', '"'))
            except ValueError:
                continue
            if tag == "BTF_META":
                if fight:
                    yield fight
                fight = {"scene": re.sub("_[we]$", "", row[0]), "seconds": row[4], "looks": [], "events": [], "acts": [], "ticks": defaultdict(dict),
                         "squad": {}, "net": {}, "name": f"{path}:{row[0]}"}
            elif not fight:
                continue
            elif tag == "RRL":
                if row[1] >= 0:
                    fight["looks"].append(row)
            elif tag == "BTF_ROSTER":
                for man in row:
                    fight["net"][man[-1]] = man[0]
            elif tag == "BC_ACT":
                if row[0] in ("OPEN", "CLOSE"):
                    fight["acts"].append(row)
            elif tag == "BTF_TICK":
                for man in row[2]:
                    if len(man) >= 17:
                        fight["ticks"][row[0]][man[0]] = man
                        fight["squad"][man[0]] = row[1]
            elif tag == "BTF_EVT" and row[1] in ("hit", "kill"):
                fight["events"].append(row)
        if fight:
            yield fight


def axis(way):
    dx, dy = way[2] - way[0], way[3] - way[1]
    length = hypot(dx, dy) or 1
    return dx / length, dy / length


def along(man, way, line):
    return (man[1] - way[0]) * line[0] + (man[2] - way[1]) * line[1]


def reach(spot, strict=True):
    """Whether one spot counts: ahead on his way, screened from all, free, and reached."""
    progress, beside, metres, others, seen, bends, foe, fire, step = spot
    if not (progress >= 4 and metres <= 15 and abs(beside) <= max(3, progress / 2) and others == 0 and foe >= 30):
        return False
    if strict:
        return seen <= 0.05 or START + max(metres - 2, 0) / PACE <= 2
    return seen / PACE < 2


def tell(name, looks, fights_n):
    free = [k for k in looks if k["free"]]
    n = len(free)
    print(f"\n{name}: {fights_n} fights, {len(looks)} looks, {len(looks) / fights_n:.0f} a fight")
    print("  not free:", ", ".join(f"{k} {v / len(looks):.0%}" for k, v in Counter(k["why"] for k in looks).most_common() if k), f"| free {n / len(looks):.0%}")
    if not n:
        return
    judged = [k for k in free if k["gain"] is not None]
    strict = [k for k in judged if k["strict"]]
    print(f"  1. a spot by the strict reading: {len([k for k in free if k['strict']]) / n:.1%} of {n} free looks (loose {mean(bool(k['loose']) for k in free):.1%}, "
        f"a screened spot whatever the way {mean(bool(k['any']) for k in free):.1%}, all looks {mean(bool(k['strict']) for k in looks):.1%})")
    if strict:
        idle = [k for k in strict if k["gain"] < 4]
        print(f"  2. of them he gains under 4 m in the next 6 s: {len(idle) / len(strict):.0%} of {len(strict)} (at all free looks {mean(k['gain'] < 4 for k in judged):.0%}); "
            f"gain, median {median(k['gain'] for k in strict):.1f} m, the spot is {median(min(s[0] for s in k['strict']) for k in strict):.1f} m on")
        moments = defaultdict(list)
        for k in idle:
            times = moments[k["fight"], k["uid"]]
            times.append(k["at"])
        count = sum(1 + sum(b - a > 8 for a, b in zip(t, t[1:])) for t in (sorted(t) for t in moments.values()))
        squads = {(k["fight"], k["squad"]) for k in looks}
        print(f"  3. moments with both: {count}, {count / len(squads):.1f} a squad and fight; men {len(moments) / len(squads):.1f} a squad")
        print(f"     the way bends round something {mean(bool(min(k['strict'], key=lambda s: s[2])[5]) for k in idle):.0%}; can fire from it {mean(any(s[7] for s in k['strict']) for k in idle):.0%}; "
            f"a step beside it shows an enemy {mean(any(s[8] for s in k['strict']) for k in idle):.0%}; a next screened spot within 15 m of it {mean(k['next'] for k in idle):.0%}")
        print(f"     where he is then: holds cover {mean(k['state'][4] for k in idle):.0%}, runs a task {mean(k['state'][5] for k in idle):.0%}, fired in the last 3 s {mean(k['state'][7] < 3 for k in idle):.0%}, "
            f"open on one knee {mean(k['state'][8] > 0 for k in idle):.0%}, leader {mean(k['state'][1] for k in idle):.0%}, shot at {mean(k['state'][2] for k in idle):.0%}")
        ahead = [k for k in idle if k["lag"][0] is not None]
        nearest = lambda k: min(k["strict"], key=lambda s: s[2])[0]
        print(f"     ahead of the middle of his squad: {mean(-k['lag'][0] for k in ahead):+.1f} m now, {mean(nearest(k) - k['lag'][0] for k in ahead):+.1f} m in the nearest spot, "
            f"there more than 15 m ahead {mean(nearest(k) - k['lag'][0] > 15 for k in ahead):.0%}, still behind it {mean(nearest(k) < k['lag'][0] for k in ahead):.0%}")
        men = [k for k in idle if not k["state"][1] and k["leader"]]
        if men:
            print(f"     his leader then: gains under 4 m too {mean(k['leader'][0] < 4 for k in men):.0%}, is ahead of him by {mean(k['leader'][1] for k in men):+.1f} m; "
                f"in the nearest spot he would be ahead of his leader {mean(nearest(k) > k['leader'][1] for k in men):.0%}, by more than 15 m {mean(nearest(k) - k['leader'][1] > 15 for k in men):.0%}")
        rng, names = Random(1), sorted({k["fight"] for k in looks})
        per = Counter()
        for (fight, _), times in moments.items():
            per[fight] += 1 + sum(b - a > 8 for a, b in zip(sorted(times), sorted(times)[1:]))
        size = Counter(f for f, _ in squads)
        drawn = []
        for _ in range(2000):
            pick = [rng.choice(names) for _ in names]
            drawn.append(sum(per[f] for f in pick) / sum(size[f] for f in pick))
        drawn.sort()
        print(f"     moments a squad and fight by drawing whole fights: 95% {drawn[50]:.1f} to {drawn[1949]:.1f}; by fight {' '.join(str(per[f]) for f in names)}")
        def near_leader(k, s):
            return bool(k["state"][1]) or bool(k["leader"]) and s[0] <= k["leader"][1] + 10 and hypot(s[0] - k["leader"][1], s[1] - k["leader"][2]) <= 25
        for what, allowed in (("no bend in the way", lambda k, s: not s[5]), ("within 25 m of his leader and at most 10 m ahead of him", near_leader),
                              ("both", lambda k, s: not s[5] and near_leader(k, s)), ("the leader himself", lambda k, s: k["state"][1]), ("followers near their leader, no bend", lambda k, s: not k["state"][1] and not s[5] and near_leader(k, s))):
            kept = [k for k in strict if any(allowed(k, s) for s in k["strict"])]
            times = defaultdict(list)
            for k in kept:
                if k["gain"] < 4:
                    times[k["fight"], k["uid"]].append(k["at"])
            many = sum(1 + sum(b - a > 8 for a, b in zip(sorted(t), sorted(t)[1:])) for t in times.values())
            print(f"     if only {what}: {len(kept) / len(judged):.1%} of free looks, {many / len(squads):.1f} moments a squad and fight")
        quarter = Counter(int(k["at"] // 30) for k in idle)
        print("     by the half minute of the fight:", " ".join(str(quarter[q]) for q in range(5)))
    still = [k for k in looks if k["gain"] is not None and k["gain"] < 4 and k["why"] in ("", "fire pause")]
    print(f"  fire pause: {mean(k['state'][3] for k in looks):.1%} of all looks, {mean(k['why'] == 'fire pause' for k in still):.1%} of the {len(still)} looks at which a man with no other hindrance gains under 4 m")
    print(f"  enemies known, median {median(k['known'] for k in looks)}; shot at {mean(k['state'][2] for k in looks):.0%}; no place known {mean(k['known'] == 0 for k in free):.0%} of free looks; a look costs {mean(k['ms'] for k in looks):.0f} ms")


def today(name, sample, runs):
    """What he does now: ground, view and hits in the 4 s after each look, his place in the squad, and his runs to cover."""
    span = [k for k in sample if k["four"] is not None]
    seconds = 4 * len(span)
    ground = sum(k["four"][0] for k in span)
    hits = sum(k["four"][1] for k in span)
    print(f"  today: {seconds / 60:.0f} minutes under contact, {ground / seconds:.2f} m gained a second, {hits / max(ground, 1) * 100:.1f} hits taken for 100 m gained; "
        f"open to an enemy {mean(k['four'][2] for k in span):.0%} of the time")
    for what, group in (("walks", [k for k in span if k["state"][6] > 1]), ("stands", [k for k in span if k["state"][6] <= 1])):
        if group:
            print(f"    {what} at the look: {len(group) / len(span):.0%}, open {mean(k['four'][2] for k in group):.0%}, hits a minute {sum(k['four'][1] for k in group) / len(group) * 15:.2f}, "
                f"{mean(k['four'][0] for k in group) / 4:.2f} m a second")
    lag = [k for k in sample if k["lag"] and None not in k["lag"]]
    if lag:
        print(f"    behind the middle of his squad: {mean(k['lag'][0] for k in lag):.1f} m at the look, {mean(k['lag'][1] for k in lag):.1f} m 30 s later; over 15 m behind {mean(k['lag'][0] > 15 for k in lag):.0%} and {mean(k['lag'][1] > 15 for k in lag):.0%}")
    if runs:
        ended = [r for r in runs if r["end"]]
        come = [r for r in ended if r["how"] == "arrived"]
        print(f"    runs to cover: {len(runs)}, by {dict(Counter(r['trigger'] for r in runs).most_common(4))}, arrived {len(come) / len(ended):.0%}")
        if come:
            print(f"      of the arrived: forward (4 m or more on) {mean(r['end'][0] >= 4 for r in come):.0%}, back (4 m or more) {mean(r['end'][0] <= -4 for r in come):.0%}, "
                f"beside {mean(abs(r['end'][0]) < 4 for r in come):.0%}; mean {mean(r['end'][0] for r in come):+.1f} m on and {mean(abs(r['end'][1]) for r in come):.1f} m to a side; took {median(r['took'] for r in come):.1f} s")
            later = [r for r in come if r["lag"]]
            print(f"      behind his squad: {mean(r['lag'][0] for r in later):+.1f} m at the start, {mean(r['lag'][1] for r in later):+.1f} m after 10 s, {mean(r['lag'][2] for r in later):+.1f} m after 30 s ({len(later)})")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("runs", nargs="+")
    parser.add_argument("--by-fight", action="store_true")
    options = parser.parse_args()
    scenes, runs, number = defaultdict(list), defaultdict(list), Counter()
    for folder in options.runs:
        for fight in fights(folder):
            scene = fight["scene"]
            number[scene] += 1
            ticks, ways = fight["ticks"], {}
            # The attackers alone: a reserve of the other side gets a waypoint on some scenes.
            fight["looks"] = [k for k in fight["looks"] if fight["squad"].get(k[1], 9) < 3]

            def behind(uid, at, way, line):
                now = ticks.get(at)
                if not now or uid not in now or not now[uid][11]:
                    return None
                mates = [along(m, way, line) for u, m in now.items() if u != uid and fight["squad"][u] == fight["squad"][uid] and m[11]]
                return median(mates) - along(now[uid], way, line) if mates else None

            leaders = defaultdict(list)
            for look in fight["looks"]:
                if look[3][1]:
                    leaders[fight["squad"].get(look[1])].append((look[0], look[1]))

            def led(uid, at, way, line):
                """His leader's gain in the next 6 s and how far he is ahead, or None."""
                known = [w for w in leaders[fight["squad"].get(uid)] if abs(w[0] - at) <= 6]
                if not known:
                    return None
                boss, second = min(known, key=lambda w: abs(w[0] - at))[1], round(at)
                now, then = ticks.get(second, {}), ticks.get(second + 6, {})
                if boss not in now or boss not in then or uid not in now:
                    return None
                return along(then[boss], way, line) - along(now[boss], way, line), along(now[boss], way, line) - along(now[uid], way, line), \
                    (now[boss][1] - now[uid][1]) * line[1] - (now[boss][2] - now[uid][2]) * line[0]

            mine = []
            for at, uid, block, state, known, way, spots, ms, _ in fight["looks"]:
                line, second = axis(way), round(at)
                ways.setdefault(fight["squad"].get(uid), []).append((at, way))
                why = block or ("fire pause" if state[3] else "")

                def gain(seconds):
                    if at + seconds > fight["seconds"] or uid not in ticks.get(second, {}):
                        return None
                    last = [ticks[t][uid] for t in range(second, second + seconds + 1) if uid in ticks.get(t, {}) and ticks[t][uid][11]]
                    return along(last[-1], way, line) - along(ticks[second][uid], way, line) if last else None
                strict = [s for s in spots if reach(s)]
                hop = False
                for s in strict:
                    hop = hop or any(q[0] >= s[0] + 4 and q[3] == 0 and hypot(q[0] - s[0], q[1] - s[1]) <= 15 for q in spots)
                four = None
                if gain(4) is not None:
                    after = [ticks[t][uid] for t in range(second, second + 4) if uid in ticks.get(t, {}) and ticks[t][uid][11]]
                    four = (gain(4), sum(e[1] == "hit" and e[3][0] == uid and at < e[0] <= at + 4 for e in fight["events"]), mean(m[12] < 2 for m in after) if after else 0)
                mine.append({"fight": fight["name"], "uid": uid, "squad": fight["squad"].get(uid), "at": at, "why": why, "free": not why, "state": state, "known": known, "ms": ms,
                    "strict": strict, "loose": [s for s in spots if reach(s, False)], "any": [s for s in spots if s[0] >= 4 and s[2] <= 15 and s[3] == 0 and s[6] >= 30 and abs(s[1]) <= max(3, s[0] / 2)],
                    "gain": gain(6), "next": hop, "leader": led(uid, at, way, line), "four": four, "lag": (behind(uid, second, way, line), behind(uid, second + 30, way, line))})
            scenes[scene] += mine
            if options.by_fight:
                free = [k for k in mine if k["free"]]
                print(scene, len(mine), f"free {len(free)}, strict {mean(bool(k['strict']) for k in free or mine):.0%}")
            closes = {a[1]: a for a in fight["acts"] if a[0] == "CLOSE"}
            if not fight["looks"]:
                continue
            # The action records carry mission time and the observer the fight's. A look carries both.
            zero = median(look[8] - look[0] for look in fight["looks"])
            for act in fight["acts"]:
                uid = fight["net"].get(act[3]) if act[0] == "OPEN" else None
                squad = fight["squad"].get(uid)
                if uid is None or squad not in ways:
                    continue
                at = act[2] - zero
                near = min(ways[squad], key=lambda w: abs(w[0] - at))
                second = round(at)
                if abs(near[0] - at) > 8 or uid not in ticks.get(second, {}):
                    continue
                man = ticks[second][uid]
                way = [man[1], man[2], *near[1][2:]]
                line = axis(way)
                close = closes.get(act[1])
                row = {"trigger": act[5], "end": None, "how": close[3] if close else "", "took": close[2] - act[2] if close else 0, "lag": None}
                then = ticks.get(round(close[2] - zero), {}).get(uid) if close else None
                if then:
                    row["end"] = (along(then, way, line), (then[1] - way[0]) * line[1] - (then[2] - way[1]) * line[0])
                lags = [behind(uid, second + t, way, line) for t in (0, 10, 30)]
                row["lag"] = None if None in lags else lags
                runs[scene].append(row)
    for scene, looks in scenes.items():
        tell(scene, looks, number[scene])
        today(scene, looks, runs[scene])


main()
