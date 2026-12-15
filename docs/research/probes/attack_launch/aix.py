"""Read the recovered full observer, including repeated requests in ordinary play."""
from collections import Counter, defaultdict
from types import SimpleNamespace
import argparse
from pathlib import Path
import sys

from read import RELEASE, TERMINAL, load_inputs, orient, read_logs, records, require, write_csv
from measure import distance

FIELDS = ("key n t frame event msg why cmd mode d leg err angle speed cap sup damage legs alive leader "
          "stance hopStart hopLength anim completed failed target pos goal plan").split()


def measure(track):
    request = track[0]
    require(request.event == "requested" and sum(s.event == "requested" for s in track) == 1, request)
    i = next(i for i, s in enumerate(track) if not s.alive or s.event in TERMINAL)
    track = track[:i+1]
    end = track[-1]
    def first(event):
        return next((s for s in track if s.event == event), None)
    movement = first("moving")
    issue = first("issued")
    claim = first("claim")
    method = movement.msg if movement else issue.msg if issue else ""
    if end.event in ("holding","arrived"):
        status = "arrival"
    elif not end.alive:
        status = "dead"
    elif end.event == "cutoff":
        status = "cutoff"
    else:
        status = end.why
    row = dict(subject=request.key, n=request.n, trigger=request.msg, cmd=request.cmd,
               leader=request.leader, speed=request.speed, plan=request.leg, angle=request.angle,
               sup=request.sup, wounded=max(request.damage,request.legs) >= 0.5,
               method=method, status=status, duration=end.t-request.t, closest=min(s.d for s in track))
    if issue:
        # A hop can log before its native handoff. Time only the log for this issue.
        native_log = next((s for s in track if s.event == "moving" and s.t >= issue.t and
                           s.msg == issue.msg and s.why != "given again"), None)
        after = [s for s in track if s.event == "sample" and s.t > issue.t]
        row.update(native=issue.msg, issueError=issue.err, issueTarget=issue.target,
                   claimGap=issue.frame-claim.frame if claim and method != "direct hop" else None,
                   issueToLog=native_log.frame-issue.frame if native_log else None)
        for sec in [1, 2]:
            samples = [s for s in after if s.t <= issue.t+sec]
            row[f"displaced{sec}"] = any(distance(s.pos,issue.pos) >= 1 for s in samples)
            row[f"closed{sec}"] = any(issue.d-s.d >= 1 for s in samples)
    return row


def extract(paths, live):
    runs = load_inputs(paths, [], [])
    orient(runs, RELEASE[:7], [])
    for path, run in zip(paths, runs):
        require(b"call AIX_begin;" in (path/"bench-1.VR.pbo").read_bytes(), "Missing attack observer")
        for info, lines, trials in read_logs(run, path, "attack_red_damage" if live else "active_attack"):
            tracks = defaultdict(list)
            for raw in records(lines, "AIX"):
                sample = SimpleNamespace(**dict(zip(FIELDS, raw, strict=True)))
                tracks[sample.key, sample.n].append(sample)
            if live:
                roster = {f"{i}/{j}" for i in trials for j in range(6)}
                counts = Counter(k for k, _ in tracks)
                require(set(counts) <= roster, info)
                for key, count in counts.items():
                    require(all((key, i+1) in tracks for i in range(count)), (info, key))
                for i, trial in trials.items():
                    sampled = round(float(trial["wCovMove"])*6)
                    observed = sum(counts[f"{i}/{j}"] for j in range(6))
                    require(observed >= sampled, (info, i, observed, sampled))
                    if not observed or observed != sampled:
                        print(info, "site", i, "observer", observed, "stock poll", sampled, file=sys.stderr)
            for track in tracks.values():
                row = measure(track)
                if not live:
                    lane = int(row["subject"].split("/")[1])
                    require(row["n"] == 1 and int(trials[lane]["requested"]) == 1, info)
                yield dict(**info, **row)
            if not live:
                require(sum(int(t["requested"]) for t in trials.values()) == len(tracks), info)


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--live", action="store_true")
    ap.add_argument("output", type=Path)
    ap.add_argument("runs", type=Path, nargs="+")
    args = ap.parse_args()
    rows = list(extract(args.runs, args.live))
    write_csv(args.output, rows)
    for arm in sorted(set(r["arm"] for r in rows)):
        side = [r for r in rows if r["arm"] == arm]
        print(arm, len(side), "requests, ATTACK outcomes",
              Counter(r["status"] for r in side if r["cmd"] == "ATTACK"))
