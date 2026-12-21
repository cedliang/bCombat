"""Use the study's portable map and event format. Give the fourth band to physical restraint."""
import base64
import csv
import json
from pathlib import Path
import re
import sys
import zlib

from run_codex import OLD
import view

root = Path(sys.argv[1])
summary = list(csv.DictReader((root/'tables/missions.csv').open()))
summary.sort(key=lambda r:(r['color'],r['duty'],r['arm'],int(r['rep'])))
by = {p.stem:p for p in (root/'data').glob('*/*.rpt')}
original = view.events


def marked(raw):
    for r in original(raw):
        yield r._replace(st=r.st._replace(brake=r.st.force==0.01)) if r.st else r


view.events = marked
data = {r['run']:view.pack(by[r['run']]) for r in summary}
stories = [
    ['Playtest · hop handoff','fad92ec7d7-6',1,11.5],
    ['Playtest · exposed Move','fad92ec7d7-9',4,64.49],
    ['Playtest · screened recovery','fad92ec7d7-8',9,30.8],
    ['Playtest · immobile from start','fad92ec7d7-4',1,84],
    ['Parent · left to fire','084848f6ba-8',6,12.2],
    ['Travel · exposed Move','61a7116c6b-8',5,39.15],
    ['Combined · long approach','67753236ff-6',2,17],
    ['Combined · pause in cover','67753236ff-8',10,51],
    ['Combined · interrupted pause','67753236ff-1',7,52.1],
]
if '4a27ebc33b-1' in data:
    stories.append(['Earlier build · route change','4a27ebc33b-1',0,90])
if 'fad92ec7d7-1' in data:
    stories.append(['Playtest · edited route','fad92ec7d7-1',0,90])
# Fresh runs can have completely different IDs.
stories = [b for b in stories if b[1] in data] or [['First engagement',summary[0]['run'],1,14]]
for text, key, actor, t in stories:
    blue, red, walls, logs = json.loads(zlib.decompress(base64.b64decode(data[key])))
    assert len(blue)==12 and blue[actor][0][0]<=t<=blue[actor][-1][0] and logs[actor]
html = (OLD/'view.html').read_text().replace('CEB886E','CODEX  /  INDIVIDUAL ATTACK')
html = html.replace('Who controls the next metre?', 'Taking cover under ATTACK')
html = html.replace('A and A′ are independent baseline runs.', 'Each row is a separate mission. The last two builds include extra timing probes.')
html = re.sub('Excluded keeps.*?diagnostic[.]','Travel and hold can be examined separately. The combined preview precedes the last permission and timing refinements. Playtest preserves short quiet travel under ATTACK.', html)
html = re.sub('const arms=.*',"""const arms={parent:'Parent',travel:'Travel',hold:'Hold',both:'Combined preview',final:'Broad cancellation',short:'Playtest',rerun:'Playtest · extra free fight'};""",html)
html = re.sub('const stories=.*','const stories='+json.dumps(stories,ensure_ascii=False)+';',html)
html = html.replace("'fb04f159e3-'+n",'n').replace("load('fb04f159e3-19',1,6.32)",'load(...stories[0].slice(1))')
html = html.replace("s[22]?'Brake'", "s[22]?'Screened position'").replace('height="56"','height="74"').replace('0,w,56','0,w,74').replace('0,4,56','0,4,74')
html = html.replace('a[7],a[6]]','a[7],a[6],a[22]]').replace("'#43d3bc'][k]","'#43d3bc','#c8a4ff'][k]")
html = html.replace('Middle · travel','Travel').replace('Bottom · owned STOP','Owned STOP</span><span>Violet · cover pause')
html = html.replace('/*SUMMARY*/',json.dumps(summary)).replace('/*PACKED*/',json.dumps(data))
(root/'index.html').write_text(html)
print(len(data), 'encounters,', len(stories), 'bookmarks')
