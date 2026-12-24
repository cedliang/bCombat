"""One build, one feature on or off at a time, all arms at the same moment in fresh missions.

    python3 docs/research/probes/far_away_decisions/run.py ARM@SCENE [ARM@SCENE ...] --blocks N
        [--jobs 8] [--fps 30|60] [--seed N] [--first N] [--name NAME]

ARM is a key of ARMS, several joined by + to combine them. SCENE is a key of SCENES. A block is one server for each
ARM@SCENE given, in a shuffled order. Naming the same one twice in a block gives the same-build control: the second is
labelled ARM#2. Each server is a fresh mission with one scenario.

The scenes run in full detail unless the arm says `far`. The settings file holds what the arm forces and nothing else, so
everything else is a shipped default. The server logs what it ran with, and a mission that ran with anything else fails.
off.sqf switches off what has no setting of its own, observer.sqf logs. Nothing under tools/ or addons/ is changed.
It queues itself (tools/arma_queue.py status). Read the logs with read.py.
"""
import argparse
import hashlib
import json
from pathlib import Path
import random
import sys
import tempfile
import uuid

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[3] / "tools"))
import run_tests as harness  # noqa: E402

BUILD = "d8aa46d"  # master on 24 December 2026, the addon of this branch
FULL = {"bcombat_degradation_distance": "-1"}
ARMS = {  # name: (forced settings, switched off in the mission)
    "on": ({}, ()),
    "far": ({"bcombat_degradation_distance": "1250"}, ()),
    "initiative": ({"bcombat_allow_initiative": "false"}, ()),
    "trips": ({}, ("trips",)),
    "steady": ({"bcombat_allow_steady_travel": "false"}, ()),
    "strides": ({"bcombat_allow_long_strides": "false"}, ()),
    "renewal": ({}, ("renewal",)),
    "cover": ({"bcombat_allow_cover": "false"}, ()),
    "fireback": ({"bcombat_allow_fire_back": "false", "bcombat_allow_fire_back_group": "false"}, ()),
    "pause": ({}, ("pause",)),
    "bridge": ({}, ("bridge",)),  # switches nothing off: the renewal also runs with Long Strides on, while the squad's alarm is up
    "prone": ({"bcombat_stance_prone_min_distance": "250"}, ()),  # nobody closer than that is ordered down; the enemies stand at 170 and 200 m
}
SCENES = {  # key: (benchmark, scenario, seconds, trials)
    "stride": ("bench_stride", "stride_pause", 75, 4),  # as checked in; lane 3 lies outside the VR map
    "contact": ("bench_stride", "stride_pause", 75, 4),  # CONTACT below
    "advance": ("bench_advance", "advance_normal", 125, 2),
    "advance_damage": ("bench_advance", "advance_normal_damage", 90, 2),
}

# The stride scene with opponents in every lane and all lanes on the map: 0 YELLOW and 1 RED on bare ground, as lanes 2 and 3
# of the checked-in scene, 2 YELLOW and 3 RED with the walls of its lane 1.
CONTACT = [
    ("[1400 + 3000 * _lane, 3100, 0]", "[1000 + 2000 * _lane, 3100, 0]"),
    ('["YELLOW","RED"] select (_lane == 3)', '["YELLOW","RED"] select (_lane mod 2 == 1)'),
    ("if (_lane == 1) then {", "if (_lane >= 2) then {"),
    ("\t\tif (_lane >= 2) then {\n\t\t\tprivate _other", "\t\tif (true) then {\n\t\t\tprivate _other"),
]


def resolve(name):
    forced, off = dict(FULL), []
    for part in name.split("+"):
        settings, switched = ARMS[part]
        forced.update(settings)
        off += switched
    return forced, off


def mission_files(arm, scene):
    """What this server's mission has in place of the checked-in files."""
    source = harness.MISSION_SRC_DIR
    forced, off = resolve(arm)
    bench, scenario = SCENES[scene][:2]
    added = f"\nFAD_off = {json.dumps(off)};\n".encode() + (HERE / "off.sqf").read_bytes() + (HERE / "observer.sqf").read_bytes()
    files = {}
    if scene == "contact":
        text = (source / "bench/bench_stride.sqf").read_text()
        for old, new in reversed(CONTACT):  # The opponents' condition first: the walls get the same words.
            assert text.count(old) == 1, old
            text = text.replace(old, new)
        files["bench/bench_stride.sqf"] = text.encode()
    return files | {
        "bench/helpers.sqf": (source / "bench/helpers.sqf").read_bytes() + added,
        "cba_settings.sqf": harness.render_settings_file(forced),
        "bench_manifest.sqf": json.dumps([[bench, scenario]]).encode(),
        "test_manifest.sqf": harness.render_test_manifest([bench]),
    }


def save(meta, result, out):
    """Write the log of one mission under its description. False when it cannot be used."""
    rows = harness.parse_bench_rows(result.captured_lines)
    forced = {k: v for k, v in meta["forced"].items() if v != "1250"}
    wrong = harness.settings_problems(harness.parse_settings(result.captured_lines), forced, ["/".join(SCENES[meta["scene"]][:2])])
    if not any(f"[FAD] off {json.dumps(meta['off'], separators=(',', ':'))}" in line.replace('""', '"') for line in result.captured_lines):
        wrong.append("the mission did not log what it switched off")
    meta.update(ok=result.report.is_success() and len(rows) == SCENES[meta["scene"]][3] and not wrong,
                started=result.started_utc, finished=result.finished_utc)
    (out / f"{meta['tag']}.rpt").write_text(json.dumps(meta) + "\n" + "".join(result.captured_lines))
    if not meta["ok"]:
        print(f"{meta['tag']} FAILED: {len(rows)} rows, {result.report.failed}, {result.report.script_errors[:3]}, {wrong}")
    return meta["ok"]


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("servers", nargs="+", metavar="ARM@SCENE")
    parser.add_argument("--blocks", type=int, default=1)
    parser.add_argument("--first", type=int, default=0, help="number of the first block, to extend an earlier run")
    parser.add_argument("--jobs", type=int, default=8)
    parser.add_argument("--fps", type=int, default=30, choices=[30, 60])
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--name", default="")
    args = parser.parse_args()
    listed, seen = [], {}
    for item in args.servers:
        arm, _, scene = item.partition("@")
        if scene not in SCENES or any(part not in ARMS for part in arm.split("+")):
            parser.error(f"unknown {item}")
        seen[item] = seen.get(item, 0) + 1
        listed.append((arm, scene, arm if seen[item] == 1 else f"{arm}#{seen[item]}"))
    run_id = "fad-" + (args.name + "-" if args.name else "") + uuid.uuid4().hex[:8]
    out = harness.TEST_OUT_DIR / "far_away_decisions" / run_id
    out.mkdir(parents=True)
    harness.check_docker_available()

    with tempfile.TemporaryDirectory(prefix="bcombat-fad-") as temp:
        root = Path(temp)
        checkout = harness.ab_checkout()
        build = harness._prepare_ab_build("mod", BUILD, root, checkout, no_build=False)
        cfg = root / "server.cfg"
        cfg.write_text(harness.SERVER_CFG_PATH.read_text() + (f"\nidleFPSLimit = {args.fps};\n" if args.fps != 30 else ""))
        packed, tasks, metas = {}, [], []
        longest = max(SCENES[scene][2] for _, scene, _ in listed)
        for block in range(args.first, args.first + args.blocks):
            order = list(listed)
            random.Random(f"{args.seed}/{block}").shuffle(order)
            for arm, scene, label in order:
                if (arm, scene) not in packed:
                    files = mission_files(arm, scene)
                    digest = hashlib.sha256(b"".join(k.encode() + b"\0" + v for k, v in sorted(files.items()))).hexdigest()
                    pbo = root / f"p{len(packed)}" / "fad.VR.pbo"
                    harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
                    packed[arm, scene] = pbo, digest
                pbo, digest = packed[arm, scene]
                # The same weight for every server keeps the shuffled order.
                spec = harness.ShardSpec(len(tasks) + 1, [SCENES[scene][0]], False, float(longest))
                tag = f"b{block:02d}-{label.replace('#', '_').replace('+', '.')}-{scene}"
                tasks.append((spec, pbo, tag, build.mod_dir))
                metas.append(dict(run=run_id, block=block, arm=label, scene=scene, fps=args.fps, seed=args.seed, build=build.revision,
                                  forced=resolve(arm)[0], off=resolve(arm)[1], mission_sha=digest, checkout=checkout["revision"],
                                  dirty=checkout["dirty"], tag=tag))
        ns = argparse.Namespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME, verbose=False, timeout=longest * 2 + 240,
                                jobs=str(args.jobs))
        bad = 0
        # Whole blocks at a time, enough to fill the jobs. The logs of a finished group survive when the run is cut off.
        size = len(listed) * -(-args.jobs // len(listed))
        for at in range(0, len(tasks), size):
            results = harness.dispatch(ns, run_id, tasks[at:at + size], server_cfg=cfg, max_live=args.jobs)
            for meta, result in zip(metas[at:at + size], results):
                bad += not save(meta, result, out)
    print(f"{run_id}: {len(tasks) - bad} of {len(tasks)} missions passed, logs in {out.relative_to(harness.REPO_ROOT)}")
    return int(bad > 0)


if __name__ == "__main__":
    sys.exit(main())
