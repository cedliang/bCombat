"""Join two complete journals without assuming a shared clock."""
from collections import namedtuple
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from records import read

Row = namedtuple("Row", "marker machine seq pair trial kind sim frame uptime data")


def load(path):
    meta, records = read(path)
    mode, case, window, cycles, hc = meta["params"]
    assert meta["topic"] == "events" and hc
    rows = [Row(*r) for r in records if r[0] == "row"]
    ends = {r[1]: r[2] for r in records if r[0] == "end"}
    assert len(ends) == 2 and 2 in ends and set(ends) == {r.machine for r in rows}
    peer = max(ends)
    assert peer > 2
    acks = [r for r in records if r[0] == "ack"]
    assert [r[1] for r in acks] == list(range(1, len(acks) + 1))
    assert all(r[2] == peer and r[6] >= r[4] for r in acks)
    for machine, n in ends.items():
        stream = [r for r in rows if r.machine == machine]
        assert [r.seq for r in stream] == list(range(1, n + 1))
        assert all(a.frame <= b.frame and a.sim <= b.sim for a, b in zip(stream, stream[1:]))
        boot = stream[0]
        assert boot.kind == "boot" and boot.data[:2] == [machine == 2, False]
        assert boot.data[3:5] == [mode != "native"] * 2
        assert stream[-1].kind == "drain"
    return meta, records, rows, peer


def one(stream, kind):
    matches = [r for r in stream if r.kind == kind]
    if len(matches) != 1:
        raise ValueError(f"expected one {kind}, got {matches}")
    return matches[0]
