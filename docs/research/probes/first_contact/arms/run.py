"""First-contact arms on disposable dedicated servers: bCombat, parts of it, its fallback, and Arma's own soldiers.

    python3 docs/research/probes/first_contact/arms/run.py LAUNCH[:N] [LAUNCH[:N] ...] --set A|C|NAMES
        [--fps 30|60] [--scene cover_200|cover_80_lethal|open_80_lethal|...]
        [--mode YELLOW|RED] [--waves 4] [--jobs 8] [--out DIR]

LAUNCH is what the server starts with, N how many missions:
  native   no mods at all
  off      CBA and bCombat, with bcombat_enable forced off by the mission's settings file before any soldier exists
  mixed    CBA and bCombat at the shipped defaults; the arms of --set share every mission
Each mission fights --waves waves of nine squads. arms.sqf describes the scene and the arms. The bCombat build is that
of --ref, unmodified; the probe's own addon (addon_config.cpp) sits next to it and only adds soldier classes.
Start it through the shared queue. Read the logs with read_arms.py.
"""
import argparse
import hashlib
import json
from pathlib import Path
import sys
import tempfile
import uuid

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[4] / "tools"))
import run_tests as harness  # noqa: E402

SETS = {
    # Cover setting on: what each state of the mod does.
    "A": (True, ["N", "X", "B", "XB", "FAR", "B-b02", "N", "X", "B"]),
    # Cover setting off, as in the study's comparison at rest: one thing cut at a time.
    "C": (False, ["B", "N", "B-skill", "B-stance", "B-fire", "B-danger", "B-level", "B-all", "B-b02", "XB", "B"]),
}
SCENES = {"cover_200": ("cover", 200), "cover_80": ("cover", 80), "hidden_120": ("hidden", 120), "open_200": ("open", 200), "cover_300_lethal": ("cover", 300),
          # The ambushers can be killed.
          "cover_200_lethal": ("cover", 200), "cover_80_lethal": ("cover", 80), "open_200_lethal": ("open", 200),
          # They can be killed, and they advance on the squad.
          "advance_200_lethal": ("cover", 200),
          # Close contact elsewhere: no cover, walls that hide a standing man, an enemy who advances, as many of them as us.
          "open_80_lethal": ("open", 80), "tall_80_lethal": ("tall", 80), "advance_80_lethal": ("cover", 80),
          "six_80_lethal": ("cover", 80)}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("launch", nargs="+")
    parser.add_argument("--set", default="A", help="A, C, or a comma-separated list of arms (cover on; prefix with ! for off)")
    parser.add_argument("--fps", type=int, default=30, choices=[30, 60])
    parser.add_argument("--scene", default="cover_200", choices=SCENES)
    parser.add_argument("--mode", default="YELLOW", choices=["YELLOW", "RED"], help="combat mode of the squads")
    parser.add_argument("--window", type=float, default=20)
    parser.add_argument("--waves", type=int, default=4)
    parser.add_argument("--lanes", type=int, default=9, choices=range(1, 10), help="fields per wave; fewer for the costly smoke scene")
    parser.add_argument("--jobs", type=int, default=8)
    parser.add_argument("--first", type=int, default=0, help="number of the first mission, to extend an earlier run")
    parser.add_argument("--ref", default="67a037c")
    parser.add_argument("--out", type=Path)
    args = parser.parse_args()
    cover, arms = SETS.get(args.set) or (not args.set.startswith("!"), args.set.lstrip("!").split(","))
    kind, distance = SCENES[args.scene]
    run_id = "fca-" + uuid.uuid4().hex[:8]
    out = args.out or harness.TEST_OUT_DIR / "first_contact_arms" / run_id
    out.mkdir(parents=True)
    harness.check_docker_available()

    # One launch script serves every server: a mod folder without bCombat means no mods.
    mods = 'MODS="workshop/450814997;mods/@bcombat"'
    script = harness.CONTAINER_LAUNCH_SCRIPT
    assert script.count(mods) == 1
    harness.CONTAINER_LAUNCH_SCRIPT = script.replace(
        mods, 'if [ -d mods/@bcombat/addons ]; then ' + mods + '; else MODS=""; fi')
    # dispatch() starts as many servers as the host holds. The queue ticket allows --jobs.
    capacity = harness.Capacity

    class Limited(capacity):
        live = property(lambda self: min(args.jobs, capacity.live.fget(self)))

    harness.Capacity = Limited

    desc = (harness.MISSION_SRC_DIR / "description.ext").read_bytes().split(b"class Extended_InitPost_EventHandlers")[0]
    with tempfile.TemporaryDirectory(prefix="bcombat-fca-") as temp:
        root = Path(temp)
        built = harness._prepare_ab_build("bcombat", args.ref, root, harness.ab_checkout(), no_build=False)
        harness.pack_pbo(root_addon(root), built.mod_dir / "addons" / "bct_arms.pbo", prefix="bct_arms")
        empty = root / "empty"
        empty.mkdir()
        cfg = root / "server.cfg"
        cfg.write_text(harness.SERVER_CFG_PATH.read_text() + (f"\nidleFPSLimit = {args.fps};\n" if args.fps != 30 else ""))
        tasks, metas, number = [], [], args.first
        for item in args.launch:
            launch, _, count = item.partition(":")
            if launch not in ("native", "off", "mixed"):
                parser.error(f"unknown launch {launch}")
            names = {"native": ["N"], "off": ["X"]}.get(launch, arms)
            for _ in range(int(count or 1)):
                quoted = ", ".join(f'"{a}"' for a in names)
                params = (f'["{launch}", {number}, {args.fps}, ["{kind}", {distance}, {args.window}, {args.lanes}, {str(args.scene.endswith("_lethal")).lower()}, "{args.mode}", {str(args.scene.startswith("advance")).lower()}, {6 if args.scene.startswith("six") else 3}], [{quoted}], '
                          f'{args.waves}, {str(cover).lower()}]')
                files = {
                    "initServer.sqf": (HERE / "server.sqf").read_bytes(),
                    "fca_arms.sqf": (HERE / "arms.sqf").read_bytes(),
                    "fca_params.sqf": params.encode(),
                    # Shipped defaults: the test mission's own settings file forces a 0.2 s burst.
                    "cba_settings.sqf": b"force bcombat_enable = false;\n" if launch == "off" else b"",
                    "description.ext": desc,
                }
                digest = hashlib.sha256(b"".join(k.encode() + b"\0" + v for k, v in sorted(files.items()))).hexdigest()
                pbo = root / f"m{number}" / "probe.VR.pbo"
                harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
                spec = harness.ShardSpec(number + 1, ["test_probe"], False, 60 + args.waves * 45.0)
                tasks.append((spec, pbo, f"m{number}", empty if launch == "native" else built.mod_dir))
                metas.append(dict(run=run_id, mission=number, launch=launch, fps=args.fps, scene=args.scene, mode=args.mode, cover=cover, arms=names,
                                  waves=args.waves, lanes=args.lanes, window=args.window, build=None if launch == "native" else built.revision, mission_sha=digest,
                                  checkout=harness._git("rev-parse", "HEAD")))
                number += 1
        ns = argparse.Namespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME, verbose=False, timeout=900, jobs=str(args.jobs))
        results = harness.dispatch(ns, run_id, tasks, server_cfg=cfg)
        bad = 0
        for (spec, *_), meta, result in zip(tasks, metas, results):
            report = harness.merge_reports([result], expected_tests=spec.tests)
            ok = report.is_success() and report.passed == spec.tests and not report.skipped
            meta["ok"] = ok
            (out / f"m{meta['mission']:03d}-{meta['launch']}.rpt").write_text(json.dumps(meta) + "\n" + "".join(result.captured_lines))
            if not ok:
                bad += 1
                print(f"mission {meta['mission']} FAILED ({len(report.script_errors)} script errors)")
                print(report)
                print("".join(result.captured_lines[-8:]))
    print(f"{run_id}: {len(tasks) - bad} of {len(tasks)} missions passed; logs in {out}")
    return int(bad > 0)


def root_addon(root):
    folder = root / "bct_arms"
    folder.mkdir()
    (folder / "config.cpp").write_bytes((HERE / "addon_config.cpp").read_bytes())
    return folder


if __name__ == "__main__":
    sys.exit(main())
