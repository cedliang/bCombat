"""Which bCombat paths did a benchmark's soldiers enter, with the detail distance at its default and switched off?

    python3 -I paths_table.py DEFAULT_RUN FULL_DETAIL_RUN

Reads the [BSP] lines paths.sqf wrote (running totals, so the last line of a kind holds). Cells are calls (soldiers) summed
over the base and head workers of a run, and for functions whose answer matters the count of each answer.
"""
import ast
import re
import sys
from pathlib import Path

LINE = re.compile(r'\[BSP\] (\S+)/(\S*) (\S+) calls=(\d+) soldiers=(\d+) results=(.*?)"?\s*$')


def load(run):
    out = {}
    for log in sorted(run.glob('*-s*.log')):
        last = {}
        for line in log.read_text(errors='replace').splitlines():
            m = LINE.search(line)
            if m and m[2]:
                last[m[1] + '/' + m[2], m[3]] = (int(m[4]), int(m[5]), dict(ast.literal_eval(m[6]) if m[6] else []))
        for key, (calls, soldiers, results) in last.items():
            c, s, r = out.get(key, (0, 0, {}))
            out[key] = (c + calls, s + soldiers, {k: r.get(k, 0) + results.get(k, 0) for k in {*r, *results}})
    return out


def cell(v):
    if v is None:
        return '0'
    calls, soldiers, results = v
    text = f'{calls} ({soldiers})' if calls else f'({soldiers})'
    return text + (' ' + ', '.join(f'{k.strip(chr(34)) or "may search"}: {n}' for k, n in sorted(results.items())) if results else '')


a, b = (load(Path(p)) for p in sys.argv[1:3])
scenes = sorted({k[0] for k in {**a, **b}})
for scene in scenes:
    print(f'\n### {scene}\n\n| Function | Default detail distance | Off (-1) |\n| --- | --- | --- |')
    for name in sorted({k[1] for k in {**a, **b} if k[0] == scene}):
        print(f"| {name.removeprefix('bcombat_fnc_')} | {cell(a.get((scene, name)))} | {cell(b.get((scene, name)))} |")
