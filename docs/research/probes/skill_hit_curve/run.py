"""One firing-range mission on a disposable dedicated server.

    python3 docs/research/probes/skill_hit_curve/run.py CASE [--log PATH] [--difficulty NAME] [--server-fps N] [--seed N]

CASE is a JSON file of cases/ (see README.md): the arm (`native`, no mods at all, or `bcombat`, CBA and the build of
--ref), whether a Headless Client joins, and the cells. Every cell is one combination of range and skill value with
`n` shooters. The lanes of all cells are shuffled over the waves and the firing positions from the seed, so that the
cells share the server's load and the ground. Launch through the shared queue: one server process, two with a client.

The launcher follows docs/research/probes/fire_effect/run.py of the fire-effect study.
"""
import argparse
import hashlib
import json
from pathlib import Path
import random
import re
import sys
import tempfile
import uuid

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[3] / "tools"))
import run_tests as harness  # noqa: E402

SLOTS = 112  # 14 columns by 8 rows, see server.sqf


def schedule(case, seed):
    rng = random.Random(seed)
    kinds = {"aim": [], "spot": []}
    for c in case["cells"]:
        base = dict(kind="aim", sub="aimingAccuracy", cover="open", posture="MIDDLE", who="west", owner="srv", act="still", watch=False, aim=-1) | c
        base.setdefault("beh", "AWARE" if base["kind"] == "spot" else "COMBAT")
        # What differs from the main table's scene goes to the end of the cell's name.
        extra = [base["beh"]] * ("beh" in c) + [base["act"]] * (base["act"] != "still") + ["watch"] * base["watch"] + [f"aim {base['aim']}"] * (base["aim"] >= 0)
        for r in base["ranges"]:
            for v in base["values"]:
                cell = "/".join(str(x) for x in (base["kind"], base["sub"], v, r, base["cover"], base["posture"], base["who"], base["owner"]))
                cell += "".join("/" + x for x in extra)
                kinds[base["kind"]] += [(cell, base, r, v)] * base["n"]
    lanes, wave, cells = [], 0, {}
    for kind, todo in kinds.items():  # spotting waves hold no shot, so nobody there hears one
        rng.shuffle(todo)
        waves = -(-len(todo) // SLOTS)
        for w in range(waves):
            part = todo[w::waves]
            for slot, (cell, b, r, v) in zip(rng.sample(range(SLOTS), len(part)), part):
                i = len(lanes)
                cells[i] = cell
                lanes.append([wave, slot, i, b["kind"], r, b["sub"], v, b["cover"], b["posture"], b["who"], b["owner"], b["beh"], b["act"], b["watch"], b["aim"]])
            wave += 1
    return lanes, cells, wave


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("case", type=Path)
    ap.add_argument("--ref", default="67a037c", help="bCombat build for the bcombat arm (cached by commit)")
    ap.add_argument("--log", type=Path)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--difficulty", default="Regular", help="difficulty of the mission in a copy of the harness's server.cfg")
    ap.add_argument("--server-fps", type=int, help="idleFPSLimit in that copy; without it the engine holds 30")
    ap.add_argument("--dry", action="store_true", help="print the plan and stop")
    args = ap.parse_args()
    case = json.loads(args.case.read_text())
    lanes, cells, waves = schedule(case, args.seed)
    seconds = case.get("seconds", 30)
    print(f"{args.case.stem}: {len(set(cells.values()))} cells, {len(lanes)} lanes, {waves} waves, about {waves * (seconds + 10) / 60:.0f} min", flush=True)
    if args.dry:
        return 0
    native, hc = case.get("arm", "native") == "native", bool(case.get("hc"))
    params = json.dumps([case.get("arm", "native"), args.case.stem, seconds, case.get("wall", "Land_CncBarrier_F"), case.get("wallGap", 1), case.get("wallLift", 0), hc, lanes])
    files = {
        "initServer.sqf": (HERE / "server.sqf").read_bytes(),
        "shc_common.sqf": (HERE / "common.sqf").read_bytes(),
        "shc_params.sqf": params.encode(),
        "cba_settings.sqf": b"",  # drop the test-only settings file: shipped defaults
        # Drop the test-only init probe, which reads bCombat globals.
        "description.ext": (harness.MISSION_SRC_DIR / "description.ext").read_bytes().split(b"class Extended_InitPost_EventHandlers")[0],
    }
    if native:
        mods = 'MODS="workshop/450814997;mods/@bcombat"'
        assert harness.CONTAINER_LAUNCH_SCRIPT.count(mods) == 1
        harness.CONTAINER_LAUNCH_SCRIPT = harness.CONTAINER_LAUNCH_SCRIPT.replace(mods, 'MODS=""')
    run_id = "shc-" + uuid.uuid4().hex[:8]
    log = args.log or harness.TEST_OUT_DIR / "skill_hit_curve" / f"{args.case.stem}-{args.difficulty}-{args.seed}-{run_id}.rpt"
    if log.exists():
        ap.error(f"{log} exists")
    log.parent.mkdir(parents=True, exist_ok=True)
    digest = hashlib.sha256(b"\0".join(k.encode() + v for k, v in sorted(files.items())))
    timeout = int(waves * (seconds + 14) * 1.5 + 240)
    ns = argparse.Namespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME, verbose=False, timeout=timeout, jobs="1")
    harness.check_docker_available()
    with tempfile.TemporaryDirectory(prefix="bcombat-shc-") as temp:
        root = Path(temp)
        if native:
            mod, build = root / "empty", "none"
            mod.mkdir()
        else:
            built = harness._prepare_ab_build("bcombat", args.ref, root, harness.ab_checkout(), no_build=False)
            mod, build = built.mod_dir, built.revision
        cfg = harness.SERVER_CFG_PATH.read_text()
        cfg, n = re.subn(r'difficulty = "\w+";', f'difficulty = "{args.difficulty}";', cfg)
        assert n == 1
        if args.server_fps:
            cfg += f"\nidleFPSLimit = {args.server_fps};\n"
        server_cfg = root / "server.cfg"
        server_cfg.write_text(cfg)
        meta = dict(case=args.case.stem, arm=case.get("arm", "native"), hc=hc, build=build, difficulty=args.difficulty, server_fps=args.server_fps, seed=args.seed,
                    overlays=digest.hexdigest(), checkout=harness._git("rev-parse", "HEAD"), run_id=run_id, cells=cells)
        pbo = root / "probe.VR.pbo"
        harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
        spec = harness.ShardSpec(1, ["test_probe"], hc, timeout / 2)
        result, = harness.dispatch(ns, run_id, [(spec, pbo, None, mod)], server_cfg=server_cfg)
    log.write_text(json.dumps(meta) + "\n" + "".join(result.captured_lines))
    report = harness.merge_reports([result], expected_tests=spec.tests)
    ok = report.is_success() and report.passed == spec.tests and not report.skipped
    print(f"{log}: {result.elapsed:.0f}s, boot {result.boot_seconds}, {len(report.script_errors)} script errors, {'PASS' if ok else 'FAIL'}")
    if not ok:
        print(report)
        print("".join(result.captured_lines[-15:]))
    return int(not ok)


if __name__ == "__main__":
    sys.exit(main())
