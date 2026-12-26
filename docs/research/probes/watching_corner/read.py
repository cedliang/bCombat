"""Tables from the logs of unseen.sqf and gaze.sqf.

    python3 docs/research/probes/watching_corner/read.py unseen DIR [DIR ...]
    python3 docs/research/probes/watching_corner/read.py gaze DIR [DIR ...]
"""
from collections import defaultdict
from pathlib import Path
import statistics
import sys


def rows(dirs, mark):
    for folder in dirs:
        for log in sorted(Path(folder).glob("*.rpt")):
            for line in log.read_text(errors="replace").splitlines():
                if "[SC] " + mark + " " in line:
                    yield [part.split() for part in line.split("[SC] ", 1)[1].strip().strip('"').split("|")]


def number(text):
    return None if text == "-" else float(text)


def quantiles(values):
    if not values:
        return "-"
    values = sorted(values)
    at = lambda q: values[min(len(values) - 1, int(q * len(values)))]
    return f"{statistics.median(values):.1f} ({at(0.1):.1f}-{at(0.9):.1f})"


def unseen(dirs):
    looks, bad = defaultdict(list), 0
    for head, hid, out, marks, word, view, knew, why in rows(dirs, "U"):
        if why != ["ok"]:
            bad += 1
            continue
        _, _, spot, enemy, method, dwell, _, _, look = head
        seen, _, known, shot = map(number, marks)
        looks[int(spot), enemy, method, int(dwell), min(int(look), 2)].append((number(out[0]), seen, known, shot, number(word[0]), number(view[0]) if view[0] != "-" else 0))
    print("range enemy method dwell look | looks | seen, known, shot before the word back | after he is out: sight | knowledge | first round | view under 0.5")
    for key, cells in sorted(looks.items()):
        inside = [sum(1 for c in cells if c[i] is not None and c[i] <= c[4]) for i in (1, 2, 3)]
        after = [quantiles([c[i] - c[0] for c in cells if c[i] is not None and c[i] <= c[4]]) for i in (1, 2, 3)]
        print(*key, "|", len(cells), "|", *inside, "|", " | ".join(after), "|", sum(1 for c in cells if c[5] < 0.5))
    print("left out:", bad)


def gaze(dirs):
    looks, bad = defaultdict(list), defaultdict(int)
    for part in rows(dirs, "G"):
        if part[-1] != ["ok"]:
            bad[" ".join(part[-1])] += 1
            continue
        _, _, know, bearing, aid, lane, method, _, _ = part[0]
        looks[lane, know, bearing, aid, method].append(part[1:])
    def middle(cells, part, i, form):
        values = [float(c[part][i]) for c in cells if c[part][i] != "-"]
        return format(statistics.median(values), form) if values else "-"

    print("lane know bearing aid method | looks | median degrees off the lane: body, weapon, eyes | share of the look within 15: body, weapon, eyes"
          " | hidden enemy is his target | lane enemy seen, s from the word | fired, s from the word")
    for key, cells in sorted(looks.items()):
        seen = [number(c[6][0]) for c in cells]
        shot = [number(c[6][1]) for c in cells]
        tell = lambda values: f"{sum(v is not None for v in values)} {quantiles([v for v in values if v is not None])}"
        print(*key, "|", len(cells), "|", *(middle(cells, p, 0, ".0f") for p in (2, 3, 4)), "|", *(middle(cells, p, 2, ".2f") for p in (2, 3, 4)),
              "|", sum(c[7] == ["true"] for c in cells), "|", tell(seen), "|", tell(shot))
    print("left out:", dict(bad))


if __name__ == "__main__":
    {"unseen": unseen, "gaze": gaze}[sys.argv[1]](sys.argv[2:])
