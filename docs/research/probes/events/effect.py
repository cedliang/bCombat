"""Count per-entity notifications only after independent confirmation at origin."""
import csv
from math import dist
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
    track = case.startswith("effectTrack")
    assigned = case.startswith("effectTrackEarlyParent")
    control = case in ("effectContact", "effectContactAll")
    natural = (control or assigned or case.startswith("effectNatural")
               or (track and "Natural" in case) or case == "effectAllNatural")
    both = case in ("effectAll", "effectAllNatural", "effectContactAll")
    delayed = track or natural or case.startswith("effectWait")
    slot = [7050, 5200] if case == "effectNaturalRelocated" else [1000, 1000]
    for m in (2, peer):
        boot = one([r for r in rows if r.machine == m], "boot")
        assert dist(boot.data[7][:2], slot) < 0.5
        if m == peer:
            assert dist(boot.data[6][:2], slot) < 0.5
    sites = [False] if case == "effectPilot" else [False, True]
    assert len(fields) == 2*len(sites) and {(p[2], p[5]) for p in fields} == {
        (m, site) for m in (peer, 2) for site in sites}
    assert [r[1] for r in fields] == list(range(1, len(fields) + 1))
    for _, pair, source, ids, owners, far, protected, centre in fields:
        assert protected == (case not in ("effectDefault", "effectNaturalDefault"))
        assert owners == [2, peer, source] and len(set(ids)) == 3
        group = [r for r in rows if r.pair == pair]
        creation, request, result = (one(group, k) for k in ("creation", "request", "result"))
        assert creation.machine == source and creation.seq < request.seq and creation.trial == 1
        assert creation.data[0] >= 0 and creation.data[2]
        assert (creation.data[3:4] or [False]) == [natural]
        if assigned:
            assert creation.data[4] == [2, 2]
        assert request.frame == result.frame
        assert request.machine == result.machine == source
        assert request.trial == result.trial == 1 and request.seq < result.seq
        origins = [r for r in group if r.kind == "Explode"]
        valid = (len(origins) == 1 and origins[0].machine == source and origins[0].trial == 1
                 and all(origins[0].data[1:4]) and origins[0].data[4] < 0.5 and request.seq < origins[0].seq)
        for m in (2, peer):
            stream = [r for r in group if r.machine == m]
            attach = one(stream, "attach")
            assert attach.data[0] == ids and min(attach.data[1]) >= 0 and len(attach.data[1]) == 6
            assert max(attach.data[3]) < 0.5 and max(one(stream, "positions").data) < 0.5
            assert [r.trial for r in stream if r.kind == "mark"] == ([1, -1, 3] if control else [1, -1])
            checks = [r for r in stream if r.kind == "check"]
            assert [r.trial for r in checks] == [0, 1, -1]
            assert attach.seq < checks[0].seq < checks[1].seq < checks[2].seq < one(stream, "detach").seq
            if control:
                contact = one(stream, "contact")
                verify = one(stream, "verify")
                assert mode == "detail" and contact.trial == verify.trial == 3
                assert checks[-1].seq < contact.seq < verify.seq < one(stream, "detach").seq
                assert contact.data[1] == (m == 2) and contact.data[2] < 0.5
                assert {r.data[0] for r in group if r.kind == "contact"} == {contact.data[0]}
                for i, member in enumerate(verify.data):
                    assert member[:2] == [owners[i] == m, True]
                    if member[0]:
                        valid &= member[2] > 0 and member[3] > 0 and member[4] >= 0.9
            if mode != "native":
                key, hearing, detail, gates = one(stream, "gates").data
                assert key >= 0 and hearing and len(gates) == 3
                for i, gate in enumerate(gates):
                    assert gate[0] == (owners[i] == m)
                    if gate[0] and mode == "detail":
                        valid &= detail == -1 and gate[1] and gate[2]
            if track:
                hooked = one(stream, "track")
                assert min(hooked.data[:2]) >= 0 and hooked.data[2:] == [m == source] * 2
                assert hooked.trial == 1 and hooked.seq < one(stream, "observe").seq
                if case.startswith("effectTrackEarly"):
                    assert hooked.frame == one(stream, "created").frame
            if delayed:
                # Any inference conditional on replication needs a positive
                # reading before the command or passive observation window.
                valid &= one(stream, "observe").data == [[True, m == source]]
            for ranges in (request.data[1], attach.data[2]):
                assert len(ranges) == 3
                valid &= all(abs(distance - expected) < 0.5 for distance, expected in zip(ranges, [4, 4, 180]))
            for i, owner in enumerate(owners):
                state = checks[0].data[i]
                valid &= state[0] == (owner == m) and state[1] and not state[3]
                valid &= all(r.data[i][0] == (owner == m) for r in checks)
                if m == owner or both:
                    valid &= state[2] != protected
        for m in (2, peer):
            stream = [r for r in group if r.machine == m]
            checks = [r for r in stream if r.kind == "check"]
            all_events = [r for r in stream if r.kind in ("AmmoExplodedNear", "Explosion")]
            assert all(r.data[0] in range(3) and r.data[2][0] == (owners[r.data[0]] == m)
                       for r in all_events)
            queues = [r for r in stream if r.kind == "danger"]
            raises = [r for r in stream if r.kind == "raise"]
            triggers = [r for r in stream if r.kind == "trigger"]
            assert all(r.data[1] and owners[r.data[0]] == m for r in queues + raises + triggers)
            relays = [r for r in stream if r.kind == "relay"]
            tokens = [r for r in stream if r.kind == "created"]
            echoes = [r for r in stream if r.kind == "echo"]
            deleted = [r for r in stream if r.kind == "deleted"]
            assert all(r.trial == 1 for r in tokens + relays + echoes + deleted)
            assert track or not (echoes or deleted)
            assert all(r.data[0] and r.data[1] == (m == source) for r in echoes + deleted)
            remaining = [r for r in stream if r.kind == "remaining"]
            if remaining:
                assert [r.trial for r in remaining] == [1, -1]
            obs = one(stream, "observe") if delayed else None
            assert len(tokens) <= 1 and all(r.data[0] == 0 and r.data[2] < 0.5 for r in tokens)
            assert not delayed or tokens and tokens[0].seq < obs.seq
            parent_reads = [r for r in stream if r.kind == "parents"]
            extra = [r for r in stream if r.kind == "extra"]
            addon = [r for r in stream if r.kind == "addon"]
            observed = [r for r in stream if r.kind in ("hit", "pass")]
            if extra:
                assert len(extra) == 1 and len(extra[0].data) == 6 and min(extra[0].data) >= 0
                assert [r.trial for r in addon] == [0, 1, -1]
                assert all(r.data[0] in range(3) and r.data[1] == (owners[r.data[0]] == m) for r in observed)
            else:
                assert not addon and not observed
            if assigned and m == source:
                assert one(stream, "parents").data == [[2, 2]]
            if obs and m == source:
                assert creation.seq < obs.seq < request.seq
            for i, owner in enumerate(owners):
                events = [r for r in all_events if r.data[0] == i]
                near = [r for r in events if r.kind == "AmmoExplodedNear"]
                x = near[0] if near else None
                hits = [r for r in observed if r.kind == "hit" and r.data[0] == i]
                passes = [r for r in observed if r.kind == "pass" and r.data[0] == i]
                yield dict(log=Path(path).stem, pair=pair, mode=mode, far=int(far), source=source,
                           owner=owner, receiver=m, index=i, local=int(m == owner), origin=int(m == source),
                           control=int(i == 2), protected=int(protected), valid=int(valid),
                           bus=len(relays) if i == 0 and mode != "native" else None,
                           slot_distance=round(dist(centre[:2], slot), 2),
                           created=len(tokens) if i == 0 else None,
                           created_local=int(tokens[0].data[1]) if i == 0 and tokens else None,
                           automatic=int(natural),
                           remaining="|".join(str(sum(r.data)) for r in remaining) if i == 0 else "",
                           echoes=len(echoes) if i == 0 and track else None,
                           deleted=len(deleted) if i == 0 and track else None,
                           ready=sum(v[0] for v in obs.data) if obs and i == 0 else None,
                           waited=round(request.sim - creation.sim, 4) if i == 0 and m == source else None,
                           confirmed=len(origins), n=len(near), other=len(events)-len(near),
                           hit=len(hits) if extra else None, passes=len(passes) if extra else None,
                           last_hit="|".join(str(r.data[i][0]) for r in addon),
                           penalty="|".join(str(int(r.data[i][1])) for r in addon),
                           late=sum(r.trial != 1 for r in events), labels="|".join(r.kind for r in events),
                           types="-".join(x.data[1]) if x else "",
                           matched=int(x.data[5]) if x and m == source else None,
                           creation_id=x.data[8] if x else None,
                           parents="/".join(map(str, x.data[9])) if x and len(x.data) > 9 else "",
                           before_parents="/".join(map(str, parent_reads[0].data[0]))
                           if i == 0 and parent_reads and parent_reads[0].data else "",
                           live=int(x.data[3]) if x else None, token_local=int(x.data[4]) if x else None,
                           class_ok=int(x.data[7]) if x else None,
                           origin_window=round(checks[-1].sim - origins[0].sim, 4)
                           if i == 0 and m == source and origins else None,
                           causes="|".join(f"{r.trial}/{q[0]}" for r in queues if r.data[0] == i for q in r.data[2]),
                           raises="|".join(f"{r.trial}/{r.data[2]}/{int(r.data[3])}" for r in raises if r.data[0] == i),
                           triggers="|".join(f"{r.trial}/{r.data[2]}/{int(r.data[3])}/{int(r.data[4])}"
                                             for r in triggers if r.data[0] == i),
                           relative_frame=x.frame-origins[0].frame if x and m == source and origins else None,
                           before=compact(checks[0].data[i]), during=compact(x.data[2]) if x else "",
                           post=compact(checks[1].data[i]), final=compact(checks[2].data[i]))


if __name__ == "__main__":
    writer = None
    failed = set()
    for name in sys.argv[1:]:
        for row in summarize(name):
            if not row["valid"] or row["late"]:
                failed.add(name)
            if writer is None:
                writer = csv.DictWriter(sys.stdout, fieldnames=row)
                writer.writeheader()
            writer.writerow(row)
    if failed:
        sys.exit(f"Invalid controls or unmarked events in {sorted(failed)}")
