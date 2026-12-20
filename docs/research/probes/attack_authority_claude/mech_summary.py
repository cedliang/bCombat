"""Summarise mech_* probe missions, one row per site.

    python3 -B mech_summary.py LOG_OR_DIR [...] [--trace]

rel: from the intervention (t0) to undo (t0+9) and after undo (to t0+18): share of samples in ATTACK, commands seen,
     closest approach and final distance to the sideways point, shots fired, attack and assigned target retention,
     whether ATTACK returned after undo.
pre: subject vs sibling ATTACK share after reveal, first ATTACK time, shots.
ind: subject vs sibling ATTACK share before (0-6 s) and after (6-26 s) the stimulus.
"""
import sys
from collections import defaultdict
from aa_read import ATTACK, load, runs, dist


def share(samples, t0, t1, pred):
    s = [st for t, st in samples if t0 <= t < t1]
    return (sum(1 for st in s if pred(st)) / len(s)) if s else float("nan"), len(s)


def shots(samples, t0, t1):
    s = [st["shots"] for t, st in samples if t0 <= t < t1]
    return (s[-1] - s[0]) if len(s) > 1 else 0


def cmds(samples, t0, t1):
    return " ".join(f"{v or '-'}@{a - t0:.1f}" for v, a, b in runs([(t, st["cmd"]) for t, st in samples if t0 <= t < t1]))


def rel(m, trace):
    out = []
    quals = {r[1]: r for r in m.kind("qual")}
    moves = {r[2]: r for r in m.kind("move")}
    acts = defaultdict(list)
    for r in m.kind("act"):
        acts[r[2]].append(r)
    for site in sorted(quals):
        q = quals[site]
        plan = next(r[5] for r in m.kind("site") if r[1] == site)
        if not q[2]:
            out.append([m.cycle, site, plan, "no qualifying ATTACK"])
            continue
        t0, si = q[3], q[4]
        smp = m.samples[(site, si)]
        target = moves[site][4] if site in moves else None
        a_on, n_on = share(smp, t0 + 0.3, t0 + 9, lambda st: st["cmd"] in ATTACK)
        a_off, n_off = share(smp, t0 + 9.5, t0 + 18, lambda st: st["cmd"] in ATTACK)
        keep_atk, _ = share(smp, t0 + 0.3, t0 + 9, lambda st: st["atk"] == 0)
        keep_asg, _ = share(smp, t0 + 0.3, t0 + 9, lambda st: st["asg"] == 0)
        know, _ = share(smp, t0 + 0.3, t0 + 9, lambda st: st["know"] >= 1.5)
        d = [(t, dist(st["pos"], target)) for t, st in smp if t0 <= t <= t0 + 30] if target else []
        arr = next((t - t0 for t, x in d if x < 2), None)
        lead = m.samples.get((site, 0), [])
        lead_atk, _ = share(lead, t0 + 0.3, t0 + 9, lambda st: st["cmd"] in ATTACK)
        def ucm(x):
            return next((st["ucm"] for t, st in x if t >= t0 + 8), "?")
        start = dist(next(st["pos"] for t, st in smp if t >= t0), target) if target else float("nan")
        dmin = min((x for _, x in d), default=float("nan"))
        dend = d[-1][1] if d else float("nan")
        moved = max((dist(st["pos"], smp[0][1]["pos"]) for t, st in smp if t0 <= t <= t0 + 9), default=0)
        sib = [i for (s2, i) in m.samples if s2 == site and i not in (0, si)]
        sib_atk = sum(share(m.samples[(site, i)], t0 + 0.3, t0 + 9, lambda st: st["cmd"] in ATTACK)[0] for i in sib) / max(1, len(sib))
        stop30, _ = share(smp, t0 + 1.5, t0 + 30, lambda st: st["cmd"] == "STOP")
        ret = next((t - t0 for t, st in smp if t >= t0 + 1.5 and st["cmd"] in ATTACK), None)
        far = max((dist(st["pos"], next(s2["pos"] for t2, s2 in smp if t2 >= t0)) for t, st in smp if t >= t0), default=0)
        row = [m.cycle, site, plan, f"{a_on:.2f}", f"{a_off:.2f}", f"{sib_atk:.2f}", f"{keep_atk:.2f}", f"{keep_asg:.2f}",
               f"{know:.2f}", f"{start:.1f}", f"{dmin:.1f}", f"{dend:.1f}", shots(smp, t0, t0 + 9), shots(smp, t0 + 9, t0 + 30),
               f"{stop30:.2f}", "-" if ret is None else f"{ret:.1f}", f"{far:.1f}", "-" if arr is None else f"{arr:.1f}",
               f"{lead_atk:.2f}", ucm(smp) + "/" + ",".join(ucm(m.samples[(site, i)]) for i in sib)]
        if trace:
            row.append(cmds(smp, t0 - 0.5, t0 + 30))
        out.append(row)
    head = ["cyc", "site", "plan", "atk_on", "atk_after", "sibAtk", "keepAtkT", "keepAsgT", "know", "d0", "dmin", "d9",
            "shots_on", "shots_after", "stop", "atkBack", "maxDisp", "arrive", "ldrAtk", "ucm8"] + (["commands"] if trace else [])
    return head, out


def pre(m, trace):
    if m.case.split("_")[2] in ("c", "d"):
        return pre_all(m, trace)
    out = []
    rev = {r[1]: r[2] for r in m.kind("reveal")}
    for r in m.kind("site"):
        site, plan = r[1], r[5]
        t0 = rev.get(site)
        if t0 is None:
            continue
        subj = m.samples[(site, 1)]
        a_s, _ = share(subj, t0, t0 + 25, lambda st: st["cmd"] in ATTACK)
        sib = [share(m.samples[(site, i)], t0, t0 + 25, lambda st: st["cmd"] in ATTACK)[0] for i in (2, 3)]
        first = next((t - t0 for t, st in subj if t >= t0 and st["cmd"] in ATTACK), None)
        firsts = [next((t - t0 for t, st in m.samples[(site, i)] if t >= t0 and st["cmd"] in ATTACK), None) for i in (2, 3)]
        moved = max(dist(st["pos"], subj[0][1]["pos"]) for t, st in subj)
        sib_moved = [max(dist(st["pos"], m.samples[(site, i)][0][1]["pos"]) for t, st in m.samples[(site, i)]) for i in (2, 3)]
        row = [m.cycle, site, plan, f"{a_s:.2f}", "/".join(f"{x:.2f}" for x in sib),
               "-" if first is None else f"{first:.1f}", "/".join("-" if x is None else f"{x:.1f}" for x in firsts),
               shots(subj, t0, t0 + 25), "/".join(str(shots(m.samples[(site, i)], t0, t0 + 25)) for i in (2, 3)),
               f"{moved:.1f}", "/".join(f"{x:.1f}" for x in sib_moved)]
        if trace:
            row.append(cmds(subj, t0 - 1, t0 + 25))
        out.append(row)
    head = ["cyc", "site", "plan", "subjAtk", "sibAtk", "subjFirst", "sibFirst", "subjShots", "sibShots", "subjMoved",
            "sibMoved"] + (["commands"] if trace else [])
    return head, out


def pre_all(m, trace):
    out = []
    rev = {r[1]: r[2] for r in m.kind("reveal")}
    for r in m.kind("site"):
        site, plan = r[1], r[5]
        t0 = rev.get(site)
        if t0 is None:
            continue
        subs = [m.samples[(site, i)] for i in (1, 2, 3)]
        a = [share(x, t0, t0 + 25, lambda st: st["cmd"] in ATTACK)[0] for x in subs]
        lead, _ = share(m.samples[(site, 0)], t0, t0 + 25, lambda st: st["cmd"] in ATTACK)
        n_att = sum(1 for x in a if x > 0)
        sh = sum(shots(x, t0, t0 + 25) for x in subs)
        hits = sum((x[-1][1]["hitsOut"] - next(st["hitsOut"] for t, st in x if t >= t0)) for x in subs)
        moved = [max(dist(st["pos"], x[0][1]["pos"]) for t, st in x) for x in subs]
        row = [m.cycle, site, plan, f"{sum(a) / 3:.2f}", n_att, f"{lead:.2f}", sh, hits, "/".join(f"{x:.0f}" for x in moved)]
        if trace:
            row.append(" | ".join(cmds(x, t0 - 1, t0 + 25) for x in subs))
        out.append(row)
    head = ["cyc", "site", "plan", "subAtk", "nSubAtk", "leadAtk", "subShots", "subHits", "moved"] + (["commands"] if trace else [])
    return head, out


def ind(m, trace):
    out = []
    rev = {r[1]: r[2] for r in m.kind("reveal")}
    for r in m.kind("site"):
        site, plan = r[1], r[5]
        t0 = rev.get(site)
        if t0 is None:
            continue
        subj = m.samples[(site, 1)]
        before, _ = share(subj, t0, t0 + 6, lambda st: st["cmd"] in ATTACK)
        after, _ = share(subj, t0 + 6.5, t0 + 26, lambda st: st["cmd"] in ATTACK)
        sib = [share(m.samples[(site, i)], t0 + 6.5, t0 + 26, lambda st: st["cmd"] in ATTACK)[0] for i in (2, 3)]
        lead, _ = share(m.samples[(site, 0)], t0 + 6.5, t0 + 26, lambda st: st["cmd"] in ATTACK)
        moved = max(dist(st["pos"], subj[0][1]["pos"]) for t, st in subj)
        row = [m.cycle, m.case, site, plan, f"{before:.2f}", f"{after:.2f}", "/".join(f"{x:.2f}" for x in sib), f"{lead:.2f}",
               shots(subj, t0 + 6, t0 + 26), f"{moved:.1f}"]
        if trace:
            row.append(cmds(subj, t0 + 5, t0 + 26))
        out.append(row)
    head = ["cyc", "case", "site", "plan", "before", "after", "sibAfter", "leader", "shots", "moved"] + (["commands"] if trace else [])
    return head, out


def main(argv):
    trace = "--trace" in argv
    paths = [a for a in argv if not a.startswith("--")]
    by = defaultdict(list)
    for m in load(paths):
        kind = m.case.split("_")[1]
        head, rows = {"rel": rel, "pre": pre, "ind": ind}[kind](m, trace)
        by[(kind, m.mode, tuple(head))].extend(rows)
    for (kind, mode, head), rows in by.items():
        print(f"\n## {kind} {mode}")
        rows.sort(key=lambda r: (str(r[2]), r[0]))
        print("\t".join(head))
        for r in rows:
            print("\t".join(str(x) for x in r))


if __name__ == "__main__":
    main(sys.argv[1:])
