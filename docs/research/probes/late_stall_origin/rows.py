"""Official per-mission measures of a teamfight A/B run, paired by scenario and repeat.  python3 -I rows.py RUN_DIR [...]"""
import csv, sys, statistics as st
KS = ['aSustStp', 'aSync4', 'aFwdM', 'aLagFrac', 'aSlowGn', 'aLeadPau', 'aFlwPauM', 'aStrideM', 'expIdle', 'blindSt', 'protObs', 'aAlive', 'dAlive', 'aObjEnd', 'editPlan', 'editGain']
for run in sys.argv[1:]:
    rows = list(csv.DictReader(open(run + '/rows.csv')))
    S = {b: {(r['scenario'], r['rep'], r['trial']): r for r in rows if r['build'] == b} for b in ('base', 'head')}
    print('==', run.rstrip('/').split('/')[-1], 'pairs', len(S['base']))
    for k in KS:
        p = [(float(S['base'][q][k]), float(S['head'][q][k])) for q in S['base'] if q in S['head'] and S['base'][q][k] not in ('', 'na') and S['head'][q][k] not in ('', 'na')]
        if not p: continue
        d = [b - a for a, b in p]
        print(f"  {k:9s} base {st.mean(a for a, b in p):7.3f} head {st.mean(b for a, b in p):7.3f} diff {st.mean(d):+7.3f}  head lower {sum(x < 0 for x in d)}, equal {sum(x == 0 for x in d)}, higher {sum(x > 0 for x in d)}")
