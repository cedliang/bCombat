"""Harness PERF line per mission: fps, fpsmin, ratiomin. python3 -I perf.py RUN_DIR [...] [--each]"""
import re, sys, statistics
from pathlib import Path
each = '--each' in sys.argv
for run in [Path(a) for a in sys.argv[1:] if not a.startswith('--')]:
    rows = []
    for log in sorted(run.glob('*-s*.log')):
        m = None
        for line in log.read_text(errors='replace').splitlines():
            if '[BCOMBAT_TEST] PERF bench_teamfight' in line:
                m = re.search(r'fps=([\d.]+) fpsmin=([\d.]+) ratiomin=([\d.]+)', line)
        if m:
            rows.append((log.stem, *map(float, m.groups())))
    if not rows:
        print(run.name, 'no PERF lines'); continue
    fps = [r[1] for r in rows]; fmin = [r[2] for r in rows]; rmin = [r[3] for r in rows]
    print(f"{run.name}: {len(rows)} missions  fps mean {statistics.fmean(fps):.1f} (min {min(fps):.1f})  "
          f"fpsmin median {statistics.median(fmin):.1f} [{min(fmin):.1f}..{max(fmin):.1f}]  ratiomin median {statistics.median(rmin):.2f} [{min(rmin):.2f}..{max(rmin):.2f}]")
    if each:
        for r in rows:
            print('   ', r)
