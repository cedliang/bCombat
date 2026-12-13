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
    mode, case, window, layout, hc = meta["params"]
    pair = case.startswith("pair_")
    arm = case.split("_")[-1]
    timing = case.startswith("timing_")
    block = case.startswith(("block_", "relocate_"))
    assert arm in {"observe", "trace", "plain", "bypass"}
    assert meta["topic"] == "unstuck" and mode == "normal" and not hc
    assert meta["baseline"] == "527e4d969801b751566ffc311f150317ab97b534"
    lanes = {r[1]: r for r in rows if r[0] == "lane"}
    _, clock, sign, anchor, units = only(r for r in rows if r[0] == "conditions")
    _, restored, ticks, end, n = only(r for r in rows if r[0] == "restore")
    assert clock == 3 and restored and units == len(lanes) * (2 if pair else 1) and sign == (-1 if layout % 2 == 0 else 1)
    assert end >= anchor + clock + window - 0.01
    assert len({r[5] for r in lanes.values()}) == len(lanes)
    times = [r for r in rows if r[0] == "tick"]
    assert len(times) == (ticks if timing else 2 * ticks)
    assert len([r for r in rows if r[0] in lanes]) + len(times) == n + len(lanes)
    if timing:
        assert "clock" in lanes and all(r[1] == "sync" and r[4] == i + 1 for i, r in enumerate(times))
        assert all(2.94 <= b[2] - a[2] < 3.35 for a, b in zip(times, times[1:]))
        assert sum(r[0] == "clock" and r[1] == "cmd" and r[-1][0] == "JOIN" for r in rows) == ticks
    else:
        for i, r in enumerate(times):
            assert r[1] == ("begin", "end")[i % 2] and r[4] == 1 + i // 2
            if i and not i % 2:
                assert 2.98 <= r[2] - times[i - 1][2] < 3.35
    if not timing and not block and not pair:
        release_log = only(r[1] for r in rows if r[0] == "releaseLog")
        assert release_log[-1][2:] == ["released", "direct", "doMove prior move", "threat lost"]
        assert any(r[2] == "holding" for r in release_log)
    for label, lane in lanes.items():
        assert lane[6:10] == [2, "COMBAT", "BLUE", True] and lane[10] < 0.3
        assert (lane[4] <= 0.01 if label in ["ring", "farRing", "box", "gate", "manual", "late", "earlyPut", "latePut", "reorder"] else lane[4] >= 0.9)
        log = [Sample(*r) for r in rows if r[0] == label]
        assert all(a.frame <= b.frame for a, b in zip(log, log[1:]))
        if pair:
            partner = only(r for r in log if r.event == "partner")
            assert partner.extra[1:3] == [True, True] and partner.extra[6]
            assert partner.extra[0] != lane[5]
            assert abs(partner.extra[3] - (32 if label == "spaced" else 7)) < 0.6
        if label == "clock":
            assert all(r.walked < 0.4 for r in log)
            continue
        start = only(r for r in log if r.event == "order")
        ss = log[log.index(start):]
        post = only(r for r in ss if r.event == "issued")
        tail = only(r for r in ss if r.event == "tail")
        assert tail.extra == ["COMBAT", True, True, True] and tail.time - start.time > window - 0.1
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
        others = [r for r in ss if r.event == "priorUnit"]
        if pair:
            assert start.command == "STOP" and not start.held
            assert [r.tick for r in others] == [r.tick for r in entries]
            assert all(r.extra[-1] and r.extra[0] == partner.extra[0] for r in others)
        if timing:
            # JOIN can be delivered later than the visit. Use the actual function frame.
            near = [min(times, key=lambda t: abs(t[3] - r.frame)) for r in entries]
            assert all(abs(t[3] - r.frame) <= 3 for r, t in zip(entries, near))
            assert [t[4] for t in near] == ([] if arm == "plain" else sorted(expected)[-len(entries):])
            assert arm == "plain" or len(entries) >= len(expected) - 1
        else:
            assert [r.tick for r in entries] == ([] if arm == "plain" else sorted(expected))
        if label in {"gate", "manual", "late"}:
            door = only(r for r in ss if r.event == "blocked")
            open_row = only(r for r in ss if r.event == "opened")
            assert open_row.extra[0] >= 0.9 and open_row.extra[1:] == [3, 0]
            assert abs(door.time - start.time - (19 if label == "late" else 9)) < 0.2
            if label == "manual":
                assert abs(only(r.time for r in ss if r.event == "manual") - start.time - 11.5) < 0.2
        put = label in {"earlyPut", "latePut", "reorder"}
        if put:
            before = only(r for r in ss if r.event == "beforePut")
            after = only(r for r in ss if r.event == "afterPut")
            path_after = ss[ss.index(after):]
            assert abs(before.time - start.time - (9 if label == "earlyPut" else 19)) < 0.2
            assert after.extra[0] >= 0.9 and after.extra[1] < 0.1 and abs(after.left - 31) < 0.1
            if label == "reorder":
                assert abs(only(r.time for r in ss if r.event == "manual") - start.time - 21) < 0.2
        sites = [r for r in ss if r.event == "site"]
        assert arm == "trace" or not sites
        assert all(r.leader and r.speed == 0 and not r.held for r in sites)
        for r in sites:
            assert r.extra[0] in {"retry", "near", "sentinel", "member"}
            if r.extra[0] in {"near", "sentinel", "member"}:
                assert r.extra[1] is (not pair)
            assert any(e.frame <= r.frame <= q.frame for e, q in zip(entries, exits))
        count = Counter(r.extra[0] for r in sites)
        first = entries[0] if entries else None
        calls = [r for r in ss if r.event == "cmd"]
        callback = Counter(r.extra[0] for r in calls)
        def elapsed(condition):
            return next((round(r.time - start.time, 3) for r in ss if condition(r)), "")
        clear = next((r for r in calls if r.extra[0] == "NO CMD"), None)
        match = next((r for r in ss if r.command == "MOVE" and r.plan == "LEADER PLANNED"
                      and r.gap < 0.1), None)
        record = dict(mission=Path(path).stem, arm=arm, sign=sign, lane=label, ticks=ticks,
                      match_frame=match.frame - start.frame if match else "",
                      clear_frame=clear.frame - start.frame if clear else "",
                      clear_s=round(clear.time - start.time, 3) if clear else "",
                      ref_frames=times[1][3] - start.frame if timing else "",
                      self_form=first.leader if first else "",
                      entry_gap=first.gap if first else "", exit_gap=exits[0].gap if first else "",
                      exit_ready=exits[0].ready if first else "",
                      spacing=others[0].extra[1] if others else "",
                      leader_command=others[0].extra[2] if others else "",
                      leader_plan=others[0].extra[3] if others else "",
                      leader_distance=others[0].extra[4] if others else "",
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
                      first_site=next((r.extra[0] for r in sites if r.frame <= exits[0].frame), ""),
                      **{k: count[k] if arm == "trace" else "" for k in ["member", "retry", "sentinel", "near"]},
                      pre_put=before.command if put else "", post_put=after.command if put else "",
                      pre_left=before.left if put else "",
                      post_speed_max=max(r.speed for r in path_after) if put else "",
                      post_range_jump=max(max(abs(r.left - q.left), abs(r.walked - q.walked))
                                          for r, q in zip(path_after, path_after[1:])) if put else "",
                      post_arrival_s=next((round(r.time - after.time, 3) for r in path_after
                                           if r.left < 1.5), "") if put else "",
                      post_moves=sum(r.event == "cmd" and r.extra[0] == "MOVE"
                                     for r in path_after) if put else "",
                      retry_before=sum(r.event == "site" and r.extra[0] == "retry"
                                       for r in ss[:ss.index(before)]) if put and arm == "trace" else "",
                      open_left=door.left if label in {"gate", "manual", "late"} else "",
                      open_command=door.command if label in {"gate", "manual", "late"} else "",
                      ready_s=elapsed(lambda r: r.event == "sample" and r.ready and r.frame > post.frame),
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
