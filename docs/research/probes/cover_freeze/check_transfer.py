"""Verify the actual owner on each side of the temporary behaviour experiment."""
import argparse
from pathlib import Path
import csv
import sys

from summarize import BASE, check, read

DELAYS = dict(zip(("zero","short","third","longer","one","three"), (0,.15,.35,.75,1.5,3)))
ROLES = ("stock","callback","tick","after","limit","mission")


def capture(log):
    meta, rows = read(log)
    mode, panel, duration, rotation, hc = meta["params"]
    settle = panel == "settle"
    check(meta["topic"] == "cover_freeze" and meta["baseline"] == BASE and hc
          and mode == "detail" and panel in ("handoff", "settle") and duration == 3 and ["world","VR",0] in rows, "wrong transfer")
    (_, info, ids, roles), = [r for r in rows if r[0] == "ready"]
    peer = info[0]
    check(peer > 2 and info[1][:8] == ["Arma 3","Arma3",222,154089,"Stable",True,"Linux","x64"]
          and info[2:] == [False,False,-1,True,True], "headless runtime")
    check(len(set(ids)) == len(ids) == 6 and tuple(roles) == (tuple(DELAYS) if settle else ROLES), "subjects and roles")
    done, = [r for r in rows if r[0] == "done"]
    check(done[1] == panel and done[2] >= 3 and done[3] == peer, "server and HC acknowledgement")
    for uid, role in zip(ids, roles):
        def one(name):
            (r,) = [r for r in rows if r[:2] == [name,uid]]
            return r[2:]

        check(one("dispatch") == ["doMove"] and one("send") == [True], "move and handoff")
        owner, group, changes = one("handoff")
        # Group owner is a distinct observation. Verify the actor from both machines.
        check(owner == peer and group in (peer,2), "actual actor ownership on server")
        data = [r for r in rows if r[0] == "ownership" and r[2] == uid]
        track = {(r[1],r[3]):r for r in data}
        check(len(track) == len(data) and all(len(r) == 19 and r[6] and r[1] in (2,peer) for r in data),
              "one sample per phase")
        original, issued, sent, loss, back, final = (track[2,k] for k in (
            "before","dispatch","send","loss","gain","return"))
        remote, gain, early, settled, later = (track[peer,k] for k in (
            "before","gain","early","settled","later"))
        check(all(r[5] for r in (original,issued,sent,gain,early,settled,later,back,final))
              and not loss[5] and not remote[5], "local observation")
        check(original[7] == "COMBAT" and all(original[11:14]) and sent[4] >= issued[4] >= original[4]
              and back[4] >= loss[4] >= sent[4] and final[4]-back[4] >= 1.49
              and later[4]-early[4] >= 2.98 and settled[4]-early[4] >= 0.99, "observation order")
        delayed = rotation > 6 and role in ("mission","limit")
        check(not delayed or sent[4]-issued[4] >= .349, "delayed transfer")
        starts = [r for r in changes if r[1] == "begin"]
        restores = [r for r in changes if r[1] == "restore"]
        applied = role not in ("stock","mission")
        check(len(starts) == int(applied) and len(restores) <= len(starts)
              and all(r[3:] == ["COMBAT","CARELESS",True] for r in starts), "test assignment")
        delay = round(sent[4] - restores[0][0],3) if restores else None
        if settle or role == "after":
            check(restores and restores[0][4:] == ["COMBAT",True] and not sent[15]
                  and delay >= DELAYS.get(role,0)-.001, "transfer after return")
        mirror = [r[3] for r in rows if r[:2] == ["mirror",uid]]
        check(settle == bool(mirror), "remote observations")
        yield dict(log=log.name, panel=panel, rotation=rotation, role=role, actor=uid, since=delay,
                   path=int(bool(restores and restores[0][3])), mirror="/".join(mirror),
                   dispatch=issued[7], send=sent[7], defer=int(delayed), elapsed=round(sent[4]-issued[4],3),
                   groupAgrees=int(group == peer), previous=remote[7], wait=round(loss[4]-sent[4],3),
                   windowLost=int(loss[15]), restored=int(bool(restores)), loss=loss[7],
                   gain=gain[7], early=early[7], settled=settled[7], later=later[7], back=back[7], end=final[7],
                   groupHC=later[9], groupEnd=final[9], cmdHC=later[10], cmdEnd=final[10],
                   autoHC=int(later[11]), targetHC=int(all(later[12:14])), movingHC=int(later[14]),
                   targetBack=int(all(back[12:14])), speedBack=back[17], speedEnd=final[17],
                   autoEnd=int(final[11]), targetEnd=int(all(final[12:14])), movingEnd=int(final[14]))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", nargs="+", type=Path)
    trials = [r for log in parser.parse_args().logs for r in capture(log)]
    check(len({(r["panel"],r["rotation"],r["role"]) for r in trials}) == len(trials), "duplicate handoff")
    writer = csv.DictWriter(sys.stdout, fieldnames=list(trials[0]))
    writer.writeheader()
    writer.writerows(trials)
