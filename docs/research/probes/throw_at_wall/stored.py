"""Throws in the stored 24 against 24 fights (.hemttout/test/ab of a checkout), from the soldiers' one-second rows.

    python3 docs/research/probes/throw_at_wall/stored.py AB_DIR [--most 200]

The rows give a soldier's place and the task he is on, not the grenade: a throw shows as a spell on the throw task, hand grenade
or smoke alike. The distance to his nearest living enemy tells which it can have been: hand grenades are thrown under 45 m, smoke
over 70 m.
"""
import argparse
from collections import Counter
from math import hypot
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / "tools"))
from teamfight_analysis import parse_worker_log  # noqa: E402

# Places in a soldier's row (teamfight_observer.sqf, lastTickTuple), the code of the throw task, and the stance of a dead man.
STANCE, CODE = 5, 8
THROW, DEAD = 5, 3


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--most", type=int, default=200)
    args = parser.parse_args()
    logs = [p for p in sorted(args.folder.glob("*/*.log"), key=lambda p: -p.stat().st_mtime) if "BTF_TICK" in p.read_text(errors="replace")][:args.most]
    spells, near, lived, fights = [], 0, 0, 0
    for path in logs:
        log = parse_worker_log(path)
        attacker = {r["uid"]: r["is_atk"] for r in log["roster"]}
        if len(attacker) < 40 or not log["ticks"]:
            continue
        fights += 1
        on = set()
        for tick in log["ticks"]:
            men = {u[0]: u for u in tick["units"] if u and u[STANCE] != DEAD}
            for uid, u in men.items():
                gap = min((hypot(u[1] - v[1], u[2] - v[2]) for w, v in men.items() if attacker[w] != attacker[uid]), default=1e9)
                lived += 1
                near += gap < 45
                if u[CODE] == THROW and uid not in on:
                    spells.append(gap)
            on = {uid for uid, u in men.items() if u[CODE] == THROW}
    print(f"{fights} fights, {lived / 3600:.0f} soldier hours, {100 * near / max(lived, 1):.2f}% of them with a living enemy within 45 m")
    print(f"{len(spells)} throws, by the distance to the nearest living enemy:", dict(sorted(Counter(f"{int(min(g, 200) // 25) * 25:3d} m+" for g in spells).items())))


if __name__ == "__main__":
    main()
