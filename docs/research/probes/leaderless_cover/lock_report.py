"""Sums up lock.sqf over any number of RPTs, per lock: lock_report.py RPT..."""
import re
import statistics
import sys

LINE = re.compile(
    r"lock (?P<kind>.+?), leader (?P<far>\d+) m \| task (?P<ok>\w+), locked after (?P<at>\S+) s, (?P<short>\S+) m short, command (?P<cmd>.*?)\. \| "
    r"until the promotion after (?P<named>\S+) s: drift (?P<drift>\S+) m, towards the dead man (?P<to>\S+) m, turned after (?P<turned>\S+) s, shots (?P<shots>\S+) \| "
    r"(?P<back>\w+): command under the lock (?P<stop>.*?)\.?, moved in 5 s (?P<after>\S+) m, left 1 m after (?P<left>\S+) s")
rows = [m.groupdict() for path in sys.argv[1:] for line in open(path, errors="replace") if "[CM] lock" in line for m in [LINE.search(line)] if m]


def mid(values):
    return f"{statistics.median(values):.1f} (to {max(values):.1f})" if values else "-"


for kind in dict.fromkeys(r["kind"] for r in rows):
    mine = [r for r in rows if r["kind"] == kind]
    # Locked at least 5 s before the promotion: the others say nothing about the lock.
    window = [r for r in mine if float(r["named"]) - float(r["at"]) > 6]
    held = [r for r in window if float(r["drift"]) < 1]
    print(f"{kind}: {len(mine)} lanes, {len(window)} with a window")
    print(f"  stayed within 1 m {len(held)}; drift {mid([float(r['drift']) for r in window])} m; towards the dead man {mid([float(r['to']) for r in window])} m")
    print(f"  turned to the man at his side {sum(float(r['turned']) >= 0 for r in window)}, after {mid([float(r['turned']) for r in window if float(r['turned']) >= 0])} s; shots {mid([float(r['shots']) for r in window])}")
    for back in ("stop", "follow"):
        part = [r for r in window if r["back"] == back]
        left = [float(r["left"]) for r in part if float(r["left"]) >= 0]
        text = f"  {back}: {len(part)}, under way {len(left)}, after {mid(left)} s"
        if back == "stop":
            text += f"; command {sorted(r['stop'] for r in part)}; moved in 5 s {mid([float(r['after']) for r in part])} m"
        print(text)
