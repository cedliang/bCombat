"""Optional load check. Start from the disposable plain checkout under taskset."""
import os
from pathlib import Path
import subprocess
import sys

from stage import RUNNER

if __name__ == "__main__":
    mask = sorted(os.sched_getaffinity(0))
    if len(mask) != 12 or sys.argv[1:2] != ["ab"]:
        sys.exit("Run the A/B command under taskset on twelve logical CPUs")
    if subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip() != RUNNER:
        sys.exit("Use the staged runner directory")
    sys.path.insert(0, str(Path.cwd() / "tools"))
    import run_tests

    # Docker workers are not children of the invoking shell. Apply the same mask
    # inside each ephemeral test container before it execs the dedicated server.
    cpus = ",".join(map(str, mask))
    run_tests.CONTAINER_LAUNCH_SCRIPT = (
        f"set -eu\ntaskset -pc {cpus} $$\ngrep '^Cpus_allowed_list:' /proc/self/status\n"
        + run_tests.CONTAINER_LAUNCH_SCRIPT
    )
    sys.exit(run_tests.main())
