"""Same checkout and fixture as the freeze study with a different gameplay revision, and Altis also for P2."""
from pathlib import Path
import sys, runpy, json
from unittest.mock import patch
folder = Path('docs/research/probes/cover_freeze').resolve()
out = Path(__file__).parent
sys.path.insert(0,str(folder))
import launch
commit='7ac415236db82c692bab7a3043800c60abc4d7a3'
launch.CANDIDATE=commit
assert launch.run.harness._git('rev-parse','HEAD') == launch.BASE
assert not launch.run.harness._git('diff','--name-only',launch.BASE,'--','addons','tools','docs/research/probes/run.py','docs/research/probes/records.py','docs/research/probes/server.sqf')
def check(world):
    import summarize
    src = (folder/'summarize.py').read_text()
    assert src.count('and ["world","VR",0] in rows, "candidate identification"')==1
    if world=='Altis':
        src=src.replace('and ["world","VR",0] in rows, "candidate identification"', 'and ["world","Altis",0] in rows, "candidate identification"')
    exec(compile(src,str(folder/'summarize.py'),'exec'),vars(summarize))
    return summarize
def replay(world, panel, rotations, dest):
    dest=out/dest
    reader=check(world)
    for i in rotations:
        p=dest/f'detail-{panel}-{i:02d}.rpt'
        if not p.exists():
            with launch.mission(world=='Altis',False,panel):
                launch.compare_candidate(panel,i,28 if panel.startswith('fresh') else 14,p)
        meta, rows=launch.read(p)
        assert meta['baseline']==commit and ['world',world,0] in rows
        assert meta['params']==['detail',panel,28 if panel.startswith('fresh') else 14,i,False]
        report=list(reader.inspect(p))
        assert len(report)==9
        print('OK',world,panel,i,len(report),sum(r['atMark'] is not None for r in report),sum(r['stand2'] for r in report),sum(r['chosen10'] or 0 for r in report),flush=True)
if __name__=='__main__':
    world, panel, n, dest=sys.argv[1:]
    assert world in ('VR','Altis') and panel in launch.COMPARABLE
    replay(world,panel,range(1,int(n)+1),dest)
