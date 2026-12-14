"""Check the quiet approaches to the reported game coordinate on unmodified Altis."""
from argparse import ArgumentParser
import json
from pathlib import Path
from math import dist, sin, cos, radians

from summarize import BASE, read, check


def standing_stop(feet):
    """Quiet indoor comparison. No adversary was present to test exposure."""
    longest = 0
    for i,a in enumerate(feet):
        for b in feet[i:]:
            if (b[5] != "MOVE" or b[10] != "STAND" or b[3] <= 2.2 or b[9] > 0.5
                    or dist(a[4][:2],b[4][:2]) > 0.4 or abs((b[11]-a[11]+180)%360-180) > 20):
                break
            longest = max(longest,b[2]-a[2])
    return round(longest,2)


def approaches(path):
    meta, rows = read(path)
    mode, panel, window, rotation, hc = meta["params"]
    room = panel == "room"
    check(meta["topic"] == "cover_freeze" and meta["baseline"] == BASE and not hc
          and (mode, panel, window) == (("detail","room",32) if room
                                        else ("native","site",10 if rotation<=2 else 32)), "wrong study")
    if room:
        check([r for r in rows if r[0] == "settings"] == [["settings",True,True,-1]], "room settings")
    groups = {name: [r for r in rows if r[0] == name] for name in
              ("world","landmark","start","finish","feet","route","done")}
    expected = [14118.5,18624.2,0.766451 if room or rotation%2 else 0]
    check(groups["world"] == [["world","Altis",0]] and len(groups["landmark"]) == 1
          and groups["landmark"][0][1] == expected, "planned point")
    extra = sum(r[0] in {"history","control","restored"} for r in rows)
    check(groups["done"] == [["done",panel,16+len(groups["feet"])+len(groups["route"])+extra]],
          "approach count")
    for k in ("start","finish"):
        check([r[1] for r in groups[k]] == list(range(8)), "bearing order")
    print(path.name, "goal", *expected)
    actual = [r[1] for r in rows if r[0] == "actual"]
    slots = [r for r in rows if r[0] == "slot"]
    if slots:
        print("closest building position", min(slots, key=lambda r:r[3]))
    if room or rotation in (5,6):
        expected = min(slots, key=lambda r:r[3])[2]
        check(min(r[3] for r in slots) < 0.2 and actual == [expected], "building slot")
    elif rotation >= 3 or actual:
        check(actual == [expected], "literal point")
    if room:
        trace = [json.loads(l.split("[cover trace] ",1)[1]) for l in path.read_text().splitlines()
                 if "[cover trace] " in l]
        check(trace[0][0] == "start" and trace[-1][0] == "end"
              and trace[-1][1]-trace[0][1] >= 31 and any(
                  r[0] == "feet" and r[22] == 1 and r[21] == expected and r[24] and r[25] and r[23]
                  and dist(r[23][:2],expected[:2]) <= 1 for r in trace), "building destination trace")
    if rotation == 6:
        changes = [r for r in rows if r[0] == "restored"]
        check([r[1] for r in changes] == list(range(8)) and all(
              r[2] <= 1.15 and r[4] == "COMBAT" for r in changes), "restoration")
        print("brief change", [(r[2],r[3]) for r in changes])
    for r in rows:
        if r[0] == "near":
            print(*r)
    print("degrees startError blocked planError minDist firstWithin2.2 endDist callbacks longestStop uprightStop")
    for i, start in enumerate(groups["start"]):
        angle = radians(45*i)
        check(dist(start[2],[expected[0]+15*sin(angle),expected[1]+15*cos(angle),0]) < 0.1
              and start[7:10] == [True,True,""], "start")
        feet = [r for r in groups["feet"] if r[1] == i]
        paths = [r for r in groups["route"] if r[1] == i]
        check(groups["finish"][i][2:] == [len(feet),True,True]
              and len(feet) == window*10 and all(abs(r[2]-j/10) < 0.2 for j,r in enumerate(feet))
              and all(0 < b[2]-a[2] < 0.201 for a,b in zip(feet,feet[1:])), "observation span")
        approach = next((r[2] for r in feet if r[3] <= 2.2), "-")
        error = min((r[8] for r in feet if r[5] == "MOVE"), default="-")
        longest, since = 0, None
        for sample in feet:
            if len(sample) < 12 or sample[9] >= 0.3 or sample[3] <= 2.2 or sample[5] != "MOVE":
                since = None
            elif since is None:
                since = sample[2]
            else:
                longest = max(longest,sample[2]-since)
        print(i*45, start[4], start[6], error, min(r[3] for r in feet), approach, feet[-1][3], len(paths),
              round(longest,2) if len(feet[0]) == 12 else "-",
              standing_stop(feet) if len(feet[0]) == 12 else "-")
        if room:
            history = [r for r in rows if r[:2] == ["history",i]]
            control = [r[3] for r in rows if r[:2] == ["control",i]]
            events = [(round(r[3][0]-r[2],2),*r[3][2:]) for r in history]
            check(len(events) < 10 and any(e[1:4] == ("moving","hit","doMove") for e in events),
                  "building move")
            begin = [r for r in control if r[1] == "begin"]
            restore = [r for r in control if r[1] == "restore"]
            check(len(begin) == len(restore) <= int(rotation == 2), "behaviour restoration")
            print("  move", events, "change", round(restore[0][0]-begin[0][0],3) if begin else "-")


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("logs", type=Path, nargs="+")
    for path in parser.parse_args().logs:
        approaches(path)
