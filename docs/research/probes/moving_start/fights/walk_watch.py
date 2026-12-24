"""Reads walk_watch.sqf: what stops a walk to cover within a metre of the spot, and what he does after it.

    python3 -I docs/research/probes/moving_start/fights/walk_watch.py FILES [FILES ...]

FILES are logs or folders of logs. "Open" is a line from the threat his cover was chosen for to his middle 0.6 m up.
"""
import argparse
from collections import Counter
from pathlib import Path
from statistics import mean, median


def load(names):
    out = []
    for name in names:
        path = Path(name)
        for log in sorted(path.glob("*.rpt")) + sorted(path.glob("*.log")) if path.is_dir() else [path]:
            walks = {}
            for line in log.open(errors="replace"):
                if "[WW] " not in line:
                    continue
                kind, rest = line.split("[WW] ")[1].strip().split(" ", 1)
                v = rest.rstrip('"').split("|")
                w = walks.setdefault(v[0], dict(scene=log.parent.name, s=[], log=[], stop=None))
                t = float(v[1])
                if kind == "S":
                    w["s"].append(dict(t=t, d=float(v[2]), cmd=v[3], mode=v[4], done=v[5], v=float(v[6]), off=int(v[7]), screen=v[8], stance=v[9], sees=int(v[10])))
                elif kind == "X":
                    w["stop"] = dict(t=t, d=float(v[3]), cmd=v[4], mode=v[5], done=v[6], v=float(v[7]), off=int(v[8]), screen=v[9], spot=v[10])
                else:
                    w["log"].append((t, *v[2:]))
            out += walks.values()
    return out


open_ = lambda bits: bits[1] == "0"
pct = lambda some, test: f"{100 * mean(map(test, some)):.0f}%" if some else "-"


def after(w, seconds):
    near = [s for s in w["s"] if abs(s["t"] - w["stop"]["t"] - seconds) <= 0.12]
    return near[0] if near else None


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("files", nargs="+")
    walks = load(parser.parse_args().files)
    print(len(walks), "walks,", sum(bool(w["stop"]) for w in walks), "with a STOP of bCombat's")
    ended = lambda w: next((f"{e[2]}: {e[4]}" if e[2] not in ("holding", "arrived") else e[2] for e in w["log"] if e[1] == "cover" and e[2] in ("holding", "arrived", "abandoned", "released")), "none")
    print("ends", Counter(ended(w) for w in walks).most_common(12))
    held = [w for w in walks if w["stop"] and ended(w) in ("holding", "arrived")]
    for name, some in (("within 1 m", [w for w in held if w["stop"]["d"] <= 1.0]), ("farther", [w for w in held if w["stop"]["d"] > 1.0])):
        if not some:
            continue
        x = [w["stop"] for w in some]
        print(f"\n## {name}: {len(some)}\nmetres at the STOP, median {median(s['d'] for s in x):.2f}, speed {median(s['v'] for s in x):.1f} m/s, moving {pct(x, lambda s: s['v'] > 0.5)}")
        print("command and plan as the STOP is given", Counter((s["cmd"], s["mode"], "complete" if s["done"] == "1" else "") for s in x).most_common(6))
        print(f"open then {pct(x, lambda s: open_(s['screen']))}, a shoulder {pct(x, lambda s: '0' in s['screen'])}, the spot {pct(x, lambda s: open_(s['spot']))}")
        print("\n| Seconds after the STOP | Watched | Metres from the spot, median | Open | A shoulder | An enemy sees 0.6 m | Moving | Command |\n| ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |")
        for sec in (0.1, 0.5, 1, 2, 3, 5, 9):
            s = [a for w in some if (a := after(w, sec))]
            if s:
                print(f"| {sec} | {len(s)} | {median(a['d'] for a in s):.2f} | {pct(s, lambda a: open_(a['screen']))} | {pct(s, lambda a: '0' in a['screen'])} | {pct(s, lambda a: a['sees'] > 0)} | {pct(s, lambda a: a['v'] > 0.5)} | {dict(Counter(a['cmd'] or '-' for a in s).most_common(3))} |")
        bad = [w for w in some if open_(w["stop"]["screen"])]
        closed = [next((s["t"] - w["stop"]["t"] for s in w["s"] if s["t"] >= w["stop"]["t"] and not open_(s["screen"])), None) for w in bad]
        done = sorted(c for c in closed if c is not None)
        print(f"\nopen at the STOP {len(bad)}: in 10 s {len(done)} are ever screened, after {', '.join(f'{c:.1f}' for c in done[::max(1, len(done) // 10)])} s")
        far = [max((s["d"] for s in w["s"] if 0 <= s["t"] - w["stop"]["t"] <= 1), default=0) - w["stop"]["d"] for w in some]
        print(f"glides {median(abs(a['d'] - w['stop']['d']) for w in some if (a := after(w, 1))):.2f} m in the first second, away from the spot at most {max(far):.2f}")
        before = [w["stop"]["t"] - next((s["t"] for s in w["s"] if s["d"] <= 1.0), w["stop"]["t"]) for w in some]
        print(f"from the first sample within 1 m to the STOP, longest {max(before):.1f} s")


if __name__ == "__main__":
    main()
