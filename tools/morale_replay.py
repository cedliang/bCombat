"""Compare morale curves on identical synthetic inputs or a benchmark RPT.

Run python3 tools/morale_replay.py [container.log ...]. Live replay bins events
by second, uses recorded cover and fix quality, and assumes undamaged half skill.
It is a sensitivity model. The fixed alternative of 34 points and half boldness
make Press crossings comparable without claiming to reproduce the live solver.
"""

import csv
import json
import math
import sys
from collections import defaultdict


def timelines():
    # Alert gain, suppression gain, first and last seconds of maintained contact.
    for name, alerts, incoming, end in [
        ("contact", {0: 25}, {}, 9),
        ("watch", {0: 25}, {}, 60),
        ("friendly", dict.fromkeys(range(10), 4), {}, -1),
        ("report", {0: 8}, {}, -1),
        ("reports", dict.fromkeys(range(20), 8), {}, -1),
        ("passes", {}, dict.fromkeys(range(12), 18), -1),
        ("hit", {}, {0: 80}, -1),
        ("lull", {0: 25, 20: 8}, {0: 65}, 30),
        ("interrupted", {}, {0: 80, 35: 25}, -1),
        ("lost", {0: 25}, {}, 35),
    ]:
        events = defaultdict(list)
        for source, kind in [(alerts, "alert"), (incoming, "suppression")]:
            for second, amount in source.items():
                events[second].append((kind, amount))
        yield name, events, {i: (i <= end, 1) for i in range(181)}


def traces(path):
    samples = defaultdict(dict)
    events = defaultdict(lambda: defaultdict(list))
    with open(path, errors="replace") as stream:
        for line in stream:
            for tag in ("BCB_SAMPLE", "BCB_EVENT"):
                marker = "[" + tag + "] "
                if marker not in line:
                    continue
                row = json.loads(line.split(marker)[1].strip().rstrip('"').replace('""', '"'))
                second, unit = int(row[0]), row[1]
                if tag == "BCB_SAMPLE":
                    age, err, dist, mult = row[6:10]
                    samples[unit][second] = (0 <= age < 10 and 0 < dist <= 150 and
                                             0 <= err <= max(2, 0.2 * dist), mult)
                else:
                    kind, amount = row[2:4]
                    if kind == "recover":
                        continue
                    channel = "suppression" if kind in ("hit", "posture", "pass") else "alert"
                    events[unit][second].append((channel, amount))
    for unit, records in samples.items():
        yield f"{path}/{unit}", events[unit], records


def replay(events, samples, model, skill=0.5):
    raw = level = carry = 0
    last_alert = last_hit = last_pose = -100
    fixed, cover = False, 1
    values = []
    start = min(min(samples), min(events, default=min(samples)))
    for now in range(start, max(samples) + 1):
        fixed, cover = samples.get(now, (fixed, cover))
        if model != "hold" or now - last_alert > 5:
            raw *= 0.5 ** (1 / 30)
        for channel, amount in events.get(now, []):
            if channel == "alert":
                if amount > 0:
                    gain = amount * (1.25 if model == "alert_gain" else 1)
                    raw += (100 - raw) * min(100, gain) / 100
                    last_alert = now
            else:
                last_pose = now
                if amount > 0:
                    gain = amount * (1.25 if model == "suppression_gain" else 1)
                    level = min(100, math.ceil(level + (100 - level) * gain / 100))
                    last_hit, carry = now, 0
        wait = 3 if model == "delay" else 1
        if level and now - last_hit >= wait and now > last_pose:
            factor = {"slow": 0.75, "fast": 1.25}.get(model, 1)
            carry += max(1, 2 * (1 - level / 100) * skill * factor) * cover
            level = max(0, level - int(carry))
            carry = carry % 1 if level else 0
        alert = max(raw, 20) if model == "floor" and fixed else raw
        pressure = min(1, max(0, (level - 20) / 45))
        press = (1 - pressure) * (25 + 7.5 + alert / 10) - 80 * pressure
        values.append((alert, level, press > 34))
    alerts, levels, decisions = zip(*values)
    changes = sum(a != b for a, b in zip(decisions, decisions[1:]))
    stats = []
    for series in [alerts, levels]:
        peak = max(series)
        at = series.index(peak)
        stats.append(round(peak, 2))
        for threshold in [peak / 2, 0.5]:
            stats.append(next((i - at for i in range(at, len(series)) if series[i] <= threshold), ""))
    return [*stats, sum(x > 20 for x in levels), sum(x > 65 for x in levels),
            changes, round(alerts[min(60, len(alerts) - 1)], 2), round(alerts[-1], 2)]


if __name__ == "__main__":
    out = csv.writer(sys.stdout)
    out.writerow("case skill model alert_peak alert_half_s alert_settle_s sup_peak sup_half_s sup_settle_s above20 above65 switches alert60_or_end end".split())
    cases = (c for path in sys.argv[1:] for c in traces(path)) if len(sys.argv) > 1 else timelines()
    for name, events, samples in cases:
        for skill in ([0.5] if len(sys.argv) > 1 else [0.5, 1]):
            for model in ("base", "floor", "hold", "delay", "slow", "fast", "alert_gain", "suppression_gain"):
                out.writerow([name, skill, model, *replay(events, samples, model, skill)])
