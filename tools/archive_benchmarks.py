#!/usr/bin/env python3
"""Validate and preserve selected A/B evidence under docs/benchmarks/ without invoking Git."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import re
import shutil
import tempfile

from benchmark_analysis.artifacts import Run, load_inputs, orient
from benchmark_analysis.manifest import INPUTS, MANIFEST, file_digest

ROOT = Path(__file__).resolve().parents[1] / "docs" / "benchmarks"


def portable_name(name: str) -> str:
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_-]*", name):
        raise ValueError(f"invalid archive name or run ID {name!r}, use letters, digits, underscores and hyphens")
    return name


def note(value: str) -> str:
    if not value.strip() or not value.isprintable():
        raise argparse.ArgumentTypeError("provide a non-empty single line")
    return value.strip()


def validate(runs: list[Run], args: argparse.Namespace) -> str:
    for run in runs:
        if not run.manifest and not args.allow_legacy:
            raise ValueError(f"{run.name} has no manifest, inspect provenance and use --allow-legacy if justified")
        if run.problems[run.fixture_problems:]:
            raise ValueError(f"{run.name} is incomplete or inconsistent: {run.problems[run.fixture_problems]}")
        if run.fixture_problems and not args.failed_reason:
            raise ValueError(f"{run.name} failed, use --failed-reason only to preserve exceptional failed evidence")
        if run.manifest and "host" in run.manifest["metadata"] and not args.allow_host_name:
            raise ValueError(f"{run.name} names the machine it ran on ({run.manifest['metadata']['host']}) and an archive is public, use "
                             "--allow-host-name if that may be read by anyone")
        if any(not (b.commit or b.mod_sha256) for b in run.builds.values()):
            raise ValueError(f"{run.name} has unknown build descriptions")
    if args.failed_reason and not any(r.fixture_problems for r in runs):
        raise ValueError("--failed-reason supplied without failed evidence")
    baseline = orient(runs, args.baseline, [])
    comparisons = [r for r in runs if r.ids[1] != baseline]
    for run in runs:
        if run.ids[1] == baseline and comparisons:
            if not any(case.trials == other.cases[key].trials for other in comparisons
                       for key, case in run.cases.items() if key in other.cases):
                raise ValueError(f"{run.name} A/A shares no scenario and trial span with the comparisons")
    return baseline


def snapshot(path: Path) -> dict:
    if path.is_symlink() or not path.is_dir():
        raise ValueError(f"{path} must be a run directory, not a symlink")
    files = {}
    for name in (*INPUTS, MANIFEST):
        source = path / name
        if name == MANIFEST and not source.exists() and not source.is_symlink():
            continue
        if source.is_symlink() or not source.is_file():
            raise ValueError(f"{source} missing or not a regular file")
        files[name] = file_digest(source)
    return files


def export(args: argparse.Namespace) -> Path:
    target = ROOT / portable_name(args.name)
    if ROOT.is_symlink() or ROOT.parent.is_symlink():
        raise ValueError("archive root must not be a symlink")
    if target.exists() or target.is_symlink():
        raise ValueError(f"{target} already exists, choose a new name")
    paths = args.runs + args.noise
    originals = {}
    names = set()
    for path in paths:
        name = portable_name(path.name)
        if name.casefold() in names:
            raise ValueError(f"duplicate run ID {name}")
        names.add(name.casefold())
        if ROOT.is_relative_to(path.resolve()):
            raise ValueError("archive root inside input")
        originals[name] = snapshot(path)
    runs = load_inputs(args.runs, args.noise, [])
    baseline = validate(runs, args)
    index = {
        "version": 1, "purpose": args.purpose, "reference": args.reference,
        "baseline": baseline, "failed_reason": args.failed_reason,
        "runs": [{
            "id": r.name, "role": "A/A" if r.ids[1] == baseline else "A/B",
            "baseline_side": r.sides[0], "candidate": r.ids[1],
            "health": r.health, "excluded": bool(r.problems),
            "provenance": f"manifest v{r.manifest['version']}" if r.manifest else "legacy, rounded cross-check only",
            "sha256": originals[r.name],
        } for r in runs],
    }

    ROOT.mkdir(parents=True, exist_ok=True)
    staging = Path(tempfile.mkdtemp(prefix=".staging-", dir=ROOT))
    try:
        for path in paths:
            destination = staging / path.name
            destination.mkdir()
            for name in originals[path.name]:
                shutil.copyfile(path / name, destination / name)
            if snapshot(destination) != originals[path.name] or snapshot(path) != originals[path.name]:
                raise ValueError(f"{path.name} changed while archiving")
        copies = [staging / path.name for path in paths]
        count = len(args.runs)
        validate(load_inputs(copies[:count], copies[count:], []), args)
        (staging / "index.json").write_text(json.dumps(index, sort_keys=True, indent=2) + "\n", encoding="utf-8")
        if target.exists() or target.is_symlink():
            raise ValueError(f"{target} already exists")
        staging.rename(target)
    finally:
        if staging.exists():
            shutil.rmtree(staging)
    return target


def main(argv=None) -> int:
    cli = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    cli.add_argument("name", help="new collection name under docs/benchmarks/")
    cli.add_argument("runs", nargs="+", type=Path, metavar="RUN", help="selected original run directories")
    cli.add_argument("--noise", action="append", type=Path, default=[], metavar="RUN",
                     help="related same-baseline A/A run (repeatable)")
    cli.add_argument("--baseline", metavar="ID", help="common baseline as for analyze_benchmarks.py")
    cli.add_argument("--purpose", required=True, type=note, help="why preserve this evidence")
    cli.add_argument("--reference", required=True, type=note, help="decision link, release or revision")
    cli.add_argument("--failed-reason", type=note, help="justify retaining complete, excluded fixture failures")
    cli.add_argument("--allow-host-name", action="store_true", help="accept runs of `ab --on`, whose files name that machine")
    cli.add_argument("--allow-legacy", action="store_true", help="accept weaker original three-file evidence")
    try:
        target = export(cli.parse_args(argv))
        print(f"Archived selected inputs at {target}. Review index.json and originals before committing.")
    except (ValueError, OSError, OverflowError) as error:
        cli.error(str(error))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
