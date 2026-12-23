"""Counts protected ground ahead of a stopped follower from the [FBT] lines of follower_trace.sqf.

    python3 -I read.py RUN_DIR [RUN_DIR ...]

RUN_DIR is a run_tests.py ab result directory. Both arms carry the same mod and pool. Definitions: ../../follower_bound.md.
"""
import re, statistics as st, sys
from collections import Counter, defaultdict
from pathlib import Path
KV = re.compile(r'(\w+)=(\S+)')
RS, LS = (10, 25, 40, 55), (25, 40, 50)
WALK = 3.5
def load(path):
    # An examination runs over several frames, so its candidates carry a later time than it does. They belong to the last
    # examination logged for that moment: one script writes all of them in order.
    m = {'ep': [], 'ev': defaultdict(list), 'ca': defaultdict(list), 'se': {}, 'n': []}
    for line in path.read_text(errors='replace').splitlines():
        i = line.find('[FBT] ')
        if i < 0: continue
        kind, _, rest = line[i + 6:].partition(' ')
        d = dict(KV.findall(rest))
        if kind == 'ep': m['ep'].append(d)
        elif kind == 'ev': m['ev'][d['id']].append(d)
        elif kind == 'ca': m['ca'][d['id'], len(m['ev'][d['id']])].append(d)
        elif kind == 'se': m['se'][d['id'], len(m['ev'][d['id']])] = d
        elif kind == 'n': m['n'].append(d)
    return m
f = float
def xy(s): return tuple(map(float, s.split(',')))
def dist(a, b): return ((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2) ** .5
def moments(m):
    """[(kind, attacker, begun, length, [(ev, [candidates])])] of at least 4 s and one examination."""
    out = []
    for e in m['ep']:
        if f(e['len']) < 4 or not m['ev'].get(e['id']): continue
        evs = [(v, m['ca'].get((e['id'], j + 1), [])) for j, v in enumerate(m['ev'][e['id']])]
        k = 'hold' if e['k'] == 'h' else ('free late' if f(e['b']) >= 90 else 'free early')
        out.append((k, e['atk'] == '1', f(e['b']), f(e['len']), evs))
    return out
inside = lambda c, r, l: f(c['d']) <= r and f(c['dl']) <= l
pct = lambda a, b: f'{a / b:.2f}' if b else 'na'
med = lambda v: f'{st.median(v):.1f}' if v else 'na'
def stay(v):
    """Staying in the reactive comparison: hard cover plus the stay bonus. None where he has no cover against that enemy."""
    return (75 if v['hi'] == '1' else 65) if v['lo'] == '1' else None
def report(name, logs):
    M = [load(p) for p in logs]
    lost = sum(int(d['found']) for m in M for d in m['se'].values()) - sum(len(c) for m in M for c in m['ca'].values())
    assert lost == 0, f'{lost} candidates logged but not joined'
    sec = sum(f(d['all']) for m in M for d in m['n']); live = sum(f(d['live']) for m in M for d in m['n'])
    ticks = [f(b['t']) - f(a['t']) for m in M for a, b in zip(m['n'], m['n'][1:])]; dt = st.mean(ticks)
    print(f'== {name}: {len(M)} missions, {sec * dt:.0f} living attacking follower seconds, {live / max(1, sec):.0%} with a live MOVE waypoint; scan every {dt:.2f} s')
    for k, lab in (('h', 'quiet hold'), ('s', 'standing free')):
        for lo, hi in ((0, 90), (90, 1e9)):
            w = [(f(d[k]), f(d['all'])) for m in M for d in m['n'] if lo <= f(d['t']) < hi]
            print(f"   {lab}, {'before' if lo == 0 else 'after'} 90 s: {sum(a for a, _ in w) / max(1, sum(b for _, b in w)):.1%} of follower time")
    ALL = [(i, x) for i, m in enumerate(M) for x in moments(m)]
    walk = Counter()
    for kind in ('hold', 'free late', 'free early'):
        E = [(i, x) for i, x in ALL if x[0] == kind and x[1]]
        if not E: print(f'  {kind}: none'); continue
        first = [x[4][0] for _, x in E]; every = [p for _, x in E for p in x[4]]
        seen = [p for p in first if p[0]['val'] == '1']
        print(f'  {kind}: {len(E)} moments, {len(E) / len(M):.1f} a mission, median {med([x[3] for _, x in E])} s; perceives an enemy {len(seen)}/{len(first)}; leader {med([dist(xy(v["p"]), xy(v["l"])) for v, _ in first])} m away; '
              f'age of the contact {med([f(v["age"]) for v, _ in seen])} s; protected where he is {sum(v["lo"] == "1" for v, _ in seen)}/{len(seen)}')
        for lab, S in (('first examination', first), ('all examinations', every)):
            print(f'    {lab} ({len(S)}): ' + ' | '.join(f'{r} m: ' + '/'.join(pct(sum(any(inside(c, r, l) for c in cs) for _, cs in S), len(S)) for l in LS) for r in RS) + '   (leader within 25/40/50 m)')
        n = Counter(i for i, x in E if any(inside(c, 40, 40) for c in x[4][0][1]))
        good = [(v, [c for c in cs if inside(c, 40, 40)]) for v, cs in first]; good = [g for g in good if g[1]]
        print(f'    with one inside 40/40: {len(good)}/{len(first)}, missions with at least one {len(n)}/{len(M)}; the mod\'s own search reaches one in {sum(any(c["mod"] == "1" for c in cs) for _, cs in good)}')
        near = [min(cs, key=lambda c: f(c['d'])) for _, cs in good]
        walk[kind] = sum(f(c['d']) for c in near) / WALK
        if not good: continue
        print(f'    nearest: {med([f(c["d"]) for c in near])} m away, gains {med([f(c["g"]) for c in near])} m, {med([f(c["exp"]) for c in near])} m of it in the open, can fire from it {sum(c["eng"] != "-" for c in near)}/{len(near)}; '
              f'other enemies he knows of that see it, mean {st.mean(f(c["out"]) for c in near):.2f} against {st.mean(f(v["out"]) for v, _ in good):.2f} where he is')
        for field, lab in (('cq', 'no heading'), ('cm', 'heading at the move weight'), ('ca', 'heading at the attack weight')):
            held = [(v, max(f(c[field]) for c in cs)) for v, cs in good if stay(v) is not None]
            opened = [max(f(c[field]) for c in cs) for v, cs in good if stay(v) is None]
            print(f'    cover score, {lab}: in cover {len(held)}, beats staying {sum(b > stay(v) for v, b in held)}, short by a median {med([stay(v) - b for v, b in held])}; '
                  f'without cover {len(opened)}, above zero {sum(b > 0 for b in opened)}, median {med(opened)}')
        best = [max(cs, key=lambda c: f(c['pv'])) for _, cs in good]
        print(f'    voluntary position score, best: median {med([f(c["pv"]) for c in best])}, above 4 {sum(f(c["pv"]) > 4 for c in best)}, above 8 {sum(f(c["pv"]) > 8 for c in best)}, above 18 {sum(f(c["pv"]) > 18 for c in best)} of {len(best)}; '
              'median terms angle, screen, posture risk, travel, exposure, short, reverse, progress: ' + ' '.join(f'{st.median(f(c["pt"].split(",")[j]) for c in best):.1f}' for j in range(8)))
    for ks in (('hold',), ('free late',), ('hold', 'free late'), ('hold', 'free late', 'free early')):
        print(f"  ceiling, one move each at {WALK} m/s, {' + '.join(ks)}: {sum(walk[k] for k in ks) / (sec * dt):.3f} of living follower time")
    ms = [f(d['ms']) for m in M for d in m['se'].values()]
    print(f'  examinations {len(ms)}, median {med(ms)} ms, longest {max(ms, default=0):.0f} ms')
if __name__ == '__main__':
    for r in sys.argv[1:]:
        logs = sorted(Path(r).glob('*-s*.log'))
        report(Path(r).name, logs)
