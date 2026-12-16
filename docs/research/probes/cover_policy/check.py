"""Exercise the offline reader with known comparisons and damaged copies."""
import argparse
from collections import Counter
import json
from pathlib import Path
import shutil
from tempfile import TemporaryDirectory

from audit import check, HERE, journal, verified
import read
import rebuild
import run


def rejects(fn, detail):
    try:
        fn()
    except (ValueError, KeyError, IndexError):
        return
    raise AssertionError("accepted " + detail)


def historical(paths, pins):
    """Recompute the prior reference from the logs and manifest, including opposite orders."""
    rows = read.collect(paths, pins)["groups"]
    direct = [r for r in rows if r["pair"] in ("A-B", "B-A")]
    actual = Counter()
    for r in direct:
        prefix = (r["scenario"], r["build"])
        if r["scenario"] == "activity" and r["point"]:
            continue
        actual[prefix + ("n",)] += 1
        for field in ("leader", "partner", "groupOK", "bothOrder", "order", "flip"):
            if r[field] != "na":
                actual[prefix + (field,)] += r[field]
        actual[prefix + ("issued",)] += int(r["pStart"] != "na" and r["pStart"] > 0)
        actual[prefix + ("lostAfterFlip",)] += int(r["flip"] and not r["order"])
    for build, overlap, live in [("A", [54, 42, 45, 43, 31], [50, 44, 4]), ("B", [52, 33, 36, 43, 22], [45, 44, 7])]:
        for case, fields, expected in (
            ("overlap", "n leader partner issued groupOK bothOrder", [54, *overlap]),
            ("encounter", "n order groupOK lostAfterFlip", [54, *live]),
            ("activity", "n order", [36, 3]),
        ):
            got = [actual[case, build, k] for k in fields.split()]
            check(got == expected, build, case, fields, got, expected)
            print("Prior", build, case, fields, got)


def damage(path, pins):
    """No file in a measured directory should be touched by a negative control."""
    with TemporaryDirectory() as temp:
        copy = Path(temp) / path.name
        shutil.copytree(path, copy)
        def load():
            return list(verified(copy, pins))
        check(load(), path)
        for file in ("rows.csv", "base-s1.log", "plan.json"):
            f = copy / file
            save = f.read_bytes()
            f.write_bytes(b"")
            rejects(load, "empty " + file)
            f.write_bytes(save)
        pbo = next(copy.glob("*.VR.pbo"))
        data = pbo.read_bytes()
        pbo.write_bytes(data[:-1])
        rejects(load, "truncated PBO")
        rejects(lambda: rebuild.contents(pbo), "bad PBO checksum")
        pbo.write_bytes(data)
        rejects(lambda: read.collect([copy, copy], pins), "duplicate run")
        output = Path(temp) / "derived"
        rejects(lambda: read.convert([copy, copy], pins, output), "partial extraction")
        check(not output.exists(), "left tables from a failed conversion")
        read.convert([copy], pins, output)
        for tag, rows in read.collect([copy], pins).items():
            if rows:
                expected = Path(temp) / f"{tag}.csv"
                read.dump(expected, rows)
                check(expected.read_bytes() == (output / expected.name).read_bytes(), tag, "streamed data changed")
        rejects(lambda: journal(['[X] ["probe",0,0,1,[1,2,"cue",[]]]'], "[X] "), "journal gap")
        entry = json.dumps(["field", 0, 0, 0, [1, 2, "long", ["a" * 1000]]])
        chunks = ["[CP_PART] " + json.dumps([len(entry), i, list(map(ord, entry[i:i+160]))])
                  for i in range(0, len(entry), 160)]
        check(journal(chunks, "[POLICY] ")["field", 0, 0][0][2] == "long", "long entry")
        rejects(lambda: journal(chunks[:-1], "[POLICY] "), "missing last block")
        rejects(lambda: journal(chunks[1:], "[POLICY] "), "missing first block")
    print("Negative controls passed")


def setups(pins):
    """No observer that wraps initialization may run twice on a server."""
    for panel in sorted(run.ONE_SCENARIO):
        with TemporaryDirectory() as tmp:
            root, _ = rebuild.mission(panel, Path(tmp) / "mission")
            digest = run.runner.artifacts.tree_digest(root)
            check(pins["missions"][digest]["panel"] == panel, panel, "observer fixture")
            cases = run.runner.load_bench_scenarios(["bench_" + panel], mission_dir=root)
            for repeat in (1, 2, 3):
                slots = len(cases) * repeat * 2
                expected = run.runner.plan_bench_repeats(cases, repeat, slots)
                check(all(len(s) == 1 for s in expected) and len(expected) == slots // 2, panel)
                for jobs in (1, 8, 12, slots):
                    check(run.independent_servers(cases, repeat, jobs) == expected, panel, jobs)
    print(len(run.ONE_SCENARIO), "observers with independent server assignments")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("archive", type=Path)
    args = p.parse_args()
    catalog = json.loads((HERE / "pins.json").read_text())
    setups(catalog)
    historical(sorted((args.archive / "prior" / "runs").glob("ab1-*")), catalog)
    damage(next(iter(sorted((args.archive / "prior" / "runs").glob("ab1-*")))), catalog)
