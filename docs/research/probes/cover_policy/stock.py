"""Keep historical bundles apart from fresh runs and score the original shelter lanes."""
import argparse
from collections import Counter, defaultdict
import csv
import json
from pathlib import Path
import statistics

from audit import HERE, check, runner
from read import dump

POINT = {"pointSplit", "pointJoin", "sameMove", "offRoute", "private", "team", "gain"}
SHELTER = {"route_shelter", "return_shelter"}
HISTORY = ("lost only", "lost with order gain", "screen on both", "neither screened")


def original(folder):
    pins = json.loads((HERE / "pins.json").read_text())
    for path in sorted(folder.glob("ab1-*")):
        m = runner.artifacts.read_manifest(path)["metadata"]
        check(pins["missions"][m["mission_sha256"]]["panel"] == "stock", path)
        labels = {}
        for side, b in m["builds"].items():
            label, = [k for k in ("A", "B") if b["pbo_sha256"] == pins["builds"][k][1]]
            labels[side] = label
        with (path / "rows.csv").open() as f:
            for raw in csv.DictReader(f):
                if raw["scenario"] in SHELTER:
                    side = raw["build"]
                    yield dict(raw, run=path.name, side=side, build=labels[side], pair=labels["base"] + "-" + labels["head"])


def annotate(rows):
    """Fix the original loss cohorts once, independent of every later run."""
    source = [r for r in rows if r["source"] == "launch" and r["pair"] == "A-B"]
    by_case = {(r["case"], r["build"]): r for r in source}
    check(len(by_case) == len(source) == 34, "expected distinct historical actors")
    outcomes = {}
    for case in sorted({r["case"] for r in source}):
        a, b = by_case[case, "A"], by_case[case, "B"]
        check(b["obeyed"] == "1" and a["scenario"] == b["scenario"], case, "historical duty")
        if a["shelter"] == "1" and b["shelter"] == "0":
            cohort = HISTORY[int(a["obeyed"] == "0")]
        else:
            check(a["shelter"] == b["shelter"] and a["obeyed"] == "1", case, "unexpected outcome")
            cohort = HISTORY[2 if b["shelter"] == "1" else 3]
        why = "alignment" if b["alignment"] == "1" else "return" if b.get("returnChanged") == "1" else ""
        check(bool(why) == (b["started"] == "0"), case, "historic veto")
        outcomes[case] = (cohort, why)
    check(Counter(c for c, _ in outcomes.values()) == dict(zip(HISTORY, (5, 6, 5, 1))), "historic loss groups")
    check(Counter(w for _, w in outcomes.values()) == {"alignment": 6, "return": 6, "": 5}, "historic causes")
    for r in rows:
        r["history"], r["originalVeto"] = outcomes[r["case"]]
        r["issued"] = int(r["first"] in ("walk", "hop"))
        r["protectedOrder"] = int(r["obeyed"] == r["shelter"] == "1")


def compact(rows):
    groups = defaultdict(list)
    for r in rows:
        if r["scenario"] not in SHELTER or r["bench"] != "bench_cover_waypoint":
            continue
        mode = r["source"], r["run"], r["rep"], r["pair"], r["side"], r["build"]
        groups[mode].append(r)
    for mode, sample in sorted(groups.items()):
        base = dict(zip(["source", "run", "rep", "pair", "side", "build"], mode))
        cases = {r["case"] for r in sample}
        check(len(cases) == len(sample), mode, "duplicate shelter case")
        cuts = [("all", sample), ("point", [r for r in sample if r["case"] in POINT]),
                ("route", [r for r in sample if r["case"] not in POINT])]
        cuts.extend((k, [r for r in sample if r["history"] == k]) for k in HISTORY)
        for subset, lanes in cuts:
            if not lanes:
                continue
            info = dict(**base, subset=subset, n=len(lanes), complete=int(len(sample) == 17),
                        selected=sum(r["choice"] == "cover" for r in lanes),
                        calls=sum(r["issued"] for r in lanes),
                        joint=sum(r["protectedOrder"] for r in lanes),
                        screen=round(statistics.fmean(float(r["screenTime"]) for r in lanes), 3))
            for field in ("open admitted probe started shelter alignment returnChanged travelFree afterRelease obeyed "
                          "partnerOpen partnerAdmitted partnerShelter partnerFree").split():
                values = [int(r[field]) for r in lanes if r.get(field) not in ("", "na", None)]
                if values:
                    info[field] = sum(values)
                    info[field + "N"] = len(values)
            if info["source"] == "launch" and subset == "all" and info["pair"] == "A-B":
                expected = [17, 17, 16, 11] if info["build"] == "A" else [17, 5, 5, 17]
                check([info[k] for k in ("admitted", "started", "shelter", "obeyed")] == expected, info)
            yield info


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("launch", type=Path)
    cli.add_argument("tables", type=Path)
    args = cli.parse_args()
    rows = [dict(r, source="launch") for r in original(args.launch)]
    check(len(rows) == 68, "missing original launch assignment")
    with (args.tables / "other.csv").open() as f:
        rows.extend(dict(r, source="fresh") for r in csv.DictReader(f) if r["scenario"] in SHELTER)
    out = []
    for r in rows:
        row = {k: v for k, v in r.items() if v}
        row["point"] = int(r["case"] in POINT)
        out.append(row)
    annotate(out)
    dump(args.tables / "shelter.csv", out)
    totals = list(compact(out))
    dump(args.tables / "shelter_totals.csv", totals)
    print(len(out), "shelter assignments,", len(totals), "summaries")


if __name__ == "__main__":
    main()
