"""Versioned A/B provenance. Hash original bytes and canonical metadata, never host paths."""

from __future__ import annotations

import hashlib
import json
import math
from pathlib import Path
import re

from .tables import TABLE_SUM

INPUTS = ("rows.csv", "plan.json", "report.md")
MANIFEST = "manifest.json"
ACCELERATED_PREFIX = "fast1-"
ACCELERATED_WARNING = "> **Accelerated 2× benchmark.** Screening only. Only normal speed can support a merge or release."
MARKER = "- Artifact manifest"
SHA256 = r"[0-9a-f]{64}"
REVISION = r"[0-9a-f]{40}(?:[0-9a-f]{24})?"


# Frame settings a run requested (run_tests.py --idle-fps, --limit-fps, --step-trace). A manifest written before
# they existed ran with these defaults: no idleFPSLimit, -limitFPS=1000 on the server, no step observer.
FRAME_DEFAULTS = {"idle_fps": None, "limit_fps": None, "step_trace": False}
FRAME_RANGES = {"idle_fps": (5, 60), "limit_fps": (5, 1000)}


def frame_settings(meta: dict) -> dict:
    return {**FRAME_DEFAULTS, **meta.get("frame", {})}


def describe_frame(meta: dict) -> str:
    frame = frame_settings(meta)
    idle = "stock (engine 30)" if frame["idle_fps"] is None else frame["idle_fps"]
    if meta.get("clock", {}).get("idle_client"):
        limit = f"{meta['clock']['server_fps']} on the server with an idle client"
    elif frame["limit_fps"] is None:
        limit = "1000 on the server, none on the client"
    else:
        limit = frame["limit_fps"]
    return f"idle cap {idle} · -limitFPS {limit}{' · step trace' if frame['step_trace'] else ''}"


def accelerated(meta: dict) -> bool:
    return meta.get("clock", {}).get("time_scale") == 2


def clock_reasons(clock: dict, scenario: dict) -> list[str]:
    """Apply the same per-scenario admission rules at collection and review."""
    def number(value):
        return type(value) in (int, float) and math.isfinite(value)

    if (any(not number(scenario.get(k)) or scenario[k] <= 0 for k in ("mission_s", "real_s", "frames"))
            or type(scenario.get("lost")) is not int or scenario["lost"] < 0
            or any(not number(scenario.get(k)) for k in ("median_ms", "p95_ms", "max_ms"))
            or not 0 <= scenario["median_ms"] <= scenario["p95_ms"] <= scenario["max_ms"]):
        return ["missing or invalid clock measurements"]
    reasons = []
    scale = clock["time_scale"]
    target = clock["server_fps"] / scale
    speed = scenario["mission_s"] / scenario["real_s"]
    rate = scenario["frames"] / scenario["mission_s"]
    if not 0.97 * scale <= speed <= 1.03 * scale:
        reasons.append(f"speed {speed:.4g}× outside ±3% of {scale}×")
    if not 0.90 * target <= rate <= 1.10 * target:
        reasons.append(f"{rate:.4g} frames/mission s outside ±10% of {target:g}")
    if scenario["lost"] or scenario["max_ms"] >= 99.9:
        reasons.append(f"{scenario['lost']} lost step(s) at the 100 ms ceiling" if scenario["lost"]
                       else "maximum step reached the 100 ms ceiling")
    if clock["idle_client"] and not number(scenario.get("lag_s")):
        reasons.append("missing client lag")
    elif not clock["idle_client"] and scenario.get("lag_s") is not None:
        reasons.append("unexpected client lag")
    return reasons


def excluded_pairs(meta: dict) -> set[int]:
    return {m["pair"] for m in meta.get("clock", {}).get("missions", []) if m["reasons"]}


def clock_lines(meta: dict) -> list[str]:
    if "clock" not in meta:
        return []
    clock = meta["clock"]
    client = "idle client" if clock["idle_client"] else "no client"
    bad = [m for m in clock["missions"] if m["reasons"]]
    pairs = len(clock["missions"]) // 2
    lines = [f"Clock · {clock['time_scale']}× · target {clock['server_fps']} server FPS · {client} · "
             f"{len(bad)}/{2 * pairs} missions excluded · {pairs - len(excluded_pairs(meta))}/{pairs} pairs retained"]
    if accelerated(meta):
        lines.append("Compensation census SHA-256 · " + " · ".join(
            f"{side} {digest(clock['census'][side])}" for side in ("base", "head")))
    lines.extend(f"Excluded {m['side']}-s{m['pair']} · " + ", ".join(m["reasons"]) for m in bad)
    return lines


def check_clocks(inputs: list[tuple[str, dict]]) -> None:
    """Match requests and the complete census. Reversing the same two builds is safe."""
    seen = {}
    for name, meta in inputs:
        clock = meta.get("clock", {})
        fields = {k: clock.get(k) for k in ("time_scale", "server_fps", "idle_client")}
        if accelerated(meta):
            fingerprints = []
            for side, census in clock["census"].items():
                fingerprint = digest(census)
                fingerprints.append(fingerprint)
                fields["census " + meta["builds"][side]["mod_sha256"]] = fingerprint
            fields["compensation census"] = sorted(fingerprints)
        for field, value in fields.items():
            other, expected = seen.setdefault(field, (name, value))
            if value != expected:
                raise ValueError(f"incompatible clock {field} in {other} and {name}, analyse separately")


# bCombat settings a run forced on top of the shipped defaults (run_tests.py ab --force-setting), as written in the
# mission's settings file. {} is what players get. A manifest written before this was recorded ran the test suite's file.
SUITE_FORCED = {"bcombat_suppressive_fire_duration_infantry": "0.2"}
SETTING_NAME = r"bcombat_\w+"
SETTING_VALUE = r"true|false|-?\d+(?:\.\d+)?"


def forced_settings(meta: dict) -> dict:
    return meta.get("forced_settings", SUITE_FORCED)


def describe_forced(forced: dict) -> str:
    return "shipped defaults" if not forced else (
        "shipped defaults except " + ", ".join(f"{name}={value}" for name, value in sorted(forced.items())))


# What one side of a run had to itself (run_tests.py ab --base-setting, --head-setting, --action-records): settings on top
# of the common ones, and whether the mod's action records were switched on or off. Two sides with different setups are two
# different things to compare even when both mounted the same bytes. Only a run that used one of the options has "sides",
# and its manifest is version 2, so that a reader from before them refuses it instead of taking it for a same-build run.
SIDES = ("base", "head")


def side_setup(meta: dict, side: str) -> str:
    """What this side had to itself: "bcombat_x=true+records=off", or "" for nothing."""
    own = meta.get("sides", {}).get(side, {})
    parts = [f"{name}={value}" for name, value in sorted(own.get("settings", {}).items())]
    return "+".join(parts + ([f"records={own['records']}"] if own.get("records") else []))


def run_host(meta: dict) -> str:
    """Where the servers ran: the SSH destination of `ab --on`, or the machine that gave the command. Runs of two hosts never
    pool and never serve as each other's control."""
    return meta.get("host", "the machine that gave the command")


def side_lines(meta: dict) -> list[str]:
    """What each side ran and where, and the scenes that did not run it because they write the variable themselves."""
    lines = [f"host · every server ran on {meta['host']}"] if "host" in meta else []
    if "sides" in meta:
        lines.append("each side's own setup · " + " · ".join(
            f"{side}: {side_setup(meta, side).replace('+', ', ') or 'nothing of its own'}" for side in SIDES))
    for side in SIDES:
        groups: dict = {}
        for scenario, names in meta.get("settings_overridden", {}).get(side, {}).items():
            groups.setdefault(tuple(names), []).append(scenario)
        lines.extend(f"{side} did not run {', '.join(names)} as the run set it in {', '.join(sorted(scenarios))}: "
                     "the scene writes the variable itself" for names, scenarios in groups.items())
    return lines


def settings_lines(meta: dict) -> list[str]:
    """What a run's settings were: forced for the whole mission, then changed by each scenario, as its servers logged."""
    lines = ["settings · " + describe_forced(forced_settings(meta))
             + ("" if "forced_settings" in meta else " (not recorded, inferred from the run's age)"), *side_lines(meta)]
    if meta.get("defaults_differ"):
        lines.append("shipped defaults that differ, base → head · " + ", ".join(
            f"{name} {base or 'absent'} → {head or 'absent'}" for name, (base, head) in sorted(meta["defaults_differ"].items())))
    observed = meta.get("settings_observed", {})
    if observed:
        groups: dict = {}
        for side in ("base", "head"):
            for scenario, changes in observed.get(side, {}).items():
                same = observed.get("base", {}).get(scenario) == observed.get("head", {}).get(scenario)
                if side == "base" or not same:
                    groups.setdefault(("" if same else f"{side} only: ", tuple(changes)), []).append(scenario)
        for (only, changes), scenarios in groups.items():
            lines.append(f"off the default in {only}{', '.join(sorted(scenarios))} · {', '.join(changes) or 'none'}")
    return lines


# plan.json lists the scenes of every mission in the order they ran. A later scene can meet what an earlier one left: Arma
# plans a squad's route around places where its side has known an enemy, for the rest of the mission (docs/research/used_ground.md).
def chained(plan: list) -> bool:
    return any(len(mission) > 1 for mission in plan)


def describe_missions(plan: list) -> str:
    if not chained(plan):
        return "missions · fresh, one scene each"
    later = sum(len(mission) - 1 for mission in plan)
    return (f"missions · chained, up to {max(map(len, plan))} scenes in one, {later} of {sum(map(len, plan))} scene runs came after another "
            "scene. Squads may walk differently on ground where their side met an enemy earlier")


def file_digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def digest(value: object) -> str:
    return hashlib.sha256(json.dumps(value, sort_keys=True, separators=(",", ":")).encode()).hexdigest()


def tree_digest(root: Path) -> str:
    """Stable across moves, directory order, owners and mtimes."""
    return digest({p.relative_to(root).as_posix(): file_digest(p) for p in root.rglob("*") if p.is_file()})


def marker(data: dict) -> str:
    # Bind metadata and the other inputs into the report before hashing the report itself.
    return (f"{MARKER} v{data['version']} · {data['run_id']} · "
            f"{digest([data['metadata'], data['files']['rows.csv'], data['files']['plan.json']])}")


def manifest_version(meta: dict) -> int:
    """2 has what a reader from before it would overlook and pool."""
    return 2 if "sides" in meta or "host" in meta else 1


def publish(path: Path, report: str, metadata: dict) -> str:
    validate_metadata(metadata)
    validate_clock(path, metadata)
    if accelerated(metadata):
        report = ACCELERATED_WARNING + "\n\n" + report
    data = {"version": manifest_version(metadata), "run_id": path.name, "metadata": metadata,
            "files": {name: file_digest(path / name) for name in INPUTS if name != "report.md"}}
    report = report.replace("# bCombat A/B benchmark\n\n", "# bCombat A/B benchmark\n\n" + marker(data) + "\n", 1)
    (path / "report.md").write_text(report, encoding="utf-8")
    data["files"]["report.md"] = file_digest(path / "report.md")
    (path / MANIFEST).write_text(json.dumps(data, sort_keys=True, indent=2) + "\n", encoding="utf-8")
    return report


def unique_fields(items: list[tuple]) -> dict:
    result = dict(items)
    if len(result) != len(items):
        raise ValueError("duplicate JSON field")
    return result


def require(condition, field: str) -> None:
    if not condition:
        raise ValueError(f"invalid {field}")


def validate_metadata(meta: dict) -> None:
    if "table_sum" in meta:
        require(meta["table_sum"] == TABLE_SUM, "or unsupported table_sum")
    checkout = meta["checkout"]
    require(re.fullmatch(REVISION, checkout["revision"]) and type(checkout["dirty"]) is bool, "checkout")
    require(set(meta["builds"]) == {"base", "head"}, "build list")
    for side in ("base", "head"):
        build = meta["builds"][side]
        mode = build["mode"]
        require(mode in ("git", "cached", "working_tree", "no_build"), f"{side} mode")
        rev = build["revision"]
        require(rev is None if mode == "no_build" else re.fullmatch(REVISION, rev), f"{side} revision")
        if mode == "working_tree":
            require(rev == checkout["revision"], "working-tree revision")
        if mode in ("working_tree", "no_build"):
            require(meta["options"]["no_build"] == (mode == "no_build"), "no_build option")
        for key in ("mod_sha256", "pbo_sha256"):
            require(re.fullmatch(SHA256, build[key]), f"{side} {key}")
    for key in ("mission_sha256", "server_cfg_sha256"):
        require(re.fullmatch(SHA256, meta[key]), key)
    if "host" in meta:
        require(isinstance(meta["host"], str) and re.fullmatch(r"[^\s-]\S*", meta["host"]), "host")
    if "frame" in meta:
        frame = meta["frame"]
        require(isinstance(frame, dict) and set(frame) == set(FRAME_DEFAULTS), "frame settings")
        for key, (low, high) in FRAME_RANGES.items():
            require(frame[key] is None or (type(frame[key]) is int and low <= frame[key] <= high), f"frame {key}")
        require(type(frame["step_trace"]) is bool, "frame step_trace")
    if "frame_observed" in meta:
        require(isinstance(meta["frame_observed"], dict) and set(meta["frame_observed"]) <= {"base", "head"},
                "frame_observed")
    if "forced_settings" in meta:
        forced = meta["forced_settings"]
        require(isinstance(forced, dict) and all(re.fullmatch(SETTING_NAME, name) and isinstance(value, str)
                                                 and re.fullmatch(SETTING_VALUE, value) for name, value in forced.items()),
                "forced_settings")
    if "sides" in meta:
        sides = meta["sides"]
        require(isinstance(sides, dict) and set(sides) == set(SIDES), "sides")
        for side, own in sides.items():
            require(set(own) == {"settings", "records", "mission_sha256", "worker_pbos"}, f"{side} setup")
            require(isinstance(own["settings"], dict) and not set(own["settings"]) & set(meta["forced_settings"])
                    and all(re.fullmatch(SETTING_NAME, name) and isinstance(value, str)
                            and re.fullmatch(SETTING_VALUE, value) for name, value in own["settings"].items()),
                    f"{side} settings")
            require(own["records"] in (None, "on", "trace", "off"), f"{side} records")
            require(re.fullmatch(SHA256, own["mission_sha256"]), f"{side} mission_sha256")
            require(isinstance(own["worker_pbos"], list) and len(own["worker_pbos"]) == len(meta["worker_pbos"])
                    and all(re.fullmatch(SHA256, p) for p in own["worker_pbos"]), f"{side} worker_pbos")
        require(any(side_setup(meta, side) for side in SIDES), "sides without a setup")
    for key in ("settings_observed", "settings_overridden", "defaults_differ"):
        require(isinstance(meta.get(key, {}), dict), key)
    require(meta["scenarios"], "empty scenarios")
    for key, case in meta["scenarios"].items():
        require(re.fullmatch(r"[\w.-]+/[\w.-]+", key), "scenario name")
        for field in ("seconds", "trials"):
            require(type(case[field]) is int and case[field] > 0, f"{key} {field}")
    options = meta["options"]
    for field in ("repeat", "jobs", "workers"):
        require(type(options[field]) is int and options[field] > 0, field)
    require(type(options["no_build"]) is bool, "no_build")
    require(options["timeout"] is None or type(options["timeout"]) is int, "timeout")
    require(isinstance(meta["worker_pbos"], list) and meta["worker_pbos"]
            and all(re.fullmatch(SHA256, p) for p in meta["worker_pbos"]), "worker_pbos")
    count = len(meta["worker_pbos"]) * 2
    require(options["workers"] == min(options["jobs"], count), "workers")
    for key in ("python", "hemtt"):
        version = meta["environment"][key]
        require(version is None or re.fullmatch(r"\d+(?:\.\d+)+", version), key)
    for key in ("arma", "cba"):
        versions = meta["environment"][key]
        require(isinstance(versions, list) and len(versions) == count
                and all(v is None or re.fullmatch(r"\d+(?:\.\d+)+", v) for v in versions), key)


def validate_clock(path: Path, meta: dict) -> None:
    """An accepted mission needs exactly one good measurement for every assigned scenario."""
    if "clock" not in meta:
        require(not path.name.startswith(ACCELERATED_PREFIX), "missing accelerated clock record")
        return
    clock = meta["clock"]
    require(isinstance(clock, dict), "clock")
    scale, fps = clock["time_scale"], clock["server_fps"]
    require(type(scale) is int and scale in (1, 2), "time_scale")
    require(path.name.startswith(ACCELERATED_PREFIX) == accelerated(meta), "accelerated run prefix")
    require(type(fps) is int and 5 <= fps <= 1000, "server_fps")
    require(type(clock["idle_client"]) is bool and (fps <= 60 or clock["idle_client"]), "idle_client")
    census = clock["census"]
    require(isinstance(census, dict) and set(census) == {"base", "head"}
            and all(isinstance(c, dict) and (scale == 2 or not c) for c in census.values()), "clock census")
    plan = json.loads((path / "plan.json").read_text(encoding="utf-8"), object_pairs_hook=unique_fields)
    require(isinstance(plan, list) and len(plan) == len(meta["worker_pbos"]), "clock mission plan")
    pending = {(side, pair) for side in census for pair in range(1, len(plan) + 1)}
    require(isinstance(clock["missions"], list), "clock missions")
    for m in clock["missions"]:
        side, pair = m["side"], m["pair"]
        require(type(pair) is int and (side, pair) in pending, "clock mission assignment")
        pending.remove((side, pair))
        require(isinstance(m["reasons"], list) and all(isinstance(r, str) and r.strip() for r in m["reasons"]),
                "clock exclusion reasons")
        require(isinstance(m["scenarios"], list), "clock scenarios")
        if m["reasons"]:
            continue
        require(scale == 1 or census[side], "missing compensation census")
        keys = [s["benchmark"] + "/" + s["scenario"] for s in m["scenarios"]]
        require(sorted(keys) == sorted(plan[pair - 1]) and keys, "clock scenario assignments")
        for s in m["scenarios"]:
            require(not clock_reasons(clock, s), f"accepted clock measurements for {side}-s{pair}")
    require(not pending, "missing clock missions")
    if (meta["builds"]["base"]["mod_sha256"] == meta["builds"]["head"]["mod_sha256"]
            and census["base"] and census["head"]):
        require(census["base"] == census["head"], "compensation census differs for identical builds")


def read_manifest(path: Path) -> dict | None:
    """Only old unmarked directories can be legacy. A broken bundle is unusable."""
    manifest = path / MANIFEST
    report = path / "report.md"
    if not manifest.exists() and not manifest.is_symlink():
        if (path.name.startswith(("ab1-", ACCELERATED_PREFIX))
                or (report.exists() and MARKER in report.read_text(encoding="utf-8"))):
            raise ValueError(f"{path.name}: missing required {MANIFEST}")
        return None
    try:
        data = json.loads(manifest.read_text(encoding="utf-8"), object_pairs_hook=unique_fields)
        require(set(data) == {"version", "run_id", "metadata", "files"}, "manifest fields")
        require(type(data["version"]) is int and data["version"] == manifest_version(data["metadata"]),
                "or unsupported version")
        require(data["run_id"] == path.name, "run_id (preserve the original directory name)")
        require(set(data["files"]) == set(INPUTS), "file list")
        for name in INPUTS:
            require(file_digest(path / name) == data["files"][name], f"{name} SHA-256")
        lines = report.read_text(encoding="utf-8").splitlines()
        require([line for line in lines if line.startswith(MARKER)] == [marker(data)], "report metadata binding")
        validate_metadata(data["metadata"])
        validate_clock(path, data["metadata"])
        if accelerated(data["metadata"]):
            require(lines and lines[0] == ACCELERATED_WARNING, "accelerated report label")
    except (KeyError, TypeError, AttributeError, ValueError, OSError) as error:
        raise ValueError(f"{path.name}/{MANIFEST}: {error}") from error
    return data
