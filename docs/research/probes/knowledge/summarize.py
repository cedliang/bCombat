"""One CSV row per observer per field, times in mission seconds. See engine_knowledge.md."""
import csv
from collections import defaultdict
from math import dist
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from records import read


def xy(a, b):
    return dist(a[:2], b[:2])


def summary(path):
    meta, rows = read(path)
    group = defaultdict(list)
    times, roles, truth, checks = {}, {}, {}, {}
    for kind, trial, field, *data in rows[1:]:
        k = trial, field
        if kind == "roles":
            roles[k] = data
        elif kind in ["cue", "close", "step"]:
            times[k, kind] = data[0]
        elif kind == "checks":
            checks[trial] = field
        elif kind == "truth":
            truth[k, data[1]] = data[2]
        elif kind == "sample":
            phase, t, who, view, raw, about, hide, wrapped, listed, *_ = data
            group[k, who].append((phase, t, raw, about, hide, wrapped, listed))

    mode, case, _, cycles, _ = meta["params"]
    assert len(roles) == cycles * (1 if case == "pilot" else 4)
    assert len(group) == 3 * len(roles)
    for k, (boost, shift, observers, owner) in sorted(roles.items()):
        trial, field = k
        cue, close, step = (times[k, p] for p in ("cue", "close", "step"))
        assert observers[0][1] == observers[1][1] != observers[2][1]
        assert all(o[0] == owner == 2 for o in observers)
        assert all(o[5] == (mode in ["normal", "noReveal"]) for o in observers)
        for who, role in enumerate(["source", "peer", "control"]):
            seq = group[k, who]
            assert len(seq) == checks[trial] and seq[-1][0] == "end"
            first, last = seq[0], seq[-1]
            displacement = xy(truth[k, first[1]], truth[k, last[1]])
            assert abs(displacement - abs(shift)) < 0.1
            known = [s for s in seq if any(s[2][:2])]
            personal = [s for s in seq if s[2][2] >= 0]
            danger = [s for s in seq if s[2][3] >= 0]
            both = [s for s in seq if s[2][1]]
            after = [s for s in known if s[1] >= step and s[0] != "closed"]
            before = [s for s in known if s[0] == "closed"]
            ref = before[-1] if before else None
            loss = [s for s in seq if known and s[1] > known[-1][1]]
            # Don't let an unknown position pollute the drift or stale-fix calculation.
            def drift(index):
                return max((xy(s[index], ref[index]) for s in after), default=None) if ref else None

            def first_time(subset):
                return subset[0][1] - cue if subset else None

            if mode != "native":
                for _, t, raw, _, _, wrap, _ in seq:
                    assert wrap[0] == any(raw[:2]) and wrap[3] == raw[6]
                    stamp = max(raw[2], raw[3] if raw[3] > 0 else raw[2])
                    age = max(0, t - stamp) if stamp >= 0 else -1
                    assert abs(age - wrap[1]) < 0.004
                    assert wrap[2] == (raw[5] if wrap[0] else 1000)
            positions = [s[2][6] for s in after]
            yield dict(
                log=Path(path).stem, mode=mode, case=case, trial=trial, field=field,
                role=role, leader=int(observers[who][2]), boost=boost, shift=shift,
                pre_nonzero=int(first[2][6] != [0, 0, 0]), pre_hide_zero=int(first[4] == [0, 0, 0]),
                group=first_time(known), unit=first_time(both), seen=first_time(personal),
                danger=first_time(danger), first_list=first_time([s for s in seq if s[6]]),
                flags="".join(str(int(b)) for b in known[0][2][:2]) if known else "",
                last_seen_from_close=max((s[2][2] - close for s in personal), default=None),
                pre_step_about=ref[3] if ref else None, pre_step_error=ref[2][5] if ref else None,
                pre_step_age=ref[5][1] if ref and ref[5] else None,
                pre_step_offset=xy(ref[2][6], truth[k, ref[1]]) if ref else None,
                max_raw_xy_drift=max((xy(p, ref[2][6]) for p in positions), default=None) if ref else None,
                max_hide_xy_drift=drift(4),
                min_offset=min((xy(s[2][6], truth[k, s[1]]) for s in after), default=None),
                max_error=max((s[2][5] for s in after), default=None),
                last_known_after_close=known[-1][1] - close if known else None,
                gone_after_close=loss[0][1] - close if loss else None,
                last_list_after_close=max((s[1] - close for s in seq if s[6]), default=None),
                end_known=int(any(last[2][:2])), end_about=last[3],
                end_seen=int(last[2][2] >= 0), end_hide_zero=int(last[4] == [0, 0, 0]),
                end_error=last[2][5], end_wrap_age=last[5][1] if last[5] else None,
                retained_sight=int(bool(personal and loss and loss[0][2][2] >= 0)),
            )


if __name__ == "__main__":
    writer = None
    for name in sys.argv[1:]:
        for item in summary(name):
            if writer is None:
                writer = csv.DictWriter(sys.stdout, fieldnames=item)
                writer.writeheader()
            writer.writerow({key: round(x, 4) if isinstance(x, float) else x for key, x in item.items()})
