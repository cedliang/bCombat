"""Compare arms from read.py's output. Standard library only.

A mission is the unit: average its six squads, then subtract the same block's other arm. The interval covers repeat runs
of these twelve routes. The route count shows how widely a result holds. A star marks an interval that excludes zero,
with no allowance for the number of measures. Read it against the same-build control.
"""
import argparse
import json
from pathlib import Path
from statistics import mean

PAIRS = (
    ("combined", "v125"), ("combined", "master"), ("master", "v125"), ("again", "combined"),
    ("v125_nohelper", "v125"), ("combined_helper", "combined"), ("combined_leader", "combined"),
    ("combined_neither", "combined"), ("combined_oldonly", "combined_neither"),
    ("combined_nocall", "combined"), ("v125_nocall", "v125"), ("v125", "native"), ("combined", "native"),
)
# key, label, scale, digits
QUIET = (
    ("four_advancing", "Four or more gaining on the goal, % of time", 100, 1),
    ("four_moving", "Four or more moving, % of time", 100, 1),
    ("mean_moving", "Soldiers moving at once", 1, 2),
    ("nobody_moving", "Nobody moving, % of time", 100, 1),
    ("still_share", "Soldier time standing still, %", 100, 1),
    ("start_s", "Wait to get 10 m nearer after the first order, s", 1, 1),
    ("stride_m", "Mean stride, m", 1, 1),
    ("long_stride_share", "Walking done in strides of 10 m or more, %", 100, 1),
    ("brief_stops_100m", "Brief stops per 100 m", 1, 2),
    ("wait_mean", "Mean wait, s", 1, 1),
    ("wait_p90", "Long waits (90th percentile), s", 1, 1),
    ("stall", "Longest near-stall, s", 1, 1),
    ("stall30", "Squads with a near-stall of 30 s or more, %", 100, 0),
    ("stall60", "Squads with a near-stall of 60 s or more, %", 100, 0),
    ("stall120", "Squads with a near-stall of 120 s or more, %", 100, 0),
    ("circling_share", "Time walking in small circles, %", 100, 2),
    ("walked", "Metres walked per soldier", 1, 0),
    ("useful_walk", "Metres gained per metre walked", 1, 2),
    ("gain", "Mean gain in 150 s, m", 1, 0),
    ("route_gain", "Mean gain along the street route, m", 1, 0),
    ("least_gain", "Slowest soldier's gain, m", 1, 0),
    ("lead_gain", "Leader's gain, m", 1, 0),
    ("lead_gap", "Farthest soldier from the leader at 150 s, m", 1, 0),
    ("mid_gap", "Farthest soldier from the squad's middle, m", 1, 0),
    ("over50", "Soldiers over 50 m from the middle", 1, 2),
    ("over100", "Soldiers over 100 m from the middle", 1, 2),
    ("split_lead", "Followers off the leader's formation, % of time", 100, 0),
    ("orders", "Recovery orders per squad", 1, 0),
    ("order_moves", "Personal move orders per squad", 1, 0),
)
EDIT = (
    ("edit_plan", "Leader heading for the new point at the end, %", 100, 0),
    ("edit_followed", "Soldiers 10 m or more nearer the new point, %", 100, 0),
    ("edit_all", "Squads with all six 10 m nearer, %", 100, 0),
    ("edit_astray", "Soldiers still heading for the old point, %", 100, 0),
    ("edit_start_s", "Wait to get 10 m nearer the new point, s", 1, 1),
    ("edit_gain", "Mean gain on the new point, m", 1, 0),
    ("edit_least", "Slowest soldier's gain, m", 1, 0),
    ("edit_four_moving", "Four or more moving after the edit, % of time", 100, 1),
    ("edit_stall", "Longest near-stall after the edit, s", 1, 1),
    ("walls", "Passages through something solid per soldier, whole run", 1, 2),
    ("walls_km", "The same per km walked", 1, 1),
    ("end_lead_gap", "Farthest soldier from the leader at the end, m", 1, 0),
    ("end_mid_gap", "Farthest soldier from the squad's middle, m", 1, 0),
    ("end_over50", "Soldiers over 50 m from the middle", 1, 2),
    ("end_over100", "Soldiers over 100 m from the middle", 1, 2),
)
FIGHT = (
    ("met_at", "First sight or exposure, s", 1, 1),
    ("fired_at", "First shot, s", 1, 1),
    ("fight_four_moving", "Four or more moving, % of contact", 100, 1),
    ("fight_brief_stops_100m", "Brief stops per 100 m", 1, 2),
    ("fight_gain", "Mean gain during contact, m", 1, 0),
    ("fight_least_gain", "Slowest soldier's gain, m", 1, 0),
    ("did_moving", "Soldier time moving, %", 100, 1),
    ("did_slow", "Soldier time shuffling, %", 100, 1),
    ("did_firing", "Still and firing, %", 100, 1),
    ("did_watching", "Still with a clear view, %", 100, 1),
    ("did_sheltered", "Still, no view, not exposed, %", 100, 1),
    ("did_open", "Still, exposed, no view and not firing, %", 100, 1),
    ("exposed_share", "Soldier time exposed, %", 100, 1),
    ("shots", "Shots per soldier", 1, 1),
    ("shooters", "Soldiers who fired, %", 100, 0),
    ("hits", "Hits on opponents per soldier", 1, 2),
    ("resume_s", "Wait to get going once they are gone, s", 1, 1),
    ("resumed", "Soldiers going again within 30 s, %", 100, 0),
    ("lull_gain", "Mean gain in that 30 s, m", 1, 0),
    ("settled", "Squads out of COMBAT before the end, %", 100, 0),
    ("settled_s", "Wait for the squad to leave COMBAT, s (110 at most)", 1, 0),
    ("combat_after", "Soldier time in COMBAT once they are gone, %", 100, 0),
    ("after_four_moving", "Four or more moving once they are gone, % of time", 100, 1),
    ("after_still_share", "Soldier time standing still once they are gone, %", 100, 1),
    ("lead_gap", "Farthest soldier from the leader at 90 s, m", 1, 0),
    ("mid_gap", "Farthest soldier from the squad's middle, m", 1, 0),
    ("over50", "Soldiers over 50 m from the middle", 1, 2),
    ("orders", "Recovery orders per squad", 1, 0),
    ("order_moves", "Personal move orders per squad", 1, 0),
)
TABLES = {"travel": (("Before the edit", QUIET), ("After the edit", EDIT)),
          "aware": (("Before the edit", QUIET), ("After the edit", EDIT)),
          "march": (("Before the edit", QUIET), ("After the edit", EDIT)),
          "contact": (("Contact and lull", FIGHT), ("After the edit", EDIT))}


T95 = (12.706, 4.303, 3.182, 2.776, 2.571, 2.447, 2.365, 2.306, 2.262, 2.228, 2.201, 2.179, 2.160, 2.145)


def interval(by_layout):
    """Mean paired difference and its 95% t interval. Spread is pooled inside the two route sets, which alternate."""
    flat = [d for group in by_layout for d in group]
    centre, free = mean(flat), len(flat) - len(by_layout)
    if free < 1:
        return centre, float("-inf"), float("inf")
    spare = sum((d - mean(group)) ** 2 for group in by_layout for d in group)
    half = T95[min(free, len(T95)) - 1] * (spare / free / len(flat)) ** 0.5
    return centre, centre - half, centre + half


def compare(squads, key, a, b):
    """Paired differences a - b by block and by route."""
    cells = {}
    for r in squads:
        if r["arm"] in (a, b) and r.get(key) is not None:
            cells.setdefault((r["block"], r["route"]), {})[r["arm"]] = float(r[key])
    blocks, routes = {}, {}
    for (block, route), pair in cells.items():
        if len(pair) == 2:
            blocks.setdefault(block, []).append(pair[a] - pair[b])
            routes.setdefault(route, []).append(pair[a] - pair[b])
    layouts = {}
    for block, values in blocks.items():
        layouts.setdefault(block % 2, []).append(mean(values))
    return list(layouts.values()), {r: mean(v) for r, v in routes.items()}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("scores", type=Path)
    parser.add_argument("--json", type=Path)
    parser.add_argument("--pairs", nargs="+", help="for example combined:v125")
    args = parser.parse_args()
    data = json.loads(args.scores.read_text())
    pairs = [tuple(p.split(":")) for p in args.pairs] if args.pairs else PAIRS
    out = {}
    for scene, tables in TABLES.items():
        squads = [r for r in data["squads"] if r["scene"] == scene]
        arms = list(dict.fromkeys(r["arm"] for r in squads))
        if not squads:
            continue
        runs = {a: len({r["block"] for r in squads if r["arm"] == a}) for a in arms}
        print(f"\n# {scene}: missions {runs}")
        for title, measures in tables:
            print(f"\n## {title}\n\n| | " + " | ".join(arms) + " |\n| --- " + "| ---: " * len(arms) + "|")
            for key, label, scale, digits in measures:
                cells = []
                for arm in arms:
                    v = [float(r[key]) for r in squads if r["arm"] == arm and r.get(key) is not None]
                    cells.append(f"{scale * mean(v):.{digits}f}" if v else "")
                    out.setdefault(scene, {}).setdefault("means", {}).setdefault(key, {})[arm] = mean(v) if v else None
                print(f"| {label} | " + " | ".join(cells) + " |")
            for a, b in pairs:
                if a not in arms or b not in arms:
                    continue
                print(f"\n### {a} minus {b}\n\n| | Difference | 95% interval | Routes higher : lower |\n| --- | ---: | ---: | ---: |")
                for key, label, scale, digits in measures:
                    layouts, routes = compare(squads, key, a, b)
                    if not layouts:
                        continue
                    d, low, high = (scale * x for x in interval(layouts))
                    up, down = sum(v > 1e-9 for v in routes.values()), sum(v < -1e-9 for v in routes.values())
                    mark = " *" if low > 0 or high < 0 else ""
                    print(f"| {label} | {d:+.{digits}f}{mark} | {low:+.{digits}f} to {high:+.{digits}f} | {up} : {down} |")
                    out[scene].setdefault("pairs", {}).setdefault(f"{a}-{b}", {})[key] = dict(
                        diff=d, low=low, high=high, routes={r: scale * v for r, v in routes.items()})
    m = data["missions"]
    print(f"\n{len(m)} missions, {len(data['rejected'])} rejected. Simulated per wall second {min(x['sim_ratio'] for x in m):.3f}"
          f" to {max(x['sim_ratio'] for x in m):.3f}, frames per second {min(x['fps'] for x in m):.1f} to {max(x['fps'] for x in m):.1f},"
          f" worst frame {max(x['worst_ms'] for x in m)} ms.")
    if args.json:
        args.json.write_text(json.dumps(out, indent=1) + "\n")


if __name__ == "__main__":
    main()
