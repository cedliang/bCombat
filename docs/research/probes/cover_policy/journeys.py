"""Match consecutive leader detours to the partner's recorded activity at the hand-back and the next claim."""
import argparse
from collections import defaultdict
import csv
import json
from pathlib import Path

from audit import check
from read import dump


def key(r):
    return tuple(r[k] for k in ("run", "side", "bench", "scenario", "rep", "trial"))


def partner_at(events, frame, xy):
    # The two journals share a frame clock, but no global index within a
    # frame. A tie at either boundary makes the overlap uncertain.
    current, kind = 0, "none"
    for index, (_, tick, event, data) in enumerate(events, 1):
        if tick > frame:
            break
        if event != "claim" and not (event == "owner" and data[0] == "cover"
                                     and data[1] in ("released", "abandoned")):
            continue
        if tick == frame:
            return -1, "same frame"
        if event != "claim":
            current, kind = 0, "none"
        else:
            current = index
            kind = ("anchor" if data[0] == 0 else "same route" if data[3] and data[2][:2] == xy
                    else "other")
    return current, kind


def journeys(folder):
    def rows(name):
        with (folder / (name + ".csv")).open() as f:
            yield from csv.DictReader(f)
    selected = {key(g): g for g in rows("groups") if g["sharedAgain"] == "1" and g["n"] == "2"}
    histories = defaultdict(lambda: [[], []])
    for entry in rows("events"):
        if entry["event"] not in ("owner", "claim", "edit") or key(entry) not in selected:
            continue
        histories[key(entry)][int(entry["member"])].append(
            (float(entry["sec"]), int(entry["logFrame"]), entry["event"], json.loads(entry["data"])))
    for identity, group in selected.items():
        log, partner = histories[identity]
        claims = [j for j, item in enumerate(log) if item[2] == "claim"]
        edit, = [item[1] for item in log if item[2] == "edit"]
        pairs = 0
        for n, (i, j) in enumerate(zip(claims, claims[1:])):
            t, _, _, first = log[i]
            second_at, next_frame, _, second = log[j]
            if not (first[3] and first[2] and first[2][:2] == second[2][:2]):
                continue
            returns = [(s, f) for s, f, e, d in log[i+1:j]
                       if e == "owner" and d[:3] == ["cover", "released", "doFollow self"]]
            if not returns:
                continue
            pairs += 1
            returned, frame = returns[-1]
            end = claims[n + 2] if n + 2 < len(claims) else len(log)
            releases = [d[2] for _, _, e, d in log[j+1:end] if e == "owner" and d[:2] == ["cover", "released"]]
            xy = first[2][:2]
            early, before = partner_at(partner, frame, xy)
            late, after = partner_at(partner, next_frame, xy)
            result = {k: group[k] for k in ("run", "pair", "side", "build", "worker", "bench", "scenario",
                                             "rep", "trial", "role", "point", "order", "groupOK")}
            yield dict(**result, leg=n+1, saved=xy, first=t, selfFollow=returned, nextClaim=second_at,
                       secondsApart=round(second_at-returned, 3), beforeEdit=int(next_frame < edit),
                       firstSize=first[4][0][3], nextSize=second[4][0][3], nextShared=int(second[3]),
                       laterReturn=" / ".join(releases), replay=int(not second[3] and "doMove prior move" in releases),
                       partnerAtReturn=before, partnerAtClaim=after,
                       uninterrupted=int(early > 0 and early == late and before in ("anchor", "same route")),
                       exactOverlap=group.get("heldAcross", "") or "na")
        check(pairs, identity, "no consecutive trips")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("tables", type=Path)
    args = p.parse_args()
    result = list(journeys(args.tables))
    for arm, expected in (("A", 4), ("B", 7)):
        old = [r for r in result if r["scenario"] == "encounter" and r["pair"] in ("A-B", "B-A")
               and r["bench"] == "bench_return" and r["build"] == arm and r["replay"] and r["order"] == "0"]
        if old:
            check(len(old) == expected and all((r["firstSize"], r["nextSize"]) == (2, 1) for r in old),
                  arm, "direct release histories")
    dump(args.tables / "journeys.csv", result)
    print(len(result), "consecutive claims at the same XY after self-follow")
