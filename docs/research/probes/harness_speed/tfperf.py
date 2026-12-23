"""Summarise BTF_PERF frame telemetry of teamfight A/B runs: per build, fps mean and frame-time percentiles.

usage: python3 -I tfperf.py RUN_DIR...
"""
import ast
import json
import re
import statistics as st
import sys
from pathlib import Path

RE = re.compile(r'\[BTF_PERF\] (\[.*\])"\s*$')
FIELDS = ["mode", "sim", "wall", "simWall", "fpsMean", "fpsMin", "ftP50", "ftP95", "ftP99", "ftMax", "frames"]
EDGES = [5, 10, 15, 20, 25, 30, 34, 38, 42, 50, 65, 85, 110, 150, 250, 500, 1000]


def records(run: Path):
    for log in sorted(run.glob("*-s*.log")):
        label = log.name.split("-s")[0]
        for line in log.read_text(errors="replace").splitlines():
            if "[BTF_PERF]" not in line:
                continue
            body = line[line.index("[BTF_PERF]") + len("[BTF_PERF] "):].rstrip().rstrip('"').replace('""', '"')
            try:
                values = ast.literal_eval(body)
            except (ValueError, SyntaxError):
                continue
            rec = dict(zip(FIELDS, values))
            rec["hist"] = values[-1] if isinstance(values[-1], list) else []
            rec["log"] = log.name
            rec["label"] = label
            yield rec


def share_over(hist, edge_ms):
    """Share of frames slower than edge_ms (bins are counts of frames at or below each edge)."""
    total = sum(hist)
    if not total:
        return 0.0
    over = sum(c for e, c in zip(EDGES + [10**9], hist) if e > edge_ms)
    return over / total


def main():
    for arg in sys.argv[1:]:
        run = Path(arg)
        recs = list(records(run))
        meta = {}
        manifest = run / "manifest.json"
        if manifest.is_file():
            m = json.loads(manifest.read_text()).get("metadata", {})
            meta = {"frame": m.get("frame"), "observed": m.get("frame_observed")}
        print(f"== {run.name} {json.dumps(meta)}")
        for label in sorted({r["label"] for r in recs}):
            rs = [r for r in recs if r["label"] == label]
            def q(key):
                vals = [float(r[key]) for r in rs]
                return f"{st.median(vals):.1f} [{min(vals):.1f}-{max(vals):.1f}]"
            over17 = [share_over(r["hist"], 20) for r in rs]
            over34 = [share_over(r["hist"], 34) for r in rs]
            over50 = [share_over(r["hist"], 50) for r in rs]
            print(f"  {label}: n={len(rs)} fpsMean {q('fpsMean')} fpsMin {q('fpsMin')} p50 {q('ftP50')} "
                  f"p95 {q('ftP95')} p99 {q('ftP99')} max {q('ftMax')} simWall {q('simWall')} "
                  f">20ms {st.median(over17):.3f} [{min(over17):.3f}-{max(over17):.3f}] "
                  f">34ms {st.median(over34):.3f} >50ms {st.median(over50):.4f} [{min(over50):.4f}-{max(over50):.4f}]")


if __name__ == "__main__":
    main()
