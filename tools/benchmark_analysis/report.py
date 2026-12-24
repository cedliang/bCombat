"""Readable, deterministic views of the same results exported as JSON."""

from __future__ import annotations

from collections import defaultdict
from itertools import groupby

from .analysis import scenario_key
from .manifest import ACCELERATED_WARNING, accelerated, describe_frame, settings_lines, side_lines
from .metrics import NOTES, RELATED

DASH = "—"


def number(value, signed=False) -> str:
    if value is None:
        return DASH
    if not value:
        return "0"
    return ("+" if signed and value > 0 else "") + f"{float(value):.4g}"


def points(change) -> str:
    return number(100 * change, True) + " pp"


def support(side: dict) -> str:
    n, na = side["n"], side["na"]
    parts = [f"{n}/{n + na}"]
    if "value_n" in side and side["value_n"] != n:
        parts.append(f"{side['value_n']} used")
    for key in ("na", "absent", "missing"):
        if side.get(key):
            parts.append(f"{side[key]} {key}")
    return ", ".join(parts)


def value(side: dict) -> str:
    if side.get("counts"):
        return ", ".join(f"{k}×{n}" for k, n in side["counts"].items())
    if side.get("shares"):
        return ", ".join(f"{k} {number(v * 100)}%" for k, v in side["shares"].items())
    if side["mean"] is not None:
        return number(side["mean"])
    if not side["n"] and side["na"]:
        return "na"
    return DASH


def described_sides(metric: dict) -> list[str]:
    """Keep a one-sided value visible without constructing an unpaired comparison."""
    e = metric["estimate"]
    if not e:
        source = metric["runs"][0]
    elif not e["value_runs"] and len(e["runs"]) == 1:
        source = next(d for d in metric["runs"] if d["run"] in e["runs"])
    else:
        source = e
    show_rate = e and len(e["runs"]) > 1 and (e["baseline"]["na"] or e["candidate"]["na"])
    result = []
    for side in ("baseline", "candidate"):
        cell = source[side]
        rate = f", {number(cell['availability'] * 100)}% mean availability" if show_rate else ""
        result.append(f"{value(cell)} ({support(cell)}{rate})")
    return result


def spread(deltas: list) -> str:
    if not deltas:
        return DASH
    if len(deltas) == 1:
        return f"{number(deltas[0], True)} (1 only)"
    up, down = sum(x > 0 for x in deltas), sum(x < 0 for x in deltas)
    return f"{down}−/{len(deltas) - up - down}=/{up}+ [{number(min(deltas))}, {number(max(deltas))}]"


def mixed(deltas: list) -> bool:
    return bool(deltas) and min(deltas) < 0 < max(deltas)


def change(summary: dict) -> str:
    if summary["category_delta"]:
        return ", ".join(f"{k} {points(v)}" for k, v in summary["category_delta"].items())
    return number(summary["delta"], True)


def reference(metric: dict) -> str:
    noise = metric.get("reference")
    if not noise:
        return metric.get("reference_issue", DASH)
    parts = [number(x, True) for x in noise["run_deltas"]]
    if noise["repeat_deltas"]:
        parts.append("repeats " + spread(noise["repeat_deltas"]))
    if noise["category_delta"]:
        parts.append(change(noise))
    if noise["availability_delta"] or metric["estimate"]["availability_delta"]:
        parts.append(f"availability {points(noise['availability_delta'])}")
    return ", ".join(parts) or "no paired values"


def flags(metric: dict) -> list[str]:
    summary = metric["estimate"]
    issues = sorted({d["reason"] for d in metric["runs"] if d["reason"]})
    if not summary:
        return issues + [metric["reason"]]
    if len(summary["runs"]) == 1:
        issues.append("one run")
    if len(summary["value_runs"]) < len(summary["runs"]):
        issues.append(f"both measured in {len(summary['value_runs'])}/{len(summary['runs'])} runs")
    if mixed(summary["run_deltas"]):
        issues.append("opposite run signs")
    if mixed(summary["repeat_deltas"]):
        issues.append("mixed repeats")
    n = len(summary["repeat_deltas"])
    if summary["kind"] == "numeric" and n < summary["repeat_count"]:
        issues.append(f"{n}/{summary['repeat_count']} paired repeats")
    if min(summary[s]["n"] for s in ("baseline", "candidate")) == 1:
        issues.append("one measured row on a side")
    if summary["availability_delta"]:
        issues.append(f"availability {points(summary['availability_delta'])}")
    return issues


def leads(metrics: list[dict], limit: int) -> list[tuple[str, dict]]:
    """Reserve space for coverage, disagreement and categories. Compare sizes within units."""
    summaries = [m for m in metrics if m["estimate"]]
    chosen = {}

    def add(label, metric):
        chosen.setdefault(scenario_key(metric), (label, metric))

    for label, magnitude in (
        ("Availability", lambda e: abs(e["availability_delta"])),
        ("Opposite runs", lambda e: mixed(e["run_deltas"])),
        ("Category", lambda e: max(map(abs, e["category_delta"].values()), default=0)),
    ):
        if summaries:
            best = max(summaries, key=lambda m: magnitude(m["estimate"]))
            if magnitude(best["estimate"]):
                add(label, best)
    for m in metrics:
        if any(d["reason"] for d in m["runs"]) or m["reason"].startswith("incompatible"):
            add("Check coverage", m)
            break

    buckets = defaultdict(list)
    for m in summaries:
        if m["estimate"]["delta"]:
            buckets[m["unit"] or (m["benchmark"], m["metric"])].append(m)
    for bucket in buckets.values():
        bucket.sort(key=lambda m: -abs(m["estimate"]["delta"]))

    def priority(metric):
        e = metric["estimate"]
        ds = e["run_deltas"]
        repeated = len(ds) > 1 and all(ds) and not mixed(ds)
        pairs = e["repeat_deltas"]
        consistent = len(pairs) > 1 and all(d * e["delta"] > 0 for d in pairs)
        return not repeated, not consistent, not metric.get("reference"), not metric["unit"], scenario_key(metric)

    for index in range(max(map(len, buckets.values()), default=0)):
        for m in sorted((b[index] for b in buckets.values() if index < len(b)), key=priority):
            add("Change", m)
        if len(chosen) >= limit:
            break
    for m in metrics:
        if len(chosen) >= limit:
            break
        if not m["estimate"] or m["estimate"]["availability_delta"] or any(m["estimate"]["category_delta"].values()):
            add("Inspect", m)
    if not chosen or len(metrics) <= limit:
        for m in metrics[:limit]:
            add("Observed", m)
    return list(chosen.values())[:limit]


def lead_line(label: str, metric: dict, anchor: str) -> str:
    name = "/".join(scenario_key(metric))
    if anchor:
        name = f"[{name}](#{anchor})"
    summary = metric["estimate"]
    sides = " → ".join(described_sides(metric))
    if not summary:
        d = metric["runs"][0]
        delta = f", Δ {number(d['delta'], True)}" if d["delta"] is not None else ""
        return f"- {label} · {name} · {d['run']} {sides}{delta} · {', '.join(flags(metric))}"
    unit = f" {metric['unit']}" if metric["unit"] else ""
    parts = [f"- {label}", name, f"{sides}, Δ {change(summary)}{unit}"]
    if len(summary["run_deltas"]) > 1:
        parts.append(f"runs {spread(summary['run_deltas'])}")
    if summary["repeat_deltas"]:
        parts.append(f"repeats {spread(summary['repeat_deltas'])}")
    if metric.get("reference") or metric.get("reference_issue"):
        parts.append(f"A/A {reference(metric)}")
    parts.extend(note for note in flags(metric) if note != "mixed repeats")
    return " · ".join(parts)


def related_changes(selected: list, metrics: list[dict]) -> list[str]:
    changes = {scenario_key(m): m["estimate"] for m in metrics if m["estimate"]}
    highlighted = {scenario_key(m) for _, m in selected}
    lines = {}
    for _, m in selected:
        bench, scenario, name = scenario_key(m)
        related = RELATED.get(bench, "").split()
        focus = m["estimate"]
        if not focus or name not in related or (bench, scenario) in lines:
            continue
        companions = []
        for other in related:
            key = bench, scenario, other
            e = changes.get(key)
            if not e or key in highlighted or e["delta"] is None:
                continue
            if (e["support"] != focus["support"] or e["runs"] != focus["runs"]
                    or e["value_runs"] != (focus["value_runs"] or focus["runs"])):
                continue
            coverage = ""
            if e["baseline"]["na"] or e["candidate"]["na"]:
                coverage = f" ({support(e['baseline'])} → {support(e['candidate'])})"
            companions.append(f"{other} {change(e)}{coverage}")
        if companions:
            lines[bench, scenario] = f"- Related Δ · {bench}/{scenario} · " + ", ".join(companions)
    return list(lines.values())


def anchors(group: dict, index: int) -> dict:
    scenarios = sorted({scenario_key(m)[:2] for m in group["metrics"]})
    return {key: f"case-{index}-{i}" for i, key in enumerate(scenarios, 1)}


def overview(data: dict, limit: int, *, links: bool = False) -> list[str]:
    baseline = data["baseline"]
    lines = [
        "# bCombat benchmark review", "",
        f"Baseline **{baseline}**. Δ = candidate − baseline. A/A = original head − base.",
        "Execution health is separate from gameplay quality. Counts show measured/emitted trials.",
    ]
    manifest = data["runs"][0]["manifest"]
    fast = manifest and accelerated(manifest["metadata"])
    if fast:
        lines[:0] = [ACCELERATED_WARNING, ""]
    filters = [f"{key}={','.join(arg) if isinstance(arg, list) else arg}"
               for key, arg in data["filters"].items() if arg or arg == 0]
    if filters:
        lines.append("Filters · " + ", ".join(filters))
    for run in data["runs"]:
        if run["excluded"]:
            lines.append(f"- **EXCLUDED {run['id']}** · {len(run['problems'])} issue(s) · {run['problems'][0]}")
        if run["baseline_side"] == "head":
            lines.append(f"- {run['id']} reversed · original head is the baseline")
        for side, build in run["builds"].items():
            if build["dirty"]:
                lines.append(f"- {run['id']} {side} · uncommitted changes at {build['commit']}")
        lines.extend(f"- {run['id']} · {note}" for note in run["notes"])
        if run["manifest"]:
            lines.extend(f"- {run['id']} · {line}" for line in side_lines(run["manifest"]["metadata"]))
    if data["runs"][0]["manifest"]:
        versions = "/".join(sorted({f"v{run['manifest']['version']}" for run in data["runs"]}))
        lines.append(f"- Manifest {versions} · original file digests checked. Local builds identified by mounted bytes.")
    elif any(b["working_tree"] for r in data["runs"] for b in r["builds"].values()):
        lines.append("- Working trees are separate snapshots unless explicitly identified.")
    references = data["references"]
    if fast:
        lines.append("- Accelerated runs cannot supply noise estimates.")
    elif data["comparisons"]:
        ids = ", ".join(references["runs"]) or "none"
        lines.append(f"- A/A inputs · {ids}. Observed differences are context only.")
    for index, group in enumerate(data["comparisons"] or [references]):
        aa = group is references
        title = "A/A reference" if aa else f"{baseline} → {group['candidate']}"
        if fast and group["candidate"] == baseline:
            title = "A/A screening control"
        metrics = group["metrics"]
        eligible = sum(bool(m["estimate"]) for m in metrics)
        contrasts = sum(bool(m["estimate"] and m["estimate"]["value_runs"]) for m in metrics)
        lines += ["", f"## {title} · {', '.join(group['runs'])}", "",
                  f"{eligible}/{len(metrics)} metrics with comparable coverage, {contrasts} with measured values "
                  "on both sides. Repeat Δ shows −/=/+ and range."]
        if group["unmatched"]:
            lines.append("No matching rows in " + ", ".join(group["unmatched"]) + ".")
        if not eligible:
            lines.append("**No combined estimates. Individual values below are for inspection only.**")
        if not fast and not aa and metrics:
            matches = sum(bool(m.get("reference")) for m in metrics)
            lines.append(f"{matches} with compatible A/A evidence.")
        selected = leads(metrics, limit)
        targets = anchors(group, index) if links else {}
        lines.extend(lead_line(label, m, targets.get(scenario_key(m)[:2], "")) for label, m in selected)
        lines.extend(related_changes(selected, metrics))
        benches = {m["benchmark"] for m in metrics}
        if len(benches) == 1 and next(iter(benches)) in NOTES:
            lines.extend(["", NOTES[next(iter(benches))]])
    return lines


def table_row(*cells) -> str:
    return "| " + " | ".join(str(c).replace("|", r"\|").replace("\n", " ") for c in cells) + " |"


def table_header(*cells) -> list[str]:
    return [table_row(*cells), table_row(*(["---"] * len(cells)))]


def run_section(data: dict) -> list[str]:
    lines = ["", "## Input runs", ""]
    for run in data["runs"]:
        status = "EXCLUDED" if run["excluded"] else "eligible"
        lines.append(f"### {run['id']} · {status} · runner health {run['health']}")
        lines.append("")
        meta = run["manifest"]["metadata"] if run["manifest"] else None
        if meta:
            checkout = meta["checkout"]
            lines.append(f"- Benchmark checkout {checkout['revision']} · "
                         f"{'dirty' if checkout['dirty'] else 'clean'} · mission SHA-256 `{meta['mission_sha256']}`")
            for key in ("arma", "cba"):
                versions = sorted({v or "unknown" for v in meta["environment"][key]})
                lines.append(f"- {key} · {', '.join(versions)}")
            lines.append(f"- frame · {describe_frame(meta)}")
            lines.extend(f"- {line}" for line in settings_lines(meta))
        for side, build in run["builds"].items():
            role = "baseline" if side == run["baseline_side"] else "candidate"
            override = " (explicit)" if build["explicit"] else ""
            lines.append(f"- {side} → {role} {build['identity']}{override} · {build['description'] or 'unknown'}")
            if meta:
                info = meta["builds"][side]
                lines.append(f"  - {info['mode']} · mod SHA-256 `{info['mod_sha256']}` "
                             f"· main PBO SHA-256 `{info['pbo_sha256']}`")
        lines.extend(f"- {msg}" for msg in run["problems"] + run["notes"])
        lines.append("")
    return lines


def detail_lines(group: dict, index: int, aa: bool) -> list[str]:
    title = "A/A details (base → head)" if aa else f"Details for {group['candidate']}"
    lines = [f"## {title}", ""]
    targets = anchors(group, index)
    for (bench, scenario), metrics in groupby(group["metrics"], lambda m: scenario_key(m)[:2]):
        metrics = list(metrics)
        lines.extend([f'<a id="{targets[bench, scenario]}"></a>', "", f"### {bench} / {scenario}", ""])
        if bench in NOTES:
            lines.extend([NOTES[bench], ""])
        lines.extend(table_header("Metric", "Unit", "Baseline (n/N)", "Candidate (n/N)", "Δ", "Relative",
                                  "Run Δ", "Repeat Δ", "A/A run Δ", "Review"))
        for m in metrics:
            e = m["estimate"]
            notes = ", ".join(flags(m))
            if not e:
                lines.append(table_row(m["metric"], m["unit"], *([DASH] * 7), notes))
                continue
            sides = described_sides(m)
            relative = number(e["relative_pct"], True) + "%" if e["relative_pct"] is not None else DASH
            lines.append(table_row(m["metric"], m["unit"], *sides, change(e), relative,
                                   spread(e["run_deltas"]), spread(e["repeat_deltas"]),
                                   DASH if aa else reference(m), notes))
        lines += ["", "Individual runs", ""]
        lines.extend(table_header("Run", "Metric", "Baseline (n/N)", "Candidate (n/N)", "Δ",
                                  "Repeat Δ (repeat/pair)", "Coverage"))
        for m in metrics:
            for d in m["runs"]:
                sides = [f"{value(d[s])} ({support(d[s])})" for s in ("baseline", "candidate")]
                pairs = ", ".join(f"{p['rep']}/s{p['worker'] or '?'} {number(p['delta'], True)}"
                                  for p in d["repeats"])
                status = " EXCLUDED" if d["excluded"] else ""
                coverage = d["reason"] or "trials " + ",".join(map(str, d["support"]))
                lines.append(table_row(d["run"] + status, m["metric"], *sides,
                                       number(d["delta"], True), pairs, coverage))
        lines.append("")
    return lines


def markdown(data: dict, limit: int) -> str:
    lines = overview(data, limit, links=True) + [
        "", "## How to read the evidence", "",
        "- Review leads reserve space for availability, conflicting runs, category shifts and coverage gaps. "
        "Numeric changes rotate through units by absolute Δ within each unit. No quality score or significance test.",
        "- Average the measured trial values within each run, then weight runs measuring both sides equally. "
        "Trial fractions carry equal weight regardless of denominator. Category shares use measured responses.",
        "- n/N pools measured and emitted row counts. na is emitted without a measurement. "
        "Absent cells and missing trials are separate. Availability Δ gives each eligible run equal weight, "
        "including runs with no measured values. When fewer rows enter a mean, the cell gives the count used. "
        "pp means percentage points.",
        "- Δ ranges give min and max, with counts of falls, ties and rises. Shared workers and scenarios "
        "can couple trials. Paired assignments can produce different simulations. A/A uses the same build.",
        "- A dash means unavailable. Relative Δ requires baseline ≥ 0.001 and nonnegative candidate. "
        "Legacy plans omit declared trial counts. Common trailing losses and fixture changes may be invisible.",
    ]
    lines.extend(run_section(data))
    for index, group in enumerate(data["comparisons"]):
        lines.extend(detail_lines(group, index, False))
    if data["references"]["runs"]:
        lines.extend(detail_lines(data["references"], len(data["comparisons"]), True))
    return "\n".join(lines)
