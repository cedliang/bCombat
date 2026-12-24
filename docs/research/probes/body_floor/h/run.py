"""Replay each build in a new VR mission, one at a time. Keep the author logs separate."""
import argparse
from pathlib import Path
import subprocess
import sys

here = Path(__file__).resolve().parent
cli = argparse.ArgumentParser(description=__doc__)
cli.add_argument("--out", type=Path, default=Path(".hemttout/test/body-h"))
cli.add_argument("--read", action="store_true", help="only recount existing logs")
args = cli.parse_args()
if not args.read:
    for arm in ("plain", "mod"):
        for fps in (30, 60):
            log = args.out / f"{arm}{fps}.rpt"
            subprocess.run([sys.executable, here.parent / "launch.py", here / "probe.sqf", log,
                            "--fps", str(fps), *(["--mod"] if arm == "mod" else [])], check=True)
subprocess.run([sys.executable, here / "recount.py", args.out], check=True)
