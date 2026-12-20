"""Run one attack-authority probe mission on a pinned gameplay build.

Usage (from the checkout root):
    python3 -B docs/research/probes/attack_authority_claude/launch.py CASE --mode native|detail [--cycles N]
        [--window S] [--log PATH] [--build REF]

The research runner checks that addons/ and tools/ in this checkout are unchanged from BASE, then mounts a mod
built from a Git object (never the working tree): BASE by default, or --build REF for an experimental gameplay
commit. The probe's SQF files are packed into a fresh copy of the VR mission.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import run  # noqa: E402  (docs/research/probes/run.py)

# Gameplay identical to 7094277 (verified with git diff on addons/).
BASE = "ceb886e9e97ce8be49ad704b229d7687ddd8e11e"
run.BASE = BASE


def main(argv):
    case = argv[0]
    rest = list(argv[1:])
    build = BASE
    if "--build" in rest:
        i = rest.index("--build")
        build = rest[i + 1]
        del rest[i:i + 2]
    original = run.harness._prepare_ab_build

    def prepare(label, ref, root, *args, no_build=False):
        # run.py predates the checkout argument; it is unused for Git refs.
        if ref == BASE:
            ref = build
        return original(label, ref, root, {}, no_build=no_build)

    run.harness._prepare_ab_build = prepare
    # records.read expects the v1.25 banner and JSON-only rows; aa_read.Mission validates these logs instead.
    run.read = lambda path: None
    print(f"[aa] gameplay build {run.harness._git('rev-parse', build)}", flush=True)
    sys.argv = ["run.py", HERE.name, "--case", case, *rest]
    return run.main()


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
