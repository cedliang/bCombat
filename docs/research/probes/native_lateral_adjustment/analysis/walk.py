"""Summarise [wl] rows from walk_lean probes. Usage: python3 walk.py <rpt>..."""
import sys
from collections import defaultdict
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from sqfrows import rows


def runs(path, tag="wl"):
    out, cur = [], None
    for _, r in rows(path, tag):
        if not isinstance(r, list) or not r:
            continue
        if r[0] == "lane" and int(r[1]) == 0:
            cur = defaultdict(list)
            out.append(cur)
        if cur is not None:
            cur[r[0]].append(r)
    return out


def sc(b):
    return sum(1 for x in b[:3] if x)


def lane_summary(run, i, lo=12.0, hi=32.0):
    P = [p for p in run["p"] if int(p[1]) == i]
    S = [s for s in run["shot"] if int(s[1]) == i and lo <= s[2] < hi]
    K = [s for s in run["link"] if int(s[1]) == i and lo <= s[2] < hi]
    A = {a[3]: a for a in run["act"] if int(a[1]) == i}
    Pw = [p for p in P if lo <= p[2] < hi]
    n = max(1, len(Pw))
    arr = A.get("arrived")
    lean = A.get("lean")
    return dict(
        land=arr[5][:2] if arr else None,
        t_arr=round(arr[2] - lo, 2) if arr else None,
        t_lean=round(lean[2] - lo, 2) if lean else None,
        done=arr[6] if arr else None,
        final=P[-1][4][:2],
        anim=P[-1][3][-16:],
        prot=sum(1 for p in Pw if p[6] > 0.5 and sc(p[8]) >= 2) / n,
        three=sum(1 for p in Pw if p[6] > 0.5 and sc(p[8]) == 3) / n,
        exp=sum(1 for p in Pw if p[6] > 0.5 and sc(p[8]) < 2) / n,
        shots=len(S), pshots=sum(1 for s in S if sc(s[3]) >= 2),
        links=len(K), plinks=sum(1 for s in K if sc(s[3]) >= 2), tlinks=sum(1 for s in K if sc(s[3]) == 3),
        first=round(K[0][2] - lo, 2) if K else None,
        firstp=next((round(s[2] - lo, 2) for s in K if sc(s[3]) >= 2), None),
    )


def main():
    agg = defaultdict(list)
    for path in sys.argv[1:]:
        for k, run in enumerate(runs(path)):
            for r in run["lane"]:
                _, i, arm, side, rel, tgt = r
                L = lane_summary(run, int(i))
                key = (side, tuple(rel), arm)
                agg[key].append(L)
                print(f"r{k} {side[0]} {rel} {arm:<5} tgt={round(tgt[0],3)} land={L['land']} t_arr={L['t_arr']} lean={L['t_lean']} "
                      f"final={L['final']} {L['anim']} prot={L['prot']:.2f} three={L['three']:.2f} exp={L['exp']:.2f} "
                      f"links={L['links']}/{L['plinks']}/{L['tlinks']} first={L['first']} firstProt={L['firstp']}")
    print("\n== aggregate")
    for key in sorted(agg):
        Ls = agg[key]
        m = lambda f: sum(L[f] for L in Ls) / len(Ls)
        resp = sum(1 for L in Ls if L["plinks"] > 0)
        print(f"{key[0][0]} {list(key[1])} {key[2]:<5} n={len(Ls)} responders={resp} prot={m('prot'):.2f} three={m('three'):.2f} exp={m('exp'):.2f} "
              f"links={m('links'):.1f} prot={m('plinks'):.1f} three={m('tlinks'):.1f} lands={[L['land'][0] if L['land'] else None for L in Ls]} "
              f"firstProt={[L['firstp'] for L in Ls]}")


if __name__ == "__main__":
    main()
