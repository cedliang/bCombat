"""One scene of this folder on the VR map, each mission fresh, with the lanes and the body tools of the step-and-corner study.

    python3 docs/research/probes/watching_corner/run.py SCENE MISSIONS --fps 60 --plain [--set "A=1;"] [--timeout 900] --out DIR

It hands over to ../step_and_corner/run.py, whose help has all options, with the scenes of this folder put beside that study's.
"""
import importlib.util
from pathlib import Path
import shutil
import sys
import tempfile

HERE = Path(__file__).resolve().parent
STUDY = HERE.parent / "step_and_corner"


def main():
    spec = importlib.util.spec_from_file_location("step_and_corner_run", STUDY / "run.py")
    study = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(study)
    with tempfile.TemporaryDirectory(prefix="watching-corner-") as temp:
        root = Path(temp) / "scenes"
        shutil.copytree(STUDY, root, ignore=shutil.ignore_patterns("__pycache__"))
        for scene in HERE.glob("*.sqf"):
            shutil.copy(scene, root / scene.name)
        study.HERE = root
        return study.main()


if __name__ == "__main__":
    sys.exit(main())
