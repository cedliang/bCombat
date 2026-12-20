#!/usr/bin/env python3
"""Build a self-contained HTML viewer for encounter logs (aa_fight.sqf).

Usage: viz.py OUT.html LOG_OR_DIR...

Pick a run and a site, drag the time slider or press play. The map shows each west soldier's position (numbered),
a trail of the last 20 s, its current command by colour, bCombat's claimed cover points (rings, loaded arms only),
the east post and the field cover. The strip below shows every soldier's command over the whole encounter, with
claims, pulses and deaths marked. The table gives each soldier's state at the slider time as text.
Field cover and the east post are drawn from the fixture's constants, mirrored here from aa_fight.sqf.
"""
import json
import sys
from pathlib import Path

import aa_read

FIELD = [("Land_CncBarrier_F", -14, 25), ("Land_CncBarrier_F", 6, 30), ("Land_CncWall1_F", -4, 50),
         ("Land_CncBarrier_F", 16, 60), ("Land_CncBarrier_F", -10, 80), ("Land_CncWall1_F", 8, 95),
         ("Land_CncBarrier_F", -2, 115)] + [("Land_CncBarrier_F", x, 147) for x in (-9, -3, 3, 9)]
EAST = [(x, 150) for x in (-9, -3, 3, 9)]
CMDS = {"ATTACK": "A", "ATTACKFIRE": "A", "ATTACK AND FIRE": "A", "MOVE": "M", "STOP": "S"}


def run_data(m):
    sites = []
    arm_of = {}
    for r in m.kind("site"):
        site, base, cond, arm = r[1], r[2], r[3], r[4]
        arm_of[site] = arm
        units = []
        for (s, i), smp in sorted(m.samples.items()):
            if s != site:
                continue
            pts = [(t, st) for t, st in smp if abs(t * 2 - round(t * 2)) < 0.3 and round(t * 2) % 2 == 0] or smp
            units.append({
                "i": i,
                "t": [round(t, 1) for t, _ in pts],
                "x": [round(st["pos"][0] - base[0], 1) for _, st in pts],
                "y": [round(st["pos"][1] - base[1], 1) for _, st in pts],
                "c": "".join(CMDS.get(st["cmd"], "-") if st["alive"] else "x" for _, st in pts),
                "s": "".join({"STAND": "U", "CROUCH": "C", "PRONE": "P"}.get(st["stance"], "?") for _, st in pts),
                "k": [st["shots"] for _, st in pts],
            })
        def rel(p):
            return [round(p[0] - base[0], 1), round(p[1] - base[1], 1)]
        claims = [[r2[1], r2[2][2]] + rel(r2[3]) for r2 in m.kind("claim") if r2[2][0] == site and r2[2][1] == "w"]
        pulses = [[r2[1], r2[2][2], r2[3]] for r2 in m.kind("p") if r2[2][0] == site]
        kills = [[r2[1], r2[2][1], r2[2][2]] for r2 in m.kind("kill") if r2[2] and r2[2][0] == site]
        expo = {}
        for r2 in m.kind("x"):
            if r2[2] == site:
                expo[round(r2[1])] = r2[3]
        sites.append({"site": site, "cond": f"{cond[0]} {'MOVE waypoint' if cond[1] else 'no waypoint'}",
                      "units": units, "claims": claims, "pulses": pulses, "kills": kills,
                      "expo": expo})
    arm = next(iter(arm_of.values()), "?")
    name = f"{m.case} {m.mode} cycle {m.cycle}"
    return {"name": name, "arm": arm if m.loaded else "native " + arm, "sites": sites}


PAGE = r"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><title>ATTACK authority encounters</title>
<style>
.viz-root { color-scheme: light; --surface-1:#ffffff; --page:#f9f9f9; --text-primary:#191919; --text-secondary:#666666;
  --grid:#e7e7e7; --axis:#c2c2c2; --border:rgba(11,11,11,0.10);
  --cmd-move:#257de0; --cmd-attack:#f47230; --cmd-stop:#00b894; --cmd-other:#a8a8a8; --cover:#8a8a8a; }
@media (prefers-color-scheme: dark) { :root:where(:not([data-theme="light"])) .viz-root { color-scheme: dark;
  --surface-1:#191919; --page:#0b0b0b; --text-primary:#efefef; --text-secondary:#9c9c9c; --grid:#303030; --axis:#474747;
  --border:rgba(255,255,255,0.10); --cmd-move:#338ced; --cmd-attack:#e76624; --cmd-stop:#00a888; --cmd-other:#6b6b6b; --cover:#7a7a7a; } }
:root[data-theme="dark"] .viz-root { color-scheme: dark; --surface-1:#191919; --page:#0b0b0b; --text-primary:#efefef;
  --text-secondary:#9c9c9c; --grid:#303030; --axis:#474747; --border:rgba(255,255,255,0.10); --cmd-move:#338ced;
  --cmd-attack:#e76624; --cmd-stop:#00a888; --cmd-other:#6b6b6b; --cover:#7a7a7a; }
body { margin:0; }
.viz-root { background:var(--page); color:var(--text-primary); font:14px/1.4 system-ui, sans-serif; min-height:100vh; padding:16px; box-sizing:border-box; }
h1 { font-size:18px; margin:0 0 4px; } .sub { color:var(--text-secondary); margin:0 0 12px; max-width:70em; }
.controls { display:flex; flex-wrap:wrap; gap:12px; align-items:center; margin-bottom:12px; }
select, button { font:inherit; color:var(--text-primary); background:var(--surface-1); border:1px solid var(--border); border-radius:6px; padding:4px 8px; }
.wrap { display:flex; flex-wrap:wrap; gap:16px; align-items:flex-start; }
.card { background:var(--surface-1); border:1px solid var(--border); border-radius:8px; padding:12px; }
svg text { fill:var(--text-primary); font:12px system-ui, sans-serif; }
svg .sec { fill:var(--text-secondary); }
.legend { display:flex; gap:14px; flex-wrap:wrap; color:var(--text-secondary); margin:8px 0; }
.sw { display:inline-block; width:12px; height:12px; border-radius:3px; vertical-align:-2px; margin-right:4px; }
table { border-collapse:collapse; } td, th { padding:2px 8px; text-align:left; border-bottom:1px solid var(--grid); }
th { color:var(--text-secondary); font-weight:500; }
#tip { position:fixed; pointer-events:none; background:var(--surface-1); border:1px solid var(--border); border-radius:6px; padding:4px 8px; display:none; }
input[type=range] { width:min(640px, 80vw); }
</style></head>
<body><div class="viz-root">
<h1>Native ATTACK and bCombat cover moves in damage-enabled encounters</h1>
<p class="sub">West squad (numbered, 0 = leader) attacking a four-man east post 150 m north. Colour is the soldier's engine command.
Rings are bCombat cover claims, joined to the claimant. Positions are metres from the site origin. Observer data only.</p>
<div class="controls">
<label>Run <select id="run"></select></label>
<label>Site <select id="site"></select></label>
<button id="play">Play</button>
<input type="range" id="t" min="0" max="300" step="1" value="0"><span id="tl"></span>
</div>
<div class="legend"><span><span class="sw" style="background:var(--cmd-attack)"></span>ATTACK</span>
<span><span class="sw" style="background:var(--cmd-move)"></span>MOVE</span>
<span><span class="sw" style="background:var(--cmd-stop)"></span>STOP</span>
<span><span class="sw" style="background:var(--cmd-other)"></span>none / other</span>
<span>◯ cover claim · ✕ east soldier · ▮ pulse · † death</span></div>
<div class="wrap">
<div class="card"><svg id="map" width="420" height="560"></svg></div>
<div class="card"><table id="tab"></table><div id="meta" class="sub" style="margin-top:8px"></div></div>
</div>
<div class="card" style="margin-top:16px"><svg id="strip" width="900" height="200"></svg></div>
<div id="tip"></div>
</div>
<script>
const DATA = __DATA__;
const FIELD = __FIELD__;
const EAST = __EAST__;
const NS = "http://www.w3.org/2000/svg";
const COL = {A:"var(--cmd-attack)", M:"var(--cmd-move)", S:"var(--cmd-stop)", "-":"var(--cmd-other)", x:"none"};
const NAME = {A:"ATTACK", M:"MOVE", S:"STOP", "-":"none/other", x:"dead"};
const runSel = document.getElementById("run"), siteSel = document.getElementById("site"), slider = document.getElementById("t");
const tip = document.getElementById("tip");
DATA.forEach((r, i) => runSel.add(new Option(`${r.name} (${r.arm})`, i)));
function el(tag, attrs, parent) { const e = document.createElementNS(NS, tag); for (const k in attrs) e.setAttribute(k, attrs[k]); if (parent) parent.appendChild(e); return e; }
function cur() { return DATA[+runSel.value].sites[+siteSel.value]; }
function fillSites() { siteSel.innerHTML = ""; DATA[+runSel.value].sites.forEach((s, i) => siteSel.add(new Option(`${s.site}: ${s.cond}`, i))); }
const X0 = -60, X1 = 60, Y0 = -20, Y1 = 170;
const mx = x => 30 + (x - X0) / (X1 - X0) * 360, my = y => 530 - (y - Y0) / (Y1 - Y0) * 500;
function idxAt(u, t) { let lo = 0, hi = u.t.length - 1; if (t <= u.t[0]) return 0; while (lo < hi) { const m = (lo + hi + 1) >> 1; if (u.t[m] <= t) lo = m; else hi = m - 1; } return lo; }
function hover(e, text) { e.addEventListener("mousemove", ev => { tip.style.display = "block"; tip.style.left = ev.clientX + 12 + "px"; tip.style.top = ev.clientY + 12 + "px"; tip.textContent = text; }); e.addEventListener("mouseleave", () => tip.style.display = "none"); }
function drawMap() {
  const s = cur(), t = +slider.value, svg = document.getElementById("map"); svg.innerHTML = "";
  for (let y = 0; y <= 150; y += 50) { el("line", {x1: mx(X0), x2: mx(X1), y1: my(y), y2: my(y), stroke: "var(--grid)"}, svg); el("text", {x: 2, y: my(y) + 4, class: "sec"}, svg).textContent = y + " m"; }
  FIELD.forEach(([c, x, y]) => { const w = c.includes("Wall") ? 4 : 3; el("rect", {x: mx(x - w / 2), y: my(y) - 3, width: mx(x + w / 2) - mx(x - w / 2), height: 6, rx: 2, fill: "var(--cover)"}, svg); });
  const deadEast = new Set(s.kills.filter(k => k[1] === "e" && k[0] <= t).map(k => k[2]));
  EAST.forEach(([x, y], i) => { const g = el("text", {x: mx(x) - 5, y: my(y) + 4}, svg); g.textContent = deadEast.has(i) ? "†" : "✕"; hover(g, `east ${i}${deadEast.has(i) ? " (dead)" : ""}`); });
  s.claims.filter(c => c[0] <= t && c[0] > t - 30).forEach(c => {
    const u = s.units.find(v => v.i === c[1]); if (!u) return; const k = idxAt(u, t);
    el("line", {x1: mx(u.x[k]), y1: my(u.y[k]), x2: mx(c[2]), y2: my(c[3]), stroke: "var(--axis)", "stroke-dasharray": "3 3"}, svg);
    hover(el("circle", {cx: mx(c[2]), cy: my(c[3]), r: 6, fill: "none", stroke: "var(--text-secondary)", "stroke-width": 2}, svg), `claim by ${c[1]} at ${c[0].toFixed(1)} s`);
  });
  s.units.forEach(u => {
    const k = idxAt(u, t); let k0 = idxAt(u, t - 20);
    for (let j = k0; j < k; j++) { const c = u.c[j + 1]; if (c === "x") break; el("line", {x1: mx(u.x[j]), y1: my(u.y[j]), x2: mx(u.x[j + 1]), y2: my(u.y[j + 1]), stroke: COL[c], "stroke-width": 2, "stroke-linecap": "round"}, svg); }
    const c = u.c[k];
    if (c === "x") { el("text", {x: mx(u.x[k]) - 4, y: my(u.y[k]) + 4}, svg).textContent = "†"; return; }
    const dot = el("circle", {cx: mx(u.x[k]), cy: my(u.y[k]), r: 6, fill: COL[c], stroke: "var(--surface-1)", "stroke-width": 2}, svg);
    hover(dot, `${u.i}: ${NAME[c]}, ${u.s[k]}, ${u.k[k]} shots`);
    el("text", {x: mx(u.x[k]) + 8, y: my(u.y[k]) - 6}, svg).textContent = u.i;
  });
}
function drawTable() {
  const s = cur(), t = +slider.value, tab = document.getElementById("tab");
  const ex = s.expo[Math.round(t)] || [];
  let h = "<tr><th>Soldier</th><th>Command</th><th>Stance</th><th>Shots</th><th>Seen (eyes / body)</th></tr>";
  s.units.forEach(u => { const k = idxAt(u, t); const e = ex[u.i]; const st = {U: "up", C: "crouch", P: "prone", "?": "?"}[u.s[k]];
    h += `<tr><td>${u.i === 0 ? "0 (leader)" : u.i}</td><td>${NAME[u.c[k]]}</td><td>${u.c[k] === "x" ? "" : st}</td><td>${u.k[k]}</td><td>${Array.isArray(e) ? e[0].toFixed(2) + " / " + e[1].toFixed(2) : ""}</td></tr>`; });
  tab.innerHTML = h;
  const nP = s.pulses.filter(p => p[0] <= t).length, nC = s.claims.filter(c => c[0] <= t).length;
  document.getElementById("meta").textContent = `${s.cond}. By ${t} s: ${nC} cover claims, ${nP} pulses, ${s.kills.filter(k => k[0] <= t && k[1] === "e").length} east and ${s.kills.filter(k => k[0] <= t && k[1] === "w").length} west deaths.`;
  document.getElementById("tl").textContent = ` ${t} s`;
}
function drawStrip() {
  const s = cur(), svg = document.getElementById("strip"); svg.innerHTML = "";
  const tMax = Math.max(...s.units.map(u => u.t[u.t.length - 1])), W = 820, sx = t => 60 + t / tMax * W, row = i => 14 + i * 26;
  slider.max = Math.ceil(tMax);
  s.units.forEach(u => {
    el("text", {x: 4, y: row(u.i) + 12, class: "sec"}, svg).textContent = u.i === 0 ? "leader" : "soldier " + u.i;
    let j = 0; while (j < u.t.length) { let k = j; while (k + 1 < u.t.length && u.c[k + 1] === u.c[j]) k++;
      const c = u.c[j]; if (c !== "x") { const x1 = sx(u.t[j]), x2 = sx(u.t[Math.min(k + 1, u.t.length - 1)]);
        const r = el("rect", {x: x1, y: row(u.i), width: Math.max(1, x2 - x1 - 1), height: 16, fill: COL[c]}, svg);
        hover(r, `${u.i}: ${NAME[c]} ${u.t[j].toFixed(0)}–${u.t[Math.min(k + 1, u.t.length - 1)].toFixed(0)} s`); }
      j = k + 1; }
  });
  s.claims.forEach(c => hover(el("circle", {cx: sx(c[0]), cy: row(c[1]) + 8, r: 4, fill: "var(--surface-1)", stroke: "var(--text-primary)", "stroke-width": 2}, svg), `claim by ${c[1]} at ${c[0].toFixed(1)} s`));
  s.pulses.forEach(p => hover(el("rect", {x: sx(p[0]) - 1, y: row(p[1]) - 3, width: 2, height: 22, fill: "var(--text-primary)"}, svg), `pulse (${p[2]}) on ${p[1]} at ${p[0].toFixed(1)} s`));
  s.kills.filter(k => k[1] === "w").forEach(k => { el("text", {x: sx(k[0]) - 3, y: row(k[2]) + 13}, svg).textContent = "†"; });
  for (let t = 0; t <= tMax; t += 30) { el("text", {x: sx(t) - 8, y: 184, class: "sec"}, svg).textContent = t + " s"; }
  const cursor = el("line", {id: "cur", x1: sx(+slider.value), x2: sx(+slider.value), y1: 8, y2: 172, stroke: "var(--text-primary)", "stroke-width": 1}, svg);
  svg.onclick = ev => { const b = svg.getBoundingClientRect(); slider.value = Math.round((ev.clientX - b.left - 60) / W * tMax); update(); };
}
function update() { drawMap(); drawTable(); const c = document.getElementById("cur"); if (c) { const s = cur(); const tMax = Math.max(...s.units.map(u => u.t[u.t.length - 1])); const x = 60 + (+slider.value) / tMax * 820; c.setAttribute("x1", x); c.setAttribute("x2", x); } }
let timer = null;
document.getElementById("play").onclick = () => { if (timer) { clearInterval(timer); timer = null; document.getElementById("play").textContent = "Play"; return; }
  document.getElementById("play").textContent = "Pause"; timer = setInterval(() => { if (+slider.value >= +slider.max) { slider.value = 0; } slider.value = +slider.value + 1; update(); }, 120); };
runSel.onchange = () => { fillSites(); drawStrip(); update(); };
siteSel.onchange = () => { drawStrip(); update(); };
slider.oninput = update;
fillSites(); drawStrip(); update();
</script></body></html>
"""


def main(argv):
    out, paths = argv[0], argv[1:]
    runs = [run_data(m) for m in aa_read.load(paths) if m.case.startswith("fight")]
    runs.sort(key=lambda r: r["name"])
    html = PAGE.replace("__DATA__", json.dumps(runs, separators=(",", ":"))).replace(
        "__FIELD__", json.dumps(FIELD)).replace("__EAST__", json.dumps(EAST))
    Path(out).write_text(html)
    print(f"{out}: {len(runs)} runs, {len(html) / 1e6:.1f} MB")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
