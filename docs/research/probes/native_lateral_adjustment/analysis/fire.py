"""Summarise [nf] rows from lean_fire probes.

Usage: python3 fire.py <rpt> [<rpt>...]
"""
import sys
from collections import defaultdict
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from sqfrows import rows


def runs(path):
    """Split rows into runs: a lane row with id 0 starts a new run."""
    out = []
    cur = None
    for _, r in rows(path, "nf"):
        if not isinstance(r, list) or not r:
            continue
        if r[0] == "lane" and int(r[1]) == 0:
            cur = defaultdict(list)
            out.append(cur)
        if cur is not None:
            cur[r[0]].append(r)
    return out


def screened(body):
    return sum(1 for b in body[:3] if b)


def short(a):
    a = a.lower()
    if a.startswith("aadjpknlmstpsraswrfld") and "_amov" in a:
        return "out"
    if a.startswith("aadjpknlmstpsraswrfld"):
        return "adjK" + ("R" if a.endswith("right") else "L")
    if a.startswith("aadjpercmstpsraswrfld"):
        return "adjS" + ("R" if a.endswith("right") else "L")
    if a == "amovpknlmstpsraswrfldnon":
        return "kneel"
    if a.startswith("amovpknlmstpsraswrfldnon_aadj"):
        return "in" + ("R" if a.endswith("right") else "L")
    if a.startswith("aadjpknlmstpsraswrfld") and "_amov" in a:
        return "out"
    return a[:28]


def summarise(run, window=(12.0, 32.0)):
    lanes = {}
    for r in run["lane"]:
        _, i, arm, off, side, opp, mn, mx, edge, start = r
        lanes[int(i)] = dict(arm=arm, off=off, side=side, edge=edge, start=start)
    for i, L in lanes.items():
        P = [p for p in run["p"] if int(p[1]) == i]
        S = [s for s in run["shot"] if int(s[1]) == i]
        K = [s for s in run["link"] if int(s[1]) == i]
        A = [a for a in run["act"] if int(a[1]) == i]
        lo, hi = window
        Pw = [p for p in P if lo <= p[2] < hi]
        Sw = [s for s in S if lo <= s[2] < hi]
        Kw = [s for s in K if lo <= s[2] < hi]
        L["pre_view"] = sum(1 for p in P if 10 <= p[2] < 12 and p[6] > 0.5)
        L["n"] = len(Pw)
        L["view"] = sum(1 for p in Pw if p[6] > 0.5) / max(1, len(Pw))
        L["pview"] = sum(1 for p in Pw if p[6] > 0.5 and screened(p[8]) >= 2) / max(1, len(Pw))
        L["exp"] = sum(1 for p in Pw if screened(p[8]) == 0 and p[6] > 0.5) / max(1, len(Pw))
        L["shots"] = len(Sw)
        L["pshots"] = sum(1 for s in Sw if screened(s[4]) >= 2)
        L["links"] = len(Kw)
        L["plinks"] = sum(1 for s in Kw if screened(s[4]) >= 2)
        L["first_shot"] = (Sw[0][2] - lo) if Sw else None
        L["first_link"] = (Kw[0][2] - lo) if Kw else None
        L["shots_pre"] = sum(1 for s in S if s[2] < lo)
        fin = [p for p in P if p[2] >= hi - 0.5]
        L["resid"] = fin[-1][4][0] if fin else None
        tl = []
        for p in P:
            if p[2] < lo - 0.5:
                continue
            a = short(p[3])
            if not tl or tl[-1][1] != a:
                tl.append((round(p[2] - lo, 1), a))
        L["tl"] = tl
        L["shot_anims"] = sorted({short(s[3]) for s in Sw})
        L["acts"] = [(round(a[2] - lo, 2), a[3]) for a in A]
        L["kage"] = [p[9] for p in Pw[::20]]
    return lanes


def main():
    allr = []
    for path in sys.argv[1:]:
        for k, run in enumerate(runs(path)):
            allr.append((path.rsplit("/", 1)[-1], k, summarise(run)))
    agg = defaultdict(list)
    for name, k, lanes in allr:
        for i, L in sorted(lanes.items()):
            agg[(L["side"], L["off"], L["arm"])].append(L)
            fs = "-" if L["first_shot"] is None else f"{L['first_shot']:.1f}"
            fl = "-" if L["first_link"] is None else f"{L['first_link']:.1f}"
            print(f"{name} r{k} {L['side'][0]} x={L['off']:<5} {L['arm']:<5} pre{L['pre_view']:>2} "
                  f"view={L['view']:.2f} prot={L['pview']:.2f} exp={L['exp']:.2f} "
                  f"shots={L['shots']:>2}/{L['pshots']:<2} links={L['links']:>2}/{L['plinks']:<2} "
                  f"first={fs}/{fl} pre={L['shots_pre']} resid={L['resid']} "
                  f"anims={','.join(L['shot_anims'])}")
            print("      tl:", " ".join(f"{t}:{a}" for t, a in L["tl"]))
    print("\n== aggregate (mean over runs): view prot exp shots/protected links/protected first-shot")
    for key in sorted(agg):
        Ls = agg[key]
        m = lambda f: sum(L[f] for L in Ls) / len(Ls)
        fs = [L["first_shot"] for L in Ls if L["first_shot"] is not None]
        print(f"{key[0][0]} x={key[1]:<5} {key[2]:<5} n={len(Ls)} view={m('view'):.2f} prot={m('pview'):.2f} "
              f"exp={m('exp'):.2f} shots={m('shots'):.1f}/{m('pshots'):.1f} links={m('links'):.1f}/{m('plinks'):.1f} "
              f"first={[round(x, 1) for x in fs]} resid={[L['resid'] for L in Ls]}")


if __name__ == "__main__":
    main()
