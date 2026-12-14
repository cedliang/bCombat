"""Summarize a local trace.sqf capture from an Arma RPT. Requires only Python 3."""
import argparse
import json
from math import dist
from pathlib import Path


def captures(lines):
    """The local observer prints path callbacks live, then flushes the movement samples."""
    pending = {}
    seen = False
    for number, line in enumerate(lines, 1):
        _, marker, text = line.partition("[cover trace] ")
        if not marker:
            continue
        try:
            row = json.loads(text)
            if not isinstance(row, list) or len(row) < 3:
                raise ValueError("missing record")
            kind, time, unit = row[:3]
            if kind == "start" and len(row) == 4 and unit not in pending:
                pending[unit] = row, [], []
            elif unit in pending:
                start, paths, feet = pending[unit]
                if time < start[1]:
                    raise ValueError("record before capture")
                if kind == "path" and len(row) == 6:
                    paths.append(row)
                elif kind == "feet" and len(row) in (21, 27, 29):
                    if feet and time < feet[-1][1]:
                        raise ValueError("reversed samples")
                    feet.append(row)
                elif kind == "end" and len(row) == 5:
                    if start[3] != row[3] or len(feet) != row[4] or any(t[1] > time for t in paths + feet):
                        raise ValueError("handler, sample count or timestamp mismatch")
                    del pending[unit]
                    seen = True
                    yield start, paths, feet, row
                else:
                    raise ValueError("unexpected or overlapping record")
            else:
                raise ValueError("missing start")
        except (TypeError, ValueError) as error:
            raise ValueError(f"line {number} — {error}") from error
    if pending or not seen:
        raise ValueError("missing capture or end marker")


def same_leg(a, b):
    return a[20] == b[20] and a[21:23] == b[21:23]


def longest_stop(feet, *, attack=False):
    """No shot or visibility observer in the console. Require a sampled native cover move."""
    longest = 0
    span = None
    for i, start in enumerate(feet):
        if start[20][1:3] != ["cover", "moving"] or start[20][4] not in ("doMove", "moveTo"):
            continue
        if attack:
            if start[20][4] != "moveTo" or start[7] not in ("ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"):
                continue
        elif start[7] != "MOVE":
            continue
        previous = start
        for j in range(i, len(feet)):
            row = feet[j]
            if (row[1] - previous[1] > .25 or not same_leg(start, row)
                    or row[7] != start[7] or row[12] or row[10] != "STAND"
                    or row[6] <= 2.2 or row[5] > .5 or dist(start[3][:2], row[3][:2]) > .4
                    or abs((row[4] - start[4] + 180) % 360 - 180) > 20):
                break
            if row[1] - start[1] > longest:
                longest = row[1] - start[1]
                span = i, j
            previous = row
    return span


def cue(sample):
    return "unknown" if sample[15] < 0 else f"{sample[15]:.2f} s earlier"


def summary(start, paths, feet, end):
    yield f"Subject {start[2]}   mission {start[1]:.2f}–{end[1]:.2f} s   {len(feet)} samples"
    if not feet:
        yield "No movement samples"
        return
    gaps = sum(b[1] - a[1] > .25 for a, b in zip(feet, feet[1:]))
    if gaps:
        yield f"Sampling gaps over 0.25 s   {gaps}   stops split at gaps"
    if len(feet[0]) == 29:
        yield f"bcombat_allow_reveal at start   {feet[0][28]}"
        known = [s for s in feet if s[27]]
        if known:
            full = next((s[1] for s in known if s[27][1] >= 3.999), None)
            at = f"at {full:.2f} s" if full is not None else "never sampled"
            yield f"Contact {known[0][27][0]}   initial knowledge {known[0][27][1]:g}   full {at}"
    log = []
    last = None
    for row in feet:
        owner = row[20]
        if owner and owner != last and owner[1] == "cover":
            source = "already logged" if owner[0] < start[1] else "cover"
            log.append((owner[0], " ".join([source] + list(filter(None, owner[2:])))))
        last = owner
    for _, time, _, count, error, cmd in paths:
        delta = f"{error:.1f} m from current goal" if error >= 0 else "no endpoint comparison"
        log.append((time, f"path {cmd}   {count} points   {delta}"))
    for time, line in sorted(log, key=lambda item: item[0]):
        yield f"  {time:8.2f}   {line}"
    for attack in (False, True):
        span = longest_stop(feet, attack=attack)
        if span:
            yield from stop_summary(feet, span)
        elif not attack:
            yield "No consecutive samples of an upright stop on cover MOVE"


def stop_summary(feet, span):
    i, j = span
    a, b = feet[i], feet[j]
    states = " / ".join(dict.fromkeys(s[8] for s in feet[i:j+1]))
    label = {1: "building", 2: "outdoor"}.get(a[22] if len(a) >= 27 else -1, "unknown")
    yield (f"Longest upright stop   {a[7]} / {a[20][4]}   {b[1]-a[1]:.2f} s   {a[1]:.2f}–{b[1]:.2f}   "
           f"{label}   {b[6]:.1f} m left   {states}")
    if len(b) >= 27:
        yield f"  AI features   MOVE {b[24]}   PATH {b[25]}   speed cap reading {b[16]:g}"
    yield (f"  bCombat {a[13]:g} → {b[13]:g}   engine {a[14]:.2f} → {b[14]:.2f}   "
           f"last cue {cue(b)}   TARGET {b[17]}   AUTOTARGET {b[18]}")
    previous = b
    for s in feet[j+1:]:
        if s[1] - previous[1] > .25 or not same_leg(b, s) or s[6] < 0 or s[12] or s[7] != b[7]:
            break
        previous = s
        if s[6] <= b[6] - .8:
            yield (f"  Gained 0.8 m by {s[1]:.2f} on the same recorded leg   bCombat {s[13]:g}   "
                   f"engine {s[14]:.2f}   last cue {cue(s)}")
            return
    yield "  No subsequent gain of 0.8 m observed on that recorded leg"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("rpt", type=Path, nargs="+")
    args = parser.parse_args()
    for path in args.rpt:
        print(path.name)
        try:
            with path.open(encoding="utf-8", errors="replace") as file:
                for capture in captures(file):
                    print(*summary(*capture), sep="\n")
        except (OSError, ValueError, TypeError, IndexError) as error:
            parser.error(f"{path.name} — {error}")


if __name__ == "__main__":
    main()
