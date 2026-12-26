"""Validate original benchmark inputs and resolve build identities without loading the harness."""

from __future__ import annotations

import csv
import hashlib
import json
import math
import re
from dataclasses import dataclass, field
from decimal import Decimal
from pathlib import Path

from .manifest import (
    SIDES, accelerated, chained, check_clocks, clock_lines, describe_forced, describe_missions,
    excluded_pairs, forced_settings, frame_settings, read_manifest, run_host, side_setup,
)
from .tables import comparison_cells

KEYS = {"build", "bench", "scenario", "rep", "trial"}
HEALTHY = "- Run health: every container finished with no fixture failures and no script errors."
Scenario = tuple[str, str]


@dataclass
class Build:
    description: str
    identity: str
    commit: str | None = None
    working_tree: bool = False
    dirty: bool | None = None
    explicit: bool = False
    mod_sha256: str | None = None
    setup: str = ""  # what this side had to itself (manifest.side_setup), part of its identity


@dataclass
class Case:
    workers: dict[int, int] = field(default_factory=dict)  # repeat -> 1-based pair
    rows: dict[tuple[str, int, int], dict[str, str]] = field(default_factory=dict)
    repeats: list[int] = field(default_factory=list)
    trials: int = 0
    excluded_repeats: set[int] = field(default_factory=set)


@dataclass
class Run:
    name: str
    builds: dict[str, Build]
    health: str
    problems: list[str]
    notes: list[str] = field(default_factory=list)
    cases: dict[Scenario, Case] = field(default_factory=dict)
    reported_metrics: dict[tuple[str, str, str], list[str]] = field(default_factory=dict)
    sides: tuple[str, str] = SIDES  # original labels in analysis order
    manifest: dict | None = None
    fixture_problems: int = 0
    plan: list[list[str]] = field(default_factory=list)  # each mission's scenes in the order they ran

    @property
    def ids(self) -> tuple[str, str]:
        left, right = self.sides
        return self.builds[left].identity, self.builds[right].identity


def parse_build(description: str, name: str, side: str) -> Build:
    tree = re.fullmatch(r"working tree \(([a-fA-F0-9]{7,64})( \+ uncommitted changes)?\)", description)
    if tree:
        sha = tree[1].lower()
        return Build(description, f"tree-{sha}@{name}.{side}", sha, True, bool(tree[2]))
    git = re.fullmatch(r"`.+` \(([a-fA-F0-9]{7,64})(?: .*)?\)", description)
    if git:
        sha = git[1].lower()
        return Build(description, sha, sha)
    return Build(description, f"unknown@{name}.{side}")


def read_report(path: Path) -> tuple[Run, int | None, int | None, set[str]]:
    name = path.name
    report = path / "report.md"
    contents = report.read_text(encoding="utf-8") if report.exists() else ""
    header, *tables = contents.split("\n## ")
    builds = {}
    for side in SIDES:
        entries = re.findall(rf"^- \*\*{side}\*\*: (.+)$", header, re.M)
        if len(entries) > 1:
            raise ValueError(f"{name}/report.md: ambiguous {side} descriptions")
        builds[side] = parse_build(entries[0] if entries else "", name, side)

    run = Run(name, builds, "unknown", [])
    failed = re.search(r"^- \*\*Run problems \((\d+)\)", header, re.M)
    if failed:
        run.health = "problems"
        run.problems.extend(re.findall(r"^  - (.+)$", header[failed.end():], re.M))
        run.fixture_problems = len(run.problems)
        if not run.problems or len(run.problems) != int(failed[1]):
            run.problems.append(f"report.md lists {failed[1]} problems, details incomplete")
    elif "- **Run problems" in header:
        run.problems.append("unrecognised Run problems section in report.md")
    elif HEALTHY in header.splitlines():
        run.health = "ok"
    else:
        run.problems.append("missing report.md or unrecognised run health")
    if len(re.findall(r"^- (?:\*\*Run problems|Run health:)", header, re.M)) > 1:
        run.problems.append("multiple run health statements in report.md")
    for table in tables:
        bench, _, rows = table.partition("\n")
        headings = [line for line in rows.splitlines() if line.startswith("| Scenario | Metric |")]
        if headings != ["| Scenario | Metric | base | head | Δ |"]:
            run.problems.append(f"report.md {bench} expected one table headed base, head, Δ")
        for line in rows.splitlines():
            if not line.startswith("|") or line.startswith(("| Scenario | Metric |", "| --- |")):
                continue
            cells = line[2:-2].split(" | ")
            if len(cells) != 5 or not line.endswith(" |"):
                run.problems.append(f"malformed report.md table in {bench}")
                continue
            key = bench, cells[0], cells[1]
            if key in run.reported_metrics:
                run.problems.append(f"duplicate report.md row {'/'.join(key)}")
            run.reported_metrics[key] = cells[2:]
    summary = re.search(r"^- Benchmarks: (.+?)\. (?:(\d+) repeat\(s\) and )?(\d+) container", header, re.M)
    if summary:
        return run, int(summary[2]) if summary[2] else None, int(summary[3]), set(summary[1].split(", "))
    run.notes.append("no repeat or worker totals in report.md to cross-check")
    return run, None, None, set()


def unique_keys(pairs: list[tuple]) -> dict:
    result = dict(pairs)
    if len(result) != len(pairs):
        raise ValueError("duplicate scenario key in a worker pair")
    return result


def read_plan(path: Path, run: Run, pair_count: int | None) -> None:
    plan = path / "plan.json"
    if not plan.exists():
        run.problems.append("missing plan.json, worker assignments and full coverage unverified")
        return
    try:
        pairs = json.loads(plan.read_text(encoding="utf-8"), object_pairs_hook=unique_keys)
    except ValueError as error:
        raise ValueError(f"{plan}: {error}") from error
    if not isinstance(pairs, list) or not pairs:
        raise ValueError(f"{plan}: expected a non-empty list of worker pairs")
    if pair_count is not None and len(pairs) != pair_count:
        run.problems.append(f"plan.json has {len(pairs)} pairs, report.md lists {pair_count}")
    for index, pair in enumerate(pairs, 1):
        if not isinstance(pair, dict) or not pair:
            raise ValueError(f"{plan}: invalid worker pair {index}")
        for key, rep in pair.items():
            if not re.fullmatch(r"[\w.-]+/[\w.-]+", key) or type(rep) is not int or rep < 1:
                raise ValueError(f"{plan}: invalid scenario or repeat in pair {index}: {key}={rep}")
            bench, scenario = key.split("/")
            case = run.cases.setdefault((bench, scenario), Case())
            if rep in case.workers:
                run.problems.append(f"duplicate assignment for {key} rep {rep}")
            case.workers[rep] = index
        run.plan.append(list(pair))
    if chained(run.plan):
        run.notes.append(describe_missions(run.plan))


def read_rows(path: Path, run: Run) -> None:
    table = path / "rows.csv"
    if not table.is_file():
        raise ValueError(f"{table} missing, no raw observations to analyse")
    seen = set()
    with table.open(encoding="utf-8-sig", newline="") as stream:
        reader = csv.DictReader(stream, strict=True)
        columns = reader.fieldnames or []
        if not KEYS.issubset(columns) or len(columns) != len(set(columns)) or "" in columns:
            raise ValueError(f"{table}: expected unique columns including build,bench,scenario,rep,trial")
        for row in reader:
            where = f"{table}:{reader.line_num}"
            if None in row or None in row.values():
                raise ValueError(f"{where}: wrong number of fields")
            label, bench, scenario = row["build"], row["bench"], row["scenario"]
            if label not in SIDES or not all(re.fullmatch(r"[\w.-]+", s) for s in (bench, scenario)):
                raise ValueError(f"{where}: invalid build, benchmark or scenario")
            if not all(re.fullmatch(r"[0-9]+", row[k]) for k in ("rep", "trial")):
                raise ValueError(f"{where}: expected integer rep and trial IDs")
            rep, trial = int(row["rep"]), int(row["trial"])
            key = label, rep, trial
            case = run.cases.setdefault((bench, scenario), Case())
            case.trials = max(case.trials, trial + 1)
            if (bench, scenario, key) in seen:
                case.rows.pop(key, None)  # neither copy has precedence
                run.problems.append(f"duplicate {label} {bench}/{scenario} rep {rep} trial {trial}, "
                                    "discarded all copies")
                continue
            seen.add((bench, scenario, key))
            values = {k: v for k, v in row.items() if v and k not in KEYS}
            if not values:
                run.problems.append(f"empty metric row at rows.csv:{reader.line_num}")
            for metric, raw in values.items():
                try:
                    number = float(raw)
                except ValueError:
                    continue  # categorical
                if not math.isfinite(number) or (number == 0 and Decimal(raw) != 0):
                    raise ValueError(f"{where}: non-finite or out-of-range {metric}={raw}")
            case.rows[key] = values
    if not seen:
        run.problems.append("rows.csv contains no observations")


def check_coverage(run: Run, repeat_count: int | None, benchmarks: set[str]) -> None:
    actual = {bench for bench, _ in run.cases}
    has_plan = any(c.workers for c in run.cases.values())
    if benchmarks and benchmarks != actual:
        run.problems.append(f"benchmark list differs from report.md at {sorted(benchmarks ^ actual)}")
    if not repeat_count:
        repeat_count = max((rep for case in run.cases.values() for rep in case.workers), default=None)
    for (bench, scenario), case in sorted(run.cases.items()):
        key = f"{bench}/{scenario}"
        seen = {rep for _, rep, _ in case.rows}
        expected = set(case.workers)
        case.repeats = sorted(seen | expected)
        if seen - expected and has_plan:
            run.problems.append(f"{key} unplanned repeats {sorted(seen - expected)}")
        count = repeat_count or max(case.repeats, default=0)
        if len(case.repeats) != count or not case.repeats or case.repeats[0] != 1 or case.repeats[-1] != count:
            run.problems.append(f"{key} expected repeats 1..{count}, found {case.repeats}")
        if not case.trials:
            run.problems.append(f"{key} has no rows for planned repeats {case.repeats}")
            continue
        # plan.json carries no trial counts. Do not expand corrupt IDs into huge tables.
        if case.trials > 10000 or case.trials * len(case.repeats) > 1000000:
            raise ValueError(f"{run.name} {key}: implausible trial span, check trial IDs")
        for side in SIDES:
            for rep in case.repeats:
                missing = [t for t in range(case.trials) if (side, rep, t) not in case.rows]
                if missing:
                    run.problems.append(f"{side} {key} rep {rep} missing trials {missing}")


def check_tables(run: Run) -> None:
    """Reproduce the runner in CSV order, before orientation and any analysis filters."""
    emitted = {}
    for (bench, scenario), case in run.cases.items():
        for (side, rep, _), row in case.rows.items():
            if rep in case.excluded_repeats:
                continue
            for name, raw in row.items():
                values = emitted.setdefault((bench, scenario, name), {"base": [], "head": []})
                values[side].append(raw)
    mismatch = sorted(emitted.keys() ^ run.reported_metrics.keys())
    if mismatch:
        run.problems.append(f"rows.csv and report.md disagree on {len(mismatch)} metric keys, "
                            f"first at {'/'.join(mismatch[0])}")

    def differences(*, sequential: bool) -> list[str]:
        errors = []
        for key, cells in run.reported_metrics.items():
            if key not in emitted:
                continue
            sides = emitted[key]
            expected = comparison_cells(sides["base"], sides["head"], sequential=sequential)
            for field, actual, want in zip(("base", "head", "Δ"), cells, expected):
                if actual != want:
                    errors.append(f"{'/'.join(key)} {field}: report.md {actual!r}, rows.csv renders {want!r}")
        return errors

    errors = differences(sequential=False)
    if errors and (not run.manifest or "table_sum" not in run.manifest["metadata"]):
        # Older writers used Python's sum(). Accept only a whole-report match,
        # otherwise diagnose the rendering with fewer mismatches.
        errors = min(errors, differences(sequential=True), key=len)
    run.problems.extend(errors[:5])
    if len(errors) > 5:
        run.problems.append(f"{len(errors) - 5} further report.md cell mismatches")


def check_metadata(run: Run, repeats: int | None, pairs: int | None) -> None:
    meta = run.manifest["metadata"]
    if meta["options"]["repeat"] != repeats or len(meta["worker_pbos"]) != pairs:
        run.problems.append("manifest.json repeat or pair count differs from report.md")
    declared = meta["scenarios"]
    if set(declared) != {"/".join(case) for case in run.cases}:
        run.problems.append("manifest.json scenario list differs from plan.json or rows.csv")
    for case, observations in run.cases.items():
        key = "/".join(case)
        if key in declared:
            trials = declared[key]["trials"]
            if observations.trials > trials:
                run.problems.append(f"{key} trial outside declared range 0..{trials - 1}")
            observations.trials = max(observations.trials, trials)
    for side, build in run.builds.items():
        info = meta["builds"][side]
        revision = info["revision"]
        if info["mode"] == "no_build":
            agrees = build.description == "existing build (--no-build, source unknown)"
            run.notes.append(f"{side} reused existing binary, source unknown")
        else:
            tree = info["mode"] == "working_tree"
            agrees = (build.commit and revision.startswith(build.commit) and build.working_tree == tree
                      and (not tree or build.dirty == meta["checkout"]["dirty"]))
        if not agrees:
            run.problems.append(f"manifest.json {side} build differs from report.md")
        build.commit = revision
        build.mod_sha256 = info["mod_sha256"]
        build.setup = side_setup(meta, side)
    for key in ("arma", "cba"):
        versions = set(meta["environment"][key])
        if None in versions:
            run.notes.append(f"{key} version unknown for some workers")
        if len(versions - {None}) > 1:
            run.problems.append(f"inconsistent {key} versions within run")


def load_run(path: Path) -> Run:
    manifest = read_manifest(path)
    run, repeats, pairs, benches = read_report(path)
    run.manifest = manifest
    read_plan(path, run, pairs)
    try:
        read_rows(path, run)
    except csv.Error as error:
        raise ValueError(f"{path / 'rows.csv'}: {error}") from error
    if manifest:
        check_metadata(run, repeats, pairs)
        repeats = manifest["metadata"]["options"]["repeat"]
    else:
        run.notes.append("Legacy · rounded tables only. Origin, binaries, fixtures and trailing trials unverified.")
    check_coverage(run, repeats, benches)
    # Validate every raw trial first. Clock failures remove the entire pair, including
    # its healthy partner, from the runner table and all subsequent contrasts.
    if manifest and "clock" in manifest["metadata"]:
        bad = excluded_pairs(manifest["metadata"])
        run.notes.extend(clock_lines(manifest["metadata"]))
        for case in run.cases.values():
            case.excluded_repeats = {rep for rep, pair in case.workers.items() if pair in bad}
        if len(bad) == len(run.plan):
            run.problems.append("no mission pair met the clock requirements")
    check_tables(run)
    return run


def prefix(value: str, others: set[str], minimum: int = 7) -> str:
    for size in range(minimum, len(value)):
        if not any(other.startswith(value[:size]) for other in others - {value}):
            return value[:size]
    return value


def identify_binaries(builds: list[Build]) -> None:
    """Git needs both source and binary agreement. Local snapshots group by mounted bytes."""
    revisions = {b.commit for b in builds if b.commit and not b.working_tree}
    hashes = {b.mod_sha256 for b in builds}
    for build in builds:
        binary = prefix(build.mod_sha256, hashes, 12)
        if build.working_tree or not build.commit:
            build.identity = "local@" + binary
        else:
            build.identity = prefix(build.commit, revisions)
            if any(b.commit == build.commit and not b.working_tree and b.mod_sha256 != build.mod_sha256
                   for b in builds):
                build.identity += "@" + binary
        if build.setup:
            build.identity += "+" + build.setup


def identify(runs: list[Run], assignments: list[str]) -> None:
    by_side = {f"{r.name}:{side}": build for r in runs for side, build in r.builds.items()}
    if runs[0].manifest:
        identify_binaries(list(by_side.values()))
    for assignment in assignments:
        key, _, identity = assignment.partition("=")
        if key not in by_side or not re.fullmatch(r"[\w.@/+-]+", identity):
            raise ValueError(f"unknown side or invalid --identify {assignment!r}, use RUN:base=ID or RUN:head=ID")
        build = by_side[key]
        if build.explicit:
            raise ValueError(f"duplicate --identify for {key}")
        build.identity = identity
        build.explicit = True

    for run in runs:
        for side, build in run.builds.items():
            if not build.commit and not build.mod_sha256 and not build.explicit:
                run.notes.append(f"{side} identity unknown, use --identify {run.name}:{side}=ID")
    commits = {}
    binaries = {}
    setups = {}
    for build in by_side.values():
        if setups.setdefault(build.identity, build.setup) != build.setup:
            raise ValueError(f"{build.identity} names sides with different setups "
                             f"({setups[build.identity] or 'none'} and {build.setup or 'none'}), use distinct build IDs")
        if build.mod_sha256:
            if binaries.setdefault(build.identity, build.mod_sha256) != build.mod_sha256:
                raise ValueError(f"conflicting mod digests for {build.identity}, use distinct build IDs")
        if build.commit and not build.working_tree:
            signature = build.commit if build.mod_sha256 else build.description.rsplit("` (", 1)[-1]
            if commits.setdefault(build.identity, signature) != signature:
                raise ValueError(f"conflicting Git descriptions for {build.identity}, use distinct --identify labels")


def check_missions(runs: list[Run]) -> None:
    """A scene that ran after others is not the same measurement as one in a fresh mission."""
    kinds = {}
    for run in runs:
        if run.plan:
            kinds.setdefault(chained(run.plan), run.name)
    if len(kinds) > 1:
        raise ValueError(f"incompatible missions: {kinds[True]} chained several scenes in one mission and {kinds[False]} "
                         "ran each scene in a fresh one, analyse separately")


def check_compatibility(runs: list[Run]) -> None:
    if not any(run.manifest for run in runs):
        return
    if not all(run.manifest for run in runs):
        raise ValueError("analyse legacy and manifested runs separately, fixture and binary equality unknown")
    seen = {}
    check_clocks([(run.name, run.manifest["metadata"]) for run in runs])
    main_pbos = {}
    for run in runs:
        meta = run.manifest["metadata"]
        for info in meta["builds"].values():
            if main_pbos.setdefault(info["mod_sha256"], info["pbo_sha256"]) != info["pbo_sha256"]:
                raise ValueError(f"{run.name} inconsistent main PBO digest for the same mod")
        # First, so that a run under other settings is refused for that reason. It changes the mission digest as well.
        fields = {"host": run_host(meta), "settings": describe_forced(forced_settings(meta))}
        fields.update({key: meta[key] for key in ("mission_sha256", "server_cfg_sha256")})
        fields.update({f"mission of a side with {side_setup(meta, side) or 'no setup of its own'}": own["mission_sha256"]
                       for side, own in meta.get("sides", {}).items()})
        # The frame cap changes what a benchmark measures. The idle cap also changes the config digest, but
        # -limitFPS and the step observer do not, so compare the requested settings themselves.
        fields.update({f"frame {key}": value for key, value in frame_settings(meta).items()})
        fields.update(meta["scenarios"])
        for key in ("arma", "cba"):
            versions = set(meta["environment"][key]) - {None}
            if len(versions) == 1:
                fields[key] = versions.pop()
        for key, value in fields.items():
            other, expected = seen.setdefault(key, (run.name, value))
            if value != expected:
                raise ValueError(f"incompatible {key} in {other} and {run.name}, analyse separately")


def load_inputs(paths: list[Path], noise: list[Path], labels: list[str]) -> list[Run]:
    runs = []
    names = set()
    copies = {}
    tables = {}
    for path in paths + noise:
        if not path.is_dir():
            raise ValueError(f"{path}: expected an A/B run directory")
        if path.name in names:
            raise ValueError(f"duplicate run ID or directory: {path.name}")
        names.add(path.name)
        run = load_run(path)
        fingerprint = tuple(hashlib.sha256((path / item).read_bytes()).digest()
                            for item in ("rows.csv", "report.md", "plan.json") if (path / item).exists())
        if fingerprint in copies:
            raise ValueError(f"{path.name} duplicates all artifacts of {copies[fingerprint]}, "
                             "cannot establish independent evidence")
        copies[fingerprint] = run.name
        tables.setdefault(fingerprint[0], []).append(run)
        runs.append(run)
    for matching in tables.values():
        first, *others = sorted(matching, key=lambda r: r.name)
        for run in others:
            run.notes.append(f"identical rows.csv to {first.name}, verify independent collection")
    check_missions(runs)
    check_compatibility(runs)
    identify(runs, labels)
    if runs[0].manifest and accelerated(runs[0].manifest["metadata"]):
        if noise or (len(runs) > 1 and any(r.ids[0] == r.ids[1] for r in runs)):
            raise ValueError("accelerated runs cannot supply noise estimates, review each accelerated A/A separately")
    for run in runs:
        if (run.manifest and run.ids[0] != run.ids[1] and run.builds["base"].setup == run.builds["head"].setup
                and run.builds["base"].mod_sha256 == run.builds["head"].mod_sha256):
            run.notes.append("distinct labels but identical mounted mod bytes")
    for run in runs[len(paths):]:
        if run.ids[0] != run.ids[1]:
            raise ValueError(f"--noise {run.name} must be A/A, found {run.ids}. "
                             "Use --identify only for verified identical builds.")
    return runs


def orient(runs: list[Run], baseline: str | None, candidates: list[str]) -> str:
    """Use one common build, preserving the first A/B order when either direction works."""
    def resolve(value):
        if not runs[0].manifest or not re.fullmatch(r"[a-fA-F0-9]{7,64}", value):
            return value
        matches = {b.identity for r in runs for b in r.builds.values()
                   if b.identity == value or (not b.working_tree and b.commit and b.commit.startswith(value.lower()))}
        if len(matches) > 1:
            raise ValueError(f"ambiguous build {value}, select one of {sorted(matches)}")
        return next(iter(matches), value)

    if baseline:
        baseline = resolve(baseline)
    candidates = [resolve(value) for value in candidates]
    common = set.intersection(*(set(run.ids) for run in runs))
    if baseline is None:
        choices = common - set(candidates)
        baseline = next((build for build in runs[0].ids if build in choices), None)
    if baseline not in common:
        observed = ", ".join(f"{r.name} {r.ids[0]} vs {r.ids[1]}" for r in runs)
        raise ValueError(f"incompatible inputs, expected a common baseline including A/A runs ({observed}). "
                         "Check --baseline or supply verified --identify labels.")
    for run in runs:
        if run.ids[0] != baseline:
            run.sides = ("head", "base")
    found = {r.ids[1] for r in runs} - {baseline}
    if candidates and found != set(candidates):
        raise ValueError(f"--candidate must name all compared builds against {baseline}, found {sorted(found)}")
    return baseline
