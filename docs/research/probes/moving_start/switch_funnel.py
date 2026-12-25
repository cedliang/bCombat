"""What became of the runs to cover in 24 against 24, by arm, side and wound, over several finished `ab` runs.

    python3 docs/research/probes/moving_start/switch_funnel.py off=RUN_DIR:base,RUN_DIR:base on=RUN_DIR:head [--panel]

Each argument names an arm and the sides of `bench_teamfight` runs that belong to it. The first arm is the control. Only
the broken ground scenes are read. An interval resamples whole missions, 95%. --panel prints the analyzer's own measures
instead, with the difference in standard errors.

A request is judged by who made it and when, whatever became of it: sound, wounded in the body with sound legs, wounded in
the legs. "First wounded" is each man's first request with a body wound, so that nobody counts twice because he lived.
"""
import argparse
from collections import Counter, defaultdict
import csv
import json
from pathlib import Path
import random
import re
from statistics import mean, median, stdev
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / "tools"))
import action_records as records  # noqa: E402
import teamfight_analysis as fights  # noqa: E402

SCENE = "broken_ground_24v24"
END = 149
ROSTER = re.compile(r"\[BTF_ROSTER\]\s+(\[.*\])")


def number(value):
    return value if isinstance(value, (int, float)) and not isinstance(value, bool) else None


def facts(action, start, kills, own, shots):
    """The steps of one run to cover, and what came after it. None where the fight ended too early to say."""
    ask, close = action["open"], action["close"]
    at, done, dead = ask["time"] - start, close["time"] - start, kills.get(action["uid"], 1e9)
    legs = [leg for leg in action["legs"] if leg["method"] != "taken over"]
    held = close["result"] == "arrived" and close["reason"] == "holding"
    out = {"hops at once": bool(legs) and legs[0]["method"] == "direct hop", "hops at all": any(leg["method"] == "direct hop" for leg in legs),
           "holds": held, "called off": close["result"] == "called off", "dies on the way": close["result"] == "dead", "hits on the way": close["hits"],
           "s to 2 m": number(close["body"]["near2"]), "s to the hold": close["time"] - ask["time"] if held else None}
    for after in (10, 30):
        out[f"dead {after} s after asking"] = None if at + after > END else dead <= at + after
    if close["result"] == "arrived":
        ends = [t for t, d in own[action["uid"]] if t > done + 0.05 and d[0] == "cover" and d[1] in ("released", "abandoned")]
        out["s held"] = min(ends[0] if ends else END, dead, END) - done
        if done + 10 <= END:
            out["shots, next 10 s"] = sum(done < t <= done + 10 for t in shots[action["uid"]])
            out["dead, next 10 s"] = dead <= done + 10
    return out


def wound(action):
    state = action["open"]["state"]
    return "legs" if state["legDamage"] >= 0.5 else "body" if state["damage"] >= 0.5 else "sound"


def load(spec):
    missions = []
    for part in spec.split(","):
        folder, build = part.rsplit(":", 1)
        run = fights.load_ab_run(Path(folder), parse_logs=False)
        for mission in run["missions"]:
            if mission["build"] != build or not mission["scenario"].startswith(SCENE):
                continue
            path = Path(folder) / f"{mission['label']}.log"
            log, parsed, uid = fights.parse_worker_log(path), records.parse_log(path), {}
            for raw in path.open(errors="replace"):
                if "[BTF_ROSTER]" in raw:
                    uid |= {e[6]: e[0] for e in json.loads(ROSTER.search(raw)[1].replace('""', '"'))}
            side = {r["uid"]: "attackers" if r["is_atk"] else "defenders" for r in log["roster"]}
            kills = {e["uid"]: e["t"] for e in log["events"] if e["kind"] == "kill"}
            own, shots, asked, seen = defaultdict(list), defaultdict(list), [], set()
            for e in log["events"]:
                if e["kind"] == "own":
                    own[e["uid"]].append((e["t"], e["data"]))
                elif e["kind"] == "shot":
                    shots[e["uid"]].append(e["t"])
            for stretch in parsed["stretches"]:
                for action in sorted(stretch.actions.values(), key=lambda a: a["open"]["time"]):
                    action["uid"] = uid.get(action["open"]["soldier"])
                    if action["uid"] is None:
                        continue
                    kind = {wound(action)} | ({"taken over"} if any("from motion" in str(leg["note"]) for leg in action["legs"]) else set())
                    if "body" in kind and action["uid"] not in seen:
                        kind.add("first wounded")
                        seen.add(action["uid"])
                    asked.append((side[action["uid"]], kind, facts(action, stretch.start, kills, own, shots)))
            deaths = Counter((side[u], "asked with a body wound" if u in seen else "never did") for u in kills)
            deaths.update((side[u], "men who asked with a body wound") for u in seen)
            missions.append((asked, deaths))
    return missions


def estimate(missions, side, kind, name):
    values = [f[name] for asked, _ in missions for s, k, f in asked if s == side and kind in k and f.get(name) is not None]
    return (median if name.startswith("s to") else mean)(values) if values else None


def funnel(arms):
    random.seed(1)
    names = list(arms)
    show = lambda v: "–" if v is None else f"{v:.2f}"  # noqa: E731
    for side in ("attackers", "defenders"):
        for kind in ("sound", "body", "first wounded", "legs", "taken over"):
            rows = {n: [sum(s == side and kind in k for s, k, _ in asked) for asked, _ in arms[n]] for n in names}
            print(f"\n{side}, {kind}\n{'':26}" + "".join(f"{n:>9}" for n in names) + "   each arm less the first, 95%")
            print(f"{'requests a fight':26}" + "".join(f"{mean(rows[n]):9.2f}" for n in names))
            measures = dict.fromkeys(m for n in names for asked, _ in arms[n] for s, k, f in asked if s == side and kind in k for m in f)
            for name in measures:
                found = {n: estimate(arms[n], side, kind, name) for n in names}
                gaps = []
                for n in names[1:]:
                    draws = []
                    for _ in range(400):
                        a, b = (estimate(random.choices(arms[x], k=len(arms[x])), side, kind, name) for x in (names[0], n))
                        if a is not None and b is not None:
                            draws.append(b - a)
                    if draws and found[n] is not None and found[names[0]] is not None:
                        draws.sort()
                        gaps.append(f"{found[n] - found[names[0]]:+.2f} [{draws[int(.025 * len(draws))]:+.2f}, {draws[int(.975 * len(draws))]:+.2f}]")
                print(f"{name:26}" + "".join(f"{show(found[n]):>9}" for n in names) + "   " + "  ".join(gaps))
    print("\nA fight's dead, by whether they ever asked for cover with a body wound and sound legs")
    for side in ("attackers", "defenders"):
        for what in ("men who asked with a body wound", "asked with a body wound", "never did"):
            print(f"{side}, {what:34}" + "".join(f"{n:>9} {mean(d[side, what] for _, d in arms[n]):5.2f}" for n in names))


def panel(specs):
    arms = {}
    for name, spec in specs.items():
        arms[name] = []
        for part in spec.split(","):
            folder, build = part.rsplit(":", 1)
            arms[name] += [r for r in csv.DictReader((Path(folder) / "rows.csv").open()) if r["build"] == build and r["scenario"].startswith(SCENE)]
    names = list(arms)
    print(f"{'':10}" + "".join(f"{n + ' ' + str(len(arms[n])):>12}" for n in names) + "   each arm less the first, 95%, and in standard errors")
    for measure in list(arms[names[0]][0])[5:]:
        value = {n: [float(r[measure]) for r in arms[n] if r.get(measure) not in (None, "", "na")] for n in names}
        if any(len(v) < 2 for v in value.values()):
            continue
        gaps = []
        for n in names[1:]:
            a, b = value[names[0]], value[n]
            error, gap = (stdev(a) ** 2 / len(a) + stdev(b) ** 2 / len(b)) ** 0.5, mean(b) - mean(a)
            gaps.append(f"{gap:+.2f} ±{1.96 * error:.2f} ({gap / error if error else 0:+.1f})")
        print(f"{measure:10}" + "".join(f"{mean(value[n]):12.2f}" for n in names) + "   " + "  ".join(gaps))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("arms", nargs="+", metavar="NAME=RUN_DIR:SIDE[,...]")
    parser.add_argument("--panel", action="store_true")
    args = parser.parse_args()
    specs = dict(a.split("=", 1) for a in args.arms)
    panel(specs) if args.panel else funnel({name: load(spec) for name, spec in specs.items()})
