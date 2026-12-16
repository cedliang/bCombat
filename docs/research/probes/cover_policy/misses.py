"""Locate every missed actor or formation obligation in its own paired worker trace."""
import argparse
from html import escape
import csv
from pathlib import Path

from audit import check
from traces import page

FIELDS = ("build", "other", "duty", "result", "twin")


def identity(row, other=False):
    side = row["side"]
    if other:
        side = {"head": "base", "base": "head"}[side]
    return (*[row[f] for f in ("run", "bench", "scenario", "rep", "trial")], side)


def evidence(tables):
    def rows(name):
        with (tables / (name + ".csv")).open() as f:
            yield from csv.DictReader(f)
    labels = {r["run"]: r["label"] for r in rows("ledger")}
    groups = {identity(g): g for g in rows("groups")}
    # Denominators include every original actor, even those never offered
    # a detour. The same actor number in the other build is the comparison.
    other = {(identity(m), m["member"]): m["traveled"] for m in rows("members")}
    seen = set()
    for m in rows("members"):
        here, there = identity(m), identity(m, True)
        g, peer = groups[here], groups[there]
        if g["groupOK"] == "1":
            check(m["traveled"] == "1", here, "group without all actors")
            continue
        formation = g["allTraveled"] == "1"
        if m["traveled"] == "1" and not (formation and m["member"] == "0"):
            continue
        seen.add(here)
        equivalent = other[there, m["member"]]
        same = peer["groupOK"] if formation else equivalent
        path = f'paths/{g["run"]}.html#{g["scenario"]}-{g["rep"]}-{g["trial"]}'
        who = "group" if formation else ("leader" if m["member"] == "0" else "member " + m["member"])
        yield dict(build=g["build"], other=peer["build"], duty=m["duty"], actor=who,
                   result="formation only" if formation else m["endResult"],
                   twin="met" if same == "1" else "missed", path=path,
                   label=labels[g["run"]], place=f'{g["scenario"]} · {g["role"]} · {g["side"]}',
                   key=f'{g["run"]} · worker {g["worker"]} · repeat {g["rep"]} · lane {g["trial"]}',
                   progress="" if formation else f'{float(m["progress"]):+.1f} m',
                   near=g.get("nearAfterTravel") == "1",
                   trace="" if formation else " · ".join(filter(None, (m["decline"], m["releases"]))))
    check(seen == {k for k, g in groups.items() if g["groupOK"] == "0"}, "missing group failures")


def create(tables, output):
    rows = sorted(evidence(tables), key=lambda r: (r["build"], r["other"], r["label"], r["key"]))
    labels = ("Build", "Compared with", "Obligation", "Final observation", "Other side")
    out = [page("Missed orders"), '''<nav><a href="index.html">← Evidence index</a>
<a href="tables/members.csv">All members</a> <a href="tables/groups.csv">All assignments</a></nav>
<h1>Missed orders</h1>
<p>Find a counterexample and open its paired paths. These are failures under the original travel check.
The opposite side may have had a different opportunity or no detour. The list includes identical builds and
imposed conflicts. It does not estimate how often a mission will fail.</p>
<p>One row per soldier who missed the assigned plan or did not gain over ten metres.
“Formation only” gives one row per group when every member passed but the formation did not.
“Other side” scores the same actor, or the complete group for a formation failure.
A possible early finish is marked separately. The final plan cannot establish who issued it.</p>
<style>label{display:flex;flex-direction:column;font-size:13px;font-weight:600}
form{display:flex;flex-wrap:wrap;gap:10px;align-items:end}
td:first-child{width:36%}td{min-width:104px}td:last-child{width:28%}
.scroll{max-height:74vh}th{background:var(--paper);position:sticky;top:0}
tr:nth-child(odd){background:#eaf2ed}</style>
<form onsubmit="return false"><label>Find<input id="q" type="search" placeholder="Run, role or reason"></label>''']
    for field, label in zip(FIELDS, labels):
        values = sorted({r[field] for r in rows})
        items = "".join(f'<option>{escape(v)}</option>' for v in values)
        out.append(f'<label>{label}<select data-key="{field}"><option value="">All</option>{items}</select></label>')
    out.append(f'</form><p><output>{len(rows)} rows</output></p><div class="scroll"><table>'
               '<thead><tr><th>Paired paths</th><th>Build / other</th><th>Assignment</th><th>Other side</th>'
               '<th>Observed result</th></tr></thead><tbody>')
    for r in rows:
        attrs = " ".join(f'data-{k}="{escape(r[k])}"' for k in FIELDS)
        extra = "<br>Possible early finish" if r["near"] else ""
        out.append(f'<tr {attrs}><td><a href="{escape(r["path"])}">{escape(r["label"])}</a><br>'
                   f'{escape(r["place"])}<br><small>{escape(r["key"])}</small></td>'
                   f'<td><b>{escape(r["build"])}</b> / {escape(r["other"])}</td>'
                   f'<td>{escape(r["duty"])}<br>{escape(r["actor"])}</td><td>{r["twin"]}</td>'
                   f'<td>{escape(r["result"])} {r["progress"]}{extra}<br><small>{escape(r["trace"])}</small></td></tr>')
    out.append('''</tbody></table></div><script>
const filters=Array.from(document.querySelectorAll('select')), q=document.querySelector('#q');
const rows=Array.from(document.querySelectorAll('tbody tr'), r=>[r,r.textContent.toLowerCase()]);
function refresh(){
 let count=0;
 const text=q.value.trim().toLowerCase();
 for (const [r,label] of rows){
   const show=filters.every(s=>!s.value||r.dataset[s.dataset.key]===s.value)&&label.includes(text);
   if(show) count++;
   r.hidden=!show;
 }
 document.querySelector('output').textContent=count+' rows';
}
document.querySelector('form').addEventListener('input',refresh);
</script></body></html>''')
    with output.open("x") as f:
        f.write("\n".join(out) + "\n")
    print(len(rows), "actor misses and formation-only results")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("tables", type=Path)
    cli.add_argument("output", type=Path)
    opts = cli.parse_args()
    create(opts.tables, opts.output)
