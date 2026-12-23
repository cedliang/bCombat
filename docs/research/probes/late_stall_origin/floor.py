"""Every measure the report rests on, per arm, against the difference master shows from itself.

    python3 -I floor.py CONTROL_RUN LABEL=RUN_DIR[:swap] ...      one cap at a time; swap for a run whose base is the arm

Per measure: mean paired difference (arm minus master), its standard error, their ratio, pairs lower. The control line is
its second side minus its first. "All master" compares the arm's missions with every master mission given, control included,
by the share of random splits of all missions whose difference is at least as large (two-sided, 20,000 splits).
"""
import csv, random, statistics as st, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from panel_read import *
random.seed(3)
NAMES = {'share': 'attackers still, after 20 s', 'share90': 'attackers still, after 90 s', 'aSustStp': 'sustained stops (aSustStp)', 'all_s': 'leader stall, s a mission', 'lag_s': 'lagging leader stands, s a mission',
         'p_s': "real leader's free pauses of 10 s+, s", 'fwp': 'followers planning to the waypoint', 'a50': 'leader s 50 m+ ahead', 'aFwdM': 'ground gained, m (aFwdM)', 'aAlive': 'attackers alive (aAlive)', 'dAlive': 'defenders alive (dAlive)', 'expIdle': 'exposed idle (expIdle)'}
def standing(m, since):
    fr = [u for t, f in m['ticks'].items() if t >= since for uid, u in f.items() if uid < 24 and u[11]]
    return sum(u[4] < .3 for u in fr) / len(fr)
def values(run, s):
    rows = {(r['scenario'], r['rep']): r for r in csv.DictReader(open(run / 'rows.csv')) if r['build'] == s}; out = []
    for idx, sc, rep in missions(run):
        m = mission(run / f'{s}-s{idx}.log'); r = rows[(sc, str(rep))]
        v = {k: float(r[k]) for k in ('aSustStp', 'aFwdM', 'aAlive', 'dAlive', 'expIdle')}
        v.update(share=standing(m, 20), share90=standing(m, 90), all_s=m['all_s'], lag_s=m['lag_s'], p_s=m['p_s'], fwp=m['c']['Fwp'] / m['c']['Fn'], a50=m['c']['a50'], w=m['walk'], w10=m['walk10']); out.append(v)
    return out
def perm(a, b, n=20000):
    d = abs(st.mean(a) - st.mean(b)); al = a + b; k = 0
    for _ in range(n):
        random.shuffle(al); k += abs(st.mean(al[:len(a)]) - st.mean(al[len(a):])) >= d - 1e-12
    return k / n
def main():
    ctl = Path(sys.argv[1]); C = values(ctl, 'base'), values(ctl, 'head'); arms = {}; master = C[0] + C[1]
    for a in sys.argv[2:]:
        lab, run = a.split('=', 1); sw = run.endswith(':swap'); run = Path(run.removesuffix(':swap'))
        b, h = values(run, 'base'), values(run, 'head'); b, h = (h, b) if sw else (b, h); arms[lab] = b, h; master += b
    print('master missions', len(master), '| sides lagging share', ' '.join(f"{sum(x['w10'] for x in s)}/{sum(x['w'] for x in s)}" for s in [*C, *[v[0] for v in arms.values()]]))
    for k, nm in NAMES.items():
        print(nm)
        for lab, (b, h) in {'control': C, **arms}.items():
            d = [y[k] - x[k] for x, y in zip(b, h)]; m, se = st.mean(d), st.stdev(d) / len(d) ** .5; f = '.1f' if k in ('all_s', 'lag_s', 'p_s', 'a50', 'aFwdM') else '.3f'
            p = '' if lab == 'control' else f"  all master {st.mean(x[k] for x in master):{f}} -> {st.mean(x[k] for x in h):{f}} p={perm([x[k] for x in h], [x[k] for x in master]):.4f}"
            print(f"  {lab:16s} {st.mean(x[k] for x in b):{f}} -> {st.mean(x[k] for x in h):{f}}  diff {m:+{f}} SE {se:{f}} ({m / se if se else 0:+.1f})  lower {sum(x < 0 for x in d)} equal {sum(x == 0 for x in d)}{p}")
    # share of lagging stands, missions resampled whole
    print('share of lagging stands from a walk that last 10 s')
    r = lambda s: sum(x['w10'] for x in s) / max(1, sum(x['w'] for x in s))
    for lab, (b, h) in {'control': C, **arms}.items():
        g = sorted(r(random.choices(h, k=len(h))) - r(random.choices(b, k=len(b))) for _ in range(5000)); print(f"  {lab:16s} {r(b):.2f} -> {r(h):.2f}  diff {r(h) - r(b):+.2f} 95% [{g[125]:+.2f}, {g[-126]:+.2f}]")
if __name__ == '__main__': main()
