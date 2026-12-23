"""Arm logs: read the commands an arm issued and who leads whose formation, and match them to the leader's stands.

    python3 -I issues.py RUN_DIR SIDE [PREFIX]
"""
import collections, json, math, re, statistics, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from tfload import *
from episodes import extract, classify
from wpdest import at_wp

def arm_lines(log, prefix):
    issues, forms = [], []
    for line in Path(log).read_text(errors='replace').splitlines():
        for tag, out in ((f'{prefix} issue ', issues), (f'{prefix} forms ', forms)):
            if tag in line:
                raw = line.split(tag, 1)[1]
                out.append(json.loads(raw[:raw.rfind(']') + 1].replace('""', '"')))
    return issues, forms

def walking(r):
    p, s = r['prev_state'], r['start_state']
    return bool(p) and p[0] == s[0] and p[8] == 0 and p[4] >= 0.3
def lag(r):
    return r['start_fol']['med_lag'] if r['start_fol'] else None

def main():
    run, side = Path(sys.argv[1]), sys.argv[2]
    prefix = sys.argv[3] if len(sys.argv) > 3 else 'legacy recovery'
    kinds = collections.Counter(); per = []; split = collections.Counter(); nform = 0
    after_l, after_f, sp_change = collections.Counter(), collections.Counter(), collections.Counter()
    for log in sorted(run.glob(f'{side}-s*.log')):
        issues, forms = arm_lines(log, prefix)
        at = [i for i in issues if i[1] < 24 and i[0] >= 20]
        per.append(sum(i[7] for i in at))
        for i in at:
            kinds[(i[2], 'leader' if i[7] else 'follower', i[5], i[6])] += 1
            sp_change[('leader' if i[7] else 'follower', i[2], 'forms changed' if i[8] != i[9] else 'same')] += 1
        for t, f in forms:
            if t < 20 or not f or f[0][0] >= 24: continue
            nform += 1
            split[sum(a == b for a, b in f[1:]) if len(f) > 1 else 0] += 1
    print('leader issues per mission', per)
    for k, v in kinds.most_common(): print('  ', v, k)
    print('formation change in the same frame', dict(sp_change))
    print('squad ticks', nform, 'by number of followers who lead their own formation', dict(sorted(split.items())))
if __name__ == '__main__':
    main()
