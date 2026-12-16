"""A self-contained field notebook. Each line has its own clock, scope and source."""
from functools import lru_cache
from html import escape
from itertools import groupby
from pathlib import Path
import sys

from checks import read, require
from contrasts import table
from historical import checked, one, shot_class
from readout import fresh, sight, screen, spans, subjects

CASES = [
    ("From an active edge to a long hold",
     "Both soldiers start with the wall already in place. Follow the shoulders, then the sight row. "
     "The observation ends when the contact is removed. The last 26 seconds measure the next order.",
     [("184acada3763-2","active","Halt enabled"), ("64f8f6ecfd5b-2","active","Halt disabled")]),
    ("One metre at rest",
     "Both positions block all three torso rays. Only the edge combines that with sustained observation and verified responses.",
     [("5873375b59b7-1","deep","Inner position"), ("5873375b59b7-1","edge","Outer position")]),
    ("Where the approach ended",
     "The assigned outer point is identical. Continuing the first hop can trade a three-point screen for a two-point screen. "
     "A changed bearing can open the view even after an early stop.",
     [("86518739e3a4-1","edge","Ordinary stop"), ("86518739e3a4-1","edgeNear","Early test omitted"),
      ("e13bdc29d6c9-1","edge","Another ordinary stop")]),
    ("A discarded point and a real rise",
     "Both on AUTO. One legal sibling made it through the stock evaluator in the wider pool. "
     "Here the actor stood, fired from an owned STOP and dropped back. Other repetitions missed.",
     [("02b6480da78c-1","haltstock0","One representative"), ("02b6480da78c-1","haltwide0","Restored siblings")]),
    ("A free walk and an owned stop",
     "The free start approximates the other soldier’s usual landing. The hold excludes walking. "
     "They have different approach histories. No walk was forced on either actor.",
     [("1a31bee3e65e-1","near","Free"), ("1a31bee3e65e-1","held","Halt claim")]),
    ("Looking out with a native adjustment",
     "A mission animation at 12 s, with one return attempt at 18 s. Sight and actual responses tell different stories. "
     "Watch how the fresh fix can outlast clear sight.",
     [("ec2fe40a0fc4-2","right","Marginal position"), ("ec2fe40a0fc4-2","edge","Outer position"),
      ("ec2fe40a0fc4-1","right","A missed opportunity at the marginal mark")]),
    ("The other side gets a turn",
     "Opposing fire becomes permissible at 12 s. One opponent stays silent. In the other run the soldier "
     "receives a hit and makes a reactive detour. Disabling Halt leaves reactive cover available.",
     [("0a40a1ecd8ed-2","active","Ordinary Halt"), ("0de3e06c62d7-2","active","Halt disabled")]),
    ("Two earlier J trips",
     "Different teams and missions in the v1.26 archive. The old screen is a single blocked ray against every living opponent. "
     "Only the two polls around a shot are available. The old record cannot establish useful observation or effect.",
     [("96a3273a086e-3",5,"Addition over Press"), ("96a3273a086e-7",31,"Replacement destination")]),
]

# Neighbouring intervals with identical labels share a rectangle. Unknown time is left unpainted.
COLOUR = {"three":"#0e766e", "shoulders":"#124e55", "two":"#d59328","one":"#f4c988",
          "fix":"#98bcdf","sight":"#245caa","joint":"#0b9180","hold":"#70569d","move":"#84766d",
          "up":"#bb733d","adjust":"#a34279","screen":"#355f75","shot":"#8496a2",
          "hit":"#082e42","near":"#bf623a","received":"#c54830","bracket":"#224773"}
LEFT, RIGHT, WIDTH = 164, 984, 1008


def body(v):
    if screen(v):
        return "shoulders" if v.wall&192==192 else "three"
    return ("","one","two")[(v.wall&7).bit_count()]


def coalesce(track):
    for label,group in groupby(track,key=lambda i:i[2]):
        if not label:
            continue
        start,end,_ = next(group)
        for a,b,_ in group:
            if a!=end:
                yield start,end,label
                start = a
            end = b
        yield start,end,label


@lru_cache(maxsize=4)
def load(path,old):
    return checked(path) if old else read(path)


def current(path,name):
    meta,data = load(path,False)
    (key,_,seq,events,shots), = (s for s in subjects(meta,data) if s[0]["name"]==name)
    changes = [(r[2],r[1]) for r in data if r[0]=="change"]
    end = meta["params"][2]
    gone = next((t for t,tag in changes if tag=="gone"),end)
    def bands(t,u,v):
        v = v if t<gone else None
        return [body(v) if v else "",
                ("sight" if sight(v) else "fix" if fresh(v) else "") if v else "",
                "joint" if v and screen(v) and sight(v) else "",
                "hold" if u.claimed and u.cmd=="STOP" and not u.moving else "",
                "move" if u.speed>=.3 else "",
                "adjust" if u.anim.startswith("aadj") else "up" if u.stance=="STAND" else ""]
    track = [(a,b,bands(a,p.body,p.view)) for a,b,p in spans(seq,0,end)]
    labels = ["Torso","Personal fix","Together","Claim + STOP","Moving","Stand / adjust"]
    ticks = [("Outgoing",[(s["at"],"hit" if s["matched"] else "shot") for s in shots])]
    if any(e[0]=="shot" and e[3] for e in events):
        received = {e[4] for e in events if e[0]=="impact" and not e[3] and e[5]}
        ticks.append(("Opposing",[(e[2],"received" if e[4] in received else "shot")
                                  for e in events if e[0]=="shot" and e[3]]))
    return key["id"],end,changes,labels,track,ticks


def old_case(path,i):
    meta,data = load(path,True)
    zero = one(data,"field")[1]
    seq = [r for r in data if r[:2]==["live",i]]
    ts = [s[3] for s in seq]
    track = [(s[3],b,["screen" if not s[10] else "","hold" if s[13] and s[8]=="STOP" and not s[12] else "",
                         "move" if s[7]>=.3 else "","up" if s[16]=="STAND" else ""])
             for s,b in zip(seq,ts[1:]+[60])]
    shots,near = [],[]
    for e in data:
        if e[0] not in ("pass","fired") or e[1]!=i:
            continue
        t = round(e[2]-zero,5)
        if not 0<=t<60:
            continue
        if e[0]=="pass":
            near.append((t,"near"))
        elif not e[3]:
            shots.append((t,"bracket" if shot_class(seq,ts,t)=="screen" else "shot"))
    return i,60,[],["Old screen","Claim + STOP","Moving","Standing"],track,[("Outgoing",shots),("Near passes",near)]


def text(x,y,label,size=14,bold=False,colour="#233545",anchor="start"):
    return (f'<text x="{x:g}" y="{y}" font-size="{size}" font-weight="{650 if bold else 400}" '
            f'fill="{colour}" text-anchor="{anchor}">{escape(str(label))}</text>')


def axis(run,i,until,changes,labels,track,ticks,arm):
    def x(t):
        return LEFT+t*(RIGHT-LEFT)/until
    h = 92+20*(len(labels)+len(ticks))
    s = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {WIDTH} {h}" role="img" '
         f'aria-label="{escape(arm)}. {run}, actor {i}" font-family="Segoe UI, Arial, sans-serif">',
         f'<rect width="{WIDTH}" height="{h}" fill="white"/>',text(9,22,arm,17,True),
         text(RIGHT,22,f"{run}   /   actor {i}   /   {until} s",13,False,"#465a6a","end")]
    for j,label in enumerate(labels+[t[0] for t in ticks]):
        y = 58+j*20
        s += [text(9,y+11,label),f'<rect x="{LEFT}" y="{y}" width="{RIGHT-LEFT}" height="14" fill="#eef2f3"/>']
        if j<len(labels):
            for a,b,kind in coalesce((a,b,row[j]) for a,b,row in track):
                s.append(f'<rect x="{x(a):.2f}" y="{y}" width="{x(b)-x(a):.2f}" height="14" fill="{COLOUR[kind]}">'
                         f'<title>{kind} · {a:.2f}–{b:.2f} s</title></rect>')
        else:
            for t,kind in ticks[j-len(labels)][1]:
                s.append(f'<rect x="{x(t)-1:.2f}" y="{y}" width="2.4" height="14" fill="{COLOUR[kind]}">'
                         f'<title>{kind} · {t:.3f} s</title></rect>')
    for t,tag in changes:
        s += [f'<path d="M{x(t):.2f} 47V{h-33}" stroke="#526271" stroke-dasharray="3,3"/>',
              text(x(t),43,tag,12,False,"#445263","middle")]
    stride = 10 if until>=60 else 5
    for t in [*range(0,until-1,stride),until]:
        s += [text(x(t),h-11,t,13,False,"#445263","middle"),
              f'<path d="M{x(t):.2f} {h-32}v5" stroke="#8394a5"/>']
    s.append(text(9,h-11,"Seconds",12,False,"#445263"))
    return "".join(s)+"</svg>"

HEAD = """<!doctype html>
<html lang="en"><meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Participation from cover • Individual traces</title>
<style>
  * {box-sizing:border-box}
  html {background:#eff3f3; color:#183347; font:16px/1.5 "Segoe UI",Arial,sans-serif}
  body {max-width:1110px;margin:auto; padding:2.5em 1em}
  h1,h2 {letter-spacing:-.025em;margin:0 0 .35em;line-height:1.2}
  h1 {font-size:clamp(1.9em,4vw,2.65em)}
  p {max-width:83ch;margin:.5em 0 1em}
  strong,a {color:#0b685e}
  nav {display:flex;gap:4px 12px;flex-wrap:wrap;font-size:.9em}
  section {background:white;padding:1.4em;margin:2em 0;border-radius:12px;border-top:5px solid #0e766e}
  .legend {display:flex;flex-wrap:wrap;gap:.35em 1.2em;font-size:.85em;margin-bottom:1em}
  i {display:inline-block;width:13px;height:13px;margin-right:5px;vertical-align:-1px}
  .plots {overflow:auto}
  svg {display:block;width:100%;min-width:775px}
  svg+svg {border-top:1px solid #e4eaef;margin-top:1em;padding-top:1em}
  label {display:flex;font-size:.9em;align-items:center;gap:.75em;color:#384d59;margin:.6em 0}
  input {flex:1;accent-color:#0b685e}
  output {width:6em;text-align:right;font-variant-numeric:tabular-nums}
  @media print {body {padding:0} nav,label,.cursor {display:none} section {break-inside:avoid} svg {min-width:0}}
</style>
<header><strong>bCombat &nbsp; / &nbsp; VR &nbsp; / &nbsp; Arma 3 2.22.154089</strong>
<h1>Participation from cover</h1>
<p>Read down a single clock to connect screening, knowledge, action and movement. Each strip identifies one
soldier in one mission. These are examples, selected to explain the comparisons. See the report for all assignments.</p>
<p>Drag the time marker across a pair or hover over a band for its start and end. The vertical dashed lines are mission
events. A blank band means that condition was absent or unobserved. The contact rows end at “gone”.</p></header>"""

SCRIPT = """
<script>
for(const section of document.querySelectorAll('section')){
  const slider=section.querySelector('input'), box=section.querySelector('output');
  const charts=Array.from(section.querySelectorAll('svg'));
  const cursors=charts.map(svg=>{
    const line=document.createElementNS(svg.namespaceURI,'path');
    line.setAttribute('class','cursor');
    line.setAttribute('stroke','#ca3b25');
    line.setAttribute('stroke-width','1.4');
    line.style.pointerEvents='none';
    svg.appendChild(line);
    return line;
  });
  function move(){
    const x=164+820*Number(slider.value)/Number(slider.max);
    box.value=Number(slider.value).toFixed(2)+' s';
    cursors.forEach((line,j)=>line.setAttribute('d','M'+x+' 47V'+(charts[j].viewBox.baseVal.height-33)));
  }
  slider.oninput=move;
  charts.forEach(svg=>svg.onclick=e=>{
    const local=new DOMPoint(e.clientX,e.clientY).matrixTransform(svg.getScreenCTM().inverse());
    slider.value=Number(slider.max)*(local.x-164)/820;
    move();
  });
  move();
}
</script></html>"""


def legend(old=False):
    items = ([("screen","Single-ray screen"),("bracket","Shot bracketed by screens"),
              ("near","Near pass"),("up","Stand")] if old else
             [("shoulders","3 torso points + both shoulders"),("three","3 torso points"),
              ("two","2 torso points"),("one","1 torso point"),("fix","Fresh fix within 2 m"),
              ("sight","Fix + view"),("joint","3 torso points + fix + view"),
              ("up","Stand"),("adjust","Adjusted pose"),("hit","Outgoing event linked to impact"),
              ("received","Opposing event linked to impact")])
    items += [("hold","Claim + STOP"),("move","Speed ≥ 0.3 m/s"),("shot","Other outgoing or opposing event")]
    return '<div class="legend">'+"".join(
        f'<span><i style="background:{COLOUR[k]}"></i>{escape(v)}</span>' for k,v in items)+'</div>'


def main(root,out):
    files = {r["run"]:root/r["path"] for r in table(out/"catalog.csv")}
    earlier = {r["run"]:root/"v126"/r["path"] for r in table(root/"v126"/"catalog.csv")
               if r["series"]=="openVerified"}
    parts = [HEAD,"<nav>"]
    for k,(title,_,_) in enumerate(CASES,1):
        parts.append(f'<a href="#case{k}">{k} · {escape(title)}</a>')
    parts.append("</nav>")
    for k,(title,caption,actors) in enumerate(CASES,1):
        old = actors[0][0] in earlier
        charts, lengths = [],set()
        for run,who,arm in actors:
            row = old_case(earlier[run],who) if old else current(files[run],who)
            charts.append(axis(run,*row,arm))
            lengths.add(row[1])
        require(len(lengths)==1,"unaligned clocks")
        until = lengths.pop()
        parts.extend([f'<section id="case{k}"><h2>{k} · {escape(title)}</h2><p>{escape(caption)}</p>',
                      legend(old),'<div class="plots">',*charts,'</div>',
                      f'<label>Time marker<input type="range" step=".01" min="0" max="{until}" value="3">'
                      '<output></output></label></section>'])
    (out/"timelines.html").write_text("\n".join(parts+[SCRIPT]))


if __name__=="__main__":
    main(*(Path(p) for p in sys.argv[1:]))
