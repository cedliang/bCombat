"""Run from the clean candidate root. Generate a mission in memory, one fresh server per case."""
import argparse
from functools import partial
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from types import SimpleNamespace
from unittest.mock import patch
import uuid

HERE = Path(__file__).resolve().parent
BASE = "c4c192626997d7969818e45b014b2ad421cff423"
GAME = "6d6039c6fe3d6db28be1b4b7cec8a81198fb4491"
OPENINGS = ("window", "ready", "watch", "low", "lowRev", "stack", "stackRev", "stackLow", "stackLowRev")
WINDOW = {"wall": 36, "group": 54, "lull": 90, "route": 54, **dict.fromkeys(OPENINGS, 36)}


def git(*args, directory=Path.cwd()):
    return subprocess.check_output(["git", *args], cwd=directory, text=True).strip()


def validate():
    if git("rev-parse", "HEAD") != BASE or Path.cwd() != Path(git("rev-parse", "--show-toplevel")):
        sys.exit(f"Run at the root of the disposable {BASE} checkout")
    if git("diff", "--name-only", GAME, "HEAD", "--", "addons", "tools") or git(
        "status", "--porcelain", "--untracked-files=all", "--", "addons", "tools", "docs/research/probes"
    ):
        sys.exit("Runtime, harness or probe helper drift")
    sys.path.insert(0, str(Path.cwd() / "docs/research/probes"))


def run_one(case, log):
    # Only reuse the read-only launcher, bootstrap and readers. The release runner keeps its own pin.
    from run import harness, start_read_only
    from records import read, expected_engine

    scene, setting, level = case.split("_")
    params = ["detail", case, WINDOW[scene], 1, False]
    files = {p.name: p.read_bytes() for p in HERE.glob("*.sqf")}
    files["initServer.sqf"] = Path("docs/research/probes/server.sqf").read_bytes().replace(
        b'"bcombat_allow_cqb_radar", ', b""  # Retired on this candidate.
    )
    files["params.sqf"] = json.dumps(params).encode()
    files["cba_settings.sqf"] = b""
    desc = (harness.MISSION_SRC_DIR / "description.ext").read_bytes()
    files["description.ext"] = desc.split(b"class Extended_InitPost_EventHandlers")[0]
    if level == "trace":
        from observe import generate
        files["trace.sqf"] = generate()
    digest = hashlib.sha256()
    for name, blob in sorted(files.items()):
        digest.update(name.encode() + b"\0" + blob)
    args = SimpleNamespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME,
                           jobs="1", verbose=False, timeout=WINDOW[scene] * 2 + 120)
    if not harness.docker_volume_exists(args.volume):
        sys.exit("Missing seeded test volume")
    active = subprocess.check_output(["docker", "ps", "--format", "{{.Names}}"], text=True)
    if any(name.startswith("bcombat-") for name in active.splitlines()):
        sys.exit("Another test worker active, defer this batch")
    run_id = uuid.uuid4().hex[:8]
    meta = dict(topic="maintenance_decisions", params=params, baseline=BASE, checkout=git("rev-parse", "HEAD"),
                fixture=git("rev-parse", "HEAD", directory=HERE),
                dirty=git("status", "--porcelain", "--", ".", directory=HERE),
                overlays=digest.hexdigest(), expected_engine=expected_engine(), volume=args.volume,
                image=args.image, run=run_id, load=Path("/proc/loadavg").read_text().strip())
    print(log, meta, flush=True)
    proxy = SimpleNamespace(**vars(subprocess))
    proxy.Popen = partial(start_read_only, volume=args.volume)
    with tempfile.TemporaryDirectory(prefix="maintenance-") as temp:
        root = Path(temp)
        mod = harness._prepare_ab_build("pinned", BASE, root, no_build=False).mod_dir
        pbo = root / "probe.VR.pbo"
        harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
        spec = harness.ShardSpec(1, ["test_probe"], False, 0)
        with patch.object(harness, "subprocess", proxy):
            result, = harness.dispatch(args, run_id, [(spec, pbo, None, mod)])
    meta.update(seconds=result.elapsed, boot=result.boot_seconds)
    with log.open("x") as output:
        output.write(json.dumps(meta) + "\n" + "".join(result.captured_lines))
    report = harness.merge_reports([result], expected_tests=spec.tests)
    if not report.is_success() or report.passed != spec.tests or report.skipped:
        sys.exit(f"{log} invalid. Inspect RPT, including {report.script_errors[:2]}")
    _, rows = read(log)
    print(f"{len(rows)} records, elapsed {result.elapsed:.2f}s", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("cases", nargs="+", choices=[
        f"{scene}_{setting}_{level}" for scene in WINDOW
        for setting in (("on", "off", "neither", "haltOnly") if scene in OPENINGS else ("on", "off"))
        for level in ("trace", "sample", "plain")
    ])
    args = parser.parse_args()
    validate()
    args.directory.mkdir(parents=True, exist_ok=True)
    for index, case in enumerate(args.cases, 1):
        log = args.directory / f"{index:02d}-{case}.rpt"
        if log.exists():
            sys.exit(f"Refusing to replace {log}")
        run_one(case, log)


if __name__ == "__main__":
    main()
