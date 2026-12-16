"""Illustrate three recorded same-mission comparisons. No archive HTML or JavaScript is read."""
from html import escape

from checks import require
from timeline import HEAD, SCRIPT, axis, current, legend, load

CASES = [
    ("offset", 10, "middle", ("stay","once","three"),
     "How an improvement was lost",
     "Compare the same soldier after the first and second returns in the bottom strip. "
     "The claim continues while the torso band disappears. Compare with stopping after the first return."),
    ("offsetOrder", 1, "inner", ("stay","once","leave"),
     "A useful adjustment that survived a new order",
     "Watch the adjusted pose and the outgoing events before the order at 32 s. "
     "The bottom soldier moves away and is still adjusted at the end."),
    ("offsetDuel", 1, "middle", ("stay","once"),
     "The return that did not run",
     "The opponent may respond from 10 s (on) to 43 s (off). The lower soldier is busy at 16 s. "
     "Follow the loss of screening, then the opposing and outgoing events.")
]
LABELS = {"stay":"Stay", "once":"One attempt", "three":"Up to three", "leave":"No return"}


def chart(path, name, arm):
    meta, rows = load(path,False)
    i, end, events, labels, track, ticks = current(path,name)
    tags = {"oppose":"on", "lull":"off"}
    events = [(t,tags.get(tag,tag)) for t,tag in events if tag not in ("adjust","return")]
    pulses = [s for s in rows if s[:2]==["pulse",i]]
    for s in pulses:
        if s[3]>=0:
            events.append((s[2],s[6] or ("back" if s[4] else "out")))
    # Summarise positions from recorded polls, never the nominated point.
    stop = min(t for t,tag in events if tag in ("order","gone"))
    times = [s[2]+1 for s in pulses if s[4] and s[3]>=0] + [stop]
    polls = [s for s in rows if s[:2]==["poll",i]]
    coords = [pulses[0][14][0]] + [next(s[3][0][0] for s in reversed(polls) if s[2]<t) for t in times]
    title = LABELS[arm] + "    ·    x in m    " + " → ".join(f"{x:.2f}" for x in coords)
    return axis(meta["run"],i,end,events,labels,track,ticks,title), end


def render(source, out):
    parts = [HEAD.replace("Participation from cover","After a small adjustment").replace("a pair","the strips"),
             "<p>Each group uses one mission and one assigned mark. The headings give the actual east coordinate "
             "at 12 s, one second after each scheduled return, then just before removal or order. "
             "“out” and “back” indicate issued commands. A reason marks a skipped one. "
             "The magenta band shows the observed pose. Compare with the report for the geometry at each event.</p>"]
    for panel, rotation, site, arms, title, caption in CASES:
        path, = source.glob(f"*/{panel}-trace-*/*-{rotation}.rpt")
        charts, lengths = [], set()
        for arm in arms:
            svg, until = chart(path,f"{site}-{arm}",arm)
            charts.append(svg)
            lengths.add(until)
        require(len(lengths)==1,"mismatched clocks")
        parts.extend([f'<section><h2>{escape(title)}</h2><p>{escape(caption)}</p>',legend(),
                      '<div class="plots">',*charts,'</div>',
                      f'<label>Time marker<input type="range" step=".01" min="0" max="{until}" value="16.5">'
                      '<output></output></label></section>'])
    (out/"positions.html").write_text("\n".join(parts+[SCRIPT]))
