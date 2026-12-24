#!/usr/bin/env python3
"""Count long frames and simulated-against-real loss in a suite history.

Reads the PERF fields of every row of a run_tests.py history.jsonl and prints the counts the
frame-rate audit cites: rows with a minimum frame rate under 10 and under 20, rows whose
sleep overshoot (lag) exceeds 0.1 s, and tests of more than 5 s whose simulated time fell
below 0.98 of real time. Standard library only. Run with python3 -I from outside the data.

    python3 -I perf_history.py <path>/.hemttout/test/history.jsonl
"""
import json
import statistics
import sys


def main(path):
    rows = [json.loads(line) for line in open(path, encoding="utf-8") if line.strip()]
    perf = [(r, r.get("perf") or {}) for r in rows]
    fpsmin = [p["fpsmin"] for _, p in perf if isinstance(p.get("fpsmin"), (int, float)) and p["fpsmin"] >= 0]
    lag = [p["lag"] for _, p in perf if isinstance(p.get("lag"), (int, float))]
    fps = [p["fps"] for _, p in perf if isinstance(p.get("fps"), (int, float))]
    print(f"rows {len(rows)}; fps median {statistics.median(fps):.1f}")
    print(f"fpsmin < 10: {sum(x < 10 for x in fpsmin)} of {len(fpsmin)}; < 20: {sum(x < 20 for x in fpsmin)}")
    print(f"lag > 0.1: {sum(x > 0.1 for x in lag)} of {len(lag)}; > 0.05: {sum(x > 0.05 for x in lag)}; max {max(lag)}")
    long = [(r, p) for r, p in perf if p.get("real", 0) > 5]
    ratios = sorted(p["sim"] / p["real"] for _, p in long)
    print(f"tests over 5 s: {len(long)}; sim/real median {statistics.median(ratios):.3f}, min {ratios[0]:.3f}")
    print("sim/real < 0.98 (test, fps, fpsmin, ratiomin, lag, sim, real, hc):")
    for r, p in long:
        if p["sim"] / p["real"] < 0.98:
            print(" ", r.get("test"), p.get("fps"), p.get("fpsmin"), p.get("ratiomin"), p.get("lag"), p["sim"], p["real"], r.get("hc_run"))
    print("fpsmin < 8 (test, fps, fpsmin, ratiomin, lag, sim, real, hc):")
    for r, p in perf:
        m = p.get("fpsmin", -1)
        if isinstance(m, (int, float)) and 0 <= m < 8:
            print(" ", r.get("test"), p.get("fps"), m, p.get("ratiomin"), p.get("lag"), p.get("sim"), p.get("real"), r.get("hc_run"))


if __name__ == "__main__":
    main(sys.argv[1])
