"""Reconcile group, unit and mission events with one known state transition."""
import csv
from pathlib import Path
import sys

from journal import load, one


def compact(state):
    alive, life, _, _, same_group, member, size, live, leader, leader_alive, _ = state
    return "/".join(map(str, (int(alive), life, int(same_group), int(member),
                             size, live, leader, int(leader_alive))))


def summarize(path):
    meta, records, rows, peer = load(path)
    assert all(r.data[-1] == "losses" for r in rows if r.kind == "boot")
    fields = [r for r in records if r[0] == "loss"]
    assert len(fields) == 4 and {(p[2], p[5]) for p in fields} == {
        (m, chief) for m in (peer, 2) for chief in (True, False)}
    for _, pair, owner, ids, index, chief, base in fields:
        assert len(ids) == len(set(ids)) == 3
        group = [r for r in rows if r.pair == pair]
        request, result = (one(group, k) for k in ("request", "result"))
        assert request.machine == result.machine == owner
        assert request.data[0] and request.data[2] and request.data[3]
        for m in (2, peer):
            stream = [r for r in group if r.machine == m]
            attach = one(stream, "attach")
            assert attach.data[:2] == [ids, ids[index]] and min(attach.data[2]) >= 0
            assert attach.seq < one(stream, "detach").seq
            checks = [r for r in stream if r.kind == "check"]
            assert [r.trial for r in checks] == [0, 1, -1]
            start, post, final = [r.data for r in checks]
            assert start[2:4] == [owner == m] * 2
            valid = (start[0] and start[4:8] == [True, True, 3, 3] and (start[8] == index) == chief
                     and start[9] and start[10] == 3 and not final[0] and final[10] == 2)
            events = [r for r in stream if r.kind in ("UnitKilled", "Killed", "EntityKilled")]
            assert all(r.data[1:3] == [True, True] for r in events)
            changes = [r for r in stream if r.kind == "state" and not r.data[0]]
            first_dead = changes[0] if changes else None
            units = [r for r in events if r.kind == "UnitKilled"]
            x = units[0] if units else None
            yield dict(log=Path(path).stem, pair=pair, owner=owner, receiver=m, local=int(m == owner),
                       far=int(base[0] > 6000), leader=int(chief), index=index, valid=int(valid),
                       group=len(units), unit=sum(r.kind == "Killed" for r in events),
                       mission=sum(r.kind == "EntityKilled" for r in events),
                       outside=sum(r.trial != 1 for r in events),
                       order="|".join(r.kind for r in events),
                       in_call=sum(request.seq < r.seq < result.seq for r in units) if m == owner else None,
                       relative_frame=x.frame-request.frame if x and m == owner else None,
                       first_dead_after_event=first_dead.frame-x.frame if first_dead and x else None,
                       types="-".join(x.data[0]) if x else "", before=compact(start),
                       event=compact(x.data[3]) if x else "", immediate=compact(result.data) if m == owner else "",
                       post=compact(post), final=compact(final))


if __name__ == "__main__":
    writer = None
    for name in sys.argv[1:]:
        for row in summarize(name):
            if writer is None:
                writer = csv.DictWriter(sys.stdout, fieldnames=row)
                writer.writeheader()
            writer.writerow(row)
