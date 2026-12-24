"""Table of survey.sqf: python3 docs/research/probes/real_ground/read.py DIR [DIR ...], one column a place. More than one DIR pools."""
import collections
import statistics
import sys
from pathlib import Path


def load(folders):
    places = {}
    for folder in folders:
        for path in sorted(Path(folder).glob("survey-*.rpt")):
            place = places.setdefault(path.stem, {"A": [], "N": [], "X": 0, "name": "", "spots": 0, "shut": 0})
            for line in path.read_text(errors="replace").splitlines():
                if "[RG] " not in line:
                    continue
                kind, _, rest = line.split("[RG] ", 1)[1].strip().strip('"').partition(" ")
                if kind == "P":
                    _, place["name"], counts = rest.split("|")
                    place["spots"] += int(counts.split()[0])
                    place["shut"] += int(counts.split()[2])
                elif kind == "X":
                    place["X"] += 1
                elif kind in "AN":
                    place[kind].append([f.split() if i not in (3, 4) else f for i, f in enumerate(rest.split("|"))])
    return places


def spread(values):
    """Median and the middle half."""
    if len(values) < 4:
        return "-"
    low, mid, high = statistics.quantiles(values, n=4)
    return f"{mid:.0f} ({low:.0f} to {high:.0f})"


def share(part, whole):
    return f"{100 * part / whole:.0f}%" if whole else "-"


def rows(place):
    a, n = place["A"], place["N"]
    asked = len(a) + place["X"]
    chosen = [r[2] for r in a]
    ahead = [r for r in n if int(r[2][0]) > 0]
    reasons = collections.Counter(r[3] for r in a)
    first = collections.Counter(r[4] for r in a if r[3] != "ok")
    corners = [r[6] for r in a if int(r[5][0]) > 0]
    yield "questions, directions nobody could have fired from", f"{asked}, {place['shut']}"
    yield "some hard cover within the search", share(len(a), asked)
    yield "covers within 25 m of the spot", spread([int(r[1][0]) for r in a])
    yield "nearest usable cover, m", spread([float(r[1][1]) for r in a if r[1][1] != "-"])
    yield "the one he would choose, m", spread([float(c[0]) for c in chosen])
    yield "chosen within 12 m", share(sum(float(c[0]) <= 12 for c in chosen), len(chosen))
    yield "it hides him standing", share(sum(c[3] == "full" for c in chosen), len(chosen))
    yield "he can fire from it over the top", share(sum(c[4] != "-" for c in chosen), len(chosen))
    yield "it is a place in a building", share(sum(c[1] == "building" for c in chosen), len(chosen))
    yield "it lies under a roof", share(sum(c[6] == "1" for c in chosen), len(chosen))
    yield "corner there, within the prototype's reach", share(len(corners), len(a))
    lacks = collections.Counter(r[6][2].split(":")[0].replace("_", " ") for r in a if int(r[5][0]) == 0)
    yield "- otherwise", ", ".join(f"{why} {share(k, len(a))}" for why, k in lacks.most_common(4))
    yield "the whole way as a direct run", share(reasons["ok"], len(a))
    yield "- why not", ", ".join(f"{why} {share(k, len(a))}" for why, k in reasons.most_common() if why != "ok")
    yield "a first leg as a direct run, of the rest", share(first["ok"], sum(first.values()))
    yield "from there: another cover 5 to 25 m off", share(sum(int(r[1][0]) > 0 for r in n), len(n))
    yield "- the nearest, m", spread([float(r[1][1]) for r in n if r[1][1] != "-"])
    yield "from there: one 5 m or more nearer to the enemy", share(len(ahead), len(n))
    yield "- the nearest, m", spread([float(r[2][1]) for r in ahead])
    yield "- the whole way as a direct run", share(sum(r[2][2] == "ok" for r in ahead), len(ahead))
    yield "- it hides him standing", share(sum(r[2][3] == "full" for r in ahead), len(ahead))
    yield "- under a roof", share(sum(r[2][5] == "1" for r in ahead), len(ahead))
    yield "the search, ms", spread([float(r[7][0]) for r in a])


def main():
    places = load(sys.argv[1:])
    tables = {key: list(rows(place)) for key, place in places.items()}
    print("| | " + " | ".join(p["name"] for p in places.values()) + " |")
    print("|" + " --- |" * (len(places) + 1))
    for i, (label, _) in enumerate(next(iter(tables.values()))):
        print(f"| {label} | " + " | ".join(t[i][1] for t in tables.values()) + " |")


if __name__ == "__main__":
    main()
