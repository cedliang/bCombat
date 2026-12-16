"""Generate clean SVG figures and artifact index/checksums from research outputs.

Reads only the analyzed CSV/JSON tables under <root>/results and <root>/aj_audit_*
and writes reproducible SVGs under <root>/results/figures/ plus <root>/INDEX.md,
<root>/catalog.csv and <root>/SHA256SUMS.
"""
from __future__ import annotations

import argparse
import csv
from hashlib import sha256
import json
from pathlib import Path
from statistics import mean


def svg_header(w: int, h: int, title: str) -> list[str]:
    return [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">',
        '<style>',
        'text { font-family: ui-sans-serif, system-ui, -apple-system, sans-serif; fill: #1f2937; }',
        '.title { font-size: 16px; font-weight: 700; }',
        '.sub { font-size: 11px; fill: #4b5563; }',
        '.lbl { font-size: 11px; font-weight: 600; }',
        '.val { font-size: 10px; fill: #111827; }',
        '.axis { stroke: #9ca3af; stroke-width: 1; }',
        '.grid { stroke: #e5e7eb; stroke-width: 1; stroke-dasharray: 2,2; }',
        '</style>',
        f'<rect width="{w}" height="{h}" fill="#ffffff"/>',
        f'<text x="20" y="28" class="title">{title}</text>',
    ]


def make_same_wall_svg(root: Path, out: Path) -> None:
    rows = list(csv.DictReader((root / "results/p2/summary.csv").open()))
    rest = [r for r in rows if r["panel"] == "same_wall_rest" and r["light"] == "0"]
    rest.sort(key=lambda r: int(r["lane"]))
    w, h = 860, 390
    s = svg_header(w, h, "Part 2A: Same-Wall 1 m Displacement at Rest (e98f9f6, n=6 per lane, 36.1 s live)")
    s.append('<text x="20" y="46" class="sub">Simultaneous torso protection with personal eye freshness (&le;5 s), quiet blind time, and exposed stationary time (left) vs bullet-clear sheltered shots (right)</text>')

    # Legend
    leg = [
        ("#16a34a", "Protected + fresh eye (s)"),
        ("#64748b", "Protected + quiet blind (s)"),
        ("#ef4444", "Exposed stationary (s)"),
        ("#2563eb", "Bullet-clear sheltered shots"),
    ]
    lx = 20
    for col, txt in leg:
        s.append(f'<rect x="{lx}" y="58" width="12" height="10" fill="{col}"/>')
        s.append(f'<text x="{lx+16}" y="67" class="sub">{txt}</text>')
        lx += 195

    x0_l, bw_l = 165, 360
    x0_r, bw_r = 575, 250
    y = 92
    for r in rest:
        lbl = r["label"]
        eye5 = float(r["torso_eye_fresh5_s"])
        qb = float(r["torso_qblind_eye_s"])
        exp = float(r["exp_still_s"])
        sh_clr = float(r["shots_shelter_clear"])
        sh_tot = float(r["shots"])
        s.append(f'<text x="{x0_l-8}" y="{y+14}" text-anchor="end" class="lbl">{lbl}</text>')
        # Left stacked bar (scale 36.5 s -> bw_l)
        sc = bw_l / 36.5
        cur = x0_l
        for val, col in ((eye5, "#16a34a"), (qb, "#64748b"), (exp, "#ef4444")):
            if val > 0.05:
                ww = max(1.0, val * sc)
                s.append(f'<rect x="{cur:.1f}" y="{y}" width="{ww:.1f}" height="20" fill="{col}" opacity="0.9"/>')
                if ww >= 26:
                    s.append(f'<text x="{cur+ww/2:.1f}" y="{y+14}" text-anchor="middle" style="font-size:10px;fill:#fff;font-weight:600">{val:.1f}</text>')
                cur += ww
        # Right bar (scale 55 shots -> bw_r)
        rw = sh_clr * (bw_r / 55.0)
        s.append(f'<rect x="{x0_r}" y="{y}" width="{rw:.1f}" height="20" fill="#2563eb" opacity="0.9"/>')
        s.append(f'<text x="{x0_r+rw+6:.1f}" y="{y+14}" class="val">{sh_clr:.1f} / {sh_tot:.1f} tot</text>')
        y += 30

    s.append(f'<line x1="{x0_l}" y1="84" x2="{x0_l}" y2="{y}" class="axis"/>')
    s.append(f'<line x1="{x0_r}" y1="84" x2="{x0_r}" y2="{y}" class="axis"/>')
    s.append('</svg>')
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text("\n".join(s) + "\n")


def make_posture_svg(root: Path, out: Path) -> None:
    rows = list(csv.DictReader((root / "results/p3/combat_summary.csv").open()))
    pick = [
        "marg_hold_ctrl", "marg_hold_adjR_act", "marg_hold_stepWlk",
        "deep_hold_ctrl", "deep_hold_adjR_act", "deep_hold_domove15",
        "deep_hold_hopStep", "deep_hold_stepRun",
        "raised_hold_ctrl", "raised_hold_rawUp", "raised_hold_peekVar", "raised_nopath_vertUp",
    ]
    by_lbl = {r["label"]: r for r in rows}
    w, h = 840, 440
    s = svg_header(w, h, "Part 3B: Cover-Hold Participation Challenge (e98f9f6, n=6 per lane)")
    s.append('<text x="20" y="46" class="sub">Marginal corner (0.30 m inset), deep full wall (1.00 m inset), and raised 1.14 m wall: displacement dx (m), fresh personal sight (s), clear shots</text>')
    x0, bw = 185, 300
    x1, bw2 = 540, 260
    y = 78
    for lbl in pick:
        r = by_lbl.get(lbl)
        if not r:
            continue
        dx = float(r["peek_dx_mean"])
        fr = float(r["peek_fresh_s_mean"])
        sh = float(r["peek_shots_mean"])
        clr = float(r["peek_shots_clear_mean"])
        s.append(f'<text x="{x0-8}" y="{y+14}" text-anchor="end" class="lbl">{lbl}</text>')
        fw = fr * (bw / 11.5)
        col = "#16a34a" if clr >= 5 else ("#f59e0b" if sh > 0 else "#9ca3af")
        s.append(f'<rect x="{x0}" y="{y}" width="{fw:.1f}" height="18" fill="{col}" opacity="0.9"/>')
        s.append(f'<text x="{x0+fw+5:.1f}" y="{y+13}" class="val">fresh={fr:.1f}s (dx={dx:+.2f}m)</text>')
        sw = clr * (bw2 / 22.0)
        s.append(f'<rect x="{x1}" y="{y}" width="{sw:.1f}" height="18" fill="#2563eb" opacity="0.9"/>')
        s.append(f'<text x="{x1+sw+5:.1f}" y="{y+13}" class="val">{clr:.1f} clr / {sh:.1f} tot</text>')
        y += 28
    s.append(f'<line x1="{x0}" y1="70" x2="{x0}" y2="{y}" class="axis"/>')
    s.append(f'<line x1="{x1}" y1="70" x2="{x1}" y2="{y}" class="axis"/>')
    s.append('</svg>')
    out.write_text("\n".join(s) + "\n")


def make_aj_svg(root: Path, out: Path) -> None:
    d = json.loads((root / "results/p4/summary.json").read_text())
    aj = d["aj_diag_light0"]["metrics"]
    aa = d["aj_diag_aa_light0"]["metrics"]
    items = [
        ("torso_prot_s", "Torso protected (s)"),
        ("exp_still_s", "Exposed stationary (s)"),
        ("torso_eye5_s", "Protected + fresh OWN eye (s)"),
        ("torso_tk5_s", "Protected + group-shared TK (s)"),
        ("torso_sup_wait_s", "Protected under live fire (s)"),
        ("torso_qblind_eye_s", "Protected + quiet blind (s)"),
        ("lull_qb_s", "Quiet blind in 10 s lull (s)"),
        ("shots_shelter_clear", "Bullet-clear sheltered shots"),
    ]
    w, h = 820, 340
    s = svg_header(w, h, "Part 4: Paired J - A vs Same-Build A/A Noise on e98f9f6 (10 Hz non-person)")
    s.append('<text x="20" y="46" class="sub">Blue = paired J - A (12 mirror pairs, 144 actors); Gray = same-build A/A noise (8 mirror pairs, 96 actors)</text>')
    x_zero = 480
    scale = 38.0  # px per second
    y = 82
    for key, title in items:
        dj = float(aj[key]["diff_mean"])
        da = float(aa[key]["diff_mean"])
        s.append(f'<text x="235" y="{y+14}" text-anchor="end" class="lbl">{title}</text>')
        # J - A bar
        w1 = abs(dj) * scale
        x1 = x_zero if dj >= 0 else x_zero - w1
        s.append(f'<rect x="{x1:.1f}" y="{y}" width="{max(1.5, w1):.1f}" height="10" fill="#2563eb"/>')
        s.append(f'<text x="{x_zero + (w1+6 if dj>=0 else -w1-6):.1f}" y="{y+9}" text-anchor="{"start" if dj>=0 else "end"}" class="val">J-A {dj:+.2f}</text>')
        # A/A bar
        w2 = abs(da) * scale
        x2 = x_zero if da >= 0 else x_zero - w2
        s.append(f'<rect x="{x2:.1f}" y="{y+12}" width="{max(1.5, w2):.1f}" height="8" fill="#9ca3af"/>')
        s.append(f'<text x="{x_zero + (w2+6 if da>=0 else -w2-6):.1f}" y="{y+20}" text-anchor="{"start" if da>=0 else "end"}" class="sub">A/A {da:+.2f}</text>')
        y += 30
    s.append(f'<line x1="{x_zero}" y1="72" x2="{x_zero}" y2="{y}" class="axis"/>')
    s.append('</svg>')
    out.write_text("\n".join(s) + "\n")


def write_index_and_sums(root: Path) -> None:
    files = sorted(
        p for p in root.rglob("*")
        if p.is_file() and p.name not in ("INDEX.md", "catalog.csv", "SHA256SUMS")
    )
    sums_lines = []
    cat_rows = []
    rpt_summary = []
    for p in files:
        rel = p.relative_to(root).as_posix()
        digest = sha256(p.read_bytes()).hexdigest()
        size = p.stat().st_size
        sums_lines.append(f"{digest}  {rel}")
        cat_rows.append({"path": rel, "bytes": size, "sha256": digest})
        if p.suffix == ".rpt":
            first = p.open().readline().strip()
            meta = json.loads(first) if first.startswith("{") else {}
            rpt_summary.append((rel, meta.get("panel", ""), meta.get("mode", ""), meta.get("hops", ""), meta.get("light", ""), meta.get("seed", ""), meta.get("seconds", "")))

    (root / "SHA256SUMS").write_text("\n".join(sums_lines) + "\n")
    with (root / "catalog.csv").open("w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=["path", "bytes", "sha256"])
        w.writeheader()
        w.writerows(cat_rows)

    idx = [
        "# Cover Participation Research Artifact Index",
        "",
        "Generated from raw RPT logs and analyzed tables supporting `docs/research/cover_participation.md`.",
        "",
        "- **Executable baseline**: `e98f9f6af9529748967afd24addce7d7419d985a` (`e98f9f6`)",
        "- **Branch base**: `cfe279992dcd8304f53191efba15fa5abc588da` (`codex/cover_participation_research_gemini`)",
        "- **Arma 3 dedicated server**: `2.22.154089` x64 Linux, CBA `3.20.0.261124`, bCombat `1.26.0`",
        f"- **Total indexed files**: {len(files)} (all checksums in `SHA256SUMS` and `catalog.csv`)",
        f"- **Total validated RPT missions**: {len(rpt_summary)}",
        "",
        "## Directories",
        "",
        "| Path | Contents |",
        "| --- | --- |",
        "| `aj_audit_openVerified/` | Retrospective Part 1/4 audit of saved v1.26 `openVerified` (32 VR missions) |",
        "| `aj_audit_gate/` | Retrospective Part 1/4 audit of saved v1.26 `gate` (16 Altis missions) |",
        "| `calibrate/` | Wall FireGeometry inventory + initial 20 Hz posture pilot (`detail` & `native`) |",
        "| `p2_full/` | Part 2 raw RPTs (38 missions: `same_wall_rest`, `same_wall_restrictions`, `same_wall_approach` hops on/off, `same_wall_matched` hops on/off + light controls) |",
        "| `p3_full/` | Part 3 raw RPTs (12 missions: `posture_neutral` detail+native, `posture_combat` detail) |",
        "| `p4_full/` | Part 4 raw RPTs (12 missions: `aj_diag` A vs J, `aj_diag_aa` A/A noise control, `aj_diag` light control) |",
        "| `results/p2/`, `results/p3/`, `results/p4/` | Analyzed per-lane/actor CSVs, summaries, funnels and holds |",
        "| `results/figures/` | Reproducible SVG visualisations (`same_wall_1m_contrast.svg`, `part3_posture_comparison.svg`, `part4_aj_participation.svg`) |",
        "",
        "## Validated RPT Missions",
        "",
        "| RPT | Panel | Mode | Hops | Light | Seed | Seconds |",
        "| --- | --- | --- | --- | --- | --- | --- |",
    ]
    for rel, panel, mode, hops, light, seed, secs in rpt_summary:
        idx.append(f"| `{rel}` | `{panel}` | `{mode}` | `{hops}` | `{light}` | {seed} | {secs} |")
    (root / "INDEX.md").write_text("\n".join(idx) + "\n")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("root", type=Path)
    args = ap.parse_args()
    figs = args.root / "results/figures"
    make_same_wall_svg(args.root, figs / "same_wall_1m_contrast.svg")
    make_posture_svg(args.root, figs / "part3_posture_comparison.svg")
    make_aj_svg(args.root, figs / "part4_aj_participation.svg")
    write_index_and_sums(args.root)
    print(f"Wrote SVGs, INDEX.md, catalog.csv, SHA256SUMS under {args.root}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
