#!/usr/bin/env python3
"""Inspect bCombat A/B run directories offline, using only the standard library."""

from __future__ import annotations

import argparse
import json
import os
import tempfile
from pathlib import Path

from benchmark_analysis.analysis import analyse
from benchmark_analysis.artifacts import load_inputs, orient
from benchmark_analysis.manifest import INPUTS, MANIFEST
from benchmark_analysis.report import markdown, overview


def parser() -> argparse.ArgumentParser:
    cli = argparse.ArgumentParser(
        description=__doc__,
        epilog="Use the IDs shown in the report header, typically seven hex digits. "
               "Run health controls inclusion. Analysis is descriptive and never judges gameplay.",
        allow_abbrev=False,
    )
    cli.add_argument("runs", type=Path, nargs="+", metavar="RUN",
                     help="original run directory with rows.csv, report.md, plan.json and manifest.json (when issued)")
    cli.add_argument("--noise", type=Path, action="append", default=[], metavar="RUN",
                     help="same-build A/A reference for the baseline (repeatable)")
    cli.add_argument("--baseline", metavar="ID", help="common baseline (default: common build or first base)")
    cli.add_argument("--candidate", metavar="ID", action="append", default=[],
                     help="require these candidate IDs exactly (repeat once per candidate)")
    cli.add_argument("--identify", metavar="RUN:SIDE=ID", action="append", default=[],
                     help="assign a verified identity to one directory name and base/head side (repeatable)")
    for name in ("benchmark", "scenario", "metric"):
        cli.add_argument("--" + name, action="append", default=[], metavar="TEXT",
                         help=f"case-insensitive {name} substrings (comma-separated or repeated)")
    cli.add_argument("--trial", type=int, metavar="N", help="restrict to a zero-based trial ID after health checks")
    cli.add_argument("--top", type=int, default=8, metavar="N", help="review leads per candidate (default: 8)")
    cli.add_argument("--report", type=Path, metavar="FILE", help="write detailed Markdown outside the inputs")
    cli.add_argument("--json", type=Path, metavar="FILE", help="write JSON including repeat and trial evidence")
    return cli


def write(path: Path, content: str) -> None:
    """Replacing the output also protects a hard link to an input from truncation."""
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent, mode="w", encoding="utf-8", delete=False) as temp:
        try:
            temp.write(content)
            temp.close()
            os.replace(temp.name, path)
        finally:
            Path(temp.name).unlink(missing_ok=True)


def main(argv=None) -> int:
    cli = parser()
    args = cli.parse_args(argv)
    if args.top < 1 or (args.trial is not None and args.trial < 0):
        cli.error("--top must be positive and --trial must be nonnegative")
    try:
        paths = [p.resolve() for p in args.runs]
        noise = [p.resolve() for p in args.noise]
        inputs = paths + noise
        artifacts = {(p / name).resolve() for p in inputs for name in (*INPUTS, MANIFEST)}
        outputs = [p.parent.resolve() / p.name for p in (args.report, args.json) if p is not None]
        if len(set(outputs)) != len(outputs):
            cli.error("choose different files for --report and --json")
        for output in outputs:
            target = output.resolve()
            if any(output.is_relative_to(p) or target.is_relative_to(p) for p in inputs):
                cli.error(f"{output} is inside an input directory")
            if target in artifacts:
                cli.error(f"{output} would overwrite an input artifact")
            if output.exists() and not output.is_file():
                cli.error(f"{output} is not a regular output file")
        filters = {"trial": args.trial}
        for name in ("benchmark", "scenario", "metric"):
            filters[name] = [part.strip() for arg in getattr(args, name) for part in arg.split(",")]
            if "" in filters[name]:
                cli.error(f"empty --{name} filter")
        runs = load_inputs(paths, noise, args.identify)
        baseline = orient(runs, args.baseline, args.candidate)
        data = analyse(runs, baseline, filters)
        if args.report:
            write(args.report, markdown(data, args.top))
        if args.json:
            content = json.dumps(data, default=float, ensure_ascii=False, allow_nan=False, sort_keys=True, indent=2)
            write(args.json, content + "\n")
        print("\n".join(overview(data, args.top)))
    except (OSError, ValueError, OverflowError) as error:
        cli.error(str(error))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
