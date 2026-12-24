"""The requests to run to cover: what can be joined, predicted against actual time, and what follows slow runs.

    python3 -I runs.py PANELS [--part join|places|time|slow|actual|all] [--arms B] [--group K80]

PANELS is the directory that holds P1a, P1b and the other panels. Shipped squads only, unless --arms names others.
"""
import argparse
from collections import Counter, defaultdict
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import fights  # noqa: E402
from stats import mean, median, slope, spearman  # noqa: E402

AFTER = 10
MARK = 1.5
# Hits a second that the design's weights give each state: 0.13 kneeling with a view, times 2.3, 1.8 or 0.23.
DUE = {"run": 0.30, "lies, sees": 0.234, "held, blind": 0.03, "lies, blind": 0.03, "kneels, blind": 0.03, "stands, blind": 0.03}


def crossing(gain, metres):
    """Seconds after the request at which he had gained so many metres, between samples."""
    before = (0.0, 0.0)
    for t, g in gain:
        if g >= metres:
            return before[0] + (t - before[0]) * (metres - before[1]) / max(1e-6, g - before[1])
        before = (t, g)
    return None


def within(times, a, b):
    return sum(a < t <= b for t in times)


def flat(m):
    out = []
    for s in m["squads"]:
        for u in s["men"]:
            for r in u["runs"]:
                t = r["t"]
                row = {k: v for k, v in r.items() if k not in ("at", "to", "gain")}
                row.update(arm=s["arm"], lane=s["lane"], took=r["ended"] - t, whole=t + AFTER <= s["end"],
                           hits=within(u["hits"], t, t + AFTER), hits20=within(u["hits"], t, t + 20), before=within(u["hits"], -99, t),
                           died=u["died"] is not None and t < u["died"] <= t + AFTER,
                           dead_after=u["died"] is not None and r["ended"] < u["died"] <= r["ended"] + AFTER, shots=within(u["shots"], t, t + AFTER),
                           passes=within(u["passes"], t, t + AFTER), parts=within(u["parts"], t, t + AFTER))
                view = 0.0
                for a, b in zip(u["rows"], u["rows"][1:] + [None]):
                    lo, hi = max(t, a["t"]), min(t + AFTER, b["t"] if b else u["died"] or a["t"] + 0.3)
                    view += max(0.0, hi - lo) * (a["sees"] > 0)
                row["view"] = view
                # The ten seconds taken apart: on this run, and after it by whether he holds a place or not, seen or not.
                segs = list(fights.segments(s, u, t, t + AFTER))
                for k, ((a, b, q, _, held, _), n) in enumerate(zip(segs, fights.pour(u["hits"], segs))):
                    phase = "run" if b <= r["ended"] + 1e-6 else "again" if any(o["t"] <= a < o["ended"] for o in u["runs"]) else "held" if held else "open"
                    row["s " + phase] = row.get("s " + phase, 0) + b - a
                    row["h " + phase] = row.get("h " + phase, 0) + n
                    row["due"] = row.get("due", 0) + DUE.get(fights.state(q, phase in ("run", "again"), held), 0.13) * (b - a)
                if "gain" in r:
                    stop = min(r["ended"], u["died"] or 1e9) - t
                    gain = [(q, g) for q, g in r["gain"] if q <= stop + 0.35]
                    row["metre"] = crossing(gain, min(1.0, 0.5 * r["dist"]))
                    row["near"] = crossing(gain, r["dist"] - 1.0) if r["dist"] > 1.5 else None
                    # The state at a fixed moment, for men then alive and unhurt, in the run or already at the place.
                    ok = (u["died"] is None or u["died"] > t + MARK) and not within(u["hits"], t, t + MARK) \
                        and not (r["end"] == "called off" and row["took"] <= MARK)
                    row["mark"] = (row["metre"] is not None and row["metre"] <= MARK) if ok else None
                    row["hits_mark"], row["died_mark"] = within(u["hits"], t + MARK, t + AFTER), u["died"] is not None and t + MARK < u["died"] <= t + AFTER
                    if r["end"] == "arrived":
                        x, y = fights.position(u["rows"], u["times"], r["ended"] + 0.3)
                        row["off_place"] = ((x - r["to"][0]) ** 2 + (y - r["to"][1]) ** 2) ** 0.5
                if "bearing" in r and "stance" in r:
                    still = r["speed"] < fights.STILL
                    low, high = (fights.price(w, r["stance"], r["bearing"], r["dist"]) for w in ("hop", "doMove"))
                    row.update(still=still, low=min(low, high), high=max(low, high), hop_price=low, walk_price=high,
                               price=fights.price(r["first"], r["stance"], r["bearing"], r["dist"]) if r["first"] else None)
                out.append(row)
    return dict(panel=m["panel"], fps=m["fps"], mission=m["mission"], rows=out)


def early(r):
    return 0 <= r["t"] < fights.FINE


def chain(rows):
    """Requests that survive each join, one after the other."""
    steps = [("requests", lambda r: True), ("in the first 20 s after contact", early), ("ten seconds of log after it", lambda r: r["whole"]),
             ("stance, speed and heading at the request", lambda r: "stance" in r), ("place and distance", lambda r: "dist" in r),
             ("only one barrier fits", lambda r: r.get("alone")), ("a first order", lambda r: r["first"] is not None),
             ("the first metre, or the run ended before it", lambda r: r.get("metre") is not None or r["end"] != "window")]
    left, out = rows, []
    for name, ok in steps:
        left = [r for r in left if ok(r)]
        out.append((name, len(left)))
    return out


def usable(r):
    return early(r) and r["whole"] and r.get("price") is not None


def part_join(ms, args):
    rows = [r for m in ms for r in m["rows"]]
    print(f"{len(ms)} missions, {len(rows)} requests of {args.arms}")
    for name, n in chain(rows):
        print(f"  {n:6d}  {name}")
    print("  usable for the price (all but 'only one barrier fits'):", sum(map(usable, rows)))
    gone = [r for r in rows if r["end"] in ("arrived", "called off")]
    print("  dead within ten seconds of the end:", {e: f"{mean(r['dead_after'] for r in gone if r['end'] == e):.2f}" for e in ("arrived", "called off")})
    print("  ends:", dict(Counter(r["end"] for r in rows)), "why called off:", Counter(r.get("why_end") for r in rows if r["end"] == "called off").most_common(6))
    use = [r for r in rows if usable(r)]
    print("  first order:", Counter((("still" if r["still"] else "moving"), r["first"], r["why"]) for r in use).most_common(14))
    print("  stance:", Counter((("still" if r["still"] else "moving"), r["stance"]) for r in use).most_common())
    print("  bearing:", Counter("ahead" if r["bearing"] < 45 else "beside" if r["bearing"] < 135 else "behind" for r in use))
    print("  distance m:", sorted(Counter(round(r["dist"]) for r in use).items()))
    print("  moving, low and high guess differ by (median s):", round(median([r["high"] - r["low"] for r in use if not r["still"]]), 2))
    print("  all requests: moving", sum(r.get("speed", -1) >= fights.STILL for r in rows), "still", sum(0 <= r.get("speed", -1) < fights.STILL for r in rows), "no sample", sum("speed" not in r for r in rows))


def part_places(ms, args):
    print("The place derived at the request against where the men who arrived came to rest")
    for name, ok in (("one barrier fits", lambda r: r["alone"]), ("more than one fits", lambda r: not r["alone"]), ("all", lambda r: True)):
        got = [r["off_place"] for m in ms for r in m["rows"] if "off_place" in r and ok(r)]
        print(f"  {name:20s} n={len(got):5d}  within 2 m {mean(g < 2 for g in got):.2f}, median {median(got):.2f} m")


def part_time(ms, args):
    print("Predicted against actual seconds. Arrived = the note that he holds; near = within a metre of the place.")
    print(f"{'start, first order':32s}{'n':>6s}{'arrived':>8s}{'price':>7s}{'near':>7s}{'hold':>7s}{'miss':>7s}{'|miss|':>7s}{'metre':>7s}{'rank r':>14s}")
    groups = [("still, hop", lambda r: r["still"] and r["first"] == "hop", "price"), ("still, doMove", lambda r: r["still"] and r["first"] != "hop", "price"),
              ("still, all", lambda r: r["still"], "price")]
    groups += [(f"still, {name}", lambda r, s=s: r["still"] and r["stance"] == s, "price") for s, name in (("S", "upright"), ("C", "crouched"), ("P", "prone"))]
    for first in ("hop", "doMove"):
        for guess in ("low", "high"):
            groups.append((f"moving, {first}, {guess} guess", lambda r, f=first: not r["still"] and (r["first"] == "hop") == (f == "hop"), guess))
    groups += [("moving, all, low guess", lambda r: not r["still"], "low"), ("moving, all, high guess", lambda r: not r["still"], "high")]
    for name, ok, key in groups:
        per = [(m["panel"], [r for r in m["rows"] if usable(r) and ok(r)]) for m in ms]
        rows = [r for _, rs in per for r in rs]
        done = [r for r in rows if r["end"] == "arrived"]
        both = [r for r in done if r["near"] is not None]

        def rank(sample):
            return spearman([(r[key], r["took"]) for x in sample for r in x["rows"] if r["end"] == "arrived"])
        value, err = fights.resample([dict(panel=p, rows=rs) for p, rs in per], rank, n=200)
        print(f"{name:32s}{len(rows):6d}{len(done):8d}{median([r[key] for r in done]):7.2f}{median([r['near'] for r in both]):7.2f}{median([r['took'] for r in done]):7.2f}"
              f"{median([r['took'] - r[key] for r in done]):7.2f}{median([abs(r['took'] - r[key]) for r in done]):7.2f}"
              f"{median([r['metre'] for r in done if r['metre'] is not None]):7.2f}{value:8.2f} ±{err:.2f}")
    print("Ends by how the price ranks them inside each start (quick, middle, slow third)")
    for name, ok, key in (("still", lambda r: r["still"], "price"), ("moving, low", lambda r: not r["still"], "low"), ("moving, high", lambda r: not r["still"], "high")):
        rows = sorted((r for m in ms for r in m["rows"] if usable(r) and ok(r)), key=lambda r: r[key])
        for k, third in enumerate(("quick", "middle", "slow")):
            rs = rows[k * len(rows) // 3:(k + 1) * len(rows) // 3]
            ends = Counter(r["end"] for r in rs)
            print(f"  {name:13s}{third:7s} n={len(rs):5d} price {rs[0][key]:.2f}-{rs[-1][key]:.2f} s: arrived {ends['arrived'] / len(rs):.2f}, dead on it {ends['dead'] / len(rs):.2f}, "
                  f"called off {ends['called off'] / len(rs):.2f}; in 10 s: hits {mean(r['hits'] for r in rs):.2f}, dead {mean(r['died'] for r in rs):.2f}, rounds {mean(r['shots'] for r in rs):.1f}, view {mean(r['view'] for r in rs):.1f} s")


BINS = (0, 1, 2, 3, 5, 7, 10, 15, 20)


def controls(r, full=True):
    """full: every control. A string of letters: only these of v (views), p (place in the squad), h (hits before)."""
    x = [float(a <= r["t"] < b) for a, b in zip(BINS[1:], BINS[2:])]
    x += [float(r["foes"] == n) for n in range(1, 7) if n != 3]
    x += [float(r["lane"] % 3 == c) for c in (1, 2)]
    use = "vph" if full is True else full or ""
    x += [float(r["seen"] == n) for n in (1, 2, 3)] * ("v" in use) + [float(r["i"] == n) for n in range(1, 6)] * ("p" in use)
    x += [float(min(r["before"], 3) == n) for n in (1, 2, 3)] * ("h" in use)
    return x


def fit(ms, ok, key, what, extra=lambda r: [], full=True):
    per = [(m["panel"], [([float(r[key])] + controls(r, full) + extra(r), float(r[what])) for r in m["rows"] if usable(r) and ok(r)]) for m in ms]
    return (*slope(per), sum(len(p[1]) for p in per))


def halves(ms):
    return [("all", ms), ("30 fps", [m for m in ms if m["fps"] == 30]), ("60 fps", [m for m in ms if m["fps"] == 60]),
            ("even", [m for m in ms if m["mission"] % 2 == 0]), ("odd", [m for m in ms if m["mission"] % 2])]


def part_slow(ms, args):
    print("Change for each predicted second more, inside the mission. The sum predicts +0.27 hits.")
    tests = [("still, price", lambda r: r["still"], "price"), ("moving, low guess", lambda r: not r["still"], "low"), ("moving, high guess", lambda r: not r["still"], "high"),
             ("moving, by first order", lambda r: not r["still"], "price"), ("everybody, by first order", lambda r: True, "price")]
    for name, ok, key in tests:
        for half, some in halves(ms) if name.startswith(("still", "moving, low", "moving, high")) else [("all", ms)]:
            h, he, n = fit(some, ok, key, "hits")
            d, de, _ = fit(some, ok, key, "died")
            line = f"  {name:27s}{half:7s} n={n:5d}  hits {h:+.3f} ±{he:.3f}   deaths {d:+.3f} ±{de:.3f}"
            if half == "all":
                a, ae, _ = fit(some, ok, key, "hits", full=False)
                line += f"   fewer controls: hits {a:+.3f} ±{ae:.3f}"
            print(line)
    print("Which control matters: hits for each predicted second more, with time, ambushers alive, field and one more")
    for name, use in (("nothing more", ""), ("views of him", "v"), ("place in the squad", "p"), ("hits before", "h"), ("all three", "vph")):
        cells = [fit(ms, ok, key, "hits", full=use)[:2] for ok, key in ((lambda r: r["still"], "price"), (lambda r: not r["still"], "low"))]
        print(f"  {name:22s} still {cells[0][0]:+.3f} ±{cells[0][1]:.3f}   moving, low guess {cells[1][0]:+.3f} ±{cells[1][1]:.3f}")
    print("Still starts, one part of the price at a time")
    posture = lambda r: [float(r["stance"] == "C"), float(r["stance"] == "P")]
    for name, ok, key, extra in (("same stance", lambda r: r["still"], "price", posture),
                                 ("same stance and order", lambda r: r["still"], "price", lambda r: posture(r) + [float(r["first"] == "hop")]),
                                 ("first request only, all", lambda r: r["still"] and r["nth"] == 0, "price", lambda r: []),
                                 ("only one barrier fits", lambda r: r["still"] and r["alone"], "price", lambda r: []),
                                 ("not hit before", lambda r: r["still"] and r["before"] == 0, "price", lambda r: []),
                                 ("not the leader", lambda r: r["still"] and r["i"] > 0, "price", lambda r: []),
                                 ("hop only", lambda r: r["still"] and r["first"] == "hop", "price", lambda r: []),
                                 ("doMove only", lambda r: r["still"] and r["first"] != "hop", "price", lambda r: []),
                                 ("metres instead of seconds", lambda r: r["still"], "dist", lambda r: [])):
        h, he, n = fit(ms, ok, key, "hits", extra)
        d, de, _ = fit(ms, ok, key, "died", extra)
        print(f"  {name:34s} n={n:5d}  hits {h:+.3f} ±{he:.3f}   deaths {d:+.3f} ±{de:.3f}")
    for name, what in (("rounds fired", "shots"), ("seconds with a view", "view"), ("hits, every hit event", "parts"), ("hits in 20 s", "hits20"),
                       ("seconds on this run", "s run"), ("hits on this run", "h run"), ("seconds on later runs", "s again"), ("hits on later runs", "h again"),
                       ("seconds held after it", "s held"), ("hits while held", "h held"), ("seconds in the open after it", "s open"), ("hits in the open", "h open"),
                       ("hits the design's weights give his seconds", "due")):
        cells = []
        for ok, key in ((lambda r: r["still"], "price"), (lambda r: not r["still"], "low")):
            some = [dict(m, rows=[{what: 0, **r} for r in m["rows"]]) for m in ms]
            h, he, n = fit(some, ok, key, what)
            cells.append(f"{h:+.3f} ±{he:.3f}")
        print(f"  {name:44s} still {cells[0]}   moving, low guess {cells[1]}")
    print("Where the hits of the ten seconds after a request fall, and the seconds, per request")
    for name, ok in (("still", lambda r: r["still"]), ("moving", lambda r: not r["still"])):
        rows = [r for m in ms for r in m["rows"] if usable(r) and ok(r)]
        print(f"  {name:7s} n={len(rows)}: " + ", ".join(f"{p} {mean(r.get('s ' + p, 0) for r in rows):.2f} s / {mean(r.get('h ' + p, 0) for r in rows):.2f} hits" for p in ("run", "again", "held", "open")))


def part_actual(ms, args):
    print("Alive and not hit 1.5 s after the request: had gained a metre by then against had not. What follows to second 10.")
    for name, ok in (("still", lambda r: r["still"]), ("moving", lambda r: not r["still"]), ("all", lambda r: True)):
        for half, some in halves(ms)[:3]:
            sel = [dict(m, rows=[dict(r, late=float(not r["mark"])) for r in m["rows"] if r.get("mark") is not None]) for m in some]
            rows = [r for m in sel for r in m["rows"] if usable(r) and ok(r)]
            h, he, n = fit(sel, ok, "late", "hits_mark")
            d, de, _ = fit(sel, ok, "late", "died_mark")
            print(f"  {name:8s}{half:7s} n={n:5d}, late {mean(r['late'] for r in rows):.2f}: late minus prompt, hits {h:+.3f} ±{he:.3f}, deaths {d:+.3f} ±{de:.3f}")
    print("By how the run ended (first 20 s): seconds it took, hits on it and in ten seconds, dead in ten")
    for name, ok in (("still", lambda r: r["still"]), ("moving", lambda r: not r["still"])):
        for end in ("arrived", "called off", "dead"):
            rows = [r for m in ms for r in m["rows"] if usable(r) and ok(r) and r["end"] == end]
            print(f"  {name:8s}{end:11s} n={len(rows):5d}  took {median([r['took'] for r in rows]):.2f} s, hits {mean(r['hits'] for r in rows):.2f}, dead {mean(r['died'] for r in rows):.2f}, rounds {mean(r['shots'] for r in rows):.1f}")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("panels", type=Path)
    parser.add_argument("--part", default="all")
    parser.add_argument("--arms", default="B")
    parser.add_argument("--group", default="K80")
    args = parser.parse_args()
    ms, slow = fights.every(flat, args.panels, args.group.split(","))
    print("left out for their frame rate:", len(slow))
    for m in ms:
        m["rows"] = [r for r in m["rows"] if r["arm"] in args.arms.split(",")]
        seen = defaultdict(int)
        for r in m["rows"]:
            r["nth"] = seen[r["lane"], r["i"]]
            seen[r["lane"], r["i"]] += 1
    for name, part in (("join", part_join), ("places", part_places), ("time", part_time), ("slow", part_slow), ("actual", part_actual)):
        if args.part in (name, "all"):
            print()
            part(ms, args)


if __name__ == "__main__":
    main()
