"""Read the [UF] rows of lanes.sqf logs.

    python3 -I docs/research/probes/unseen_fire/read.py lanes LOG [LOG ...]     one line per lane
    python3 -I docs/research/probes/unseen_fire/read.py table KEYS LOG [...]    grouped by comma-separated lane keys

A log's first line is run.py's JSON header, which gives the arm. All times are seconds after the lane's command.
"""
import json
import re
import statistics as st
import sys
from collections import defaultdict

ROW = re.compile(r"\[UF\] (\w+) (.*?)\"?\s*$")
KV = re.compile(r"(\w+)=(\S*)")


def load(path):
    lanes = {}
    with open(path, errors="replace") as fh:
        head = json.loads(fh.readline())
        for line in fh:
            m = ROW.search(line)
            if not m or m.group(1) not in ("cmd", "lane", "log", "tasks", "shots", "sup", "walk", "pulse", "hold", "retry"):
                continue
            kind, v = m.group(1), dict(KV.findall(m.group(2)))
            d = lanes.setdefault(v["lane"], {"arm": head["arm"], "path": path, "shots": [], "sup": []})
            if kind == "shots":
                d["shots"] += [tuple(float(x) for x in s.split(":")) for s in v["s"].split(";") if s]
            elif kind == "sup":
                d["sup"] += [tuple(float(x) for x in s.split(":")) for s in v["s"].split(";") if s]
            elif kind == "log":
                for k in ("cmds", "stance", "mem", "tgt", "dst"):
                    d[k] = [x.split(":") for x in v.get(k, "").split(";") if x]
            elif kind == "retry":
                d.setdefault("retries", []).append(v)
            elif kind == "walk":
                d["disp"] = [int(x) for x in v.get("disp", "").split(";") if x]
            elif kind == "tasks":
                d["tasks"] = [x.split(":") for x in v.get("tasks", "").split(";") if x]
            else:
                d[kind] = v
    return {k: d for k, d in lanes.items() if "cmd" in d and "lane" in d}


def count(d, a, b):
    return sum(a <= s[0] < b for s in d["shots"])


def after(d, key):
    """Transitions of a log from the command on, with the state it was in."""
    seq = [(float(t), v) for t, v in d.get(key, [])]
    past = [v for t, v in seq if t < 0]
    return " ".join([f"[{past[-1]}]" if past else ""] + [f"{t:g}:{v}" for t, v in seq if t >= 0])


def med(xs):
    return st.median(xs) if xs else float("nan")


def lane_line(k, d):
    c, l = d["cmd"], d["lane"]
    s = [x for x in d["shots"] if x[0] >= 0]
    w = [count(d, a, b) for a, b in ((0, 5), (5, 10), (10, 16), (16, 22), (22, 40))]
    burst = [x for x in s if x[0] < 16]
    aim, true = med([x[1] for x in burst]), med([x[2] for x in burst])
    return (f"{d['arm'][:4]} {k:7s} {c['cmd']:8s} {c['cls'][2:14]:12s} {c['rng']:>4s} {c['screen']:5s} stale={c['stale'][0]} prior={c['prior']} pre={c['pre'] or '-'}"
            f" act={c['act']}@{l['ivt']} | seen {c['seenAge']}s memOff {c['memOff']} view {c['view']} | rounds 0-5,5-10,10-16,16-22,22+ {w}"
            f" first {min([x[0] for x in s], default=-1):.1f} miss aim {aim:.1f} true {true:.1f} | {l['strikes'] or '-'} | sup {l['sup']} lv {l['lvMax']} gs {l['gsMax']}"
            f" | rel {l['reloads'] or '-'} | first2 {l['first2']} disp {l['maxDisp']} back {l['backDisp']} slot {l['slot']} prone {l['prone']}"
            f" off={l['off'] or '-'} mode={l['mode']} | {after(d, 'cmds')} | {after(d, 'tasks')} | {after(d, 'tgt')}")


def main():
    mode, *rest = sys.argv[1:]
    if mode == "lanes":
        for p in rest:
            for k, d in sorted(load(p).items(), key=lambda kv: [int(x) for x in re.findall(r"\d+", kv[0])]):
                print(lane_line(k, d))
    elif mode == "table":
        keys = rest[0].split(",")
        groups = defaultdict(list)
        for p in rest[1:]:
            for d in load(p).values():
                groups[(d["arm"],) + tuple(d["cmd"].get(k, d["lane"].get(k, "?")) for k in keys)].append(d)
        print("| arm | " + " | ".join(keys) + " | n | fired | rounds 0-5 s | 5-10 | 10-16 | first round s | off the aim m | off the man m | passes on him | fps, ratio |")
        print("|" + " --- |" * (len(keys) + 11))
        for g, ds in sorted(groups.items()):
            r = lambda a, b: f"{st.mean(count(d, a, b) for d in ds):.1f}"
            burst = [[x for x in d["shots"] if 0 <= x[0] < 16] for d in ds]
            firsts = [min(x[0] for x in b) for b in burst if b]
            print("| " + " | ".join(g) + f" | {len(ds)} | {sum(bool(b) for b in burst)} | {r(0, 5)} | {r(5, 10)} | {r(10, 16)} | {med(firsts):.1f} |"
                  f" {med([x[1] for b in burst for x in b]):.1f} | {med([x[2] for b in burst for x in b]):.1f} | {st.mean(int(d['lane']['sup']) for d in ds):.1f} |"
                  f" {min(int(d['lane']['fps']) for d in ds)}, {min(float(d['lane']['ratio']) for d in ds):.2f} |")


if __name__ == "__main__":
    main()
