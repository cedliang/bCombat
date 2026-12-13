"""Count per-entity notifications only after independent confirmation at origin."""
import csv
from pathlib import Path
import sys

from journal import load, one


def compact(state):
    return "".join("1" if flag else "0" for flag in state[:5]) + "/" + state[5]


def summarize(path):
    meta, records, rows, peer = load(path)
    mode, case, *_ = meta["params"]
    assert all(r.data[-1] == "effect" for r in rows if r.kind == "boot")
    fields = [r for r in records if r[0] == "effect"]
    sites = [False] if case == "effectPilot" else [False, True]
    assert len(fields) == 2*len(sites) and {(p[2], p[5]) for p in fields} == {
        (m, site) for m in (peer, 2) for site in sites}
    for _, pair, source, ids, owners, far, protected, centre in fields:
        assert owners == [2, peer, source] and len(set(ids)) == 3
        group = [r for r in rows if r.pair == pair]
        request, result = (one(group, k) for k in ("request", "result"))
        assert request.machine == result.machine == source
        assert request.seq < result.seq
        origins = [r for r in group if r.kind == "Explode"]
        valid = (len(origins) == 1 and origins[0].machine == source and origins[0].trial == 1
                 and all(origins[0].data[1:]) and request.seq < origins[0].seq)
        for m in (2, peer):
            stream = [r for r in group if r.machine == m]
            attach = one(stream, "attach")
            assert attach.data[0] == ids and min(attach.data[1]) >= 0 and len(attach.data[1]) == 6
            assert attach.seq < one(stream, "detach").seq
            checks = [r for r in stream if r.kind == "check"]
            assert [r.trial for r in checks] == [0, 1, -1]
            for ranges in (request.data[1], attach.data[2]):
                valid &= all(abs(distance - expected) < 0.5 for distance, expected in zip(ranges, [4, 4, 180]))
            for i, owner in enumerate(owners):
                state = checks[0].data[i]
                valid &= state[0] == (owner == m) and state[1] and not state[3]
                if m == owner:
                    valid &= state[2] != protected
        for m in (2, peer):
            stream = [r for r in group if r.machine == m]
            checks = [r for r in stream if r.kind == "check"]
            all_events = [r for r in stream if r.kind in ("AmmoExplodedNear", "Explosion")]
            assert all(r.data[0] in range(3) for r in all_events)
            for i, owner in enumerate(owners):
                events = [r for r in all_events if r.data[0] == i]
                near = [r for r in events if r.kind == "AmmoExplodedNear"]
                x = near[0] if near else None
                yield dict(log=Path(path).stem, pair=pair, mode=mode, far=int(far), source=source,
                           owner=owner, receiver=m, local=int(m == owner), origin=int(m == source),
                           control=int(i == 2), protected=int(protected), valid=int(valid),
                           confirmed=len(origins), n=len(near), other=len(events)-len(near),
                           late=sum(r.trial != 1 for r in events), labels="|".join(r.kind for r in events),
                           types="-".join(x.data[1]) if x else "", matched=int(x.data[5]) if x else None,
                           relative_frame=x.frame-origins[0].frame if x and m == source and origins else None,
                           before=compact(checks[0].data[i]), during=compact(x.data[2]) if x else "",
                           post=compact(checks[1].data[i]), final=compact(checks[2].data[i]))


if __name__ == "__main__":
    writer = None
    for name in sys.argv[1:]:
        for row in summarize(name):
            if writer is None:
                writer = csv.DictWriter(sys.stdout, fieldnames=row)
                writer.writeheader()
            writer.writerow(row)
