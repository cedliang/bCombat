"""Run benchmark scenes on several builds, with bCombat off and without mods, all at the same moment.

    python3 docs/research/probes/true_arma_arms/run.py ARM@SCENE [ARM@SCENE ...] --blocks N
        [--jobs 8] [--fps 30|60] [--burst 1.5|0.2] [--seed N] [--name NAME]

ARM is BUILD, or BUILD-off for that build with bcombat_enable forced off before any soldier exists, or `none` for a
server started without any mod. SCENE is a key of SCENES, or several joined by + to run in that order in one mission.
A block is one server for each ARM@SCENE given, in a shuffled order. Naming the same one twice in a block gives the
same-build control: the second is labelled ARM#2. Each server is a fresh mission with the benchmark's own trials.

Nothing under tools/ is changed. The benchmark files are those of this checkout, except bench_combat_order, which is
read from the hand-back's branch. observer.sqf is added to every arm, plain.sqf to the arms where nobody runs bCombat.
The settings file is empty, so bCombat runs its shipped defaults, unless --burst or an -off arm says otherwise.
It queues itself (tools/arma_queue.py status). Read the logs with read_arms.py.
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

BUILDS = {
    "old": "67a037c",        # v1.29: the fallback stops soldiers outside bCombat's scope
    "true": "73df3ae",       # v1.29 with the fallback fix (claude/fallback_scope)
    "handback": "28bd50b",   # the combat hand-back (claude/combat_handback); its base differs from v1.29 only in the version number
}
ORDER = "bench_combat_order"
SCENES = {  # key: (benchmark, scenario, seconds, trials)
    "after": (ORDER, "after_contact", 175, 4),
    "after_plain": (ORDER, "after_contact_vanilla", 175, 4),
    "ambush": (ORDER, "lull_ambush", 150, 4),
    "ambush_plain": (ORDER, "lull_ambush_vanilla", 150, 4),
    "hidden": (ORDER, "lull_hidden", 150, 4),
    "contact": ("bench_contact", "vanilla_200m", 45, 3),
    "lull": ("bench_lull", "vanilla_180m_damage", 120, 2),
    "cover_holds": ("bench_fighting_from_cover", "hold_geometry", 45, 7),
    "cover_walks": ("bench_fighting_from_cover", "approach_and_recover", 40, 4),
}


def mission_files(arm, scenes, burst):
    """What this server's mission has in place of the checked-in files."""
    source = harness.MISSION_SRC_DIR
    plain = arm == "none" or arm.endswith("-off")
    init = (source / "initServer.sqf").read_text()
    anchor = "private _bench = [\n"
    assert init.count(anchor) == 1
    init = init.replace(anchor, f'{anchor}\t["{ORDER}", "bench\\{ORDER}.sqf"],\n')
    path = f"tools/test_harness/bcombat_test.VR/bench/{ORDER}.sqf"
    settings = ("force bcombat_enable = false;\n" if arm.endswith("-off") else "") + (
        f"force bcombat_suppressive_fire_duration_infantry = {burst};\n" if burst != 1.5 else "")
    manifest = [list(SCENES[s][:2]) for s in scenes]
    return {
        "initServer.sqf": init.encode(),
        f"bench/{ORDER}.sqf": (harness._git("show", f"{BUILDS['handback']}:{path}") + "\n").encode(),
        "bench/helpers.sqf": (source / "bench/helpers.sqf").read_bytes() + (HERE / "observer.sqf").read_bytes(),
        "tests/helpers.sqf": (source / "tests/helpers.sqf").read_bytes() + ((HERE / "plain.sqf").read_bytes() if plain else b""),
        "cba_settings.sqf": settings.encode(),
        # Without CBA its handler class would be an unknown entry, and the benchmarks do not use the probe in it.
        "description.ext": (source / "description.ext").read_bytes().split(b"class Extended_InitPost_EventHandlers")[0],
        "bench_manifest.sqf": json.dumps(manifest).encode(),
        "test_manifest.sqf": harness.render_test_manifest(list(dict.fromkeys(b for b, _ in manifest))),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("servers", nargs="+", metavar="ARM@SCENE")
    parser.add_argument("--blocks", type=int, default=1)
    parser.add_argument("--first", type=int, default=0, help="number of the first block, to extend an earlier run")
    parser.add_argument("--jobs", type=int, default=8)
    parser.add_argument("--fps", type=int, default=30, choices=[30, 60])
    parser.add_argument("--burst", type=float, default=1.5, choices=[1.5, 0.2], help="riflemen's suppressive burst; 0.2 is the test mission's")
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--name", default="")
    args = parser.parse_args()
    listed, seen = [], {}
    for item in args.servers:
        arm, _, scene = item.partition("@")
        scenes = scene.split("+")
        if (arm != "none" and arm.removesuffix("-off") not in BUILDS) or any(s not in SCENES for s in scenes):
            parser.error(f"unknown {item}")
        seen[item] = seen.get(item, 0) + 1
        listed.append((arm, scenes, arm if seen[item] == 1 else f"{arm}#{seen[item]}"))
    run_id = "taa-" + (args.name + "-" if args.name else "") + uuid.uuid4().hex[:8]
    out = harness.TEST_OUT_DIR / "true_arma_arms" / run_id
    out.mkdir(parents=True)
    harness.check_docker_available()

    # One launch script serves every server: a mod folder without bCombat means no mods.
    mods = 'MODS="workshop/450814997;mods/@bcombat"'
    script = harness.CONTAINER_LAUNCH_SCRIPT
    assert script.count(mods) == 1
    harness.CONTAINER_LAUNCH_SCRIPT = script.replace(
        mods, 'if [ -d mods/@bcombat/addons ]; then ' + mods + '; else MODS=""; fi')

    with tempfile.TemporaryDirectory(prefix="bcombat-taa-") as temp:
        root = Path(temp)
        checkout = harness.ab_checkout()
        built = {name: harness._prepare_ab_build(name, BUILDS[name], root, checkout, no_build=False)
                 for name in dict.fromkeys(a.removesuffix("-off") for a, *_ in listed if a != "none")}
        empty = root / "empty"
        empty.mkdir()
        cfg = root / "server.cfg"
        cfg.write_text(harness.SERVER_CFG_PATH.read_text() + (f"\nidleFPSLimit = {args.fps};\n" if args.fps != 30 else ""))
        packed, tasks, metas = {}, [], []
        longest = max(sum(SCENES[s][2] for s in scenes) for _, scenes, _ in listed)
        for block in range(args.first, args.first + args.blocks):
            order = list(listed)
            random.Random(f"{args.seed}/{block}").shuffle(order)
            for arm, scenes, label in order:
                key = (arm == "none" and "none" or arm.partition("-")[2], tuple(scenes))
                if key not in packed:
                    files = mission_files(arm, scenes, args.burst)
                    digest = hashlib.sha256(b"".join(k.encode() + b"\0" + v for k, v in sorted(files.items()))).hexdigest()
                    pbo = root / f"p{len(packed)}" / "taa.VR.pbo"
                    harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
                    packed[key] = pbo, digest
                pbo, digest = packed[key]
                build = built.get(arm.removesuffix("-off"))
                benches = list(dict.fromkeys(SCENES[s][0] for s in scenes))
                # The same weight for every server keeps the shuffled order.
                spec = harness.ShardSpec(len(tasks) + 1, benches, False, float(longest))
                tag = f"b{block:02d}-{label.replace('#', '_')}-{'_'.join(scenes)}"
                tasks.append((spec, pbo, tag, build.mod_dir if build else empty))
                metas.append(dict(run=run_id, block=block, arm=label, scenes=scenes, fps=args.fps, burst=args.burst, seed=args.seed,
                                  build=build.revision if build else None, mission_sha=digest, checkout=checkout["revision"],
                                  dirty=checkout["dirty"], tag=tag))
        ns = argparse.Namespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME, verbose=False, timeout=longest * 2 + 240,
                                jobs=str(args.jobs))
        results = harness.dispatch(ns, run_id, tasks, server_cfg=cfg, max_live=args.jobs)
        bad = 0
        for (spec, *_), meta, result in zip(tasks, metas, results):
            report = result.report
            rows = harness.parse_bench_rows(result.captured_lines)
            expected = sum(SCENES[s][3] for s in meta["scenes"])
            meta.update(ok=report.is_success() and len(rows) == expected, started=result.started_utc, finished=result.finished_utc)
            (out / f"{meta['tag']}.rpt").write_text(json.dumps(meta) + "\n" + "".join(result.captured_lines))
            if not meta["ok"]:
                bad += 1
                print(f"{meta['tag']} FAILED: {len(rows)} of {expected} rows, {report.failed}, {report.script_errors[:3]}")
    print(f"{run_id}: {len(tasks) - bad} of {len(tasks)} missions passed, logs in {out.relative_to(harness.REPO_ROOT)}")
    return int(bad > 0)


if __name__ == "__main__":
    sys.exit(main())
