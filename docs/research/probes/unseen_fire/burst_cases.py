"""Writes the parameters of the burst lanes: python3 burst_cases.py SEED > burst.json

Every scene appears in every wave's mix in random order, so the commands are compared on the same server at the same time.
"""
import json
import random
import sys

random.seed(int(sys.argv[1]) if len(sys.argv) > 1 else 1)
lanes = []


def add(n, **kv):
    lanes.extend([[k, v] for k, v in kv.items()] for _ in range(n))


for rng in (60, 120, 200):
    for screen in ("reeds", "low", "wall"):
        for age in (1, 4):
            for cmd in ("none", "burst", "task"):
                add(3, cmd=cmd, screen=screen, rng=rng, age=age)
        add(2, cmd="dsfPos", screen=screen, rng=rng, age=4)
    for cmd in ("none", "burst", "task"):
        add(4, cmd=cmd, screen="open", rng=rng, age=1)
for screen in ("reeds", "low", "open"):
    for cmd in ("none", "burst"):
        add(4, cmd=cmd, screen=screen, rng=120, age=1, cls="B_soldier_AR_F")
for screen in ("reeds", "wall"):
    for known in (True, False):
        add(6, cmd="pass", screen=screen, rng=120, age=4, known=known, sure=True)
add(6, cmd="pass", screen="open", rng=120, age=1, sure=True)
random.shuffle(lanes)
waves = [lanes[i:i + 30] for i in range(0, len(lanes), 30)]
print(json.dumps([waves, [["end", 14], ["back", -1], ["ivt", 14]]]))
