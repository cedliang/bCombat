"""Compare the quiet watcher on matched ground, keeping each fight together."""
from collections import Counter
from itertools import product
from pathlib import Path
from statistics import median, quantiles
import argparse

from read import panel, require
from tables import num, frac, table


def pulses(f):
    return [(at, i) for at, i, phase, *_ in f.data["owner"]
            if phase == "pulsed" and f.lull <= at < f.after]


def sample(f):
    men = list(f.samples.values())
    held = [m for m in men if m.hold]
    spot = [m for m in held if m.spot]
    halt = [m for m in held if m.epoch >= 0]
    last = [m for m in men if m.sec == 299]
    return dict(live=len(men), held=len(held), halt=len(halt), spot=len(spot), away=len(held) - len(spot),
                pulses=len(pulses(f)), survivors=len(last), final=sum(m.spot for m in last),
                expired=sum(m.at >= f.holds[m.hold].deadline(m.at) for m in held),
                pending=sum(not m.hold and m.retained == "order hidden" for m in men))


def injuries(f, start):
    if start is None:
        return [], []
    hits = f.hits(start)
    fatal = [r for r in f.data["fatal"] if start <= r[0] < start + 30]
    # A killing Hit can precede the cleanup of a claim. Use that event if
    # available, then the last frame's hold and posture at Killed.
    by_time = {tuple(r[:2]): r for r in hits}
    deaths = [by_time.get((t, i), [t, i, pose, bool(hold)]) for t, i, pose, hold in fatal]
    require(len(deaths) == sum(start <= t < start + 30 and i < 8 for t, i in f.data["death"]), "missing deaths")
    return hits, deaths


def outcome(f):
    r = sample(f)
    if f.march:
        orders = list(f.late())
        r.update(moving=[v[2] for v in orders if v[2] is not None],
                 rested=[v[2] for v in orders if v[0].speed < .5 and v[2] is not None],
                 censored=[v[2] if v[2] is not None else 90 for v in orders],
                 held_start=[v[2] for v in orders if v[0].hold and v[2] is not None],
                 late=sum(bool(v[4] and v[4][2]) for v in orders))
    else:
        line, _, see, shot = f.return_times()
        r["line"] = line - f.after if line is not None else None
        for k, t in (("see", see), ("shot", shot)):
            r[k] = t - line if line is not None and t is not None else None
        for start, label in ((f.after, ""), (line, "_line")):
            hits, deaths = injuries(f, start)
            require(start is None or f.stop >= start + 30, "short follow-up " + f.name)
            r["hits" + label] = len(hits)
            r["dead" + label] = len(deaths)
            r["men" + label] = len({x[1] for x in hits})
    return r


def totals(group):
    total = Counter()
    for f in group:
        total.update(sample(f))
    return total


def audit(fs):
    rows = []
    for arm in ("off", "on"):
        c = Counter()
        for f in fs:
            if f.arm != arm:
                continue
            for m in f.samples.values():
                if m.hold and m.epoch >= 0:
                    c["halt"] += 1
                    c["away"] += not m.spot
                    c["screen"] += m.screen and m.spot
                    if m.spot:
                        c[f.holds[m.hold].origin] += 1
            last = {}
            for t, uid in pulses(f):
                h, = [h for h in f.holds.values() if h.uid == uid and h.begin <= t <= h.end]
                require(h.epoch >= 0 and t < h.deadline(t), "pulse outside Halt")
                require(t - last.get(h.hid, -1) >= .499, "rapid pulse")
                last[h.hid] = t
                # The probe can see a sight between two visits by the
                # soldier's own focus observer. Check the full event log.
                c["recent"] += any(at <= t and t - stamp < 10 for at, _, _, stamp, *_ in f.data["sight"])
            c["holders"] += len(last)
            for t, _, phase, *_ in f.data["owner"]:
                if f.lull <= t < f.after:
                    c[phase] += 1
        rows.append([arm, *(c[k] for k in ("halt", "trip", "here", "screen", "away", "ended", "renewed", "holders", "recent"))])
    table("Keep;Halt s;At trip spot;At original spot;At spot screened;Away;Departures;Renewals;Holds pulsed;Recent", rows)


def interval(pairs, measure, other=(), scale=1):
    def difference(rows):
        left, right = zip(*rows)
        a, b = measure(left), measure(right)
        return None if a is None or b is None else b - scale * a

    # Count permutations once. Resample the six returns and three orders
    # separately, even when computing the overall share. Some resamples
    # can have no holder at all. A rate is undefined on those.
    def samples(group):
        n = len(group)
        counts = Counter(tuple(sorted(r)) for r in product(range(n), repeat=n))
        return [(tuple(group[i] for i in key), v) for key, v in counts.items()]

    point = difference(tuple(pairs) + tuple(other))
    values = []
    for (x, nx), (y, ny) in product(samples(pairs), samples(other)):
        delta = difference(x + y)
        if delta is not None:
            values.extend([delta] * (nx * ny))
    if not values:
        return "–"
    q = quantiles(values, n=40, method="inclusive")
    return f"{point:+.2f} [{q[0]:+.2f}, {q[-1]:+.2f}]"


def compare(fs):
    pairs = []
    marches = []
    for off, on in zip(fs[::2], fs[1::2], strict=True):
        require((off.slot, off.town) == (on.slot, on.town) and off.arm == "off" and on.arm == "on", "wrong pair")
        (marches if on.march else pairs).append((outcome(off), outcome(on)))

    seen = [(a, b) for a, b in pairs if a["see"] is not None and b["see"] is not None]
    def share(group):
        return 100 * sum(r["spot"] for r in group) / sum(r["live"] for r in group)

    def rate(group):
        held = sum(r["held"] for r in group)
        return 60 * sum(r["pulses"] for r in group) / held if held else None

    def start(group, key):
        times = [v for r in group for v in r[key]]
        return median(times) if times else None

    rows = []
    for label, group, extra, measure in [
        ("At spot, points", pairs, marches, share),
        ("At spot, returns, points", pairs, (), share),
        ("At spot, MOVE, points", marches, (), share),
        ("At 300 s, men", pairs, (), lambda g: sum(r["final"] for r in g)),
        ("Away, s", pairs, marches, lambda g: sum(r["away"] for r in g)),
        ("Pulses per hold minute", pairs, marches, rate),
        ("MOVE, median s", marches, (), lambda g: start(g, "moving")),
        ("MOVE, stationary starts", marches, (), lambda g: start(g, "rested")),
        ("MOVE, nonstarters at 90 s", marches, (), lambda g: start(g, "censored")),
        ("MOVE, held at order", marches, (), lambda g: start(g, "held_start")),
        (f"Sight lag, {len(seen)} pairs, median s", seen, (), lambda g: median(r["see"] for r in g)),
        ("Hit events", pairs, (), lambda g: sum(r["hits"] for r in g)),
        ("Dead", pairs, (), lambda g: sum(r["dead"] for r in g)),
    ]:
        if not group:
            continue
        left, right = zip(*group, *extra)
        harm = interval(group, measure, scale=1.5) if label in ("Hit events", "Dead") else "–"
        rows.append([label, num(measure(left)), num(measure(right)), interval(group, measure, extra), harm])
    table("Outcome;Off;On;Change [95%];On less 1.5 × off [95%]", rows)


def main(fs):
    require(all(f.meta.get("keep") for f in fs), "requires the quiet watcher comparison")
    results = {f: outcome(f) for f in fs}
    rows = []
    for name, g in [(f.name, [f]) for f in fs] + [(k, [f for f in fs if f.arm == k]) for k in ("off", "on")]:
        r = totals(g)
        rows.append([name, r["live"], r["held"], r["spot"], frac(r["spot"], r["live"]), r["away"],
                     r["expired"], r["pending"], r["pulses"], num(60 * r["pulses"] / r["held"] if r["held"] else None),
                     f'{r["final"]}/{r["survivors"]}' if r["survivors"] else "–"])
    table("Fight;Live;Held;At spot;Share;Away;Past cap;Hidden order;Pulses;Per hold min;At 300 s", rows)
    rows = []
    for f, r in results.items():
        if f.march:
            continue
        follow = [r["hits_line"], r["dead_line"]] if r["line"] is not None else ["–", "–"]
        rows.append([f.name, len(f.snapshot), f.seconds[f.n - 1][-2], num(f.recent), num(r["line"]),
                     num(r["see"]), num(r["shot"]), r["hits"], r["men"], r["dead"], *follow])
    table("Return;Post;Foes;Age;Line;Sight lag;Shot lag;Hits;Men hit;Dead;Line hits;Line dead", rows)
    rows = []
    for f, r in results.items():
        if not f.march:
            continue
        orders = list(f.late())
        ends = [v[1] for v in orders if v[1] is not None]
        rows.append([f.name, len(orders), sum(bool(v[0].hold) for v in orders), num(max(ends, default=None)),
                     len(r["moving"]), num(median(r["moving"]) if r["moving"] else None), r["late"]])
    table("MOVE;Men;Held;Last release s;Moved;Median s;Held at 10 s", rows)
    rows = []
    for k in ("off", "on"):
        for basis in ("return", "line"):
            groups = [injuries(f, f.after if basis == "return" else f.return_times()[0])
                      for f in fs if f.arm == k and not f.march]
            for kind, bucket in zip(("hits", "dead"), zip(*groups)):
                c = Counter((pose, held) for group in bucket for _, _, pose, held in group)
                require(all(p in ("PRONE", "CROUCH", "STAND") for p, h in c), str(c))
                rows.append([k, basis, kind, sum(c.values()), *(c[p,h] for h in (True, False)
                             for p in ("PRONE", "CROUCH", "STAND"))])
    table("Keep;From;Count;Total;Held prone;Kneeling;Standing;Out prone;Kneeling;Standing", rows)
    compare(fs)
    audit(fs)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    main(panel(parser.parse_args().root))
