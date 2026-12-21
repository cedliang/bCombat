"""Check every RPT against its fixture, pinned build and mission plan before recounting."""
import json
import sys
from collections import defaultdict
from pathlib import Path
from statistics import mean
from run_codex import configure, check
import controls
from field_codex import details, withdrawal
from measure import ATTACK, events, export, mission, xy


def pulse(m, raw):
    for q in (e for e in raw if e[0] == 'pulse'):
        seq = [r for r in raw if r[0] == 'screen' and r[2] == q[2] and r[3] == 1 and r[1] >= q[1]]
        first = next((r[1]-q[1] for r in seq if r[4] in ATTACK and r[1]>q[1]+0.5), None)
        early = [r for r in seq if r[1]<27]
        yield dict(run=m['run'], lane=q[2], pre=q[3][0], exposed=q[4][0], plan=q[4][2][1],
                   post=q[5][0], mode=q[5][1], closest=min(xy(r[10],q[6]) for r in early),
                   closestAll=min(xy(r[10],q[6]) for r in seq), back=first,
                   earlyShots=early[-1][9]-early[0][9], shots=seq[-1][9]-seq[0][9],
                   gain=xy(seq[0][10],[65,-5])-xy(seq[-1][10],[65,-5]),
                   visiblePlan=any(xy(r[11],[65,-5])<2 for r in seq), focus=mean(r[6] for r in early))


def main(src, out):
    tables = defaultdict(list)
    out.mkdir(exist_ok=True,parents=True)
    for line in (src/'sets.txt').read_text().splitlines():
        if not line or line.startswith('#'):
            continue
        key, arm, revision, digest = line.split()
        configure(revision,digest)
        folder = src/'data'/key
        files = sorted(folder.glob('*.rpt'))
        assert len(files) == len(json.loads((folder/'plan.json').read_text()))
        for path in files:
            m, raw = check.verify(path)
            case = m['params'][1]
            if case.startswith('screen'):
                f = controls.return_order if case.endswith('return') else pulse
                tables[case].extend(dict(build=arm, **r) for r in f(m,raw))
                continue
            seq = events(raw)
            if case=='trip_guard_native':
                cases = [r for r in seq if r.kind=='permission']
                assert sorted(r.data[0] for r in cases)==list(range(8))
                for r in cases:
                    i, before, issued, level = r.data
                    assert before[0]=='ATTACK' and r.st.mode==before[2]=='RED'
                    assert issued == ('doMove' if i in [1,2,3,6] else 'moveTo')
                    assert i!=5 or r.st.force==2
                    tables['guards'].append(dict(run=m['run'],lane=i,distance=before[1],mode=r.st.mode,
                                                 prior=before[0],level=level,via=issued,cap=r.st.force))
            elif case=='trip_recover_native':
                withdrawal(tables['withdrawal'], m, seq, arm)
            elif case.startswith('trip'):
                for row in controls.trip(m,raw):
                    track = [r for r in seq if r.i==row['i'] and r.st]
                    # In the first player pilot the override also ran on the nominal bases.
                    if key == 'a45f41da6e':
                        row['arm'] = 'ledPilot'
                    tables['controlled'].append(dict(build=arm, **row,
                        moved3=any(r.kind=='poll' and r.st.cmd in ATTACK and 21<=r.t<27 and xy(r.st.pos, next(a for a in track if a.kind=='lane').data[2])>3 for r in track),
                        capped=any(r.kind=='poll' and r.st.force==0.01 for r in track),
                        policy=','.join(r.data[1] for r in track if r.kind=='owner' and r.data[0]=='attack'),
                        starts=sum(r.kind=='brake' and r.data[0] for r in track),
                        slow=sum(r.kind=='poll' and 0<r.st.force<0.1 for r in track)))
            else:
                if arm == 'rerun':
                    # Keep the immobile mission and this separate replication distinct.
                    params = m['params'].copy()
                    params[1] = params[1].removesuffix('_short') + '_rerun'
                    m = dict(m, params=params)
                mission(m,seq,tables)
                details(tables,m,seq)
        print(key, arm, len(files), 'OK')
    for name, rows in tables.items():
        export(out, name, rows)


if __name__=='__main__':
    main(Path(sys.argv[1]), Path(sys.argv[2]))
