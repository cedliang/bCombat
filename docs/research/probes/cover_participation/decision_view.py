"""Self-contained examples for the handoff. Use logged event time, including missed offers."""
from html import escape

from checks import require
from readout import samples
from timeline import HEAD, SCRIPT, COLOUR, axis, current, legend, load

CASES = [
    ("stepStops",2,14,"Three stops on one clock",
     "The same timed request leaves the first soldier deep, the second active behind the wall "
     "and the third in the open. Compare the claim with the torso band.",
     ("stock-timed","deep-timed","near-timed")),
    ("stepStops",3,13,"The brake check was earlier than the animation",
     "At the short deadline the second actor was still kneeling. A run followed and took the "
     "soldier over four metres. The original owner still reports a hold.",
     ("stock-stay","stock-short","stock-timed")),
    ("ownerWall",1,12,"A clear view without a new sighting",
     "At the middle barrier the first ordinary peek lasts through renewed sight. The higher kneel "
     "shows a clear view sooner and ends before a new personal fix. A later task is a separate chance.",
     ("lip-stock","lip-fine","lip-choose")),
    ("timeWall",1,17,"How long does the opportunity last?",
     "Compare returning at cleanup, testing a longer task and leaving the pose to one later check. "
     "Ordinary task limits can end the long arm early.",
     ("lip-fine","lip-long","lip-late")),
    ("ownerOrder",1,20,"A new destination during the rise",
     "No reset across a new owner. Check the adjusted animation when motion resumes. "
     "The new order arrives while the other actor is still present.",
     ("lip-stock","lip-fine")),
]


def chart(path,name):
    meta,rows = load(path,False)
    i,end,events,labels,track,ticks = current(path,name)
    if ticks[-1][0]=="Opposing":
        # BLUE still allows other FiredMan events. Show like-for-like primaries.
        _,marks = ticks.pop()
        opponent = [s for s in rows if s[:2]==["shot",i] and s[3]]
        primary = [mark for mark,r in zip(marks,opponent,strict=True) if r[5]=="primary"]
        if primary:
            ticks.append(("Opposing",primary))
    points = {p.t:p for p in samples(rows,i)}
    labels.insert(1,"Geometric view")
    for t,_,bands in track:
        v = points[t].view
        bands.insert(1,"clear" if v and max(v.eye,v.aim)>.5 else "")
    labels[2] = "Personal fix"
    changes = [(t,tag) for t,tag in events if tag not in ("return","adjust")]
    title = name.replace("-"," · ")
    for r in rows:
        if r[1]!=i:
            continue
        if r[0]=="step":
            title += f" · initial x {r[8][0]:.2f} m"
            changes.append((r[2],"check"))
        if r[0]=="offerRise":
            changes.append((r[2],"offer"))
        if r[0]=="clearRise":
            title += " · "+(r[4] or "return issued")
            if all(abs(t-r[2])>2.6 for t,_ in changes):
                changes.append((r[2],"clear"))
        if r[0]=="lateReturn" and all(abs(t-r[2])>2.6 for t,_ in changes):
            changes.append((r[2],"check"))
        if r[0]=="brake" and not r[7]:
            title += " · brake skipped"
    return axis(meta["run"],i,end,changes,labels,track,ticks,title)


def render(source,out):
    COLOUR["clear"] = "#6c98ba"
    parts = [HEAD.replace("Participation from cover","After the soldier stops").replace("a pair","a group"),
             "<p>The blue geometric band is the observer’s clear view, even if the soldier has no fresh fix. "
             "Use Together for simultaneous evidence. The torso band uses sampled times. For exact screening "
             "at each outgoing mark use shots.csv. Event rows show primaries. Dark marks count linked responses at any exposure.</p>",
             "<nav>"]
    for k,(_,_,_,title,_,_) in enumerate(CASES,1):
        parts.append(f'<a href="#case{k}">{k} · {escape(title)}</a>')
    parts.append("</nav>")
    for k,(panel,n,t,title,caption,names) in enumerate(CASES,1):
        path, = (p for p in source.glob(f"*/{panel}-trace-*/*-{n}.rpt") if p.parent.parent.name!="pilots")
        end = load(path,False)[0]["params"][2]
        require(t<end,"outside mission")
        parts.extend([f'<section id="case{k}"><h2>{escape(title)}</h2><p>{escape(caption)}</p>',legend(),
                      '<div class="plots">',*(chart(path,name) for name in names),'</div>',
                      f'<label>Time marker<input type="range" step=".01" min="0" max="{end}" value="{t}">'
                      '<output></output></label></section>'])
    (out/"decisions.html").write_text("\n".join(parts+[SCRIPT]))
