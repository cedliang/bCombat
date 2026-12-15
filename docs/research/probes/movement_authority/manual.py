"""Extract only the passive human-order diagnostic. One finite capture per machine."""
import argparse
from collections import Counter, defaultdict
import csv
import json
from pathlib import Path
import sys

COLUMNS = ("peer seq serverTime time frame event arg subject local localGroup humanLeader humanSubject "
           "command destination ready stopped index leader formLeader formationLeader members formationTask "
           "slot assigned attack position speed waypoint claim forcedSpeed features roster").split()


def parse(paths):
    journals = defaultdict(list)
    decoder = json.JSONDecoder()
    for path in paths:
        with Path(path).open(errors="replace") as source:
            for line in source:
                if "[BCMA] " not in line:
                    continue
                row, _ = decoder.raw_decode(line.split("[BCMA] ",1)[1].strip())
                if not isinstance(row, list) or len(row) != len(COLUMNS):
                    raise ValueError(f"{path}: malformed diagnostic row")
                journals[row[0]].append(row)
    if not journals:
        raise ValueError("No [BCMA] rows")
    subjects = set()
    versions = set()
    for peer, rows in journals.items():
        if rows[0][5] != "start" or rows[-1][5] != "end" or [r[1] for r in rows] != list(range(1, len(rows)+1)):
            raise ValueError(f"Peer {peer} needs one complete capture, from start through end")
        start = rows[0][6]
        if (len(start) != 5 or len(start[0]) < 5 or
                any(r[7] != rows[0][7] for r in rows) or
                any(a[4] > b[4] for a, b in zip(rows, rows[1:]))):
            raise ValueError(f"Peer {peer} has inconsistent subject, metadata or local time")
        subjects.add(rows[0][7])
        # OS, interface and server role may differ on the owning and issuing machines.
        versions.add((tuple(start[0][:5]), start[4]))
    if (len(subjects) != 1 or len(versions) != 1 or
            (len(journals) > 1 and next(iter(subjects)) in ("", "0:0"))):
        raise ValueError("Peer captures disagree on subject or build. Check individual RPTs separately")
    return journals


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("rpts", type=Path, nargs="+")
    parser.add_argument("--csv", action="store_true")
    args = parser.parse_args()
    journals = parse(args.rpts)
    if args.csv:
        writer = csv.writer(sys.stdout)
        writer.writerow(COLUMNS)
        for rows in journals.values():
            writer.writerows(rows)
    else:
        for peer, rows in journals.items():
            print(peer, len(rows), "unit and group local", sum(r[8] and r[9] for r in rows), dict(Counter(r[5] for r in rows)))
            for r in rows:
                if r[5] not in {"beat","PathCalculated"}:
                    print(peer,r[2],r[4],r[5],r[6],r[8],r[9],r[12],r[13],r[27],r[28])


if __name__ == "__main__":
    main()
