"""Summarize actual mission callbacks without inferring an issuer from the group event."""
import argparse
from collections import Counter, defaultdict
import csv
import json
import math
from pathlib import Path

from audit import check
from read import dump

KEYS = "run pair side build worker bench scenario rep trial role point member".split()


def obtain(table):
    def rows(name):
        with (table / (name + ".csv")).open() as f:
            for row in csv.DictReader(f):
                if row["bench"] in ("bench_light", "bench_signals"):
                    yield row

    actors = {tuple(r[k] for k in KEYS): r for r in rows("members")}
    events = defaultdict(list)
    for r in rows("events"):
        if r["event"] != "peerEvent":
            continue
        key = tuple(r[k] for k in KEYS)
        tag, source, epoch, dt, cmd, plan, issued, peer, owns = json.loads(r["data"])
        frame = int(r["logFrame"])
        check(frame >= epoch and tag in ("claim", "move", "next", "later", "offer"), r, "event")
        pos, mode = plan
        match = len(issued) >= 2 and len(pos) >= 2 and math.dist(issued[:2], pos[:2]) < .1
        events[key, epoch].append(dict(tag=tag, at=float(r["sec"]), source=source, frame=frame, dt=dt, cmd=cmd,
                                      mode=mode, sent=int(len(issued) >= 2), matches=int(match), peer=peer, owns=int(owns)))
    for (key, epoch), seq in events.items():
        m = actors[key]
        first, = (r for r in seq if r["tag"] == "claim")
        moves = [r for r in seq if r["tag"] == "move"]
        after = [r for r in seq if r["tag"] == "offer"]
        origin = dict(zip(KEYS, key, strict=True))
        mate = 1 - int(m["member"])
        other = actors[(*key[:-1], str(mate))]
        if first["peer"] >= 0:
            check(first["peer"] == mate and first["owns"], key, first)
        out = dict(**origin, departure=epoch, at=first["at"], frameSeconds=first["dt"],
                   nominated=int(first["peer"] == mate), moves=len(moves), memberOK=m["traveled"], mateOK=other["traveled"],
                   mateRetry=other["nextStarted"], mateShared=other["claimShared"], mateReplayed=other["laterReplays"])
        if after:
            offer = after[0]
            out.update(offer=offer["at"], liveAtOffer=offer["owns"], keptAtOffer=int(offer["peer"] == mate),
                       movesBeforeOffer=sum(r["frame"] < offer["frame"] for r in moves))
        if moves:
            edge = moves[0]
            out.update(callbackFrame=edge["frame"] - epoch, callback=edge["at"], command=edge["cmd"],
                       mode=edge["mode"], issued=edge["sent"], matches=edge["matches"],
                       withinHalfSecond=sum(r["at"] - first["at"] < .5 for r in moves))
            for label in ("next", "later"):
                sample = next((r for r in seq if r["tag"] == label and r["source"] == edge["frame"]), None)
                if sample is not None:
                    out[label + "Seconds"] = round(sample["at"] - edge["at"], 4)
                    out[label + "Matches"] = sample["matches"]
                    out[label + "Peer"] = int(sample["peer"] == mate)
                    out[label + "Owns"] = sample["owns"]
            out["clearedUnsettled"] = int(out["nominated"] and out["callbackFrame"] == 1 and edge["cmd"] == "MOVE"
                                           and edge["sent"] and edge["mode"] == "DoNotPlan" and not edge["matches"]
                                           and out.get("laterOwns") and out.get("laterMatches")
                                           and out.get("laterPeer") == 0 and out["withinHalfSecond"] == 1 or 0)
        yield out


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("tables", type=Path)
    a = p.parse_args()
    results = list(obtain(a.tables))
    check(results, "no callback records")
    dump(a.tables / "signals.csv", results)
    print(len(results), "claims,", Counter((r["bench"],r["build"]) for r in results if r.get("clearedUnsettled")),
          "single unsettled notifications followed by a matching plan but no peer")
