#!/usr/bin/env python3
"""Reads the [CHD] lines of held.sqf from an A/B run or logs: python3 held.py <run directory or log> [...]"""
import json
import re
import statistics as st
import sys
from collections import Counter, defaultdict
from pathlib import Path

HEAD = "clock uid why way past more unled secs asks found sent seated seats turns fired end time".split()


def rows(paths):
    for path in paths:
        for log in sorted(Path(path).glob("*.log")) if Path(path).is_dir() else [Path(path)]:
            scene = ""
            for line in log.open(errors="replace"):
                m = re.search(r'\["DEF",\d+,\d+,\d+,"([^"]+)"', line)
                if m:
                    scene = m.group(1)
                m = re.search(r"\[CHD\] (\[.*\])\s*$", line)
                # Lines of a mission's first moments, and of the settings variants of a scene, are left out.
                if m and re.search("24v24_[we]$", scene):
                    yield {**dict(zip(HEAD, json.loads(m.group(1)))), "fight": (log.name, scene)}


def mid(values):
    return f"{st.median(values):.1f}" if values else "-"


def line(name, g):
    found, sent, seated = ([r for r in g if r[k] >= 0] for k in ("found", "sent", "seated"))
    print(f"  {name:44s} {len(g):5d} holds, {mid([r['secs'] for r in g]):>5s} s | corner found {len(found):4d} ({100 * len(found) / max(1, len(g)):3.0f}%) | sent {len(sent):4d} "
          f"after {mid([r['sent'] for r in sent]):>4s} s | seated {len(seated):4d} after {mid([r['seated'] for r in seated]):>4s} s | turns {sum(r['turns'] for r in g):4d}, with a round {sum(r['fired'] for r in g):4d}")


def main():
    data = list(rows(sys.argv[1:]))
    print(f"{len(data)} holds in {len({r['fight'] for r in data})} fights")
    line("all", data)
    runs = [r for r in data if r["why"] in ("incoming fire", "hit")]
    line("after a run to cover", runs)
    for way in ("dash", "walk"):
        line(f"  by a {way}", [r for r in runs if r["way"] == way])
    line("  the walk's goal past the spot", [r for r in runs if r["way"] == "walk" and r["past"]])
    line("  one stride more", [r for r in runs if r["more"]])
    line("begun without a leader", [r for r in data if r["unled"]])
    print("\nlast word of the routine in holds begun without a leader:", Counter(r["end"] for r in data if r["unled"]).most_common(6))
    print("last word where a corner was found and he was never sent:", Counter(r["end"] for r in data if r["found"] >= 0 and r["sent"] < 0).most_common(10))
    print("\nseconds by [without a leader now, seated, told to lie down]: stand, crouch, prone")
    total = defaultdict(Counter)
    for r in data:
        for unled, seated, stance, down, secs in r["time"]:
            total[(unled, seated, down)][stance] += secs
    for key, c in sorted(total.items()):
        full = sum(c.values())
        print("  ", key, f"{full:7.0f} s:", ", ".join(f"{100 * c[s] / full:.0f}%" for s in ("STAND", "CROUCH", "PRONE")))
    seated = [r for r in data if r["seated"] >= 0]
    laid = [r for r in seated if any(s and stance == "PRONE" for _, s, stance, _, _ in r["time"])]
    told = [r for r in seated if any(s and down for _, s, _, down, _ in r["time"])]
    print(f"\nof {len(seated)} seated men {len(told)} were told to lie down while seated, {len(laid)} were prone at some moment from being sent on, for {sum(t[4] for r in laid for t in r['time'] if t[1] and t[2] == 'PRONE'):.1f} s in all "
          f"(of {sum(t[4] for r in seated for t in r['time'] if t[1]):.0f} s)")
    back = [r for r in seated if any(not s and stance == "PRONE" for _, s, stance, _, _ in r["time"])]
    print(f"prone at some moment of the hold outside the routine's hands: {len(back)} of them")


main()
