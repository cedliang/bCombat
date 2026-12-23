"""Does the head arm differ from the base arm when both run the same build? Same-build 24 against 24 runs, pair by pair.

usage: python3 -I arms.py LABEL=RUN_DIR[,RUN_DIR...] ...
For each group: share of living attackers standing still (below 0.3 m/s) after 20 s and after 90 s, head minus base, and
second launched minus first. Printed per run and pooled: mean, standard error, pairs higher. Then a sign-flip p over pairs.
"""
import json
import random
import re
import statistics as st
import sys
from pathlib import Path

TICK = re.compile(r'\[BTF_TICK\] (\[.*\])"')


def shares(path, froms=(20, 90)):
    live, still = [0] * len(froms), [0] * len(froms)
    for line in path.read_text(errors="replace").splitlines():
        m = TICK.search(line)
        if not m:
            continue
        t, _, men = json.loads(m.group(1).replace('""', '"'))
        for i, a in enumerate(froms):
            if t >= a:
                for u in men:
                    if u[11] == 1 and u[0] < 24:
                        live[i] += 1
                        still[i] += u[4] < 0.3
    return [s / n if n else None for s, n in zip(still, live)]


def flip_p(d, n=100000):
    rng, obs = random.Random(1), abs(st.mean(d))
    return (sum(abs(st.mean([x if rng.random() < .5 else -x for x in d])) >= obs - 1e-12 for _ in range(n)) + 1) / (n + 1)


def text(d):
    se = st.stdev(d) / len(d) ** 0.5 if len(d) > 1 else float("nan")
    return f"{st.mean(d):+.3f} (se {se:.3f}, {sum(x > 0 for x in d)}/{len(d)})"


for arg in sys.argv[1:]:
    label, runs = arg.split("=", 1)
    pool, order = [[], []], [[], []]
    for run in map(Path, runs.split(",")):
        first = {}
        if (run / "schedule.json").is_file():
            first = {p["pair_index"]: p["first_build"] for p in json.loads((run / "schedule.json").read_text())["planned_pair_order"]}
        mine = [[], []]
        for base in sorted(run.glob("base-s*.log")):
            n = int(base.stem.split("-s")[1])
            for i, (b, h) in enumerate(zip(shares(base), shares(run / f"head-s{n}.log"))):
                if b is not None and h is not None:
                    mine[i].append(h - b)
                    order[i].append((h - b) if first.get(n, "base") == "base" else (b - h))
        print(f"  {label} {run.name}: after 20 s {text(mine[0])}   after 90 s {text(mine[1])}")
        for i in (0, 1):
            pool[i] += mine[i]
    print(f"{label} pooled, {len(pool[0])} pairs: head - base after 20 s {text(pool[0])} p={flip_p(pool[0]):.2f}   "
          f"after 90 s {text(pool[1])} p={flip_p(pool[1]):.2f}\n"
          f"   second - first after 20 s {text(order[0])}   after 90 s {text(order[1])}")
