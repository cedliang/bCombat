#!/usr/bin/env python3
"""One self-contained HTML page summarising the encounter arms: movement authority per cover claim, and combat
outcomes against the pinned build, each with its 95% interval and a table view.

Usage: summary_viz.py OUT.html TMPDIR

TMPDIR is tmp/attack_authority_claude (reads fight/ and fight_aa/). Same estimates as tables.py (authority and
encounters), same seed. Arms are rows, so identity is position and label; one hue marks estimates.
"""
import html
import statistics
import sys
from collections import defaultdict
from pathlib import Path

import fight_summary as fs
import tables

ARM_NOTE = {
    "base": "pinned build",
    "noatk": "ATTACK suppressed",
    "pulse": "pulse at cover travel",
    "commit": "pulse in moves and holds",
    "lease": "pulse at travel and in holds",
    "proto": "lease build",
    "repeat": "base, same build again",
}
COMBAT = [("eastDead", "East killed per site (of 4)"), ("westDead", "West killed per site (of 6)"),
          ("shots", "West shots per site")]


def authority_rows(tmp):
    tables.encounter_sites(tmp)
    by = defaultdict(list)
    for r in fs.CLAIMS:
        by[r["arm"]].append(r)
    out = []
    for label, den, num in tables.AUTHORITY:
        rows = []
        for a in tables.LOADED:
            if a in by:
                est, lo, hi, n = tables.cluster_share(by[a], den, num)
                rows.append({"arm": a, "est": est, "lo": lo, "hi": hi, "n": n})
        out.append((label, rows))
    return out


def combat_rows(tmp):
    rows = tables.encounter_sites(tmp)
    by = defaultdict(lambda: defaultdict(list))
    for r in rows:
        by[r["arm"]][r["cond"]].append(r)
    # The same-build repeat (fight_aa) against the original runs of the same cycles: the noise scale.
    rep = defaultdict(lambda: defaultdict(list))
    rep_cycles = set()
    for r in tables.encounter_sites(tmp, dirs=("fight_aa",)):
        rep[r["cond"]]["repeat"].append(r)
        rep_cycles.add(r["cycle"])
    tables.encounter_sites(tmp)  # leave CLAIMS as the main runs
    out = []
    for key, label in COMBAT:
        lines = []
        for a in tables.LOADED[1:]:
            if a not in by:
                continue
            conds = sorted(by[a])
            ga = [[r[key] for r in by[a][c] if r[key] == r[key]] for c in conds]
            gb = [[r[key] for r in by["base"][c] if r[key] == r[key]] for c in conds]
            est, lo, hi = tables.diff_ci(ga, gb, statistics.mean)
            lines.append({"arm": a, "est": est, "lo": lo, "hi": hi, "n": sum(len(g) for g in ga)})
        if rep:
            conds = sorted(rep)
            ga = [[r[key] for r in rep[c]["repeat"] if r[key] == r[key]] for c in conds]
            gb = [[r[key] for r in by["base"][c] if r[key] == r[key] and r["cycle"] in rep_cycles] for c in conds]
            est, lo, hi = tables.diff_ci(ga, gb, statistics.mean)
            lines.append({"arm": "repeat", "est": est, "lo": lo, "hi": hi, "n": sum(len(g) for g in ga)})
        base = [r[key] for c in by["base"] for r in by["base"][c] if r[key] == r[key]]
        out.append((label, statistics.mean(base), lines))
    return out


def fmt(v, digits=2):
    return "–" if v != v else (f"{v:.{digits}f}" if abs(v) < 10 else f"{v:.0f}")


def dot_chart(rows, lo, hi, zero=None, signed=False, pct=False):
    """Horizontal dot-and-interval chart: one row per arm, an x axis from lo to hi."""
    w, left, right, rh, top = 560, 190, 24, 30, 10
    h = top + rh * len(rows) + 34
    span = hi - lo or 1

    def x(v):
        return left + (min(max(v, lo), hi) - lo) / span * (w - left - right)

    def lab(v):
        if pct:
            return f"{v * 100:+.0f} %" if signed else f"{v * 100:.0f} %"
        return (f"{v:+.2f}" if abs(v) < 10 else f"{v:+.0f}") if signed else fmt(v)

    parts = [f'<svg viewBox="0 0 {w} {h}" width="100%" role="img" class="chart">']
    ticks = [lo + span * i / 4 for i in range(5)]
    for t in ticks:
        parts.append(f'<line x1="{x(t):.1f}" x2="{x(t):.1f}" y1="{top}" y2="{h - 28}" class="grid"/>')
        parts.append(f'<text x="{x(t):.1f}" y="{h - 12}" class="tick" text-anchor="middle">{html.escape(lab(t))}</text>')
    if zero is not None:
        parts.append(f'<line x1="{x(zero):.1f}" x2="{x(zero):.1f}" y1="{top}" y2="{h - 28}" class="zero"/>')
    for i, r in enumerate(rows):
        y = top + rh * i + rh / 2
        name = r["arm"]
        parts.append(f'<text x="8" y="{y + 4:.1f}" class="arm">{html.escape(name)}'
                     f'<tspan class="note"> {html.escape(ARM_NOTE.get(name, ""))}</tspan></text>')
        if r["est"] != r["est"]:
            parts.append(f'<text x="{left}" y="{y + 4:.1f}" class="note">no cases</text>')
            continue
        tip = f'{name}: {lab(r["est"])} (95 % interval {lab(r["lo"])} to {lab(r["hi"])}, n {r["n"]})'
        cls = "ref" if name == "repeat" else "est"
        parts.append(f'<g class="mark {cls}"><title>{html.escape(tip)}</title>'
                     f'<rect x="{left - 4}" y="{y - rh / 2:.1f}" width="{w - left - right + 8}" height="{rh}" class="hit"/>'
                     f'<line x1="{x(r["lo"]):.1f}" x2="{x(r["hi"]):.1f}" y1="{y:.1f}" y2="{y:.1f}" class="whisker"/>'
                     f'<circle cx="{x(r["est"]):.1f}" cy="{y:.1f}" r="5" class="dot"/>'
                     f'<text x="{x(r["est"]):.1f}" y="{y - 9:.1f}" class="val" text-anchor="middle">{html.escape(lab(r["est"]))}</text></g>')
    parts.append("</svg>")
    return "".join(parts)


def table(rows, signed=False, pct=False):
    def lab(v):
        if v != v:
            return "–"
        if pct:
            return f"{v * 100:+.1f} %" if signed else f"{v * 100:.1f} %"
        return (f"{v:+.2f}" if abs(v) < 10 else f"{v:+.0f}") if signed else fmt(v)
    body = "".join(f'<tr><td>{html.escape(r["arm"])}</td><td>{lab(r["est"])}</td><td>{lab(r["lo"])} to {lab(r["hi"])}</td>'
                   f'<td>{r["n"]}</td></tr>' for r in rows)
    return ('<details><summary>Table view</summary><table><thead><tr><th>Arm</th><th>Estimate</th>'
            f'<th>95 % interval</th><th>n</th></tr></thead><tbody>{body}</tbody></table></details>')


CSS = """
.viz-root { color-scheme: light; --page:#f7f7f7; --surface-1:#ffffff; --text-primary:#191919; --text-secondary:#666666;
  --grid:#e7e7e7; --axis:#8a8a8a; --border:rgba(11,11,11,0.10); --series-1:#257de0; --ref:#6b6b6b; }
@media (prefers-color-scheme: dark) { :root:where(:not([data-theme="light"])) .viz-root { color-scheme: dark;
  --page:#0f0f0f; --surface-1:#191919; --text-primary:#efefef; --text-secondary:#9c9c9c; --grid:#303030; --axis:#8a8a8a;
  --border:rgba(255,255,255,0.10); --series-1:#338ced; --ref:#9c9c9c; } }
:root[data-theme="dark"] .viz-root { color-scheme: dark; --page:#0f0f0f; --surface-1:#191919; --text-primary:#efefef;
  --text-secondary:#9c9c9c; --grid:#303030; --axis:#8a8a8a; --border:rgba(255,255,255,0.10); --series-1:#338ced; --ref:#9c9c9c; }
body { margin:0; }
.viz-root { background:var(--page); color:var(--text-primary); font:14px/1.45 system-ui, sans-serif; padding:20px; min-height:100vh; box-sizing:border-box; }
h1 { font-size:20px; margin:0 0 4px; } h2 { font-size:16px; margin:28px 0 4px; } h3 { font-size:14px; margin:0 0 2px; }
p.lede, p.caveat, .note { color:var(--text-secondary); }
p.caveat { font-size:12px; margin:4px 0 0; }
.grid-cards { display:grid; grid-template-columns:repeat(auto-fill, minmax(520px, 1fr)); gap:16px; }
.card { background:var(--surface-1); border:1px solid var(--border); border-radius:8px; padding:14px; }
svg.chart { display:block; margin-top:6px; }
svg .grid { stroke:var(--grid); stroke-width:1; }
svg .zero { stroke:var(--axis); stroke-width:1.5; }
svg .tick { fill:var(--text-secondary); font-size:11px; }
svg .arm { fill:var(--text-primary); font-size:12px; }
svg .note, svg tspan.note { fill:var(--text-secondary); font-size:11px; }
svg .val { fill:var(--text-primary); font-size:11px; }
svg .hit { fill:transparent; }
svg .mark:hover .hit { fill:var(--grid); }
svg .est .whisker { stroke:var(--series-1); stroke-width:2; stroke-linecap:round; }
svg .est .dot { fill:var(--series-1); stroke:var(--surface-1); stroke-width:2; }
svg .ref .whisker { stroke:var(--ref); stroke-width:2; stroke-dasharray:4 3; }
svg .ref .dot { fill:var(--surface-1); stroke:var(--ref); stroke-width:2; }
details { margin-top:6px; font-size:12px; } table { border-collapse:collapse; margin-top:4px; }
th, td { text-align:right; padding:2px 10px 2px 0; border-bottom:1px solid var(--border); } th:first-child, td:first-child { text-align:left; }
.theme { float:right; font:inherit; color:var(--text-primary); background:var(--surface-1); border:1px solid var(--border); border-radius:6px; padding:4px 8px; }
"""


def page(auth, combat, meta):
    cards = []
    for label, rows in auth:
        cards.append(f'<div class="card"><h3>{html.escape(label)}</h3>'
                     + dot_chart(rows, 0.0, 1.0, pct=True) + table(rows, pct=True) + "</div>")
    ccards = []
    for label, base_mean, rows in combat:
        lo = min([r["lo"] for r in rows if r["lo"] == r["lo"]] + [0])
        hi = max([r["hi"] for r in rows if r["hi"] == r["hi"]] + [0])
        pad = (hi - lo) * 0.08 or 1
        ccards.append(f'<div class="card"><h3>{html.escape(label)}: arm minus pinned build</h3>'
                      f'<p class="caveat">Pinned build mean {fmt(base_mean)}. The dashed row is the same build run again on '
                      f'the same cycles: differences inside its spread are noise.</p>'
                      + dot_chart(rows, lo - pad, hi + pad, zero=0, signed=True) + table(rows, signed=True) + "</div>")
    return f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>ATTACK authority: encounter arms</title><style>{CSS}</style></head>
<body><div class="viz-root">
<button class="theme" onclick="var r=document.documentElement;r.dataset.theme=(r.dataset.theme==='dark'?'light':'dark')">Theme</button>
<h1>Cover claims and combat outcomes by arm</h1>
<p class="lede">Damage-enabled encounters, six-man west squad against a four-man east post at 150 m, 300 s, YELLOW/RED with and without a MOVE waypoint, VR terrain, Arma 3 2.22.154089. {html.escape(meta)}</p>
<p class="caveat">Dots are estimates, lines 95 % bootstrap intervals that resample sites within each condition (seed 913). Hover a row for its numbers, or open the table view.</p>
<h2>Movement authority, per bCombat cover claim (west)</h2>
<div class="grid-cards">{''.join(cards)}</div>
<h2>Combat outcomes, per site</h2>
<div class="grid-cards">{''.join(ccards)}</div>
</div></body></html>
"""


def main(argv):
    out, tmp = Path(argv[0]), Path(argv[1])
    auth = authority_rows(tmp)
    combat = combat_rows(tmp)
    sites = defaultdict(int)
    for r in tables.encounter_sites(tmp):
        sites[r["arm"]] += 1
    meta = "Sites per arm: " + ", ".join(f"{a} {sites[a]}" for a in tables.LOADED if a in sites) + "."
    out.write_text(page(auth, combat, meta))
    print(f"{out}: {out.stat().st_size / 1024:.0f} KB")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
