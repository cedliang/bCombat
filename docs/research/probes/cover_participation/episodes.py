"""Trace transitions separately from assignment totals. Never credit an unobserved interval."""
from math import dist

from readout import View, screen, sight, fresh, spans


def reacquisition(key, track, shots, active, limit, prior_sight=False):
    """A two-second sight loss, with at least one earlier corroborated sample.

    A matching shot during a sight loss remains evidence of action. End with
    a new corroborated time stamp or explicitly mark the interval incomplete.
    """
    # The start record immediately precedes the mission change and first poll.
    # Warm lanes can lose a real sighting as soon as the obstacle appears.
    last = 0 if prior_sight else None
    lost = None
    for l,r,p in spans(track,0,active,limit):
        if last is not None and l!=last:
            if lost is not None and last-lost>=2:
                yield loss(key,track,shots,lost,last,"gap",limit)
            last = lost = None
        if not p.view:
            continue
        if sight(p.view) and (lost is None or p.view.seen>=lost):
            if lost is not None and l-lost>=2:
                yield loss(key,track,shots,lost,l,"renewed",limit)
            lost = None
            last = r
        elif last is not None:
            if lost is None:
                lost = l
            last = r
    if lost is not None and last-lost>=2:
        yield loss(key,track,shots,lost,last,"cutoff" if last==active else "gap",limit)


def loss(key,track,shots,a,b,reason,limit):
    first = next((p for p in track if p.t==a),None)
    window = list(spans(track,a,b,limit))
    hits = [s for s in shots if s["matched"]]
    return dict(**key,at=a,until=b,result=reason,span=b-a,fromStart=int(a==0),
                claim=int(first.body.claimed) if first else None,
                screen=sum(r-l for l,r,p in window if p.view and screen(p.view)),
                fresh=sum(r-l for l,r,p in window if p.view and fresh(p.view)),
                during=sum(a<=s["at"]<b for s in hits))


def probes(key,shots,rows,events):
    """Pass-through calls in the pressure and short-step panels only."""
    for event in rows:
        if event[0] not in ("here","peekSearch") or event[1]!=key["id"]:
            continue
        t = event[2]
        output = dict(**key,at=t,kind=event[0])
        if event[0]=="here":
            _,_,_,intent,near,distance,prediction,anchor,view = event
            v = View(*view) if view else None
            launched = any(e[0]=="owner" and e[2]==t and e[3][2:4]==["requested","halt"] for e in events)
            output.update(intent=intent,near=int(near),distance=distance,stance=prediction,
                          anchor=anchor,screen=int(screen(v)) if v else None,seen=int(sight(v)) if v else None,
                          prior=sum(t-3<=s["at"]<t and s["hitAt"] is not None and s["hitAt"]<t and
                                    s["screen"]==1 for s in shots),requested=int(launched))
        else:
            _,_,_,anchor,origin,goal,stance,held = event
            launched = any(e[0]=="initiative" and e[2]==t and e[6]=="shift" for e in events)
            output.update(anchor=anchor,start=origin,goal=goal,stance=stance,claimed=int(held),
                          distance=dist(origin[:2],goal[:2]) if goal else None,requested=int(launched))
        yield output


def incoming(key,events):
    """Registered opposing responses by unique serial. Event geometry only where available."""
    seen = set()
    shots = {e[4]:e for e in events if e[0]=="shot" and e[3]}
    for e in events:
        if e[0]!="impact" or e[3] or not e[5] or e[4]<=0 or e[4] in seen:
            continue
        seen.add(e[4])
        s = shots[e[4]]
        start = View(*s[6]) if s[6] else None
        end = View(*e[6]) if len(e)>6 and e[6] else None
        yield dict(**key,serial=e[4],at=s[2],hitAt=e[2],
                   issued=start.wall if start else None,landed=end.wall if end else None,
                   screened=int(screen(end)) if end else None,
                   shoulders=int(end.wall&199==199) if end else None)
