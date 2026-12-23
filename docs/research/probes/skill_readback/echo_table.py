"""Table of skill_echo rows from RPT logs: python3 -I echo_table.py LOG [LOG ...]"""
import ast, re, sys

for path in sys.argv[1:]:
    rows = {}
    for line in open(path, errors="replace"):
        m = re.search(r"INFO echo (server|client) (\[.*\])", line)
        if not m:
            m2 = re.search(r"INFO echo (server|client) fps=(\S+)", line)
            if m2:
                print(f"{path}: {m2[1]} at {m2[2]} fps")
            continue
        name, writer, off, reader, skill, hist = ast.literal_eval(m[2])
        rows.setdefault((m[1], name, writer, skill, reader), {})[int(off)] = hist
    for key, by in sorted(rows.items()):
        cells = [" ".join(f"{lab}:{n}" for lab, n in by.get(o, [])) for o in range(0, 7)]
        print(" | ".join(key), "||", " | ".join(cells))
