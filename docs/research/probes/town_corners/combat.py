"""Twelve matched town pairs with Body and Cover on, changing the Halt clock."""
from collections import Counter, defaultdict
import json
from math import sqrt
from pathlib import Path
import re
from statistics import mean, stdev
import sys

from arms import bench, SITES, SLOTS
from read import records, require
from run import COMBAT_ARMS, PANEL


def origins(lines, rows, t0):
    """Require a holding event and a synchronous win for a stop without travel."""
    ids, labels, actions = {}, {}, {}
    landings, stops = defaultdict(list), defaultdict(list)
    wins, counts = [], Counter()
    for line in lines:
        if "[BTF_ROSTER]" in line:
            for soldier in json.loads(line.split("] ")[1].rstrip('"').replace('""', '"')):
                ids[soldier[-1]] = soldier[0]
                uid, squad, member, side = soldier[:4]
                labels[uid] = f"{'B' if side == 'W' else 'O'} Alpha 1-{squad % 3 + 1}:{member + 1}"
        if "[BTF_EVT]" in line and '""holding""' in line:
            at, tag, uid, event = json.loads(line.split("] ")[1].rstrip('"').replace('""', '"'))
            if tag == "own" and event[:3] == ["cover", "holding", "halt"]:
                stops[uid].append(at + t0)
        if "actual=halt" in line:
            match = re.search(r'"([\d.]+) \[bcombat .*?position unit=(.*?) source=', line)
            if match:
                wins.append((float(match[1]), match[2]))
        if "[BC_ACT] " not in line:
            continue
        event = json.loads(line.split("[BC_ACT] ")[1])
        if event[0] == "OPEN":
            actions[event[1]] = ids[event[3]], event[5]
        elif event[0] == "CLOSE" and event[4] == "holding":
            uid, trigger = actions[event[1]]
            landings[uid].append((event[2], trigger))
    for row in rows:
        if row[0] != "startHalt":
            continue
        _, uid, at, _ = row
        trips = [kind for t, kind in landings[uid] if abs(t - at) < .19]
        if len(trips) == 1:
            counts["from " + trips[0]] += 1
        elif not trips and any(abs(stop - at) < .17 and abs(stop - t) < .012
                               for stop in stops[uid] for t, name in wins if name == labels[uid]):
            counts["here"] += 1
        else:
            counts["unmatched"] += 1
    return counts


def observe(path, arm, town, slot):
    lines = path.read_text().splitlines()
    meta = json.loads(lines[0])
    require(meta["ok"] and (meta["arm"], meta["town"], meta["slot"], meta["variant"]) ==
            (arm, town, slot, PANEL[slot - 1]), f"wrong or failed fight {path}")
    rows = list(records(lines))
    done, = [r for r in rows if r[0] == "done"]
    require(done[1] == 900 and done[3] == 0, "incomplete census")
    flags = [r[1:] for r in rows if r[0] == "flags"]
    require(flags == [[True, True, arm == "combat", 10, [300, 120], [8, 6], 10]] * 2, "wrong flags")
    result, = [line for line in lines if "[BCOMBAT_BENCH]" in line]
    values = dict(word.split("=") for word in result.replace('"', '').split() if "=" in word)
    _, alive, dead = bench(lines, done[-1])
    count = Counter(alive=alive, dead=dead, gain=float(values["aFwdM"]),
                    stops=100 * float(values["aSustStp"]), fps=float(values["fpsMean"]))
    count.update(origins(lines, rows, done[-1]))
    end = done[-1] + 150
    seen, starts, breaks = set(), {}, {}
    delays, late = [], set()
    beginnings, departures = {}, defaultdict(list)
    for line in lines:
        if "[BTF_EVT]" in line and '""departed""' in line:
            t, tag, who, data = json.loads(line.split("] ")[1].rstrip('"').replace('""', '"'))
            if tag == "own" and data[:2] == ["cover", "departed"]:
                departures[who].append(t + done[-1])

    def finish(uid, at, cause):
        if uid in breaks:
            began, why = breaks.pop(uid)
            duration = round(at - began, 3)
            delays.append((town, slot, uid, began, duration, why, cause))
            if duration > 5:
                late.add((uid, beginnings[uid]))
                count[why[0] + " late"] += 1
                count["break late"] += why[0] != "gap"
        if cause != "closed":
            # Sensitivity check. The order can survive his leaving the spot.
            start = beginnings.pop(uid)
            left = next((t for t in departures[uid] if start - .1 <= t <= at + .1), at)
            count["away"] += max(0, at - left)

    for tag, *row in rows:
        if tag == "second":
            sec, who, sight, incoming, moving, screen, held = row[:7]
            require((sec, who) not in seen, "duplicate sample")
            seen.add((sec, who))
            if sight or incoming:
                count["contact"] += 1
                count["hold" if held else "moving" if moving else "close" if screen == 1 else "open"] += 1
        elif tag == "startHalt":
            who, t, _ = row
            require(who not in starts, "two holds at once")
            starts[who] = (t, "")
            beginnings[who] = t
            count["holds"] += 1
        elif tag in ("pose", "endHalt"):
            who, t = row[:2]
            at, pose = starts.pop(who)
            require(t >= at and (pose or t == at), "missing stance")
            count["halt"] += t - at
            count[pose] += t - at
            if tag == "pose":
                starts[who] = (t, row[2])
            else:
                finish(who, t, "released" if row[2] else "dead")
        elif tag == "break":
            who, t, reason = row[:3]
            if reason:
                breaks.setdefault(who, (t, row[2:]))
            else:
                finish(who, t, "closed")
        elif tag in ("hurt", "turn", "laneLook", "opening"):
            count[tag] += 1
            if tag == "hurt":
                count["hit " + row[2]] += 1
    for who, (at, pose) in starts.items():
        count["halt"] += end - at
        count[pose] += end - at
        finish(who, end, "censored")
    require(not breaks and count["contact"] > 0, "unmatched observations")
    for key in ("open", "hold"):
        count[key + "%"] = 100 * count[key] / count["contact"]
    count["late"] = sum(d[4] > 5 for d in delays)
    count["late holds"] = len(late)
    count["remaining"] = count["halt"] - count["away"]
    return meta["mod"], count, delays


def interval(value, se):
    return f"{value:.3f} [{value - 2.201 * se:.3f}, {value + 2.201 * se:.3f}]"


def rate(rows):
    seconds = sum(r["halt"] for r in rows)
    return 100 * sum(r["hurt"] for r in rows) / seconds if seconds else float("nan")


def compare(a, b):
    require(len(a) == len(b) == 12, "need twelve pairs")
    for k in ("open%", "hold%", "holds", "halt", "PRONE", "CROUCH", "STAND", "opening",
              "turn", "laneLook", "gain", "stops", "alive", "dead", "late", "late holds",
              "break late", "gap late", "leader late", "epoch late", "remaining", "away"):
        x, y = [[r[k] for r in arm] for arm in (a, b)]
        diff = [on - off for off, on in zip(x, y)]
        print(k, round(mean(x), 3), round(mean(y), 3), interval(mean(diff), stdev(diff) / sqrt(12)))
    if all(r["halt"] > 0 for r in a + b):
        for k in ("PRONE", "CROUCH"):
            x, y = [[100 * r[k] / r["halt"] for r in arm] for arm in (a, b)]
            diff = [on - off for off, on in zip(x, y)]
            print(k, "%", mean(x), mean(y), interval(mean(diff), stdev(diff) / sqrt(12)))
    for factor in (1, 1.5):
        omit = [rate(b[:i] + b[i+1:]) - factor * rate(a[:i] + a[i+1:]) for i in range(12)]
        se = sqrt(11 / 12 * sum((v - mean(omit)) ** 2 for v in omit))
        print("hits per 100 s vs", factor, "times clock", interval(rate(b) - factor * rate(a), se))


def main(root):
    hashes, results = set(), []
    for arm in COMBAT_ARMS:
        rows, spells = [], []
        for town in SITES:
            for slot in SLOTS:
                digest, counts, delays = observe(root / arm / f"{town}-{slot}.rpt", arm, town, slot)
                hashes.add(digest)
                rows.append(counts)
                spells.extend(delays)
        totals = sum(rows, Counter())
        print(arm, "pooled", {k: round(v, 3) for k, v in totals.items() if not k.endswith("%")})
        print("open, hold, hits per 100 s", *(100 * totals[k] / totals["contact"] for k in ("open", "hold")), rate(rows))
        print("breaks", len(spells), Counter(d[6] for d in spells))
        for delay in spells:
            if delay[4] > 5:
                print("late", delay)
        results.append(rows)
    require(len(hashes) == 1, "mixed builds")
    print("addon", hashes.pop())
    compare(*results)


if __name__ == "__main__":
    main(Path(sys.argv[1]))
