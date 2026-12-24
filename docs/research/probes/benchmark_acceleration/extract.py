"""Validate local bundles, cross-check raw logs and export one record per attempted mission."""
import argparse
import csv
from datetime import datetime
import json
import re
from pathlib import Path
from statistics import mean
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(HERE.parent / "larger_fights_baseline"))
import benchmark_clock
from benchmark_analysis import artifacts, manifest
import harness_scheduler
import run_tests
import teamfight_analysis
import who_stands
from collect import commands, MODES


def workers_then(host, accelerated, client):
    """Missions a mode could have run at once by the admission rule the experiment ran under: the memory free at the
    block's reservation, a logical CPU per process at twice the speed, a client charged as a second process."""
    processes = min(host.automatic, host.cpus) if accelerated else host.automatic
    return max(1, processes // (1 + int(client)))


def extract(step, index, runs):
    expected = dict(commands(step))
    assert json.loads((index / "commands.json").read_text()) == expected
    capacity = [json.loads(line) for line in (index / "capacity.jsonl").read_text().splitlines()]
    assert len(capacity) == (1 if step == 1 else 10)
    blocks = {}
    seen = set()
    for key, args in expected.items():
        mode, arm = key[0], key[1:]
        path = runs / (index / key).read_text().strip()
        assert path not in seen
        seen.add(path)
        out = index / (key + "-review.md")
        subprocess.run([sys.executable, ROOT / "tools/analyze_benchmarks.py", path, "--report", out],
                       check=True, stdout=subprocess.DEVNULL)
        run = artifacts.load_run(path)
        assert not set(run.problems) - {"no mission pair met the clock requirements"}, run.problems
        meta = run.manifest["metadata"]
        clock = meta["clock"]
        scale, fps = MODES[mode]
        client = mode in "CE"
        assert (clock["time_scale"], clock["server_fps"], clock["idle_client"]) == (scale, fps, client)
        assert not meta["forced_settings"]
        for side in ("base", "head"):
            assert meta["builds"][side]["revision"].startswith(args[args.index("--" + side) + 1])
        schedule = json.loads((path / "schedule.json").read_text())
        assert schedule["run_id"] == path.name and schedule["fresh_missions"]
        launches = {(l["build"], l["pair_index"]): l for l in schedule["launches"]}
        assert len(launches) == len(capacity) * 2
        if step == 3:
            result = teamfight_analysis.analyze_runs([path])
            (index / (key + "-fight.md")).write_text(teamfight_analysis.render_markdown(result))
            fights = {m["label"]: m for m in teamfight_analysis.load_ab_run(path)["missions"]}
        for item in clock["missions"]:
            side, pair = item["side"], item["pair"]
            launch = launches[side, pair]
            wave = (launch["launch_index"] + 1) // 2
            cap = capacity[wave-1]
            assert cap["wave"] == wave and cap["processes"] <= cap["cpus"]
            label = launch["label"]
            log = path / (label + ".log")
            lines = log.read_text().splitlines()
            assert run_tests.parse_rpt_log(lines).is_success()
            census, measurements, errors = benchmark_clock.parse(lines)
            assert not errors and census == clock["census"][side]
            obs, = item["scenarios"]
            assert all(obs[k] == v for k, v in measurements[0].items()) and len(measurements) == 1
            assert bool(item["reasons"]) == bool(manifest.clock_reasons(clock, obs))
            scene = obs["benchmark"] + "/" + obs["scenario"]
            assert launch["scenarios"] == [scene]
            rows = run_tests.parse_bench_rows(lines)
            assert len(rows) == meta["scenarios"][scene]["trials"]
            historical = checksum = routes = reasons = ""
            if step == 1:
                assert rows[0]["walks"] == "120"
                checksum = rows[0]["checksum"]
                value = int(rows[0]["unanswered"])
                course, = re.findall(r"dense walks=120 route=(\d+) reason=(\d+) no answer=(\d+)", "\n".join(lines))
                routes, reasons, missing = map(int, course)
                assert value == missing and routes + reasons + value == 120
            elif step == 2:
                assert len(rows) == 2 and all(r["made"] != "na" for r in rows)
                value = mean(float(r["made"]) for r in rows)
            else:
                fight = fights[label]
                assert fight["status"] in {"ok", "clock_excluded", "partner_excluded"}
                value = float(fight["row"]["aSustStp"])
                assert value == float(rows[0]["aSustStp"])
                historical = who_stands.part(who_stands.mission(log, 20, 90)["c"], "all", "sustained")
            start = datetime.fromisoformat(launch["started_utc"]).timestamp()
            end = datetime.fromisoformat(launch["finished_utc"]).timestamp()
            blocks.setdefault(wave, []).append((pair, scene, start, end, launch["boot_seconds"]))
            host = harness_scheduler.Capacity(cap["cpus"], cap["total"], cap["available"])
            workers = workers_then(host, scale == 2, client)
            yield dict(step=step, mode=mode, arm=arm, wave=wave, run=path.name, side=side, pair=pair,
                       revision=meta["builds"][side]["revision"][:12],
                       pbo=meta["builds"][side]["pbo_sha256"][:12],
                       census=manifest.digest(census)[:12], scenario=obs["scenario"], checksum=checksum,
                       routes=routes, explicit_reasons=reasons,
                       value=value, after20=historical, reason=" / ".join(item["reasons"]),
                       **{k: obs[k] for k in benchmark_clock.FIELDS[2:]},
                       start_utc=launch["started_utc"], boot_s=launch["boot_seconds"],
                       wall_s=launch["wall_elapsed_s"], cpu_s=launch["cpu_s"], peak_bytes=launch["peak_bytes"],
                       available_bytes=cap["available"], workers=workers)
    for block in blocks.values():
        assert len(block) == 2 * len(expected)
        assert len({(p, s) for p, s, *_ in block}) == 1
        assert max(start + boot for _, _, start, _, boot in block) < min(end for _, _, _, end, _ in block)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("indexes", nargs="+", type=Path, help="step 1, then step 2 and 3 in order")
    parser.add_argument("--runs", type=Path, default=ROOT / ".hemttout/test/ab")
    args = parser.parse_args()
    data = [row for i, index in enumerate(args.indexes, 1) for row in extract(i, index, args.runs)]
    with args.out.open("w", newline="") as f:
        writer = csv.DictWriter(f, list(data[0]), lineterminator="\n")
        writer.writeheader()
        writer.writerows(data)


if __name__ == "__main__":
    main()
