"""Count actual driven crossings and replay the stride veto on those same hops."""
import argparse
from collections import Counter, defaultdict
import json
from math import exp, log
from pathlib import Path

from ends import logs
from read import require
from run import ORIGINS

SOLID = {"GEOM", "plane"}


def rate(n, metres):
    """Events/km and equal-tailed exact 95% Poisson interval for rare events."""
    require(metres > 0 and n >= 0, "bad rate")

    def invert(k, probability):
        # Solve P(X <= k | mean) = probability.
        low, high = 0., 10. * (k + 1)
        for _ in range(70):
            mid = (low + high) / 2
            term = cdf = exp(-mid)
            for i in range(1, k + 1):
                term *= mid/i
                cdf += term
            if cdf > probability:
                low = mid
            else:
                high = mid
        return mid

    lower = invert(n-1, .975) if n else 0.
    return tuple(1000 * x / metres for x in (n, lower, invert(n, .025)))


def classify(dry, launch, first, stop, hit_frame=None):
    """Each launched hop once. Do not credit a decision at or after the impact."""
    require(dry and launch, "missing admission replay")
    if not dry[0]:
        return "probe"
    if not launch[0]:
        return "launch"
    if not first:
        return "clear"
    if hit_frame is not None and first[1] >= hit_frame:
        return "late"
    if stop and first[1] == stop[0]:
        return "simultaneous"
    return "watch"


def motion(row):
    frame, at, leg, speed, angle, bearing, heading, direction, braking, takeover = row
    offset = abs((heading - direction + 180) % 360 - 180) if speed >= .01 else -1
    return (f"frame {frame}, t {at}, leg {leg+1}, {speed:.2f} m/s, {angle:.1f} deg to leg, "
            f"{bearing:.1f} deg to target, facing {heading:.1f}, velocity {direction:.1f}, "
            f"{offset:.1f} deg apart, {braking or takeover or 'running'}")


def recast(path):
    """Distances from the start of each static chord, GEOM, both directions."""
    lines = path.read_text(errors="replace").splitlines()
    meta = json.loads(lines[0])
    require(meta["town"] == "crossings" and meta["ok"], "invalid map replay")
    print("recast addon", meta["mod"])
    for line in lines:
        if "[SPOT] " not in line:
            continue
        case, _, _, _, a, b, layers, *_ = json.loads(line.split("[SPOT] ")[1])
        if case.startswith("released "):
            print(case, "local", a, b, "GEOM", layers[0])


def read_fight(key, data, arm):
    released = arm == "released"
    expected = [False, False, True, True] if released else [True, True, True, arm == "surface"]
    require(data["flags"] == [expected]*2, "wrong settings")
    (n,), = data["end"]
    ids = set(range(1, n+1))

    def indexed(tag, required=True):
        records = {i: row for i, *row in data[tag]}
        require(len(records) == len(data[tag]) and records.keys() <= ids, f"bad {tag}")
        if required:
            require(records.keys() == ids, f"incomplete {tag}")
        return records

    starts, finishes = indexed("start"), indexed("finish")
    if released:
        admission, watch = indexed("admission"), indexed("watch")
        stops, vetoes = indexed("stop", False), indexed("veto", False)
    flags = defaultdict(set)
    other = defaultdict(set)
    thin = set()
    hits = defaultdict(list)
    motions = {(i, step, layer, model): (current, previous)
               for i, step, layer, model, current, previous in data["motion"]}
    require(len(motions) == len(data["motion"]), "ambiguous contact motion")
    for i, step, name, model, layer, *detail in data["hit"]:
        require(i in ids and 0 <= step < finishes[i][0], "hit outside movement")
        flags[i].add(layer)
        if layer in SOLID:
            if released:
                current, previous = motions.pop((i, step, layer, model))
                require(current[8] == detail[3], "braking state disagrees")
                lo, hi = detail[-2:]
                width, length = sorted(hi[j] - lo[j] for j in (0, 1))
                if width <= 1.25 and length >= 1.5:
                    thin.add(i)
                hits[i].append((current[0], step, layer, name or model, current, previous, detail))
        else:
            require(layer in ("FIRE", "VIEW"), "unknown layer")
            other[i, model].add(layer)
    require(not motions, "motion without a contact")
    c = Counter(thin=len(thin))
    for i, (samples, distance, result) in finishes.items():
        require(samples >= 0 and distance >= 0, "bad movement")
        c.update(hops=1, samples=samples, metres=distance, geom="GEOM" in flags[i], plane="plane" in flags[i],
                 solid=bool(flags[i] & SOLID), unfinished=not result)
        if not released:
            continue
        kind, dry, launch, initial = admission[i]
        checks, first, cause = watch[i]
        require(checks >= 0 and bool(first) == (i in vetoes) and (not first or (checks and vetoes[i][0] == first)),
                "watch mismatch")
        stop_reason, stop = stops.get(i, ("", []))
        require(not result or stop, "no end timestamp")
        require(not first or not stop or first[1] <= stop[0], "veto after brake")
        impact = min((h[0] for h in hits[i]), default=None)
        answer = classify(dry, launch, first, stop, impact)
        c["checks"] += checks
        if not hits[i]:
            c["other only"] += bool(flags[i])
            c["kind", kind] += 1
            c["clear", answer] += 1
            c["result", answer, result or "open"] += 1
            c["no contact", "dry"] += not dry[0]
            c["no contact", "launch"] += not launch[0]
            c["no contact", "watch"] += bool(first)
            if answer in ("probe", "launch", "watch"):
                c["veto type", kind] += 1
            continue
        print("case", key, "hop", i, "action", starts[i][0], kind, "result", result,
              "stop", stop_reason, cause, "replay", answer)
        print("  initial", motion(initial), "probe and start", dry, launch)
        print("  first watch veto", first, motion(vetoes[i][1]) if first else "")
        print("  actual stop", motion(stop) if stop else "none")
        for _, step, layer, obj, current, previous, detail in hits[i]:
            print(" ", layer, obj, "step", step, motion(current))
            print("  previous", motion(previous), "chord", detail)
            turn = abs((current[6] - previous[6] + 180) % 360 - 180)
            print("  facing change", round(turn, 1), "s since brake", current[1] - stop[1] if stop else None,
                  "replay lead s", current[1] - first[2] if first else None)
    for (i, model), layers in other.items():
        if not flags[i] & SOLID:
            c["other", model, tuple(sorted(layers))] += 1
    return c


def report(root, arm):
    fights = {k: read_fight(k, rows, arm) for k, _, rows in logs(root, arm)}
    total = sum(fights.values(), Counter())
    print(arm, {k: total[k] for k in ("hops", "samples", "metres", "geom", "plane", "solid", "unfinished", "checks")})
    for name in (("solid", "thin", "plane") if arm == "released" else ("solid", "plane")):
        print(name, total[name], "per km %.3f [%.3f, %.3f]" % rate(total[name], total["metres"]))
        if not total[name]:
            print("one-sided 95% upper", -log(.05)*1000/total["metres"])
    if arm != "released":
        return
    for town in ORIGINS:
        counts = sum((v for k, v in fights.items() if k[0] == town), Counter())
        print(town, [counts[k] for k in ("hops", "samples", "metres", "geom", "plane", "solid")])
    print("FIRE or VIEW only", total["other only"])
    for group in ("clear", "result", "no contact", "kind", "veto type", "other"):
        print(group, {k[1:]: v for k, v in total.items() if isinstance(k, tuple) and k[0] == group})
    require(total["hops"] == total["solid"] + sum(total["clear", a] for a in
            ("probe", "launch", "watch", "simultaneous", "clear")), "unclassified hop")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("--earlier", type=Path, help="directory containing the two earlier pairs")
    parser.add_argument("--recast", type=Path, help="empty-map crossings report")
    args = parser.parse_args()
    if args.earlier:
        for sub in ("towns", "final"):
            for previous_arm in ("box", "surface"):
                print(sub, previous_arm)
                report(args.earlier / sub, previous_arm)
    report(args.root, "released")
    if args.recast:
        recast(args.recast)
