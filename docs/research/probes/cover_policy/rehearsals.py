"""Rebuild the exact supplemental missions from their logged revisions, without starting a server."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory

from audit import check, HERE
from run import PINS, ROOT

PROGRAMS = ("hops.py", "membership.py", "observe.py", "transfer.py")
METADATA = re.compile(r'^\{"build": .+?\}$', re.M)


def receipts(archive):
    for path in sorted((archive / "checks").glob("*/*.log")):
        lines = path.read_text()
        found = METADATA.findall(lines)
        if not found:
            continue
        check(len(found) == 1, path, "ambiguous mission")
        info = json.loads(found[0])
        check(PINS[info["build"]] == info["revision"], path, "gameplay revision")
        sha = re.search(r"^\+ git rev-parse HEAD\n([a-f0-9]{40})$", lines, re.M)
        check(sha, path, "missing research checkout")
        revision = sha[1]
        subprocess.run(["git", "merge-base", "--is-ancestor", revision, "HEAD"], cwd=ROOT, check=True)
        for digest, name in re.findall(r"^([a-f0-9]{64})  (docs/research/probes/cover_policy/\S+)$", lines, re.M):
            content = subprocess.check_output(["git", "show", revision + ":" + name], cwd=ROOT)
            check(hashlib.sha256(content).hexdigest() == digest, path, name, "launcher digest")
        # Only the fixed preparation commands below can run. Do not
        # execute command lines from the archive or replay the servers.
        program, = [p for p in PROGRAMS if f"/{p} " in lines]
        args = [HERE.relative_to(ROOT) / program, "--prepare"]
        if program in ("hops.py", "transfer.py"):
            args.append(info["build"])
        elif program == "observe.py":
            args.extend(["--rehearse", info["build"]])
            if info.get("town"):
                args.append("--town")
        for opt in ("holder", "fps"):
            if opt in info:
                args.extend(["--" + opt, str(info[opt])])
        yield path, revision, args, info


def verify(archive):
    snapshots = {}
    checked = 0
    with TemporaryDirectory() as tmp:
        work = Path(tmp) / "research"
        subprocess.run(["git", "clone", "-q", "--shared", "--no-checkout", ROOT, work], check=True)
        for path, revision, args, info in receipts(archive):
            key = revision, tuple(args)
            if key not in snapshots:
                subprocess.run(["git", "checkout", "-q", "--detach", revision], cwd=work, check=True)
                log = subprocess.check_output([sys.executable, "-B", *args], cwd=work, text=True)
                result, = METADATA.findall(log)
                snapshots[key] = json.loads(result)
            check(snapshots[key] == info, path, "different addon, configuration or mission", snapshots[key], info)
            checked += 1
            print(path.parent.name, path.stem, revision[:9], info["mission"][:12], flush=True)
    check(checked, archive, "no supplemental missions")
    print(checked, "receipts verified using", len(snapshots), "independent preparations")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("archive", type=Path)
    verify(p.parse_args().archive)
