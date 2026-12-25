"""Tables of the pair trials: pairs.py DIR, where DIR holds one folder "scene-arm" for each cell of pairs.sh.

"Sheltered": within 3 m of the spot he was given, hidden from the shooter at 0.5 and 1.0 m of height for a second, in 15 s.
The first table has every man. "Asked" are followers for whom the rule or the prototype decided something: the ones it sent
walking, or who ran behind the leader. That is no fair comparison of times: a man of the prototype whose run is refused for
another reason counts as not asked, and the same man under the rule as asked. "Back": bCombat has let go of his movement. The squad's waypoint is moved 16 s after the shots.
"""
from collections import defaultdict
import json
from pathlib import Path
import re
from statistics import median
import sys


def lanes(root):
    for path in sorted(Path(root).glob("*/*.rpt")):
        text = path.read_text(errors="replace")
        meta = json.loads(text.split("\n", 1)[0])
        if not meta["ok"]:
            print("left out:", path)
            continue
        scene, arm = path.parent.name.rsplit("-", 1)
        men = defaultdict(dict)
        for kind, line in re.findall(r"\[MS\] (MAN|AFTER)\|(.*)", text):
            row = dict(p.split("=", 1) for p in line.rstrip().rstrip('"').split("|"))
            men[int(row["n"]), int(row["man"])].update(row)
        by = defaultdict(list)
        for (n, _), row in sorted(men.items()):
            by[n].append(row)
        for team in by.values():
            yield scene, arm, meta["fps"], team


def mid(values):
    values = [v for v in values if v >= 0]
    return f"{median(values):.2f}" if values else "-"


def main():
    cells = defaultdict(list)
    for scene, arm, _, team in lanes(sys.argv[1]):
        cells[scene, arm].append(team)
    order = {"rule": 0, "own": 1, "bare": 2}
    down = lambda m: float(m["shelter"]) >= 0
    print("| Scene | Arm | Squads | All sheltered | Man | Started | Held or arrived | Sheltered | Started, s | 2 m nearer, s | Sheltered, s | Held, s | In the open, share of 15 s |")
    print("| --- | --- | ---: | ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |")
    for (scene, arm), teams in sorted(cells.items(), key=lambda c: (c[0][0], order[c[0][1]])):
        for man, ms in (("leader", [t[0] for t in teams]), ("follower", [m for t in teams for m in t[1:]])):
            f = lambda k: mid(float(m[k]) for m in ms)
            print(f"| {scene} | {arm} | {len(teams)} | {sum(all(map(down, t)) for t in teams)} | {man} | {sum(float(m['start']) >= 0 for m in ms)} of {len(ms)} | "
                  f"{sum(m['held'] == 'true' for m in ms)} | {sum(map(down, ms))} | {f('start')} | {f('near')} | {f('shelter')} | {f('heldAt')} | {f('open')} |")
    print("\n| Scene | Arm | Followers | Asked | Asked who ran | Given up as an order | 2 m nearer, s | Sheltered, s | Held, s | In the open, share of 15 s |")
    print("| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |")
    for (scene, arm), teams in sorted(cells.items(), key=lambda c: (c[0][0], order[c[0][1]])):
        followers = [m for t in teams for m in t[1:]]
        asked = [m for m in followers if any(k in m["first"] for k in ("leader moving to cover", "behind the leader", "past the man ahead"))]
        ran = [m for m in asked if "direct hop" in m["first"]]
        f = lambda k: mid(float(m[k]) for m in asked)
        print(f"| {scene} | {arm} | {len(followers)} | {len(asked)} | {len(ran)} | {sum('order replaced' in m['lost'] for m in asked)} | {f('near')} | {f('shelter')} | {f('heldAt')} | {f('open')} |")
    print("\n| Scene | Arm | Leader back, s | Follower back, s | In formation at 45 s | Leader's gain to the moved waypoint, m | Follower's | Follower to leader, m |")
    print("| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |")
    for (scene, arm), teams in sorted(cells.items(), key=lambda c: (c[0][0], order[c[0][1]])):
        followers = [m for t in teams for m in t[1:]]
        m_ = lambda ms, k: f"{median(float(m[k]) for m in ms):.0f}"
        print(f"| {scene} | {arm} | {mid(float(t[0]['back']) for t in teams)} | {mid(float(m['back']) for m in followers)} | {sum(m['formation'] == 'true' for m in followers)} of {len(followers)} | "
              f"{m_([t[0] for t in teams], 'gain')} | {m_(followers, 'gain')} | {m_(followers, 'toLeader')} |")
    print("\n| Order at 0.3 s | Arm | Followers | On their way when it came | Given up | Median, slowest s after the order | Farthest he went in the next 2 s, m |")
    print("| --- | --- | ---: | ---: | ---: | ---: | ---: |")
    for (scene, arm), teams in sorted(cells.items(), key=lambda c: (c[0][0], order[c[0][1]])):
        if scene not in ("move", "stop", "squad", "follow", "waypoint"):
            continue
        ps = [t[1] for t in teams]
        went = [m for m in ps if m["first"] != "" and "0" <= m["start"][0]]
        up = [float(m["lostAt"]) - 0.3 for m in went if "order replaced" in m["lost"]]
        print(f"| {scene} | {arm} | {len(ps)} | {len(went)} | {len(up)} | {median(up):.2f}, {max(up):.2f} | {max(float(m['moved']) for m in went):.1f} |" if up else f"| {scene} | {arm} | {len(ps)} | {len(went)} | 0 | - | {max(float(m['moved']) for m in went):.1f} |")


if __name__ == "__main__":
    main()
