"""Replay screening decisions and costs from the mission table. No local run artifacts required."""
import argparse
import csv
from collections import Counter, defaultdict
from math import sqrt
from pathlib import Path
from statistics import mean, stdev

HERE = Path(__file__).resolve().parent


def show_costs(rows):
    def avg(k):
        return mean(float(r[k]) for r in rows)
    lag = f"{avg('lag_s'):.2f}" if rows[0]["lag_s"] else "—"
    speed = mean(float(r["mission_s"]) / float(r["real_s"]) for r in rows)
    rate = mean(float(r["frames"]) / float(r["mission_s"]) for r in rows)
    peak = [int(r["peak_bytes"]) / 2**20 for r in rows]
    slots = [int(r["workers"]) for r in rows]
    def failure(r):
        reason = r["reason"]
        labels = [label for needle, label in (("lost step", "ceiling"), ("frames/mission", "cadence"),
                                               ("speed ", "speed")) if needle in reason]
        return " + ".join(labels) or reason

    invalid = Counter(failure(r) for r in rows if r["reason"])
    print(f"{rows[0]['mode']}  {sum(invalid.values())}/{len(rows)} invalid  "
          f"{avg('wall_s'):.2f} real s  {avg('cpu_s'):.2f} CPU s  "
          f"{mean(peak):.1f}/{max(peak):.1f} MiB avg/max peak  {min(slots)}–{max(slots)} slots  "
          f"{speed:.4f}x  {rate:.2f} frames/mission s  lag {lag} s  "
          f"{sum(int(r['lost']) for r in rows)} ceiling steps")
    for reason, n in invalid.items():
        print(f"   {n} × {reason}")


def routes(groups):
    assert len({r["checksum"] for rows in groups.values() for r in rows}) == 1
    counts = {}
    for mode, rows in groups.items():
        assert len(rows) == 2 and {r["side"] for r in rows} == {"base", "head"}
        print(mode, "routes/reasons", [(int(r["routes"]), int(r["explicit_reasons"])) for r in rows])
        if not any(r["reason"] for r in rows):
            counts[mode] = [int(r["value"]) for r in sorted(rows, key=lambda r: r["side"])]
    print("Course checksum", groups["A"][0]["checksum"])
    if not {"A", "B"} <= counts.keys():
        print("Missing route reference. Normal only.")
        return
    spread = abs(counts["B"][1] - counts["B"][0])
    for mode, c in counts.items():
        effect = [a - v for a, v in zip(counts["A"], c)]
        control = c[1] - c[0]
        passes = (min(effect) > 0 and all(a > b for a, b in zip(counts["A"], counts["B"]))
                  and abs(mean(c) - mean(counts["B"])) <= spread and abs(control) <= 1.5 * spread)
        print(mode, c, "unanswered/120, control", control, "reduction", effect, "mean", mean(effect),
              "pass" if passes else "fail")


def pairs(rows, field):
    result = defaultdict(dict)
    for r in rows:
        if not r["reason"]:
            assert r["side"] not in result[r["wave"]]
            result[r["wave"]][r["side"]] = float(r[field])
    return {k: (v["base"], v["head"]) for k, v in result.items() if len(v) == 2}


def deltas(p):
    return {k: b - a for k, (a, b) in p.items()}


def describe(p):
    if not p:
        return "0/10"
    d = list(deltas(p).values())
    a, b = zip(*p.values())
    sd = stdev(d) if len(d) >= 2 else float("nan")
    return (f"{len(d)}/10  {mean(a):.5f} → {mean(b):.5f}  Δ {mean(d):+.5f}  "
            f"SD {sd:.5f}  range {min(d):+.5f}…{max(d):+.5f}  "
            f"up/tie/down {sum(v > 0 for v in d)}/{d.count(0)}/{sum(v < 0 for v in d)}")


def panel(groups, field):
    print(field)
    effects, controls, health = {}, {}, {}
    for mode, rows in groups.items():
        sets = {arm: [r for r in rows if r["arm"] == arm] for arm in ("ab", "aa")}
        assert all(len(rs) == 20 for rs in sets.values())
        ab, aa = (pairs(rs, field) for rs in sets.values())
        effects[mode], controls[mode] = deltas(ab), deltas(aa)
        bad = [sum(bool(r["reason"]) for r in rs) for rs in sets.values()]
        health[mode] = max(bad) <= 2 and len(aa) >= 2 and bool(ab) and min(effects[mode].values()) > 0
        print(mode, "A/B", describe(ab), "bad", bad[0], "A/A", describe(aa), "bad", bad[1])
    passed = set()
    for mode in ("D", "E"):
        common = effects["B"].keys() & effects[mode].keys()
        if not common or min(len(controls[k]) for k in ("B", mode)) < 2:
            print(mode, "insufficient pairs")
            continue
        drift = mean(effects[mode][k] - effects["B"][k] for k in common)
        ref_sd = stdev(controls["B"].values())
        width = 2 * ref_sd / sqrt(len(controls["B"]))
        sd = stdev(controls[mode].values())
        if health["B"] and health[mode] and abs(drift) <= width and sd <= 1.5 * ref_sd:
            passed.add(mode)
        print(f"{mode} versus B on {len(common)} blocks  drift {drift:+.5f} vs ±{width:.5f}, "
              f"control SD {sd:.5f} vs limit {1.5*ref_sd:.5f}, "
              f"health and signs B={health['B']} {mode}={health[mode]}")
    return passed


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("step", type=int, choices=[1, 2, 3])
    parser.add_argument("--csv", type=Path, default=HERE / "missions.csv")
    args = parser.parse_args()
    groups = defaultdict(list)
    with args.csv.open(newline="") as f:
        for row in csv.DictReader(f):
            if int(row["step"]) == args.step:
                groups[row["mode"]].append(row)
    assert set(groups) == set("BDE" if args.step == 3 else "ABCDE")
    for rows in groups.values():
        show_costs(rows)
    if args.step == 1:
        routes(groups)
    else:
        passed = panel(groups, "value")
        if args.step == 3:
            passed &= panel(groups, "after20")
        print("Screen at", min(passed, default="1x"))


if __name__ == "__main__":
    main()
