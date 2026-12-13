"""One row per original order. A lane is a repeated measure within its mission."""
from collections import Counter, namedtuple
import csv
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from records import read

Sample = namedtuple("Sample", "actor event time frame tick command ready plan distance gap left walked "
                    "speed leader forced held expiry extra")


def only(xs):
    value, = xs
    return value


def summarize(path):
    meta, rows = read(path)
    mode, arm, window, layout, hc = meta["params"]
    assert meta["topic"] == "unstuck" and mode == "normal" and not hc
    assert meta["baseline"] == "527e4d969801b751566ffc311f150317ab97b534"
    lanes = {r[1]: r for r in rows if r[0] == "lane"}
    _, clock, sign, anchor, units = only(r for r in rows if r[0] == "conditions")
    _, restored, ticks, end, n = only(r for r in rows if r[0] == "restore")
    assert clock == 3 and restored and units == len(lanes) and sign == (-1 if layout % 2 == 0 else 1)
    assert end >= anchor + clock + window - 0.01
    assert len({r[5] for r in lanes.values()}) == units
    times = [r for r in rows if r[0] == "tick"]
    assert len(times) == 2 * ticks
    assert len([r for r in rows if r[0] in lanes]) + len(times) == n + units
    for i, r in enumerate(times):
        assert r[1] == ("begin", "end")[i % 2] and r[4] == 1 + i // 2
        if i and not i % 2:
            assert 2.98 <= r[2] - times[i - 1][2] < 3.35
    release_log = only(r[1] for r in rows if r[0] == "releaseLog")
    assert release_log[-1][2:] == ["released", "direct", "doMove prior move", "threat lost"]
    assert any(r[2] == "holding" for r in release_log)
    for label, lane in lanes.items():
        assert lane[6:10] == [2, "COMBAT", "BLUE", True] and lane[10] < 0.3
        assert (lane[4] <= 0.01 if label in ["ring", "farRing"] else lane[4] >= 0.9)
        log = [Sample(*r) for r in rows if r[0] == label]
        start = only(r for r in log if r.event == "order")
        ss = log[log.index(start):]
        post = only(r for r in ss if r.event == "issued")
        tail = only(r for r in ss if r.event == "tail")
        assert tail.extra == ["COMBAT", True, True, True] and tail.time - start.time > window - 0.1
        assert all(a.frame <= b.frame for a, b in zip(ss, ss[1:]))
        if label not in {"idle", "stop", "edgeWP"}:
            assert post.command == "MOVE" and not post.ready
        if label == "zero":
            assert post.forced == 0
        if label == "stop":
            assert post.command == "STOP"
        entries = [r for r in ss if r.event == "entry"]
        exits = [r for r in ss if r.event == "exit"]
        assert [r.tick for r in entries] == [r.tick for r in exits]
        assert all(r.extra[:3] == ["COMBAT", 0, True] for r in entries)
        expected = set(range(2, ticks + 1))
        if label == "release":
            assert only(r.extra for r in ss if r.event == "task") == [True, True]
            held = next(r for r in ss if r.held and r.expiry > 0)
            hand = next(r for r in ss[ss.index(held):] if not r.held and r.command == "MOVE")
            expected.remove(hand.tick)
            assert any(r.command == "MOVE" and r.plan == "LEADER PLANNED" and r.gap < 0.5
                       for r in ss[ss.index(hand):])
        assert [r.tick for r in entries] == ([] if arm == "plain" else sorted(expected))
        sites = [r for r in ss if r.event == "site"]
        assert arm == "trace" or not sites
        assert all(r.leader and r.speed == 0 and not r.held for r in sites)
        count = Counter(r.extra[0] for r in sites)
        first = entries[0] if entries else None
        calls = [r for r in ss if r.event == "cmd"]
        callback = Counter(r.extra[0] for r in calls)
        def elapsed(condition):
            return next((round(r.time - start.time, 3) for r in ss if condition(r)), "")
        record = dict(mission=Path(path).stem, arm=arm, sign=sign, lane=label, ticks=ticks,
                      window=round(tail.time - start.time, 3), visits=len(entries) if first else "",
                      before=first.command if first else "", after=exits[0].command if first else "",
                      age_frames=first.frame - start.frame if first else "", age=elapsed(lambda r: r.event == "entry"),
                      mode=first.plan if first else "", dest_m=first.distance if first else "",
                      speed=first.speed if first else "", first_issued=post.command,
                      stationary_moves=sum(r.command == "MOVE" and r.speed == 0 for r in entries) if first else "",
                      changed=sum(r.command != q.command for r, q in zip(entries, exits)) if first else "",
                      plan_reset=sum(r.plan == "LEADER PLANNED" and q.plan == "DoNotPlan"
                                     for r, q in zip(entries, exits)) if first else "",
                      move_events=callback["MOVE"], join_events=callback["JOIN"], clear_events=callback["NO CMD"],
                      move_site=sum(r.command == "MOVE" for r in sites) if arm == "trace" else "",
                      first_site=next((r.extra[0] for r in sites if r.tick == 2), ""),
                      **{k: count[k] if arm == "trace" else "" for k in ["member", "retry", "sentinel", "near"]},
                      displaced_s=elapsed(lambda r: r.walked >= 1), within_s=elapsed(lambda r: r.left < 1.5),
                      closest=min(r.left for r in ss), final=tail.left, max_displaced=max(r.walked for r in ss),
                      tail=tail.command, ready=tail.ready)
        yield record


if __name__ == "__main__":
    if not __debug__ or len(sys.argv) < 2:
        sys.exit("Run with python3 summarize.py LOG [LOG ...] with assertions enabled.")
    data = [row for path in sys.argv[1:] for row in summarize(path)]
    writer = csv.DictWriter(sys.stdout, fieldnames=data[0])
    writer.writeheader()
    writer.writerows(data)
