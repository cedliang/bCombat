"""Scenario-level descriptions. Trials, repeats and runs have different roles."""

from __future__ import annotations

from collections import Counter, defaultdict
from fractions import Fraction
from statistics import mean

from .artifacts import Case, Run
from .manifest import accelerated
from .metrics import unit


def sample(cells: list[str | None]) -> dict:
    """None denotes a lost row, "" an absent column value, "na" an emitted nonmeasurement."""
    present = [v for v in cells if v and v != "na"]
    n, na = len(present), cells.count("na")
    numbers = []
    for value in present:
        try:
            # Match the runner's numeric syntax, but keep exact decimal input for signs and ties.
            numbers.append(Fraction(value) if float(value) else Fraction(0))
        except (ValueError, ZeroDivisionError):
            pass
    if not n:
        kind = "empty"
    elif len(numbers) == n:
        kind = "numeric"
    else:
        kind = "mixed" if numbers else "categorical"
    counts = dict(sorted(Counter(present).items())) if kind in ("categorical", "mixed") else {}
    return {
        "kind": kind, "n": n, "na": na, "absent": cells.count(""), "missing": cells.count(None),
        "availability": Fraction(n, n + na) if n + na else None,
        "mean": mean(numbers) if kind == "numeric" else None, "counts": counts,
    }


def difference(left, right):
    return right - left if left is not None and right is not None else None


def per_run(run: Run, case: Case, metric: str, trial: int | None) -> dict:
    """Keep marginal means like the runner. Compare repeat means only where both exist."""
    trials = list(range(case.trials)) if trial is None else [trial]
    all_cells = defaultdict(list)
    layouts = set()
    repeats = []
    for rep in case.repeats:
        if rep in case.excluded_repeats:
            continue
        pair = {"rep": rep, "worker": case.workers.get(rep)}
        for role, side in zip(("baseline", "candidate"), run.sides):
            cells = []
            for t in trials:
                row = case.rows.get((side, rep, t))
                cells.append(row.get(metric, "") if row is not None else None)
            layouts.add(tuple(t for t, v in zip(trials, cells) if v))
            all_cells[role].extend(cells)
            pair[role] = sample(cells)
        pair["delta"] = difference(pair["baseline"]["mean"], pair["candidate"]["mean"])
        repeats.append(pair)

    left, right = sample(all_cells["baseline"]), sample(all_cells["candidate"])
    kinds = {left["kind"], right["kind"]} - {"empty"}
    reason = ""
    if not repeats:
        reason = "no mission pair met the clock requirements"
    elif len(kinds) > 1 or "mixed" in kinds:
        reason = "mixed numeric and categorical values"
    elif left["missing"] or right["missing"]:
        reason = "missing trials"
    elif len(layouts) != 1:
        reason = "metric absent on different trials, sides or repeats"
    elif not any(layouts):
        reason = "metric absent from this run"
    if reason:
        for pair in repeats:
            pair["delta"] = None
    return {
        "run": run.name, "excluded": bool(run.problems), "reason": reason,
        "trials": case.trials, "support": list(next(iter(layouts))) if len(layouts) == 1 else [],
        "baseline": left, "candidate": right, "repeats": repeats,
        "delta": None if reason else difference(left["mean"], right["mean"]),
        "availability_delta": None if reason else difference(left["availability"], right["availability"]),
    }


def aggregate_side(side: str, runs: list[dict], paired: list[dict]) -> dict:
    """Availability includes zero-event runs. Values use only runs measuring both sides."""
    counts = {k: sum(r[side][k] for r in runs) for k in ("n", "na", "absent")}
    measured = [r[side] for r in paired]
    categories = sorted({k for s in measured for k in s["counts"]})
    return {
        **counts,
        "value_n": sum(s["n"] for s in measured),
        "availability": mean(r[side]["availability"] for r in runs),
        "mean": mean(s["mean"] for s in measured) if measured and not categories else None,
        "shares": {k: mean(Fraction(s["counts"].get(k, 0), s["n"]) for s in measured) for k in categories},
    }


def estimate(details: list[dict]) -> tuple[dict | None, str]:
    eligible = [d for d in details if not d["excluded"] and not d["reason"]]
    if not eligible:
        return None, "no eligible runs"
    if len({(d["trials"], tuple(d["support"])) for d in eligible}) > 1:
        return None, "incompatible trial layouts across runs"
    kinds = {d[s]["kind"] for d in eligible for s in ("baseline", "candidate")} - {"empty"}
    if len(kinds) > 1:
        return None, "incompatible value types across runs"
    paired = [d for d in eligible if d["baseline"]["n"] and d["candidate"]["n"]]
    left = aggregate_side("baseline", eligible, paired)
    right = aggregate_side("candidate", eligible, paired)
    delta = difference(left["mean"], right["mean"])
    relative = None
    if delta is not None and left["mean"] >= Fraction(1, 1000) and right["mean"] >= 0:
        relative = 100 * delta / left["mean"]
    return {
        "runs": [d["run"] for d in eligible], "value_runs": [d["run"] for d in paired],
        "kind": next(iter(kinds), "empty"),
        "trials": eligible[0]["trials"], "support": eligible[0]["support"],
        "baseline": left, "candidate": right, "delta": delta, "relative_pct": relative,
        "availability_delta": right["availability"] - left["availability"],
        "category_delta": {k: right["shares"].get(k, 0) - left["shares"].get(k, 0)
                           for k in sorted(left["shares"].keys() | right["shares"].keys())},
        "repeat_count": sum(len(d["repeats"]) for d in eligible),
        "repeat_deltas": [p["delta"] for d in paired for p in d["repeats"] if p["delta"] is not None],
        "run_deltas": [d["delta"] for d in paired if d["delta"] is not None],
    }, ""


def matches(value: str, patterns: list[str]) -> bool:
    return not patterns or any(part.lower() in value.lower() for part in patterns)


def make_group(candidate: str, runs: list[Run], filters: dict) -> dict:
    """Use a scenario's metric union, never the union of the entire CSV header."""
    cases = defaultdict(list)
    for run in runs:
        for (bench, scenario), case in sorted(run.cases.items()):
            if not matches(bench, filters["benchmark"]) or not matches(scenario, filters["scenario"]):
                continue
            if filters["trial"] is None or filters["trial"] < case.trials:
                cases[bench, scenario].append((run, case))
    metrics = []
    for (bench, scenario), entries in sorted(cases.items()):
        names = {key for _, case in entries for (_, _, trial), row in case.rows.items()
                 if filters["trial"] in (None, trial) for key in row if matches(key, filters["metric"])}
        for name in sorted(names):
            details = [per_run(run, case, name, filters["trial"]) for run, case in entries]
            summary, reason = estimate(details)
            metrics.append({
                "benchmark": bench, "scenario": scenario, "metric": name, "unit": unit(bench, name),
                "runs": details, "estimate": summary, "reason": reason,
            })
    covered = {d["run"] for m in metrics for d in m["runs"]}
    return {
        "candidate": candidate, "runs": [run.name for run in runs],
        "unmatched": [run.name for run in runs if run.name not in covered], "metrics": metrics,
    }


def scenario_key(metric: dict) -> tuple[str, str, str]:
    return metric["benchmark"], metric["scenario"], metric["metric"]


def attach_reference(metric: dict, reference: dict | None) -> None:
    estimate = metric["estimate"]
    metric["reference"] = None
    if not estimate or not reference:
        return
    noise = reference["estimate"]
    if not noise:
        metric["reference_issue"] = f"A/A {reference['reason']}"
    elif (estimate["trials"], estimate["support"]) != (noise["trials"], noise["support"]):
        metric["reference_issue"] = "A/A trial layout differs"
    elif len({estimate["kind"], noise["kind"]} - {"empty"}) > 1:
        metric["reference_issue"] = "A/A metric type differs"
    else:
        metric["reference"] = {key: noise[key] for key in (
            "runs", "value_runs", "run_deltas", "repeat_deltas", "availability_delta", "category_delta"
        )}


def provenance(run: Run, filters: dict) -> dict:
    """Keep raw strings, original side labels and worker IDs for follow-up."""
    cases = []
    for (bench, scenario), case in sorted(run.cases.items()):
        if not matches(bench, filters["benchmark"]) or not matches(scenario, filters["scenario"]):
            continue
        cases.append({
            "benchmark": bench, "scenario": scenario, "trials": case.trials, "workers": case.workers,
            **({"excluded_repeats": sorted(case.excluded_repeats)} if case.excluded_repeats else {}),
            "rows": [{"build": side, "rep": rep, "trial": trial,
                      "values": {k: v for k, v in row.items() if matches(k, filters["metric"])}}
                     for (side, rep, trial), row in sorted(case.rows.items()) if filters["trial"] in (None, trial)],
        })
    return {
        "id": run.name, "builds": {side: vars(build) for side, build in run.builds.items()},
        "baseline_side": run.sides[0], "candidate_side": run.sides[1],
        "health": run.health, "excluded": bool(run.problems), "problems": run.problems, "notes": run.notes,
        "cases": cases, "manifest": run.manifest,
    }


def analyse(runs: list[Run], baseline: str, filters: dict) -> dict:
    by_candidate = defaultdict(list)
    for run in sorted(runs, key=lambda r: r.name):
        by_candidate[run.ids[1]].append(run)
    # An accelerated A/A can describe one experiment, never act as a noise reference.
    fast = runs[0].manifest and accelerated(runs[0].manifest["metadata"])
    references = make_group(baseline, [] if fast else by_candidate.pop(baseline, []), filters)
    comparisons = [make_group(build, inputs, filters) for build, inputs in sorted(by_candidate.items())]
    lookup = {scenario_key(m): m for m in references["metrics"]}
    for comparison in comparisons:
        for metric in comparison["metrics"]:
            attach_reference(metric, lookup.get(scenario_key(metric)))
    filtered = filters["trial"] is not None or any(filters.values())
    if filtered and not any(g["metrics"] for g in comparisons or [references]):
        raise ValueError("no comparison metrics match the filters")
    return {
        "baseline": baseline, "filters": filters,
        "runs": [provenance(run, filters) for run in sorted(runs, key=lambda r: r.name)],
        "comparisons": comparisons, "references": references,
    }
