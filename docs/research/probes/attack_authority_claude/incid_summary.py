"""Summarise incid probe missions by condition and arm.

    python3 -B incid_summary.py LOG_OR_DIR [...] [--sites]

Per site: subordinate and leader ATTACK share of samples, subordinates ever in ATTACK, first ATTACK, northward
advance, west shots, west hits on east and east hits on west, cover claims (loaded arms).
"""
import sys
from collections import defaultdict
from statistics import mean
from aa_read import ATTACK, load


def site_metrics(m, site, cond, base, horizon=90):
    subs = [m.samples[(site, i)] for i in range(1, 6) if (site, i) in m.samples]
    lead = m.samples[(site, 0)]
    def share(seq):
        s = [st for t, st in seq if t <= horizon]
        return sum(st["cmd"] in ATTACK for st in s) / len(s) if s else 0
    sub_share = mean(share(x) for x in subs)
    ever = sum(1 for x in subs if any(st["cmd"] in ATTACK for t, st in x if t <= horizon))
    first = min((t for x in subs + [lead] for t, st in x if st["cmd"] in ATTACK and t <= horizon), default=None)
    allu = subs + [lead]
    adv = mean(x[-1][1]["pos"][1] - base[1] for x in allu)
    shots = sum(x[-1][1]["shots"] for x in allu)
    hits = sum(x[-1][1]["hitsOut"] for x in allu)
    hin = sum(x[-1][1]["hitsIn"] for x in allu)
    cmds = defaultdict(int)
    for x in allu:
        for t, st in x:
            cmds[st["cmd"] or "-"] += 1
    owner = [r for r in m.rows if r[0] == "o" and r[2][0] == site and r[2][1] == "w"]
    claims = sum(1 for r in owner if r[3][0] == "cover" and r[3][1] == "requested")
    holds = sum(1 for r in owner if r[3][0] == "cover" and r[3][1] in ("holding", "arrived"))
    under = sum(1 for r in owner if r[3][0] == "cover" and r[3][1] == "requested" and r[4] in ATTACK)
    return dict(cond=cond, sub=sub_share, lead=share(lead), ever=ever, first=first, adv=adv, shots=shots,
                hits=hits, hin=hin, cmds=dict(cmds), claims=claims, holds=holds, underAtk=under)


def main(argv):
    show_sites = "--sites" in argv
    paths = [a for a in argv if not a.startswith("--")]
    agg = defaultdict(list)
    for m in load(paths):
        for r in m.kind("site"):
            site, base, cond = r[1], r[2], tuple(r[3])
            met = site_metrics(m, site, cond, base)
            arm = m.mode if "_" not in m.case else m.mode + ":" + m.case.split("_", 1)[1]
            agg[(arm, cond)].append(met)
            if show_sites:
                print(m.mode, m.cycle, site, cond, {k: (round(v, 2) if isinstance(v, float) else v) for k, v in met.items() if k != "cond"})
    print("arm\tcond\tn\tsubAtk\tleadAtk\teverSubs\tfirstAtk\tadvance\tshots\thitsOnEast\thitsOnWest\tclaims\tholds\tclaimsUnderAtk\tcommands")
    for (mode, cond), rows in sorted(agg.items(), key=lambda kv: (kv[0][1], kv[0][0])):
        firsts = [r["first"] for r in rows if r["first"] is not None]
        cm = defaultdict(int)
        for r in rows:
            for k, v in r["cmds"].items():
                cm[k] += v
        tot = sum(cm.values())
        cms = " ".join(f"{k}:{v / tot:.2f}" for k, v in sorted(cm.items(), key=lambda kv: -kv[1]))
        label = f"{cond[0]} atk={'on' if cond[1] else 'off'} wp={'MOVE' if cond[2] else 'none'}{' AWARE-lock' if cond[3] else ''}"
        print("\t".join(str(x) for x in [
            mode, label, len(rows), f"{mean(r['sub'] for r in rows):.2f}", f"{mean(r['lead'] for r in rows):.2f}",
            f"{mean(r['ever'] for r in rows):.1f}", f"{mean(firsts):.1f} ({len(firsts)})" if firsts else "-",
            f"{mean(r['adv'] for r in rows):.0f}", f"{mean(r['shots'] for r in rows):.0f}",
            f"{mean(r['hits'] for r in rows):.0f}", f"{mean(r['hin'] for r in rows):.0f}",
            f"{mean(r['claims'] for r in rows):.1f}", f"{mean(r['holds'] for r in rows):.1f}",
            f"{mean(r['underAtk'] for r in rows):.1f}", cms]))


if __name__ == "__main__":
    main(sys.argv[1:])
