"""Tables of the order-delay probes from their logs (run.py). Standard library only.

    python3 docs/research/probes/order_delay/read.py orders LOG...    # by situation and by who gives the order, a column per arm
    python3 docs/research/probes/order_delay/read.py walks LOG...
    python3 docs/research/probes/order_delay/read.py fight LOG...
"""
import collections
import json
from pathlib import Path
from statistics import median
import sys

WINDOW = 20


def rows(paths, tag):
    for path in paths:
        lines = Path(path).read_text(errors="replace").splitlines()
        meta = json.loads(lines[0])
        if "[BCOMBAT_TEST] PASS test_probe" not in "\n".join(lines[-5:]):
            sys.exit(f"{path}: the probe did not pass")
        for line in lines[1:]:
            if tag + " [" in line:
                yield meta, json.loads(line.split(tag + " ", 1)[1])


def late(value):
    value = float(value)
    return None if value < 0 or value > WINDOW else value


def cell(times):
    """n, median with "never" as the slowest, share over 3 s and share over 5 s."""
    n = len(times)
    if not n:
        return "-"
    ranked = sorted(WINDOW + 1 if t is None else t for t in times)
    mid = median(ranked)
    over = [sum(t > limit for t in ranked) / n for limit in (3, 5, 10)]
    return f"{n:3d}  {'never' if mid > WINDOW else format(mid, '5.2f')}  {over[0]:4.0%} {over[1]:4.0%} {over[2]:4.0%}"


def orders(paths):
    data = collections.defaultdict(list)
    arms = []
    unfired = collections.Counter()
    for meta, row in rows(paths, "[OD]"):
        arm = meta["case"]
        if arm not in arms:
            arms.append(arm)
        if not row[2]:
            unfired[arm, row[0]] += 1
            continue
        case, order, _, state, times, shots, before, *hits = row
        data[arm].append(dict(case=case, order=order, attack=state[5].startswith("ATTACK"), paused=state[1], look=state[2], held=state[3],
                              task=state[0], plan=late(times[0]), one=late(times[1]), three=late(times[2]), fast=late(times[3]),
                              pause=late(times[4]), shots=shots, before=before,
                              hits=hits[0] if hits else None))
    print("never fired, so no order:", dict(unfired))

    def table(title, keys, pick, field):
        print(f"\n{title}\n{'':26s}" + "".join(f"{arm:>32s}" for arm in arms))
        for key in keys:
            print(f"{key:26s}" + "".join(f"{cell([r[field] for r in data[arm] if pick(r, key)]):>32s}" for arm in arms))
    cases = ["idle", "fire", "mg", "duel", "wall"]
    head = "(n, median, share over 3, 5 and 10 s)"
    for field, name in (("one", "gone 1 m"), ("three", "gone 3 m")):
        table(f"No ATTACK at the order: {name} {head}", cases, lambda r, k: not r["attack"] and r["case"] == k, field)
    table(f"ATTACK at the order: gone 1 m {head}", cases[1:], lambda r, k: r["attack"] and r["case"] == k, "one")
    combos = [f"{c} {o}" for c in ("idle", "firing") for o in ("doMove", "commandMove", "player", "waypoint")]
    table(f"No ATTACK, by order: gone 1 m {head}", combos,
          lambda r, k: not r["attack"] and r["order"] == k.split()[1] and (r["case"] == "idle") == (k.split()[0] == "idle"), "one")
    states = {"fire pause": lambda r: r["paused"], "cover stop, no pause": lambda r: not r["paused"] and r["held"],
              "fire task, neither": lambda r: not r["paused"] and not r["held"] and r["task"].endswith("task_fire"),
              "no task": lambda r: not r["paused"] and not r["held"] and r["task"] == ""}
    table(f"No ATTACK, firing, by the mod's state at the order: gone 1 m {head}", states,
          lambda r, k: not r["attack"] and r["case"] != "idle" and states[k](r), "one")
    table("No ATTACK, in a fire pause at the order: the pause ends after", cases[1:],
          lambda r, k: not r["attack"] and r["paused"] and r["case"] == k, "pause")
    for field, name in (("before", "Rounds fired"), ("hits", "Rounds that struck the enemy")):
        print(f"\n{name} between the order and the first metre, mean (no ATTACK)\n{'':26s}" + "".join(f"{arm:>12s}" for arm in arms))
        for case in cases[1:]:
            print(f"{case:26s}" + "".join(
                f"{sum(r[field] for r in some) / len(some):12.1f}"
                if (some := [r for r in data[arm] if r["case"] == case and not r["attack"] and r[field] is not None]) else f"{'-':>12s}"
                for arm in arms))


def walks(paths):
    data = collections.defaultdict(list)
    for meta, row in rows(paths, "[OW]"):
        data[meta["case"], row[0]].append(row)
    for key, group in sorted(data.items()):
        good = [r for r in group if r[1] and r[2] in ("raw", "shift")]
        start = [late(r[4][0]) for r in good]
        gone = [late(r[4][1]) for r in good]
        known = sorted(t for t in gone if t is not None)
        print(f"{key}: {len(group)} lanes, {len(good)} given a walk {dict(collections.Counter(str(r[3]) for r in good).most_common(3))}\n"
              f"   0.15 m: never {sum(t is None for t in start)}, over 1.5 s {sum(t is not None and t > 1.5 for t in start)}, over 4 s {sum(t is not None and t > 4 for t in start)}\n"
              f"   0.5 m: never {sum(t is None for t in gone)}, over 1.5 s {sum(t is not None and t > 1.5 for t in gone)}, median {median(known) if known else None}, "
              f"slowest {known[-3:]}; lanes that never did {[r[8] for r in good if late(r[4][1]) is None]}; ordered again {sum(r[9] for r in good)}, "
              f"of whom started {sum(r[9] and late(r[4][1]) is not None for r in good)}; fired {sum(r[7] > 0 for r in good)}; end to goal median {median(float(r[6]) for r in good) if good else None}")


def fight(paths):
    data = collections.defaultdict(list)
    for meta, row in rows(paths, "[OF]"):
        data[meta["case"]].append(row)
    for arm, group in data.items():
        print(f"\n{arm}: {len(group)} orders")
        kinds = {"all": lambda r: True, "under ATTACK": lambda r: r[1][5].startswith("ATTACK"),
                 "not under ATTACK": lambda r: not r[1][5].startswith("ATTACK"),
                 "  had fired within 2 s": lambda r: not r[1][5].startswith("ATTACK") and 0 <= float(r[2]) <= 2,
                 "  had not": lambda r: not r[1][5].startswith("ATTACK") and not 0 <= float(r[2]) <= 2,
                 "  in a fire pause": lambda r: not r[1][5].startswith("ATTACK") and r[1][1],
                 "  first order": lambda r: not r[1][5].startswith("ATTACK") and r[6] == 1}
        for name, pick in kinds.items():
            some = [r for r in group if pick(r)]
            whole = [r for r in some if r[5] or late(r[3][1]) is not None]  # he lived through the window, or had gone before
            print(f"  {name:26s} {len(some):4d} orders, {len(whole)} judged; gone 1 m: {cell([late(r[3][1]) for r in whole])}")


if __name__ == "__main__":
    {"orders": orders, "walks": walks, "fight": fight}[sys.argv[1]](sys.argv[2:])
