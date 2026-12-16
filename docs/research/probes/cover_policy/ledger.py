"""Match named commands, launcher commits, mounted bytes, worker scheduling and exclusions."""
import argparse
from functools import lru_cache
import hashlib
import json
from pathlib import Path
import re
import shlex
import subprocess

from audit import check, HERE, runner
from read import dump
import run


@lru_cache(None)
def digest(source):
    return hashlib.sha256(subprocess.check_output(["git", "show", source], cwd=run.ROOT)).hexdigest()


def commands(d):
    records = json.loads((d / "prior/records.json").read_text())
    for file in sorted((d / "commands").glob("*.json")):
        info = json.loads(file.read_text())
        run_id = info["run"]
        check(run_id not in records and info["label"] == file.stem, run_id, file)
        binary = shlex.split(info["command"])[3]
        check(digest(f"{info['fixture']}:{binary}") == info["launcher"], run_id, "launcher")
        check(run_id in file.with_suffix(".log").read_text(), run_id, "console")
        records[run_id] = info
    return records


def scheduling(path, run_id):
    samples = [json.loads(line) for line in path.read_text().splitlines()]
    foreign = {name for s in samples for name in s["workers"] if run_id not in name}
    return dict(samples=len(samples), peakWorkers=max(len(s["workers"]) for s in samples),
                minAvailableGiB=round(min(s["availableKB"] for s in samples) / (1024 ** 2), 2),
                peakCpuPressure10=max(float(re.search(r"avg10=([0-9.]+)", s["cpu"])[1]) for s in samples),
                otherWorkers=" ".join(sorted(foreign)))


def ledger(d):
    records = commands(d)
    builds = {sha: label for label, sha in run.PINS.items()}
    pins = json.loads((HERE / "pins.json").read_text())
    for area in ("prior/runs", "launch", "runs", "pilots", "calibration"):
        for path in sorted((d / area).glob("ab1-*")):
            raw = runner.artifacts.read_manifest(path)["metadata"]
            key = path.name
            if key == "ab1-582f4897f6af":
                info = dict(label="wait_pilot", command=(d / "commands/wait_pilot.log").read_text().splitlines()[0])
            elif area == "launch":
                info = dict(label="launch_" + key, command="Original launch bundle only")
            else:
                info = records.pop(key)
                check(info["fixture"] == raw["checkout"]["revision"], key, "fixture")
            mission = raw["mission_sha256"]
            label = info["label"]
            spec = pins["missions"].get(mission, {})
            ref = dict(run=key, label=label, area=area, fixture=raw["checkout"]["revision"],
                       panel=spec.get("panel", "earlier"), mission=mission, config=raw["server_cfg_sha256"],
                       repeat=raw["options"]["repeat"], assignments=len(raw["worker_pbos"]),
                       jobs=raw["options"]["jobs"], start=info.get("start", ""),
                       finish=info.get("finish", ""), elapsed=info.get("seconds", ""),
                       status=info.get("status", ""), analysis=info.get("analysis", ""),
                       scenarios=", ".join(raw["scenarios"]), command=info["command"])
            if area in ("runs", "prior/runs"):
                check(spec and not raw["checkout"]["dirty"] and not info.get("status") and not info.get("analysis"),
                      path, "measurement")
            if "seconds" in info:
                ref.update(scheduling(d / "host" / (label + ".jsonl"), key))
            for side, b in raw["builds"].items():
                arm = builds.get(b["revision"], b["revision"][:8])
                if area in ("runs", "prior/runs"):
                    check([b["mod_sha256"], b["pbo_sha256"]] == pins["builds"][arm], key, side)
                ref[side] = arm
                ref[side + "Source"] = b["revision"]
                ref[side + "Mod"] = b["mod_sha256"]
                ref[side + "PBO"] = b["pbo_sha256"]
            yield ref
    check(not records, "command without comparison", list(records))


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("archive", type=Path)
    p.add_argument("tables", type=Path)
    a = p.parse_args()
    rows = list(ledger(a.archive))
    dump(a.tables / "ledger.csv", rows)
    print(len(rows), "original comparison directories")
