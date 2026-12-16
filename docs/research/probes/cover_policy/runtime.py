"""Recover timed calls, per-member outcomes and inactive group probes from original worker logs."""
import argparse
from collections import defaultdict
import csv
import json
from pathlib import Path
import re
from statistics import fmean

from audit import check
from read import dump

MARK = re.compile(r'\[COST_(CALL|CLOCK|MEMBER|BATCH)\] (\[.*\])"$')


def groups(archive, tables):
    with (tables / "other.csv").open() as src:
        control = defaultdict(dict)
        for r in csv.DictReader(src):
            if r["bench"] != "bench_runtime":
                continue
            k = r["run"], r["side"], r["worker"], r["scenario"], r["rep"]
            i = int(r["trial"])
            check(i not in control[k], k, "duplicate timing group")
            control[k][i] = r
    for (run, side, worker, case, rep), data in sorted(control.items()):
        file = archive / "runs" / run / f"{side}-s{worker}.log"
        check(set(data) == set(range(9)), file, case, rep, "runtime groups")
        logs = defaultdict(lambda: defaultdict(list))
        for line in file.read_text().splitlines():
            if "[COST_" not in line:
                continue
            m = MARK.search(line)
            check(m, file, line)
            kind = m[1]
            value = json.loads(m[2].replace('""','"'))
            idx = value[0][0] if kind == "CLOCK" else value[0]
            logs[idx][kind].append(value)
        check(set(data) == set(logs), file, "runtime record membership")
        for i, row in sorted(data.items()):
            items = logs[i]
            size = int(row["size"])
            check(size == (2,6,12)[i%3] and int(row["kind"]) == i//3, run, i, "group size")
            key = {k:row[k] for k in "run pair build side worker rep trial scenario size kind".split()}
            if case == "dispatch":
                entries = items["BATCH"]
                check(set(items) == {"BATCH"} and sorted((r,m) for _,r,m,*_ in entries) ==
                      [(r,m) for r in range(4) for m in range(4)], key, "dispatch blocks")
                for _, rnd, method, cost, before, after in entries:
                    check(before == after == int(row["attached"]) and cost >= 0, key, "changed group")
                    yield "batches", dict(key, block=rnd, method=("empty","match","command","install")[method],
                                          us=cost, attached=before, aligned=row["aligned"], shared=row["shared"],
                                          watch=row["watch"], leave=row["leave"])
                continue
            roster = items["MEMBER"]
            check([entry[1] for entry in roster] == list(range(size)), key, "actors")
            check(sum(x[3] for x in roster) == int(row["turn"]) and
                  sum(not x[4] for x in roster) == int(row["residual"]) and
                  sum(x[5]>=0 for x in roster) == int(row["seen"]), key, "inconsistent outcomes")
            calls = items["CALL"]
            check(len(calls) == int(row["samples"]) and not items["BATCH"], key, "call count")
            clocks = items["CLOCK"]
            measures = {j:t for (_, j), t in clocks}
            check(len(measures)==len(clocks)==int(row["cues"]) and all(0 <= j < size for j in measures), key, "cues")
            by_name = defaultdict(list)
            for _, j, name, us, gap, frame, at, elapsed, scheduled, accepted in calls:
                check(-1 <= j < size and us >= 0 and gap >= 0 and elapsed >= 0, key, "bad clock")
                event = dict(key, member=j, function=name, us=us, frames=gap, frame=frame, at=at, elapsed=elapsed,
                             scheduled=int(scheduled), accepted=accepted, cpuSample=int(not gap and not scheduled))
                by_name[name].append(event)
                yield "calls", event
            # A sampled claim can lag issuance. Only a successful gate at
            # the unscheduled first issue identifies the actual acceptance.
            accepted = [ev for ev in by_name["gate"] if ev["accepted"]]
            for _, j, gain, obeyed, clean, first, cmd, plan in roster:
                issued = [ev for ev in accepted if ev["member"] == j]
                check(not obeyed or gain>10, key, j, "turn progress")
                yield "work_actors", dict(key, member=j, cued=int(j in measures), reactionUS=measures.get(j,""),
                    sampledAt=first if first>=0 else "", accepted=len(issued) if case!="light" else "",
                    acceptedAt=issued[0]["at"] if issued else "", hop=int(issued[0]["accepted"]==5) if issued else "",
                    gain=gain, obeyed=int(obeyed), clean=int(clean), command=cmd, plan=plan)
            summary = dict(key)
            for metric in "cues admitted seen turn groupOK residual watch leave laneMS burstMS tickMax".split():
                summary[metric] = row[metric]
            summary.update(reactionUS=sum(measures.values()), reactionMean=fmean(measures.values()),
                           checked=int(case!="light"))
            if case!="light":
                summary.update(accepts=len(accepted), hops=sum(x["accepted"]==5 for x in accepted),
                               lateCommands=sum(x["at"]>=26 for x in by_name["command"]))
                for name in ("choice", "search", "offer", "replan", "gate", "watch", "command", "left",
                             "match", "peer", "confirm", "yield"):
                    samples = by_name[name]
                    uninterrupted = [x for x in samples if x["cpuSample"]]
                    summary[name + "Calls"] = len(samples)
                    summary[name + "Measured"] = len(uninterrupted)
                    summary[name + "US"] = round(sum(x["us"] for x in uninterrupted),4)
            yield "work", summary


def build(archive, tables):
    data = defaultdict(list)
    for kind, row in groups(archive, tables):
        data[kind].append(row)
    for kind, rows in data.items():
        dump(tables / (kind + ".csv"), rows)
        print(kind, len(rows))
    return data


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("archive", type=Path)
    cli.add_argument("tables", type=Path)
    args = cli.parse_args()
    build(args.archive, args.tables)
