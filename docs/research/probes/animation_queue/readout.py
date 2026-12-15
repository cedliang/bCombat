"""Validate complete missions and write one CSV row per group subject to stdout."""
import argparse
from collections import namedtuple
import csv
import json
from math import dist
from pathlib import Path
import sys

from experiment import launch, replay

reader = replay.check("VR")
Frame = namedtuple("Frame", """
    time frame pos speed yaw cmd state plan anim queues info gesture stance knowledge
    hop local goal dest
""")


def frames(rows, arms, seconds):
    count, = [r[1] for r in rows if r[0] == "aqCount"]
    assert count == sum(r[0] in {"aq", "command", "start", "dispatch", "route"} for r in rows)
    result = []
    for arm in range(arms):
        seq = [Frame(*r[2:]) for r in rows if r[:2] == ["aq", arm]]
        assert all(f.local and len(f.info) == 9 and len(f.queues) == 2 for f in seq)
        assert all(y.frame == x.frame + 1 and 0 < y.time - x.time <= .2 for x, y in zip(seq, seq[1:]))
        assert abs(seq[-1].time - seq[0].time - seconds) < .2
        assert not result or [f.frame for f in seq] == [f.frame for f in result[0]]
        result.append(seq)
    return result


def calibration(path):
    meta, rows = launch.read(path)
    assert meta["checkout"] == meta["baseline"] == launch.BASE
    assert meta["topic"] == "animation_queue"
    assert meta["params"] == ["native", "calibration", 9, 1, False]
    idle, walk, script = frames(rows, 3, 9)
    assert max(dist(f.pos, idle[0].pos) for f in idle) < .1
    assert dist(walk[0].pos, walk[-1].pos) > 10
    commands = [r for r in rows if r[:2] == ["command", 2]]
    assert len(commands) == 3
    for i, r in enumerate(commands):
        assert r[5][1] == [c[4].lower() for c in commands[:i+1]]
    assert any(f.queues[1] for f in script)
    start, = [r[1] for r in rows if r[0] == "start"]
    for name, seq in zip(("idle", "walk", "script"), (idle, walk, script)):
        print(name, len(seq), "frames,", sum(f.speed > .5 for f in seq), "moving,",
              sum(f.speed > .5 and not any(f.queues) for f in seq), "moving with empty queues",
              file=sys.stderr)
        last = None
        for f in seq:
            if (f.anim, f.queues) != last:
                print(name, round(f.time-start, 3), f.frame, f.anim, f.queues,
                      f.info[:5], f.speed, f.pos[:2], file=sys.stderr)
                last = f.anim, f.queues


def locomotion(name):
    # Limited to the observed upright gaits. Preserve all other names in the RPT.
    return name.startswith(("amovpercmwlk", "amovpercmtac", "amovpercmrun", "amovpercmeva"))


def plateau(seq, anchor, paths, t0):
    """Extend the middle of a qualified pause to the adjacent physical speed crossings."""
    mid = min(range(len(seq)), key=lambda i: abs(seq[i].time - anchor))

    def slow(f):
        return f.cmd == "MOVE" and f.goal and not f.hop and f.speed <= .5

    if not slow(seq[mid]):
        return dict(edge="interrupted")
    lo, hi = mid, mid + 1
    while lo and slow(seq[lo-1]):
        lo -= 1
    while hi < len(seq) and slow(seq[hi]):
        hi += 1
    rest = seq[lo:hi]
    resume = seq[hi] if hi < len(seq) else None
    moving = resume and resume.cmd == "MOVE" and resume.goal and not resume.hop and resume.speed > .5
    queued = [f for f in rest if any(map(locomotion, f.queues[0]))]
    active = [f for f in rest if locomotion(f.anim)]
    calls = [r for r in paths if rest[0].time <= r[2] <= rest[-1].time]
    return dict(edge="motion" if moving else "censored", slow=rest[0].time-t0,
                left=dist(rest[0].goal[:2], rest[0].pos[:2]),
                drift=max(dist(f.pos[:2], rest[0].pos[:2]) for f in rest),
                slowFrames=len(rest), wait=sum(f.state == "WAIT" for f in rest),
                primary=sum(bool(f.queues[0]) for f in rest), gaitQueued=len(queued),
                firstPending=queued[0].time-t0 if queued else None,
                firstActive=active[0].time-t0 if active else None,
                lastPath=calls[-1][2]-t0 if calls else None,
                lastPoints=calls[-1][4] if calls else None,
                resume=resume.time-t0 if moving else None,
                step=dist(resume.pos[:2], rest[-1].pos[:2]) if moving else None)


def group(path, observed):
    meta, rows = launch.read(path)
    assert meta["checkout"] == launch.BASE and meta["baseline"] == replay.commit
    assert meta["params"][1] == "suddenGroupOn"
    t0, = [r[1] for r in rows if r[0] == "clock"]
    lanes = list(reader.inspect(path))
    assert len(lanes) == 9
    if observed:
        subjects = frames(rows, 9, 14)
    else:
        assert not any(r[0] in {"aq", "aqCount"} for r in rows)
    for lane in lanes:
        arm = lane["arm"]
        summary = {k: lane[k] for k in ("rotation", "arm", "role", "maxGap", "moveStand",
                                       "travel", "via", "snapped", "chosen10", "timedOut")}
        owner = [r[3] for r in rows if r[:3] == ["event", arm, "bcombat_owner_log"] and r[3][1] == "cover"]
        summary["request"] = next((r[0]-t0 for r in owner if r[2] == "requested"), None)
        outcome = next((r for r in owner if r[2] in {"holding", "arrived", "abandoned"}), None)
        if outcome:
            summary.update(outcome=outcome[2], at=outcome[0]-t0)
        callbacks = [r[3] for r in rows if r[:3] == ["event", arm, "BCR_path"]]
        if lane["travel"] is not None:
            after = [r for r in callbacks if r[0]-t0 >= lane["travel"]-.001]
            if after:
                summary.update(path=after[0][0]-t0, points=after[0][1])
        if observed:
            seq = subjects[arm]
            dispatch = [r for r in rows if r[:2] == ["dispatch", arm]]
            assert len(dispatch) == lane["nativeMoves"]
            if dispatch:
                _, _, enter, leave, via, _, cmd, knowledge = dispatch[0]
                summary.update(enter=enter[0]-t0, leave=leave[0]-t0, issued=via,
                               command=cmd, known=knowledge, span=leave[1]-enter[1])
            paths = [r for r in rows if r[:2] == ["route", arm]]
            assert [[r[2], r[4]] for r in paths if 0 <= r[2]-t0 < 14] == [
                r[:2] for r in callbacks if 0 <= r[0]-t0 < 14]
            native = [f for f in seq if f.goal and not f.hop and f.cmd == "MOVE"]
            travel = [f for f in native if f.speed > .5]
            summary.update(frames=len(seq), native=len(native), moving=len(travel),
                           firstKnown=next((f.time-t0 for f in seq if f.knowledge > 0), None),
                           emptyMoving=sum(not any(f.queues) for f in travel),
                           waitMoving=sum(f.state == "WAIT" for f in travel),
                           secondaryHop=sum(f.hop and bool(f.queues[1]) for f in seq),
                           secondaryOther=sum(not f.hop and bool(f.queues[1]) for f in seq),
                           mismatch=sum(not f.dest or dist(f.goal[:2], f.dest[:2]) > .01 for f in native))
            if lane["moveStand"]:
                samples = [reader.Sample(*r[2:]) for r in rows if r[:2] == ["sample", arm]]
                # Same window and predicate as the historical during_order reader.
                active = [s._replace(exposed=s.exposed and s.owned) for s in samples
                          if lane["travel"]-.001 <= s.t <= lane["travel"]+8
                          and (lane["release"] is None or s.t < lane["release"])]
                length, onset = reader.upright_interval(active)
                assert length >= 2
                summary.update(qualifiedStart=onset.t, qualifiedSeconds=length)
                summary.update(plateau(seq, t0+onset.t+length/2, paths, t0))
        yield dict(series=path.parent.name, **summary)


def trace(root, rotation, arm):
    """Interleave raw readings by mission time. Ties do not establish order."""
    path = root / "observe" / f"detail-suddenGroupOn-{rotation:02d}.rpt"
    list(group(path, True))
    _, rows = launch.read(path)
    t0, = [r[1] for r in rows if r[0] == "clock"]
    events = []
    for r in rows:
        if r[0] in {"aq", "route"} and r[1] == arm:
            events.append((r[2], r))
        elif r[:2] == ["dispatch", arm]:
            events.append((r[3][0], r))
        elif r[:3] == ["event", arm, "bcombat_owner_log"]:
            events.append((r[3][0], r))
    for t, r in sorted(events, key=lambda e: e[0]):
        print(json.dumps([round(t-t0, 4), *r], separators=(",", ":")))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--trace", nargs=2, type=int, metavar=("ROTATION", "ARM"))
    args = parser.parse_args()
    root = args.directory
    if args.trace:
        if args.trace[1] not in range(9):
            parser.error("arm must be in 0..8")
        return trace(root, *args.trace)
    calibration(root / "calibration.rpt")
    data = [row for mode in ("reference", "observe") for path in sorted((root / mode).glob("*.rpt"))
            for row in group(path, mode == "observe")]
    writer = csv.DictWriter(sys.stdout, fieldnames=list(dict.fromkeys(k for row in data for k in row)))
    writer.writeheader()
    for row in data:
        writer.writerow({k: round(v, 4) if isinstance(v, float) else v for k, v in row.items()})


if __name__ == "__main__":
    main()
