"""Summarise probe_duration rows: per case, how many squads were alarmed, how many lapsed and when.

python3 docs/research/probes/combat_alarm/alarms.py .hemttout/alarm/batchA/rows.csv [more rows.csv ...]
"""
import collections
import csv
import statistics
import sys


def spread(values):
    if not values:
        return "-"
    values = sorted(values)
    q = statistics.quantiles(values, n=4) if len(values) >= 2 else [values[0]] * 3
    return f"{statistics.median(values):.1f} ({q[0]:.1f}-{q[2]:.1f}, {values[0]:.1f}-{values[-1]:.1f})"


def main(paths):
    by = collections.defaultdict(list)
    for path in paths:
        for row in csv.DictReader(open(path)):
            key = row["arm"] + (f" [{row['mode']}]" if row.get("mode") else "")
            by[key].append(row)
    print("| Case | Squads | Alarmed | Lapsed after the last stimulus | Seconds to lapse, median (IQR, range) | Re-raised | Leader's knowledge at end |")
    print("| --- | ---: | ---: | ---: | --- | ---: | --- |")
    for arm in by:
        rows = by[arm]
        alarmed = [r for r in rows if float(r["firstUp"]) >= 0]
        lapse = [float(r["lapse"]) for r in rows if float(r["lapse"]) >= 0]
        raised = sum(1 for r in rows if int(r["ups"]) > 1)
        ka = sorted(float(r["kaEnd"]) for r in rows)
        print(f"| {arm} | {len(rows)} | {len(alarmed)} | {len(lapse)} of {len(alarmed)} | {spread(lapse)} | {raised} | {ka[0]:.1f}-{ka[-1]:.1f} |")


if __name__ == "__main__":
    main(sys.argv[1:])
