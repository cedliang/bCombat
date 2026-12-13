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
    hidden = meta["params"][1] in ("lossHidden", "lossHiddenReverse", "lossCreditHidden")
    down = meta["params"][1] in ("lossDown", "lossDownReverse")
    attribution = meta["params"][1] in ("lossControl", "lossCredit", "lossCreditReverse",
                                      "lossCreditAged", "lossCreditHidden")
    nominated = {r[1]: r[2:] for r in records if r[0] == "nominee"}
    assert len(nominated) == (4 if attribution else 0)
    view = attribution or hidden or meta["params"][1] in ("lossView", "lossViewReverse")
    detail = meta["params"][0] == "detail"
    if view:
        assert detail or meta["params"][0] == "native"
    ages = {r[1]: round(r[3] - r[2], 4) for r in records if r[0] == "age"}
    fields = [r for r in records if r[0] == "loss"]
    assert len(fields) == 4 and {(p[2], p[5]) for p in fields} == {
        (m, chief) for m in (peer, 2) for chief in (True, False)}
    assert [p[1] for p in fields] == [1, 2, 3, 4]
    for _, pair, owner, ids, index, chief, base in fields:
        assert len(ids) == len(set(ids)) == 3
        group = [r for r in rows if r.pair == pair]
        request, result = (one(group, k) for k in ("request", "result"))
        assert request.machine == result.machine == owner
        assert request.trial == result.trial == 1 and request.seq < result.seq
        assert request.frame == result.frame and request.data[10] == 3
        assert request.data[0] and request.data[2] and request.data[3]
        for m in (2, peer):
            stream = [r for r in group if r.machine == m]
            attach = one(stream, "attach")
            assert attach.data[:2] == [ids, ids[index]] and min(attach.data[2]) >= 0
            detach = one(stream, "detach")
            first, count = detach.data
            assert count > 0 and first + count - 1 in (detach.frame, detach.frame - 1)
            trials = [1, 2, -1] if view else [1, -1]
            assert [r.trial for r in stream if r.kind == "mark"] == ([7] if down else []) + trials + ([3] if view else [])
            checks = [r for r in stream if r.kind == "check"]
            assert [r.trial for r in checks] == [0, *trials]
            assert attach.seq < checks[0].seq < checks[1].seq < checks[-1].seq < detach.seq
            start, post, final = checks[0].data, checks[1].data, checks[-1].data
            assert start[2:4] == [owner == m] * 2
            valid = (start[0] and start[4:8] == [True, True, 3, 3] and (start[8] == index) == chief
                     and start[9] and start[10] == 3 and not final[0] and final[10] == 2
                     and start[8] in range(3) and start == attach.data[3])
            identities = [r for r in stream if r.kind == "identity"]
            reports = [r for r in stream if r.kind == "report"]
            samples = [r for r in stream if r.kind == "sourceState"]
            observed_reports = attribution and len(attach.data[2]) == 5
            assert observed_reports or not reports
            if attribution:
                token, given = nominated[pair]
                assert given == (meta["params"][1] != "lossControl") and token not in ids
                assert all(r.data[:3] == [True, m == owner, token] and len(r.data[5]) == 2
                           for r in reports)
                if samples:
                    assert samples[0].trial == 0 and all(len(s.data) == 2 for s in samples)
                    valid &= all(not any(obs[:3]) and obs[3] < 0
                                 for s in samples if s.trial == 0 for obs in s.data)
                assert [r.trial for r in identities] == [0, 1, 2, -1]
                for r in identities:
                    assert r.data[:3] == [token, m == 2, True]
                    assert {z[0] for z in r.data[3]} == set(range(3)) - {index}
                    for obs in r.data[3]:
                        valid &= max(obs[5:7]) <= 0.01
                        if not r.trial:
                            valid &= not any(obs[1:4]) and obs[4] < 0 and not obs[7] and not obs[10]
            else:
                assert not identities and not samples
            paused = one(stream, "downState") if down else None
            while_down = None
            if paused:
                valid &= paused.data[:4] == [True, "INCAPACITATED", m == owner, m == owner]
                valid &= paused.data[4:8] == [True, True, 3, 3] and paused.data[10] == 3
                valid &= paused.trial == 7 and paused.seq < checks[1].seq
                if m == owner:
                    before, after = one(stream, "down"), one(stream, "downResult")
                    assert checks[0].seq < before.seq < after.seq < paused.seq < request.seq
                    valid &= before.data == start and paused.data == request.data
                    if chief:
                        while_down = next((round(r.sim - before.sim, 4) for r in stream
                                           if r.kind == "state" and r.trial == 7
                                           and r.data[9] and r.data[8] != index), None)
            elif m == owner:
                valid &= request.data == start
            events = [r for r in stream if r.kind in ("UnitKilled", "Killed", "EntityKilled")]
            assert all(r.data[1:3] == [True, True] for r in events)
            assert all(r.data[3][2:4] == [m == owner] * 2 for r in events)
            if attribution:
                assert all(len(r.data[7]) == 2 for r in events)
            follow = {r.data[0]: r for r in stream if r.kind == "next"}
            assert len(follow) == sum(r.kind == "next" for r in stream)
            assert set(follow) == {r.seq for r in events}
            assert all(follow[r.seq].frame == r.frame + 1 for r in events)
            states = [r for r in stream if r.kind == "state" and r.seq < checks[-1].seq]
            valid &= states[0].trial == 0 and states[0].data == start
            changes = [r for r in states if not r.data[0]]
            first_dead = changes[0] if changes else None
            bodies = [r for r in stream if r.kind == "body"]
            queues = [r for r in stream if r.kind == "danger"]
            raises = [r for r in stream if r.kind == "raise"]
            views = [r for r in stream if r.kind == "atDanger"]
            opening = None
            if view and m == owner:
                opening = one(stream, "open")
                assert opening.trial == 2
                contact, verify = one(stream, "contact"), one(stream, "verify")
                assert checks[-1].seq < contact.seq < verify.seq < detach.seq
                assert contact.trial == verify.trial == 3
                assert contact.data[:2] == [True, True] and contact.data[2] < 0.5
                assert len(verify.data) == 2 and all(obs[1:4] == [True, detail, detail] for obs in verify.data)
                if not detail:
                    assert not queues and not raises and not views
                assert [r.trial for r in bodies] == [0, 1, 2, -1]
                assert all(r.data[1] and r.data[0] in range(3) for r in queues + raises)
                assert len(queues) == len(views)
                assert all(a.frame == b.frame and a.seq < b.seq for a, b in zip(queues, views))
                for r in bodies:
                    assert {x[0] for x in r.data} == set(range(3)) - {index}
                    for i, obs in enumerate(r.data):
                        valid &= len(obs) == 10 and obs[1:5] == [True, True, detail, detail] and obs[5] < 0.5
                        clear = not hidden if i == 0 else r.trial in (2, -1)
                        valid &= obs[6] >= 0.9 if clear else obs[6] <= 0.01
                        if r.trial == 0:
                            valid &= obs[8] == ""
            else:
                assert not bodies and not queues and not raises and not views
            outside = sum(r.trial not in ([1, 7] if down else [1]) for r in events)
            down_events = [r.kind for r in events if r.trial == 7]
            events = [r for r in events if r.trial == 1]
            units = [r for r in events if r.kind == "UnitKilled"]
            x = units[0] if units else None
            mission = next((r for r in events if r.kind == "EntityKilled"), None)
            obj = next((r for r in events if r.kind == "Killed"), None)
            report = reports[0] if reports else None

            def elapsed(predicate):
                if mission:
                    return next((round(r.sim - mission.sim, 4) for r in states
                                 if r.trial in trials and predicate(r.data)), None)

            left = elapsed(lambda s: not s[5])
            yield dict(log=Path(path).stem, pair=pair, owner=owner, receiver=m, local=int(m == owner),
                       age_at_mark=ages.get(pair), far=int(base[0] > 6000), leader=int(chief), index=index, valid=int(valid),
                       group=len(units), unit=sum(r.kind == "Killed" for r in events),
                       mission=sum(r.kind == "EntityKilled" for r in events),
                       outside=outside, during_down="|".join(down_events),
                       named="|".join(f"{v.kind}/{int(v.data[4] == [token, token])}" for v in events)
                       if attribution else "",
                       knowledge="|".join("/".join(str(obs[1]) for obs in r.data[3]) for r in identities),
                       reports=len(reports) if observed_reports else None,
                       report_frame=report.frame-mission.frame if report and mission else None,
                       report_new=report.data[3] if report else None,
                       report_read="/".join(str(obs[0]) for obs in report.data[5]) if report else "",
                       source_delay=next((round(s.sim - report.sim, 4) for s in samples
                                          if any(obs[0] > 0 for obs in s.data)), None) if report else None,
                       down=compact(paused.data) if paused else "", replaced_while_down=while_down,
                       order="|".join(r.kind for r in events),
                       in_call=sum(request.seq < r.seq < result.seq for r in units) if m == owner else None,
                       relative_frame=x.frame-request.frame if x and m == owner else None,
                       first_dead_after_event=first_dead.frame-x.frame if first_dead and x else None,
                       dead_from_mission=first_dead.frame-mission.frame if first_dead and mission else None,
                       mission_state=compact(mission.data[3]) if mission else "",
                       object_state=compact(obj.data[3]) if obj else "",
                       left=left, ungrouped=elapsed(lambda s: not s[4]),
                       left_from_open=round(left + mission.sim - opening.sim, 4)
                       if opening and left is not None else None,
                       first_member=bodies[0].data[0][0] if bodies else None,
                       cue_frames="|".join(str(r.frame-mission.frame) for r in queues
                                           if r.trial != 3 and any(c[0] == 5 for c in r.data[2]))
                       if mission else "",
                       replacement=elapsed(lambda s: s[9] and s[8] != index)
                       if chief and (not paused or paused.data[8] == index) else None,
                       observed=round(checks[-1].sim-mission.sim, 4) if mission else None,
                       types="-".join(x.data[0]) if x else "", frames=count, before=compact(start),
                       next_frame=compact(follow[x.seq].data[1]) if x else "",
                       event=compact(x.data[3]) if x else "", immediate=compact(result.data) if m == owner else "",
                       post=compact(post), final=compact(final),
                       contact="|".join(f"{r[0]}/{r[4]}/{r[5]}/{r[6]}" for r in verify.data)
                       if view and m == owner else "",
                       causes="|".join(f"{r.trial}/{r.data[0]}/{cause[0]}" for r in queues for cause in r.data[2]),
                       raises="|".join(f"{r.trial}/{r.data[0]}/{r.data[2]}/{int(r.data[3])}" for r in raises),
                       alerts="|".join("/".join(str(x[8]) for x in r.data) for r in bodies))


if __name__ == "__main__":
    writer = None
    failed = set()
    for name in sys.argv[1:]:
        for row in summarize(name):
            if not row["valid"] or row["outside"]:
                failed.add(name)
            if writer is None:
                writer = csv.DictWriter(sys.stdout, fieldnames=row)
                writer.writeheader()
            writer.writerow(row)
    if failed:
        sys.exit(f"Invalid setup or unmarked callbacks in {sorted(failed)}")
