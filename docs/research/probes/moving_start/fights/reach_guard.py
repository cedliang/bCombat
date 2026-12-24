"""Counts the logs of run.py --extra ../start/arc.sqf reach_guard.sqf: whom the takeover reaches with 1 m and 0.6 m of free
ground past the spot, and with 1.3 m and 0.8 m, over the same requests.

    python3 -I docs/research/probes/moving_start/fights/reach_guard.py DIR
"""
from collections import Counter
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import read as fights  # noqa: E402

SCOPES = (("any bearing", 0), ("cover in the 90 degree cell or beyond (67.5)", 67.5), ("cover at 90 degrees or more", 90))
GUARDS = ("stop free", "1 m and 0.6 m", "1.3 m and 0.8 m")


def main():
    total, rows = Counter(), Counter()
    scenes = {f"{kind}{metres}-35-aware" for kind in ("cover", "tall") for metres in (80, 200)}
    for meta, _, requests in fights.missions(sys.argv[1], scenes):
        if meta["stuck"]:
            print("left out, stuck in the drag pose:", meta["mission"])
            continue
        refused = [r for r in requests if r["moving"] and r["dryWhy"] == fights.REFUSED]
        total.update(missions=1, requests=len(requests), moving=sum(r["moving"] for r in requests), refused=len(refused))
        for r in refused:
            if "#" not in r["what"]:
                total["never asked"] += 1
                continue
            answer = r["what"].split("#")[1:]
            crouched = "crouched" in r["gait"]
            stop = answer[1] == ""
            took = (stop, stop and float(answer[5]) >= (0.6 if crouched else 1) and answer[6] != "man",
                    stop and float(answer[5]) >= (0.8 if crouched else 1.3) and answer[7] != "man")
            total["asked"] += 1
            for name, least in SCOPES:
                if r["off"] >= least:
                    rows.update({(name, guard): ok for guard, ok in zip(GUARDS, took)})
    print(dict(total))
    print(f"refused for no room to blend: {total['refused'] / total['requests']:.1%} of all requests\n")
    print("| Takes over | " + " | ".join(GUARDS) + " |\n|" + " --- |" * (len(GUARDS) + 1))
    for name, _ in SCOPES:
        cells = [f"{rows[name, g]} ({rows[name, g] / total['asked']:.1%} of the refused, {rows[name, g] / total['requests']:.1%} of all)" for g in GUARDS]
        print(f"| {name} | " + " | ".join(cells) + " |")


if __name__ == "__main__":
    main()
