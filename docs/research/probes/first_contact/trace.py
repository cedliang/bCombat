#!/usr/bin/env python3
"""Read the per-soldier traces of bench_first_contact from one or more `run_tests.py ab` run directories.

    python3 docs/research/probes/first_contact/trace.py .hemttout/test/ab/<run_id> [more run dirs] [--scenario cover_80]
        [--window 10] [--by-build] [--summary shots10,shots60,taken60]

Every log in a run directory is one mission. A trial is one lane of one scenario in one mission. Times are seconds from
the ambushers' first round in that lane. Standard library only.
"""
import argparse
import collections
import csv
import glob
import math
import os
import re
import statistics
import sys

LINE = re.compile(r'"\[(BCB_FC|BCB_FCE|BCB_FCL|BCB_FCU|BCOMBAT_BENCH)\] (.*)"\s*$')
TRACE_FIELDS = ["scenario", "lane", "idx", "t", "stance", "speed", "cmd", "task", "hold", "win", "winT", "forced",
                "danger", "beh", "sup", "sees", "seen", "know", "shots", "passes", "taken", "alive", "unitPos",
                "x", "y", "fireStopped", "assigned"]
SAMPLE = 0.25


def parse_sqf(text):
    """Parse an SQF array as `str` prints it: strings in double quotes (inner quotes doubled), numbers, true/false, bare words."""
    pos = 0

    def value():
        nonlocal pos
        while text[pos] == " ":
            pos += 1
        c = text[pos]
        if c == "[":
            pos += 1
            out = []
            while True:
                while text[pos] == " ":
                    pos += 1
                if text[pos] == "]":
                    pos += 1
                    return out
                out.append(value())
                while text[pos] == " ":
                    pos += 1
                if text[pos] == ",":
                    pos += 1
        if c == '"':
            pos += 1
            buf = []
            while True:
                if text[pos] == '"':
                    if pos + 1 < len(text) and text[pos + 1] == '"':
                        buf.append('"')
                        pos += 2
                        continue
                    pos += 1
                    return "".join(buf)
                buf.append(text[pos])
                pos += 1
        start = pos
        while pos < len(text) and text[pos] not in ",]":
            pos += 1
        word = text[start:pos].strip()
        if word == "true":
            return True
        if word == "false":
            return False
        try:
            return float(word)
        except ValueError:
            return word

    return value()


def num(v):
    try:
        return float(v)
    except (TypeError, ValueError):
        return None


class Trial:
    def __init__(self, key):
        self.key = key  # (log, scenario, lane)
        self.row = {}
        self.samples = collections.defaultdict(list)  # idx -> [sample dict]
        self.events = collections.defaultdict(list)  # idx -> [(t from ambush start, kind, words)]
        self.unit = collections.defaultdict(lambda: collections.defaultdict(list))  # idx -> kind -> times
        self.log = collections.defaultdict(list)  # idx -> [owner log entries]

    @property
    def scenario(self):
        return self.key[1]

    @property
    def build(self):
        return os.path.basename(self.key[0]).split("-")[0]

    @property
    def offset(self):
        """Ambush start to the ambushers' first round."""
        return num(self.row.get("firstAmbush")) or 0.0


def read(dirs):
    trials = {}

    def trial(log, scenario, lane):
        key = (log, scenario, int(lane))
        if key not in trials:
            trials[key] = Trial(key)
        return trials[key]

    for d in dirs:
        for log in sorted(glob.glob(os.path.join(d, "*.log"))):
            with open(log, errors="replace") as fh:
                for line in fh:
                    m = LINE.search(line)
                    if not m:
                        continue
                    tag, body = m.group(1), m.group(2).replace('""', '"')
                    if tag == "BCOMBAT_BENCH":
                        parts = dict(p.split("=", 1) for p in body.split() if "=" in p)
                        if parts.get("bench") != "bench_first_contact":
                            continue
                        trial(log, parts["scenario"], parts["trial"]).row = parts
                    elif tag == "BCB_FC":
                        a = parse_sqf(body)
                        s = dict(zip(TRACE_FIELDS, a))
                        for k in ("t", "speed", "forced", "sup", "know", "x", "y", "winT"):
                            s[k] = num(s[k])
                        for k in ("hold", "sees", "seen", "shots", "passes", "taken", "alive", "fireStopped", "assigned"):
                            s[k] = int(s[k])
                        trial(log, s["scenario"], s["lane"]).samples[int(s["idx"])].append(s)
                    elif tag == "BCB_FCE":
                        w = body.split(" ")
                        trial(log, w[0], w[1]).events[int(w[2])].append((float(w[3]), w[4], w[5:]))
                    elif tag == "BCB_FCU":
                        a = parse_sqf(body)
                        trial(log, a[0], a[1]).unit[int(a[2])][a[3]].extend(a[5])
                    elif tag == "BCB_FCL":
                        a = parse_sqf(body)
                        trial(log, a[0], a[1]).log[int(a[2])].append(a[3:])
    return [t for t in trials.values() if t.row]


def mean(xs):
    xs = [x for x in xs if x is not None]
    return statistics.mean(xs) if xs else float("nan")


def fmt(x, nd=1):
    if x is None or (isinstance(x, float) and math.isnan(x)):
        return "na"
    return f"{x:.{nd}f}"


def state_of(s):
    """One mutually exclusive state per sample, in order of what governs the soldier."""
    if not s["alive"]:
        return "dead"
    task = s["task"]
    if task == "task_move_to_cover":
        return "cover move"
    if task == "task_fire":
        return "fire task"
    if task:
        return task.replace("task_", "") + " task"
    if s["danger"] == "stop/fire":
        return "stop to fire"
    if s["hold"]:
        return "cover hold"
    if s["speed"] is not None and s["speed"] >= 1.0:
        return "walking"
    return "standing still"


def budget(trials, window):
    """Soldier-seconds and rounds per (state, sight) over [0, window) s from the first round."""
    secs = collections.Counter()
    rounds = collections.Counter()
    soldiers = 0
    for tr in trials:
        off = tr.offset
        for idx, samples in tr.samples.items():
            soldiers += 1
            shots = sorted(t for t in tr.unit[idx].get("shot", []))
            ss = [s for s in samples if 0 <= s["t"] - off < window]
            for i, s in enumerate(ss):
                t0 = s["t"] - off
                t1 = (ss[i + 1]["t"] - off) if i + 1 < len(ss) else window
                t1 = min(t1, window)
                key = (state_of(s), "sees" if s["sees"] else "blind")
                secs[key] += t1 - t0
                rounds[key] += sum(1 for x in shots if t0 <= x < t1)
    return secs, rounds, soldiers


def cover_moves(trials, window):
    """Each bCombat cover move begun in [0, window): sight when it began and once settled after it ended."""
    out = []
    for tr in trials:
        off = tr.offset
        for idx, samples in tr.samples.items():
            shots = sorted(tr.unit[idx].get("shot", []))
            moving = False
            start = None
            for i, s in enumerate(samples):
                t = s["t"] - off
                on = s["task"] == "task_move_to_cover" and s["alive"]
                if on and not moving and 0 <= t < window:
                    prev = samples[i - 1] if i > 0 else s
                    start = dict(t=t, sees=prev["sees"], seen=prev["seen"], stance=prev["stance"],
                                 shotsBefore=sum(1 for x in shots if 0 <= x < t), x=prev["x"], y=prev["y"])
                    moving = True
                elif moving and not on:
                    # Settled: the first sample at least 1 s after the move ended, or the last one.
                    later = [q for q in samples[i:] if q["t"] - off >= t + 1.0]
                    q = later[0] if later else samples[-1]
                    end_t = t
                    nxt = [x for x in shots if x >= end_t]
                    out.append(dict(trial=tr, idx=idx, start=start, end_t=end_t, sees=q["sees"], seen=q["seen"],
                                    stance=q["stance"], alive=q["alive"], hold=q["hold"],
                                    dist=math.hypot((q["x"] or 0) - start["x"], (q["y"] or 0) - start["y"]),
                                    shotAfter=(nxt[0] - end_t) if nxt else None))
                    moving = False
            if moving:
                q = samples[-1]
                out.append(dict(trial=tr, idx=idx, start=start, end_t=None, sees=q["sees"], seen=q["seen"],
                                stance=q["stance"], alive=q["alive"], hold=q["hold"],
                                dist=math.hypot((q["x"] or 0) - start["x"], (q["y"] or 0) - start["y"]), shotAfter=None))
    return out


def first_shots(trials):
    """Each soldier's first round after the first incoming round, or None."""
    out = []
    for tr in trials:
        for idx in range(6):
            shots = [x for x in tr.unit[idx].get("shot", []) if x >= 0]
            out.append(min(shots) if shots else None)
    return out


def hits_taken(trials, upto):
    n = 0
    soldiers = 0
    for tr in trials:
        for idx in range(6):
            soldiers += 1
            n += sum(1 for x in tr.unit[idx].get("taken", []) if 0 <= x < upto)
    return n / soldiers if soldiers else float("nan")


def decisions(trials, window):
    """bCombat's reactions in [0, window): cover outcomes, return-fire calls and fire-task requests."""
    cover = collections.Counter()
    ret = collections.Counter()
    tasks = collections.Counter()
    for tr in trials:
        off = tr.offset
        for idx, evs in tr.events.items():
            for t, kind, w in evs:
                if not 0 <= t - off < window:
                    continue
                if kind == "cover":
                    cover[(w[1], w[2])] += 1
                elif kind == "returnfire":
                    ret["visible" if w[0] == "true" else "not visible"] += 1
                elif kind == "task":
                    tasks[(w[0], w[1], w[2])] += 1
                elif kind == "suppress":
                    tasks[("suppress", "-", w[0])] += 1
    return cover, ret, tasks


def report(trials, window, label):
    print(f"\n## {label}: {len(trials)} trials, {6 * len(trials)} soldiers")
    keys = ["first", "firstMean", "firers10", "shots10", "shots30", "shots60", "hits10", "hits30", "hits60",
            "taken10", "taken30", "taken60", "dead10", "dead30", "dead60", "combatS", "downS", "exposed10", "sight10",
            "moved10", "sightEnd", "exposedEnd", "standing0", "speed0"]
    if any("kills60" in t.row for t in trials) and "lethal" in label:
        keys += ["kills10", "kills30", "kills60", "clearS"]
    print("| " + " | ".join(keys) + " |")
    print("|" + "---|" * len(keys))
    print("| " + " | ".join(fmt(mean(num(t.row.get(k)) for t in trials), 2) for k in keys) + " |")
    fs = first_shots(trials)
    fired = sorted(x for x in fs if x is not None)
    if fired:
        q = statistics.quantiles(fired, n=4) if len(fired) > 1 else [fired[0]] * 3
        print(f"\nFirst round per soldier: {len(fired)}/{len(fs)} fired in the window; quartiles {fmt(q[0])} / {fmt(q[1])} / {fmt(q[2])} s;"
              f" by 3 s {sum(x < 3 for x in fired)}, by 5 s {sum(x < 5 for x in fired)}, by 10 s {sum(x < 10 for x in fired)}")
    print(f"Hits taken per soldier: 10 s {fmt(hits_taken(trials, 10), 2)}, 30 s {fmt(hits_taken(trials, 30), 2)}, 60 s {fmt(hits_taken(trials, 60), 2)}")
    secs, rounds, soldiers = budget(trials, window)
    print(f"\nTime budget over the first {window:g} s, soldier-seconds per soldier and rounds per soldier:")
    print("| state | sees: s | sees: rounds | blind: s | blind: rounds |")
    print("|---|---:|---:|---:|---:|")
    states = sorted({k[0] for k in secs}, key=lambda st: -sum(secs[(st, v)] for v in ("sees", "blind")))
    for st in states:
        print(f"| {st} | {fmt(secs[(st, 'sees')] / soldiers, 2)} | {fmt(rounds[(st, 'sees')] / soldiers, 2)} |"
              f" {fmt(secs[(st, 'blind')] / soldiers, 2)} | {fmt(rounds[(st, 'blind')] / soldiers, 2)} |")
    tot_s = sum(secs.values()) / soldiers
    tot_r = sum(rounds.values()) / soldiers
    sees_s = sum(v for k, v in secs.items() if k[1] == "sees") / soldiers
    print(f"| all | {fmt(sees_s, 2)} sees | | {fmt(tot_s - sees_s, 2)} blind | {fmt(tot_r, 2)} rounds |")
    moves = cover_moves(trials, window)
    if moves:
        n = len(moves)
        print(f"\nCover moves begun in the first {window:g} s: {n} ({fmt(n / (6 * len(trials)), 2)} per soldier)")
        print(f"- could see an ambusher where he left: {sum(m['start']['sees'] for m in moves)}/{n};"
              f" exposed there: {sum(m['start']['seen'] for m in moves)}/{n}; had fired before: {sum(m['start']['shotsBefore'] > 0 for m in moves)}/{n}")
        done = [m for m in moves if m["end_t"] is not None]
        print(f"- ended in the window: {len(done)}; settled, could see an ambusher: {sum(m['sees'] for m in done)}/{len(done)};"
              f" exposed: {sum(m['seen'] for m in done)}/{len(done)}; alive: {sum(m['alive'] for m in done)}/{len(done)}")
        aft = [m["shotAfter"] for m in done if m["shotAfter"] is not None]
        print(f"- fired again after the move: {len(aft)}/{len(done)}, median {fmt(statistics.median(aft)) if aft else 'na'} s after it ended;"
              f" mean travel {fmt(mean(m['dist'] for m in moves))} m, mean duration {fmt(mean((m['end_t'] - m['start']['t']) for m in done))} s")
        combos = collections.Counter((m["start"]["sees"], m["sees"]) for m in done)
        print(f"- sight before -> after: sees->sees {combos[(1, 1)]}, sees->blind {combos[(1, 0)]}, blind->sees {combos[(0, 1)]}, blind->blind {combos[(0, 0)]}")
    cover, ret, tasks = decisions(trials, window)
    if cover:
        print("\nCover decisions (outcome, winner) in the window: " + ", ".join(f"{k[0]}/{k[1]} {v}" for k, v in cover.most_common()))
    if ret:
        print("Return-fire checks: " + ", ".join(f"{k} {v}" for k, v in ret.most_common()))
    if tasks:
        print("Task requests (task, priority, admitted): " + ", ".join(f"{'/'.join(k)} {v}" for k, v in tasks.most_common(12)))


def interval(xs, reps=2000, seed=1):
    """Mean and a 95% bootstrap interval over trials."""
    import random
    xs = [x for x in xs if x is not None]
    if not xs:
        return None, None, None
    rnd = random.Random(seed)
    means = sorted(statistics.mean(rnd.choices(xs, k=len(xs))) for _ in range(reps))
    return statistics.mean(xs), means[int(0.025 * reps)], means[int(0.975 * reps) - 1]


def summary(trials, scen, keys):
    """One row per scenario: the mean of each metric over trials, its 95% bootstrap interval, and the mean in each
    build separately (base / head, an A/A check when both builds carry the same addon)."""
    print("| scenario | trials | " + " | ".join(keys) + " |")
    print("|---|---:|" + "---|" * len(keys))
    for sc in scen:
        group = [t for t in trials if t.scenario == sc]
        cells = []
        for k in keys:
            vals = [num(t.row.get(k)) for t in group]
            m, lo, hi = interval(vals)
            per = [mean(num(t.row.get(k)) for t in group if t.build == b) for b in ("base", "head")]
            cells.append(f"{fmt(m)} [{fmt(lo)}, {fmt(hi)}] ({fmt(per[0])}/{fmt(per[1])})")
        print(f"| {sc} | {len(group)} | " + " | ".join(cells) + " |")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("dirs", nargs="+")
    ap.add_argument("--scenario", default="", help="comma-separated substrings of scenario names")
    ap.add_argument("--window", type=float, default=10)
    ap.add_argument("--by-build", action="store_true", help="report base and head separately (an A/A check)")
    ap.add_argument("--summary", default="", help="comma-separated metrics: print one table across scenarios instead")
    args = ap.parse_args()
    trials = read(args.dirs)
    wanted = [w for w in args.scenario.split(",") if w]
    scen = sorted({t.scenario for t in trials if not wanted or any(w in t.scenario for w in wanted)})
    if args.summary:
        summary(trials, scen, args.summary.split(","))
        return 0
    for sc in scen:
        group = [t for t in trials if t.scenario == sc]
        if args.by_build:
            for b in sorted({t.build for t in group}):
                report([t for t in group if t.build == b], args.window, f"{sc} [{b}]")
        else:
            report(group, args.window, sc)


if __name__ == "__main__":
    sys.exit(main())
