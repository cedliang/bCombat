"""How often the charge for coming closer to the threat decides a reactive cover choice.

    python3 -I closer.py [--side base|head] RUN_DIR ...

Reads the [BCA] trace of cover_trace.sqf (branch claude/cover_ahead): every option a real decision scored, plus the shadow
candidates an ordinary search drops for scoring zero or less. The charge is recomputed from the logged positions and
checked against the logged direction term. A shadow candidate has no path or engagement credit, so its share is a floor.
"""
import math, re, statistics as st, sys
from collections import Counter, defaultdict
from pathlib import Path
PAIR = re.compile(r'(\w+)=(\S+)')
xy = lambda s: None if s.startswith('na') else tuple(map(float, s.split(',')[:2]))
D = lambda a, b: math.hypot(a[0] - b[0], a[1] - b[1])
args = sys.argv[1:]; side = 'base'
if args[:1] == ['--side']: side = args[1]; args = args[2:]
R = defaultdict(list); worst = 0
for run in args:
    for p in sorted(Path(run).glob(side + '-s*.log')):
        dec, opt, sh, sc = {}, defaultdict(list), defaultdict(list), ''
        for line in p.read_text(errors='replace').splitlines():
            i = line.find('[BCA] ')
            if i < 0: continue
            kind, _, rest = line[i + 6:].rstrip('"').partition(' '); d = dict(PAIR.findall(rest)); sc = d.get('sc', sc)
            if kind == 'dec': d['sc'] = sc; dec[d['id']] = d
            elif kind == 'opt': opt[d['id']].append(d)
            elif kind == 'sh': sh[d['id']].append(d)
        for i, d in dec.items():
            thr, base, wp, w = xy(d['thr']), xy(d['base']), xy(d['wp']), float(d['drive'])
            if not thr or not wp or d['trig'] == 'contact': continue
            def view(o):
                global worst
                s = float(o['s']); q = xy(o['pos']) if 'pos' in o else None
                if o.get('k', 'cover') != 'cover' or not q: return [s, s, o.get('k', '?'), 0, None]
                adv = max(0, D(base, thr) - D(q, thr)); charge = 2 * (1 - w) * adv
                h = xy(d['head']); pr = D(base, h) - D(q, h) if h and w > 0 else 0
                worst = max(worst, abs(float(o['direction']) + charge - w * (min(pr, 10) if pr > 0 else 1.5 * pr)))
                return [s, s + charge, 'cover', charge, D(base, wp) - D(q, wp)]
            O = [view(o) for o in opt[i]]
            seen = [xy(o['pos']) for o in opt[i] if o.get('k') == 'cover']
            S = [view(o) for o in sh[i] if xy(o['pos']) not in seen]
            if O: R[d['sc']].append((O, S, w, d))
print(f'largest mismatch between recomputed and logged direction term: {worst:.2f}')
for sc, L in sorted(R.items()) + [('all', [x for v in R.values() for x in v])]:
    C = Counter(); size = []; gain = []; before = []; paid = []
    for O, S, w, d in L:
        C['n'] += 1; band = 'no drive' if w == 0 else 'ordinary move (up to 0.25)' if w <= .25 else 'attack (1)' if w >= 1 else 'between'
        a = max(O, key=lambda o: o[0]); b = max(O, key=lambda o: o[1]); c = max(O + S, key=lambda o: o[1])
        have = any(o[2] == 'cover' for o in O + S); C['with a place'] += have
        if a[2] == 'cover': size.append(a[3])
        if not have: continue
        C[band] += 1
        C['scored winner changes'] += b is not a; C['winner changes with dropped places'] += c is not a
        if c is not a:
            C[band + ', changed'] += 1; paid.append(c[3])
            C[f'{a[2]} to {c[2]}'] += 1
            if c[4] is not None: gain.append(c[4]); before.append(a[4] or 0)
    print(f"== {sc}: {C['n']} decisions, {C['with a place']} with at least one place to go; charge on the chosen cover, median {st.median(size) if size else 0:.1f} of {len(size)}")
    print('  ', {k: v for k, v in C.items() if k not in ('n', 'with a place')})
    if gain: print(f'   where it changes: charge on the new choice, median {st.median(paid):.1f}; metres toward the waypoint, median {st.median(before):.1f} before and {st.median(gain):.1f} after; new choice at least 4 m ahead {sum(g >= 4 for g in gain)}, farther back than now {sum(g < b for g, b in zip(gain, before))}')
