"""Validate and export the clock study. Use one directory per invocation of run.py."""
from collections import Counter
import csv
import hashlib
import json
from pathlib import Path
import re
import sys

from run import h, inputs


def check(test, *message):
    if not test:
        raise ValueError(message)


def records(text, name):
    return [json.loads(raw.replace('""', '"')) for raw in
            re.findall(r'\[PACE\] ' + name + r' (\[.*?\])"\s*$', text, re.M)]


def usage(log):
    sample = log.split("[PACE] boot", 1)[1].split("[PACE] end", 1)[0]
    counters = [tuple(map(float, r)) for r in re.findall(
        r"^\[USAGE\] ([\d.]+) (\d+) (\d+)$", sample, re.M)]
    if len(counters) >= 2:
        seconds = counters[-1][0] - counters[0][0]
        cpu = (counters[-1][1] - counters[0][1]) / 1e6
        yield dict(seconds=seconds, cores=cpu / seconds, maxAnonMiB=max(a[2] for a in counters) / 2**20)


def inspect(folder):
    meta = json.loads((folder / "inputs.json").read_text())
    jobs = [json.loads(line) for line in (folder / "runs.jsonl").read_text().splitlines()]
    labels = [f"{m}-{i+1}" for m in meta["modes"] for i in range(meta["repeat"])]
    check(Counter(j["label"] for j in jobs) == Counter(labels), folder)
    check(meta["fixture"] == h.artifacts.tree_digest(h.MISSION_SRC_DIR), folder, "fixture changed")
    variant = meta.get("turn_input")
    for mode in meta["modes"]:
        cfg, files = inputs(mode, meta["cases"], variant, meta.get("timeline", False))
        check(hashlib.sha256(cfg).hexdigest() == meta[mode]["cfg"], folder, mode, "config")
        check(hashlib.sha256(b"".join(files.values())).hexdigest() == meta[mode]["overlay"],
              folder, mode, "injected scripts")
    names = list(dict.fromkeys(s.split("/")[0] for s in meta["cases"]))
    fixtures = h.load_bench_scenarios([n for n in names if n.startswith("bench_")])
    cases = [s for s in fixtures if s.key in meta["cases"]]
    for job in jobs:
        mode, rep = job["label"].split("-")
        path = folder / (job["label"] + ".rpt")
        log = path.read_text()
        lines = log.splitlines(True)
        report = h.parse_rpt_log(lines, timed_out=job["timeout"])
        check(not report.script_errors and not report.timed_out and report.suite_done, path, report)
        check(Counter(map(h._extract_test_name, report.passed + report.failed)) == Counter(names), path, report)
        check(not report.skipped and job["ok"] == report.is_success(), path)
        check("VERSIONING:cba=3.20.0.261124" in log, path)
        (version, ded, owner, rate, hc, peer, begin, _), = records(log, "boot")
        (end, _, last), = records(log, "end")
        check(version[2:8] == [222, 154089, "Stable", True, "Linux", "x64"] and ded and owner == 2, path)
        check(hc == mode.endswith("h") and rate == float(mode.split("x")[0]), path)
        if hc:
            check(len(peer) == len(last) == 6 and peer[0] == last[0] > 2 and not peer[1] and not last[1]
                  and peer[5] == last[5] == 0, path, peer, last)
        if variant:
            scale = rate if variant == "scaled" else 1
            check(log.count(f'[PACE] steer multiplier {scale}"') == 1, path)
        common = dict(batch=folder.name, mode=mode, repeat=rep, steering=variant or "stock")
        if meta.get("usage"):
            for sample in usage(log):
                yield "usage", dict(common, **sample)
        times = records(log, "case")
        check([t[0] for t in times] == names, path, times)
        for name, sim, wall, server, day, n, cba, delta, calls, med, p95, peak, clipped in times:
            check(sim > 0 and wall > 0 and n == calls > 0, path, name, n, calls)
            yield "clocks", dict(
                common, case=name, passed=int(name in report.passed), sim=sim, wall=wall,
                worker=job["wall"], boot=job["boot"], frames=n, speed=sim / wall, fps=n / wall,
                framesPerSim=n / sim, server=server, day=day, cba=cba, delta=delta, step50=med,
                step95=p95, maxStep=peak, steps100=clipped,
                peerGap=(end - last[2]) - (begin - peer[2]) if hc else "")
        rows = h.parse_bench_rows(lines)
        check(not h.bench_row_problems(rows, cases), path)
        for row in rows:
            check(row["bench"] in report.passed, path)
            yield "bench", dict(common, **row)
        for key in ("retry", "timers"):
            values = records(log, key)
            check(len(values) == int("test_" + key in names), path, key)
            if values:
                yield "timers", dict(common, kind=key, values=json.dumps(values[0]))


def export(folders, dest):
    dest.mkdir(exist_ok=True, parents=True)
    data = [entry for name in folders for entry in inspect(Path(name))]
    for key in ("clocks", "bench", "timers", "usage"):
        items = [row for table, row in data if table == key]
        if not items:
            continue
        print(key, len(items))
        with (dest / (key + ".csv")).open("w", newline="") as f:
            out = csv.DictWriter(f, list(dict.fromkeys(k for row in items for k in row)))
            out.writeheader()
            out.writerows(items)


if __name__ == "__main__":
    export(sys.argv[2:], Path(sys.argv[1]))
