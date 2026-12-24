"""Scale 2 m median contrasts by observed ready-start frequencies.

Uses archived counts and only the 60 cap server cells. The angle columns
are counterfactual scenarios. The archive does not contain goal bearings.
"""
import csv
from collections import Counter
from pathlib import Path
from statistics import mean

HERE = Path(__file__).resolve().parent


def rows(path):
    with path.open() as f:
        yield from csv.DictReader(f, delimiter="\t")


def main():
    n = Counter()
    total = 0
    for r in rows(HERE / "frequencies.tsv"):
        if r["sample"] != "request":
            continue
        number = int(r["count"])
        total += number
        if r["motion"] == "still" and r["animation"] == "ready":
            n[r["first"], r["reason"] or r["hop"], r["stance"]] += number
    assert total == 4481

    times = {}
    for r in rows(HERE / "results.tsv"):
        if r["machine"] == "server" and r["server fps"] == "60" and r["valid"] != "0":
            key = (r["part"], r["action"], r["arm"], r["stance"], r["method"])
            times[key] = float(r["median s"])

    replay = {}
    for part in "CDEF":
        for row in rows(HERE / "review" / part.lower() / "comparison.tsv"):
            if row.get("source", "cells") != "cells":
                continue
            r = {k.replace("_", " "): v for k, v in row.items()}
            if r["machine"] == "server" and r["server fps"] == "60":
                key = (part, r.get("action", r.get("figure")), r["arm"], r["stance"], r["method"])
                value = r.get("fresh median s", r.get("fresh median"))
                if value:
                    replay[key] = float(value)
    for label, panel in [("Author", times), ("Replay", replay)]:
        print(label)
        scale(panel, n, total)


def scale(times, n, total):
    def compare(label, key, function):
        count = [n[key + (pose,)] for pose in "SCP"]
        values = [sum(number * function(pose, angle) for pose, number in
                      zip(["upright", "crouch", "prone"], count) if number) / total
                  for angle in (0, 90, 180)]
        print(label, *count, *(f"{v:.6f}" for v in [*values, mean(values)]), sep="\t")

    def directional(method):
        def contrast(pose, angle):
            suffix = f" {angle}deg"
            candidate = times["D", "2 m closer", "floor", pose, "direct Mrun 14m" + suffix]
            current = times["D", "2 m closer", "bcombat", pose, method + suffix]
            return current - candidate
        return contrast

    print("case", "stand", "crouch", "prone", "ahead", "right", "behind", "equal", sep="\t")
    for why in ("leader moving to cover", "no room to blend", "obstacle", ""):
        compare(why or "unlabelled", ("doMove", why), directional("doMove 14m"))
    compare("short", ("direct hop", "straight 3-6"), directional("hop 5m"))
    compare("launch", ("direct hop", "launch"), directional("launch 8m toward 14m"))
    rise = ("C", "rise 2 m")
    delta = (times[rise + ("bcombat", "prone to crouch", "hop_start, 0 deg")]
             - times[rise + ("floor", "prone to crouch", "switchMove rise + playMove, 0 deg")])
    count = n["direct hop", "straight 3-6", "P"]
    print("explicit rise in short prone subset", count, f"{delta:.6f}", f"{count*delta/total:.6f}")

    # Injury and sprint scenarios use one standardised straight start.
    # The archive does not distinguish hit points, mission stance or angle.
    wounded = 0
    for pose, code, gait in [("STAND", "S", "amovpercmlmpsraswrfldf"),
                             ("CROUCH", "C", "amovpknlmlmpsraswrfldf"),
                             ("PRONE", "P", "amovppnemrunslowwrfldf")]:
        count = n["doMove", "wounded", code]
        diff = (times["E", "Wounded 2 m", "bcombat", pose, "leg 0deg cover doMove"]
                - times["E", "Wounded 2 m", "floor", pose, "leg 0deg " + gait])
        wounded += diff*count
        print("leg only", pose, count, f"{diff:.6f}", f"{diff*count/total:.6f}")

    print(f"Wounded total {wounded/total:.6f}")

    sprint = 0
    for pose, code, stem, cut in [("STAND", "S", "perc", "6.9"), ("CROUCH", "C", "pknl", "7")]:
        count = n["direct hop", "straight 7+", code]
        diff = (times["F", "first 2m", "bcombat", pose, f"8m direct hop amov{stem}mrunsraswrfldf 0deg"]
                - times["F", "first 2m", "floor", pose, f"playMoveNow amov{stem}mevasraswrfldf 0deg brake {cut}m"])
        sprint += diff*count
        print("sprint", pose, count, f"{diff:.6f}", f"{diff*count/total:.6f}")
    print(f"Sprint total {sprint/total:.6f}")


if __name__ == "__main__":
    main()
