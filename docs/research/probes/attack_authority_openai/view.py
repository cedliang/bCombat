"""Single offline viewer with per-mission compressed data. No requests or dependencies."""

import base64
import csv
import json
from pathlib import Path
import sys
import zlib
from measure import events, eyes
from micro import rows


def xy(p):
    return [round(p[0] - 4020, 2), round(p[1] - 3950, 2)] if p and p[0] > 100 else []


def pack(path):
    m, s = rows(path)
    blue = [[] for _ in range(12)]
    logs = [[] for _ in blue]
    red = []
    walls = []
    for r in events(s):
        d = r.data
        if r.kind == "wall":
            walls.append([xy(d[1]), 8 if "Stone" in d[0] else 5 if "Barrier" in d[0] else 4])
        if r.kind == "tick":
            red.append([r.t, [[*xy(v[0]), v[4]] for v in d[0]]])
        if r.st:
            a = r.st
            if r.kind == "poll":
                masks, seen = eyes(r)
                blue[r.i].append(
                    [
                        r.t,
                        *xy(a.pos),
                        a.cmd,
                        a.task.removeprefix("bcombat_fnc_task_"),
                        a.own,
                        a.stop,
                        a.moving,
                        a.hop,
                        a.via,
                        xy(a.goal),
                        xy(a.plan[0]) if a.plan else [],
                        a.plan[1] if len(a.plan) > 1 else "—",
                        a.attack,
                        a.assigned,
                        a.threat,
                        round(a.level),
                        round(a.speed, 1),
                        a.pose,
                        a.mode,
                        a.group,
                        a.alive,
                        a.brake,
                        [
                            str(masks.get(i, "–")) + ("*" if i in seen else "")
                            for i in range(len(a.live))
                        ],
                        a.peek,
                        a.fl,
                        a.paused,
                    ]
                )
                continue
            note = None
            if r.kind == "owner":
                note = " · ".join(v for v in d if v)
            if r.kind == "issue":
                note = " / ".join(d)
            if r.kind == "claim":
                note = "Claim to " + str(xy(d[1]))
            if r.kind == "choice":
                note = f"{d[0]} → {d[9]} · E{d[1]}" if d[1] >= 0 else f"{d[0]} → {d[9]}"
            if r.kind == "admit":
                note = "Admitted" if d[0] else "Declined"
            if r.kind == "shot":
                note = "Shot " + str(d[0])
            if r.kind == "private":
                note = "Mission Move"
            if r.kind == "brake":
                note = "Stop " + str(d[0])
            if r.kind == "change":
                note = (d[0] or "No command") + f" · assigned {d[3]} · focus {d[4]}"
            if note:
                logs[r.i].append([r.t, note])
        if r.kind in ["turn", "gone"]:
            for log in logs:
                log.append([r.t, "Group turn" if r.kind == "turn" else "Opponents withdrawn"])
    buf = json.dumps([blue, red, walls, logs], separators=(",", ":")).encode()
    return base64.b64encode(zlib.compress(buf, 6)).decode()


if __name__ == "__main__":
    root = Path(sys.argv[1])
    summary = list(csv.DictReader((root / "tables" / "missions.csv").open()))
    by = {p.stem: p for folder in sys.argv[2:] for p in Path(folder).glob("*.rpt")}
    assert set(by) == {r["run"] for r in summary}
    summary.sort(key=lambda r: (r["color"], r["risk"], r["arm"], int(r["rep"])))
    data = {r["run"]: pack(by[r["run"]]) for r in summary}
    html = Path(__file__).with_name("view.html").read_text()
    (root / "index.html").write_text(
        html.replace("/*SUMMARY*/", json.dumps(summary)).replace("/*PACKED*/", json.dumps(data))
    )
