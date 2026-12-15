"""Create reviewable diffs and verify each result in a new export without touching a worktree."""
import argparse
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from audit import check, runner
from rebuild import export
from run import ROOT, PINS


def create(dest, base, candidate):
    source, target = PINS[base], PINS[candidate]
    diff = subprocess.check_output(["git", "diff", "--no-ext-diff", "--no-textconv", "--no-renames",
                                    "--binary", source, target, "--"], cwd=ROOT)
    check(diff, source, target, "empty comparison")
    patch = dest / f"{base}-to-{candidate}.patch"
    with TemporaryDirectory() as tmp:
        before, after = Path(tmp) / "old", Path(tmp) / "new"
        export(source, before)
        export(target, after)
        subprocess.run(["git", "apply", "--whitespace=error", "-"], cwd=before, input=diff, check=True)
        digest = runner.artifacts.tree_digest(after)
        check(runner.artifacts.tree_digest(before) == digest, candidate, "different source after patch")
    with patch.open("xb") as f:
        f.write(diff)
    return dict(file=patch.name, sha256=runner.artifacts.file_digest(patch), base=base, fromCommit=source,
                result=candidate, toCommit=target, verifiedSource=digest)


if __name__ == "__main__":
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("output", type=Path)
    args.add_argument("--compare", nargs=2, action="append", choices=list(PINS), required=True)
    opts = args.parse_args()
    opts.output.mkdir(parents=True)
    records = [create(opts.output, base, head) for base, head in opts.compare]
    (opts.output / "index.json").write_text(json.dumps(records, indent=2) + "\n")
    for record in records:
        print(record["file"], record["sha256"])
