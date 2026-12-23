"""Offline model of bCombat's suppression level under a stream of close passes (lib/suppression.sqf, lib/fsm.sqf).

    python3 -I docs/research/probes/fire_effect/model.py            # the report's tables
    python3 -I docs/research/probes/fire_effect/model.py --rate 2 --miss 1.5 --cover hard --skill 0.5

It replicates, at the defaults of c1302e7:
  - one penalty per window: the first pass more than bcombat_incoming_bullet_timeout (0.1 s) after the last window's
    start opens a window (bcombat_fnc_bullet_incoming); a closer pass inside it only lifts the penalty to its own;
  - bcombat_fnc_calc_bullet_penalty: 3 x (0.25 + 3.45 / (1 + 0.85 min(d, 12))) + flank, x cover (hard 0.55, soft 0.85,
    open 1), x (1 - skill), rounded, at least 1; frontal fire from a known shooter on level ground (no flank,
    unknown-shooter or high-ground terms);
  - bcombat_fnc_suppression_gain: ceil(L + (100 - L) p / 100);
  - bcombat_fnc_suppression_react pushes the next recovery to 1 s after every window;
  - bcombat_fnc_recovery_step at 1 Hz: max(2 (100 - L)/100 skill, 1) x cover factor (1.35 protected by hard cover,
    1.0 unknown, 0.75 exposed to a visible threat), with fractional carry.
The real code has more paths (hits, explosions, the danger queue); this models only close passes.
"""
import argparse
import math
import random

TIMEOUT = 0.1
RATE = 2.0
PEN_BULLET = 3.0


def penalty(d, cover, skill):
    prox = 0.25 + 3.45 / (1 + 0.85 * min(d, 12))
    p = PEN_BULLET * prox * {"hard": 0.55, "soft": 0.85, "open": 1.0}[cover]
    return max(1, min(100, round(p * (1 - skill))))


def run(rate, miss, cover, skill, duration=20.0, after=25.0, burst=1, jitter=0.15, seed=1, recovery_cover=None,
        pen_scale=1.0, floor=None):
    rnd = random.Random(seed)
    rec_mult = recovery_cover if recovery_cover is not None else {"hard": 1.35, "soft": 1.0, "open": 0.75}[cover]
    times = []
    t = 0.0
    period = burst / rate
    while t < duration:
        for k in range(burst):
            times.append(t + 0.08 * k)
        t += period * (1 - jitter + 2 * jitter * rnd.random())
    level, carry = 0, 0.0
    win_start, win_pen, win_level_before = -999.0, 0, 0
    next_recover = 0.0
    out = []
    events = iter(sorted(times))
    nxt = next(events, None)
    step = 0.01
    clock = 0.0
    while clock < duration + after:
        while nxt is not None and nxt <= clock:
            d = miss() if callable(miss) else miss
            p = max(1, round(penalty(d, cover, skill) * pen_scale)) if pen_scale != 1.0 else penalty(d, cover, skill)
            if nxt - win_start > TIMEOUT:
                win_start, win_pen, win_level_before = nxt, p, level
                level = min(100, max(0, math.ceil(level + (100 - level) * p / 100)))
                carry = 0.0
                next_recover = nxt + 1.0
            elif p > win_pen:
                desired = min(100, max(0, math.ceil(win_level_before + (100 - win_level_before) * p / 100)))
                level = max(level, desired)
                win_pen = p
            nxt = next(events, None)
        if level > 0 and clock >= next_recover:
            prop = RATE * (100 - level) / 100 * skill
            raw = max(prop, min(RATE, 1)) * rec_mult
            if floor is not None:
                raw = max(prop, floor) * rec_mult
            acc = carry + raw
            drop = math.floor(acc)
            level = max(0, level - drop)
            carry = acc - drop if level > 0 else 0.0
            next_recover = clock + 1.0
        out.append((clock, level))
        clock += step
    return out


def summary(trace, duration=20.0):
    under = [lv for t, lv in trace if 0 <= t < duration]
    peak = max(under) if under else 0
    end = next((lv for t, lv in trace if t >= duration), 0)
    zero = next((t - duration for t, lv in trace if t >= duration and lv == 0), float("nan"))
    return sum(under) / len(under), peak, end, zero


def tables():
    print("Per-pass penalty (points), frontal fire, known shooter:")
    print("| Pass m | open, skill 0.5 | hard cover, skill 0.5 | hard cover, skill 0.3 | hard cover, skill 0.7 |")
    print("| --- | --- | --- | --- | --- |")
    for d in (0.25, 0.5, 1, 1.5, 2, 3, 4, 6, 8):
        print(f"| {d} | {penalty(d, 'open', 0.5)} | {penalty(d, 'hard', 0.5)} | {penalty(d, 'hard', 0.3)} | {penalty(d, 'hard', 0.7)} |")
    print()
    print("Level under 20 s of steady fire behind hard cover (skill 0.5), mean of 20 seeds: mean / peak / at end / s to 0")
    print("| Rounds per s | 0.5 m | 1.5 m | 3 m | 6 m | mix (0.5-4 m) |")
    print("| --- | --- | --- | --- | --- | --- |")
    for rate in (0.5, 1, 2, 4):
        cells = []
        for miss in (0.5, 1.5, 3, 6, "mix"):
            res = []
            for seed in range(20):
                rnd = random.Random(seed + 100)
                m = (lambda r=rnd: 0.5 + 3.5 * r.random()) if miss == "mix" else miss
                res.append(summary(run(rate, m, "hard", 0.5, seed=seed)))
            cells.append("/".join(f"{sum(r[i] for r in res) / len(res):.0f}" for i in range(3)) +
                         f" ({sum(r[3] for r in res) / len(res):.0f} s)")
        print(f"| {rate} | " + " | ".join(cells) + " |")
    print()
    print("Automatic rifle bursts (5 rounds, 0.08 s apart) behind hard cover, skill 0.5, 1.5 m:")
    for rate in (2.5, 5):
        res = [summary(run(rate, 1.5, "hard", 0.5, burst=5, seed=s)) for s in range(20)]
        print(f"  {rate} rounds/s: mean {sum(r[0] for r in res) / 20:.0f}, peak {sum(r[1] for r in res) / 20:.0f}")


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--rate", type=float)
    ap.add_argument("--miss", type=float, default=1.5)
    ap.add_argument("--cover", default="hard", choices=["hard", "soft", "open"])
    ap.add_argument("--skill", type=float, default=0.5)
    ap.add_argument("--burst", type=int, default=1)
    a = ap.parse_args()
    if a.rate is None:
        tables()
    else:
        tr = run(a.rate, a.miss, a.cover, a.skill, burst=a.burst)
        print("mean %.1f peak %d end %d recover %.1f s" % summary(tr))
        print(" ".join(f"{lv}" for t, lv in tr[::100]))
