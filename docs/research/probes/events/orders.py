"""Pair each issued command with both observers' command changes and stable reads."""
import csv
from pathlib import Path
import sys

from journal import load, one


def summarize(path):
    meta, records, rows, peer = load(path)
    assert all(r.data[-1] == "commands" for r in rows if r.kind == "boot")
    groups = {p: (owner, ids, first, end) for _, p, owner, ids, first, end in
              (r for r in records if r[0] == "group")}
    orders = [r for r in records if r[0] == "order"]
    assert len(groups) == (3 if meta["params"][1] == "migrate" else 2)
    assert len(orders) == 9 * len(groups)
    assert {(r[1], r[2]) for r in orders} == {(p, t) for p in groups for t in range(1, 10)}
    for r in rows:
        if r.kind == "CommandChanged":
            assert r.pair in groups and r.data[1]
            if r.trial <= 0:
                print(f"{path} extra event {r}", file=sys.stderr)
        if r.kind == "Local":
            print(f"{path} locality {r}", file=sys.stderr)
    for pair, (owner, ids, first, end) in groups.items():
        assert end == owner and len(set(ids)) == 3
        for m in (2, peer):
            mine = [r for r in rows if r.pair == pair and r.machine == m]
            settled = one(mine, "settle")
            assert settled.data[1:3] == [m == owner, ids]
            if first:
                attach = one(mine, "attach").data
                assert attach[:2] == [ids, m == owner] and attach[2] >= 0
    for _, p, t, issuer, member, command, goal, owner in orders:
        assert owner == groups[p][0]
        trial = [r for r in rows if r.pair == p and r.trial == t]
        request, result = (one(trial, k) for k in ("request", "result"))
        assert request.machine == result.machine == issuer
        assert request.data[:3] == [member, command, issuer == owner]
        for m in (owner, next(m for m in (2, peer) if m != owner)):
            local = owner == m
            mine = [r for r in trial if r.machine == m]
            events = [r for r in mine if r.kind == "CommandChanged"]
            snap = one(mine, "check")
            assert all(unit[1] == local for unit in snap.data)
            mark = one(mine, "mark")
            assert all(e.data[3] == local for e in events)
            def text(cmd):
                return cmd or "(empty)"
            yield dict(log=Path(path).stem, mode=meta["params"][0], pair=p, trial=t,
                       owner=owner, receiver=m, local=int(local), issuer=issuer, member=member,
                       command=command, first=int(groups[p][2]),
                       before=text(request.data[3][member][0]), immediate=text(result.data[member][0]),
                       n=len(events), during=sum(request.seq < e.seq < result.seq for e in events if m == issuer),
                       labels="|".join(e.data[2] for e in events),
                       types="|".join("-".join(e.data[0]) for e in events),
                       read="|".join(text(e.data[4][member][0]) for e in events),
                       other="|".join(text(e.data[4][3-member][0]) for e in events),
                       relative_frames="|".join(str(e.frame - request.frame) for e in events if m == issuer),
                       final=text(snap.data[member][0]), final_other=text(snap.data[3-member][0]),
                       plan=snap.data[member][3],
                       match=int(snap.data[member][4][:2] == goal[:2]) if command == "move" else None,
                       elapsed=snap.sim - mark.sim)


if __name__ == "__main__":
    writer = None
    for name in sys.argv[1:]:
        for row in summarize(name):
            if writer is None:
                writer = csv.DictWriter(sys.stdout, fieldnames=row)
                writer.writeheader()
            writer.writerow(row)
