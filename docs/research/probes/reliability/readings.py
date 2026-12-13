"""Inspect changes to the live and scripted fixture in dedicated calibration missions."""
import csv
import json
from math import dist, hypot
from pathlib import Path
import sys

from check import LIVE, ORDER, pair


def observations(path):
    for run in pair(path):
        logs = [json.loads(line.split("[BCRA] ", 1)[1]) for line in run["log"].read_text().splitlines()
                if "[BCRA] " in line]
        starts = [r for r in logs if r[0] == "begin"]
        assert len(logs) == 18 and [r[1] for r in starts] == [LIVE, ORDER]
        for first in starts:
            _, scenario, begin, owner, detail, radius, setting, slots, default, others = first
            assert owner == 2 and detail == -1 and radius == [40, 25]
            assert default == 1.5 and abs(setting - slots[0]) < 0.001
            actors = set()
            window = 30 if scenario == LIVE else 20
            for trial in range(4):
                initial, = [r for r in logs if r[:3] == ["initial", scenario, trial]]
                end, = [r for r in logs if r[:3] == ["end", scenario, trial]]
                raw, = [r for r in run["rows"] if r["scenario"] == scenario and int(r["trial"]) == trial]
                _, _, _, start, participants, about, reverse, separation, command, left, missing, shift = initial
                assert start >= begin and not missing and shift < 0.1
                for actor in participants:
                    assert actor[0] not in actors and actor[1:5] == [True, 2, True, True]
                    actors.add(actor[0])
                _, _, _, length, samples, gap, *rest = end
                assert rest[:4] == [True] * 4
                assert window - 0.05 <= length <= window + 1 and 0 < samples <= 315
                probe, release, outside, *ending = rest[4:]
                _, closest, matched, reached, hold, *moment = probe
                scripted = scenario == ORDER
                when = last = near = gap_m = final = mode = plan = error = speed = ""
                if scripted and ending:
                    when, last, near = moment
                    ((gap_m, final, origin, mode, plan, error, speed),) = ending
                    if plan in ("", "DoNotPlan", "DoNotPlanFormation"):
                        error = -1
                    assert abs(hypot(*origin) - left) < .02
                    assert abs(hypot(*near) - closest) < .02
                    assert abs(hypot(*final) - gap_m) < .02
                    assert abs(dist(final, origin) - float(raw["moved"])) < .051
                    assert (gap_m < 1.5) == (raw["reachedOrder"] == "1")
                    assert (closest < 1.5) == (reached >= 0) == (last >= 0)
                    assert 0 <= when <= length and reached <= last <= length
                yield dict(run=run["worker"]["worker"], scenario=scenario, trial=trial,
                           setting=setting, stock=len(others), outside=len(outside), command=command,
                           separation=separation, about=about, reverse=reverse, path=participants[1][-1],
                           duration=length, samples=samples, max_gap=gap, moved=raw["moved"],
                           start_m=left if scripted else "", first_plan=matched if scripted else "",
                           closest=closest if scripted else "", visit=reached if scripted else "",
                           end_reached=raw.get("reachedOrder", ""), hold=hold if scripted else "",
                           releases=" / ".join(x[4] for x in release), count=raw.get("shotsSubject", ""),
                           closest_s=when, last_visit=last, closest_xy=near, end_m=gap_m, end_xy=final,
                           end_command=mode, end_plan=plan, plan_gap=error, end_speed=speed)
            assert len(actors) == 8


if __name__ == "__main__":
    if not __debug__ or len(sys.argv) < 2:
        sys.exit("Use python3 readings.py LEDGER.jsonl ... with assertions enabled.")
    data = [r for arg in sys.argv[1:] for r in observations(Path(arg))]
    writer = csv.DictWriter(sys.stdout, fieldnames=list(data[0]))
    writer.writeheader()
    writer.writerows(data)
