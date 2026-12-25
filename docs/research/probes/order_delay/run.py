"""One probe mission on delayed orders. Same arguments as ../fire_order_release/run.py, for the probes of this folder:

    python3 docs/research/probes/order_delay/run.py native|bcombat orders.sqf|walks.sqf|fight.sqf [--params SQF] [--log PATH]
"""
import importlib.util
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("fire_order_run", HERE.parent / "fire_order_release" / "run.py")
runner = importlib.util.module_from_spec(spec)
spec.loader.exec_module(runner)
runner.HERE = HERE

if __name__ == "__main__":
    sys.exit(runner.main())
