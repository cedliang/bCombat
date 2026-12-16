"""Check local navigation and the measured population before binding the complete archive."""
import argparse
from collections import Counter
import csv
from html.parser import HTMLParser
import json
from pathlib import Path
import subprocess
from urllib.parse import unquote, urlsplit
from zipfile import ZipFile

from audit import check, HERE, runner
import cohort
import holds
import offers
from renewals import CHALLENGES
import run
import archive_benchmarks


class Links(HTMLParser):
    def __init__(self):
        super().__init__()
        self.targets = set()
        self.links = []

    def handle_starttag(self, tag, attrs):
        props = dict(attrs)
        if "id" in props:
            check(props["id"] not in self.targets, "duplicate target", props["id"])
            self.targets.add(props["id"])
        if tag == "a" and "href" in props:
            self.links.append(props["href"])


def navigation(root, reserve=False):
    pages = {}
    for file in [root / "index.html", root / "orders.html", root / "workers.html", *sorted((root / "paths").glob("*.html"))]:
        reader = Links()
        reader.feed(file.read_text())
        reader.close()
        pages[file.resolve()] = reader
    count = 0
    for file, page in pages.items():
        for ref in page.links:
            url = urlsplit(ref)
            if url.scheme == "https":
                continue
            check(not url.scheme and not url.netloc, file, ref)
            dest = (file.parent / unquote(url.path)).resolve() if url.path else file
            if reserve and dest in (root / "manifest.json", root / "SHA256SUMS"):
                continue
            check(dest.is_relative_to(root) and dest.is_file(), file, ref)
            if url.fragment:
                check(dest in pages and unquote(url.fragment) in pages[dest].targets, file, ref)
            count += 1
    print(len(pages), "pages,", count, "local links checked")


def table(root, name):
    with (root / "tables" / (name + ".csv")).open() as f:
        yield from csv.DictReader(f)


def verify_delivery(root):
    def package(src, file):
        with ZipFile(file) as zipped:
            files = {f.relative_to(src.parent).as_posix(): f for f in src.rglob("*") if f.is_file()}
            check(sorted(zipped.namelist()) == sorted(files), file, "zip layout")
            check(all(zipped.read(key) == f.read_bytes() for key, f in files.items()), file, "zip bytes")
    builds = root / "builds"
    pins = json.loads((HERE / "pins.json").read_text())
    packaged = json.loads((builds / "play.json").read_text())
    labels = {m["label"] for m in packaged}
    check(len(labels) == len(packaged) and labels == set(json.loads((root / "guide.json").read_text())["play"]),
          "playtest list differs")
    for m in packaged:
        name = m["label"]
        src = builds / ("@bCombat-" + name)
        file = builds / (src.name + ".zip")
        check(m["directory"] == src.name and m["file"] == file.name and m["revision"] == run.PINS[name], name)
        hashes = [runner.artifacts.tree_digest(src), runner.artifacts.file_digest(src / "addons/bcombat_main.pbo")]
        check(hashes == pins["builds"][name] == [m["mod"], m["pbo"]], name, "measurement and playtest differ")
        check(m["zipSHA256"] == runner.artifacts.file_digest(file), name, "zip checksum")
        package(src, file)
    for path in ("observation/CoverObservation.VR","patrol/CoverPatrol.Altis"):
        scene = root / path
        package(scene, scene.parent / (scene.name + ".zip"))
        check(runner.artifacts.tree_digest(scene) == runner.artifacts.tree_digest(HERE / scene.name), "different scene")
    changes = json.loads((root / "diffs/index.json").read_text())
    for m in changes:
        check(run.PINS[m["base"]] == m["fromCommit"] and run.PINS[m["result"]] == m["toCommit"]
              and runner.artifacts.file_digest(root / "diffs" / m["file"]) == m["sha256"], m["file"])
    print(len(packaged), "playtest zips, two observers and", len(changes), "review patches verified")


def populations(root, groups, actors, requests):
    """Reconcile the assignment subsets with the original groups, including lanes without decisions."""
    matrix = list(table(root, "contact_missions"))
    names = set(cohort.assigned(root / "tables"))
    check(names == {r["run"] for r in matrix}, "contact matrix run identities")
    key = lambda x: (x["run"],x["side"],x["worker"],x["scenario"],x["rep"])
    measured = [r for r in groups if r["run"] in names and r["scenario"]!="activity"]
    per_worker = Counter()
    for r in matrix:
        per_worker[key(r)] += int(r["groups"])
    check(per_worker == Counter(map(key, measured)), "worker coverage")
    check(sum(int(r["actors"]) for r in matrix) == sum(int(r["n"]) for r in measured), "contact roster")
    for tag,builds in (("cohort",cohort.BUILDS), ("initial_cohort",cohort.INITIAL),
                       ("finalists",cohort.FINALISTS)):
        selected = [r for r in matrix if r["build"] in builds and r["opponent"] in builds]
        totals = list(table(root,tag))
        check({r["run"] for r in selected} == set(cohort.assigned(root/"tables",builds)),tag,"matrix")
        for field in ("groups","actors","old","oldCarriers","oldLeader","oldFlip","strict","groupOK","joint","screenOrder"):
            check(sum(int(r[field] or 0) for r in totals) == sum(int(r[field] or 0) for r in selected),
                  tag, field, "cohort and mission totals")
    check(sum(int(r["turnToOld"]) for r in groups) == sum(len(json.loads(m["carryingOld"])) for m in actors),
          "assignments on obsolete plans")
    check(sum(int(r["callbacks"] or 0) for r in groups) == sum(1 for _ in table(root,"departing")),
          "departure callback count")
    columns = [r for r in groups if r["bench"] in ("bench_town","bench_march") and r["scenario"] != "battle"]
    carriers = list(table(root, "carriers"))
    check(sum(int(g["oldCarriers"]) for g in columns) == len(carriers)
          and sum(int(g["turnToOld"]) for g in columns) == sum(int(m["people"]) for m in carriers),
          "obsolete plans in the six-member roster")
    check(sum(x["bench"] in ("bench_holdover","bench_stack") for x in table(root,"other"))==sum(1 for _ in table(root,"holdover")),
          "prepared hold assignments")
    retained = list(table(root,"prior_holds"))
    original = [m for m in actors if m["scenario"] in holds.LIVE.get(m["bench"],())]
    check(len(retained)==len(original) and sum(int(m["endStop"]) for m in retained)==
          sum(int(m["endStop"]) for m in original), "live actors and stopped actors")
    check(sum(int(m["replacements"]) for m in retained)==sum(1 for _ in table(root,"takeovers")),
          "ownership transition population")
    encounters = list(table(root,"encounters"))
    check(sum(int(r["n"]) for r in encounters) == sum(1 for g in groups if g["bench"] in
          ("bench_pressure","bench_return") and g["scenario"]=="encounter"),"unprompted encounter accounting")
    rows = list(table(root, "incidence"))
    for field in ("basisStored","basisEligible","basisUsed"):
        check(sum(int(r.get(field) or 0) for r in requests) == sum(int(r.get(field) or 0) for r in rows),
              field, "use of an earlier return")
    units = list(table(root,"workloads"))
    active = [r for r in table(root,"other") if r["bench"]=="bench_runtime"]
    check(sum(r["scenario"]=="dispatch" for r in active)==sum(1 for _ in table(root,"dispatch")),
          "calibration groups")
    check(len(units)*9==sum(r["scenario"]!="dispatch" for r in active) and
          len(units)*60==sum(1 for _ in table(root,"work_actors")), "runtime mission roster")
    check(sum(int(r["samples"]) for r in active if r["scenario"]!="dispatch")==sum(1 for _ in table(root,"calls")),
          "callback samples")
    return dict(matrix_runs=len(names), live_encounter_pairs=sum(int(r["n"]) for r in encounters)//2,
                timed_missions=len(units))


def validate(root):
    verify_delivery(root)
    rows = list(table(root, "ledger"))
    recorded = {r["run"] for r in rows}
    check(len(recorded) == len(rows), "duplicate run id")
    paths = {p.name for area in ("runs", "launch", "prior/runs", "calibration", "pilots")
             for p in (root / area).glob("ab1-*")}
    check(paths == recorded, "unrecorded or missing run", paths ^ recorded)
    ids = {r["run"] for r in rows if r["area"] in ("runs", "prior/runs")}
    cases = list(table(root, "groups"))
    scored = {r["run"] for r in cases} | {r["run"] for r in table(root, "other")}
    check(ids == scored, "missing run or calibration entered estimates", ids ^ scored)
    crew = list(table(root, "members"))
    moves = list(table(root, "departures"))
    check(sum(int(x["n"]) for x in cases) == len(crew), "original roster")
    check(sum(int(x["admitted"]) for x in crew) == len(moves), "movement requests")
    for a, b in (("admits", "admits"), ("cut", "activeCut"), ("conditionalWalk", "conditionalWalk"),
                 ("wait", "waiting")):
        check(sum(int(x[a]) for x in crew) == sum(int(x[b]) for x in moves), a, "different actor and event totals")
    check(sum(int(r["starts"]) for r in crew) == sum(r["first"] != "na" for r in moves), "first issues")
    gaps = [m for m in crew if m["gapScreen"]=="1"]
    check(all(m["gapAfterRequest"] and m["gapAfterEnd"] for m in gaps), "unexplained late screens")
    check(sum(int(r["strict"] or 0) for r in crew) == len(gaps)+sum(r["firstScreen"]!="na" for r in moves),
          "first screens and observed late screens")
    for k in ("screenArrival","screenBeforeEnd"):
        check(sum(int(m[k] or 0) for m in crew)==sum(int(t[k]) for t in moves), k, "screen attribution")
    check(sum(int(x["decisions"]) for x in crew) == sum(1 for _ in table(root, "choices")), "choice total")
    opportunities = list(table(root, "offers"))
    times = [r for r in table(root, "offer_times") if r["role"] == "all"]
    check(sum(x["bench"] in offers.PANELS for x in crew) == len(opportunities) == sum(int(x["n"]) for x in times),
          "incomplete opportunity population")
    check(sum(int(x["matched"]) for x in opportunities) == sum(int(x["matched"]) for x in times),
          "unmatched opportunity times")
    edits = list(table(root, "renewals"))
    check(sum(int(x["newDecision"]) for x in cases if x["scenario"] in CHALLENGES)
          == sum(int(x["reconsidered"]) for x in edits),
          "reconsideration total")
    covered = set()
    for file in (root / "comparisons/final").glob("*.json"):
        doc = json.loads(file.read_text())
        check(all(not r["excluded"] and r["health"] == "ok" for r in doc["runs"]), file)
        for result in doc["comparisons"]:
            covered.update(result["runs"])
    expected = {r["run"] for r in rows if r["run"] in ids and r["base"] != r["head"]}
    check(covered == expected, "missing analyzer review", covered ^ expected)
    inputs = {r["label"]: root / r["area"] / r["run"] for r in rows if r["run"] in ids}
    for group in json.loads((root / "guide.json").read_text())["selections"]:
        directory = root / "collections" / group["name"]
        selection = json.loads((directory / "index.json").read_text())
        entries = {r["id"]: r for r in selection["runs"]}
        for field, role in (("pairs", "A/B"), ("controls", "A/A")):
            for label in group[field]:
                original = inputs[label]
                ref = entries.pop(original.name)
                check(ref["role"] == role and ref["health"] == "ok" and not ref["excluded"], original)
                check(archive_benchmarks.snapshot(directory / original.name) == ref["sha256"]
                      == archive_benchmarks.snapshot(original), label, "export")
        check(not entries, directory, entries.keys())
    return dict(comparisons=dict(Counter(r["area"] for r in rows)),
                measured_worker_pairs=sum(int(r["assignments"]) for r in rows if r["run"] in ids),
                scored_groups=len(cases), scored_members=len(crew), requests=len(moves),
                **populations(root, cases, crew, moves))


def files(root):
    for p in sorted(root.rglob("*")):
        check(not p.is_symlink(), p, "symlink")
        if p.is_file() and p not in (root / "manifest.json", root / "SHA256SUMS"):
            yield p


def snapshot(root):
    return {p.relative_to(root).as_posix(): dict(bytes=p.stat().st_size, sha256=runner.artifacts.file_digest(p))
            for p in files(root)}


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("directory", type=Path)
    p.add_argument("--create", action="store_true", help="only for a complete, unsealed archive")
    args = p.parse_args()
    root = args.directory.resolve()
    info = root / "manifest.json"
    sums = root / "SHA256SUMS"
    navigation(root, reserve=args.create)
    totals = validate(root)
    recorded = snapshot(root)
    pins = json.loads((HERE / "pins.json").read_text())
    if args.create:
        check(not info.exists() and not sums.exists(), "archive is already sealed")
        check(not subprocess.check_output(["git", "status", "--porcelain", "-uall"], cwd=run.ROOT), "dirty research tree")
        revision = subprocess.check_output(["git", "rev-parse", "HEAD"], text=True, cwd=run.ROOT).strip()
        document = dict(research=revision, baseline=run.BASE, historical=run.STUDY, revisions=run.PINS,
                        digests=pins, totals=totals, files=recorded)
        with info.open("x") as f:
            json.dump(document, f, indent=2, sort_keys=True)
            f.write("\n")
        with sums.open("x") as f:
            for name, desc in recorded.items():
                f.write(desc["sha256"] + "  " + name + "\n")
            f.write(runner.artifacts.file_digest(info) + "  manifest.json\n")
    data = json.loads(info.read_text())
    check(data["files"] == recorded and data["totals"] == totals, "archive or summary changed")
    check(data["digests"] == pins and data["revisions"] == run.PINS, "wrong probe revision")
    check(sums.read_text().splitlines() == [r["sha256"] + "  " + k for k, r in recorded.items()] +
          [runner.artifacts.file_digest(info) + "  manifest.json"], "checksum ledger")
    print(len(recorded) + 1, "file hashes,", data["research"], totals)


if __name__ == "__main__":
    main()
