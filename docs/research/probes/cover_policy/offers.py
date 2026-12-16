"""Time ordinary shelter opportunities without dropping a failed movement from the clock."""
import argparse
from collections import Counter, defaultdict
import csv
import json
from pathlib import Path
from statistics import fmean

from audit import check
from read import dump
from review import ORDER

PANELS = {"bench_departing", "bench_basis", "bench_updates", "bench_pressure", "bench_field", "bench_march", "bench_streets", "bench_town", "bench_multiple", "bench_distance"}


def actors(table):
    """Retain both sides of every original assignment, including unmatched offers."""
    def rows(which):
        with (table / (which + ".csv")).open() as source:
            for row in csv.DictReader(source):
                if row["bench"] in PANELS:
                    k = tuple(row[field] for field in ("run", "worker", "scenario", "rep", "trial", "member"))
                    yield k, row

    options, moves = defaultdict(list), defaultdict(list)
    for key, row in rows("choices"):
        if row["trigger"] == "incoming fire" and row["status"] == row["ready"] == "ready" and any(
                option[0] == "cover" for option in json.loads(row["scores"])):
            options[key, row["side"]].append(row)
    for key, row in rows("departures"):
        moves[key, row["side"]].append(row)
    mates = defaultdict(list)
    for key, actor in rows("members"):
        side = actor["side"]
        choices = options.pop((key, side), [])
        requests = moves.pop((key, side), [])
        check(len(requests) == int(actor["admitted"]), key, side, "task count")
        stop = float(actor["lullAt"])
        offers = [x for x in choices if float(x["sec"]) < stop]
        tasks = [x for x in requests if float(x["sec"]) < stop]
        goal = float(actor["firstGoal"]) if actor["strict"] == "1" else None
        linked = sum(x["firstScreen"] != "na" for x in requests)
        check(linked + int(actor["gapScreen"]) == int(goal is not None), key, "screen")
        if actor["gapScreen"] == "1":
            check(actor["gapAfterRequest"] and actor["gapAfterEnd"] and not linked, key, "late screen")
        fields = ("run pair side build worker bench scenario rep trial role point member duty firstCue "
                  "lullAt firstGoal strict gapScreen screenArrival screenBeforeEnd still exposed blindStill contactShots laterContactShots "
                  "lullGain lullMetres free traveled").split()
        result = {k: actor[k] for k in fields}
        result.update(offers=len(offers), requests=len(tasks), repeats=max(0, len(tasks)-1),
                      unissued=sum(x["first"] == "na" for x in tasks),
                      activeCuts=sum(int(x["activeCut"]) for x in tasks), window="absent")
        if offers:
            chosen = offers[0]
            t = float(chosen["sec"])
            # Use only an unambiguous same-tick request for the direct chain.
            same = [x for x in tasks if x["sec"] == chosen["sec"] and x["winner"] == "cover"
                    and x["trigger"] == "incoming fire" and x["decision"] == "ready"]
            tied = len(same) > 1 or sum(x["sec"] == chosen["sec"] for x in offers) != 1
            direct = same[0] if same and not tied and chosen["winner"] == "cover" else {}
            result.update(offerAt=t, source=chosen["source"], winner=chosen["winner"], tied=int(tied),
                          admitted=int(bool(direct)), call=int(direct.get("first", "na") != "na"),
                          arrival=int(direct.get("arrival", "na") != "na"),
                          cause=direct.get("why", ""), method=direct.get("method", ""),
                          firstHelp=int(direct.get("firstScreen", "na") != "na"))
            if goal is not None and goal < t:
                result["window"] = "already screened"
            elif stop - t < 11:
                result["window"] = "short"
            else:
                wait = round(goal - t, 3) if goal is not None else None
                result.update(window="full", seconds=wait, capped=min(10, wait) if wait is not None else 10,
                              by5=int(wait is not None and wait <= 5), by10=int(wait is not None and wait <= 10))
                result["direct10"] = result["firstHelp"] * result["by10"]
                result["beforeEnd10"] = int(actor["screenBeforeEnd"]) * result["by10"]
                result["duty10"] = int(actor["traveled"]) * result["by10"]
        mates[key].append(result)
    check(not moves and not options, "offer or request without actor")
    for key, pair in mates.items():
        check(len(pair) == 2 and {x["side"] for x in pair} == {"base", "head"}, key, "unmatched actors")
        pair.sort(key=lambda r: (ORDER.index(r["build"]) if r["build"] in ORDER else len(ORDER), r["build"], r["side"]))
        for a, b in (pair, pair[::-1]):
            a["other"] = b["build"]
            a["matched"] = int(a["window"] == b["window"] == "full")
        yield pair


def summarize(pairs):
    groups = defaultdict(list)
    for a, b in pairs:
        key = a["bench"], a["scenario"], a["build"], b["build"]
        groups[key, "all"].append((a, b))
        groups[key, "leader" if a["member"] == "0" else "followers"].append((a, b))
    for (key, role), cohort in sorted(groups.items()):
        sample = [pair for pair in cohort if pair[0]["matched"]]
        diffs = Counter()
        for a, b in sample:
            diffs[a["run"], a["worker"]] += b["by10"] - a["by10"]
        for i, arm in enumerate(("before", "after")):
            all_rows = [p[i] for p in cohort]
            rows = [p[i] for p in sample]
            totals = Counter(r["window"] for r in all_rows)
            result = dict(bench=key[0], scenario=key[1], baseline=key[2], comparison=key[3], role=role,
                          arm=arm, n=len(all_rows), absent=totals["absent"], short=totals["short"],
                          prior=totals["already screened"], full=totals["full"], matched=len(rows),
                          missions=len(diffs), lower=sum(x < 0 for x in diffs.values()),
                          equal=sum(x == 0 for x in diffs.values()), higher=sum(x > 0 for x in diffs.values()))
            for k in ("admitted", "call", "arrival", "by5", "by10", "direct10", "duty10", "beforeEnd10", "tied"):
                result[k] = sum(r[k] for r in rows)
            if rows:
                result["mean10"] = round(fmean(r["capped"] for r in rows), 3)
            reached = [r["seconds"] for r in rows if r["seconds"] is not None]
            result["successes"] = len(reached)
            if reached:
                result["meanReached"] = round(fmean(reached), 3)
            yield result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tables", type=Path)
    args = parser.parse_args()
    data = list(actors(args.tables))
    dump(args.tables / "offers.csv", [r for pair in data for r in pair])
    dump(args.tables / "offer_times.csv", list(summarize(data)))
    print(len(data), "original actor pairs,", sum(a["matched"] for a, _ in data), "full windows on both sides")
