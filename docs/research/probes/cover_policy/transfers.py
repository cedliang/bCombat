"""Read every supplemental ownership trip, including unsuccessful setups and all control actors."""
import argparse
from collections import defaultdict
import json
import math
from pathlib import Path
import re
import subprocess

from audit import HERE, check
from read import dump
from run import PINS


def observe(path, digests):
    lines = path.with_suffix(".log").read_text().splitlines()
    meta, = [json.loads(x) for x in lines if x.startswith('{"build": ')]
    arm = meta["build"]
    check(meta["revision"] == PINS[arm] and [meta["mod"],meta["pbo"]] == digests[arm], path, "wrong addon")
    renewal = any(b"bcombat_fnc_cover_replan_schedule = " in subprocess.check_output(
        ["git", "show", f"{meta['revision']}:addons/main/lib/{file}.sqf"], cwd=HERE)
                  for file in ("suppression", "task"))
    rep = 1
    acts = defaultdict(dict)
    phases = {}
    anchors = {}
    recent = {}
    matched = {}
    verdict = {}
    for line in path.read_text().splitlines():
        if line.startswith("===== REPEAT "):
            rep = int(line.split()[2].split("/")[0])
        if "INFO policy transfer " in line:
            hits = re.search(r"policy transfer (\S+) s, last local peer (true|false), renewed probe (true|false)", line)
            check(hits and rep not in phases, path, rep)
            elapsed, peer, renewed = hits.groups()
            phases[rep] = dict(seconds=elapsed, lastPeer=int(peer=="true"), lastRenewed=int(renewed=="true"))
        if "INFO last local recent " in line:
            hit = re.search(r"last local recent (true|false)", line)
            check(hit and rep not in recent, path, rep)
            recent[rep] = int(hit[1] == "true")
        if "INFO last local anchor " in line:
            hit = re.search(r"last local anchor (true|false)", line)
            check(hit and rep not in anchors, path, rep)
            anchors[rep] = int(hit[1] == "true")
        if "INFO matched control " in line:
            states = json.loads(line.split("INFO matched control ", 1)[1].removesuffix('"').replace('""','"'))
            check(len(states) == 2 and rep not in matched, path, "matched control sample")
            matched[rep] = int(all(s[0] == "MOVE" and len(s[1]) >= 2 and s[1][1] == "LEADER PLANNED"
                                   and math.dist(s[1][0][:2], [4010 + 750 * i, 1610]) < 0.1 and s[2]
                                   for i, s in enumerate(states)))
        if "INFO policy HC member " in line:
            m = re.search(r'policy HC member (\d+) initial (.*?) turn (.*?) point (.*?) final (.*)"$', line)
            check(m, path, line)
            index = int(m[1])
            check(index not in acts[rep], path, rep, index)
            acts[rep][index] = [json.loads(t.replace('""','"')) for t in m.groups()[1:]]
        if (m := re.search(r"\[BCOMBAT_TEST\] (FAIL|PASS|SKIP) test_hc_policy\b", line)):
            verdict[rep] = m[1]
    check(set(phases) == set(verdict) == set(acts) and acts, path, "missing exercise")
    holder = meta.get("holder", "leader")
    check(set(recent) == (set(acts) if holder == "recent" else set()), path, "hand-back samples")
    check(set(anchors) == (set(acts) if holder in ("personal", "refresh", "distinct") else set()), path, "anchor samples")
    check(set(matched) == (set(anchors) if arm == "Combined" else set()), path, "matched control samples")
    for n, phase in sorted(phases.items()):
        crew = acts[n]
        check(set(crew) == set(range(6 if renewal else 4)), path, n, "incomplete original roster")
        for i, (before, turn, point, end) in sorted(crew.items()):
            r = dict(label=path.stem, build=arm, revision=meta["revision"], mission=meta["mission"],
                     holder=holder, serverLimit=meta.get("fps",1000), repeat=n, setup=verdict[n], **phase,
                     lastAnchor=anchors.get(n, ""), lastRecent=recent.get(n,""), sameEdit=matched.get(n, "") if i >= 4 else "",
                     duty="point" if holder in ("personal", "distinct") and i in (0,2) else "turn",
                     actor=i, control=int(i in (2,3,5)), subject=["leader","partner","leader","partner","solo","solo"][i],
                     free=int(before[0]), startCmd=before[1], personal=int(point[0] and point[1]>10),
                     privatePlan=int(point[0]), privateGain=point[1], clean=int(end[0]), endCmd=end[1])
            for sec, trial in zip(("20","62"), turn if isinstance(turn[0], list) else [turn]):
                r["plan"+sec], r["gain"+sec], r["cmd"+sec] = int(trial[0]), trial[1], trial[2]
                r["traveled"+sec] = int(trial[0] and trial[1]>10)
                if len(trial) > 3:
                    lead = (i // 2) * 2 if i < 4 else i
                    r["roster"+sec] = int(trial[3] == trial[4] == lead)
                    r["parent"+sec] = trial[3]
            yield r


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("archive", type=Path)
    ap.add_argument("tables", type=Path)
    args = ap.parse_args()
    mods = json.loads((HERE / "pins.json").read_text())["builds"]
    rows = [r for p in sorted((args.archive / "checks/transfer").glob("*.rpt")) for r in observe(p, mods)]
    dump(args.tables / "transfers.csv", rows)
    print(len(rows), "recipients in", len({(r["label"],r["repeat"]) for r in rows}), "transfer missions")
