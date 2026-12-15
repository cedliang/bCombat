"""Retain a fresh benchmark directory, the stock review and a small execution record."""
import argparse
import datetime as dt
import hashlib
import json
from pathlib import Path
import re
import shlex
import shutil
import subprocess
import sys
import time

HERE = Path(__file__).resolve().parent


def now():
    return dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")


def output(*cmd):
    return subprocess.check_output(cmd, text=True).strip()


def sample():
    return dict(at=now(), load=Path("/proc/loadavg").read_text().split()[:3],
                cpu=Path("/proc/pressure/cpu").read_text().splitlines()[0],
                availableKB=int(re.search(r"MemAvailable:\s+(\d+)", Path("/proc/meminfo").read_text())[1]),
                workers=output("docker", "ps", "--filter", "name=bcombat-test-", "--format", "{{.Names}}").splitlines())


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--pilot", action="store_true")
    p.add_argument("--standard", action="store_true", help="pass arguments to stock ab in the current checkout")
    p.add_argument("archive", type=Path)
    p.add_argument("label")
    p.add_argument("args", nargs=argparse.REMAINDER)
    a = p.parse_args()
    if not re.fullmatch(r"[A-Za-z0-9_-]+", a.label):
        p.error("use a simple label")
    root = Path.cwd()
    if output("git", "status", "--porcelain", "-uall"):
        p.error("run on a clean checkout")
    target = a.archive.resolve()
    if (target / "PAUSE").exists():
        p.error("batch paused before the next comparison")
    for sub in ["commands", "host", "runs", "pilots", "review"]:
        (target / sub).mkdir(parents=True, exist_ok=True)
    code = ["tools/run_tests.py", "ab"] if a.standard else [str((HERE / "run.py").relative_to(root))]
    command = ["python3", "-B", "-u", *code, *a.args]
    info = dict(label=a.label, start=now(), fixture=output("git", "rev-parse", "HEAD"),
                launcher=hashlib.sha256(Path(code[0]).read_bytes()).hexdigest(),
                command=shlex.join(command), pilot=a.pilot)
    console = target / "commands" / f"{a.label}.log"
    print(info["start"], a.label, info["command"], flush=True)
    with console.open("x") as log, (target / "host" / f"{a.label}.jsonl").open("x") as stats:
        print(json.dumps(info), file=log, flush=True)
        first = sample()
        print(json.dumps(first), file=stats, flush=True)
        start = time.monotonic()
        proc = subprocess.Popen(command, stdout=log, stderr=subprocess.STDOUT)
        while True:
            try:
                info["status"] = proc.wait(timeout=8)
                break
            except subprocess.TimeoutExpired:
                print(json.dumps(sample()), file=stats, flush=True)
        info.update(finish=now(), seconds=round(time.monotonic() - start, 3))
    ids = re.findall(r"A/B run (ab1-[a-f0-9]{12}):", console.read_text())
    if len(ids) != 1:
        print(console.read_text()[-2000:])
        return 2
    run_id = info["run"] = ids[0]
    dest = target / ("pilots" if a.pilot or info["status"] else "runs") / run_id
    shutil.copytree(root / ".hemttout/test/ab" / run_id, dest)
    report = target / "review" / f"{run_id}.md"
    analyze = ["python3", "-B", "tools/analyze_benchmarks.py", dest, "--report", report]
    with console.open("a") as log:
        info["analysis"] = subprocess.run(analyze, stdout=log, stderr=subprocess.STDOUT).returncode
    with (target / "commands" / f"{a.label}.json").open("x") as rec:
        json.dump(info, rec, indent=2)
        rec.write("\n")
    print(info["finish"], run_id, info["seconds"], "s", flush=True)
    if info["status"] or info["analysis"] or "eligible · runner health ok" not in report.read_text():
        print(console.read_text()[-3000:])
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
