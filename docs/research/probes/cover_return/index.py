"""Create an offline index and paired travel plots from a complete study archive."""
import csv
from collections import defaultdict
from html import escape
from pathlib import Path
import sys

from read import of, one, read_events, read_manifest

STYLE = """<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>Cover return study</title>
<style>body{max-width:1120px;margin:2em auto;padding:0 1em;font:16px/1.5 system-ui;color:#142a36}
a{color:#065c99}h1,h2{line-height:1.2}pre{overflow:auto}
table{border-collapse:collapse;width:100%;font-variant-numeric:tabular-nums}
td,th{padding:.35em .65em;text-align:left;border-bottom:1px solid #cedbdd}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(320px,1fr));gap:1em}
article{border:1px solid #c6d0d2;padding:1em;border-radius:.5em}
svg{width:100%;background:#f6f8f7}small{color:#34505e}summary{cursor:pointer}
:target{background:#fff5e4}section{padding:1em 0}code{font-size:14px}</style><body id="top">"""


def plot(team, row):
    # Both plots use the same scale. Centre on this leader at the edit.
    edit, (at, _) = one(team[0], "edit")
    x0, y0 = at[0][5][:2]
    start = one(team[0], "start")[0]
    post = [(edit, at)] + [(t, d[0]) for t, d in of(team[0], "sample") if t > edit]
    post.append((one(team[0], "end")[0], [one(e,"end")[1][0] for e in team]))
    colors = ["#006b71", "#c4530e", "#6032a4"]
    xy = [[(round(m[5][0]-x0,1), round(y0-m[5][1],1)) for m in roster] for _,roster in post]
    svg = '<svg viewBox="-180 -175 360 335" aria-label="Travel after the waypoint edit">'
    for i in range(-175,176,25):
        svg += f'<path d="M{i} -175V160 M-180 {i}H180" stroke="#dce4e4" stroke-width=".5"/>'
    svg += '<text x="-171" y="-161" font-size="10">↑ N　　25 m grid</text>'
    for j, pts in enumerate(zip(*xy)):
        points = " ".join(f"{x},{y}" for x,y in pts)
        svg += f'<polyline points="{points}" stroke="{colors[j]}" stroke-width="2" fill="none"/>'
        for k,(x,y) in enumerate(pts):
            r = 4 if k in (0,len(pts)-1) else 1.7
            fill = colors[j] if k else "white"
            svg += (f'<circle cx="{x}" cy="{y}" r="{r}" fill="{fill}" stroke="{colors[j]}">'
                    f'<title>Member {j} at +{post[k][0]-edit:.1f} s</title></circle>')
    log = f"../runs/{row['run']}/{row['side']}-s{row['worker']}.log"
    body = f"""<article><b>{row['build']}</b> · <a href="{log}">{row['side']} worker {row['worker']}</a>
<p>{'Obeyed' if row['obeyed']=='1' else 'Missed'} · gain {float(row['gain']):.1f} m ·
leader screened {float(row['screen']):.1f} s · group clear at edit {row['clear']}</p>{svg}</svg>
<details><summary>Decisions and returns by member</summary><table><tr><th>+s</th><th>AI</th><th>Observation</th></tr>"""
    lines = []
    for j, events in enumerate(team):
        for t, _, event, d in events:
            if event == "choice":
                note = f"{d[1]} · {d[12]} · " + ", ".join(f"{k} {v:.1f}" for k,v in d[14]) + " → " + d[13]
            elif event == "claim":
                note = f"anchor {d[0]} · saved {d[2]} · shared {d[3]}"
            elif event == "owner" and d[0] == "cover":
                note = " · ".join(d[1:])
            elif event == "issue":
                t, note = d[1], "first issue " + d[0]
            elif event == "exit":
                note = " · ".join(d)
            elif event == "edit":
                note = "edit waypoint"
            elif event == "end":
                note = f"parents {d[0][1:3]} · {d[0][0]} {d[0][4]}"
            else:
                continue
            lines.append((t,j,note))
    for t,j,note in sorted(lines, key=lambda x:x[0]):
        body += f"<tr><td>{t-start:.2f}</td><td>{j}</td><td>{escape(note)}</td></tr>"
    return body + "</table></details></article>"


def main(root):
    pages = root/"paths"
    pages.mkdir()
    with (root/"tables/groups.csv").open() as f:
        rows = list(csv.DictReader(f))
    index = STYLE + """<h1>Cover and the next turn</h1>
<p>Open a run for both soldiers’ paths and decisions. A correct leader plan and over 10 m of travel
are required. A member can remain under the right parent and still go the wrong way.</p>
<p><a href="README.md">Study guide</a> · <a href="report.md">Research report</a> ·
<a href="tables/groups.csv">Groups</a> · <a href="tables/members.csv">Members</a> ·
<a href="tables/choices.csv">Choices</a> · <a href="tables/counts.csv">Counts</a> ·
<a href="manifest.json">Manifest</a> · <a href="SHA256SUMS">SHA-256</a></p>
<h2>Examples</h2>
<p><a href="paths/ab1-1d11ec4f79d9.html#overlap-1-1">Same refusal, different returns</a> ·
<a href="paths/ab1-1d11ec4f79d9.html#overlap-4-4">Movement replaced before replay</a> ·
<a href="paths/ab1-ecb8e24d8985.html#activity-1-6">Private order after rejoining</a> ·
<a href="paths/ab1-d81f803f261a.html#encounter-2-6">Unscripted cancellation and new move</a></p>
<h2>Runs</h2><table><tr><th>Trace</th><th>Base</th><th>Head</th><th>Mission pairs</th><th>Evidence</th></tr>"""
    for run in sorted((root/"runs").glob("ab1-*")):
        meta = read_manifest(run)["metadata"]
        arms = {}
        pairs = defaultdict(list)
        for r in rows:
            if r["run"] == run.name:
                arms[r["side"]] = r["build"]
                pairs[r["scenario"],r["rep"],r["trial"]].append(r)
        index += (f'<tr><td><a href="paths/{run.name}.html">{run.name}</a></td><td>{arms["base"]}</td>'
                  f'<td>{arms["head"]}</td><td>{len(meta["worker_pbos"])}</td><td>')
        for f in ["rows.csv","manifest.json","plan.json","report.md"]:
            index += f'<a href="runs/{run.name}/{f}">{f}</a> '
        index += f'<a href="review/{run.name}.md">analysis</a></td></tr>'
        page = STYLE + f'<a href="../index.html">All runs</a><h1>{run.name}</h1>'
        page += """<p>Each plot shows 20 seconds of travel after the westward edit, centred on the leader
at the edit. White centres mark the start, solid circles the end. Teal is the leader, orange the partner,
purple a third member. Points are about one second apart. Hover over a point for elapsed time.</p>"""
        cache = {}
        sections = []
        for (sc, rep, trial), pair in sorted(pairs.items()):
            key = f"{sc}-{rep}-{trial}"
            if trial == "0":
                page += f"<p>{sc} · repeat {rep}　"
            page += f'<a href="#{key}">{trial}</a>　'
            if trial == "8":
                page += "</p>"
            goal = "keep point" if pair[0]["point"] == "1" else "turn west"
            section = f'<section id="{key}"><a href="#top">Top</a><h2>{key} · {pair[0]["role"]} · {goal}</h2><div class="grid">'
            for row in sorted(pair,key=lambda r:r["side"]):
                path = run / f'{row["side"]}-s{row["worker"]}.log'
                if path not in cache:
                    cache[path] = read_events(path)
                section += plot([cache[path][sc,int(trial),j] for j in range(int(row["members"]))],row)
            sections.append(section + "</div></section>")
        (pages/f"{run.name}.html").write_text(page + "".join(sections) + "</body></html>")
    (root/"index.html").write_text(index + "</table></body></html>")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
