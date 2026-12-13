"""One row per request. No assumption that the engine's answer implies physical arrival."""
import csv
from collections import defaultdict, namedtuple
from math import dist
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from records import read

Sample = namedtuple("Sample", "kind lane phase t frame pos velocity command plan mode ready done failed "
                    "forced owner self_led animation targeting auto", defaults=(None, None))
ATTACK = ("ATTACK", "ATTACKFIRE", "ATTACK AND FIRE")


def xy(a, b):
    return dist(a[:2], b[:2])


def lanes(path):
    meta, rows = read(path)
    assert meta["topic"] == "movement"
    setup, samples, claims = {}, defaultdict(list), defaultdict(list)
    for row in rows[1:]:
        if row[0] == "lane":
            setup[row[1]] = row
        elif row[0] == "move":
            samples[row[1]].append(Sample(*row))
        elif row[0] == "frames":
            _, (start, end, count, gap), removed, by_lane = row
            meta["monitor"] = (count, gap, removed - end, {i: (n, t) for i, n, t in by_lane})
            assert count > 0 and end >= start
        elif row[0] == "claim":
            claims[row[1]].append(row[2])
    assert rows[-1][0] == "moveChecks"
    assert rows[-1][1] == sum(map(len, samples.values()))
    assert set(setup) == set(samples)
    assert setup and rows[-1][2] == 0 and rows[-1][4] == 0
    if meta["params"][1].startswith("sites"):
        built = {r[1]: r for r in rows if r[0] == "site"}
        resets = {r[1]: r for r in rows if r[0] == "reset"}
        opened = {r[1]: r for r in rows if r[0] == "opened"}
        assert len(setup) == 9 and set(setup) == set(built) == set(resets)
        for i, lane in setup.items():
            geometry = lane[4]
            assert (built[i][5] != resets[i][3]) == geometry.endswith("New")
            assert resets[i][4] == (7 if geometry.startswith("gap") else 10 if geometry == "ring" else 0)
            if geometry not in ("open", "gap", "ring"):
                assert opened[i][3] == (10 if geometry.startswith("clear") else 3)
    for i, lane in setup.items():
        yield meta, lane, samples[i], claims[i]


def summarize(path):
    for meta, lane, samples, claims in lanes(path):
        _, i, method, change, geometry, attack, observed, _, goal, other, view, owner, t0, *info = lane
        before, issued, *ticks = samples
        assert before.phase == "before" and issued.phase == "issued" and owner == 2
        assert before.frame == issued.frame and before.t == t0
        assert all(a.t <= b.t for a, b in zip(samples, samples[1:]))
        assert ticks[-1].t - t0 >= meta["params"][2] - 0.05
        assert observed == (before.command in ATTACK)
        seq = samples[1:]
        last = seq[-1]
        origin = before.pos
        switched = next((s for s in ticks if s.phase == "changed"), None)

        again = next((s for s in ticks if s.phase == "again"), None)
        checks, gap, residual, by_lane = meta.get("monitor", (None, None, None, {}))
        frame_fails, frame_t = by_lane.get(i, (None, None))

        def match(s, dest=goal):
            return bool(s.plan) and xy(s.plan, dest) <= 0.35

        def first(test):
            return next((s for s in seq if test(s)), None)

        def transition(test):
            return next((b for a, b in zip(seq, ticks) if not test(a) and test(b)), None)

        def elapsed(s):
            return None if s is None else s.t - t0

        def error(s):
            return None if s is None else xy(s.pos, goal)

        matched = first(match)
        moved = first(lambda s: xy(s.pos, origin) >= 0.4)
        ready = transition(lambda s: s.ready)
        done = transition(lambda s: s.done)
        dropped = transition(lambda s: s.command != "MOVE")
        post = [s for s in ticks if switched and s.t > switched.t]
        first_plan_after = next((s for s in samples if switched and s.t >= switched.t and match(s, other)), None)
        threshold = first(lambda s: error(s) >= error(before) + 5)
        near = first(lambda s: error(s) <= 1)
        post_near = [s for s in ticks if near and s.t >= near.t]
        tail = [s for s in ticks if s.t > last.t - 2]
        moved_tail = max(xy(s.pos, last.pos) for s in tail)
        lost_claim = transition(lambda s: s.owner and not s.owner[0])
        after_drop = [s for s in ticks if lost_claim and s.t >= lost_claim.t]
        last_far = next((s for s in reversed(after_drop) if xy(s.pos, last.pos) > 0.1), None)
        release = next((x[0] for x in claims if x[2] == "released"), None)
        outcomes = [f"{x[2]}/{x[4]}/{x[5]}" for x in claims if x[2] in ("arrived", "holding", "abandoned", "released")]
        valid = (attack == observed and xy(origin, [0, 0]) <= 0.25 and
                 (view <= 0.01 if geometry in ("bend", "ring") else view >= 0.9))
        if change.startswith("prior"):
            valid &= before.command == dict(priorEmpty="", priorStop="STOP", priorMove="MOVE")[change]
            valid &= info[0] == (i % 6 < 3)
        if meta["params"][1].startswith(("held", "ring", "retry", "sites")):
            valid &= before.command == "STOP"
        if len(info) >= 4:
            valid &= info[3] == 0
            if meta["params"][1].startswith("known") or attack:
                valid &= info[2] > 0
        if change in ("early", "late", "reopen", "delay"):
            valid &= switched is not None
        if change == "reopen":
            valid &= again is not None
        if method == "task":
            assert any(entry[2] == "requested" for entry in claims)
        yield dict(log=Path(path).stem, mode=meta["params"][0], case=meta["params"][1], lane=i,
                   method=method, change=change, geometry=geometry, attack=int(attack), observed=int(observed),
                   setup_ok=int(valid), leader=int(info[0]) if info else None,
                   known=info[2] if len(info) >= 4 else None, before_cmd=before.command, view=view,
                   start_offset=xy(origin, [0, 0]), requested=xy(goal, origin),
                   t_match=elapsed(matched), t_move=elapsed(moved),
                   t_closer=elapsed(first(lambda s: error(s) <= error(before) - 0.4)),
                   t_change=elapsed(switched), change_distance=error(switched), t_again=elapsed(again),
                   frames=checks, frame_step=gap, trailing_frames=residual, failure_frames=frame_fails,
                   t_frame_fail=frame_t - t0 if frame_fails else None,
                   t_alt=elapsed(first_plan_after), t_plus5=elapsed(threshold),
                   plus5_match=int(match(threshold)) if threshold else None,
                   t_near=elapsed(near), after_near=max(map(error, post_near), default=None),
                   t_diverge=elapsed(first(lambda s: matched and s.t > matched.t and not match(s))),
                   t_move_end=elapsed(dropped), distance_move_end=error(dropped),
                   t_ready=elapsed(ready), distance_ready=error(ready),
                   t_done=elapsed(done), distance_done=error(done),
                   t_failed=elapsed(first(lambda s: s.failed)), first_cmd=issued.command,
                   issued_ready=int(issued.ready), issued_done=int(issued.done),
                   ever_move=int(any(s.command == "MOVE" for s in seq)),
                   t_attack=elapsed(first(lambda s: s.command in ATTACK)),
                   enabled_ticks=sum(bool(s.targeting or s.auto) for s in ticks) if issued.auto is not None else None,
                   attack_frac=sum(s.command in ATTACK for s in ticks) / len(ticks),
                   furthest=max(error(s) for s in seq), closest=min(error(s) for s in seq),
                   final=error(last), final_x=last.pos[0], final_y=last.pos[1], tail=moved_tail,
                   end_cmd=last.command, end_mode=last.mode, end_ready=int(last.ready), end_done=int(last.done),
                   end_match=int(match(last)), end_other=xy(last.pos, other),
                   end_other_match=int(match(last, other)),
                   after_change=max((xy(s.pos, switched.pos) for s in post), default=None),
                   t_claim=elapsed(first(lambda s: s.owner and s.owner[0])),
                   t_release=release - t0 if release is not None else None,
                   t_drop=elapsed(lost_claim), error_drop=error(lost_claim),
                   drift_drop=max((xy(s.pos, lost_claim.pos) for s in after_drop), default=None),
                   last_far=last_far.t - lost_claim.t if last_far else None,
                   end_claim=int(last.owner[0]) if last.owner else None,
                   outcomes=" | ".join(outcomes), samples=len(ticks),
                   peak_gap=max(b.t - a.t for a, b in zip(seq, ticks)),
                   n_done=sum(s.done for s in ticks),
                   even_done=int(any(s.done for s in ticks[::2])), odd_done=int(any(s.done for s in ticks[1::2])),
                   max_frame_gap=max(b.frame - a.frame for a, b in zip(seq, ticks)),
                   n_failed=sum(s.failed for s in ticks),
                   done_speed=max((dist(s.velocity, [0, 0, 0]) for s in ticks if s.done), default=None))


if __name__ == "__main__":
    writer = None
    for name in sys.argv[1:]:
        for item in summarize(name):
            if writer is None:
                writer = csv.DictWriter(sys.stdout, fieldnames=item)
                writer.writeheader()
            writer.writerow({key: round(x, 4) if isinstance(x, float) else x for key, x in item.items()})
