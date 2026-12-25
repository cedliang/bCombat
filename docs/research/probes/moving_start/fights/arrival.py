"""Reads what arrival_watch.sqf wrote: the soldier at his cover, second by second, upright start against crouched.

    python3 -I docs/research/probes/moving_start/fights/arrival.py DIR [DIR ...]

One row for each stretch of time. Shares are of the samples of living soldiers. "open" is the share of living enemies from
whose eye a line reaches his head, his chest, and the points 0.6 and 0.9 m above his feet. "saw him" is the share of
enemies who had him in sight within the last half second.
"""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
from statistics import mean, median

NAMES = "field man arm t hold stance unitPos mine peek anim eye along across face speed level ammo reload seen end foes".split()


def load(folders):
    men, squads = {}, Counter()
    for folder in folders:
        for path in sorted(Path(folder).glob("*.rpt")):
            lines = path.read_text(errors="replace").splitlines()
            meta = json.loads(lines[0])
            if not meta["ok"]:
                continue
            for line in lines:
                if "[AW] " not in line:
                    continue
                kind, rest = line.split("[AW] ")[1].split(" ", 1)
                v = rest.split("|")
                m = men.setdefault((meta["range"], meta["mission"], v[0], v[1]), dict(S=[], H=[], L=[], range=meta["range"], death=99))
                if kind == "S":
                    s = dict(zip(NAMES, v))
                    for k in "t hold eye along across face speed level ammo reload seen".split():
                        s[k] = float(s[k])
                    s["foes"] = [(n, o, float(a), float(e), d == "1") for n, o, a, e, d in (f.split(":") for f in s["foes"].split(";") if f)]
                    m["S"].append(s)
                    m["arm"] = int(s["arm"])
                elif kind == "H":
                    m["H"].append(dict(zip("t hold stance eye part z peek by".split(), [float(v[2]), float(v[3]), v[4], float(v[5]), v[6], float(v[7]), v[8], v[9]])))
                else:
                    m["L"].append((float(v[2]), *v[3:]))
    men = {k: m for k, m in men.items() if m["S"]}
    # The watch ends 20 s after the request, or 12 s into the hold. What stops before that stops because he died.
    for m in men.values():
        s = m["S"][-1]
        m["gone"] = s["t"] < 19.6
        m["held"] = next((s["t"] - s["hold"] for s in m["S"] if s["hold"] >= 0), None)
    return men


def table(men, clock, bins, title):
    print(f"\n{title}")
    print(f"{'s':>7} {'arm':>4} {'men':>4} | hits/s | stand crouch prone peek | open: head chest 0.6 m 0.9 m | saw him, aims at him | faces within 30, off | moves  level  reloads shots/s")
    for lo, hi in bins:
        for arm in (0, 1):
            some = [m for m in men if m["arm"] == arm]
            S = [s for m in some for s in m["S"] if lo <= s[clock] < hi]
            if not S:
                continue
            alive = sum(any(lo <= s[clock] < hi for s in m["S"]) for m in some)
            secs = len(S) * 0.25
            hits = sum(lo <= h[clock] < hi for m in some for h in m["H"])
            F = [f for s in S for f in s["foes"]]
            shots = sum(max(0, a["ammo"] - b["ammo"]) for m in some for a, b in zip(m["S"], m["S"][1:]) if lo <= b[clock] < hi and a["ammo"] > b["ammo"])
            sh = lambda f: f"{mean(map(f, S)):.2f}"
            op = lambda i: f"{mean(f[1][i] == '0' for f in F):.2f}" if F else "-"
            print(f"{lo:>3}-{hi:<3} {['crou', 'upr'][arm]:>4} {alive:>4} | {hits / secs:.2f}   | {sh(lambda s: s['stance'] == 'STAND')}  {sh(lambda s: s['stance'] == 'CROUCH')}  {sh(lambda s: s['stance'] == 'PRONE')} {sh(lambda s: s['peek'] != '')} | "
                  f"      {op(0)}  {op(1)}  {op(2)}  {op(3)}  | {mean(0 <= f[2] < 0.5 for f in F) if F else 0:.2f}  {mean(f[4] for f in F) if F else 0:.2f} | {sh(lambda s: abs(s['face']) < 30)} {median(abs(s['face']) for s in S):4.0f} | "
                  f"{sh(lambda s: s['speed'] > 0.5)}  {mean(s['level'] for s in S):3.0f}  {sh(lambda s: s['reload'] > 0)}  {shots / secs:.2f}")


def arrivals(men):
    """At the hold and a second after it, man by man: his stance, and whether the place screens him at 0.6 m from every enemy."""
    print(f"{'':>10} {'hold':>5} | standing at the hold, 1 s after | crouched at the hold, 1 s after | place open to an enemy, dead 10 s after the hold of these and of the rest | short or past by, median m")
    for arm, name in enumerate(("crouched", "upright")):
        held = []
        for m in men:
            at = [s for s in m["S"] if s["hold"] >= 0]
            if m["arm"] == arm and at and at[0]["foes"]:
                held.append((at[0], next((s for s in at if s["hold"] >= 0.95), None), max(s["hold"] for s in at) < 9.7 and m["gone"]))
        later = [b for _, b, _ in held if b]
        if not later:
            continue
        spots = [any(f[1][2] == "0" for f in a["foes"]) for a, _, _ in held]
        dead = [f"{sum(g for (_, _, g), o in zip(held, spots) if o == way)} of {spots.count(way)}" for way in (True, False)]
        print(f"{name:>10} {len(held):>5} | {mean(a['stance'] == 'STAND' for a, _, _ in held):.2f}  {mean(b['stance'] == 'STAND' for b in later):.2f} | "
              f"{mean(a['stance'] == 'CROUCH' for a, _, _ in held):.2f}  {mean(b['stance'] == 'CROUCH' for b in later):.2f} | {sum(spots)}, {dead[0]}, {dead[1]} | "
              f"{median((a['along'] ** 2 + a['across'] ** 2) ** 0.5 for a, _, _ in held):.2f}")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folders", nargs="+")
    men = load(parser.parse_args().folders)
    for rng in sorted({m["range"] for m in men.values()}, reverse=True):
        some = [m for m in men.values() if m["range"] == rng]
        print(f"\n== {rng} m: {[sum(m['arm'] == a for m in some) for a in (0, 1)]} soldiers, hold {[sum(m['arm'] == a and m['held'] is not None for m in some) for a in (0, 1)]}")
        arrivals(some)
        table(some, "t", [(0, 1), (1, 2), (2, 3), (3, 4), (4, 6), (6, 8), (8, 12), (12, 16), (16, 20)], "From the request, all of them")
        table([m for m in some if m["held"] is not None], "hold", [(0, 0.5), (0.5, 1), (1, 1.5), (1.5, 2), (2, 3), (3, 4), (4, 6), (6, 8), (8, 12)], "From the hold, those who hold")


if __name__ == "__main__":
    main()
