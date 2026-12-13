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
    scene = meta["params"][1]
    follow_up = scene.startswith("contactsFollow")
    neutral = scene.startswith("contactsNeutral")
    subject_owner = peer if scene.startswith("contactsHC") else 2
    target_class = "C_man_1" if neutral else "O_Soldier_F"
    blocks = {r[1]: r[2] for r in records if r[0] == "split"}
    if scene.startswith("contactsSplit"):
        assert len(fields) == len(blocks) == 4 and all(p[5] for p in fields)
        assert {(p[2], blocks[p[1]]) for p in fields} == {(m, b) for m in (peer, 2) for b in (peer, 2)}
    else:
        scripted = {"contactsExpiry", "contactsDecay", "contactsLate", "contactsWait",
                    "contactsRepeat", "contactsReset", "contactsResetReverse",
                    "contactsNeutralForget", "contactsNeutralWait"}
        flags = [False] if scene in scripted else [False, True]
        assert not blocks and len(fields) == 2 * len(flags)
        assert {(p[2], p[5]) for p in fields} == {(m, passive) for m in (peer, 2) for passive in flags}
    assert [p[1] for p in fields] == list(range(1, len(fields) + 1))
    for r in rows:
        if r.kind == "KnowsAboutChanged" and r.trial <= 0:
            print(f"{path} extra event {r}", file=sys.stderr)
    for _, pair, owner, ids, subject, passive, lead in fields:
        assert len(set(ids + [subject])) == 3
        if follow_up:
            actions = ["peer" if passive else 4, "open"]
        elif scene.startswith("contactsReset"):
            actions = [0.5, 1, -1, 1, -1, 0.5, 1, 4, -1, 4, -1, 1, 4]
        elif scene in ("contactsDecay", "contactsLate"):
            actions = [0.5, 1, 1, 4, -1, 1, 4, -1]
        elif scene in ("contactsRepeat", "contactsWait"):
            actions = [0.5, "wait" if scene == "contactsWait" else 0.5, 0.5, 4, -1, 1, 4, -1]
        elif scene == "contactsNeutralForget":
            actions = [-1, 4, -1]
        elif scene == "contactsNeutralWait":
            actions = ["wait", -1, 4]
        else:
            actions = ["open"] if passive else [0.5, 1, 4, 4, 1, -1]
        for machine in (2, peer):
            stream = [r for r in rows if r.machine == machine and r.pair == pair]
            attach = one(stream, "attach")
            assert attach.data[:3] == [ids, subject, owner == machine]
            assert min(attach.data[3:5]) >= 0 and attach.data[5] == lead
            if subject_owner == peer and machine == peer:
                place = one(stream, "subject")
                assert place.data[:3] == [subject, True, True] and place.data[3] < 0.5
                assert place.seq < attach.seq
            if len(attach.data) > 6 or neutral or subject_owner == peer:
                assert attach.data[6] == target_class and attach.data[9] == (machine == subject_owner)
                assert attach.data[7] == ("CIV" if neutral else "EAST")
                assert (attach.data[8] >= 0.6) == neutral
            local = machine == owner
            checks = {r.trial: r for r in stream if r.kind == "check"}
            lists = {r.trial: r.data for r in stream if r.kind == "lists"}
            side = {r.trial: r.data for r in stream if r.kind == "affiliation"}
            trials = range(1, len(actions) + 1)
            assert list(checks) == [0, *trials, -1]
            if neutral:
                assert list(lists) == list(checks) and all(len(x) == 2 for x in lists.values())
                if side or scene != "contactsNeutral":
                    assert list(side) == list(checks) and all(x[:2] == ["CIV", 1] for x in side.values())
            assert len(checks) == sum(r.kind == "check" for r in stream)
            assert attach.seq < checks[0].seq < checks[-1].seq < one(stream, "detach").seq
            assert [r.trial for r in stream if r.kind == "mark"] == [*trials, -1]
            pre = [r.data for r in stream if r.trial == 0 and r.kind == "state"]
            valid = bool(pre) and not any(any(x) for obs in pre + [checks[0].data[2]] for x in obs)
            callbacks = [r for r in stream if r.kind == "KnowsAboutChanged"]
            outside = sum(r.trial not in trials for r in callbacks)
            assert all(r.data[0] == ["GROUP", "OBJECT", "SCALAR", "SCALAR"]
                       and r.data[1] and r.data[5] == local for r in callbacks)
            assert all(r.data[6] == target_class for r in callbacks if r.data[2])

            def opened(n):
                if follow_up:
                    return n in (2, -1), passive and n != 0
                return passive and blocks.get(pair) != machine and n != 0, False

            def correct_view(views, n):
                assert len(views) == 2 and all(len(v) == 3 for v in views)
                return all(min(v) >= 0.9 if visible else max(v) <= 0.01
                           for v, visible in zip(views, opened(n)))

            later = {r.data[0]: r for r in stream if r.kind == "next"}
            assert len(later) == sum(r.kind == "next" for r in stream)
            inspections = [r for r in stream if r.kind == "inspect"]
            if inspections:
                assert [r.trial for r in inspections] == [0, *trials, -1]
                assert all(r.seq < checks[r.trial].seq for r in inspections)
            if scene == "contactsSplitQuiet":
                idle = one(stream, "idle")
                assert len(inspections) == 3 and idle.seq < inspections[1].seq
                assert all(q.data[0] == idle.data[0] for q in inspections[1:])
                assert all(len(r.data) == 7 for r in callbacks)
                valid &= all(idle.seq < r.seq < inspections[1].seq for r in callbacks)
                assert not any(r.trial and r.kind == "state" for r in stream)
            enhanced = [r for r in callbacks if len(r.data) > 8]
            assert set(later) == {r.seq for r in enhanced}
            for r in enhanced:
                follow = later[r.seq]
                assert follow.frame > r.frame and follow.seq > r.seq
                valid &= correct_view(r.data[8], r.trial) and correct_view(follow.data[2], follow.trial)
            for n, row in checks.items():
                assert row.data[0] == local
                valid &= len(row.data[3]) == 2 and max(row.data[3]) < 0.5
                if len(row.data) > 4 or subject_owner == peer:
                    valid &= row.data[4] == (machine == subject_owner) and row.data[5] < 0.5
                valid &= correct_view(row.data[1], n)
            origin = next((r.sim for r in stream if r.kind == "request"), None)
            for n, action in enumerate(actions, 1):
                case = [r for r in stream if r.trial == n]
                mark = one(case, "mark")
                assert checks[n-1].seq < mark.seq < checks[n].seq
                request = one(case, "request") if local and isinstance(action, (int, float)) else None
                result = one(case, "result") if request else None
                if request:
                    assert request.data[0] == action
                    assert mark.seq < request.seq < result.seq < checks[n].seq
                    assert request.frame == result.frame
                else:
                    assert not any(r.kind in {"request", "result"} for r in case)
                events = [r for r in case if r.kind == "KnowsAboutChanged"]
                hits = [r for r in events if r.data[2]]
                state = [r for r in case if r.kind == "state"]
                end = checks[n].data[2]
                x = hits[0] if hits else None
                y = later.get(x.seq) if x else None
                t0 = request.sim if request else mark.sim

                def first(predicate):
                    return next((round(r.sim - t0, 4) for r in state if predicate(r.data)), None)

                yield dict(log=Path(path).stem, pair=pair, trial=n, source=owner, receiver=machine,
                           subject_owner=subject_owner,
                           local=int(local), lead=int(lead), sight=int(passive), setup_ok=int(valid),
                           exposed=int(opened(n)[0]), owner_view=int(action == "open" and blocks.get(pair) != owner),
                           input=action, wait=round(checks[n].sim - t0, 4),
                           from_first=round(t0 - origin, 4) if origin is not None else None,
                           max_gap=inspections[-1].data[1] if inspections else None,
                           counts=len(hits), unrelated=len(events)-len(hits), outside=outside,
                           in_call=sum(request.seq < r.seq < result.seq for r in hits) if request else None,
                           before=compact(checks[n-1].data[2][0]),
                           before_peer=compact(checks[n-1].data[2][1]),
                           first_event=round(x.sim - t0, 4) if x else None,
                           args=",".join(map(str, x.data[3:5])) if x else "",
                           event_actor=compact(x.data[7][0]) if x and len(x.data) > 7 else "",
                           event_peer=compact(x.data[7][1]) if x and len(x.data) > 7 else "",
                           next_frames=y.frame-x.frame if y else None,
                           next_actor=compact(y.data[1][0]) if y else "",
                           next_peer=compact(y.data[1][1]) if y else "",
                           immediate=compact(result.data[0]) if result else "",
                           after=compact(end[0]), after_peer=compact(end[1]),
                           all_targets="".join(str(int(x)) for x in lists.get(n, [])),
                           reported_side="/".join(side[n][2]) if side else "",
                           final=compact(checks[-1].data[2][0]), final_peer=compact(checks[-1].data[2][1]),
                           t_about=first(lambda a: a[0][0] > 0),
                           t_zero=first(lambda a: a[0][0] == 0),
                           t_seen=first(lambda a: a[0][3]),
                           t_list=first(lambda a: a[0][4]),
                           t_peer=first(lambda a: a[1][2]))


if __name__ == "__main__":
    writer = None
    failed = set()
    for name in sys.argv[1:]:
        for row in summarize(name):
            if not row["setup_ok"] or row["outside"] or row["unrelated"]:
                failed.add(name)
            if writer is None:
                writer = csv.DictWriter(sys.stdout, fieldnames=row)
                writer.writeheader()
            writer.writerow(row)
    if failed:
        sys.exit(f"Invalid controls, unrelated or unmarked callbacks in {sorted(failed)}")
