"""Import only the unchanged release, development and same-build comparisons."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil

import run
from audit import check


def retain(source, target):
    digests = {}
    for line in (source / "SHA256SUMS").read_text().splitlines():
        sha, name = line.split("  ", 1)
        check(hashlib.sha256((source / name).read_bytes()).hexdigest() == sha, name)
        digests[name] = sha
    check(len(digests) == 501, "unexpected return archive")
    data = json.loads((source / "manifest.json").read_text())
    check(data["revision"] == run.STUDY, data["revision"])
    records = {}
    for line in (source / "README.md").read_text().splitlines():
        match = re.match(r"\| \[(\w+)\].*?runs/(ab1-[0-9a-f]{12})/manifest.json.*?`(python3 .+?)`", line)
        if not match:
            continue
        label, run_id, command = match.groups()
        path = source / "runs" / run_id
        m = run.runner.artifacts.read_manifest(path)["metadata"]
        if m["mission_sha256"] != run.RETURN or any(
                b["revision"] not in {run.PINS["A"], run.PINS["B"]} for b in m["builds"].values()):
            continue
        records[run_id] = dict(label="prior_" + label, run=run_id, command=command, fixture=m["checkout"]["revision"])
        for file in [source / "console" / (label + ".log"), source / "review" / (run_id + ".md"), *path.iterdir()]:
            name = file.relative_to(source)
            check(name.as_posix() in digests, name)
            (target / name).parent.mkdir(exist_ok=True, parents=True)
            with (target / name).open("xb") as output:
                output.write(file.read_bytes())
    check(len(records) == 6, "expected four release comparisons and two controls")
    shutil.copyfile(source / "SHA256SUMS", target / "return.sha256")
    with (target / "records.json").open("x") as fp:
        json.dump(records, fp, indent=2, sort_keys=True)
        fp.write("\n")
    print("Verified", len(digests), "return files. Retained", len(records), "original comparisons.")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("source", type=Path)
    p.add_argument("target", type=Path)
    a = p.parse_args()
    retain(a.source, a.target)
