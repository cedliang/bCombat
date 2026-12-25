"""Reads what landing.sqf wrote: how often a run to cover ends open to the threat its cover was chosen for, and why.

    python3 -I docs/research/probes/moving_start/fights/landing.py FILES [FILES ...]

FILES are logs or folders of logs. "Open" is judged low, 0.6 m above the ground: the height at which a kneeling soldier's
chest is still behind the lowest cover bCombat uses. A place is open when a line reaches either shoulder (0.2 m to the side),
"wholly" open when it reaches the middle. The offsets are along his last leg, + past the spot.
"""
import argparse
from collections import Counter
from math import hypot
from pathlib import Path
from statistics import mean

LAND = ("n who time trigger way note stance ordered along across stride kind height object place spot line foes seenPlace seenSpot").split()


def load(names):
    out = []
    for name in names:
        path = Path(name)
        for log in sorted(path.glob("*.rpt")) + sorted(path.glob("*.log")) if path.is_dir() else [path]:
            runs = {}
            scene = log.parent.name
            for line in log.open(errors="replace"):
                for known in ("village_24v24", "broken_ground_24v24"):
                    if known in line and "24v24" not in scene:
                        scene = known
                if "[LD] " not in line:
                    continue
                kind, rest = line.split("[LD] ")[1].strip().split(" ", 1)
                v = rest.rstrip('"').split("|")
                if kind == "L" and len(v) == len(LAND):
                    r = dict(zip(LAND, v))
                    for k in "time ordered along across stride foes seenPlace seenSpot".split():
                        r[k] = float(r[k])
                    r["scene"] = scene
                    runs[v[0]] = r
                elif kind == "S" and v[0] in runs:
                    runs[v[0]].update(later=v[1], moved=float(v[2]), after=v[3], foes1=float(v[4]), seen1=float(v[5]))
                elif kind == "E" and v[0] in runs:
                    runs[v[0]].update(alive=v[1] == "1", hits=int(v[2]), shots=int(v[3]))
            out += runs.values()
    return out


def how(r):
    if r["way"] == "":
        return "stayed"
    if r["way"] != "direct hop":
        return "walk"
    note = r["note"]
    return "takeover" if "takeover" in note or "taken" in note else "upright hop" if "upright" in note else "hop, corner" if "corner" in note else "hop, route" if "route" in note else "hop after a walk" if "snap" in note else "hop"


wide = lambda bits: "0" in bits[:3]      # a shoulder or the middle
whole = lambda bits: bits[1] == "0"      # the middle


def at(r, offset):
    """Both shoulders screened at the spot moved by offset along his last leg."""
    i = round((offset + 0.8) * 10)
    return r["line"][i] == "1" if 0 <= i < 17 else None


def pct(some, test):
    return f"{100 * mean(map(test, some)):.0f}%" if some else "-"


def table(title, groups, key):
    print(f"\n### {title}\n\n| | Held | Open, a shoulder | Open, the middle | Spot itself open, a shoulder | the middle | Place open and spot screened | A stride on would screen him | An enemy who knows him sees 0.6 m | Hits in 10 s: open middle, rest | Dead |")
    print("| --- |" + " ---: |" * 10)
    for name in groups:
        s = [r for r in key if name[1](r)]
        if len(s) < 15:
            continue
        o, c = [r for r in s if whole(r["place"]) and "hits" in r], [r for r in s if not whole(r["place"]) and "hits" in r]
        on = lambda r: wide(r["place"]) and r["stride"] > 0 and r["along"] < -0.15 and at(r, r["along"] + r["stride"]) is True
        f = lambda v, k: f"{mean(r[k] for r in v):.2f}" if v else "-"
        print("| " + " | ".join(map(str, [name[0], len(s), pct(s, lambda r: wide(r["place"])), pct(s, lambda r: whole(r["place"])), pct(s, lambda r: wide(r["spot"])), pct(s, lambda r: whole(r["spot"])),
              pct(s, lambda r: wide(r["place"]) and not wide(r["spot"])), pct(s, on), pct(s, lambda r: r["seenPlace"] > 0), f"{f(o, 'hits')}, {f(c, 'hits')}",
              f"{pct(o, lambda r: not r['alive'])}, {pct(c, lambda r: not r['alive'])}"])) + " |")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("files", nargs="+")
    runs = load(parser.parse_args().files)
    runs = [r for r in runs if how(r) != "stayed"]
    print(len(runs), "holds after a run", dict(Counter(r["scene"] for r in runs)))
    ways = ["hop", "upright hop", "takeover", "hop, route", "hop, corner", "hop after a walk", "walk"]
    for scene in sorted({r["scene"] for r in runs}):
        s = [r for r in runs if r["scene"] == scene]
        table(scene, [("all", lambda r: True)] + [(w, lambda r, w=w: how(r) == w) for w in ways], s)
    print("\n### Walks, by how far from the spot he holds\n\n| | Held | Open at the hold, a shoulder | the middle | A second later, a shoulder | the middle | Spot itself screened | Hits in 10 s | Dead |\n| --- |" + " ---: |" * 8)
    for name, big in (("24 against 24", True), ("the ambush", False)):
        for a, b in ((0, .5), (.5, 1.05), (1.05, 3), (0, 99)):
            s = [r for r in runs if how(r) == "walk" and ("24v24" in r["scene"]) == big and a <= hypot(r["along"], r["across"]) < b and "after" in r]
            if s:
                e = [r for r in s if "hits" in r]
                print(f"| {name}, {a} to {b} m | {len(s)} | {pct(s, lambda r: wide(r['place']))} | {pct(s, lambda r: whole(r['place']))} | {pct(s, lambda r: wide(r['after']))} | {pct(s, lambda r: whole(r['after']))} | "
                      f"{pct(s, lambda r: not wide(r['spot']))} | {mean(r['hits'] for r in e):.2f} | {pct(e, lambda r: not r['alive'])} |")
    hops = [r for r in runs if how(r) != "walk"]
    for name, some in (("24 against 24", [r for r in hops if "24v24" in r["scene"]]), ("the ambush", [r for r in hops if "24v24" not in r["scene"]])):
        if not some:
            continue
        table(f"Hops in {name} by metres at the start", [(f"{a} to {b} m", lambda r, a=a, b=b: a <= r["ordered"] < b) for a, b in ((0, 4), (4, 8), (8, 12), (12, 20), (20, 99))], some)
        table(f"Hops in {name} by where he stands along his way", [(f"{a:+.2f} to {b:+.2f} m", lambda r, a=a, b=b: a <= r["along"] < b) for a, b in ((-9, -1), (-1, -.45), (-.45, -.3), (-.3, -.15), (-.15, 0), (0, .15), (.15, .3), (.3, 9))], some)
        table(f"Hops in {name} by the height of the cover", [(h, lambda r, h=h: r["height"] == h) for h in sorted({r["height"] for r in some})], some)


if __name__ == "__main__":
    main()
