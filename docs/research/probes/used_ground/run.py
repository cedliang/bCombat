"""Run lanes.sqf: a first scene on a piece of ground, a cleanup, and then squads that walk over it.

    python3 docs/research/probes/used_ground/run.py PANEL [--repeat 4] [--arms mod,none] [--jobs 2] [--name NAME] [--build REV]

PANEL is a key of PANELS. Every repeat is one fresh mission of each arm (and reset) with the panel's cases, shuffled over
nine lanes. `mod` is bCombat at REV on its shipped settings with CBA, `none` a server without any mod. Start it through the shared
queue. Read the logs with read.py.
"""
import argparse
import json
from pathlib import Path
import random
import sys
import tempfile
import uuid

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[3] / "tools"))
import run_tests as harness  # noqa: E402

BENCH = "bench_used_ground"
NEAR = [[0, 0], [-900, 0], [-600, 0], [-300, 0], [-150, 0], [150, 0], [300, 0], [600, 0], [900, 0], [0, -600], [0, -300], [0, 300]]
FAR = [[0, 0], [-1050, 0], [-900, 0], [-750, 0], [-600, 0], [-450, 0], [450, 0], [600, 0], [750, 0], [900, 0], [1050, 0], [0, -900], [0, 150]]


def same(names, waits):
    """Cases by name: (first scene, cleanup, second side). A trailing digit repeats a case."""
    kinds = {"killed": ("full", "killed"), "dead": ("full", "dead"), "all": ("full", "all"), "forget": ("full", "forget"),
             "guer": ("full", "bench", "guer"), "east": ("full", "bench", "east"), "eastsilent": ("silent", "bench", "east")}
    return [(n, *(kinds.get(n.rstrip("0123456789"), (n.rstrip("0123456789"), "bench")) + ("west",))[:3], waits) for n in names.split()]


PANELS = {  # panel: (cases, offsets, resets), a mission of each arm for each reset
    "leftovers": (same("none full nodeath contact silent killed all guer east", [0, 180]), NEAR, ["none"]),
    "knowledge": (same("none silent unknown walk corpses forget dead eastsilent full", [0, 60]), NEAR, ["none"]),
    "reset": (same("none1 none2 full1 full2 full3 silent1 silent2 silent3 contact", [0, 75]), NEAR, ["none", "groups", "centers", "friend", "skip"]),
    "behaviour": ([(first + mood.lower(), first, "bench", "west", [0, 60], mood) for first, mood in (
        ("none", "AWARE"), ("none", "CARELESS"), ("none", "COMBAT"), ("full", "CARELESS"), ("full", "SAFE"), ("full", "COMBAT"),
        ("silent", "CARELESS"), ("silent", "SAFE"), ("silent", "COMBAT"))], NEAR, ["none"]),
    "moved": ([(n, f, c, "west", [0, 60]) for n, f, c in [("none", "none", "bench"), ("full", "full", "bench"), ("silent", "silent", "bench"),
               ("fullmoved1", "full", "moved"), ("fullmoved2", "full", "moved"), ("silentmoved1", "silent", "moved"), ("silentmoved2", "silent", "moved"),
               ("silentseen1", "silent", "movedseen"), ("silentseen2", "silent", "movedseen")]], NEAR, ["none"]),
    "after": ([(n, f, c, "west", [0, 60]) for n, f, c in [("none", "none", "bench"), ("full", "full", "bench"),
               ("fullkilledstay1", "full", "killedstay"), ("fullkilledstay2", "full", "killedstay"), ("fullgonestay", "full", "gonestay"),
               ("silentkilledstay", "silent", "killedstay"), ("silentgonestay", "silent", "gonestay"),
               ("silentmovedstay1", "silent", "movedstay"), ("silentmovedstay2", "silent", "movedstay")]], NEAR, ["none"]),
    "release": ([(f"{c}{s}", "silent", c, "west", [0, 60], "AWARE", s) for c, s in [("kill", 1), ("kill", 5), ("kill", 15), ("kill", 30),
                 ("killall", 15), ("widow", 15), ("join", 15), ("bury", 15)]] + [("silent", "silent", "bench", "west", [0, 60])], NEAR, ["none"]),
    "witness": ([(n, f, c, side, [0, 60], "AWARE", s) for n, f, c, side, s in [
        ("silent", "silent", "bench", "west", 0), ("witness5", "silent", "witness", "west", 5), ("both5", "silent", "both", "west", 5),
        ("both5east", "silent", "both", "east", 5), ("kill5east", "silent", "kill", "east", 5), ("fullkill5", "full", "kill", "west", 5),
        ("fullkill15", "full", "kill", "west", 15), ("captive15", "silent", "captive", "west", 15), ("join60", "silent", "join", "west", 60)]], NEAR, ["none"]),
    "distance": (same("none1 none2 full1 full2 full3 full4 silent1 silent2 silent3", [0]), FAR, ["none"]),
    "long": (same("none1 none2 full1 full2 east1 silent1 silent2 silent3 contact", [0, 600, 1200, 1800]), NEAR, ["none"]),
}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("panel", choices=list(PANELS))
    parser.add_argument("--repeat", type=int, default=4)
    parser.add_argument("--first", type=int, default=0)
    parser.add_argument("--arms", default="mod,none")
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--build", default="956b3c3")
    parser.add_argument("--name", default="")
    args = parser.parse_args()
    cases, offsets, resets = PANELS[args.panel]
    assert len(cases) <= 9
    run_id = f"ug-{args.name or args.panel}-{uuid.uuid4().hex[:8]}"
    out = harness.TEST_OUT_DIR / "used_ground" / run_id
    out.mkdir(parents=True)
    harness.check_docker_available()
    # A mod folder without bCombat means a server without mods.
    mods = 'MODS="workshop/450814997;mods/@bcombat"'
    assert harness.CONTAINER_LAUNCH_SCRIPT.count(mods) == 1
    harness.CONTAINER_LAUNCH_SCRIPT = harness.CONTAINER_LAUNCH_SCRIPT.replace(
        mods, 'if [ -d mods/@bcombat/addons ]; then ' + mods + '; else MODS=""; fi')
    source = harness.MISSION_SRC_DIR
    init = (source / "initServer.sqf").read_text()
    anchor = "private _bench = [\n"
    assert init.count(anchor) == 1
    seconds = 190 + max(max(c[4]) for c in cases) + 40
    with tempfile.TemporaryDirectory(prefix="bcombat-ug-") as temp:
        root = Path(temp)
        checkout = harness.ab_checkout()
        build = harness._prepare_ab_build("mod", args.build, root, checkout, no_build=False)
        empty = root / "empty"
        empty.mkdir()
        tasks, metas = [], []
        for rep in range(args.first, args.first + args.repeat):
            lanes = list(cases)
            random.Random(f"ug/{args.panel}/{rep}").shuffle(lanes)
            for arm, reset in [(a, r) for r in resets for a in args.arms.split(",")]:
                tag = f"r{rep:02d}-{arm}" + (f"-{reset}" if len(resets) > 1 else "")
                pbo = root / tag / "ug.VR.pbo"
                stand_in = "" if arm == "mod" else (HERE.parent / "true_arma_arms/plain.sqf").read_text()
                harness.pack_pbo(source, pbo, overrides={
                    "initServer.sqf": init.replace(anchor, f'{anchor}\t["{BENCH}", "bench\\{BENCH}.sqf"],\n').encode(),
                    f"bench/{BENCH}.sqf": (HERE / "lanes.sqf").read_bytes(),
                    "used_ground_cases.sqf": json.dumps(lanes).encode(),
                    "used_ground_mode.sqf": json.dumps([offsets, reset]).encode(),
                    "tests/helpers.sqf": (source / "tests/helpers.sqf").read_bytes() + stand_in.encode(),
                    "cba_settings.sqf": b"",
                    "description.ext": (source / "description.ext").read_bytes().split(b"class Extended_InitPost_EventHandlers")[0],
                    "bench_manifest.sqf": json.dumps([[BENCH, "ug"]]).encode(),
                    "test_manifest.sqf": harness.render_test_manifest([BENCH]),
                })
                tasks.append((harness.ShardSpec(len(tasks) + 1, [BENCH], False, float(seconds)), pbo, tag, build.mod_dir if arm == "mod" else empty))
                metas.append(dict(run=run_id, rep=rep, arm=arm, reset=reset, build=args.build if arm == "mod" else None, lanes=lanes, checkout=checkout["revision"], dirty=checkout["dirty"]))
        ns = argparse.Namespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME, verbose=False, timeout=seconds * 2 + 240, jobs=str(args.jobs))
        bad = 0
        for (_, _, tag, _), meta, result in zip(tasks, metas, harness.dispatch(ns, run_id, tasks, max_live=args.jobs)):
            meta.update(ok=result.report.is_success() and len(harness.parse_bench_rows(result.captured_lines)) == 1, tag=tag)
            (out / f"{tag}.rpt").write_text(json.dumps(meta) + "\n" + "".join(result.captured_lines))
            if not meta["ok"]:
                bad += 1
                print(f"{tag} FAILED: {result.report.failed} {result.report.script_errors[:3]}")
    print(f"{run_id}: {len(tasks) - bad} of {len(tasks)} missions passed, logs in {out.relative_to(harness.REPO_ROOT)}")
    return int(bad > 0)


if __name__ == "__main__":
    sys.exit(main())
