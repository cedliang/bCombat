"""Pre-contact time fields on distant, still-screened subjects with a positive control."""
import csv
from pathlib import Path
import sys

from journal import load, one


def summarize(path):
    meta, rec, rows, peer = load(path)
    assert all(r.data[-1] == "unknown" for r in rows if r.kind == "boot")
    fields = [e for e in rec if e[0] == "field"]
    times = {e[1]: e[2:] for e in rec if e[0] == "times"}
    assert [e[1] for e in fields] == [1, 2] and {e[2] for e in fields} == {2, peer}
    for _, pair, owner, ids, subjects, offsets, walls in fields:
        assert len(set(ids + subjects + walls)) == 22
        assert set(offsets) == {sign * d for d in [34, 80, 300, 750, 1500] for sign in (-1, 1)}
        for receiver in (2, peer):
            stream = [r for r in rows if r.pair == pair and r.machine == receiver]
            a = one(stream, "attach")
            assert a.data[:3] == [ids, subjects, receiver == owner] and a.data[3] >= 0
            checks = [r for r in stream if r.kind == "check"]
            assert [r.trial for r in checks] == [0, 1, 1, 2, -1]
            assert [r.trial for r in stream if r.kind == "mark"] == [1, 2, -1]
            callbacks = [r for r in stream if r.kind == "KnowsAboutChanged"]
            assert all(r.data[0] and r.data[4] == (receiver == owner) for r in callbacks)
            structures = [r for r in callbacks if r.data[8] >= 0]
            assert all(r.data[6] == "Land_CncWall4_F" and r.data[7] == walls[r.data[8]]
                       and r.data[1] == -1 and not r.data[10] for r in structures)
            callbacks = [r for r in callbacks if r.data[8] < 0]
            assert all(r.trial == 2 and r.data[1] == offsets.index(34)
                       and r.data[7] == subjects[r.data[1]] for r in callbacks)
            assert len([r for r in stream if r.kind == "read"]) == len(checks)*len(offsets)
            for stage, check in enumerate(checks):
                assert check.data[0] == (receiver == owner) and max(check.data[1]) < 0.5
                end = checks[stage+1] if stage < 4 else one(stream, "detach")
                reads = [r for r in stream if r.kind == "read" and check.seq < r.seq < end.seq]
                assert [r.data[0] for r in reads] == list(range(len(offsets)))
                for r, offset in zip(reads, offsets):
                    assert r.data[1] == (receiver == 2) and r.data[2] < 0.5
                    assert len(r.data[3]) == 2
                    open_view = stage >= 3 and offset == 34
                    for i, z in enumerate(r.data[3]):
                        g, u, sight, flag, danger, side, error, zero, about, listed, age, eye, aim, again = z
                        assert (sight >= 0) == flag
                        view = min(eye, aim) >= 0.9 if open_view else max(eye, aim) <= 0.01
                        state = (g and about > 0 and sight > 0 and listed) if open_view else not (g or u or about or listed)
                        yield dict(log=Path(path).stem, pair=pair, owner=owner, receiver=receiver,
                                   group_age=round(r.sim-times[pair][0], 4) if times and receiver == 2 else None,
                                   subject_age=round(r.sim-times[pair][2], 4) if times and receiver == 2 else None,
                                   actor=i, offset=offset, stage=stage, local=int(owner == receiver),
                                   t=round(r.sim-checks[0].sim, 4), exposed=int(open_view), eye=eye, aim=aim,
                                   valid=int(view and state), events=sum(e.trial == 2 for e in callbacks)
                                   if open_view and stage == 3 and i == 0 else None,
                                   wall_events=len(structures) if stage == 0 and i == 0 and offset == 34 else None,
                                   group=int(g), unit=int(u), about=about, listed=int(listed),
                                   sight=sight, nonnegative=int(flag), again=again, danger=danger,
                                   side=side, error=error, zero=int(zero), age=age if age != -999 else None)


if __name__ == "__main__":
    writer = None
    failed = set()
    for name in sys.argv[1:]:
        for row in summarize(name):
            if not row["valid"]:
                failed.add(name)
            if writer is None:
                writer = csv.DictWriter(sys.stdout, fieldnames=row)
                writer.writeheader()
            writer.writerow(row)
    if failed:
        sys.exit(f"Invalid control in {sorted(failed)}")
