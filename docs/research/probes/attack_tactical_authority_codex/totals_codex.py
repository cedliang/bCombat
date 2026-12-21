"""Keep the claim, soldier and encounter denominators distinct."""
import csv
from collections import Counter
from pathlib import Path
from statistics import median, mean
import sys

folder = Path(sys.argv[1])


def load(name):
    with (folder / (name + '.csv')).open() as f:
        return list(csv.DictReader(f))


def total(rows, *keys):
    return ' '.join(f'{k}={sum(float(r[k] or 0) for r in rows):.2f}' for k in keys)


def times(rows, key):
    values = [float(r[key]) for r in rows if r[key]]
    return f'{len(values)}/{len(rows)}' + (f' median {median(values):.2f} s' if values else '')


def true(rows, key):
    return sum(r[key]=='True' for r in rows)


for name in ['pulse','travel']:
    raw = load('screen_RED_'+name)
    for lane in sorted({r['lane'] for r in raw}):
        rs = [r for r in raw if r['lane']==lane]
        print(name, lane, Counter(r['exposed'] for r in rs), 'visits in 10s, all', *[sum(float(r[key])<=2 for r in rs) for key in ['closest','closestAll']],
              'attack again', times(rs,'back'), total(rs,'earlyShots','shots'), 'private plan observed', true(rs,'visiblePlan'))
for name in ['native','loaded']:
    rs = [r for r in load('screen_RED_return') if r['build']==name]
    print(name,len(rs),'masked',true(rs,'masked'),'plan exposed while masked',true(rs,'visible'))
    print(Counter((r['kind'],r['final'],r['plan'],float(r['gain'])>10) for r in rs))
raw = load('controlled')
for group in sorted({(r['build'],r['arm'],r['hop']) for r in raw}):
    rows = [r for r in raw if (r['build'],r['arm'],r['hop'])==group]
    early = [r for r in rows if int(r['slot'])<4]
    late = [r for r in rows if int(r['slot'])>=4]
    print(group,len(early),'early',true(early,'arrival'),true(early,'visit'),Counter((r['slot'],r['via'],r['policy']) for r in early))
    print('  late',len(late),sum(r['trigger']=='stop' for r in late), 'drift',sum(float(r['drift'])>3 for r in late),
          'view & screen',*(round(mean(float(r[key]) for r in late),3) for key in ['visible','sheltered']),total(late,'shots','starts'),'private plans',true(late,'plan'))
tables = {k:load(k) for k in ['missions','authority','service','holds','trips','landing']}
for arm in dict.fromkeys(r['arm'] for r in tables['missions']):
    print('\n',arm)
    def select(k): return [r for r in tables[k] if r['arm']==arm]
    acts = select('authority')
    print('observed commands',Counter((r['event'],r['command']) for r in acts))
    for event in ['interrupted','paused']:
        rows = [r for r in acts if r['event']==event]
        if not rows: continue
        print(event, 'to 130s',times(rows,'back'),times(rows,'shot'),'release',times(rows,'release'))
        print('within 30s',*[sum(bool(r[key]) and float(r[key])<=30 for r in rows) for key in ('back','shot')])
    print(total(select('service'),'held','heldJoint','heldFire','heldPeek','heldOpenStill','paused','pausedScreen','pausedSeeing','pausedUnderAttack','endSlow','endBlue','unclaimedStop'))
    a=select('trips')
    b=[r for r in a if r['attacked']=='True']
    c=[r for r in b if r['via']!='direct hop']
    for trips in [a,b,c,[r for r in c if r['via']=='doMove']]:
        print('claims,arrived,visit',len(trips),true(trips,'arrived'),true(trips,'visit'),Counter(r['via'] for r in trips))
    print('disposition of initial attacks',Counter('arrived' if r['arrived']=='True' else r['reason'] for r in b))
    holds=[r for r in select('holds') if float(r['attackAt'])>=0]
    print('overlap, fire, peek',len(holds),true(holds,'fire'),true(holds,'peek'),total(holds,'shots','hits','lateHits','protected'))
    for rows in [select('landing'),[r for r in select('landing') if r['initial'].startswith('ATTACK')]]:
        print('close then protected',times(rows,'close'),times(rows,'protected'))
    for cond in ['REDroute','REDfree','YELLOWroute','all']:
        rows=[r for r in select('missions') if (r['color']+r['duty']==cond or cond=='all')]
        if not rows: continue
        print(cond,total(rows,*'choices coverWins requested admit claims arrivals censored holds overlaps displaced shots hits protectedHits incoming deaths enemyDeaths contributors attack observing opposed joint still suppressed north privatePlan privateGain private leaderGain leader endStop'.split()))
if (folder / 'timing.csv').is_file():
    for version in sorted({r['arm'] for r in load('timing')}):
      for kind in ['hold','geometry','planner']:
        rows=[r for r in load('timing') if r['kind']==kind and r['arm']==version]
        print(version,kind,total(rows,'calls','ms'), 'maximum',max(float(r['maximum']) for r in rows))
if (folder/'withdrawal.csv').is_file():
    for arm in dict.fromkeys(r['build'] for r in load('withdrawal')):
        allrows=[r for r in load('withdrawal') if r['build']==arm]
        for label,rows in [('all',allrows), ('8m',[r for r in allrows if r['metres']=='8']),('18m',[r for r in allrows if r['metres']=='18']),('keep',[r for r in allrows if r['near']=='True']),('remove',[r for r in allrows if r['near']=='False'])]:
            print(arm,label,len(rows),'interrupted',true(rows,'interrupted'),'pre,arrived,visit,hidden',sum(r['pre']=='ATTACK' for r in rows),*[true(rows,k) for k in ('arrived','visit','hidden')],
                  'sight',times(rows,'sight'),'after opening',times(rows,'openSight'),'attack',times(rows,'onAttack'),
                  'moved >3',sum(float(r['wander'])>3 for r in rows),total(rows,'seenShots','blind','openShots'))
