"""Compare two members' commands and movement before and after a real transfer."""
import csv
import math
from pathlib import Path
import sys

from journal import load, one


def summarize(path):
    meta, records, rows, peer = load(path)
    mode, variant, *_ = meta["params"]
    assert variant in {"transfer", "transferReverse", "transferControl", "transferCap", "transferSwapped", "transferNeutral"}
    assert all(r.data[-1] == "commands" for r in rows if r.kind == "boot")
    groups = {p: (owner, ids, first, end) for _, p, owner, ids, first, end in
              (r for r in records if r[0] == "group")}
    assert set(groups) == {1, 2, 3, 4}
    for r in rows:
        if r.kind == "CommandChanged" and r.trial <= 0:
            print(f"{path} transfer event {r}", file=sys.stderr)
    for p in (1, 3):
        prior, ids, first, end = groups[p]
        new, after_ids, later, assigned = groups[p + 1]
        assert {prior, new} == {2, peer} and end == prior and assigned == new
        assert first and not later and ids == after_ids and len(set(ids)) == 3
        orders = [r for r in records if r[0] == "order" and r[1] == p]
        assert len(orders) == 3 and [r[3] for r in orders] == [prior, prior, new]
        chosen, op = orders[2][4:6]
        assert chosen == 1 + (variant == "transferReverse")
        assert op == ("idle" if variant == "transferControl" else "stop")
        for order in orders:
            trial = [r for r in rows if r.pair == p and r.trial == order[2]]
            request, result = (one(trial, key) for key in ("request", "result"))
            assert request.machine == result.machine == order[3]
            assert request.data[:3] == [order[4], order[5], order[3] == prior]
        for m in (prior, new):
            before = [r for r in rows if r.pair == p and r.machine == m]
            after = [r for r in rows if r.pair == p + 1 and r.machine == m]
            assert one(before, "attach").data[:2] == [ids, m == prior]
            assert one(before, "settle").data[1:3] == [m == prior, ids]
            settled = one(after, "settle")
            assert settled.data[1:3] == [m == new, ids]
            assert not any(r.kind in ("request", "result") for r in after)
            assert sum(r.kind == "unlock" for r in after) == (m == new)
            callbacks = [r for r in before + after if r.kind == "Local"]
            assert sorted(r.data[0] for r in callbacks) == sorted(ids)
            assert all(r.data[1:3] == [m == new] * 2 for r in callbacks)
            for i in (1, 2):
                goal = orders[i-1][6][:2]
                for stream, stage, t in [(before, "before", 3), (after, "early", 1),
                                         (after, "held", 2), (after, "released", 3)]:
                    matches = [r for r in stream if r.trial == t]
                    live = stage != "before"
                    snap = one(matches, "check")
                    coords, cap = one(matches, "positions").data[i]
                    cmd, local, ready, kind, dest = snap.data[i]
                    assert local == (m == (new if live else prior))
                    start = one([r for r in before if r.trial == 3], "positions").data[i][0]
                    labels = [r.data[2] for r in matches if r.kind == "CommandChanged"]
                    samples = [r.data[i-1] for r in matches if r.kind == "path"]
                    assert all(pt[1] for pt in samples)
                    yield dict(log=Path(path).stem, case=variant, mode=mode, pair=p, old=prior,
                               new=new, receiver=m, local=int(local), action=op, member=i,
                               selected=int(i == chosen), stage=stage, cmd=cmd or "(empty)",
                               cap=cap, kind=kind, ready=int(ready), same=int(goal == dest[:2]),
                               displacement=round(math.dist(start[:2], coords[:2]), 3),
                               gap=round(math.dist(goal, coords[:2]), 3),
                               labels="|".join(labels), at_settle=settled.data[3][i][0] or "(empty)",
                               samples=len(samples), moving=sum(abs(pt[3]) > 1 for pt in samples),
                               moving_stop=sum(pt[2] == "STOP" and abs(pt[3]) > 1 for pt in samples),
                               max_step=round(max((math.dist(a[0][:2], b[0][:2])
                                                   for a, b in zip(samples, samples[1:])), default=0), 2),
                               stale_group=sum(r.data[2] != r.data[3] for r in callbacks),
                               after_settle=round(snap.sim - settled.sim, 3) if live else None)


if __name__ == "__main__":
    writer = None
    for name in sys.argv[1:]:
        for row in summarize(name):
            if writer is None:
                writer = csv.DictWriter(sys.stdout, fieldnames=row)
                writer.writeheader()
            writer.writerow(row)
