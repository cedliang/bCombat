"""From the master checkout with the research fixture present, read the logs next to this file."""
import replay, csv, sys, statistics, hashlib, json
from collections import Counter, defaultdict
from pathlib import Path
root=Path(__file__).resolve().parent
sets={'control':9,'vr':9,'master-altis':9,'altis':9,'groups':9,'observedsuddenOn':4,'observed-altis':4,'observedfreshEarlyOn':4,'observedfreshOn':4,'addback':9}
def csvwrite(path,rr):
    with path.open('w',newline='') as f:
        writer=csv.DictWriter(f,fieldnames=list(rr[0]))
        writer.writeheader()
        writer.writerows(rr)
def collect(final):
    rows=[]
    manifest=[]
    for folder,n in sets.items():
        world='Altis' if 'altis' in folder else 'VR'
        reader=replay.check(world)
        files=sorted((root/folder).glob('*.rpt'))
        if final:
            assert len(files)==n,(folder,len(files))
        for i,p in enumerate(files,1):
            meta,events=replay.launch.read(p)
            assert meta['baseline']==(replay.launch.BASE if folder in ('control','master-altis') else replay.commit)
            assert meta['checkout']==replay.launch.BASE
            assert meta['params'][3]==(i+(2 if folder=='observed-altis' else 0) if final else int(p.stem.split('-')[-1])) and ['world',world,0] in events
            records=list(reader.inspect(p))
            assert len(records)==9 and {r['arm'] for r in records}==set(range(9))
            t0,=[e[1] for e in events if e[0]=='clock']
            ledger=[e for e in events if e[0]=='reg']
            observed=folder.startswith('observed') or folder=='addback'
            if observed:
                assert ['regCount',len(ledger)] in events and all(0<=l[1]<=8 for l in ledger)
            manifest.append(dict(file=str(p.relative_to(root)),revision=meta['baseline'],world=world,panel=meta['params'][1],rotation=meta['params'][3],overlay=meta['overlays'],sha256=hashlib.sha256(p.read_bytes()).hexdigest()))
            for r in records:
                a=r['arm']
                arm=[l for l in ledger if l[1]==a]
                def match(key):return [x for x in arm if x[2]==key]
                tag=folder
                if folder=='groups':tag+=':'+r['role']
                if folder=='addback':
                    tag+=':'+['unchanged','hearing','incoming'][a%3]
                    assert len(match('restore'))==len(match('restored'))==int(a%3!=0),(p,a,arm)
                    assert len(match('heard'))==len(match('incoming'))==1
                    if a%3:
                        assert match('restore')[0][5]==0 and match('restored')[0][5]==4,(p,arm)
                        assert match('restore')[0][3]==match(['','heard','incoming'][a%3])[0][3]
                        assert arm.index(match('restore')[0])<arm.index(match('travel')[0])
                writes=match('write')
                travel=match('travel')
                if observed: assert len(match('after'))==len(writes)
                prior=[x for x in arm[:arm.index(travel[0])] if x[2]=='write'] if travel else []
                r.update(folder=folder,condition=tag,halt=int(r['atMark'] is not None), atDispatch=travel[0][5] if travel else None,
                    dispatchError=travel[0][10] if travel else None,dispatchTime=travel[0][3]-t0 if travel else None,
                    helperChecks=len(match('check')) if observed else None, guardedWrites=len(writes) if observed else None,
                    guardedBeforeDispatch=len(prior) if travel else None,restored=match('restore')[0][3]-t0 if match('restore') else None)
                rows.append(r)
    return rows,manifest
def show(rows,manifest):
    print('missions',len(manifest),'subjects',len(rows))
    print('conditions | n, native doMove, live halt, quiet stop >=2s (from contact / from order), screened by 10s / at end, timed out | first known/full no later than the move (sampled) | order [min median max], full [min median max] | travel readings, guard calls, writes, writes before travel')
    for tag in dict.fromkeys(r['condition'] for r in rows):
        rr=[r for r in rows if r['condition']==tag]
        def vals(k):return [r[k] for r in rr if r[k]!=None]
        def span(k):
            x=vals(k)
            return [round(a,3) for a in (min(x),statistics.median(x),max(x))] if x else '-'
        def total(k): return sum(vals(k)) if vals(k) and (k!='halt' or rr[0]['panel']=='suddenOn') else '-'
        def early(k):return sum(r[k] is not None and r['travel'] is not None and round(r[k]-r['travel'],3)<=0 for r in rr)
        print(tag,len(rr),sum(r['via']=='doMove' for r in rr),*(total(k) for k in 'halt stand2 moveStand chosen10 chosenEnd timedOut'.split()),'|',early('firstKnown'),early('firstFull'),'|',span('travel'),span('firstFull'),'|',dict(Counter(vals('atDispatch'))),*(total(k) for k in 'helperChecks guardedWrites guardedBeforeDispatch'.split()))
        if tag in ('vr','control','altis','master-altis') or tag.startswith('addback'):
            print('  Halts per rotation',*[sum(r['halt'] for r in rr if r['rotation']==n) for n in sorted({r['rotation'] for r in rr})])
        if tag.startswith('addback'):print('  boost times',span('restored'))
        if tag in ('vr','altis'):
            for r in rr:
                if r['halt']:print('   halt',*[r[k] for k in 'rotation arm atMark dispAtMark gainedAfter firstFull travel chosen10 chosenEnd timedOut'.split()])
if __name__=='__main__':
    final='--final' in sys.argv
    rr,mm=collect(final)
    show(rr,mm)
    if final:
        csvwrite(root/'lane-results.csv',rr)
        csvwrite(root/'missions.csv',mm)
