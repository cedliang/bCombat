"""Reads the logs of run.py.

    python3 docs/research/probes/throw_at_wall/read.py lanes DIR...     what bCombat's check said against what the grenade did
    python3 docs/research/probes/throw_at_wall/read.py fights DIR...    every grenade of the watched fights (`close` reads the same)
"""
from collections import Counter, defaultdict
from pathlib import Path
import sys


def rows(folders, tag):
    for folder in folders:
        for path in sorted(Path(folder).glob("*.rpt")):
            for line in path.read_text(errors="replace").splitlines():
                if f"[{tag}] " in line:
                    yield path.stem, [c.strip() for c in line.split(f"[{tag}] ", 1)[1].split("|")]


def lanes(folders):
    cells, unthrown = defaultdict(list), 0
    for _, (thing, stance, _, rng, face, top, eye, check, leaves, *_, burst, _) in rows(folders, "TW"):
        if burst == "-":
            unthrown += 1
            continue
        up = [float(v) for v in leaves.split(";")[0].split()] if ";" in leaves else [0, 0, 0]
        cells[thing, stance].append((float(face), float(top), float(eye), check == "true", float(burst.split()[0]), float(rng), up))
    print(f"throws read {sum(map(len, cells.values()))}, not thrown {unthrown}")
    print("Over: burst beyond half the range. Each cell: check / over, of the throws at that distance. ! where they differ.")
    total = Counter()
    faults = []
    for (thing, stance), throws in cells.items():
        by = defaultdict(list)
        for t in throws:
            over = t[4] > t[5] / 2
            by[round(t[0], 1)].append((t[3], over))
            total[t[3], over] += 1
            if t[3] and not over:
                faults.append((thing, stance, t))
        row = "  ".join(f"{d:g}: {sum(a for a, _ in v)}/{sum(b for _, b in v)}{'!' if any(a and not b for a, b in v) else ' '}" for d, v in sorted(by.items()))
        print(f"{thing[5:]:24} {throws[0][1]:3.1f} m {stance:5} | {row}")
    print("\ncheck yes, over:", total[True, True], "| check yes, came back:", total[True, False], "| check no, over:", total[False, True], "| check no, came back:", total[False, False])
    print("\nThe check said yes and it came back: thing, stance, m to the face, top, how far the top lies under the line the check asks, m")
    for thing, stance, (face, top, eye, _, burst, rng, _) in faults:
        print(f"  {thing[5:]:24} {stance:5} face {face:4.2f} top {top:3.1f} line {eye + face - top:+.2f} burst at {burst:5.2f}, range {rng:g}")


def fights(folders):
    count = Counter()
    for scene, cells in rows(folders, "TF"):
        name, _, ammo, who, stance, hold, face, top, eye, check, rng, *_, burst, dead = cells
        frag = "Smoke" not in ammo
        count["mod" if who == "m" else "Arma", "frag" if frag else "smoke"] += 1
        if not frag:
            continue
        short = float(burst.split()[0]) < 8
        count[who, "burst within 8 m of him"] += short
        count[who, "burst within 8 m of him, something over 1.2 m high within 6 m ahead"] += short and float(top) > 1.2
        count[who, "something 0 to 6 m ahead"] += float(face) >= 0
        for word, n in zip(("himself", "his side", "enemy"), dead.split()):
            count[who, "dead " + word] += int(n)
        if short or "1" in dead.split()[:1]:
            print(scene, " | ".join(cells))
    for key, n in sorted(count.items()):
        print(*key, n)


if __name__ == "__main__":
    {"lanes": lanes, "close": fights, "fights": fights}[sys.argv[1]](sys.argv[2:])
