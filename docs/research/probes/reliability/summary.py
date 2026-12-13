"""Serial A/A sensitivity. Use whole pairs as resampling units. No extra packages."""
from collections import Counter
from datetime import datetime
from math import ceil, comb, sqrt
from pathlib import Path
from random import Random
from statistics import mean, median, stdev, NormalDist
import sys

from check import LIVE, ORDER, pair, test_result, diagnostics

METRICS = {
    LIVE: ("shotsSubject", "shotsShooter", "idleS", "maxIdleS", "exposedFrac", "proneFrac",
           "endExposed", "moved", "coverTask", "fireTask", "protected", "tProtected"),
    ORDER: ("reachedOrder", "moved", "exposedFrac", "proneFrac", "endExposed", "coverTask",
            "fireTask", "protected", "tProtected"),
}


def pct(ordered, q):
    """Nearest-rank quantile. Arguments are sorted samples and fraction in (0, 1]."""
    return ordered[ceil(q * len(ordered)) - 1]


def sign_test(values):
    """Two-sided fair-sign tail probability conditional on non-ties."""
    up = sum(v > 1e-10 for v in values)
    down = sum(v < -1e-10 for v in values)
    n = up + down
    p = min(1, 2 * sum(comb(n, k) for k in range(min(up, down) + 1)) / 2**n)
    return up, down, len(values) - n, p


def frequency(k, n):
    """Observed rate and exact equal-tail 95% limits for independent missions."""
    assert 0 <= k <= n and n > 0

    def lower(count):
        if count == 0:
            return 0.0
        lo, hi = 0.0, 1.0
        for _ in range(60):
            p = (lo + hi) / 2
            tail = sum(comb(n, j) * p**j * (1-p)**(n-j) for j in range(count, n + 1))
            if tail < 0.025:
                lo = p
            else:
                hi = p
        return (lo + hi) / 2

    return k / n, lower(k), 1 - lower(n - k)


def noise(deltas, draws=20000):
    """Keep side order. Show raw absolute A/A gaps and a percentile interval."""
    rng = Random(527)
    n = len(deltas)
    limits = {}
    center = mean(deltas)
    for size in dict.fromkeys((1, 3, 6, n)):
        sims = (sorted(deltas) if size == 1 else
                sorted(sum(rng.choices(deltas, k=size)) / size for _ in range(draws)))
        absolute = sorted(abs(x) for x in sims)
        limits[size] = (pct(absolute, 0.90), pct(absolute, 0.95))
        if size == n:
            interval = (pct(sims, 0.025), pct(sims, 0.975))
    # Descriptive sensitivity at the estimated precision, assuming stable independent
    # Gaussian pair differences and a constant location shift. Not a power guarantee.
    sd = stdev(deltas)
    shift = (NormalDist().inv_cdf(.975) + NormalDist().inv_cdf(.80)) * sd / sqrt(n)
    return dict(mean=center, sd=sd, gap=limits, ci=interval, shift=shift)


def extract(pairs, scenario, metric):
    return [[[None if r[metric] == "na" else float(r[metric])
              for r in run["rows"] if r["scenario"] == scenario] for run in p] for p in pairs]


def average(row):
    valid = [v for v in row if v is not None]
    return mean(valid) if valid else None


def stats(matrix):
    """Recompute every mean from the four lanes. Keep incomplete outcomes visible."""
    assert all(len(side) == 4 for sides in matrix for side in sides)
    means = [[average(side) for side in sides] for sides in matrix]
    complete = [i for i, sides in enumerate(means) if None not in sides]
    n = len(complete)
    if n < 2:
        return None
    a, b = ([means[i][j] for i in complete] for j in range(2))
    d = [y - x for x, y in zip(a, b)]
    center = mean(d)
    changed_lane = []
    changed_one = []
    for i, diff in zip(complete, d):
        for lane in range(4):
            m = [average(side[:lane] + side[lane+1:]) for side in matrix[i]]
            if None in m:
                continue
            moved = m[1] - m[0]
            one = [center + (-1 if j == 0 else 1) * (m[j] - means[i][j]) / n for j in range(2)]
            changed_lane.append((diff, moved))
            changed_one.extend(one)
    omitted = [(sum(d) - v)/(n - 1) for v in d]
    within = [stdev(side) for sides in matrix for side in sides if None not in side]
    result = noise(d)
    result.update(n=n, base=mean(a), head=mean(b), sign=sign_test(d), middle=median(abs(v) for v in d),
                  spread=(min(d), max(d)), omitted=(min(omitted), max(omitted)),
                  median_within=median(within) if within else None,
                  first=mean(d[:n//2]), last=mean(d[n//2:]),
                  present=[sum(v is not None for sides in matrix for v in sides[j]) for j in range(2)],
                  lane_flip=sum(any(x*y < -1e-10 for x, y in changed_lane[i:i+4])
                                for i in range(0, len(changed_lane), 4)) if len(changed_lane) == 4*n else None,
                  lane_change=max((abs(x-y) for x, y in changed_lane), default=None),
                  single=max((abs(x-center) for x in changed_one), default=None))
    return result


def rounded(nums):
    return " ".join(f"{x:.4f}" if isinstance(x, float) else str(x) for x in nums)


def report(pairs, scenarios=(LIVE, ORDER)):
    print("pair run | A/B subject count, idle, order rate, displacement | A/B wall seconds")
    for p in pairs:
        vals = [average(side) for s, k in [(LIVE, "shotsSubject"), (LIVE, "idleS"),
                                            (ORDER, "reachedOrder"), (ORDER, "moved")]
                if s in scenarios for side in extract([p], s, k)[0]]
        print(p[0]["tag"], p[0]["worker"]["run"], rounded(vals + [r["worker"]["elapsed"] for r in p]))
    for key in ("boot", "elapsed"):
        deltas = [b["worker"][key] - a["worker"][key] for a, b in pairs]
        print(key, "mean gap and sign check", rounded([mean(deltas), *sign_test(deltas)]))
    print("scenario metric pairs present A B delta sd absMedian min max positive negative ties signP "
          "bootLow bootHigh shift80 dropPairMin Max dropOneMaxChange laneFlips laneMaxChange "
          "medianWithin firstHalf secondHalf | p90/p95 absolute gaps for 1,3,6,N pairs")
    for s in scenarios:
        for k in METRICS[s]:
            result = stats(extract(pairs, s, k))
            if not result:
                print(s, k, "fewer than two valid pairs")
                continue
            r = result
            print(s, k, rounded([r["n"], *r["present"], r["base"], r["head"], r["mean"], r["sd"],
                                 r["middle"], *r["spread"], *r["sign"], *r["ci"], r["shift"],
                                 *r["omitted"], r["single"], r["lane_flip"], r["lane_change"],
                                 r["median_within"], r["first"], r["last"]]), "|",
                  rounded([v for x in r["gap"].values() for v in x]))
    if ORDER in scenarios:
        values = extract(pairs, ORDER, "reachedOrder")
        counts = [sum(0 in p[j] for p in values) for j in range(2)]
        print("missions with any miss", counts, "rate and limits",
              rounded(frequency(sum(counts), 2 * len(values))))
        for p in pairs:
            for r in p:
                for x in r["rows"]:
                    if x["scenario"] == ORDER and x["reachedOrder"] == "0":
                        print("miss", r["tag"], r["worker"]["label"], x["trial"], "moved", x["moved"],
                              "protected", x["protected"], "cover", x["coverTask"])
    for s, k in [(LIVE, "shotsSubject"), (LIVE, "idleS"), (ORDER, "reachedOrder")]:
        if s not in scenarios:
            continue
        matrix = extract(pairs, s, k)
        lanes = list(zip(*(row for rows in matrix for row in rows)))
        print(s, k, "lane means", rounded([mean(x) for x in lanes]))
        print("B-A without each index", rounded([
            mean(mean(b[:i] + b[i+1:]) - mean(a[:i] + a[i+1:]) for a, b in matrix)
            for i in range(4)]))
        for block in (matrix[:len(matrix)//2], matrix[len(matrix)//2:]):
            print("index minus others", rounded([
                mean(x[i] - mean(x[:i] + x[i+1:]) for p in block for x in p) for i in range(4)]))


def show_tests(label, cases):
    counts = Counter(x["result"] for x in cases)
    print(label, dict(counts), "failure rate and limits", rounded(frequency(counts["fail"], len(cases))))
    for x in cases:
        print(x["tag"], x["worker"].get("run", "-"), x["elapsed"], x["result"], x["drag"], *x["details"])


def check_timeline(jobs):
    jobs.sort(key=lambda x: x["start"])
    assert len({x["worker"] for x in jobs}) == len(jobs)
    assert all(datetime.fromisoformat(x["end"]) <= datetime.fromisoformat(y["start"])
               for x, y in zip(jobs, jobs[1:]))
    for field in ("elapsed", "boot", "busy", "load_max", "max_slots"):
        vals = [x[field] for x in jobs]
        print(field, "n min median max", len(vals), rounded([min(vals), median(vals), max(vals)]))


def main(folder):
    tests = sorted(folder.glob("test[0-9][0-9].rpt"))
    files = sorted(folder.glob("pair[0-9][0-9].jsonl"))
    cases = [test_result(p) for p in tests]
    pairs = [pair(p) for p in files]
    if len(pairs) < 2:
        raise ValueError("Need at least two independent pairs")
    post = sorted(folder.glob("post[0-9][0-9].rpt"))
    contrast = [test_result(p) for p in post]
    solo = [pair(p, (ORDER,)) for p in sorted(folder.glob("solo[0-9][0-9].jsonl"))]
    workers = [x["worker"] for x in cases + contrast if x["worker"]]
    arms = [r for p in pairs + solo for r in p]
    check_timeline(workers + [r["worker"] for r in arms])
    if cases:
        show_tests("Tests", cases)
    for key, count in diagnostics(tests + post + [r["log"] for r in arms]).most_common():
        print(count, key)
    report(pairs)
    # Never pool supplementary ordering checks with the predeclared stock sample.
    if post:
        show_tests("After suppression", contrast)
    if len(solo) > 1:
        print("Ordered scenario alone")
        report(solo, (ORDER,))


if __name__ == "__main__":
    if len(sys.argv) != 2 or not __debug__:
        sys.exit("Use python3 summary.py LEDGER_DIRECTORY with assertions enabled.")
    main(Path(sys.argv[1]))
