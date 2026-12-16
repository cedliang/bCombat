"""Validate manifests and recover the per-run, per-worker raw populations."""
from collections import defaultdict
import csv
import json
from pathlib import Path
import run

runner = run.runner
HERE = Path(__file__).resolve().parent
JOURNALED = {"bench_" + panel for panel in run.PANELS - {"stock", "borrow", "runtime", "holdover", "stack"}}


def check(ok, *detail):
    if not ok:
        raise ValueError(detail)


def journal(lines, marker):
    events = defaultdict(list)
    partial = []
    length = 0
    for line in lines:
        if "[CP_PART] " in line:
            size, offset, chunk = json.loads(line.split("[CP_PART] ", 1)[1].rstrip().removesuffix('"'))
            check(marker == "[POLICY] " and size > 720 and offset == len(partial) and (not partial or length == size)
                  and len(chunk) == min(160, size - offset), "noncontiguous block", line)
            length = size
            partial.extend(chunk)
            if len(partial) < length:
                continue
            payload = "".join(map(chr, partial))
            partial = []
        elif marker in line:
            check(not partial, "missing end of journal block")
            payload = line.split(marker, 1)[1].rstrip().removesuffix('"').replace('""', '"')
        else:
            continue
        scenario, trial, member, index, entry = json.loads(payload)
        sequence = events[scenario, trial, member]
        check(index == len(sequence) and len(entry) == 4 and
              (not sequence or entry[1] >= sequence[-1][1]), "noncontiguous events", line)
        sequence.append(entry)
    check(not partial, "journal ended inside an entry")
    return events


def verified(path, pins):
    """Require the actual worker logs and full mission PBOs, beyond the four review inputs."""
    m = runner.artifacts.read_manifest(path)["metadata"]
    check(not m["checkout"]["dirty"], path, "dirty")
    check("Run health: every container finished with no fixture failures and no script errors." in
          (path / "report.md").read_text(), path, "health")
    env = m["environment"]
    check(set(env["arma"]) == {"2.22.154089"} and set(env["cba"]) == {"3.20.0.261124"} and
          env["hemtt"] == "1.22.0", path, "environment", env)
    labels = {}
    by_rev = {v: k for k, v in run.PINS.items()}
    for side, b in m["builds"].items():
        label = by_rev[b["revision"]]
        if pins is not None:
            check([b["mod_sha256"], b["pbo_sha256"]] == pins["builds"][label], path, side, label)
        labels[side] = label
    mission = m["mission_sha256"]
    if pins is not None:
        check(m["server_cfg_sha256"] == pins["missions"][mission]["config"], path, "config")
    plan = json.loads((path / "plan.json").read_text())
    check(len(plan) == len(m["worker_pbos"]), path, "plan")
    for shard in plan:
        if any(case.split("/")[0].removeprefix("bench_") in run.ONE_SCENARIO for case in shard):
            check(len(shard) == 1, path, "multiple setup observers on one server")
    packed = {runner.artifacts.file_digest(f) for f in path.glob("*.VR.pbo")}
    check(packed == set(m["worker_pbos"]), path, "mission PBO")
    with (path / "rows.csv").open() as f:
        csv_rows = {}
        for r in csv.DictReader(f):
            key = r["build"], r["bench"], r["scenario"], int(r["rep"]), int(r["trial"])
            check(key not in csv_rows, path, "duplicate", key)
            csv_rows[key] = {k: v for k, v in r.items() if v and k not in ("build", "rep")}
    pair = labels["base"] + "-" + labels["head"]
    schedule = [(case, rep) for shard in plan for case, rep in shard.items()]
    check(sorted(schedule) == sorted((case, i + 1) for case in m["scenarios"]
                                     for i in range(m["options"]["repeat"])), path, "schedule")
    check({f.name for f in path.glob("*-s*.log")} ==
          {f"{side}-s{idx + 1}.log" for side in labels for idx in range(len(plan))}, path, "worker files")
    for idx, shard in enumerate(plan, 1):
        for side, label in labels.items():
            worker = path / f"{side}-s{idx}.log"
            lines = worker.read_text().splitlines(keepends=True)
            verdict = runner.parse_rpt_log(lines)
            check(verdict.is_success() and not verdict.skipped and
                  set(verdict.passed) == {k.split("/", 1)[0] for k in shard}, worker, "RPT")
            stock = runner.parse_bench_rows(lines)
            events = journal(lines, "[RETURN] " if mission == run.RETURN else "[POLICY] ")
            expected = {(k, i) for k in shard for i in range(m["scenarios"][k]["trials"])}
            for row in stock:
                bench, sc, lane = row["bench"], row["scenario"], int(row["trial"])
                case = f"{bench}/{sc}"
                expected.remove((case, lane))
                rep = shard[case]
                check(csv_rows.pop((side, bench, sc, rep, lane)) == row, worker, case, lane, "CSV vs RPT")
                key = dict(run=path.name, pair=pair, side=side, build=label, worker=idx, bench=bench,
                           scenario=sc, rep=rep, trial=lane)
                if bench in JOURNALED:
                    check(len(shard) == 1, worker, "expected an independent mission")
                    team = [events.pop((sc, lane, j)) for j in range(int(row["members"]))]
                else:
                    team = []
                yield key, row, team
            check(not expected and not events, worker, "unmatched lanes or journal entries", expected)
    check(not csv_rows, path, "unmatched CSV")
