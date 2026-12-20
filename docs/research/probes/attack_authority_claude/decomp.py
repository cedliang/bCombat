#!/usr/bin/env python3
"""What precedes each ATTACK onset on incidence logs (aa_incid.sqf) from loaded arms with command logging.

Usage: decomp.py LOG_OR_DIR...

An onset is a sample in ATTACK after one that was not, for a living west soldier. For each onset, the nearest
earlier bCombat call on the same soldier within WINDOW s: a fire-task engage step ("fe"), a reveal that raised
knowledge ("rv"), a suppressive burst ("su") or an initiative hand-back ("hb"). "sync" counts engage steps whose
own command changed to ATTACK inside the call. Leader state at the onset separates a leader that was itself
attacking. Conditions as in incid_summary.py.
"""
import sys
from collections import defaultdict

import aa_read

ATTACK = aa_read.ATTACK
WINDOW = 2.0


def label(cond):
    return f"{cond[0]} atk={'on' if cond[1] else 'off'} wp={'MOVE' if cond[2] else 'none'}{' AWARE' if cond[3] else ''}"


def main(paths):
    agg = defaultdict(lambda: defaultdict(int))
    for m in aa_read.load(paths):
        if not m.case.startswith("incid") or not m.loaded:
            continue
        arm = m.mode if "_" not in m.case else m.mode + ":" + m.case.split("_", 1)[1]
        calls = defaultdict(list)
        for kind in ("fe", "rv", "su", "hb"):
            for r in m.kind(kind):
                if r[2][1] == "w":
                    calls[(r[2][0], r[2][2])].append((r[1], kind, r))
        for r in m.kind("site"):
            site, cond = r[1], tuple(r[3])
            a = agg[(arm, label(cond))]
            lead = m.samples.get((site, 0), [])
            for i in range(6):
                smp = m.samples.get((site, i), [])
                prev = None
                for t, st in smp:
                    if not st["alive"]:
                        break
                    on = st["cmd"] in ATTACK
                    if on and prev is False:
                        a["onsets"] += 1
                        a["leader" if i == 0 else "subordinate"] += 1
                        if i:
                            ls = next((s2 for t2, s2 in reversed(lead) if t2 <= t), None)
                            a["sub, leader attacking"] += bool(ls and ls["cmd"] in ATTACK)
                        before = [c for c in calls[(site, i)] if t - WINDOW <= c[0] <= t]
                        kinds = {c[1] for c in before}
                        for k in ("fe", "rv", "su", "hb"):
                            a[k] += k in kinds
                        a["none"] += not kinds
                        a["sync"] += any(c[1] == "fe" and c[2][4] in ATTACK and c[2][3] not in ATTACK for c in before)
                    prev = on
    cols = ["onsets", "leader", "subordinate", "sub, leader attacking", "fe", "sync", "rv", "su", "hb", "none"]
    print("\t".join(["arm", "condition"] + cols))
    for (arm, cond), a in sorted(agg.items(), key=lambda kv: (kv[0][1], kv[0][0])):
        print("\t".join([arm, cond] + [str(a[c]) for c in cols]))


if __name__ == "__main__":
    main(sys.argv[1:])
