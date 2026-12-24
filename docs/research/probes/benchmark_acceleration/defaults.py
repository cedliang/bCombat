"""Compare ordinary A/B inputs and all unpacked mission bytes across two checkouts."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / "tools"))
import run_tests as h


def check(path):
    doc = h.artifacts.read_manifest(path)
    meta = doc["metadata"]
    assert "clock" not in meta
    fields = {key: meta[key] for key in ("mission_sha256", "server_cfg_sha256", "frame", "scenarios")}
    fields["plan"] = doc["files"]["plan.json"]
    fields["mods"] = [b["pbo_sha256"] for b in meta["builds"].values()]
    workers = {}
    with tempfile.TemporaryDirectory() as temp:
        for pbo in sorted(path.glob("bench-*.pbo")):
            dst = Path(temp) / pbo.name
            subprocess.run(["hemtt", "utils", "pbo", "unpack", str(pbo), str(dst)],
                           check=True, stdout=subprocess.DEVNULL, env=h._hemtt_env())
            workers[h.artifacts.file_digest(pbo)] = h.artifacts.tree_digest(dst)
    fields["unpacked"] = [workers[sha] for sha in meta["worker_pbos"]]
    return fields


if __name__ == "__main__":
    base, candidate = map(Path, sys.argv[1:])
    one, two = check(base), check(candidate)
    assert one == two, (one, two)
    print(json.dumps(one, indent=2))
