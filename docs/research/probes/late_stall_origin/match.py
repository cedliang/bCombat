"""Match an arm's logged commands to what the soldiers do next. Attackers only, from 20 s.

    python3 -I match.py RUN_DIR SIDE [PREFIX]
"""
import collections, math, random, statistics, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from panel_read import *
from issues import arm_lines
random.seed(5)

def med(x): return statistics.median(x) if x else float('nan')
def hist(xs, edges):
    c = [0] * (len(edges) + 1)
    for x in xs: c[sum(x >= e for e in edges)] += 1
    return c

def main():
    run, side_, prefix = Path(sys.argv[1]), sys.argv[2], (sys.argv[3] if len(sys.argv) > 3 else 'legacy recovery')
    P = []; per_stand = collections.Counter(); first = []; unissued = 0; long_unissued = 0; long_n = 0
    phase, gap, hz, base_hz = [], [], [0, 0], [0, 0]
    fol = collections.Counter(); out = collections.defaultdict(list); wpb = collections.Counter(); resplit = []
    ticks_gap = []; next_state = collections.Counter(); led = collections.Counter(); nm = 0; close = collections.defaultdict(list); kinds = collections.Counter()
    for idx, sc, rep in missions(run):
        log = run / f'{side_}-s{idx}.log'; m = mission(log); nm += 1
        issues, forms = arm_lines(log, prefix); ticks = m['ticks']; times = sorted(ticks)
        tk = sorted({f[0] for f in forms}); ticks_gap += [b - a for a, b in zip(tk, tk[1:]) if 1.5 < b - a < 5]
        # 1. pauses of the real leader: issues inside, delay to the first, last issue to the restart
        for a, b, uid, sq, ended in m['pauses']:
            mine = [i for i in issues if i[1] == uid and a - .2 <= i[0] <= b + .05]
            moves = [i for i in mine if i[2] in ('move', 'follow')]
            per_stand[min(len(moves), 8)] += 1
            if b - a >= 10: long_n += 1; long_unissued += not moves
            if moves:
                first.append(moves[0][0] - a)
                if ended: gap.append(b - moves[-1][0])
            else: unissued += 1
            # hazard: does he set off within 1 s of an issue more than within 1 s of another moment of the same pause?
            for i in moves:
                hz[1] += 1; hz[0] += ended and b - i[0] <= 1.0
                hz_w = [i[0] + 1.0, i[0] + 2.0]
                for w in hz_w:
                    if w < b: base_hz[1] += 1; base_hz[0] += ended and b - w <= 1.0
        # 2. what the leader's issue does to the squad: members planning to the waypoint before and after, still followers
        for i in issues:
            if i[1] >= 24 or i[0] < 20: continue
            t, uid, what, to = i[:4]; sq = uid // 8
            kinds[('leader' if i[7] else 'follower', what)] += 1
            own = [e for e in m['ev'] if e[1] == 'own' and e[2] == uid]
            before = [x for x in times if x <= t]; after = [x for x in times if x > t]
            if not before or not after: continue
            now = ticks[before[-1]].get(uid)
            L0 = leaders(ticks[before[-1]]).get(sq)
            if i[7]:
                led[(what, 'split grew' if sum(v == w for v, w in zip(i[9], i[9])) and i[8] != i[9] else 'same')] += 1
                for lab, xs in (('before', before[-3:]), ('2-8 s after', [x for x in after if 2 <= x - t <= 8])):
                    for x in xs:
                        for u in ticks[x].values():
                            if u[0] < 24 and u[0] // 8 == sq and u[0] != uid and u[11]:
                                wpb[(lab, 'n')] += 1; wpb[(lab, 'wp')] += at_wp(u, sq); wpb[(lab, 'moving')] += u[4] >= .8
                continue
            rel = [e[0] for e in own if e[3][0] == 'cover' and e[3][1] == 'released' and e[0] <= t]
            since = t - rel[-1] if rel else 1e9
            band = 'released <=3.5 s ago' if since <= 3.5 else 'released 3.5-10 s ago' if since <= 10 else 'no release in 10 s'
            hold = now is not None and now[8] == 2
            fol[(what, band)] += 1; fol[('in a hold at the last sample', hold)] += 1
            nx = [ticks[x][uid] for x in after if x - t <= 10 and uid in ticks[x] and ticks[x][uid][11]]
            if now and nx:
                far = [x for x in after if x - t <= 10]
                lu = ticks[far[-1]].get(L0) if L0 is not None else None
                if L0 not in (None, uid) and lu and lu[11]:
                    d0 = math.dist(now[1:3], ticks[before[-1]][L0][1:3]); d1 = math.dist(nx[-1][1:3], lu[1:3])
                    close[what].append((d0, d1))
                out[(what, band)].append((nx[-1][2] - now[2], sum(u[4] >= .8 for u in nx) / len(nx), any(u[8] in (1, 2) for u in nx)))
    print(f'== {run.name} {side_}: {nm} missions, tick gap median {med(ticks_gap):.2f} s')
    n = sum(per_stand.values())
    print(f'free pauses of the real leader (2 s+) {n}; issues inside a pause {dict(sorted(per_stand.items()))} (8 = 8 or more); none at all {unissued}; long (10 s+) {long_n}, long without an issue {long_unissued}')
    print(f'first issue after the pause began: median {med(first):.1f} s, by <1,1-2,2-3,3-4,4-6,6+ {hist(first, (1, 2, 3, 4, 6))}')
    print(f'last issue to restart: median {med(gap):.2f} s, by <0.5,0.5-1,1-1.5,1.5-2,2-2.5,2.5-3.2,3.2+ {hist(gap, (.5, 1, 1.5, 2, 2.5, 3.2))}, n {len(gap)}')
    print(f'sets off within 1 s: after an issue {hz[0]}/{hz[1]} = {hz[0]/max(1,hz[1]):.2f}; in the following seconds of the same tick {base_hz[0]}/{base_hz[1]} = {base_hz[0]/max(1,base_hz[1]):.2f}')
    print('followers around a leader issue:', {lab: f"to waypoint {wpb[(lab,'wp')]/wpb[(lab,'n')]:.3f}, moving {wpb[(lab,'moving')]/wpb[(lab,'n')]:.3f}, n {wpb[(lab,'n')]}" for lab in ('before', '2-8 s after') if wpb[(lab, 'n')]})
    print(f'issues to followers per mission {sum(v for k, v in fol.items() if k[0] in ("move", "follow", "near", "far"))/nm:.1f}')
    for k, v in sorted(fol.items(), key=str): print('  ', k, v, end='')
    print()
    print('issues by receiver and kind, per mission:', {k: round(v / nm, 1) for k, v in sorted(kinds.items())})
    for k, v in sorted(close.items()):
        print(f'   follower given {k}: distance to the leader {med([a for a, b in v]):.1f} -> {med([b for a, b in v]):.1f} m after 10 s, closer by 3 m+ {sum(b < a - 3 for a, b in v)}, farther by 3 m+ {sum(b > a + 3 for a, b in v)}, n {len(v)}')
    for k, v in sorted(out.items(), key=str):
        print(f'   next 10 s {k}: n {len(v)} gain median {med([x[0] for x in v]):.1f} m, moving share {statistics.mean(x[1] for x in v):.2f}, back in a cover task {sum(x[2] for x in v)/len(v):.2f}')
if __name__ == '__main__': main()
