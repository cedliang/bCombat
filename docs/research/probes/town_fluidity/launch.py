"""Run town missions on Altis: one fresh dedicated server per mission, arms balanced inside each block."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from functools import partial
import gzip
import hashlib
import json
import os
from pathlib import Path
import random
import re
import shutil
import subprocess
import sys
import tempfile
import threading
from types import SimpleNamespace
from unittest.mock import patch

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[3] / "tools"))
import run_tests as harness
import slots

# Two names can share a revision. Their difference shows what the fixture does to identical bytes.
ARMS = {
    "v125": "527e4d9",
    "master": "5f6d839",
    "combined": "f65a95a",
    "again": "f65a95a",
    # Later orders only: the same squads travelling in AWARE.
    "combined_aware": "f65a95a",
    # Long strides in combat, on top of the combined build. The leader's pause was 12 s by default at this revision.
    # The second leaves his stops to Arma altogether.
    "strides": "99febf8",
    "strides_rest": "99febf8",
    "strides_20": "99febf8",
    # Before it told an ordered COMBAT from the engine's own alarm.
    "strides_alarm": "6a40580",
    # Plans and follows again before a leg that runs into a wall. Tried and left out.
    "strides_again": "1b40102",
    "strides_again_paths": "1b40102",
    # The same builds with every path logged. See paths.sqf.
    "strides_paths": "99febf8",
    "combined_paths": "f65a95a",
    "v125_paths": "527e4d9",
    # The first version, whose leader waited for a man more than 25 m back.
    "strides_gap": "2e68e9e",
    # Mission-only swaps of the two recovery helpers. See swap.sqf.
    "v125_nohelper": "527e4d9",
    "combined_helper": "f65a95a",
    "combined_leader": "f65a95a",
    "combined_neither": "f65a95a",
    "combined_oldonly": "f65a95a",
    # COMBAT only when the engine switches to it by itself.
    "v125_nocall": "527e4d9",
    "combined_nocall": "f65a95a",
    "native": None,
}
SQF = ("server.sqf", "survey.sqf", "sight.sqf", "observe.sqf", "travel.sqf", "aware.sqf", "contact.sqf", "swap.sqf", "fluid.sqf", "mode.sqf", "challenge.sqf", "march.sqf", "paths.sqf", "routes.sqf")


def revision(arm):
    """Prototypes (p_...) are mission-only changes on the combined build. fluid.sqf rejects a name it does not know."""
    return ARMS["combined"] if arm.startswith("p_") else ARMS[arm]


def slotted(mod, arm, root):
    """p_slot<percent>[L]... runs with a config addon next to the build. L includes the leader's own place."""
    found = re.match(r"p_slot(\d+)(L?)", arm)
    if not found:
        return mod
    copy, source = root / f"mod-{found[0]}", root / f"src-{found[0]}"
    if not copy.exists():
        shutil.copytree(mod, copy)
        source.mkdir()
        (source / "config.cpp").write_bytes(slots.config(int(found[1]) / 100, bool(found[2])))
        harness.pack_pbo(source, copy / "addons/town_slots.pbo", prefix="town_slots")
    return copy


def start(argv, **kwargs):
    """Altis mission name, read-only game volume and no network for our own containers only."""
    argv = list(argv)
    if argv[:2] == ["docker", "run"]:
        argv = [a.replace("mpmissions/bcombat_test.VR.pbo", "mpmissions/bcombat_test.Altis.pbo") for a in argv]
        volume, = [i for i, a in enumerate(argv) if a.endswith(":/arma3/server")]
        argv[volume] += ":ro"
        argv[2:2] = ["--pull=never", "--network=none"]
    return subprocess.Popen(argv, **kwargs)


def overlays(sources, scene, arm, block):
    files = dict(sources)
    files["initServer.sqf"] = files.pop("server.sqf")
    files["params.sqf"] = json.dumps([scene, arm, block, block]).encode()
    # The v1.25 recovery helper, byte for byte, for the arm that puts it back.
    old = harness._git("show", f"{ARMS['v125']}:addons/main/lib/maintenance.sqf")
    files["helper125.sqf"] = (old[old.index("bcombat_fnc_unstuck_unit = {"):old.index("bcombat_fnc_can_chase_pos")]).encode()
    # Stock settings for every build. Drop the suite's own override and its init snapshot.
    description = (harness.MISSION_SRC_DIR / "description.ext").read_bytes()
    files["description.ext"] = description.split(b"class Extended_InitPost_EventHandlers")[0]
    files["cba_settings.sqf"] = b""
    return files


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("scene", choices=["survey", "sight", "travel", "aware", "contact", "mode", "challenge", "march"])
    parser.add_argument("--arms", nargs="+", default=["v125", "master", "combined", "again"])
    parser.add_argument("--start", type=int, default=1)
    parser.add_argument("--blocks", type=int, default=1)
    parser.add_argument("-j", "--jobs", type=int, default=4)
    parser.add_argument("--timeout", type=int, default=900)
    args = parser.parse_args()
    args.image, args.volume, args.verbose = harness.DEFAULT_IMAGE, harness.DEFAULT_VOLUME, False
    harness.check_docker_available()
    if not harness.docker_volume_exists(args.volume):
        parser.error("missing seeded volume")
    args.directory.mkdir(parents=True, exist_ok=True)
    # Read once, so an edit during a long run can neither split it nor mislabel it.
    sources = {name: (HERE / name).read_bytes() for name in SQF if (HERE / name).is_file()}
    fixture = {name: hashlib.sha256(data).hexdigest() for name, data in sources.items()}
    proxy = SimpleNamespace(**vars(subprocess))
    proxy.Popen = start
    harness.save_test_weights = lambda *a, **k: None
    lock = threading.Lock()
    with tempfile.TemporaryDirectory(prefix="town-") as tmp, patch.object(harness, "subprocess", proxy):
        root = Path(tmp)
        cfg = root / "server.cfg"
        config = harness.SERVER_CFG_PATH.read_bytes()
        assert config.count(b"bcombat_test.VR") == 1
        cfg.write_bytes(config.replace(b"bcombat_test.VR", b"bcombat_test.Altis"))
        checkout = harness.ab_checkout()
        builds = {}
        for ref in {revision(a) for a in args.arms}:
            if ref is None:
                mod = root / "empty"
                mod.mkdir()
                builds[ref] = (mod, None)
            else:
                build = harness._prepare_ab_build(f"b{ref}", ref, root, checkout, no_build=False)
                builds[ref] = (build.mod_dir, build.provenance())
        plan = []
        for block in range(args.start, args.start + args.blocks):
            order = list(args.arms)
            random.Random(f"{args.scene}-{block}").shuffle(order)
            plan += [(block, arm) for arm in order]
        print(len(plan), "missions", plan, flush=True)

        def run(item):
            block, arm = item
            name = f"{args.scene}-{block:02d}-{arm}"
            out = args.directory / f"{name}.rpt.gz"
            if out.exists():
                print("keeping", out, flush=True)
                return True
            files = overlays(sources, args.scene, arm, block)
            pbo = root / f"{name}.pbo"
            harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
            mod, provenance = builds[revision(arm)]
            with lock:
                mod = slotted(mod, arm, root)
            spec = harness.ShardSpec(1, ["test_probe"], False, 0)
            began = datetime.now(timezone.utc).isoformat()
            load = os.getloadavg()[0]
            result, = harness.dispatch(args, f"town{os.getpid()}-{block}-{arm.replace('_', '')}",
                                       [(spec, pbo, None, mod)], server_cfg=cfg)
            ok = result.report.is_success()
            meta = dict(scene=args.scene, arm=arm, revision=revision(arm), block=block, build=provenance, ok=ok,
                        began=began, load=[load, os.getloadavg()[0]], elapsed=result.elapsed, boot=result.boot_seconds,
                        errors=result.report.script_errors[:5], failed=result.report.failed,
                        timed_out=result.report.timed_out, checkout=checkout,
                        fixture=fixture)
            # Failed missions keep their own name so that a rerun never hides them.
            if not ok:
                out = args.directory / f"{name}.failed-{datetime.now():%H%M%S}.rpt.gz"
            with gzip.open(out, "wt") as f:
                f.write(json.dumps(meta) + "\n" + "".join(result.captured_lines))
            pbo.unlink()
            with lock:
                print(out.name, "ok" if ok else f"FAILED {result.report.failed} {result.report.script_errors[:2]}",
                      f"{result.elapsed:.0f}s", flush=True)
            return ok

        with ThreadPoolExecutor(args.jobs) as pool:
            done = list(pool.map(run, plan))
    print(sum(done), "of", len(done), "missions completed")
    return int(not all(done))


if __name__ == "__main__":
    sys.exit(main())
