"""Extract human-readable behavioural timelines from cover_participation RPTs.

Reads a validated RPT and emits concise chronological event+state timelines for
selected lanes/actors (combining obs transitions, shots, owner lifecycle, choose,
wallFunnel, actEv, jAdd, and phase markers) for inclusion in research reports.
"""
from __future__ import annotations

import argparse
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from launch import validate_rpt  # noqa: E402


def extract_lane_timeline(rpt: Path, lane_id: int, max_step_s: float = 2.0) -> str:
    meta, records = validate_rpt(rpt)
    lines = [f"# Timeline: {rpt.name} panel={meta['panel']} run={meta['run']} hops={meta['hops']} lane={lane_id}"]
    lane_rec = next((r for r in records if r[0] == "lane" and r[1] == lane_id), None)
    if lane_rec:
        lines.append(f"Lane: {lane_rec}")

    events: list[tuple[float, str]] = []
    for r in records:
        k = r[0]
        if k == "phase":
            events.append((r[1], f"PHASE -> {r[2]}"))
        elif k in ("order", "leaderMove") and r[1] == lane_id:
            events.append((r[2], f"{k.upper()} {r[3:]}"))
        elif k == "owner" and r[1] == lane_id:
            ent = r[3]
            events.append((r[2], f"OWNER {ent[2]} via {ent[4]!r} ({ent[5]}) pos={r[4]} goal={r[5]}"))
        elif k == "choose" and r[1] == lane_id:
            events.append((r[2], f"CHOOSE trig={r[3]} search={r[4]} intent={r[5]} win={r[10]}({r[11]}) dest={r[12]}"))
        elif k == "jAdd" and r[1] == lane_id:
            events.append((r[2], f"J_ADD idx={r[3]} score={r[4]} vs stock={r[5]} dest={r[6]}"))
        elif k == "actEv" and r[1] == lane_id:
            events.append((r[3], f"ACT {r[4]} {r[5:]}"))
        elif k == "shot" and r[1] == lane_id and not r[3]:
            events.append((r[2], f"SHOT st={r[4]} prot=[{r[5]},{r[6]},{r[7]}] vis={r[9]} bulletClr={r[10]} hold={r[11]} task={r[12]} pos={r[15]}"))

    # Add obs rows at state transitions or every max_step_s
    obs = [r for r in records if r[0] == "obs" and r[1] == lane_id and r[4]]
    last_t = -1e9
    last_sig = None
    for o in obs:
        t = o[3]
        sig = (o[10], o[14], o[17][0], o[17][3], o[17][5], o[18][0], o[18][1], o[18][2], o[21] > 0.5)
        if sig != last_sig or (t - last_t) >= max_step_s:
            events.append((
                t,
                f"OBS pos={o[5]} st={o[10]} up={o[11]} cmd={o[14]} task={o[17][0]} hold={o[17][3]} "
                f"peek={o[17][5]} sup={o[17][7]} prot={o[18][:3]} seenAge={o[19][2]} vis={o[21]} opp={o[25][2]}"
            ))
            last_t = t
            last_sig = sig

    events.sort(key=lambda x: x[0])
    # Deduplicate noisy rapid shots into bursts when many consecutive shots occur
    out_lines = list(lines)
    i = 0
    while i < len(events):
        t, msg = events[i]
        if msg.startswith("SHOT "):
            j = i
            clr_n = 0
            low_n = 0
            while j < len(events) and events[j][1].startswith("SHOT ") and (events[j][0] - events[i][0]) <= 3.0:
                if "bulletClr=1" in events[j][1]:
                    clr_n += 1
                if "prot=[1," in events[j][1]:
                    low_n += 1
                j += 1
            if j - i >= 3:
                out_lines.append(
                    f"  t={t:5.2f}..{events[j-1][0]:5.2f}s  SHOTS x{j-i} (lowProt={low_n}, bulletClr={clr_n}) first=({msg})"
                )
                i = j
                continue
        out_lines.append(f"  t={t:5.2f}s  {msg}")
        i += 1
    return "\n".join(out_lines)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("rpt", type=Path)
    ap.add_argument("lanes", nargs="+", type=int)
    ap.add_argument("--step", type=float, default=3.0)
    args = ap.parse_args()
    for lid in args.lanes:
        print(extract_lane_timeline(args.rpt, lid, args.step))
        print()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
