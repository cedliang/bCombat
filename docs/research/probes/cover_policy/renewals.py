"""Join an edited launch, any later common decision and its physical result by actor and time."""
import argparse
from collections import defaultdict, Counter
import csv
import json
from pathlib import Path

from audit import check
from read import dump

IDENTITY = "run pair side build worker bench scenario rep trial role point".split()
CHALLENGES = {"revision", "restriction", "recheck", "rivals"}


def collect(tables):
    def rows(name):
        with (tables / (name + ".csv")).open() as f:
            for row in csv.DictReader(f):
                if row["scenario"] in CHALLENGES and row.get("member", "0") == "0":
                    yield tuple(row[k] for k in IDENTITY), row

    def unique(name):
        result = {}
        for key, entry in rows(name):
            check(key not in result, key, name)
            result[key] = entry
        return result

    def sequence(name):
        result = defaultdict(list)
        for key, entry in rows(name):
            result[key].append(entry)
        return result

    actors = unique("members")
    events = sequence("events")
    choices = sequence("choices")
    moves = sequence("departures")
    for key, group in rows("groups"):
        lead = actors.pop(key)
        log = events.pop(key)
        seen = choices.pop(key, [])
        requests = moves.pop(key, [])
        phases = defaultdict(list)
        for event in log:
            data = json.loads(event["data"])
            if event["event"] == "owner" and data[0] == "cover":
                phases[data[1]].append((event["sec"], data[3]))
        deferred = phases["deferred"]
        new = phases["reconsidered"]
        calls = Counter(e["event"] for e in log)
        check(len(new) == int(group["newDecision"]) <= len(deferred) <= 1 and calls["cue"] == 1, key, "window")
        check(calls["react"] == 1 + int(lead["role"] == "newer"), key, "unexpected stimulus count")
        check(len(seen) == int(lead["decisions"]) and len(requests) == int(lead["admitted"]), key, "counts")
        when = new[0][0] if new else "na"
        if new:
            check(1 <= float(when) <= 1.4 and calls["react"] == 1, key, "expired or superseded decision")
        # The renewed call runs unscheduled. Count a search or admission only
        # if its own event is present in that same simulation tick.
        later = [r for r in seen if r["sec"] == when]
        next_move = [r for r in requests if r["sec"] == when]
        check(len(later) <= 1 and len(next_move) <= len(later), key, "duplicate spend")
        choice = later[0] if later else {}
        move = next_move[0] if next_move else {}
        outcome = dict(zip(IDENTITY, key, strict=True))
        outcome.update(reactions=calls["react"], edits=calls["revised"], initial=seen[0]["winner"] if seen else "",
                       firstAbandon=requests[0]["why"] if requests else "", deferred=int(bool(deferred)),
                       armedAt=deferred[0][0] if deferred else "na",
                       withdrawn=" / ".join(d for t, d in phases["withdrawn"]), decisions=len(seen),
                       searches=lead["searches"], admissions=len(requests), displaced=lead["displaced"],
                       activeCut=lead["cut"], reconsidered=len(new), newAt=when,
                       compared=len(later), winner=choice.get("winner", ""), scores=choice.get("scores", ""),
                       smokeProbe=choice.get("smoke", ""), smokeUsed=lead["smoke"],
                       newAdmission=len(next_move), newAbandon=move.get("why", ""),
                       newIssue=int(move.get("first", "na") != "na"), newScreen=int(move.get("firstScreen", "na") != "na"),
                       newArrival=int(move.get("arrival", "na") != "na"))
        for field in ("claimAt", "first", "method", "arrival", "firstScreen", "toFirstScreen", "handedBack"):
            outcome[field] = move.get(field, "na")
        for field in ("still", "blindStill", "heldTime", "free", "traveled", "pending", "changedBy", "occupied",
                      "reserved", "leaderOut", "partnerOut", "sameLeader", "watchOutside", "watchOnReturn",
                      "rosterBack", "settledProbe", "inputFrame", "alreadyConfirmed", "atProbe", "replacedAt"):
            outcome[field] = lead.get(field) or "na"
        outcome.update(groupOK=group["groupOK"], membersOK=group["membersOK"], n=group["n"])
        yield outcome
    check(not actors and not events and not choices and not moves, "orphan edit observations")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tables", type=Path)
    args = parser.parse_args()
    records = list(collect(args.tables))
    dump(args.tables / "renewals.csv", records)
    print(len(records), "edit challenges,", sum(r["reconsidered"] for r in records), "reconsidered,",
          sum(r["newIssue"] for r in records), "new issues")
