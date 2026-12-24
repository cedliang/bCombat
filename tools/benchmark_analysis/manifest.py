"""Versioned A/B provenance. Hash original bytes and canonical metadata, never host paths."""

from __future__ import annotations

import hashlib
import json
from pathlib import Path
import re

from .tables import TABLE_SUM

INPUTS = ("rows.csv", "plan.json", "report.md")
MANIFEST = "manifest.json"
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
    limit = "1000 on the server, none on the client" if frame["limit_fps"] is None else frame["limit_fps"]
    return f"idle cap {idle} · -limitFPS {limit}{' · step trace' if frame['step_trace'] else ''}"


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


def settings_lines(meta: dict) -> list[str]:
    """What a run's settings were: forced for the whole mission, then changed by each scenario, as its servers logged."""
    lines = ["settings · " + describe_forced(forced_settings(meta))
             + ("" if "forced_settings" in meta else " (not recorded, inferred from the run's age)")]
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
    return (f"{MARKER} v1 · {data['run_id']} · "
            f"{digest([data['metadata'], data['files']['rows.csv'], data['files']['plan.json']])}")


def publish(path: Path, report: str, metadata: dict) -> str:
    validate_metadata(metadata)
    data = {"version": 1, "run_id": path.name, "metadata": metadata,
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
    for key in ("settings_observed", "defaults_differ"):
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


def read_manifest(path: Path) -> dict | None:
    """Only old unmarked directories can be legacy. A broken bundle is unusable."""
    manifest = path / MANIFEST
    report = path / "report.md"
    if not manifest.exists() and not manifest.is_symlink():
        if path.name.startswith("ab1-") or (report.exists() and MARKER in report.read_text(encoding="utf-8")):
            raise ValueError(f"{path.name}: missing required {MANIFEST}")
        return None
    try:
        data = json.loads(manifest.read_text(encoding="utf-8"), object_pairs_hook=unique_fields)
        require(set(data) == {"version", "run_id", "metadata", "files"}, "manifest fields")
        require(type(data["version"]) is int and data["version"] == 1, "or unsupported version")
        require(data["run_id"] == path.name, "run_id (preserve the original directory name)")
        require(set(data["files"]) == set(INPUTS), "file list")
        for name in INPUTS:
            require(file_digest(path / name) == data["files"][name], f"{name} SHA-256")
        lines = report.read_text(encoding="utf-8").splitlines()
        require([line for line in lines if line.startswith(MARKER)] == [marker(data)], "report metadata binding")
        validate_metadata(data["metadata"])
    except (KeyError, TypeError, AttributeError, ValueError, OSError) as error:
        raise ValueError(f"{path.name}/{MANIFEST}: {error}") from error
    return data
