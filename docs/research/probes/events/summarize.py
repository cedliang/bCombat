"""One row per origin-confirmed or attempted simulation event, retaining invalid trials."""
import csv
from pathlib import Path
import sys

from journal import load, one

EVENTS = ("Fired", "FiredMan", "relay")


def summarize(path):
    meta, records, rows, peer = load(path)
    mode, case, window, cycles, _ = meta["params"]
    assert all(r.data[-1] == "notifications" for r in rows if r.kind == "boot")
    pairs = [r for r in records if r[0] == "pair"]
    stimuli = {(r[1], r[2]): r[3:] for r in records if r[0] == "stimulus"}
    assert len(pairs) == (8 if case in ("grid", "reverse", "relocated") else 2)
    assert len(stimuli) == len(pairs) * cycles
    assert {p[1] for p in pairs} == set(range(1, len(pairs) + 1))
    for _, pair, sid, lid, src, dst, sep, far, start in pairs:
        assert {src, dst} == {2, peer}
        stream = [r for r in rows if r.pair == pair]
        idle = [r for r in stream if r.kind in EVENTS and r.trial <= 0]
        anchors = []
        camera_xy = []
        for machine in (src, dst):
            mine = [r for r in stream if r.machine == machine]
            attach = one(mine, "attach")
            ident = [sid, lid, machine == src, machine == dst]
            assert attach.data[:4] == one(mine, "detach").data == ident
            assert {name for name, token in attach.data[4] if token >= 0} == {"Fired", "FiredMan"}
            assert (attach.data[5] >= 0) == (mode != "native")
            assert abs(attach.data[6] - sep) < 2
            anchors.append(attach.data[7])
            slot = [7050, 5200] if case == "relocated" else [1000, 1000]
            assert attach.data[10][:2] == slot
            camera_xy.append(attach.data[11][:2] if len(attach.data) > 11 else [])
            assert [r.trial for r in mine if r.kind == "mark"] == list(range(1, cycles + 1)) + [-1]
            assert {r.trial for r in mine if r.kind == "check"} == set(range(-1, cycles + 1))
            for r in mine:
                if r.kind == "check":
                    assert r.data[:4] == [machine == src, machine == dst, sid, lid]
                    assert abs(r.data[4] - sep) < 2
                if r.kind in EVENTS:
                    assert r.data[:3] == [sid, machine == src, machine == dst]
        before = one([r for r in stream if r.trial == 0 and r.machine == dst], "check").data
        total = {m: one([r for r in stream if r.trial == -1 and r.machine == m], "check") for m in (src, dst)}
        origin_count = one([r for r in stream if r.trial == 0 and r.machine == src], "check").data[6]
        clean = origin_count - total[src].data[6] == cycles
        for trial in range(1, cycles + 1):
            delta, source, dest = stimuli[pair, trial]
            assert (source, dest) == (src, dst)
            trial_rows = [r for r in stream if r.trial == trial]
            request, result = (one(trial_rows, k) for k in ("request", "result"))
            assert request.machine == result.machine == src and result.data[4]
            assert request.data == result.data[:2] and result.data[0] == sid
            assert result.data[1] - result.data[2] == delta
            later = {}
            detail = {}
            for machine, label in ((src, "local"), (dst, "remote")):
                events = [r for r in trial_rows if r.machine == machine]
                later[machine] = one(events, "check").data
                native = [r for r in events if r.kind in EVENTS[:2]]
                fired = [r for r in native if r.kind == "Fired"]
                man = [r for r in native if r.kind == "FiredMan"]
                relay = [r for r in events if r.kind == "relay"]
                match = (len(fired) == len(man) == 1 and fired[0].data[4] == man[0].data[4] >= 0)
                detail.update({
                    label + "_fired": len(fired), label + "_man": len(man),
                    label + "_relay": len(relay), label + "_same_object": int(match),
                    label + "_paired_frame": int(match and fired[0].frame == man[0].frame),
                    label + "_object_local": sum(r.data[5] for r in native),
                    label + "_order": " ".join(r.kind for r in events if r.kind in EVENTS),
                    label + "_count": later[machine][6],
                    label + "_detail": later[machine][8][2] if mode != "native" else None,
                })
            listener = later[dst]
            yield dict(log=Path(path).stem, mode=mode, case=case, pair=pair, trial=trial,
                       source=src, receiver=dst, origin="server" if src == 2 else "HC",
                       source_to_slot=anchors[0], remote_to_slot=anchors[1], far=int(far),
                       receiver_camera=camera_xy[1], separation=sep, attempts=result.data[3], delta=delta,
                       valid=int(clean and delta == 1 and not idle and later[src][6] == result.data[2]),
                       replica_agrees=int(later[dst][6] == result.data[2]),
                       end_replica_agrees=int(total[src].data[6] == total[dst].data[6]),
                       unexpected=len(idle), before=before[7], after=listener[7],
                       alerted=int(listener[8][5]) if listener[8] else None,
                       alert_source=listener[8][6] if listener[8] else None, **detail)


if __name__ == "__main__":
    writer = None
    for name in sys.argv[1:]:
        for row in summarize(name):
            if writer is None:
                writer = csv.DictWriter(sys.stdout, fieldnames=row)
                writer.writeheader()
            writer.writerow(row)
