"""Align actual postures, perception and events with the single pre-action forecast."""
from html import escape

from checks import require
from timeline import HEAD, SCRIPT, axis, current, legend, load

EXAMPLES = [
    ("fineWall",1,"Three heights at one stop",
     "Start in the middle kneel. Compare no change, a higher kneel and an ordinary rise. "
     "Look at both the torso band and the dark outgoing events. At 22 s each active arm gets one return check.",
     ("lip-stay","lip-up","lip-rise")),
    ("readHeight",1,"Six centimetres more wall",
     "The two high kneels received the same prediction for eye visibility. "
     "The extra check 10 cm below the eye separates the two. Both actors spend time observing.",
     ("lip-up","high-up")),
    ("readSide",2,"The useful pose changes with the stop",
     "On the inner mark compare staying adjusted with returning early. "
     "On the middle mark inspect the same two treatments. The forecast for an early return describes the position afterwards.",
     ("inner-edge","inner-nudge","middle-edge","middle-nudge")),
    ("fineDuel",3,"A scheduled return that could not run",
     "The opponent may respond from 7 to 25 s. A fire task is active at the fine adjustment’s return check. "
     "Watch what happens to the pose, movement claim and progress after that.",
     ("lip-stay","lip-up","lip-rise")),
    ("readChanged",1,"When a remembered opening ages",
     "The other actor moves at 6 s and again at 23 s. Compare the forecast with the records before and after "
     "the second move. The mission supplies no update to the soldier.",
     ("middle-stay","middle-nudge","middle-edge")),
]


def chart(path,role):
    meta,rows = load(path,False)
    i,end,events,labels,track,ticks = current(path,role)
    # Only mark the two offers for this actor, not other arms' reset checks.
    tags = {"oppose":"on","lull":"off","away":"move 1","back":"move 2"}
    changes = [(t,tags.get(name,name)) for t,name in events if name not in ("adjust","return")]
    a,b = (s for s in rows if s[:2]==["fine",i])
    arm = role.split("-")[-1]
    name = {"stay":"unchanged","nudge":"early return","edge":"held right",
            "up":"high kneel","rise":"stand"}[arm]
    headline = role.split("-")[0].title()+" · "+name
    forecast = next((s[3] for s in rows if s[:2]==["forecast",i]),None)
    if forecast:
        if forecast[0]!="ok":
            headline += " · "+forecast[0]
        else:
            _,n,v,m = next(r for r in forecast[6] if r[0]==arm)
            headline += f" · predicted {n}/3 · eye {'clear' if v>.5 else 'blocked'} · lower {'clear' if m>.5 else 'blocked'}"
    if arm!="stay":
        label = "pair" if arm=="nudge" and not b[5] else "offer"
        changes.append((a[2],a[5] or label))
        if label!="pair":
            changes.append((b[2],b[5] or "reset"))
    return axis(meta["run"],i,end,changes,labels,track,ticks,headline),end


def render(source,out):
    parts = [HEAD.replace("Participation from cover","Playing around cover").replace("a pair","a group"),
             "<p>The pair marker combines commands one second apart. A reason such as busy means no command "
             "ran at that check. Predictions are logged separately from the action. The lower check is a "
             "second view sample. Only the dark outgoing marks show linked responses.</p>"]
    for panel,rotation,title,caption,roles in EXAMPLES:
        path, = [p for p in source.glob(f"*/{panel}-trace-*/*-{rotation}.rpt") if p.parent.parent.name!="pilots"]
        plots = [chart(path,name) for name in roles]
        require(len({v for _,v in plots})==1,"different clocks")
        parts.extend([f"<section><h2>{escape(title)}</h2><p>{escape(caption)}</p>",legend(),
                      '<div class="plots">',*(s for s,_ in plots),'</div>',
                      f'<label>Time marker<input type="range" step=".01" min="0" max="{plots[0][1]}" value="17">'
                      '<output></output></label></section>'])
    (out/"holds.html").write_text("\n".join(parts+[SCRIPT]))
