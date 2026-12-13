"""Check K1 classification samples and distinguish sampled movement from reported plans."""
from itertools import groupby
import json
from math import hypot
from pathlib import Path
import sys

from check import test_result


def read(path):
    test = test_result(path)
    end, *samples = [json.loads(line.split("[BCRL] ", 1)[1]) for line in path.read_text().splitlines()
                     if "[BCRL] " in line]
    finish, done, arrived, dragged, final, history, count = end
    assert count == len(samples) > 0 and done and not (arrived and dragged)
    assert test["drag"] == dragged
    assert all(t[0] < u[0] and t[-1] < u[-1] and t[7] <= u[7] <= t[7] + 1
               for t, u in zip(samples, samples[1:]))
    assert samples[-1][0] <= finish and samples[0][7] == 0
    moves = [r for r in history if r[2] == "moving" and r[4] == "moveTo"]
    assert moves and moves[0][0] <= samples[0][0]
    assert (sum(r[5] == "given again" for r in moves) <= 1)
    assert dragged == any(s[4] for s in samples)
    if not (arrived or dragged):
        assert any("K1 the soldier should arrive" in failure for failure in test["details"])
    for row in samples:
        t, distance, error, active, lost, action, command, retries, issued, step, speed, complete, failed, xy, offset, local, frame = row
        assert local and offset < .01 and abs(hypot(*xy) - distance) < .01 and frame > 0
        assert 0 <= retries <= 8 and step <= t and issued <= t and action in ("wait", "normal", "reissue")
        if 0 <= error <= 2.5:
            assert not lost and action == "normal"
    return test, end, samples


def away(samples):
    """Largest increase while active and matched. Split at every observed reissue."""
    best = (0, None, None)
    for (valid, retry), group in groupby(samples, key=lambda r: (r[3] and 0 <= r[2] <= 2.5, r[7])):
        if not valid:
            continue
        nearest = next(group)
        for r in group:
            if r[1] - nearest[1] > best[0]:
                best = (r[1] - nearest[1], nearest[0], r[0])
            if r[1] < nearest[1]:
                nearest = r
    return best


def describe(path):
    test, end, samples = read(path)
    finish, done, arrived, dragged, final, history, count = end
    result = "arrival" if arrived else "dragged" if dragged else "miss"
    issues = [(r[7], r[8]) for i, r in enumerate(samples) if i == 0 or r[7] != samples[i-1][7]]
    error = max((b[0] - a[0] for a, b in zip(samples, samples[1:])), default=0)
    reasons = [r[5] for r in history if r[2] == "abandoned"]
    print(path.stem, test["worker"].get("run", "-"), test["result"], result, reasons, count,
          "max interval", round(error, 3), "issues seen", issues,
          "min and last m", round(min(s[1] for s in samples), 2), round(final, 2),
          "away m and times", away(samples), "completed", sum(s[11] for s in samples))


if __name__ == "__main__":
    if not __debug__ or len(sys.argv) < 2:
        sys.exit("Use python3 leg.py LOG.rpt ... with assertions enabled.")
    for name in sys.argv[1:]:
        describe(Path(name))
