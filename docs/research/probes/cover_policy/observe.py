"""Prepare the private Eden folder or rehearse its scene logic on a dedicated server."""
import argparse
from functools import partial
import json
from pathlib import Path
import shutil
import subprocess
from types import SimpleNamespace
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

from audit import HERE, check, runner
from rebuild import export
from run import BASE, PINS, altis_config, altis_worker
from play import identity

SOURCE = HERE / "CoverObservation.VR"
CASES = {"live": 0, "leader": 2, "partner": 2, "apart": 10, "point": 10, "edit": 1, "again": 3, "personal": 3}


def package(folder):
    folder.mkdir(parents=True)
    copied = shutil.copytree(SOURCE, folder / SOURCE.name)
    packed = folder / (SOURCE.name + ".zip")
    with ZipFile(packed, "x") as z:
        for f in sorted(copied.iterdir()):
            info = ZipInfo(f.relative_to(folder).as_posix())
            info.external_attr = 0o100644 << 16
            z.writestr(info, f.read_bytes(), compress_type=ZIP_DEFLATED, compresslevel=9)
    with TemporaryDirectory() as tmp, ZipFile(packed) as z:
        check(z.testzip() is None, packed)
        z.extractall(tmp)
        digest = runner.artifacts.tree_digest(SOURCE)
        check(runner.artifacts.tree_digest(Path(tmp) / SOURCE.name) == digest, packed)
    print(digest, packed, runner.artifacts.file_digest(packed))


def prepare(root, arm, town=False):
    export(BASE, root / "baseline", "tools/test_harness")
    harness = root / "baseline/tools/test_harness"
    mission = harness / "bcombat_test.VR"
    shutil.copytree(SOURCE, mission, dirs_exist_ok=True)
    init = mission / "initServer.sqf"
    rows = []
    for tag, count in CASES.items():
        name = "test_observe_" + tag
        rows.append(f'\t["{name}", "tests\\{name}.sqf"],\n')
        runner.DEFAULT_TEST_WEIGHTS[name] = 145 if town else 90
        n = 6 if town else 2
        who = "roster" if town else "pair"
        (mission / "tests" / f"{name}.sqf").write_text(f'''// No player is connected. Only the rehearsal disables distance degradation.
private _ui = compile preprocessFileLineNumbers "initPlayerLocal.sqf";
private _saved = bcombat_degradation_distance;
bcombat_degradation_distance = -1;
private _result = ["{tag}"] call compile preprocessFileLineNumbers "trial.sqf";
bcombat_degradation_distance = _saved;
[_result select [0,3],[true,{count},true],"initialized, supplied cues and edited the objective"] call BCT_assertEqual;
[count (_result select 3),{n},"original {who} before the turn"] call BCT_assertEqual;
[count (_result select 4),{n},"original {who} after the turn"] call BCT_assertEqual;
[BCP_actors,[],"viewer released"] call BCT_assertEqual;
''')
    registry = "private _tests = [\n"
    src = init.read_text()
    check(src.count(registry) == 1, "test roster")
    init.write_text(src.replace(registry, registry + "".join(rows)))
    runner.MISSION_SRC_DIR = mission
    runner.INIT_SERVER_PATH = init
    runner.SERVER_CFG_PATH = harness / "server.cfg"
    src = root / "mod"
    export(PINS[arm], src)
    runner.run_hemtt_build(src)
    mod = runner.HEMTT_BUILD_DIR = src / ".hemttout/build"
    hashes = identity(mod)
    check(hashes == json.loads((HERE / "pins.json").read_text())["builds"][arm], arm, hashes)
    if town:
        cfg = root / "server.cfg"
        cfg.write_bytes(altis_config())
        runner.SERVER_CFG_PATH = cfg
        # Ordinary test dispatch otherwise uses the VR path bound when the
        # harness module was loaded. A/B freezes and passes its own copy.
        runner.dispatch = partial(runner.dispatch, server_cfg=cfg)
        runner.subprocess = SimpleNamespace(**vars(subprocess))
        runner.subprocess.Popen = altis_worker
    print(json.dumps(dict(build=arm, **({"town":True} if town else {}), revision=PINS[arm], mod=hashes[0], pbo=hashes[1], source=BASE,
                          play=runner.artifacts.tree_digest(SOURCE), mission=runner.artifacts.tree_digest(mission),
                          config=runner.artifacts.file_digest(runner.SERVER_CFG_PATH))), flush=True)


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    mode = cli.add_mutually_exclusive_group(required=True)
    mode.add_argument("--export", type=Path)
    mode.add_argument("--rehearse", choices=list(PINS))
    cli.add_argument("--town", action="store_true", help="Use the separate six-member Altis observation")
    cli.add_argument("--prepare", action="store_true")
    cli.add_argument("--log", type=Path)
    args = cli.parse_args()
    if args.town:
        SOURCE = HERE / "CoverPatrol.Altis"
        CASES = {"streetsA":0, "streetsB":0}
    if args.export:
        package(args.export)
    else:
        with TemporaryDirectory() as folder:
            prepare(Path(folder), args.rehearse, args.town)
            if not args.prepare:
                cmd = ["--no-build", "-k", ",".join("test_observe_" + case for case in CASES),
                       "-j", str(len(CASES)), "--timeout", "240" if args.town else "180"]
                if args.log:
                    check(not args.log.exists(), args.log)
                    cmd += ["--save-log", str(args.log.resolve())]
                print(cmd, flush=True)
                raise SystemExit(runner.main(cmd))
