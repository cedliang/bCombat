#!/usr/bin/env python3
"""Reads the [CMT] lines of test_probe_meeting.sqf: python3 meeting.py <log> [...]"""
import json
import re
import statistics as st
import sys
from collections import Counter

FIELDS = ("given cover arm way done kind side start hold at later spot on asks found anchor barred go seated out far most open shown after "
          "last result").split()


def rows(paths):
    for path in paths:
        for line in open(path, errors="replace"):
            m = re.search(r"\[CMT\] (\[.*\])\s*$", line)
            if m:
                yield dict(zip(FIELDS, json.loads(m.group(1))))


def mid(values):
    values = sorted(values)
    if not values:
        return "-"
    return f"{st.median(values):.2f} ({values[len(values) // 10]:.2f} to {values[-1 - len(values) // 10]:.2f})"


def table(near):
    for done in ("walk", "dash"):
        for arm in (1, 0):
            g = [r for r in near if r["done"] == done and r["arm"] == arm]
            if not g:
                continue
            later = [r for r in g if r["later"]]
            found = [r for r in g if r["found"] >= 0]
            sent = [r for r in g if r["go"] >= 0]
            seat = [r for r in g if r["seated"] >= 0]
            print(f"\n  {done}, parts {'on' if arm else 'off'}: {len(g)} holds; goal past the spot or a stride more {sum(bool(r['on']) for r in g)}")
            for name, i in (("inside the edge", 0), ("behind the face", 1)):
                print(f"    metres {name}, at the hold", mid([r["at"][i] for r in g]), " a second later", mid([r["later"][i] for r in later]))
            print("    something of him seen at the hold", sum(r["at"][2] > 0 for r in g), ", a second later", sum(r["later"][2] > 0 for r in later),
                  "; shoulders hidden", sum(r["at"][3] for r in g), "->", sum(r["later"][3] for r in later))
            print(f"    corner found {len(found)}, s after the hold", mid([r["found"] for r in found]))
            print(f"    sent {len(sent)}, s", mid([r["go"] for r in sent]), " metres to go", mid([r["far"] for r in sent]))
            print(f"    seated {len(seat)}, s", mid([r["seated"] for r in seat]), " s from being sent", mid([r["seated"] - r["go"] for r in seat]))
            print(f"    came out {sum(r['out'] >= 0 for r in g)}, s", mid([r["out"] for r in g if r["out"] >= 0]))
            view = [r for r in sent if r["later"] and r["later"][2] == 0 and r["most"] > 0]
            print(f"    hidden at first and seen on the way to the seat {len(view)}, s", mid([r["open"] for r in view]), ", share of him", mid([r["most"] for r in view]))
            print("    seen at first and hidden when seated", sum(r["later"][2] > 0 and r["shown"] == 0 for r in seat if r["later"]),
                  "; seen when seated", sum(r["shown"] > 0 for r in seat), "; seen while seated within 10 s", sum(r["after"] > 0 for r in seat))
            print("    what kept him from going", Counter(w for r in g for w in r["barred"]).most_common())
            print("    never sent, last state and end", Counter((r["last"], r["result"]) for r in g if r["go"] < 0).most_common())


def main():
    lanes = list(rows(sys.argv[1:]))
    for given, text in ((0, "He chooses his cover under fire"), (1, "He is sent to a spot 0.35 to 0.95 m inside the edge, no fire")):
        g = [r for r in lanes if r["given"] == given]
        held = [r for r in g if r["hold"] >= 0 and r["cover"]]
        # A neighbour's enemy, the far side of the house and the lane's own walls do not count.
        near = [r for r in held if r["cover"][2] and -2 <= r["at"][0] <= 4 and 0 < r["at"][1] <= 4]
        runs = [r for r in near if r["cover"][0] == "incoming fire" and (not given or r["hold"] < 10)]
        print(f"\n{text}: {len(g)} lanes, {len(held)} held, {len(near)} at the corner, {len(runs)} of them from a run to cover")
        table(runs)
        rest = [r for r in near if r["cover"][0] == "halt"]
        print(f"\n  halts at the corner {len(rest)}: seen at the hold {sum(r['at'][2] > 0 for r in rest)}, sent {sum(r['go'] >= 0 for r in rest)}, seated",
              sum(r["seated"] >= 0 for r in rest), "after s", mid([r["seated"] for r in rest if r["seated"] >= 0]), "; hidden when seated", sum(r["shown"] == 0 for r in rest if r["seated"] >= 0))


main()
