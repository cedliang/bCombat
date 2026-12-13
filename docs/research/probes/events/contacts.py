"""Compare subject-specific group callbacks with the state read on each process."""
import csv
from pathlib import Path
import sys

from journal import load, one


def compact(observer):
    about, group, unit, seen, listed = observer
    bits = "".join("1" if b else "0" for b in (group, unit, seen, listed))
    return f"{about}/{bits}"


def summarize(path):
    meta, records, rows, peer = load(path)
    assert all(r.data[-1] == "knowledge" for r in rows if r.kind == "boot")
    fields = [r for r in records if r[0] == "contact"]
    assert len(fields) == 4 and {(p[2], p[5]) for p in fields} == {
        (m, passive) for m in (peer, 2) for passive in (True, False)}
    for r in rows:
        if r.kind == "KnowsAboutChanged" and r.trial <= 0:
            print(f"{path} extra event {r}", file=sys.stderr)
    for _, pair, owner, ids, subject, passive, lead in fields:
        assert len(set(ids + [subject])) == 3
        for machine in (2, peer):
            stream = [r for r in rows if r.machine == machine and r.pair == pair]
            attach = one(stream, "attach")
            assert attach.data[:3] == [ids, subject, owner == machine]
            assert min(attach.data[3:5]) >= 0 and attach.data[5] == lead
            local = machine == owner
            checks = {r.trial: r for r in stream if r.kind == "check"}
            trials = [1] if passive else list(range(1, 7))
            assert list(checks) == [0, *trials, -1]
            assert len(checks) == sum(r.kind == "check" for r in stream)
            assert attach.seq < checks[0].seq < checks[-1].seq < one(stream, "detach").seq
            assert [r.trial for r in stream if r.kind == "mark"] == [*trials, -1]
            pre = [r.data for r in stream if r.trial == 0 and r.kind == "state"]
            valid = bool(pre) and not any(any(x) for obs in pre + [checks[0].data[2]] for x in obs)
            callbacks = [r for r in stream if r.kind == "KnowsAboutChanged"]
            outside = sum(r.trial not in trials for r in callbacks)
            assert all(r.data[0] == ["GROUP", "OBJECT", "SCALAR", "SCALAR"]
                       and r.data[1] and r.data[5] == local for r in callbacks)
            for n, row in checks.items():
                assert row.data[0] == local
                valid &= len(row.data[3]) == 2 and max(row.data[3]) < 0.5
                a, b = row.data[1]
                assert len(a) == len(b) == 3
                valid &= max(b) <= 0.01
                valid &= min(a) >= 0.9 if passive and n else max(a) <= 0.01
            for n in trials:
                case = [r for r in stream if r.trial == n]
                mark = one(case, "mark")
                request = one(case, "request") if local and not passive else None
                result = one(case, "result") if request else None
                if request:
                    assert request.data[0] == [0.5, 1, 4, 4, 1, -1][n - 1]
                    assert mark.seq < request.seq < result.seq < checks[n].seq
                    assert request.frame == result.frame
                events = [r for r in case if r.kind == "KnowsAboutChanged"]
                hits = [r for r in events if r.data[2]]
                state = [r for r in case if r.kind == "state"]
                end = checks[n].data[2]
                x = hits[0] if hits else None
                t0 = request.sim if request else mark.sim

                def first(predicate):
                    return next((round(r.sim - t0, 4) for r in state if predicate(r.data)), None)

                yield dict(log=Path(path).stem, pair=pair, trial=n, source=owner, receiver=machine,
                           local=int(local), lead=int(lead), sight=int(passive), setup_ok=int(valid),
                           input="open" if passive else [0.5, 1, 4, 4, 1, -1][n - 1],
                           counts=len(hits), unrelated=len(events)-len(hits), outside=outside,
                           in_call=sum(request.seq < r.seq < result.seq for r in hits) if request else None,
                           before=compact(checks[n-1].data[2][0]),
                           first_event=round(x.sim - t0, 4) if x else None,
                           args=",".join(map(str, x.data[3:5])) if x else "",
                           event_actor=compact(x.data[7][0]) if x else "",
                           event_peer=compact(x.data[7][1]) if x else "",
                           immediate=compact(result.data[0]) if result else "",
                           after=compact(end[0]), after_peer=compact(end[1]),
                           final=compact(checks[-1].data[2][0]), final_peer=compact(checks[-1].data[2][1]),
                           t_about=first(lambda a: a[0][0] > 0),
                           t_seen=first(lambda a: a[0][3]),
                           t_list=first(lambda a: a[0][4]),
                           t_peer=first(lambda a: a[1][2]))


if __name__ == "__main__":
    writer = None
    for name in sys.argv[1:]:
        for row in summarize(name):
            if writer is None:
                writer = csv.DictWriter(sys.stdout, fieldnames=row)
                writer.writeheader()
            writer.writerow(row)
