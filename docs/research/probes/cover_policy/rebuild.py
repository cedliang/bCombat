"""Independently reconstruct pinned builds, mission trees and packed worker assignments."""
import argparse
import hashlib
import json
from pathlib import Path
import struct
import subprocess
import tarfile
import tempfile

import run
from audit import check, HERE, runner


def export(revision, destination, *paths):
    archive = destination.with_suffix(".tar")
    subprocess.run(["git", "archive", "-o", str(archive), revision, *paths], cwd=run.ROOT, check=True)
    with tarfile.open(archive) as tar:
        tar.extractall(destination, filter="data")


def build(label):
    """No A/B cache. Rebuild exactly the tracked inputs, including packaging."""
    with tempfile.TemporaryDirectory() as temp:
        root = Path(temp) / "src"
        export(run.PINS[label], root)
        runner.run_hemtt_build(root)
        mod = root / ".hemttout/build"
        return [runner.artifacts.tree_digest(mod), runner.artifacts.file_digest(mod / "addons/bcombat_main.pbo")]


def mission(panel, target, source=None):
    # Standard full-suite comparisons run from the candidate's actual harness.
    if source:
        check(panel == "stock", panel, source)
        export(source, target, "tools/test_harness")
        base = target / "tools/test_harness"
        return base / "bcombat_test.VR", (base / "server.cfg").read_bytes()
    run.wire(panel, target)
    return target, run.altis_config() if panel in run.ALTIS else runner.SERVER_CFG_PATH.read_bytes()


def contents(file):
    """Parse only the uncompressed test PBOS written by the pinned harness."""
    buf = file.read_bytes()
    check(buf[:22] == b"\0sreV" + bytes(17) and buf[-21:] == b"\0" + hashlib.sha1(buf[:-21]).digest(),
          file, "PBO header or checksum")
    offset = 22
    entries = {}
    while buf[offset]:
        end = buf.index(0, offset)
        name = buf[offset:end].decode().replace("\\", "/")
        method, size, reserved, _, packed = struct.unpack_from("<IIIII", buf, end + 1)
        check(method == reserved == 0 and packed == size and name not in entries, file, name)
        entries[name] = size
        offset = end + 21
    check(buf[offset:offset + 21] == bytes(21), file, "terminator")
    offset += 21
    result = {}
    for name, length in entries.items():
        result[name] = buf[offset:offset + length]
        offset += length
    check(offset == len(buf) - 21, file, "payload size")
    return result


def verify_missions(paths, pins):
    checked, files = 0, {}
    with tempfile.TemporaryDirectory() as temp:
        for path in sorted(paths):
            meta = runner.artifacts.read_manifest(path)["metadata"]
            digest = meta["mission_sha256"]
            spec = pins["missions"][digest]
            if digest not in files:
                base, config = mission(spec["panel"], Path(temp) / digest, spec.get("source"))
                check(runner.artifacts.tree_digest(base) == digest, digest, "fixture")
                check(hashlib.sha256(config).hexdigest() == spec["config"], digest, "server")
                files[digest] = {p.relative_to(base).as_posix(): p.read_bytes() for p in base.rglob("*") if p.is_file()}
            check(meta["server_cfg_sha256"] == spec["config"], path)
            pbos = {runner.artifacts.file_digest(f): f for f in path.glob("*.VR.pbo")}
            plan = json.loads((path / "plan.json").read_text())
            check(set(pbos) == set(meta["worker_pbos"]), path, "worker digests")
            for shard, sha in zip(plan, meta["worker_pbos"], strict=True):
                cases = [k.split("/", 1) for k in shard]
                tests = list(dict.fromkeys(k[0] for k in cases))
                expected = dict(files[digest], **{"test_manifest.sqf": runner.render_test_manifest(tests),
                                              "bench_manifest.sqf": json.dumps(cases).encode()})
                check(contents(pbos[sha]) == expected, path, "packed assignment", shard)
                checked += 1
    print(len(files), "mission trees,", checked, "packed assignments")


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("runs", type=Path, nargs="*")
    p.add_argument("--build", action="append", choices=sorted(run.PINS))
    p.add_argument("--all-builds", action="store_true")
    args = p.parse_args()
    pins = json.loads((HERE / "pins.json").read_text())
    for label in sorted(pins["builds"]) if args.all_builds else args.build or []:
        check(build(label) == pins["builds"][label], label, "mounted bytes")
        print("Rebuilt", label, run.PINS[label])
    if args.runs:
        verify_missions(args.runs, pins)


if __name__ == "__main__":
    main()
