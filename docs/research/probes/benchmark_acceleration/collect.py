"""Launch one simultaneous experiment step through the A/B runner. See README.md."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import random
import shutil
import sys
import tempfile
import threading
from unittest.mock import patch

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
sys.path.insert(0, str(ROOT / "tools"))
import run_tests as h

MASTER = "ee20d0a"
MODES = {"A": (1, 30), "B": (1, 60), "C": (1, 60), "D": (2, 60), "E": (2, 120)}
SEED = 241226


def route_fixture(dest):
    """Run just the original dense portion and patient control, always on the server."""
    shutil.copytree(h.MISSION_SRC_DIR, dest)
    src = HERE.parent / "sweep_and_routes"
    (dest / "probes").mkdir()
    shutil.copyfile(src / "common.sqf", dest / "probes/common.sqf")
    init = dest / "initServer.sqf"
    marker = "private _bench = [\n"
    assert init.read_text().count(marker) == 1
    init.write_text(init.read_text().replace(marker, marker + '\t["bench_routes", "bench\\bench_routes.sqf"],\n'))
    text = (src / "routes.sqf").read_text()
    first = text.index('for "_i" from 1 to _n do')
    last = text.index("{ private _g = group _x;", first)
    text = text[:first] + text[last:]
    marker = '["dense", _rows, _free] call CM_report;'
    assert text.count(marker) == 1
    text = text.replace(marker, marker + '''
    [count _rows == 120, "dense course completed"] call BCT_assertTrue;
    ["dense", 0, [["walks", count _rows], ["checksum", _sum], ["unanswered",
        { !(_x select 0) && { (_x select 1) == "" } } count _rows]]] call BCB_emit;
    { diag_log text ("[CM] " + _x) } forEach CM_out;''')
    header = r'''call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _scenarios = [
    ["dense", 400, 1, []]
];
if !(["dense"] call BCB_runScenario) exitWith {};
[[2400,3000,0],120] call {
'''
    (dest / "bench/bench_routes.sqf").write_text(header + text + "\n};\n")


def commands(step):
    if step == 1:
        builds = {"aa": (MASTER, MASTER)}
        bench, scene, repeats = "bench_routes", "dense", 1
    elif step == 2:
        builds = {"aa": ("72629aa", "72629aa"), "ab": ("72629aa", "6eb6de8")}
        bench, scene, repeats = "bench_steady_travel", "travel_ambush", 10
    else:
        builds = {"aa": (MASTER, MASTER), "ab": ("527e4d9", MASTER)}
        bench, scene, repeats = "bench_teamfight", "broken_ground_24v24_w,broken_ground_24v24_e", 5
    for mode in ("BDE" if step == 3 else "ABCDE"):
        speed, fps = MODES[mode]
        for arm, (base, head) in builds.items():
            yield mode + arm, ["ab", "--base", base, "--head", head, "-k", bench, "--scenario", scene,
                               "--repeat", str(repeats), "-j", "2", "--randomize-order", "--order-seed",
                               str(SEED + step), "--time-scale", str(speed), "--server-fps", str(fps)]


class Cohort:
    """Reserve a complete block. Never let a fast arm start the next pair on its own."""

    def __init__(self, folder, commands):
        self.folder = folder
        self.keys = list(commands)
        # The panels were collected under the scheduler of the time, which held every checkout to one process a
        # logical CPU while a fast worker lived. The queue's quiet mode stands in for it and is not rehearsed here.
        self.gate = h.Admission()
        self.gate.quiet = True
        self.lock = threading.Lock()
        self.cancel = threading.Event()
        self.barrier = threading.Barrier(len(commands), action=self.reserve)
        self.wave = 0
        self.tickets = {}
        self.costs = {}

    def reserve(self):
        costs = [self.costs[k] for k in self.keys for _ in range(2)]
        # A shared host seldom frees 28 slots on the same tick. Hold real
        # tickets for the next launches, charged as booting until ready.
        # Serialize partial reservations so two collectors cannot deadlock.
        tickets = []
        host = h.Capacity(*h.resources())
        if sum(costs) > min(host.live, host.cpus):
            raise RuntimeError("This host cannot fit a simultaneous block")
        with h.exclusive(self.gate.root / "benchmark-block"):
            try:
                for i in range(sum(costs)):
                    tickets.extend(self.gate.acquire([1]))
                    print(f"Next block reserved {i+1}/{sum(costs)} processes", flush=True)
            except BaseException:
                for ticket in tickets:
                    self.gate.release(ticket)
                raise
        slots = iter(tickets)
        self.tickets = {key: [[next(slots) for _ in range(self.costs[key])] for _ in range(2)]
                        for key in self.keys}
        self.wave += 1
        cap = h.Capacity(*h.resources())
        with (self.folder / "capacity.jsonl").open("a") as out:
            print(json.dumps(dict(wave=self.wave, cpus=cap.cpus, total=cap.total, available=cap.available,
                                  reserve=cap.reserve, processes=sum(costs))), file=out)
        print(f"Block {self.wave}: reserved {sum(costs)} processes together", flush=True)

    def run(self, key, argv):
        args = h.build_parser().parse_args(argv)
        args.panel_key = key
        try:
            return h.cmd_ab(args)
        finally:
            self.barrier.abort()

    def dispatch(self, args, run_id, tasks, *, paired, server_cfg, world, pair_order):
        key = args.panel_key
        self.costs[key] = 1 + int(args.clock["idle_client"])
        (self.folder / key).write_text(run_id + "\n")
        results = [None] * len(tasks)
        output = h.TEST_OUT_DIR / "ab" / run_id

        def worker(index, tickets, order):
            def ready():
                for ticket in tickets:
                    self.gate.ready(ticket)
            spec, pbo, label, mod = tasks[index]
            try:
                assert 1 + int(spec.use_hc) == self.costs[key]
                result = h._run_single_shard(
                    spec, run_id=run_id, pbo_path=pbo, label=label, mod_dir=mod,
                    timeout=h.shard_timeout(args.timeout, spec.est_weight, h.DEFAULT_AB_TIMEOUT, 120),
                    image=args.image, volume=args.volume, verbose=False, server_cfg=server_cfg,
                    multi_shard=True, print_lock=self.lock, cancel_event=self.cancel, world=world,
                    limit_fps=args.limit_fps, clock=args.clock,
                    on_ready=ready, launch_index=order)
                results[index] = result
                (output / f"{label}.log").write_text("".join(result.captured_lines))
                if any("[BC_CLOCK] refused " in line for line in result.captured_lines):
                    raise RuntimeError(f"clock refused in {run_id}/{label}")
                if args.time_scale == 2:
                    import benchmark_clock
                    _, scenes, errors = benchmark_clock.parse(result.captured_lines)
                    if errors or any(x["mission_s"] / x["real_s"] < 1.5 and not x["lost"] for x in scenes):
                        raise RuntimeError(f"verify acceleration in {run_id}/{label}: {errors}")
            finally:
                for ticket in tickets:
                    self.gate.release(ticket)

        with ThreadPoolExecutor(2) as pool:
            for i, (pair, offsets) in enumerate(pair_order):
                self.barrier.wait()
                jobs = [pool.submit(worker, 2*pair + offset, ticket, 2*i + j)
                        for j, (offset, ticket) in enumerate(zip(offsets, self.tickets[key]), 1)]
                for job in jobs:
                    job.result()
        return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("step", type=int, choices=[1, 2, 3])
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=False)
    entries = list(commands(args.step))
    random.Random(SEED + args.step).shuffle(entries)
    (args.out / "commands.json").write_text(json.dumps(dict(entries), indent=2))
    cohort = Cohort(args.out, dict(entries))
    request = h.benchmark_clock_request

    def connected_control(opts):
        clock = request(opts)
        if opts.panel_key.startswith("C"):
            clock["idle_client"] = True  # Research-only control at exactly 60.
        return clock

    with tempfile.TemporaryDirectory() as tmp:
        if args.step == 1:
            fixture = Path(tmp) / "mission"
            route_fixture(fixture)
            h.MISSION_SRC_DIR = fixture
            h.INIT_SERVER_PATH = fixture / "initServer.sqf"
        with patch.object(h, "dispatch", cohort.dispatch), patch.object(h, "benchmark_clock_request", connected_control):
            with ThreadPoolExecutor(len(entries)) as pool:
                jobs = [pool.submit(cohort.run, key, argv) for key, argv in entries]
                codes = [job.result() for job in jobs]
    return max(codes)


if __name__ == "__main__":
    sys.exit(main())
