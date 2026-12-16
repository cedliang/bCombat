"""Create stand-alone paired path and event pages from the verified worker logs."""
import argparse
from collections import defaultdict
import csv
from html import escape
import json
from pathlib import Path

from audit import check, verified, HERE
from read import of, one
import run

COLORS = ("#006957", "#b04a19", "#6253a0", "#176691", "#a52866", "#576821",
          "#573923", "#437d9b", "#74518c", "#9b591a", "#274537", "#9d313b")
STYLE = """
:root{color-scheme:light;--ink:#193731;--rule:#d3ded8;--muted:#526760;--cool:#006957;--paper:#f6f7f3}
*{box-sizing:border-box}body{margin:0 auto;max-width:1320px;padding:28px;background:var(--paper);color:var(--ink);
font:15px/1.53 system-ui,sans-serif;font-variant-numeric:tabular-nums}
header,section{border-top:2px solid var(--ink);padding:20px 0 30px}
h1,h2,h3{line-height:1.15;letter-spacing:-.03em;margin:14px 0}h1{font-size:clamp(28px,5vw,55px)}
h2{font-size:25px}h3{font-size:19px}p{max-width:88ch;margin:7px 0 13px}
a{color:#005b71;text-decoration-thickness:1px;text-underline-offset:3px}
nav,small,.minor{font-size:13px;color:var(--muted)}nav a{margin-right:18px;display:inline-block;padding:5px 0}
section:target{border-color:#cc5124}section:target h2:before{content:"● ";color:#cc5124}
.split{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:14px}
article,details{background:white;border:1px solid var(--rule);padding:15px;border-radius:7px;margin:8px 0}
summary{cursor:pointer;font-weight:600}summary:hover,a:hover{color:#a23913}
svg{width:100%;max-height:405px;display:block}
table{border-collapse:collapse;width:100%;font-size:13px}
th,td{padding:6px 9px;border-bottom:1px solid var(--rule);text-align:left;vertical-align:top}
th{font-weight:600;color:var(--muted)}td.num{text-align:right}tr:last-child td{border-bottom:none}
.good{color:var(--cool)}.bad{color:#a13412}.scroll{overflow:auto}b{font-weight:650}
code{font:13px ui-monospace,monospace;overflow-wrap:anywhere}
input,select{font:inherit;background:white;border:1px solid #a2b7af;padding:9px;margin:3px}
.zoom:checked~.split .overview,.zoom:not(:checked)~.split .closeup{display:none}
.zoom+label{font-size:14px;color:var(--cool);cursor:pointer}.zoom{accent-color:var(--cool);cursor:pointer}
@media(max-width:820px){.split{grid-template-columns:1fr}body{padding:14px}article{padding:9px}}
"""


def page(title):
    return ('<!doctype html><html lang="en"><meta charset="utf-8">'
            '<meta name="viewport" content="width=device-width,initial-scale=1">'
            f'<title>{escape(title)}</title><style>{STYLE}</style><body>')


def samples(team, old, i):
    if old:
        return [(t, d[0][i][5], []) for t, d in of(team[0], "sample")]
    return [(t, d[0][5], d[2]) for t, d in of(team[i], "sample")]


def positions(team, old):
    t, initial = one(team[0], "start")
    paths = []
    for i, q in enumerate(team):
        end, state = one(q, "end")
        track = [(t, initial[-1][i][5], [])] + samples(team, old, i) + [(end, state[0][5], [])]
        paths.append(track)
    return paths


def area(coords):
    xs, ys = zip(*(p[:2] for p in coords))
    return min(xs), min(ys), max(xs) - min(xs), max(ys) - min(ys)


def beginning(team, tracks):
    second = of(team[0], "second")
    start = second[0][0] - 2 if second else one(team[0], "start")[0]
    paths, goals = [], []
    for i, track in enumerate(tracks):
        path = [item for item in track if start <= item[0] <= start + 12]
        check(path, "no samples in selected window")
        paths.append(path)
        goals.extend((i, d[3]) for _, d in of(team[i], "issue") if start <= d[1] <= start + 12 and len(d[3]) >= 2)
    return paths, goals


def chart(paths, bounds, edited, goals=()):
    x0, y0, w, h = bounds
    scale = min(442 / max(12, w), 316 / max(12, h))
    def xy(pos):
        return 246 + (pos[0] - x0 - w / 2) * scale, 181 - (pos[1] - y0 - h / 2) * scale
    def point(pos):
        x, y = xy(pos)
        return f"{x:.2f},{y:.2f}"
    def marker(pos, color, size, kind):
        x, y = xy(pos)
        return (f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{size}" stroke="{color}" stroke-width="1.6" '
                f'fill="{color if kind == "End" else "white"}"><title>{kind}</title></circle>')
    step = next(v for v in (1, 2, 5, 10, 20, 50, 100, 200, 500) if v * scale > 34)
    out = ['<svg viewBox="0 0 492 372" xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Original members on the same scale in both builds">',
           '<rect x="0" y="0" width="492" height="372" fill="#f6f8f5"/>',
           f'<path d="M 20 350 h {step*scale:.2f}" stroke="#193731" stroke-width="2"/>',
           f'<text x="20" y="342" font-size="12">{step} m</text><text x="453" y="20" font-size="12">↑ N</text>']
    for i, track in reversed(list(enumerate(paths))):
        color = COLORS[i]
        # Downsample only for drawing. Keep starts, edit, stops and the endpoint.
        line = [track[0]]
        for item in track[1:-1]:
            if item[0] - line[-1][0] >= .35 or line[-1][0] < edited <= item[0]:
                line.append(item)
        line.append(track[-1])
        j = next((j for j, (t, _, _) in enumerate(line) if t >= edited), len(line) - 1)
        for section, dash in ((line[:j+1], ''), (line[j:], 'stroke-dasharray="5 3"')):
            if len(section) < 2:
                continue
            points = " ".join(point(p) for _, p, _ in section)
            out.append(f'<polyline stroke="{color}" stroke-width="2" fill="none" {dash} points="{points}"/>')
        out.append(marker(line[0][1], color, 4.2, "Start"))
        if line[0][0] <= edited <= line[-1][0]:
            out.append(marker(line[j][1], color, 2.9, "Turn"))
        out.append(marker(line[-1][1], color, 3.8, "End"))
    for actor, dest in goals:
        x, y = xy(dest)
        out.append(f'<path d="M{x-5:.2f},{y-5:.2f} l10,10 m-10,0 l10,-10" stroke="{COLORS[actor]}" '
                   f'stroke-width="2.4"><title>Member {actor} · requested goal {dest[:2]}</title></path>')
    return "".join(out) + "</svg>"


def pressure_strip(team, zero):
    """Show the sampled intervals separately from the full-cadence success check."""
    stop = one(team[0], "lull")[0]
    span = stop - zero
    check(span > 0, "missing pressure window")

    def x(t):
        return 24 + 454 * min(1, max(0, (t - zero) / span))

    out = [f'<svg viewBox="0 0 492 {len(team) * 23 + 28}" role="img" '
           'aria-label="Status under pressure from the start to withdrawal, in member order">',
           '<g font-family="system-ui, sans-serif" font-size="12" fill="#304b42">',
           '<text x="24" y="13">0 s</text>',
           f'<text x="478" y="13" text-anchor="end">Withdrawal · {span:.1f} s</text>']
    for i, seq in enumerate(team):
        y = 22 + i * 23
        out += [f'<text x="8" y="{y+11}" fill="{COLORS[i]}">{i}</text>',
                f'<rect x="24" y="{y}" width="454" height="16" fill="#eaeeeb"/>']
        samples = of(seq, "sample")
        for lower, height, shades in ((0, 11, {1: ("#bd4c2c", "Stationary and exposed"),
                                                 2: ("#187867", "Blocked near destination")}),
                                      (12, 4, {3: ("#694095", "Still in hold without current sight")})):
            pieces = []
            for (t, (_, _, flags, _)), (end, _) in zip(samples, samples[1:]):
                lit, chest, torso, seen, near, held, _, _, still = flags
                if not lit or t >= stop or end - t > .8:
                    continue
                if lower:
                    mark = 3 if held and still and not seen else 0
                else:
                    mark = 1 if still and not chest else 2 if near and torso else 0
                if mark:
                    if pieces and pieces[-1][1:] == (t, mark):
                        pieces[-1] = (pieces[-1][0], end, mark)
                    else:
                        pieces.append((t, end, mark))
            for t, end, mark in pieces:
                fill, title = shades[mark]
                out.append(f'<rect x="{x(t):.2f}" y="{y+lower}" width="{x(end)-x(t):.2f}" height="{height}" '
                           f'fill="{fill}"><title>{title} · {t-zero:.2f}–{min(stop,end)-zero:.2f} s</title></rect>')
        for _, issue in of(seq, "issue"):
            if zero <= issue[1] <= stop:
                out.append(f'<path d="M{x(issue[1]):.2f} {y-2}v15" stroke="#142521" stroke-width="1.6">'
                           f'<title>{escape(issue[0])} at {issue[1]-zero:.2f} s</title></path>')
    return "".join(out) + '</g></svg>'


def explain(kind, d):
    if kind == "owner" and d[0] == "cover" and d[1] != "retained":
        return " · ".join(str(s) for s in d[1:] if s and s != "none")
    if kind == "choice":
        scores = ", ".join(f"{k} {score:.1f}" for k, score in d[14])
        return f"{d[0]} · {d[1]} · {d[13]} ({scores})"
    if kind == "issue":
        return f"issue {d[0]} towards {d[3][:2]}"
    if kind == "claim":
        who = f"anchor {d[0]}" if d[0] >= 0 else "shared" if d[3] else "point" if d[2] else "no point"
        return f"claim · {who} {d[2][:2]}"
    if kind == "admit" and d[0] == "bcombat_fnc_task_move_to_cover":
        return ("admitted" if d[2] else "unchanged") + (" over " + d[3] if d[3] else "")
    if kind == "command":
        return "group event · " + d[0]
    if kind in ("exchangeOut", "exchangeBack"):
        return (f"{kind} · original group L {d[0]}, P {d[1]} · same leader {d[2]} · pending watch {d[3]}")
    if kind == "gapInput":
        return f"mission input · {d[0]} · {d[1]} frames after the veto · already confirmed {d[2]}"
    if kind == "replace":
        return f"mission check · {d[0]} · " + ("in scheduled probe" if d[1] else "by clock")
    if kind == "pointGiven":
        return f"fixed Move issued · {d[0]} · {d[1]} frames from the original check"
    if kind == "pendingOrder":
        a, b = d[1]
        return (f"before assignment · L pending {a[0]}, claimed {a[1]} · P pending {b[0]}, claimed {b[1]} "
                f"· P names L {b[2] == 0} · awaiting plan {b[3] == -2}")
    if kind in ("beforeOrder", "beforeChoice"):
        stage = "before mission input" if kind == "beforeOrder" else "at new choice"
        return f"{stage} · {d[1]} in formation · walking {d[3]} · anchored hold {d[4]} · named peer {d[5]}"
    if kind in ("atReturn", "atChoice", "afterSplit", "whenAssigned", "beforeRejoin", "afterRejoin"):
        duration = f" · same claim {d[1]}" if kind != "atReturn" else ""
        stage = {"atReturn": "first return check", "atChoice": "next opportunity",
                 "afterSplit": "after split", "whenAssigned": "order slot",
                 "beforeRejoin": "before rejoin", "afterRejoin": "after rejoin"}[kind]
        peer = "suspended" if d[5] and d[6] == -2 else "named" if d[5] else "none"
        return (f"{stage} · partner moving or holding {d[0]} · same group {d[2]} · peer {peer}"
                f" · anchor {d[3]} · shared {d[4]}" + duration)
    if kind == "afterReturn":
        return f"assignment · {d[0]} · {d[1]} frames after {'self-follow' if d[2] else 'timeout'}"
    if kind == "peerEvent":
        return f"{d[0]} · command {d[4]} · {d[5][1]} · named peer {d[7]}"
    if kind == "second":
        return f"second opportunity · {d[0][0][3]} in formation · anchor {d[2]}"
    if kind in ("interrupted", "lull", "edit", "cue", "between", "intervene", "firstBack", "revised", "smoke", "boundary", "newInput", "twenty"):
        return kind


def yes(value):
    return '<b class="good">yes</b>' if value == "1" else '<b class="bad">no</b>'


def panel(key, team, paths, bounds, members, parent, window, zoom, group):
    u = members[0]
    old = key["bench"] == "bench_return"
    clock = one(team[0], "start")[0]
    edit = one(team[0], "edit")[0]
    log = f'{key["side"]}-s{key["worker"]}.log'
    source = f'../{parent}/{key["run"]}/{log}'
    rows = [f'<article><div class="minor">{key["side"]} · <a href="{source}">{log}</a></div>',
            f'<h3>{key["build"]} &nbsp;<code>{run.PINS[key["build"]][:12]}</code></h3>',
            '<p>All obligations ' + yes(group["groupOK"]) + ' · same formation parents ' + yes(group["together"]) +
            (' · possible early finish' if group.get("nearAfterTravel") == "1" else '') + '</p>',
            '<div class="overview">' + chart(paths, bounds, edit) + '</div>',
            '<div class="closeup">' + chart(window[0], zoom, edit, window[1]) + '</div>',
            '<div class="scroll"><table><tr><th>Actor</th><th>Starts</th><th>Screen</th><th>Gain</th><th>Order</th><th>Free</th></tr>']
    if group.get("actualReturn"):
        proof = "observed first return" if group["actualReturn"] == "1" else "timed fallback"
        later = ("no second cue" if key["scenario"] == "control" else
                 "second approached screen " + yes(group["reached"]))
        rows.insert(-1, f'<p class="minor">{proof} · {later}</p>')
    events, experience = [], []
    for i, q in enumerate(team):
        actor = members[i]
        label = "Leader" if i == 0 else "Partner" if i == 1 else f"Member {i}"
        color = COLORS[i]
        tag = f'<b style="color:{color}">{label}</b>'
        screen = actor["safe" if old else "strict"]
        missed = '<br><small>' + escape(actor["endResult"]) + '</small>' if actor["traveled"] == "0" else ''
        rows.append(f'<tr><td>{tag}<br><small>{escape(actor["duty"])}</small></td>'
                    f'<td>{actor["starts"]}</td><td>{yes(screen)}</td>'
                    f'<td>{float(actor["progress"]):.1f} m</td><td>{yes(actor["traveled"])}{missed}</td>'
                    f'<td>{yes(actor["free"])}</td></tr>')
        if not old:
            goal = actor["firstGoal"]
            if actor["gapScreen"]=="1":
                events.append((clock+float(goal),tag,"physical screen after hand-back and another request, credited to neither"))
            delay = "—" if goal == "na" else f'{float(goal):.2f} s'
            if goal != "na":
                events.append((clock + float(goal), tag, "start of first qualifying interval at an approached destination"))
            if not i and of(q, "second") and actor["startToGoal"] != "na":
                events.append((clock + float(actor["startToGoal"]), tag, "qualifying interval after the new issue"))
            experience.append(f'<tr><td>{tag}</td><td>{delay}</td><td>{float(actor["best"]):.1f} s</td>'
                              f'<td>{float(actor["still"]):.1f} s</td><td>{float(actor["blindStill"]):.1f} s</td>'
                              f'<td>{actor["shots"]}</td><td>{float(actor["lullMetres"]):.1f} m</td></tr>')
        for t, frame, kind, d in q:
            note = explain(kind, d)
            if note and kind in ("command", "claim", "atReturn", "atChoice", "afterSplit", "whenAssigned",
                                 "beforeRejoin", "afterRejoin", "afterReturn", "gapInput", "replace", "pendingOrder", "pointGiven"):
                note += f" · frame {frame}"
            if note and (not i or kind not in ("lull", "edit", "firstBack", "between")):
                events.append((d[1] if kind == "issue" else t, tag, note))
        events.append((q[-1][0], tag, f'final {actor["command"] or "empty"} · parents {actor["form"]}/{actor["formation"]}'))
    if experience:
        rows.append('</table></div><div class="scroll"><table><tr><th>Actor</th><th>First screen</th><th>Longest</th>'
                    '<th>Exposed still</th><th>Blind hold</th><th>Shots</th><th>Lull distance</th></tr>' + "".join(experience))
        rows.append('</table></div>' + pressure_strip(team, clock))
    else:
        rows.append('</table></div>')
    rows.append('<details><summary>Decision and command timeline</summary><div class="scroll"><table>')
    for t, tag, note in sorted(events, key=lambda e: e[0]):
        rows.append(f'<tr><td class="num">{t-clock:.2f}</td><td>{tag}</td><td>{escape(note)}</td></tr>')
    return "".join(rows) + "</table></div></details></article>"


def write(path, target, members, pins, groups):
    pairs = defaultdict(list)
    for key, row, team in verified(path, pins):
        if not team:
            continue
        old = key["bench"] == "bench_return"
        pairs[key["scenario"], key["rep"], key["trial"]].append((key, team, positions(team, old)))
    if not pairs:
        return
    parent = "prior/runs" if path.parent.parent.name == "prior" else "runs"
    out = [page(path.name), '<nav><a href="../index.html">← Evidence index</a>',
           f'<a href="../{parent}/{path.name}/report.md">Original report</a></nav>',
           f'<header><div class="minor">{path.name}</div><h1>Paired paths</h1>',
           '<p>Matched lanes share a scale. Hollow circles mark initial positions, dashed lines show travel after the final edit, '
           'and the solid dots mark the last sample. The closer view shows the actual destinations as crosses. '
           'Time is in simulation seconds from the start of observation.</p>']
    if old:
        out.append('<p>Screen requires a blocked chest ray for a second in the original study. It can precede the move.</p>')
    else:
        out.append('<p>Screen requires both rays blocked for one second near a destination the soldier approached. '
                   'It can refer to the first of two detours. Longest is the longest screen there. Blind hold is '
                   'stationary time in a hold without current personal sight. Lull distance is net displacement '
                   'between withdrawal and the final edit.</p>')
        out.append('<p>Before withdrawal, rows 0, 1 and onward show the original members in order. '
                   '<b style="color:#bd4c2c">Red</b> means stationary and exposed. '
                   '<b style="color:#187867">Green</b> marks both lines blocked near an approached destination. '
                   'The <b style="color:#694095">purple underline</b> marks stationary holds without current sight. '
                   'Ticks mark travel or animation calls. These are approximate sampled intervals. '
                   'The screen test also requires continuity.</p>')
    out.append('<p>Gain is distance closed on the assigned obligation after the turn. Order also requires the correct '
               'live plan. Free checks for remaining movement control. A free actor can still be stopped.</p><nav>')
    for (sc, rep, lane) in pairs:
        if lane == 0:
            out.append(f'<a href="#{sc}-{rep}-0">{sc} · {rep}</a>')
    out.append('</nav></header>')
    for (sc, rep, lane), sides in pairs.items():
        check(len(sides) == 2, path, sc, lane)
        coords = [pos for _, _, paths in sides for track in paths for _, pos, _ in track]
        bounds = area(coords)
        windows = [beginning(team, tracks) for _, team, tracks in sides]
        zoom = area([p for paths, _ in windows for path in paths for _, p, _ in path] +
                    [goal for _, goals in windows for _, goal in goals])
        anchor = f"{sc}-{rep}-{lane}"
        role = members[path.name, "base", sc, rep, lane][0]["role"]
        prompt = ("Show the 12 seconds around the second opportunity"
                  if of(sides[0][1][0], "second") else "Show the first 12 seconds")
        out.append(f'<section id="{anchor}"><div class="minor">{sc} · repeat {rep} · lane {lane}</div>'
                   f'<h2>{escape(role)} <a href="#{anchor}">#</a></h2>'
                   f'<input type="checkbox" class="zoom" id="view-{anchor}">'
                   f'<label for="view-{anchor}">{prompt} and issued destinations</label><div class="split">')
        for (key, team, tracks), window in zip(sides, windows, strict=True):
            group = members[path.name, key["side"], sc, rep, lane]
            summary = groups[path.name, key["side"], sc, rep, lane]
            out.append(panel(key, team, tracks, bounds, group, parent, window, zoom, summary))
        out.append('</div><nav><a href="#">Top</a><a href="../index.html">Evidence index</a></nav></section>')
    (target / (path.name + ".html")).write_text("".join(out) + '</body></html>\n')


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("members", type=Path)
    p.add_argument("output", type=Path)
    p.add_argument("runs", type=Path, nargs="+")
    a = p.parse_args()
    members = defaultdict(list)
    with a.members.open() as f:
        for r in csv.DictReader(f):
            members[r["run"], r["side"], r["scenario"], int(r["rep"]), int(r["trial"])].append(r)
    with (a.members.parent / "groups.csv").open() as f:
        groups = {(r["run"], r["side"], r["scenario"], int(r["rep"]), int(r["trial"])): r
                  for r in csv.DictReader(f)}
    pins = json.loads((HERE / "pins.json").read_text())
    a.output.mkdir(parents=True)
    for path in sorted(a.runs):
        write(path, a.output, members, pins, groups)
    print(len(list(a.output.glob("*.html"))), "paired path files")


if __name__ == "__main__":
    main()
