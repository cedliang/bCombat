"""Align host_cpu.py text with timestamped cgroup samples surrounding RPT lines."""
import argparse
from bisect import bisect_left
from collections import defaultdict
import csv
from datetime import datetime, timezone
from pathlib import Path
import re
from statistics import mean, median

from read import check, records


def write_table(path, rows):
    with path.open("w", newline="") as stream:
        writer = csv.DictWriter(stream, list(rows[0]), delimiter="\t", lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def worker(path, shift, events):
    log = path.read_text()
    lines = log.splitlines()
    check("SUITE_DONE total=1 passed=1 failed=0 skipped=0" in log, path)
    check("hearing=0 assignedTarget=0 suppressed=0 hit=0" in log, path)
    check(log.count(" contact=1 ") == 2, path)
    case, = records(log, "case")
    check(case[5] == case[8] > 0, path)
    samples = []
    for i, line in enumerate(lines):
        m = re.fullmatch(r"\[USAGE\] ([\d.]+) (\d+) (\d+)", line)
        if m:
            samples.append((i, float(m[1]), float(m[2])/1e6))
    check(len(samples) >= 5, path)
    indices, stamps, totals = zip(*samples)
    check(all(a < b for a, b in zip(stamps, stamps[1:])), path)
    marks = {"start": (stamps[0], stamps[0], totals[0])}
    for name, pattern, n in (
        ("host", "Dedicated host created.", 1), ("bank", " read from bank.", 1),
        ("preinit", "PreInit started.", 1), ("game", "Game started.", 1),
        ("setup", "[PHASE] setup ", 1), ("contact", "[PHASE] contact ", 2),
        ("withdraw", "[PHASE] withdraw ", 2), ("done", "[PHASE] done ", 2),
        ("finish", "[BCOMBAT_TEST] SUITE_DONE", 1),
    ):
        hits = [i for i, line in enumerate(lines) if pattern in line]
        check(len(hits) == n, path, pattern, hits)
        for j, i in enumerate(hits):
            k = bisect_left(indices, i)
            check(0 < k < len(indices), path, name)
            key = name if n == 1 else name + str(j+1)
            lo, hi = stamps[k-1:k+1]
            marks[key] = (lo, hi, mean(totals[k-1:k+1]))
            utc = datetime.fromtimestamp(shift+(lo+hi)/2, timezone.utc).isoformat(timespec="milliseconds")
            events.append(dict(batch=path.parent.name, worker=path.stem, marker=key, utc_estimate=utc,
                               earliest=lo, latest=hi, rpt=lines[i].strip()))
    return marks, case, (stamps, totals)


def cpu_at(counters, t):
    """Interpolate the cumulative worker CPU seconds at a common window boundary."""
    stamps, totals = counters
    i = bisect_left(stamps, t)
    check(i < len(stamps) and t >= stamps[0], t)
    if stamps[i] == t:
        return totals[i]
    weight = (t - stamps[i-1]) / (stamps[i] - stamps[i-1])
    return totals[i-1] + weight * (totals[i] - totals[i-1])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("trace", type=Path)
    parser.add_argument("dest", type=Path)
    parser.add_argument("batches", nargs="+", type=Path)
    args = parser.parse_args()
    args.dest.mkdir(exist_ok=True, parents=True)
    with args.trace.open() as stream:
        host = list(csv.DictReader(stream, delimiter="\t"))
    ends = [float(r["uptime_s"]) for r in host]
    check(len(ends) > 1 and all(a < b for a, b in zip(ends, ends[1:])), args.trace)
    shift = median(datetime.fromisoformat(r["utc"]).timestamp()-float(r["uptime_s"]) for r in host)
    events, windows, actors, spans = [], [], [], []
    for batch in args.batches:
        files = sorted(batch.glob("*.rpt"))
        workers = [worker(f, shift, events) for f in files]
        check(workers, batch)
        marks = [m for m, _, _ in workers]
        start = min(m["start"][0] for m in marks)
        end = max(m["finish"][1] for m in marks)
        check(start > ends[0] and end < ends[-1], batch)
        check(all(end <= lo or start >= hi for lo, hi, _ in spans), "overlapping batches", batch)
        spans.append((start, end, batch.name))
        print(batch.name, len(workers), "workers, span", round(end-start, 2))
        for path, (m, case, _) in zip(files, workers):
            t = {k: (v[0]+v[1])/2 for k, v in m.items()}
            elapsed = t["game"] - t["start"]
            actors.append(dict(batch=batch.name, worker=path.stem, start=t["start"], boot=elapsed,
                               prebank=t["bank"]-t["start"], bootCPU=m["game"][2]-m["start"][2],
                               prebankCPU=m["bank"][2]-m["start"][2],
                               missionCPU=m["finish"][2]-m["game"][2], missionWall=case[2],
                               speed=case[1]/case[2], fps=case[5]/case[2], p95StepMs=case[10], maxStepMs=case[11]))
        # Keep only intervals wholly inside the phase on every worker. Exclude ambiguous transitions.
        for name, left, right in (("startup", "start", "bank"), ("approach", "setup", "contact1"),
                                  ("combat", "contact2", "withdraw1"), ("recovery", "withdraw2", "done1")):
            a = max(m[left][1] for m in marks)
            b = min(m[right][0] for m in marks)
            rows = [r for r in host if float(r["uptime_s"])-float(r["interval_s"]) >= a
                    and float(r["uptime_s"]) <= b]
            if not rows:
                continue
            pct = 100*sum(int(r["busy_ticks"]) for r in rows)/sum(int(r["total_ticks"]) for r in rows)
            series = sorted(float(r["busy_pct"]) for r in rows)
            first = float(rows[0]["uptime_s"]) - float(rows[0]["interval_s"])
            last = float(rows[-1]["uptime_s"])
            cores = sum(cpu_at(c, last) - cpu_at(c, first) for _, _, c in workers) / (last-first)
            windows.append(dict(batch=batch.name, phase=name, start=a, end=b, samples=len(rows), busy_pct=pct,
                                median=median(series), p95=series[int(len(series)*0.95)], peak=series[-1],
                                container_cores=cores))
            print(" ", name, len(rows), "samples, mean / p95 / peak", *(round(v, 1) for v in
                  (pct, series[int(len(series)*0.95)], series[-1])))
    for name, rows in [("events", events), ("workers", actors), ("windows", windows)]:
        write_table(args.dest / (name+".txt"), rows)
    labels = defaultdict(list)
    for e in events:
        i = bisect_left(ends, (e["earliest"] + e["latest"]) / 2)
        labels[i].append(e["worker"] + "/" + e["marker"])
    for i, r in enumerate(host):
        t = float(r["uptime_s"])
        span = next(((name, f"{t-lo:.3f}") for lo, hi, name in spans if lo <= t <= hi), ("", ""))
        phase = next((w["phase"] for w in windows
                      if w["start"] <= t-float(r["interval_s"]) and t <= w["end"]), "")
        r.update(batch=span[0], elapsed_s=span[1], phase=phase, estimated_events=" ".join(labels[i]))
    write_table(args.dest/"aligned.txt",host)


if __name__ == "__main__":
    main()
