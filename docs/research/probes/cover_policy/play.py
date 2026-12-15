"""Recreate the unsigned, local playtest copies from exactly the measured Git trees."""
import argparse
import json
import shutil
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

from audit import check, HERE, runner
from rebuild import export
from run import PINS


def identity(root):
    return [runner.artifacts.tree_digest(root), runner.artifacts.file_digest(root / "addons/bcombat_main.pbo")]


def package(folder, arm, pins):
    mod_name = "@bCombat-" + arm
    build = folder / mod_name
    revision = PINS[arm]
    with TemporaryDirectory() as tmp:
        src = Path(tmp) / "src"
        export(revision, src)
        runner.run_hemtt_build(src)
        shutil.copytree(src / ".hemttout/build", build)
    check(identity(build) == pins["builds"][arm], arm, "mod or addon differs")
    packed = folder / (mod_name + ".zip")
    with ZipFile(packed, "x") as z:
        for file in sorted(build.rglob("*")):
            if file.is_file():
                info = ZipInfo(file.relative_to(folder).as_posix())
                info.external_attr = 0o100644 << 16
                z.writestr(info, file.read_bytes(), compress_type=ZIP_DEFLATED, compresslevel=9)
    with TemporaryDirectory() as tmp, ZipFile(packed) as z:
        check(z.testzip() is None, packed)
        z.extractall(tmp)
        check(identity(Path(tmp) / mod_name) == pins["builds"][arm], packed, "extracted identity")
    return dict(label=arm, revision=revision, directory=mod_name, mod=identity(build)[0], pbo=identity(build)[1],
                file=packed.name, zipSHA256=runner.artifacts.file_digest(packed))


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("directory", type=Path)
    p.add_argument("arms", choices=sorted(PINS), nargs="+")
    args = p.parse_args()
    args.directory.mkdir(parents=True)
    pins = json.loads((HERE / "pins.json").read_text())
    records = [package(args.directory, arm, pins) for arm in args.arms]
    (args.directory / "play.json").write_text(json.dumps(records, indent=2) + "\n")
    for record in records:
        print(record["file"], record["revision"], record["zipSHA256"])
