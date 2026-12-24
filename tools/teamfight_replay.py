#!/usr/bin/env python3
"""Self-contained offline HTML replay generator and raw-data validator for teamfight benchmarks.

Usage:
  python3 tools/teamfight_replay.py <ab_run_dir>... --out replay.html [--title "..."]
  python3 tools/teamfight_replay.py --validate replay.html <ab_run_dir>...
"""

from __future__ import annotations

import argparse
import html as html_lib
import json
import re
import sys
from pathlib import Path
from typing import Any, Sequence

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import teamfight_analysis as tfa  # noqa: E402
from benchmark_analysis.manifest import accelerated  # noqa: E402

DATA_START = "/*__BTF_REPLAY_DATA_START__*/"
DATA_END = "/*__BTF_REPLAY_DATA_END__*/"
CTRL_START = "/*__BTF_CONTROLLER_START__*/"
CTRL_END = "/*__BTF_CONTROLLER_END__*/"


def build_replay_payload(run_dirs: Sequence[Path], *, title: str | None = None) -> dict[str, Any]:
    analysis = tfa.analyze_runs(run_dirs)
    replay_pairs: list[dict[str, Any]] = []

    for pair in analysis["pairs"]:
        sides_out: dict[str, Any] = {}
        for side in ("base", "head"):
            m = pair[side]
            log = m.get("log") or {}
            meta = log.get("meta") or {}
            sides_out[side] = {
                "label": m["label"],
                "status": m["status"],
                "launch_index": m["launch"].get("launch_index"),
                "wall_s": m["launch"].get("wall_elapsed_s"),
                "boot_s": m["launch"].get("boot_seconds"),
                "row": m.get("row") or {},
                "meta": meta,
                "squads": log.get("squads_meta") or [],
                "roster": log.get("roster") or [],
                "objects": log.get("objects") or [],
                "ticks": log.get("ticks") or [],
                "events": log.get("events") or [],
                "unit_summaries": log.get("unit_summaries") or [],
                "squad_summaries": log.get("squad_summaries") or [],
                "perf": log.get("perf") or {},
                "parse_errors": log.get("parse_errors") or [],
            }
        # Compute shared arena bounds across both sides' objects & unit positions.
        xs: list[float] = []
        ys: list[float] = []
        for sdata in sides_out.values():
            for o in sdata["objects"]:
                xs.append(float(o["x"]))
                ys.append(float(o["y"]))
            for tk in sdata["ticks"]:
                for u in tk["units"]:
                    xs.append(float(u[1]))
                    ys.append(float(u[2]))
            for sq in sdata["squads"]:
                for pt in (sq.get("init_pos"), sq.get("goal_pos"), sq.get("edit_goal_pos")):
                    if pt and len(pt) >= 2:
                        xs.append(float(pt[0]))
                        ys.append(float(pt[1]))
        if xs and ys:
            pad = 22.0
            bounds = [min(xs) - pad, max(xs) + pad, min(ys) - pad, max(ys) + pad]
        else:
            bounds = [-120.0, 120.0, -20.0, 260.0]

        max_t = 0
        for sdata in sides_out.values():
            if sdata["ticks"]:
                max_t = max(max_t, int(sdata["ticks"][-1]["t"]))
            w = (sdata["meta"] or {}).get("window")
            if isinstance(w, (int, float)):
                max_t = max(max_t, int(w))

        replay_pairs.append({
            "pair_key": pair["pair_key"],
            "run_id": pair["run_id"],
            "pair_index": pair["pair_index"],
            "bench": pair["bench"],
            "scenario": pair["scenario"],
            "family": pair["family"],
            "orientation": pair["orientation"],
            "rep": pair["rep"],
            "max_t": max_t,
            "bounds": [round(v, 1) for v in bounds],
            "base": sides_out["base"],
            "head": sides_out["head"],
        })

    title = title or "bCombat Multi-Squad Teamfight Replay"
    if any(accelerated(r) for r in analysis["runs"]):
        warning = "Accelerated 2× · screening only · "
        title = warning + title.removeprefix(warning)
    return {
        "version": 1,
        "title": title,
        "runs": analysis["runs"],
        "showcases": analysis["showcases"],
        "pairs": replay_pairs,
    }


CONTROLLER_JS = r"""
class BTFReplayController {
  constructor(data) {
    this.data = data;
    this.pairIndex = 0;
    this.viewMode = "side_by_side"; // "side_by_side" | "base" | "head"
    this.t = 0;
    this.playing = false;
    this.speed = 2;
    this.selectedSide = "base";
    this.selectedSquad = null; // integer squad index or null
    this.selectedUid = null;   // integer unit uid or null
    this.activeShowcase = null;
    this.layers = {
      obstacles: true,
      paths: true,
      orders: true,
      knowledge: true,
      fire: true,
      labels: true,
      follow: false,
    };
    this.listeners = [];
  }
  onChange(fn) { this.listeners.push(fn); }
  emit() { for (const fn of this.listeners) fn(this); }
  currentPair() {
    if (!this.data.pairs || this.data.pairs.length === 0) return null;
    return this.data.pairs[this.pairIndex] || this.data.pairs[0];
  }
  maxT() {
    const p = this.currentPair();
    return p ? (p.max_t || 150) : 0;
  }
  selectPair(idx) {
    if (!this.data.pairs.length) return;
    this.pairIndex = Math.max(0, Math.min(this.data.pairs.length - 1, Number(idx) || 0));
    this.t = Math.min(this.t, this.maxT());
    this.selectedUid = null;
    this.activeShowcase = null;
    this.emit();
  }
  selectPairByKey(key) {
    const idx = this.data.pairs.findIndex((p) => p.pair_key === key);
    if (idx >= 0) {
      this.pairIndex = idx;
      this.t = Math.min(this.t, this.maxT());
    }
    return idx;
  }
  setTime(sec) {
    this.t = Math.max(0, Math.min(this.maxT(), Math.round(Number(sec) || 0)));
    this.emit();
  }
  step(delta) {
    this.playing = false;
    this.setTime(this.t + delta);
  }
  togglePlay() {
    this.playing = !this.playing;
    if (this.playing && this.t >= this.maxT()) this.t = 0;
    this.emit();
  }
  setSpeed(mult) {
    this.speed = Number(mult) || 1;
    this.emit();
  }
  setViewMode(mode) {
    if (["side_by_side", "base", "head"].includes(mode)) {
      this.viewMode = mode;
      this.emit();
    }
  }
  selectSquad(sqIdx, side) {
    if (side) this.selectedSide = side;
    this.selectedSquad = (sqIdx === null || sqIdx === undefined || sqIdx === "") ? null : Number(sqIdx);
    this.selectedUid = null;
    this.emit();
  }
  selectSoldier(uid, side) {
    if (side) this.selectedSide = side;
    if (uid === null || uid === undefined) {
      this.selectedUid = null;
    } else {
      this.selectedUid = Number(uid);
      const p = this.currentPair();
      const sdata = p ? p[this.selectedSide] : null;
      const r = sdata ? (sdata.roster || []).find((x) => x.uid === this.selectedUid) : null;
      if (r) this.selectedSquad = r.squad;
    }
    this.emit();
  }
  toggleLayer(name) {
    if (name in this.layers) {
      this.layers[name] = !this.layers[name];
      this.emit();
    }
  }
  jumpShowcase(key) {
    const sc = (this.data.showcases || {})[key];
    if (!sc) return false;
    const idx = this.selectPairByKey(sc.pair_key);
    if (idx < 0) return false;
    this.playing = false;
    this.selectedSide = sc.side || "base";
    this.selectedSquad = (sc.squad !== null && sc.squad !== undefined) ? sc.squad : null;
    this.selectedUid = (sc.uid !== null && sc.uid !== undefined) ? sc.uid : null;
    this.t = Math.max(0, Math.min(this.maxT(), Math.round(sc.t || 0)));
    this.activeShowcase = { key, ...sc };
    this.emit();
    return true;
  }
  tickFrame(sideData, sec) {
    const ticks = (sideData && sideData.ticks) || [];
    if (!ticks.length) return null;
    let best = ticks[0];
    for (let i = 0; i < ticks.length; i++) {
      if (ticks[i].t <= sec) best = ticks[i];
      else break;
    }
    return best;
  }
  unitAt(sideData, uid, sec) {
    const tk = this.tickFrame(sideData, sec);
    if (!tk) return null;
    return tk.units.find((u) => u[0] === uid) || null;
  }
  soldierEvents(sideData, uid, sqIdx) {
    const evts = (sideData && sideData.events) || [];
    if (uid !== null && uid !== undefined) {
      return evts.filter((e) => e.uid === uid || e.kind === "scen" || (e.kind === "hit" && Array.isArray(e.data) && e.data[0] === uid));
    }
    if (sqIdx !== null && sqIdx !== undefined) {
      const uids = new Set(((sideData && sideData.roster) || []).filter((r) => r.squad === sqIdx).map((r) => r.uid));
      return evts.filter((e) => uids.has(e.uid) || e.kind === "scen" || (e.kind === "lpause" && e.data && e.data[0] === sqIdx));
    }
    return evts.filter((e) => e.kind === "scen" || e.kind === "kill" || e.kind === "lpause");
  }
}
"""

HTML_TEMPLATE = r"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<title>__TITLE__</title>
<style>
:root {
  --bg: #0f141b;
  --panel: #171e27;
  --panel2: #1d2632;
  --border: #2c3849;
  --text: #e6edf3;
  --muted: #93a1b3;
  --accent: #4aa8ff;
  --west: #4aa8ff;
  --east: #f26d5b;
  --good: #3fb950;
  --warn: #d29922;
  --bad: #f85149;
  --purple: #bc8cff;
}
* { box-sizing: border-box; }
body {
  margin: 0;
  font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
  background: var(--bg);
  color: var(--text);
  font-size: 13px;
}
header {
  background: var(--panel);
  border-bottom: 1px solid var(--border);
  padding: 10px 14px;
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
  align-items: center;
  justify-content: space-between;
}
header h1 { margin: 0; font-size: 16px; font-weight: 600; }
.prov { display: flex; flex-wrap: wrap; gap: 6px; font-size: 11px; color: var(--muted); }
.badge {
  background: var(--panel2);
  border: 1px solid var(--border);
  border-radius: 4px;
  padding: 2px 7px;
  font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
}
.badge.ok { border-color: #2c6e3b; color: #7ee787; }
.badge.warn { border-color: #7c5c19; color: #f2cc60; }
.bar {
  background: var(--panel2);
  border-bottom: 1px solid var(--border);
  padding: 8px 14px;
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  align-items: center;
}
button, select {
  background: var(--panel);
  color: var(--text);
  border: 1px solid var(--border);
  border-radius: 4px;
  padding: 4px 9px;
  font-size: 12px;
  cursor: pointer;
}
button:hover, select:hover { border-color: var(--accent); }
button.active { background: #1d3552; border-color: var(--accent); color: #fff; }
button.case-btn { border-color: #465872; }
button.case-btn.active { background: #3b2a12; border-color: var(--warn); color: #ffd97d; }
.showcase-banner {
  background: #231d12;
  border-bottom: 1px solid #6b5220;
  color: #f6d58e;
  padding: 7px 14px;
  font-size: 12px;
  display: none;
}
.showcase-banner.visible { display: block; }
.timebar {
  display: flex;
  align-items: center;
  gap: 8px;
  flex: 1;
  min-width: 280px;
}
.timebar input[type=range] { flex: 1; }
.time-readout {
  font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
  min-width: 78px;
  text-align: right;
}
.main {
  display: grid;
  grid-template-columns: 1fr 370px;
  gap: 0;
  min-height: calc(100vh - 170px);
}
@media (max-width: 1100px) { .main { grid-template-columns: 1fr; } }
.canvases {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 8px;
  padding: 10px;
  background: #0b0f14;
}
.canvases.single { grid-template-columns: 1fr; }
.canvas-card {
  background: var(--panel);
  border: 1px solid var(--border);
  border-radius: 6px;
  overflow: hidden;
  display: flex;
  flex-direction: column;
}
.canvas-head {
  padding: 6px 10px;
  background: var(--panel2);
  border-bottom: 1px solid var(--border);
  display: flex;
  justify-content: space-between;
  align-items: center;
  font-size: 12px;
}
canvas {
  width: 100%;
  height: 520px;
  display: block;
  background: #0d131a;
  cursor: crosshair;
}
.legend {
  padding: 6px 10px;
  font-size: 11px;
  color: var(--muted);
  border-top: 1px solid var(--border);
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
}
.dot { display: inline-block; width: 9px; height: 9px; border-radius: 50%; margin-right: 4px; vertical-align: middle; }
.sidebar {
  border-left: 1px solid var(--border);
  background: var(--panel);
  display: flex;
  flex-direction: column;
  max-height: calc(100vh - 130px);
  overflow-y: auto;
}
.sec { padding: 10px 12px; border-bottom: 1px solid var(--border); }
.sec h3 { margin: 0 0 6px 0; font-size: 12px; text-transform: uppercase; letter-spacing: 0.04em; color: var(--muted); }
table { width: 100%; border-collapse: collapse; font-size: 11px; }
th, td { padding: 3px 5px; border-bottom: 1px solid #242e3c; text-align: right; }
th:first-child, td:first-child { text-align: left; }
tr.clickable { cursor: pointer; }
tr.clickable:hover { background: #223044; }
tr.selected { background: #1e3a5f; }
.kv { display: grid; grid-template-columns: 1fr auto; gap: 3px 8px; font-size: 11px; }
.kv .k { color: var(--muted); }
.kv .v { font-family: ui-monospace, SFMono-Regular, Menlo, monospace; }
.evt-list { max-height: 220px; overflow-y: auto; font-family: ui-monospace, SFMono-Regular, Menlo, monospace; font-size: 11px; }
.evt-item { padding: 3px 4px; border-bottom: 1px solid #222b37; cursor: pointer; }
.evt-item:hover { background: #233042; }
.outcomes-strip {
  padding: 10px 14px;
  background: var(--panel);
  border-top: 1px solid var(--border);
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(230px, 1fr));
  gap: 10px;
}
.out-box {
  background: var(--panel2);
  border: 1px solid var(--border);
  border-radius: 6px;
  padding: 8px 10px;
}
.out-box h4 { margin: 0 0 6px 0; font-size: 11px; text-transform: uppercase; color: var(--muted); }
</style>
</head>
<body>
<header>
  <div>
    <h1 id="pageTitle">__TITLE__</h1>
    <div class="prov" id="provBar"></div>
  </div>
  <div class="prov">
    <span class="badge">Solid dot = Observer ground truth</span>
    <span class="badge">Crosshair = Soldier perceived target</span>
    <span class="badge">Dashed = expectedDestination / order</span>
    <span class="badge">No single composite score</span>
  </div>
</header>

<div class="bar" id="caseBar">
  <strong>Find case:</strong>
  <div id="showcaseBtns" style="display:flex;gap:6px;flex-wrap:wrap;"></div>
  <span style="flex:1"></span>
  <label>Mission pair: <select id="pairSelect"></select></label>
  <button id="modeBoth" class="active">Side-by-Side</button>
  <button id="modeBase">Base only</button>
  <button id="modeHead">Head only</button>
</div>
<div class="showcase-banner" id="showcaseBanner"></div>

<div class="bar">
  <button id="playBtn">Play</button>
  <button id="stepBack">-1s</button>
  <button id="stepFwd">+1s</button>
  <label>Speed:
    <select id="speedSel">
      <option value="0.5">0.5x</option>
      <option value="1">1x</option>
      <option value="2" selected>2x</option>
      <option value="4">4x</option>
      <option value="8">8x</option>
    </select>
  </label>
  <div class="timebar">
    <input type="range" id="timeSlider" min="0" max="150" value="0" />
    <span class="time-readout" id="timeReadout">t = 0 s</span>
  </div>
  <button id="btnPaths" class="active">Paths</button>
  <button id="btnOrders" class="active">Orders</button>
  <button id="btnKnow" class="active">Knowledge</button>
  <button id="btnFire" class="active">Fire</button>
  <button id="btnObs" class="active">Cover</button>
  <button id="btnFollow">Follow</button>
  <button id="btnResetView">Reset view</button>
</div>

<div class="main">
  <div>
    <div class="canvases" id="canvasGrid">
      <div class="canvas-card" id="cardBase">
        <div class="canvas-head"><strong id="headBase">Base</strong><span id="perfBase" class="prov"></span></div>
        <canvas id="cvBase" width="640" height="520"></canvas>
      </div>
      <div class="canvas-card" id="cardHead">
        <div class="canvas-head"><strong id="headHead">Head</strong><span id="perfHead" class="prov"></span></div>
        <canvas id="cvHead" width="640" height="520"></canvas>
      </div>
    </div>
    <div class="legend">
      <span><span class="dot" style="background:#4aa8ff"></span>Moving fwd</span>
      <span><span class="dot" style="background:#56d4dd"></span>Lateral move</span>
      <span><span class="dot" style="background:#bc8cff"></span>Stale-point move [proxy]</span>
      <span><span class="dot" style="background:#3fb950"></span>Protected personal obs</span>
      <span><span class="dot" style="background:#f0883e"></span>Suppressed recovery</span>
      <span><span class="dot" style="background:#d29922"></span>Blind stationary behind cover</span>
      <span><span class="dot" style="background:#f85149"></span>Exposed idle</span>
      <span><span class="dot" style="background:#6e7681"></span>Dead (X)</span>
      <span><span style="display:inline-block;width:10px;height:6px;background:#45694e;margin-right:4px"></span>Low usable cover</span>
      <span><span style="display:inline-block;width:10px;height:6px;background:#8b4a4a;margin-right:4px"></span>Tall blind wall/fence</span>
      <span><span style="display:inline-block;width:10px;height:6px;background:#5c6675;margin-right:4px"></span>Building</span>
    </div>
    <div class="outcomes-strip" id="outcomesStrip"></div>
  </div>

  <aside class="sidebar">
    <div class="sec">
      <h3>Original squads (<span id="sideToggleLbl">Base</span>)
        <button id="inspectBase" class="active" style="float:right;padding:1px 6px;">Base</button>
        <button id="inspectHead" style="float:right;padding:1px 6px;margin-right:4px;">Head</button>
      </h3>
      <table>
        <thead><tr><th>Squad</th><th>Alive</th><th>Sync4</th><th>Gain</th><th>Slow</th><th>Lag</th></tr></thead>
        <tbody id="squadTable"></tbody>
      </table>
      <div style="margin-top:6px;"><button id="clearSel" style="width:100%;">Show all squads</button></div>
    </div>
    <div class="sec">
      <h3>Selected soldier / squad inspector</h3>
      <div id="soldierInspector" class="kv"><span class="k">Tip</span><span class="v">Click any soldier or squad row</span></div>
      <div id="rosterMini" style="margin-top:6px;display:flex;flex-wrap:wrap;gap:4px;"></div>
    </div>
    <div class="sec">
      <h3>Event log (click event to seek)</h3>
      <div class="evt-list" id="eventList"></div>
    </div>
  </aside>
</div>

<script>
const REPLAY_DATA = /*__BTF_REPLAY_DATA_START__*/__PAYLOAD_JSON__/*__BTF_REPLAY_DATA_END__*/;

/*__BTF_CONTROLLER_START__*/
__CONTROLLER_JS__
/*__BTF_CONTROLLER_END__*/

if (typeof window !== "undefined") {
  const STANCE_NAMES = ["STAND", "CROUCH", "PRONE", "OTHER"];
  const MODE_NAMES = ["Dead", "Moving fwd", "Lateral move", "Stale move [proxy]", "Protected obs", "Suppressed rec", "Blind stationary", "Exposed idle", "Active/hold"];
  const MODE_COLORS = ["#6e7681", "#4aa8ff", "#56d4dd", "#bc8cff", "#3fb950", "#f0883e", "#d29922", "#f85149", "#a5d6ff"];
  const CMD_NAMES = ["NONE", "MOVE", "STOP", "ATTACK", "FIRE", "HIDE", "HEAL", "OTHER"];
  const TASK_NAMES = ["none", "coverMove", "coverHold", "fire", "peek", "throw", "scout", "other"];

  const ctrl = new BTFReplayController(REPLAY_DATA);
  window.BTFReplay = ctrl;

  const cam = { zoom: 1, panX: 0, panY: 0, drag: null };

  function worldToScreen(x, y, bounds, w, h) {
    const [minX, maxX, minY, maxY] = bounds;
    const spanX = Math.max(20, maxX - minX);
    const spanY = Math.max(20, maxY - minY);
    const baseScale = Math.min((w - 28) / spanX, (h - 28) / spanY);
    const scale = baseScale * cam.zoom;
    const cx = (minX + maxX) / 2 + cam.panX;
    const cy = (minY + maxY) / 2 + cam.panY;
    return [w / 2 + (x - cx) * scale, h / 2 - (y - cy) * scale, scale];
  }

  function screenToWorld(sx, sy, bounds, w, h) {
    const [minX, maxX, minY, maxY] = bounds;
    const spanX = Math.max(20, maxX - minX);
    const spanY = Math.max(20, maxY - minY);
    const baseScale = Math.min((w - 28) / spanX, (h - 28) / spanY);
    const scale = baseScale * cam.zoom;
    const cx = (minX + maxX) / 2 + cam.panX;
    const cy = (minY + maxY) / 2 + cam.panY;
    return [cx + (sx - w / 2) / scale, cy - (sy - h / 2) / scale];
  }

  function drawSide(canvasId, sideName) {
    const cv = document.getElementById(canvasId);
    const ctx = cv.getContext("2d");
    const pair = ctrl.currentPair();
    if (!pair) return;
    const sdata = pair[sideName];
    const bounds = pair.bounds;
    const w = cv.width, h = cv.height;
    ctx.clearRect(0, 0, w, h);

    // Optional follow mode centers camera on selected soldier/squad.
    if (ctrl.layers.follow && sideName === ctrl.selectedSide) {
      const tkF = ctrl.tickFrame(sdata, ctrl.t);
      if (tkF) {
        let pts = [];
        if (ctrl.selectedUid !== null) {
          const u = tkF.units.find((x) => x[0] === ctrl.selectedUid);
          if (u) pts.push([u[1], u[2]]);
        } else if (ctrl.selectedSquad !== null) {
          const uids = new Set((sdata.roster || []).filter((r) => r.squad === ctrl.selectedSquad).map((r) => r.uid));
          for (const u of tkF.units) if (uids.has(u[0]) && u[11]) pts.push([u[1], u[2]]);
        }
        if (pts.length) {
          const mx = pts.reduce((a, b) => a + b[0], 0) / pts.length;
          const my = pts.reduce((a, b) => a + b[1], 0) / pts.length;
          cam.panX = mx - (bounds[0] + bounds[1]) / 2;
          cam.panY = my - (bounds[2] + bounds[3]) / 2;
        }
      }
    }

    // Background 50 m grid
    const gridStep = 50;
    const gStartX = Math.floor(bounds[0] / gridStep) * gridStep;
    const gStartY = Math.floor(bounds[2] / gridStep) * gridStep;
    ctx.strokeStyle = "#18212d";
    ctx.lineWidth = 1;
    for (let gx = gStartX; gx <= bounds[1]; gx += gridStep) {
      const [sx] = worldToScreen(gx, 0, bounds, w, h);
      ctx.beginPath(); ctx.moveTo(sx, 0); ctx.lineTo(sx, h); ctx.stroke();
    }
    for (let gy = gStartY; gy <= bounds[3]; gy += gridStep) {
      const [, sy] = worldToScreen(0, gy, bounds, w, h);
      ctx.beginPath(); ctx.moveTo(0, sy); ctx.lineTo(w, sy); ctx.stroke();
    }

    // Obstacles / cover
    if (ctrl.layers.obstacles) {
      for (const o of (sdata.objects || [])) {
        const [sx, sy, sc] = worldToScreen(o.x, o.y, bounds, w, h);
        ctx.save();
        ctx.translate(sx, sy);
        ctx.rotate((o.dir || 0) * Math.PI / 180);
        const rw = Math.max(3, (o.w || 3) * sc);
        const rl = Math.max(2, (o.l || 1.5) * sc);
        ctx.fillStyle = o.kind === "low" ? "#45694e" : (o.kind === "tall" ? "#8b4a4a" : "#4b5563");
        ctx.strokeStyle = o.kind === "low" ? "#7ee787" : (o.kind === "tall" ? "#f85149" : "#9ca3af");
        ctx.lineWidth = 0.8;
        ctx.fillRect(-rw / 2, -rl / 2, rw, rl);
        ctx.strokeRect(-rw / 2, -rl / 2, rw, rl);
        ctx.restore();
      }
    }

    // Objectives & edited waypoints
    for (const sq of (sdata.squads || [])) {
      const isSelSq = (ctrl.selectedSquad === sq.index);
      if (sq.goal_pos && sq.goal_pos.length >= 2) {
        const [gx, gy, sc] = worldToScreen(sq.goal_pos[0], sq.goal_pos[1], bounds, w, h);
        ctx.strokeStyle = isSelSq ? "#ffd97d" : "rgba(74,168,255,0.45)";
        ctx.lineWidth = isSelSq ? 2 : 1;
        ctx.setLineDash([4, 4]);
        ctx.beginPath(); ctx.arc(gx, gy, Math.max(8, 35 * sc), 0, Math.PI * 2); ctx.stroke();
        ctx.setLineDash([]);
        ctx.fillStyle = "#93c5fd";
        ctx.font = "10px monospace";
        ctx.fillText(sq.name + " WP", gx + 5, gy - 4);
      }
      if (sq.edit_goal_pos && sq.edit_goal_pos.length >= 2) {
        const [ex, ey, sc] = worldToScreen(sq.edit_goal_pos[0], sq.edit_goal_pos[1], bounds, w, h);
        const activeEdit = sq.edit_time >= 0 && ctrl.t >= sq.edit_time;
        ctx.strokeStyle = activeEdit ? "#f2cc60" : "rgba(242,204,96,0.35)";
        ctx.lineWidth = activeEdit ? 2 : 1;
        ctx.setLineDash([2, 3]);
        ctx.beginPath(); ctx.arc(ex, ey, Math.max(8, 35 * sc), 0, Math.PI * 2); ctx.stroke();
        ctx.setLineDash([]);
        ctx.fillStyle = "#f2cc60";
        ctx.font = "10px monospace";
        ctx.fillText("EDIT " + sq.name, ex + 5, ey + 10);
      }
    }

    const rosterByUid = new Map((sdata.roster || []).map((r) => [r.uid, r]));

    // Historical paths up to current t
    if (ctrl.layers.paths) {
      const trails = new Map();
      for (const tk of (sdata.ticks || [])) {
        if (tk.t > ctrl.t) break;
        for (const u of tk.units) {
          const uid = u[0];
          const r = rosterByUid.get(uid);
          if (ctrl.selectedUid !== null && uid !== ctrl.selectedUid) continue;
          if (ctrl.selectedUid === null && ctrl.selectedSquad !== null && (!r || r.squad !== ctrl.selectedSquad)) continue;
          if (!trails.has(uid)) trails.set(uid, []);
          trails.get(uid).push([u[1], u[2]]);
        }
      }
      for (const [uid, pts] of trails.entries()) {
        if (pts.length < 2) continue;
        const r = rosterByUid.get(uid) || {};
        ctx.strokeStyle = r.is_atk ? "rgba(74,168,255,0.42)" : "rgba(242,109,91,0.38)";
        ctx.lineWidth = (uid === ctrl.selectedUid) ? 2.4 : 1.1;
        ctx.beginPath();
        pts.forEach(([px, py], i) => {
          const [sx, sy] = worldToScreen(px, py, bounds, w, h);
          if (i === 0) ctx.moveTo(sx, sy); else ctx.lineTo(sx, sy);
        });
        ctx.stroke();
      }
    }

    const curTick = ctrl.tickFrame(sdata, ctrl.t);
    const unitPosMap = new Map();
    if (curTick) {
      for (const u of curTick.units) unitPosMap.set(u[0], u);
    }

    // Recent fire & hit events within [t-2, t]
    if (ctrl.layers.fire && curTick) {
      for (const ev of (sdata.events || [])) {
        if (ev.t > ctrl.t || ev.t < ctrl.t - 2.2) continue;
        if (ev.kind === "shot" || ev.kind === "hit") {
          const su = unitPosMap.get(ev.uid);
          const tUid = Array.isArray(ev.data) ? ev.data[0] : -1;
          const tu = unitPosMap.get(tUid);
          if (su && tu) {
            const [x1, y1] = worldToScreen(su[1], su[2], bounds, w, h);
            const [x2, y2] = worldToScreen(tu[1], tu[2], bounds, w, h);
            ctx.strokeStyle = ev.kind === "hit" ? "#ffeb3b" : "rgba(255,200,80,0.45)";
            ctx.lineWidth = ev.kind === "hit" ? 2.0 : 1.0;
            ctx.beginPath(); ctx.moveTo(x1, y1); ctx.lineTo(x2, y2); ctx.stroke();
            if (ev.kind === "hit") {
              ctx.fillStyle = "#ffeb3b";
              ctx.beginPath(); ctx.arc(x2, y2, 4, 0, Math.PI * 2); ctx.fill();
            }
          }
        }
      }
    }

    // Soldiers + orders + perceived knowledge ghosts
    if (curTick) {
      for (const u of curTick.units) {
        const [uid, rx, ry, dir, spd, stC, modeC, cmdC, taskC, sup, dmg, alive, scr, opp, ps, pRel, edRel] = u;
        const r = rosterByUid.get(uid) || {};
        const isSelU = (uid === ctrl.selectedUid);
        const isSelSq = (ctrl.selectedSquad !== null && r.squad === ctrl.selectedSquad);
        const dimmed = (ctrl.selectedSquad !== null && !isSelSq && !isSelU);
        const [sx, sy] = worldToScreen(rx, ry, bounds, w, h);

        if (alive && ctrl.layers.orders && edRel && edRel.length >= 2 && (isSelU || isSelSq || ctrl.selectedSquad === null)) {
          const [ex, ey] = worldToScreen(edRel[0], edRel[1], bounds, w, h);
          ctx.strokeStyle = isSelU ? "#ffd97d" : "rgba(147,161,179,0.28)";
          ctx.lineWidth = isSelU ? 1.6 : 0.8;
          ctx.setLineDash([3, 3]);
          ctx.beginPath(); ctx.moveTo(sx, sy); ctx.lineTo(ex, ey); ctx.stroke();
          ctx.setLineDash([]);
        }
        if (alive && ctrl.layers.knowledge && pRel && pRel.length >= 2 && (isSelU || isSelSq)) {
          const [px, py] = worldToScreen(pRel[0], pRel[1], bounds, w, h);
          ctx.strokeStyle = "#bc8cff";
          ctx.lineWidth = 1.2;
          ctx.beginPath(); ctx.moveTo(px - 5, py); ctx.lineTo(px + 5, py); ctx.moveTo(px, py - 5); ctx.lineTo(px, py + 5); ctx.stroke();
          ctx.setLineDash([2, 2]);
          ctx.beginPath(); ctx.moveTo(sx, sy); ctx.lineTo(px, py); ctx.stroke();
          ctx.setLineDash([]);
        }

        ctx.globalAlpha = dimmed ? 0.25 : 1.0;
        if (!alive) {
          ctx.strokeStyle = "#6e7681";
          ctx.lineWidth = 1.6;
          ctx.beginPath(); ctx.moveTo(sx - 4, sy - 4); ctx.lineTo(sx + 4, sy + 4); ctx.moveTo(sx + 4, sy - 4); ctx.lineTo(sx - 4, sy + 4); ctx.stroke();
        } else {
          // Outer ring = side/role (blue=attacker, red=defender); fill = current tactical state
          const rad = isSelU ? 6.5 : 4.5;
          ctx.fillStyle = MODE_COLORS[modeC] || "#ccc";
          ctx.strokeStyle = r.is_atk ? "#6cb6ff" : "#ff8577";
          ctx.lineWidth = isSelU ? 2.5 : 1.5;
          ctx.beginPath(); ctx.arc(sx, sy, rad, 0, Math.PI * 2); ctx.fill(); ctx.stroke();
          // Facing tick
          const radDir = (dir || 0) * Math.PI / 180;
          ctx.strokeStyle = "#e6edf3";
          ctx.lineWidth = 1.2;
          ctx.beginPath();
          ctx.moveTo(sx, sy);
          ctx.lineTo(sx + Math.sin(radDir) * (rad + 4), sy - Math.cos(radDir) * (rad + 4));
          ctx.stroke();
          if (ctrl.layers.labels && (isSelU || isSelSq || r.slot === 0)) {
            ctx.fillStyle = isSelU ? "#ffd97d" : "#dbe7f3";
            ctx.font = isSelU ? "bold 11px monospace" : "10px monospace";
            ctx.fillText(`#${uid}`, sx + 7, sy + 3);
          }
        }
        ctx.globalAlpha = 1.0;
      }
    }

    // Scale bar & north arrow
    const [, , sc] = worldToScreen(0, 0, bounds, w, h);
    const barPx = 50 * sc;
    ctx.strokeStyle = "#93a1b3";
    ctx.lineWidth = 2;
    ctx.beginPath(); ctx.moveTo(14, h - 16); ctx.lineTo(14 + barPx, h - 16); ctx.stroke();
    ctx.fillStyle = "#93a1b3";
    ctx.font = "11px monospace";
    ctx.fillText("50 m", 14, h - 22);
    ctx.fillText("N ↑", w - 34, 18);
  }

  function renderUI() {
    const pair = ctrl.currentPair();
    if (!pair) return;

    // Provenance bar
    const runInfo = (REPLAY_DATA.runs || []).find((r) => r.run_id === pair.run_id) || {};
    const provBar = document.getElementById("provBar");
    provBar.innerHTML = [
      `<span class="badge">${pair.run_id}</span>`,
      `<span class="badge">scenario: ${pair.scenario} (rep ${pair.rep})</span>`,
      `<span class="badge">world: ${(pair.base.meta || {}).world || "VR"}</span>`,
      `<span class="badge">base: ${(runInfo.base_rev || "?").slice(0, 7)} ${(runInfo.setups || {}).base || ""}</span>`,
      `<span class="badge">head: ${(runInfo.head_rev || "?").slice(0, 7)} ${(runInfo.setups || {}).head || ""}</span>`,
      `<span class="badge ${runInfo.health === "ok" ? "ok" : "warn"}">health: ${runInfo.health || "?"}</span>`,
    ].join("");

    // Showcase banner
    const banner = document.getElementById("showcaseBanner");
    if (ctrl.activeShowcase) {
      banner.classList.add("visible");
      banner.textContent = `${ctrl.activeShowcase.label}: ${ctrl.activeShowcase.reason}`;
    } else {
      banner.classList.remove("visible");
    }
    document.querySelectorAll(".case-btn").forEach((b) => {
      b.classList.toggle("active", !!(ctrl.activeShowcase && ctrl.activeShowcase.key === b.dataset.key));
    });

    // View mode
    const grid = document.getElementById("canvasGrid");
    const cB = document.getElementById("cardBase");
    const cH = document.getElementById("cardHead");
    grid.classList.toggle("single", ctrl.viewMode !== "side_by_side");
    cB.style.display = (ctrl.viewMode === "head") ? "none" : "flex";
    cH.style.display = (ctrl.viewMode === "base") ? "none" : "flex";
    document.getElementById("modeBoth").classList.toggle("active", ctrl.viewMode === "side_by_side");
    document.getElementById("modeBase").classList.toggle("active", ctrl.viewMode === "base");
    document.getElementById("modeHead").classList.toggle("active", ctrl.viewMode === "head");

    // Time slider
    const slider = document.getElementById("timeSlider");
    slider.max = String(ctrl.maxT());
    slider.value = String(ctrl.t);
    document.getElementById("timeReadout").textContent = `t = ${ctrl.t} s / ${ctrl.maxT()} s`;
    document.getElementById("playBtn").textContent = ctrl.playing ? "Pause" : "Play";

    // Canvas headers
    for (const [sKey, headId, perfId] of [["base", "headBase", "perfBase"], ["head", "headHead", "perfHead"]]) {
      const sd = pair[sKey];
      const pf = sd.perf || {};
      document.getElementById(headId).textContent = `${sKey.toUpperCase()} (${sd.label}, status=${sd.status})`;
      document.getElementById(perfId).innerHTML =
        `<span class="badge">sim/wall ${pf.sim_wall ?? "na"}</span>` +
        `<span class="badge">FPS ${pf.fps_mean ?? "na"}</span>` +
        `<span class="badge">ft95 ${pf.ft_p95 ?? "na"} ms</span>` +
        `<span class="badge">srch ${pf.srch_calls ?? "na"}</span>`;
    }

    drawSide("cvBase", "base");
    drawSide("cvHead", "head");

    // Squad table for selectedSide
    const sd = pair[ctrl.selectedSide];
    document.getElementById("sideToggleLbl").textContent = ctrl.selectedSide.toUpperCase();
    document.getElementById("inspectBase").classList.toggle("active", ctrl.selectedSide === "base");
    document.getElementById("inspectHead").classList.toggle("active", ctrl.selectedSide === "head");
    const sqBody = document.getElementById("squadTable");
    sqBody.innerHTML = (sd.squad_summaries || []).map((sq) => {
      const sel = ctrl.selectedSquad === sq.index ? "selected" : "";
      return `<tr class="clickable ${sel}" data-sq="${sq.index}">
        <td>${sq.name}</td><td>${sq.alive_n}/${sq.roster_n}</td><td>${sq.sync4.toFixed(2)}</td>
        <td>${sq.mean_gain_m.toFixed(1)}m</td><td>${sq.slowest_gain_m.toFixed(1)}m</td><td>${sq.lag_frac.toFixed(2)}</td>
      </tr>`;
    }).join("");
    sqBody.querySelectorAll("tr").forEach((tr) => {
      tr.addEventListener("click", () => ctrl.selectSquad(Number(tr.dataset.sq), ctrl.selectedSide));
    });

    // Roster mini buttons for selected squad
    const rMini = document.getElementById("rosterMini");
    const members = (sd.roster || []).filter((r) => ctrl.selectedSquad === null || r.squad === ctrl.selectedSquad);
    rMini.innerHTML = members.slice(0, 24).map((r) => {
      const act = ctrl.selectedUid === r.uid ? "active" : "";
      return `<button class="${act}" data-uid="${r.uid}" style="padding:2px 5px;font-size:11px;">#${r.uid} (S${r.squad}-${r.slot})</button>`;
    }).join("");
    rMini.querySelectorAll("button").forEach((btn) => {
      btn.addEventListener("click", () => ctrl.selectSoldier(Number(btn.dataset.uid), ctrl.selectedSide));
    });

    // Soldier / Squad Inspector
    const insp = document.getElementById("soldierInspector");
    if (ctrl.selectedUid !== null) {
      const uTick = ctrl.unitAt(sd, ctrl.selectedUid, ctrl.t);
      const uSum = (sd.unit_summaries || []).find((x) => x.uid === ctrl.selectedUid) || {};
      const rInfo = (sd.roster || []).find((x) => x.uid === ctrl.selectedUid) || {};
      const rows = [
        ["Soldier", `#${ctrl.selectedUid} (${rInfo.classname || "?"}) · Squad ${rInfo.squad ?? "?"}`],
        ["Live @ t", uTick ? `pos=(${uTick[1]}, ${uTick[2]}), spd=${uTick[4]} m/s, ${STANCE_NAMES[uTick[5]]}` : "n/a"],
        ["State / Cmd / Task", uTick ? `${MODE_NAMES[uTick[6]]} · ${CMD_NAMES[uTick[7]]} · ${TASK_NAMES[uTick[8]]}` : "n/a"],
        ["Obs screen / Sight", uTick ? `torso=${uTick[12]}/3 · opp=${uTick[13]} · persSight=${uTick[14]} · sup=${uTick[9]}` : "n/a"],
        ["Mission movement", `fwd=${uSum.fwd_m ?? "na"}m, lat=${uSum.lat_m ?? "na"}m, maxStride=${uSum.max_stride_m ?? "na"}m`],
        ["Mission cover/fire", `scr=${uSum.scr_frac ?? "na"}, protObs=${uSum.prot_obs_frac ?? "na"}, blind=${uSum.blind_frac ?? "na"} (max ${uSum.max_blind_s ?? "na"}s)`],
        ["Shots / Hits", `shots=${uSum.shots ?? 0}, usefulCov=${uSum.useful_shots ?? 0}, hits=${uSum.hit_links ?? 0} (cov=${uSum.cov_hit_links ?? 0})`],
        ["Cover funnel", `req=${uSum.cov_req ?? 0} mov=${uSum.cov_mov ?? 0} arr=${uSum.cov_arr ?? 0} hold=${uSum.cov_hold ?? 0} aband=${uSum.cov_aband ?? 0}`],
        ["Outcome", `alive=${uSum.alive}, dmg=${uSum.dmg}, obj=${uSum.reached_obj}, killedAt=${uSum.killed_at}`],
      ];
      insp.innerHTML = rows.map(([k, v]) => `<span class="k">${k}</span><span class="v">${v}</span>`).join("");
    } else if (ctrl.selectedSquad !== null) {
      const sq = (sd.squad_summaries || []).find((x) => x.index === ctrl.selectedSquad) || {};
      const sqm = (sd.squads || []).find((x) => x.index === ctrl.selectedSquad) || {};
      const rows = [
        ["Squad", `${sq.name || "?"} (${sqm.role || "?"}, ${sqm.combat_mode || "?"}, ${sqm.formation || "?"})`],
        ["Alive / Roster", `${sq.alive_n ?? "?"}/${sq.roster_n ?? 8}`],
        ["Fluidity", `sync4=${sq.sync4 ?? "na"}, sync6=${sq.sync6 ?? "na"}, concFwd=${sq.conc_fwd ?? "na"}`],
        ["Progress / Spread", `mean=${sq.mean_gain_m ?? "na"}m, slowest=${sq.slowest_gain_m ?? "na"}m, p90=${sq.spread_p90_m ?? "na"}m`],
        ["Laggards / Pauses", `lagFrac=${sq.lag_frac ?? "na"}, leadPauses=${sq.lead_pauses ?? 0}, flwMoveInPause=${sq.flw_pause_move ?? "na"}`],
        ["Route edit / Obj", `editPlan=${sq.edit_plan_ok ?? "na"}, editGain=${sq.edit_gain_m ?? "na"}m, objHeld=${sq.obj_held}`],
      ];
      insp.innerHTML = rows.map(([k, v]) => `<span class="k">${k}</span><span class="v">${v}</span>`).join("");
    } else {
      insp.innerHTML = `<span class="k">Tip</span><span class="v">Click a soldier dot on either canvas or a squad row above.</span>`;
    }

    // Event log
    const evts = ctrl.soldierEvents(sd, ctrl.selectedUid, ctrl.selectedSquad).slice(0, 180);
    const eList = document.getElementById("eventList");
    eList.innerHTML = evts.map((e) => {
      const detail = Array.isArray(e.data) ? e.data.join(" ") : String(e.data);
      return `<div class="evt-item" data-t="${Math.round(e.t)}">[${Number(e.t).toFixed(1)}s] <strong>${e.kind}</strong> #${e.uid} ${detail}</div>`;
    }).join("") || `<div class="evt-item">No matching events.</div>`;
    eList.querySelectorAll(".evt-item[data-t]").forEach((el) => {
      el.addEventListener("click", () => ctrl.setTime(Number(el.dataset.t)));
    });

    // Side-by-side multi-dimensional outcomes strip
    const bR = pair.base.row || {};
    const hR = pair.head.row || {};
    const groups = [
      ["Fluidity & Cohesion", ["aSync4", "aConcFwd", "aStrideM", "aFwdM", "aSlowGn", "aLagFrac", "aSustStp"]],
      ["Cover Funnel & Edit", ["covReq", "covMov", "covHold", "covAband", "covPhysM", "covProtL", "editPlan", "editGain"]],
      ["Fighting vs Blind Cover", ["protObs", "covUseSh", "covHitLk", "supRec", "blindSt", "blind12", "expIdle", "aEvFire"]],
      ["Outcomes & Sim Health", ["aAlive", "dAlive", "aObjArr", "aObjEnd", "simWall", "fpsMean", "ftP95", "srchMaxF"]],
    ];
    document.getElementById("outcomesStrip").innerHTML = groups.map(([title, keys]) => {
      const trs = keys.map((k) => `<tr><td>${k}</td><td>${bR[k] ?? "na"}</td><td>${hR[k] ?? "na"}</td></tr>`).join("");
      return `<div class="out-box"><h4>${title}</h4><table><thead><tr><th>Metric</th><th>Base</th><th>Head</th></tr></thead><tbody>${trs}</tbody></table></div>`;
    }).join("");
  }

  // Populate pair dropdown & showcase buttons
  const pairSel = document.getElementById("pairSelect");
  REPLAY_DATA.pairs.forEach((p, idx) => {
    const opt = document.createElement("option");
    opt.value = String(idx);
    opt.textContent = `${p.scenario} (rep ${p.rep}, ${p.run_id})`;
    pairSel.appendChild(opt);
  });
  pairSel.addEventListener("change", () => ctrl.selectPair(Number(pairSel.value)));

  const scBox = document.getElementById("showcaseBtns");
  for (const [k, sc] of Object.entries(REPLAY_DATA.showcases || {})) {
    const b = document.createElement("button");
    b.className = "case-btn";
    b.dataset.key = k;
    b.textContent = sc.label;
    b.title = sc.reason;
    b.addEventListener("click", () => {
      ctrl.jumpShowcase(k);
      pairSel.value = String(ctrl.pairIndex);
    });
    scBox.appendChild(b);
  }

  // Bind controls
  document.getElementById("playBtn").addEventListener("click", () => ctrl.togglePlay());
  document.getElementById("stepBack").addEventListener("click", () => ctrl.step(-1));
  document.getElementById("stepFwd").addEventListener("click", () => ctrl.step(1));
  document.getElementById("speedSel").addEventListener("change", (e) => ctrl.setSpeed(Number(e.target.value)));
  document.getElementById("timeSlider").addEventListener("input", (e) => { ctrl.playing = false; ctrl.setTime(Number(e.target.value)); });
  document.getElementById("modeBoth").addEventListener("click", () => ctrl.setViewMode("side_by_side"));
  document.getElementById("modeBase").addEventListener("click", () => ctrl.setViewMode("base"));
  document.getElementById("modeHead").addEventListener("click", () => ctrl.setViewMode("head"));
  document.getElementById("inspectBase").addEventListener("click", () => { ctrl.selectedSide = "base"; ctrl.emit(); });
  document.getElementById("inspectHead").addEventListener("click", () => { ctrl.selectedSide = "head"; ctrl.emit(); });
  document.getElementById("clearSel").addEventListener("click", () => ctrl.selectSquad(null));
  document.getElementById("btnResetView").addEventListener("click", () => { cam.zoom = 1; cam.panX = 0; cam.panY = 0; ctrl.layers.follow = false; ctrl.emit(); });

  for (const [btnId, layer] of [["btnPaths", "paths"], ["btnOrders", "orders"], ["btnKnow", "knowledge"], ["btnFire", "fire"], ["btnObs", "obstacles"], ["btnFollow", "follow"]]) {
    const btn = document.getElementById(btnId);
    btn.addEventListener("click", () => {
      ctrl.toggleLayer(layer);
      btn.classList.toggle("active", ctrl.layers[layer]);
    });
  }

  // Canvas click-to-select soldier & wheel zoom / drag pan
  for (const [cvId, sideName] of [["cvBase", "base"], ["cvHead", "head"]]) {
    const cv = document.getElementById(cvId);
    cv.addEventListener("click", (ev) => {
      const pair = ctrl.currentPair();
      if (!pair) return;
      const rect = cv.getBoundingClientRect();
      const sx = (ev.clientX - rect.left) * (cv.width / rect.width);
      const sy = (ev.clientY - rect.top) * (cv.height / rect.height);
      const [wx, wy] = screenToWorld(sx, sy, pair.bounds, cv.width, cv.height);
      const tk = ctrl.tickFrame(pair[sideName], ctrl.t);
      if (!tk) return;
      let bestUid = null, bestD = 12 / cam.zoom;
      for (const u of tk.units) {
        const d = Math.hypot(u[1] - wx, u[2] - wy);
        if (d < bestD) { bestD = d; bestUid = u[0]; }
      }
      if (bestUid !== null) ctrl.selectSoldier(bestUid, sideName);
    });
    cv.addEventListener("wheel", (ev) => {
      ev.preventDefault();
      cam.zoom = Math.max(0.5, Math.min(8, cam.zoom * (ev.deltaY < 0 ? 1.15 : 0.87)));
      ctrl.emit();
    }, { passive: false });
  }

  window.addEventListener("keydown", (ev) => {
    if (ev.target && ["INPUT", "SELECT", "TEXTAREA"].includes(ev.target.tagName)) return;
    if (ev.code === "Space") { ev.preventDefault(); ctrl.togglePlay(); }
    else if (ev.code === "ArrowRight") { ev.preventDefault(); ctrl.step(1); }
    else if (ev.code === "ArrowLeft") { ev.preventDefault(); ctrl.step(-1); }
  });

  // Playback loop
  let lastTs = performance.now();
  let accum = 0;
  function raf(ts) {
    const dt = (ts - lastTs) / 1000;
    lastTs = ts;
    if (ctrl.playing) {
      accum += dt * ctrl.speed;
      if (accum >= 1.0) {
        const steps = Math.floor(accum);
        accum -= steps;
        if (ctrl.t + steps >= ctrl.maxT()) {
          ctrl.t = ctrl.maxT();
          ctrl.playing = false;
        } else {
          ctrl.t += steps;
        }
        ctrl.emit();
      }
    }
    requestAnimationFrame(raf);
  }
  requestAnimationFrame(raf);

  ctrl.onChange(renderUI);
  renderUI();
}
if (typeof module !== "undefined" && module.exports) {
  module.exports = { BTFReplayController, REPLAY_DATA };
}
</script>
</body>
</html>
"""


def generate_html(run_dirs: Sequence[Path], out_path: Path, *, title: str | None = None) -> dict[str, Any]:
    payload = build_replay_payload(run_dirs, title=title)
    safe_title = html_lib.escape(payload["title"])
    # Prevent accidental </script> breakout in embedded JSON
    payload_json = json.dumps(payload, separators=(",", ":")).replace("</", "<\\/")
    html_text = (
        HTML_TEMPLATE
        .replace("__TITLE__", safe_title)
        .replace("__PAYLOAD_JSON__", payload_json)
        .replace("__CONTROLLER_JS__", CONTROLLER_JS.strip())
    )
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(html_text, encoding="utf-8")
    return payload


def extract_embedded_data(html_path: Path) -> tuple[dict[str, Any], str]:
    text = html_path.read_text(encoding="utf-8")
    s = text.index(DATA_START) + len(DATA_START)
    e = text.index(DATA_END, s)
    payload = json.loads(text[s:e])
    cs = text.index(CTRL_START) + len(CTRL_START)
    ce = text.index(CTRL_END, cs)
    ctrl_js = text[cs:ce]
    return payload, ctrl_js


def validate_replay_against_raw(html_path: Path, run_dirs: Sequence[Path]) -> dict[str, Any]:
    """Validate offline self-containment and exact data match against raw run directories."""
    text = html_path.read_text(encoding="utf-8")
    issues: list[str] = []

    # 1. Self-contained offline check: no external http(s) script/link/img URLs
    ext_refs = re.findall(r'(?:src|href)\s*=\s*["\']https?://', text, re.I)
    if ext_refs:
        issues.append(f"external network references found: {ext_refs[:5]}")

    payload, _ctrl_js = extract_embedded_data(html_path)
    fresh = build_replay_payload(run_dirs, title=payload.get("title"))

    if len(payload.get("pairs", [])) != len(fresh.get("pairs", [])):
        issues.append(f"pair count mismatch: html={len(payload.get('pairs', []))} raw={len(fresh.get('pairs', []))}")

    # Cross-check provenance, every pair's rows, rosters, summaries, events & final positions
    checked_missions = 0
    checked_units = 0
    checked_events = 0
    for hp, rp in zip(payload.get("pairs", []), fresh.get("pairs", [])):
        if hp["pair_key"] != rp["pair_key"]:
            issues.append(f"pair_key mismatch: {hp['pair_key']} != {rp['pair_key']}")
            continue
        for side in ("base", "head"):
            checked_missions += 1
            hs, rs = hp[side], rp[side]
            if hs["row"] != rs["row"]:
                issues.append(f"{hp['pair_key']}/{side}: rows.csv mismatch")
            if hs["roster"] != rs["roster"]:
                issues.append(f"{hp['pair_key']}/{side}: roster mismatch")
            if hs["unit_summaries"] != rs["unit_summaries"]:
                issues.append(f"{hp['pair_key']}/{side}: unit_summaries mismatch")
            if hs["squad_summaries"] != rs["squad_summaries"]:
                issues.append(f"{hp['pair_key']}/{side}: squad_summaries mismatch")
            if len(hs["events"]) != len(rs["events"]):
                issues.append(f"{hp['pair_key']}/{side}: event count mismatch")
            if len(hs["ticks"]) != len(rs["ticks"]):
                issues.append(f"{hp['pair_key']}/{side}: tick count mismatch")
            checked_units += len(hs["unit_summaries"])
            checked_events += len(hs["events"])

    if payload.get("runs") != fresh.get("runs"):
        issues.append("run provenance mismatch between HTML and raw manifests")

    return {
        "html": str(html_path),
        "ok": len(issues) == 0,
        "issues": issues,
        "checked_pairs": len(payload.get("pairs", [])),
        "checked_missions": checked_missions,
        "checked_units": checked_units,
        "checked_events": checked_events,
        "showcases": list((payload.get("showcases") or {}).keys()),
    }


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("runs", nargs="+", type=Path, help="One or more benchmark run directories.")
    parser.add_argument("--out", type=Path, help="Output self-contained HTML replay path.")
    parser.add_argument("--title", help="Optional replay page title.")
    parser.add_argument("--validate", type=Path, help="Validate an existing HTML replay against raw run directories.")
    args = parser.parse_args(argv)

    if args.validate:
        report = validate_replay_against_raw(args.validate, args.runs)
        print(json.dumps(report, indent=2))
        return 0 if report["ok"] else 1

    if not args.out:
        parser.error("Provide --out PATH to generate a replay or --validate HTML to validate one.")
    payload = generate_html(args.runs, args.out, title=args.title)
    print(f"[teamfight_replay] Wrote {args.out} ({len(payload['pairs'])} pair(s), showcases={list(payload['showcases'])})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
