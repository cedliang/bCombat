"""Record serial worker results without changing mission content or admission."""
from contextlib import contextmanager
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import threading
import time
from unittest.mock import patch

from harness_scheduler import cpu_ticks


def file_hash(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


@contextmanager
def record_workers(harness, path):
    """Save a JSON line per fresh process, including failures, outside the RPT."""
    path.parent.mkdir(parents=True, exist_ok=True)
    run = harness._run_single_shard
    slots = Path("/tmp") / f"bcombat-workers-{os.getuid()}"
    head = harness._git("rev-parse", "HEAD")
    baseline = harness._git("rev-parse", "527e4d9")
    with path.open("x", encoding="utf-8") as output:
        def measured(spec, **kwargs):
            active = []
            load = []
            stop = threading.Event()

            def sample():
                while True:
                    active.append(len(list(slots.glob("slot-*"))))
                    load.append(os.getloadavg()[0])
                    if stop.wait(2):
                        return

            obs = dict(ref=head, baseline=baseline, run=kwargs["run_id"],
                       label=kwargs.get("label"), tests=spec.tests, hc=spec.use_hc,
                       mission=file_hash(kwargs["pbo_path"]), timeout=kwargs["timeout"],
                       start=datetime.now(timezone.utc).isoformat())
            monitor = threading.Thread(target=sample, daemon=True)
            monitor.start()
            begin = time.monotonic()
            total, idle = cpu_ticks()
            try:
                result = run(spec, **kwargs)
                obs.update(worker=result.container_name, elapsed=result.elapsed, boot=result.boot_seconds,
                           timings=result.timings, timed_out=result.report.timed_out,
                           passed=result.report.passed, failed=result.report.failed,
                           skipped=result.report.skipped, errors=len(result.report.script_errors))
                return result
            finally:
                t, i = cpu_ticks()
                stop.set()
                monitor.join()
                obs.update(end=datetime.now(timezone.utc).isoformat(), seconds=time.monotonic() - begin,
                           busy=1 - (i - idle) / max(t - total, 1), max_slots=max(active), samples=len(active),
                           load_start=load[0], load_max=max(load))
                print(json.dumps(obs, sort_keys=True), file=output, flush=True)

        with patch.object(harness, "_run_single_shard", measured):
            yield
