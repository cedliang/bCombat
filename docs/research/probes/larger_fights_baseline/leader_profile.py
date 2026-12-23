"""What a still leader on MOVE without a task looks like, against a moving one, with six or fewer defenders alive.

    python3 -I leader_profile.py LABEL RUN_DIR:BUILD [RUN_DIR:BUILD ...]      (BUILD is base or head)

Pools the named sides of the named runs. Leader samples after 20 s with a MOVE command and no task, split into
still (below 0.3 m/s) and moving (0.8 m/s or more). Per sample: stance, observer state 6, suppression above 0.1,
a perceived enemy point, a personal sight, three or more screened torso points; the share of the squad's other
living members that are still, how far the leader is ahead of their mean position along the axis, the farthest
of them, and the distance to the leader's planned destination. Descriptive. Reads worker logs, writes nothing."""
import sys, math, collections
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import recount as rc

label = sys.argv[1]
acc = {k: collections.Counter() for k in ('still', 'moving')}
missions = 0
for spec in sys.argv[2:]:
    run, build = spec.rsplit(':', 1)
    run = Path(run)
    for idx, scen, rep in rc.missions_of(run):
        missions += 1
        ticks = rc.load(run / f'{build}-s{idx}.log')
        for t in sorted(ticks):
            if t < 20:
                continue
            frame = ticks[t]
            defenders = sum(1 for v in frame.values() if v[0] >= 24 and v[11])
            if defenders > 6:
                continue
            for sq, uid in rc.leaders(frame).items():
                u = frame[uid]
                if u[7] != 1 or u[8] != 0:
                    continue
                kind = 'still' if u[4] < 0.3 else 'moving' if u[4] >= 0.8 else None
                if not kind:
                    continue
                c = acc[kind]
                c['n'] += 1
                c['stance%d' % u[5]] += 1
                c['state%d' % u[6]] += 1
                c['sup'] += u[9] > 0.1
                c['perceived'] += bool(u[15])
                c['sight'] += bool(u[14])
                c['screened3'] += u[12] >= 3
                fol = [v for v in frame.values() if v[0] // 8 == sq and v[0] != uid and v[11] and v[0] < 24]
                if fol:
                    c['nf'] += 1
                    c['fol_still'] += sum(v[4] < 0.3 for v in fol) / len(fol)
                    my = sum(v[2] for v in fol) / len(fol)
                    c['ahead_m'] += u[2] - my
                    c['ahead5'] += (u[2] - my) > 5
                    c['behind5'] += (u[2] - my) < -5
                    c['spread'] += max(math.dist(u[1:3], v[1:3]) for v in fol)
                if u[16] and max(map(abs, u[16])) < 500:
                    c['nd'] += 1
                    c['dest_m'] += math.dist(u[1:3], u[16])
print(f'== {label}: {missions} missions, leaders on MOVE without a task, six or fewer defenders alive, after 20 s')
for kind in ('still', 'moving'):
    c = acc[kind]; n = c['n']
    if not n:
        continue
    nf = c['nf'] or 1; nd = c['nd'] or 1
    print(f"  {kind:6s} n {n:5d}  stand/crouch/prone {c['stance0']/n:.2f}/{c['stance1']/n:.2f}/{c['stance2']/n:.2f}"
          f"  blind stationary {c['state6']/n:.2f}  suppressed {c['sup']/n:.2f}  perceived enemy {c['perceived']/n:.2f}"
          f"  personal sight {c['sight']/n:.2f}  screened 3+ {c['screened3']/n:.2f}"
          f"  followers still {c['fol_still']/nf:.2f}  ahead of followers m {c['ahead_m']/nf:+.1f} (ahead >5 m {c['ahead5']/nf:.2f}, behind >5 m {c['behind5']/nf:.2f})"
          f"  farthest follower m {c['spread']/nf:.0f}  destination m {c['dest_m']/nd:.0f}")
