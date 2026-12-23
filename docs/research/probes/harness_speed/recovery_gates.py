"""What v1.25's legacy recovery saw at each of its calls on an attacking squad leader, at two frame caps.

usage: python3 -I recovery_gates.py RUN_DIR...   (runs made with recovery_probe.diff applied to the observer)
BTF_UNSTUCK: t, uid, speed, can_reposition, owner_may_act, own formation leader, suppression <= 25, command free, target not
visible, destination mode, destination distance, command, frame, frame after, command after, mode after, alarm.
BTF_REST: t, uids, per uid [frames at exactly 0, above 0 and below 0.05, below 0.3, faster].
"""
import json
import sys
from collections import Counter, defaultdict
from pathlib import Path

NAMES = ["can_reposition", "owner_may_act", "own_formation_leader", "calm", "command_free", "target_hidden"]


def records(log, tag):
    for line in log.read_text(errors="replace").splitlines():
        if f"[{tag}] " in line:
            raw = line.split(f"[{tag}] ", 1)[1]
            yield json.loads(raw[:raw.rfind("]") + 1].replace('""', '"'))


for arg in sys.argv[1:]:
    run = Path(arg)
    c, rest, gaps, issued, blocked = Counter(), Counter(), [], Counter(), Counter()
    per = []
    for log in sorted(run.glob("*-s*.log")):
        last = {}
        m = Counter()
        for r in records(log, "BTF_UNSTUCK"):
            t, uid, v, *gates = r[:9]
            mode, dist, cmd = r[9:12]
            if t < 20:
                continue
            if uid in last:
                gaps.append(t - last[uid])
            last[uid] = t
            v = float(v)
            m["calls"] += 1
            standing = v < 0.3 and dist > 25 and cmd == "MOVE" and mode in ("LEADER PLANNED", "DoNotPlan")
            if not standing:
                continue
            m["standing"] += 1
            m["zero"] += v == 0
            if v == 0:
                failed = [n for n, g in zip(NAMES, gates) if not g]
                m["issued"] += not failed
                for n in failed:
                    blocked[n] += 1
            else:
                m["tiny"] += v < 0.05
        for r in records(log, "BTF_REST"):
            for counts in r[2]:
                for i, x in enumerate(counts):
                    rest[i] += x
        c.update(m)
        per.append(f"{m['issued']}/{m['standing']}")
    gaps.sort()
    n = max(1, c["standing"])
    still = sum(rest[i] for i in range(3))
    print(f"{run.name}: missions {len(per)}  calls after 20 s {c['calls']}  tick gap median {gaps[len(gaps) // 2]:.2f} s "
          f"[p10 {gaps[len(gaps) // 10]:.2f}, p90 {gaps[len(gaps) * 9 // 10]:.2f}]")
    print(f"  on a call the leader stands on MOVE, destination over 25 m: {c['standing']}; at exactly zero speed {c['zero']} "
          f"({c['zero'] / n:.3f}), above 0 below 0.05 {c['tiny']}; recovery free to issue {c['issued']} ({c['issued'] / n:.3f})")
    print(f"  blocked at zero speed by: {dict(blocked)}")
    print(f"  issued/standing per mission: {' '.join(per)}")
    print(f"  frames of leaders below 0.3 m/s at exactly zero: {rest[0] / max(1, still):.3f} of {still}; all frames {sum(rest.values())}")
