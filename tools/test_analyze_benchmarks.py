"""Run with python3 tools/test_analyze_benchmarks.py. No game, checkout or network needed."""

import argparse
from contextlib import redirect_stdout
import csv
import hashlib
import io
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

if __package__:
    from .benchmark_analysis import manifest
    from .benchmark_analysis.tables import comparison_cells
else:
    from benchmark_analysis import manifest
    from benchmark_analysis.tables import comparison_cells

TOOL = Path(__file__).with_name("analyze_benchmarks.py").resolve()
A, B, C = "aaaaaaa", "bbbbbbb", "ccccccc"
TREE = "working tree (aaaaaaa + uncommitted changes)"
HEALTHY = "- Run health: every container finished with no fixture failures and no script errors."


def description(build):
    if len(build) == 7:
        return f"`branch` ({build} Change {build})"
    return build


class Benchmarks(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.md = self.root / "review.md"
        self.export = self.root / "result.json"

    def fixture(self, name, base, head, ids=(A, B), bench="bench_probe", scenario="lane", problem=None, omit_reps=()):
        """Each argument contains repeats of trial rows. None drops the entire trial."""
        path = self.root / name
        path.mkdir()
        rows = []
        for label, repeats in (("base", base), ("head", head)):
            for rep, trials in enumerate(repeats, 1):
                for trial, values in enumerate(trials):
                    if values is not None:
                        row = values if isinstance(values, dict) else {"x": values}
                        rows.append(dict(build=label, bench=bench, scenario=scenario, trial=trial, rep=rep, **row))
        columns = list(dict.fromkeys(k for row in rows for k in row))
        with (path / "rows.csv").open("w", encoding="utf-8", newline="") as stream:
            writer = csv.DictWriter(stream, fieldnames=columns)
            writer.writeheader()
            writer.writerows(rows)
        n = max(len(base), len(head))
        plan = [{f"{bench}/{scenario}": rep} for rep in range(n, 0, -1)]
        (path / "plan.json").write_text(json.dumps(plan), encoding="utf-8")
        status = f"- **Run problems (1)**, so read the numbers with care:\n  - {problem}" if problem else HEALTHY
        table = "| Scenario | Metric | base | head | Δ |\n| --- | --- | --- | --- | --- |\n"
        included = [row for row in rows if row["rep"] not in omit_reps]
        for key in columns[5:] if included else []:
            sides = [[str(row[key]) for row in included if row["build"] == s and key in row]
                     for s in ("base", "head")]
            table += f"| {scenario} | {key} | {' | '.join(comparison_cells(*sides))} |\n"
        (path / "report.md").write_text(
            f"# bCombat A/B benchmark\n\n- **base**: {description(ids[0])}\n- **head**: {description(ids[1])}\n"
            f"- Benchmarks: {bench}. {n} repeat(s) and {n} container(s) per build, 1 s wall clock.\n"
            f"{status}\n\n## {bench}\n\n{table}", encoding="utf-8")
        return path

    def cli(self, *args, expected=0, tool=TOOL):
        process = subprocess.run([sys.executable, "-B", str(tool), *map(str, args)], cwd=self.root,
                                 capture_output=True, text=True, encoding="utf-8", timeout=15)
        self.assertEqual(process.returncode, expected, process.stdout + process.stderr)
        self.assertNotIn("Traceback", process.stderr)
        return process.stdout if expected == 0 else process.stderr

    def seal(self, path, *, modes=("git", "cached"), revisions=None, binaries=None,
             trials=1, seconds=10, mission="1", arma="2.22", cba="3.20", dirty=False,
             table_sum="neumaier-v1", frame=None, config="2", forced=None, clock=None, sides=None, overridden=None, host=None):
        """Publish a synthetic run through the same binding used by the runner."""
        plan = json.loads((path / "plan.json").read_text())
        count = len(plan)
        report = (path / "report.md").read_text()
        builds = {}
        for index, side in enumerate(("base", "head")):
            mode = modes[index]
            rev = revisions[index] if revisions else (A, B)[index][0] * 40
            binary = binaries[index] if binaries else rev[0] * 64
            builds[side] = dict(mode=mode, revision=rev, mod_sha256=binary, pbo_sha256=binary)
            desc = f"`Git build` ({rev})"
            if mode == "working_tree":
                desc = f"working tree ({rev}{' + uncommitted changes' if dirty else ''})"
            if mode == "no_build":
                desc = "existing build (--no-build, source unknown)"
            report = re.sub(rf"^- \*\*{side}\*\*: .+$", f"- **{side}**: {desc}", report, flags=re.M)
        meta = {
            "checkout": dict(revision="b" * 40, dirty=dirty), "builds": builds,
            "mission_sha256": mission * 64, "server_cfg_sha256": config * 64,
            "worker_pbos": ["3" * 64] * count,
            "options": dict(repeat=count, jobs=2, workers=2, timeout=None, no_build="no_build" in modes),
            "scenarios": {key: dict(seconds=seconds, trials=trials) for key in plan[0]},
            "environment": dict(arma=[arma, arma] * count, cba=[cba, cba] * count,
                                hemtt="1.22.0", python="3.12.2"),
        }
        if table_sum is not None:
            meta["table_sum"] = table_sum
        if frame is not None:
            meta["frame"] = {**manifest.FRAME_DEFAULTS, **frame}
        if forced is not None:
            meta["forced_settings"] = forced
        if clock is not None:
            meta["clock"] = clock
        if sides is not None:
            # (settings, records) for each side. Its mission differs from the common one where it has settings of its own.
            meta["sides"] = {side: dict(settings=settings, records=records, worker_pbos=["3" * 64] * count,
                                        mission_sha256=hashlib.sha256(repr(settings).encode()).hexdigest() if settings else mission * 64)
                             for side, (settings, records) in zip(("base", "head"), sides)}
        if host is not None:
            meta["host"] = host
        if overridden is not None:
            meta["settings_overridden"] = overridden
        manifest.publish(path, report, meta)
        return path

    @staticmethod
    def clock(*, scale=2, fps=60, client=False, count=1, lost=()):
        clock = dict(time_scale=scale, server_fps=fps, idle_client=client, missions=[],
                     census={side: ({"delays": 2} if scale == 2 else {}) for side in ("base", "head")})
        for pair in range(1, count + 1):
            for side in ("base", "head"):
                clipped = pair in lost and side == "head"
                scenario = dict(benchmark="bench_probe", scenario="lane", mission_s=10, real_s=10 / scale,
                                frames=int(10 * fps / scale), lost=int(clipped), lag_s=4 if client else None,
                                median_ms=32, p95_ms=34, max_ms=100 if clipped else 42)
                clock["missions"].append(dict(side=side, pair=pair, scenarios=[scenario],
                                              reasons=["lost step"] if clipped else []))
        return clock

    def test_accelerated_identity_and_no_noise(self):
        fast = self.seal(self.fixture("fast1-first", [[2]], [[4]]), clock=self.clock())
        same = self.seal(self.fixture("fast1-second", [[3]], [[5]]), clock=self.clock())
        normal = self.seal(self.fixture("ab1-default", [[1]], [[2]]))
        self.assertEqual(self.analyse(fast, same)["x"]["estimate"]["delta"], 2)
        for report in (self.output, self.report, (fast / "report.md").read_text()):
            self.assertIn("Accelerated", report.splitlines()[0])
        self.assertIn("clock time_scale", self.cli(fast, normal, expected=2))
        changed = self.clock()
        changed["census"]["base"]["delays"] = 3
        for key, clock in (("time_scale", self.clock(scale=1)), ("server_fps", self.clock(fps=30)),
                           ("idle_client", self.clock(client=True)), ("census", changed)):
            name = ("ab1-" if key == "time_scale" else "fast1-") + key
            other = self.seal(self.fixture(name, [[2]], [[3]]), clock=clock)
            self.assertIn("clock " + key, self.cli(fast, other, expected=2))
        aa = self.seal(self.fixture("fast1-control", [[1]], [[2]]), clock=self.clock(),
                       revisions=("a"*40, "a"*40))
        self.assertIn("noise estimates", self.cli(fast, "--noise", aa, expected=2))
        self.assertIn("noise estimates", self.cli(fast, aa, expected=2))
        self.assertIn("clock time_scale", self.cli(normal, "--noise", aa, expected=2))
        self.assertEqual(self.analyse(aa)["x"]["estimate"]["delta"], 1)
        self.assertFalse(self.data["references"]["runs"])
        self.assertIn("A/A screening control", self.report)

    def test_paired_floor_accepts_only_normal_speed_and_compatible_clocks(self):
        floor = TOOL.parents[1] / "docs/research/probes/larger_fights_baseline/paired_floor.py"
        fast = self.seal(self.fixture("fast1-floor", [[2]], [[4]]), clock=self.clock())
        empty = self.seal(self.fixture("ab1-empty", [[2]], [[4]]), clock=self.clock(scale=1))
        client = self.seal(self.fixture("ab1-client", [[2]], [[4]]), clock=self.clock(scale=1, client=True))
        for args in ((fast,), (fast, empty), (empty, fast)):
            self.assertIn("accelerated runs cannot supply noise", self.cli(*args, expected=2, tool=floor))
        self.assertIn("clock idle_client", self.cli(empty, client, expected=2, tool=floor))
        failed = self.fixture("ab1-lost", [[2]], [[4]], omit_reps=(1,))
        self.seal(failed, clock=self.clock(scale=1, lost=(1,)))
        self.assertIn("0/1 pairs retained", self.cli(failed, tool=floor))

    def test_clock_exclusion_keeps_raw_rows_and_removes_partner(self):
        # The plan lists repeat 2 first. The healthy first repeat is pair 2.
        path = self.fixture("fast1-partial", [[2], [999]], [[4], [1]], omit_reps=(2,))
        self.seal(path, clock=self.clock(count=2, lost=(1,)))
        metric = self.analyse(path)["x"]
        self.assertEqual(metric["estimate"]["delta"], 2)
        self.assertEqual(metric["estimate"]["repeat_deltas"], [2])
        self.assertIn("1/4 missions excluded · 1/2 pairs retained", self.output)
        self.assertIn("Excluded head-s1 · lost step", self.report)
        case = self.data["runs"][0]["cases"][0]
        self.assertEqual(case["excluded_repeats"], [2])
        self.assertEqual(len(case["rows"]), 4)
        wrong = self.fixture("fast1-wrong", [[2], [999]], [[4], [1]])
        self.seal(wrong, clock=self.clock(count=2, lost=(1,)))
        self.assertIsNone(self.analyse(wrong)["x"]["estimate"])
        self.assertIn("rows.csv renders", self.output)
        failed = self.fixture("fast1-lost", [[2]], [[4]], omit_reps=(1,))
        self.seal(failed, clock=self.clock(lost=(1,)))
        self.assertIsNone(self.analyse(failed)["x"]["estimate"])
        self.assertIn("no mission pair met the clock requirements", self.output)

    def test_clock_data_must_back_acceptance(self):
        for i, change in enumerate(({"lost": 1}, {"max_ms": 99.9}, {"frames": 269},
                                     {"real_s": 6}, {"lag_s": None}, {"scenario": "another"})):
            clock = self.clock(client=True)
            clock["missions"][1]["scenarios"][0].update(change)
            with self.assertRaisesRegex(ValueError, "clock"):
                self.seal(self.fixture(f"fast1-miss{i}", [[1]], [[2]]), clock=clock)
        with self.assertRaisesRegex(ValueError, "prefix"):
            self.seal(self.fixture("ab1-fast", [[1]], [[2]]), clock=self.clock())
        with self.assertRaisesRegex(ValueError, "missing accelerated clock"):
            self.seal(self.fixture("fast1-no-clock", [[1]], [[2]]))
        clock = self.clock()
        clock["missions"].pop()
        with self.assertRaisesRegex(ValueError, "missing clock missions"):
            self.seal(self.fixture("fast1-missing", [[1]], [[2]]), clock=clock)
        clock = self.clock()
        clock["census"]["head"] = {}
        with self.assertRaisesRegex(ValueError, "missing compensation census"):
            self.seal(self.fixture("fast1-no-census", [[1]], [[2]]), clock=clock)
        path = self.fixture("fast1-unsealed", [[1]], [[2]])
        self.assertIn("missing required manifest", self.cli(path, expected=2))

    def test_bundle_integrity(self):
        path = self.seal(self.fixture("ab1-original", [[1.0001]], [[2.3456]]))
        other = self.seal(self.fixture("ab1-other", [[1.0002]], [[2.3456]]))
        different_plan = self.seal(self.fixture("ab1-two", [[1], [1]], [[2], [2]]))
        self.assertAlmostEqual(self.analyse(path)["x"]["estimate"]["delta"], 1.3455)
        self.assertIn("Manifest v1", self.output)
        for name in (*manifest.INPUTS, manifest.MANIFEST):
            item = path / name
            original = item.read_bytes()
            item.unlink()
            self.assertIn(name, self.cli(path, expected=2))
            item.write_bytes(b"{broken")
            self.assertIn(name, self.cli(path, expected=2))
            source = different_plan if name == "plan.json" else other
            item.write_bytes((source / name).read_bytes())
            self.assertIn("manifest.json", self.cli(path, expected=2))
            item.write_bytes(original)
        file = path / manifest.MANIFEST
        file.write_text(file.read_text().replace('"cached"', '"git"'))
        self.assertIn("binding", self.cli(path, expected=2))
        file.unlink()
        renamed = path.rename(self.root / "unmarked")
        self.assertIn("missing required", self.cli(renamed, expected=2))

    def test_manifest_version_and_directory_name(self):
        path = self.seal(self.fixture("ab1-first", [[1]], [[2]]))
        copy = self.root / "ab1-renamed"
        shutil.copytree(path, copy)
        self.assertIn("run_id", self.cli(copy, expected=2))
        file = path / manifest.MANIFEST
        file.write_text(file.read_text().replace('"version": 1', '"version": 2'))
        self.assertIn("unsupported version", self.cli(path, expected=2))
        file.unlink()
        (path / "report.md").unlink()
        self.assertIn("missing required", self.cli(path, expected=2))

    def test_declared_trailing_trials_and_overflow(self):
        path = self.seal(self.fixture("short", [[1]], [[2]]), trials=2)
        self.analyse(path)
        self.assertIn("missing trials [1]", self.output)
        path = self.seal(self.fixture("long", [[1, 2]], [[2, 3]]))
        self.assertIn("outside declared", self.cli(path))

    def test_short_collision_and_reversed_cached_build(self):
        left, right = A + "1" * 33, A + "2" * 33
        path = self.seal(self.fixture("collision", [[3]], [[4]]), revisions=(left, right))
        self.assertIn("ambiguous", self.cli(path, "--baseline", A, expected=2))
        metric = self.analyse(path, "--baseline", right, "--candidate", left[:8])["x"]
        self.assertEqual(metric["estimate"]["delta"], -1)
        self.assertEqual(self.data["baseline"], right[:8])
        self.assertIn("cached", self.report)
        self.assertIn("conflicting Git", self.cli(path, "--identify", "collision:head=" + left[:8], expected=2))

    def test_same_revision_different_bytes_and_noise(self):
        revs = ("a" * 40, "a" * 40)
        ab = self.seal(self.fixture("ab", [[3]], [[4]]))
        aa = self.seal(self.fixture("aa", [[3]], [[5]]), revisions=revs)
        self.analyse(ab, "--noise", aa, "--baseline", A)
        self.assertEqual(self.data["references"]["runs"], ["aa"])
        changed = self.seal(self.fixture("changed", [[3]], [[6]]), revisions=revs,
                            binaries=("a" * 64, "c" * 64))
        self.assertIn("must be A/A", self.cli(ab, "--noise", changed, expected=2))
        self.assertIn("ambiguous", self.cli(changed, "--baseline", A, expected=2))
        self.assertIn("conflicting mod", self.cli(changed, "--identify", "changed:base=same",
                                                  "--identify", "changed:head=same", expected=2))

    def test_separate_dirty_binaries_and_unknown_no_build_source(self):
        one = self.seal(self.fixture("one", [[1]], [[2]]), modes=("git", "working_tree"), dirty=True)
        two = self.seal(self.fixture("two", [[1]], [[4]]), modes=("cached", "working_tree"), dirty=True,
                        binaries=("a" * 64, "c" * 64))
        reuse = self.seal(self.fixture("reuse", [[2]], [[3]]), modes=("git", "no_build"),
                          revisions=("a" * 40, None), binaries=("a" * 64, "b" * 64))
        self.analyse(one, two, reuse, "--baseline", A)
        self.assertEqual(len(self.data["comparisons"]), 2)
        self.assertEqual(self.data["comparisons"][0]["runs"], ["one", "reuse"])
        self.assertIn("source unknown", self.output)
        self.assertIsNone(self.data["runs"][1]["builds"]["head"]["commit"])
        self.assertTrue(self.data["runs"][0]["manifest"]["metadata"]["checkout"]["dirty"])

    def test_incompatible_fixtures_and_environment(self):
        run = self.seal(self.fixture("main", [[2]], [[3]]))
        for key, options in (("mission_sha256", dict(mission="a")), ("arma", dict(arma="2.24")),
                             ("cba", dict(cba="3.19")), ("bench_probe/lane", dict(seconds=60))):
            aa = self.seal(self.fixture(key.split("/")[0], [[2]], [[2]]),
                           revisions=("a" * 40, "a" * 40), **options)
            self.assertIn("incompatible " + key, self.cli(run, "--noise", aa, expected=2))
        self.assertIn("version unknown", self.cli(self.seal(self.fixture("missing", [[1]], [[3]]), cba=None)))
        self.assertIn("legacy", self.cli(run, self.fixture("old", [[1]], [[3]]), expected=2))

    def test_frame_settings_never_pool_or_serve_as_noise(self):
        stock = self.seal(self.fixture("stock", [[2]], [[3]]))
        explicit = self.seal(self.fixture("explicit", [[2]], [[2]]), revisions=("a" * 40, "a" * 40),
                             frame={"step_trace": False})
        self.cli(stock, "--noise", explicit)  # A manifest from before the settings existed ran at the defaults.
        capped = self.seal(self.fixture("capped", [[2]], [[4]]), frame={"idle_fps": 60}, config="4")
        capped_aa = self.seal(self.fixture("capped_aa", [[2]], [[2]]), revisions=("a" * 40, "a" * 40),
                              frame={"idle_fps": 60}, config="4")
        self.cli(capped, "--noise", capped_aa)
        self.assertIn("incompatible", self.cli(stock, "--noise", capped_aa, expected=2))
        self.assertIn("incompatible", self.cli(stock, capped, expected=2))
        # Same configuration bytes, different launch limit or observer: still refused.
        for name, frame in (("limited", {"limit_fps": 60}), ("traced", {"step_trace": True})):
            other = self.seal(self.fixture(name, [[2]], [[2]]), revisions=("a" * 40, "a" * 40), frame=frame)
            key = next(iter(frame))
            self.assertIn(f"incompatible frame {key}", self.cli(stock, "--noise", other, expected=2))
            self.assertIn(f"incompatible frame {key}", self.cli(stock, other, expected=2))
        with self.assertRaises(ValueError):
            self.seal(self.fixture("bad", [[1]], [[1]]), frame={"idle_fps": 61})
        self.cli(capped, "--noise", capped_aa, "--report", self.md)
        self.assertIn("- frame · idle cap 60 · -limitFPS 1000 on the server", self.md.read_text(encoding="utf-8"))

    def test_hosts_never_pool_or_serve_as_noise(self):
        same = dict(revisions=("a" * 40, "a" * 40))
        here, here_aa = self.seal(self.fixture("here", [[2]], [[3]])), self.seal(self.fixture("here_aa", [[2]], [[2]]), **same)
        there = self.seal(self.fixture("there", [[2]], [[4]]), host="second")
        there_aa = self.seal(self.fixture("there_aa", [[2]], [[2]]), host="second", **same)
        self.cli(here, "--noise", here_aa)
        self.cli(there, "--noise", there_aa, "--report", self.md)
        self.assertIn("host · every server ran on second", self.md.read_text(encoding="utf-8"))
        for runs in ((here, there), (here, "--noise", there_aa), (there, "--noise", here_aa)):
            self.assertIn("incompatible host", self.cli(*runs, expected=2))
        # A reader from before the field refuses the version instead of pooling.
        self.assertEqual([json.loads((run / "manifest.json").read_text())["version"] for run in (here, there)], [1, 2])
        with self.assertRaises(ValueError):
            self.seal(self.fixture("bad", [[1]], [[1]]), host="two words")

    def test_forced_settings_never_pool_or_serve_as_noise(self):
        burst = "bcombat_suppressive_fire_duration_infantry"
        same = ("a" * 40, "a" * 40)
        shipped = self.seal(self.fixture("shipped", [[2]], [[3]]), forced={})
        shipped_aa = self.seal(self.fixture("shipped_aa", [[2]], [[2]]), revisions=same, forced={})
        self.cli(shipped, "--noise", shipped_aa, "--report", self.md)
        self.assertIn("- settings · shipped defaults\n", self.md.read_text(encoding="utf-8"))
        # A manifest from before the settings were recorded ran with the suite's settings file.
        old_aa = self.seal(self.fixture("old_aa", [[2]], [[2]]), revisions=same)
        suite = self.seal(self.fixture("suite", [[2]], [[3]]), forced={burst: "0.2"})
        self.cli(suite, "--noise", old_aa, "--report", self.md)
        self.assertIn(f"- settings · shipped defaults except {burst}=0.2", self.md.read_text(encoding="utf-8"))
        for run in (old_aa, suite):
            self.assertIn("incompatible settings", self.cli(shipped, "--noise", run, expected=2))
        self.assertIn("incompatible settings", self.cli(shipped, suite, expected=2))
        for name, forced in (("other", {"cba_a": "1"}), ("code", {burst: "1; x"}), ("number", {burst: 1})):
            with self.assertRaises(ValueError):
                self.seal(self.fixture(name, [[1]], [[1]]), forced=forced)

    def test_one_sided_switch_is_no_same_build_run(self):
        same, on, off = ("a" * 40, "a" * 40), {"bcombat_dev_body": "true"}, {}
        def seal(name, sides, head=3, **kwargs):
            return self.seal(self.fixture(name, [[2], [2]], [[head], [head]]), revisions=same, forced={}, sides=sides, **kwargs)
        first = seal("ab1-first", ((off, None), (on, None)), overridden={"base": {}, "head": {"bench_probe/lane": ["bcombat_dev_body"]}})
        again = seal("ab1-again", ((off, None), (on, None)), head=5)
        swapped = seal("ab1-swapped", ((on, None), (off, None)))
        control = self.seal(self.fixture("ab1-control", [[2]], [[2.5]]), revisions=same, forced={})
        self.assertEqual(json.loads((first / "manifest.json").read_text())["version"], 2)
        self.assertEqual(json.loads((control / "manifest.json").read_text())["version"], 1)
        out = self.cli(first, again, "--noise", control, "--report", self.md)
        self.assertIn("aaaaaaa → aaaaaaa+bcombat_dev_body=true", out)
        self.assertIn("each side's own setup · base: nothing of its own · head: bcombat_dev_body=true", out)
        self.assertIn("head did not run bcombat_dev_body as the run set it in bench_probe/lane", out)
        self.assertNotIn("identical mounted mod bytes", out)
        self.assertIn("with compatible A/A evidence", out)
        self.assertIn("each side's own setup", self.md.read_text(encoding="utf-8"))
        # The same setup on the other side is the same candidate, turned round.
        self.assertIn("ab1-swapped reversed", self.cli(first, swapped))
        # It is not a control, no other switch pools with it, and no label can hide the difference.
        self.assertIn("must be A/A", self.cli(control, "--noise", first, expected=2))
        self.assertIn("different setups", self.cli(first, "--identify", "ab1-first:base=X", "--identify", "ab1-first:head=X", expected=2))
        other = seal("ab1-other", ((off, None), ({"bcombat_dev_other": "true"}, None)))
        self.assertIn("aaaaaaa → aaaaaaa+bcombat_dev_other=true", self.cli(first, other))
        records = seal("ab1-records", ((off, "on"), (off, "off")))
        self.assertIn("aaaaaaa+records=on → aaaaaaa+records=off", self.cli(records))
        self.assertIn("incompatible inputs", self.cli(first, records, expected=2))
        # A reader or writer that lost the second version refuses the bundle.
        data = json.loads((first / "manifest.json").read_text())
        data["version"] = 1
        (first / "manifest.json").write_text(json.dumps(data))
        self.assertIn("unsupported version", self.cli(first, expected=2))
        for name, sides in (("none", ((off, None), (off, None))), ("bad", ((off, "maybe"), (on, None))), ("value", ((off, None), ({"bcombat_x": "1;"}, None)))):
            with self.assertRaises(ValueError):
                seal("ab1-" + name, sides)

    def test_settings_summary_groups_scenarios_and_shows_one_sided_changes(self):
        off = ["bcombat_x=-1(1250)"]
        lines = manifest.settings_lines({
            "forced_settings": {}, "defaults_differ": {"bcombat_new": [None, "2"]},
            "settings_observed": {"base": {"b/one": off, "b/two": off, "b/three": []},
                                  "head": {"b/one": off, "b/two": off, "b/three": off}}})
        self.assertEqual(lines, [
            "settings · shipped defaults", "shipped defaults that differ, base → head · bcombat_new absent → 2",
            "off the default in b/one, b/two · bcombat_x=-1(1250)", "off the default in base only: b/three · none",
            "off the default in head only: b/three · bcombat_x=-1(1250)"])

    def test_chained_and_fresh_missions_never_pool_or_serve_as_noise(self):
        def chain(name, ids, revisions):
            path = self.fixture(name, [[2]], [[3]], ids=ids)
            # The same mission ran another scene first. Both have their rows.
            lines = (path / "rows.csv").read_text().splitlines(keepends=True)
            (path / "rows.csv").write_text("".join(lines + [line.replace("lane", "before") for line in lines[1:]]))
            (path / "plan.json").write_text(json.dumps([{"bench_probe/before": 1, "bench_probe/lane": 1}]))
            text = (path / "report.md").read_text()
            (path / "report.md").write_text(text + text[text.index("| lane |"):].replace("| lane |", "| before |"))
            return self.seal(path, revisions=revisions) if revisions else path

        aa = ("a" * 40, "a" * 40)
        fresh, fresh_aa = self.seal(self.fixture("fresh", [[2]], [[4]])), self.seal(self.fixture("fresh_aa", [[2]], [[2]]), revisions=aa)
        chained, chained_aa = chain("chained", (A, B), ("a" * 40, "b" * 40)), chain("chained_aa", (A, A), aa)
        self.cli(fresh, "--noise", fresh_aa, "--report", self.md)
        self.assertNotIn("chained", self.md.read_text(encoding="utf-8"))
        self.cli(chained, "--noise", chained_aa, "--report", self.md)
        self.assertIn("missions · chained, up to 2 scenes in one, 1 of 2 scene runs came after another", self.md.read_text(encoding="utf-8"))
        for runs in ((chained, "--noise", fresh_aa), (fresh, "--noise", chained_aa), (fresh, chained)):
            self.assertIn("incompatible missions: chained", self.cli(*runs, expected=2))
        # Runs from before the manifest have a plan as well.
        self.assertIn("incompatible missions", self.cli(self.fixture("old", [[1]], [[3]]), chain("old_chained", (A, B), None), expected=2))

    def test_mod_digest_is_portable_and_covers_extra_files(self):
        original = self.root / "build"
        original.mkdir()
        (original / "main.pbo").write_bytes(b"original")
        copy = shutil.copytree(original, self.root / "cache", copy_function=shutil.copyfile)
        self.assertEqual(manifest.tree_digest(original), manifest.tree_digest(copy))
        (copy / "extra.pbo").write_bytes(b"extra")
        self.assertNotEqual(manifest.tree_digest(original), manifest.tree_digest(copy))

    @unittest.skipUnless(sys.platform.startswith("linux"), "the live runner uses Linux file locks")
    def test_runner_freezes_actual_cache_and_reused_files(self):
        if __package__:
            from . import run_tests as runner
        else:
            import run_tests as runner
        tool = self.root / "hemtt"
        tool.write_bytes(b"tool")
        checkout = dict(revision="b" * 40, dirty=True)
        commit = "a" * 40
        key = commit + "-" + hashlib.sha256(b"toolbuild --no-bin").hexdigest()[:12]
        cache = self.root / "builds" / key
        local = self.root / "local"
        for folder, content in [(cache, b"cache"), (local, b"stale")]:
            (folder / "addons").mkdir(parents=True)
            (folder / "addons/bcombat_main.pbo").write_bytes(content)
        with (patch.object(runner, "HEMTT_BUILD_DIR", local), patch.object(runner, "TEST_OUT_DIR", self.root),
              patch.object(runner, "_git", return_value=commit), patch.object(shutil, "which", return_value=tool),
              patch.object(runner.subprocess, "run", side_effect=AssertionError("unexpected external command")),
              ):
            reused = runner._prepare_ab_build("head", ".", self.root, checkout, no_build=True)
            cached = runner._prepare_ab_build("base", "branch", self.root, checkout, no_build=True)
        for folder in (local, cache):
            (folder / "addons/bcombat_main.pbo").write_bytes(b"replaced")
        self.assertIsNone(reused.revision)
        self.assertEqual(reused.mode, "no_build")
        self.assertEqual(cached.revision, commit)
        self.assertEqual(cached.mode, "cached")
        self.assertEqual(cached.provenance()["pbo_sha256"], hashlib.sha256(b"cache").hexdigest())
        self.assertEqual(reused.provenance()["pbo_sha256"], hashlib.sha256(b"stale").hexdigest())

    def archive(self, *args, expected=0, name="example"):
        tools = self.root / "portable" / "tools"
        self.archive_root = tools.parent / "docs" / "benchmarks"
        if not tools.exists():
            tools.mkdir(parents=True)
            for script in ("archive_benchmarks.py", "analyze_benchmarks.py"):
                shutil.copyfile(TOOL.with_name(script), tools / script)
            shutil.copytree(TOOL.with_name("benchmark_analysis"), tools / "benchmark_analysis",
                            ignore=shutil.ignore_patterns("__pycache__"))
        return self.cli(name, *args, "--purpose", "Review the trial", "--reference", "release-1",
                        expected=expected, tool=tools / "archive_benchmarks.py")

    def test_portable_round_trip(self):
        ab = self.seal(self.fixture("ab1-forward", [[1]], [[2]]))
        aa = self.seal(self.fixture("ab1-noise", [[1]], [[1]]), revisions=("a" * 40, "a" * 40))
        for extra in ("base-s1.log", "bench-1.VR.pbo", "analysis.md"):
            (ab / extra).write_text("never copy")
        self.analyse(ab, "--noise", aa)
        self.archive(ab, "--noise", aa)
        folder = self.archive_root / "example"
        index = json.loads((folder / "index.json").read_text())
        self.assertEqual([r["role"] for r in index["runs"]], ["A/B", "A/A"])
        self.assertEqual(index["purpose"], "Review the trial")
        self.assertEqual(index["reference"], "release-1")
        self.assertNotIn(str(self.root), json.dumps(index))
        for path in (ab, aa):
            items = {item.name for item in (folder / path.name).iterdir()}
            self.assertEqual(items, {*manifest.INPUTS, manifest.MANIFEST})
            for name in items:
                self.assertEqual((path / name).read_bytes(), (folder / path.name / name).read_bytes())
            shutil.rmtree(path)
        moved = folder.rename(self.root / "elsewhere")
        self.cli(moved / ab.name, "--noise", moved / aa.name, "--json", self.export, "--report", self.md,
                 tool=self.root / "portable/tools/analyze_benchmarks.py")
        self.assertEqual(self.report, self.md.read_text())
        self.assertEqual(self.data, json.loads(self.export.read_text()))

    def test_archive_names_no_machine_unasked(self):
        run = self.seal(self.fixture("elsewhere", [[2]], [[3]]), host="second")
        self.assertIn("an archive is public", self.archive(run, expected=2))
        self.archive(run, "--allow-host-name")

    def test_archive_refuses_partial_overwrite_and_symlinks(self):
        ab = self.seal(self.fixture("ab1-good", [[1]], [[2]]))
        bad = self.seal(self.fixture("ab1-bad", [[1]], [[3]]))
        (bad / "rows.csv").write_text("corrupted")
        self.assertIn("SHA-256", self.archive(ab, bad, "--failed-reason", "inspect", expected=2))
        self.assertFalse(self.archive_root.exists())
        self.assertIn("invalid archive", self.archive(ab, name="../escape", expected=2))
        self.assertIn("duplicate", self.archive(ab, ab, expected=2))
        self.assertIn("non-empty", self.archive(ab, "--purpose", "   ", expected=2))
        self.archive(ab)
        index = self.archive_root / "example" / "index.json"
        before = index.read_bytes()
        self.assertIn("already exists", self.archive(ab, expected=2))
        self.assertEqual(index.read_bytes(), before)
        (ab / "rows.csv").unlink()
        (ab / "rows.csv").symlink_to(bad / "rows.csv")
        self.assertIn("regular file", self.archive(ab, name="another", expected=2))
        self.assertEqual(list(self.archive_root.iterdir()), [index.parent])

    @unittest.skipUnless(shutil.which("git"), "requires local Git")
    def test_collection_names_override_build_ignores_only_under_archive(self):
        ab = self.seal(self.fixture("build", [[1]], [[2]]))
        for name in ("build", "releases"):
            self.archive(ab, name=name)
        root = self.archive_root.parents[1]
        project = TOOL.parents[1]
        for relative in (".gitignore", "docs/benchmarks/.gitignore"):
            shutil.copyfile(project / relative, root / relative)
        subprocess.run(["git", "init", "-q", str(root)], check=True)
        paths = ["docs/benchmarks/.staging-temp/index.json", "build/index.json", "releases/index.json"]
        evidence = [str(p.relative_to(root)) for p in self.archive_root.rglob("*") if p.is_file()]
        ignored = subprocess.run(["git", "check-ignore", "--", *paths, *evidence], cwd=root, check=True,
                                 capture_output=True, text=True)
        self.assertEqual(ignored.stdout.splitlines(), paths)

    def test_archive_exception_requires_complete_failed_evidence(self):
        bad = self.fixture("failed", [[1]], [[2]], problem="base-s1: fixture failed")
        self.assertIn("allow-legacy", self.archive(bad, expected=2))
        self.assertIn("failed-reason", self.archive(bad, "--allow-legacy", expected=2))
        args = ("--allow-legacy", "--failed-reason", "document failure")
        self.archive(bad, *args)
        index = json.loads((self.archive_root / "example/index.json").read_text())
        self.assertTrue(index["runs"][0]["excluded"])
        self.assertIn("legacy", index["runs"][0]["provenance"])
        self.assertIn("EXCLUDED", self.cli(self.archive_root / "example" / "failed"))
        (bad / "rows.csv").write_text((bad / "rows.csv").read_text().replace(",2\n", ",9\n"))
        self.assertIn("inconsistent", self.archive(bad, *args, expected=2, name="mixed"))

    def test_archive_requires_related_references(self):
        ab = self.seal(self.fixture("ab", [[1]], [[2]]))
        aa = self.seal(self.fixture("aa", [[2]], [[2]], scenario="far"), revisions=("a" * 40, "a" * 40))
        self.assertIn("no scenario", self.archive(ab, "--noise", aa, expected=2))
        other = self.seal(self.fixture("other", [[1]], [[3]]))
        self.assertIn("must be A/A", self.archive(ab, "--noise", other, expected=2))
        self.assertIn("without failed", self.archive(ab, "--failed-reason", "why", expected=2))

    def test_archive_copy_error_leaves_no_partial_selection(self):
        ab = self.seal(self.fixture("ab", [[1]], [[2]]))
        self.archive(ab, name="first")
        tools = self.root / "portable/tools"
        wrapper = tools / "copy_error.py"
        wrapper.write_text(
            "import archive_benchmarks as archive\n"
            "from unittest.mock import patch\n"
            "with patch('shutil.copyfile', side_effect=OSError('simulated copy error')):\n"
            "    raise SystemExit(archive.main())\n")
        error = self.cli("second", ab, "--purpose", "test", "--reference", "v1", tool=wrapper, expected=2)
        self.assertIn("simulated copy error", error)
        self.assertEqual([p.name for p in self.archive_root.iterdir()], ["first"])

    def analyse(self, *args):
        self.output = self.cli(*args, "--report", self.md, "--json", self.export)
        self.report = self.md.read_text(encoding="utf-8")
        self.data = json.loads(self.export.read_text(encoding="utf-8"))
        groups = self.data["comparisons"] or [self.data["references"]]
        return {m["metric"]: m for m in groups[0]["metrics"]}

    def test_raw_rows_and_worker_mapping(self):
        path = self.fixture("first", [[1, 2], [5, 8]], [[3, 4], [5, 8]])
        metric = self.analyse(path)["x"]
        result = metric["estimate"]
        self.assertEqual(result["baseline"]["mean"], 4)
        self.assertEqual(result["candidate"]["mean"], 5)
        self.assertEqual(result["delta"], 1)
        self.assertEqual(result["relative_pct"], 25)
        self.assertEqual(result["repeat_deltas"], [2, 0])
        self.assertEqual([p["worker"] for p in metric["runs"][0]["repeats"]], [2, 1])
        self.assertEqual(self.data["runs"][0]["cases"][0]["rows"][1]["trial"], 1)
        self.assertIn("0−/1=/1+", self.report)
        self.assertNotIn("999", self.report)

    def test_reverse_and_hand_calculated_weights(self):
        # Short run 2 -> 6 (Δ+4). Reversed long run 10 -> 9 (Δ-1).
        # Equal run weights give 6 -> 7.5 (Δ+1.5). Pooling eight rows per side gives Δ+0.25.
        short = self.fixture("short", [[1, 3]], [[5, 7]])
        long = self.fixture("long", [[7, 9], [8, 10], [9, 11]], [[10, 10]] * 3, ids=(B, A))
        metric = self.analyse(long, short, "--baseline", A, "--candidate", B)["x"]
        result = metric["estimate"]
        self.assertEqual(result["baseline"]["mean"], 6)
        self.assertEqual(result["candidate"]["mean"], 7.5)
        self.assertEqual(result["delta"], 1.5)
        self.assertEqual(result["relative_pct"], 25)
        self.assertEqual(result["run_deltas"], [-1, 4])
        self.assertEqual(result["repeat_deltas"], [-2, -1, 0, 4])
        self.assertIn("opposite run signs", self.output)
        self.assertIn("long reversed", self.output)
        self.assertEqual(self.data["runs"][0]["baseline_side"], "head")

    def test_aa_orientation_and_separation(self):
        rev = self.fixture("rev", [[0.47875]], [[0.696875]], ids=(B, A))
        aa = self.fixture("noise", [[0.3], [0.5325]], [[0.5], [0.5425]], ids=(A, A))
        m = self.analyse(rev, "--noise", aa)["x"]
        self.assertEqual(m["estimate"]["delta"], -0.218125)
        self.assertEqual(m["estimate"]["runs"], ["rev"])
        self.assertEqual(m["reference"]["run_deltas"], [0.105])
        self.assertEqual(m["reference"]["repeat_deltas"], [0.2, 0.01])
        self.assertIn("A/A +0.105", self.output)
        self.assertEqual(self.analyse(aa)["x"]["estimate"]["delta"], 0.105)
        self.assertFalse(self.data["comparisons"])
        self.assertIn("A/A reference", self.output)

    def test_no_unrelated_noise(self):
        ab = self.fixture("ab", [[2]], [[3]])
        aa = self.fixture("wrong", [[1]], [[2]], ids=(C, C))
        ba = self.fixture("ba", [[3]], [[1]], ids=(B, A))
        self.assertIn("A/A", self.cli(ab, "--noise", ba, expected=2))
        self.assertIn("incompatible", self.cli(ab, "--noise", aa, expected=2))
        wide = self.fixture("wide", [[1, 2]], [[1, 1]], ids=(A, A))
        m = self.analyse(ab, "--noise", wide)["x"]
        self.assertIsNone(m["reference"])
        self.assertIn("A/A trial layout differs", self.report)

    def test_zero_small_negative_and_precision(self):
        base = {"zero": 0, "small": "1e-8", "negative": -1, "fine": "1.00001", "cross": 2}
        head = {"zero": 1, "small": 1, "negative": -2, "fine": "1.00002", "cross": -3}
        metrics = self.analyse(self.fixture("bounds", [[base]], [[head]]))
        for key in ("zero", "small", "negative", "cross"):
            self.assertIsNone(metrics[key]["estimate"]["relative_pct"])
        self.assertEqual(metrics["zero"]["estimate"]["baseline"]["n"], 1)
        self.assertEqual(metrics["fine"]["estimate"]["delta"], 0.00001)
        self.assertEqual(self.data["runs"][0]["cases"][0]["rows"][0]["values"]["small"], "1e-8")

    def test_conditional_measurement_and_availability(self):
        # Trial-weighted within a run: (10 + 8 + 6) / 3 = 8, not a mean of repeat means (7.5).
        path = self.fixture("condition", [[10, 8], [6, "na"]], [[4, "na"], ["na", "na"]])
        m = self.analyse(path)["x"]["estimate"]
        self.assertEqual(m["baseline"]["mean"], 8)
        self.assertEqual(m["candidate"]["mean"], 4)
        self.assertEqual(m["candidate"]["na"], 3)
        self.assertEqual(m["delta"], -4)
        self.assertEqual(m["availability_delta"], -0.5)
        self.assertEqual(m["repeat_deltas"], [-5])
        self.assertIn("1/4, 3 na", self.output)
        self.assertIn("-50 pp", self.output)

    def test_zero_event_runs_contribute_only_to_availability(self):
        first = self.fixture("one", [[2, 4]], [["na", "na"]])
        second = self.fixture("two", [[5, 5], [5, 5]], [[4, 4], [4, 4]])
        only = self.analyse(first)["x"]["estimate"]
        self.assertIsNone(only["delta"])
        self.assertIn("3 (2/2) → na (0/2", self.output)
        m = self.analyse(first, second)["x"]["estimate"]
        self.assertEqual(m["runs"], ["one", "two"])
        self.assertEqual(m["value_runs"], ["two"])
        self.assertEqual(m["delta"], -1)
        self.assertEqual(m["candidate"]["n"], 4)
        self.assertEqual(m["baseline"]["value_n"], 4)
        self.assertEqual(m["candidate"]["availability"], 0.5)
        self.assertEqual(m["availability_delta"], -0.5)
        self.assertIn("50% mean availability", self.report)
        self.assertIn("6/6, 4 used", self.report)
        self.assertIn("both measured in 1/2 runs", self.report)

    def test_categories_have_counts_and_equal_run_shares(self):
        first = self.fixture("first", [["UP", "na"]], [["DOWN", "UP"]])
        second = self.fixture("second", [["DOWN", "DOWN"]] * 2, [["DOWN", "DOWN"]] * 2)
        m = self.analyse(first, second)["x"]
        self.assertEqual(m["runs"][0]["baseline"]["counts"], {"UP": 1})
        self.assertEqual(m["estimate"]["baseline"]["shares"], {"DOWN": 0.5, "UP": 0.5})
        self.assertEqual(m["estimate"]["category_delta"], {"DOWN": 0.25, "UP": -0.25})
        self.assertIsNone(m["estimate"]["delta"])
        self.assertIn("UP -25 pp", self.output)
        text = self.fixture("text", [["1/2", "UP|LOW"]], [["UP", "LOW"]])
        self.assertEqual(self.analyse(text)["x"]["estimate"]["kind"], "categorical")
        self.assertIn(r"UP\|LOW", self.report)

    def test_absent_vs_na_and_sparse_layout(self):
        left = [[{"old": 1, "time": "na", "lane0": 0}, {"old": 0, "time": "na"}]]
        right = [[{"new": 3, "time": "na", "lane0": 1}, {"new": 3, "time": "na"}]]
        m = self.analyse(self.fixture("schema", left, right))
        self.assertIsNone(m["old"]["estimate"])
        self.assertIsNone(m["new"]["estimate"])
        self.assertEqual(m["old"]["runs"][0]["candidate"]["absent"], 2)
        self.assertEqual(m["time"]["estimate"]["baseline"]["na"], 2)
        self.assertIsNone(m["time"]["estimate"]["delta"])
        self.assertEqual(m["lane0"]["estimate"]["support"], [0])
        self.assertEqual(m["lane0"]["estimate"]["baseline"]["absent"], 1)
        self.assertEqual(m["lane0"]["estimate"]["delta"], 1)
        self.assertIn("absent", self.report)

    def test_incompatible_types_or_layouts_do_not_pool(self):
        ab = self.fixture("ab", [[1]], [[10]])
        text = self.fixture("category", [["slow"]], [["fast"]])
        wide = self.fixture("wide", [[1, 2]], [[10, 11]])
        mixed = self.fixture("mixed", [[1]], [["fast"]])
        for run in (text, wide):
            metric = self.analyse(ab, run)["x"]
            self.assertIsNone(metric["estimate"])
            self.assertIn("incompatible", metric["reason"])
        self.assertIsNone(self.analyse(mixed)["x"]["estimate"])
        self.assertIn("mixed numeric", self.output)

    def test_schema_change_between_runs_is_visible(self):
        first = self.fixture("a", [[{"new": 2}]], [[{"new": 1}]])
        second = self.fixture("b", [[{"old": 10}]], [[{"old": 11}]])
        m = self.analyse(first, second)
        self.assertEqual(m["new"]["estimate"]["runs"], ["a"])
        self.assertEqual(m["old"]["estimate"]["runs"], ["b"])
        self.assertIn("metric absent from this run", self.report)

    def test_unhealthy_run_excluded_even_outside_filter(self):
        problem = "base-s3: bench_other: fixture failed"
        bad = self.fixture("bad", [[1]], [[999]], problem=problem)
        good = self.fixture("good", [[1]], [[0]])
        m = self.analyse(bad, good, "--benchmark", "probe")["x"]
        self.assertEqual(m["estimate"]["runs"], ["good"])
        self.assertEqual(m["estimate"]["delta"], -1)
        self.assertIn("EXCLUDED bad", self.output)
        self.assertIn(problem, self.output)
        self.assertEqual(self.data["runs"][0]["problems"], [problem])
        self.assertIsNone(self.analyse(bad)["x"]["estimate"])
        self.assertIn("No combined estimates", self.output)
        self.assertIn("Δ +998", self.output)

    def test_unhealthy_reference_never_reaches_estimate(self):
        ab = self.fixture("clean", [[2]], [[3]])
        aa = self.fixture("noisy", [[2]], [[3]], ids=(A, A), problem="head-s1: script error")
        m = self.analyse(ab, "--noise", aa)["x"]
        self.assertIsNone(m["reference"])
        self.assertIn("EXCLUDED noisy", self.output)

    def test_missing_trial_and_whole_repeat(self):
        incomplete = self.fixture("short", [[0, 1], [None, None]], [[0, None], [None, None]])
        m = self.analyse(incomplete)["x"]
        self.assertEqual(m["runs"][0]["candidate"]["missing"], 3)
        self.assertEqual(m["runs"][0]["candidate"]["absent"], 0)
        self.assertIsNone(m["estimate"])
        self.assertIn("rep 2 missing trials [0, 1]", self.report)
        self.analyse(incomplete, "--trial", 0)
        self.assertIn("1 missing", self.report)

    def test_duplicate_rows_are_discarded_and_excluded(self):
        path = self.fixture("dup", [[1, 3]], [[4, 5]])
        csv_path = path / "rows.csv"
        lines = csv_path.read_text().splitlines()
        csv_path.write_text("\n".join(lines + [lines[1]]) + "\n")
        m = self.analyse(path)["x"]
        self.assertIsNone(m["estimate"])
        self.assertEqual(m["runs"][0]["baseline"]["n"], 1)
        self.assertEqual(m["runs"][0]["baseline"]["mean"], 3)
        self.assertIn("duplicate base", self.output)

    def test_plan_and_worker_checks(self):
        path = self.fixture("plan", [[1], [2]], [[2], [3]])
        plan = path / "plan.json"
        plan.write_text('[{"bench_probe/lane": 1}, {"bench_probe/lane": 1, "bench_extra/none": 2}]')
        self.assertIsNone(self.analyse(path)["x"]["estimate"])
        for reason in ("duplicate assignment", "unplanned repeats", "bench_extra/none has no rows"):
            self.assertIn(reason, self.report)
        for content in ("{", "[]", "[{}]", '[{"bench_probe/lane": true}]',
                        '[{"bench_probe/lane": 1, "bench_probe/lane": 2}]'):
            plan.write_text(content)
            self.assertIn("plan.json", self.cli(path, expected=2))

    def test_missing_artifacts(self):
        path = self.fixture("partial", [[1]], [[2]])
        (path / "plan.json").unlink()
        self.assertIsNone(self.analyse(path)["x"]["estimate"])
        self.assertIn("missing plan.json", self.output)
        (path / "report.md").unlink()
        self.assertIsNone(self.analyse(path)["x"]["estimate"])
        self.assertIn("missing report.md", self.output)
        self.assertIn("unknown@partial.head", self.output)
        (path / "rows.csv").unlink()
        self.assertIn("rows.csv", self.cli(path, expected=2))

    def test_no_rows_still_reports_fixture_failure(self):
        path = self.fixture("failed", [[1]], [[2]], problem="base-s1: did not finish")
        (path / "rows.csv").write_text("build,bench,scenario,trial,rep\n")
        self.assertFalse(self.analyse(path))
        self.assertIn("did not finish", self.output)
        self.assertIn("no observations", self.report)
        self.assertIn("no rows for planned repeats", self.report)

    def test_crossed_report_and_csv(self):
        path = self.fixture("crossed", [[1]], [[2]])
        report = path / "report.md"
        report.write_text(report.read_text().replace("| lane |", "| other |"))
        self.assertIsNone(self.analyse(path)["x"]["estimate"])
        self.assertIn("rows.csv and report.md disagree", self.output)

    def test_conflicting_metadata_and_headings(self):
        path = self.fixture("ambiguous", [[1]], [[2]])
        report = path / "report.md"
        original = report.read_text()
        report.write_text(original.replace("base | head", "head | base"))
        self.assertIn("headed base, head", self.cli(path))
        report.write_text(original.replace(HEALTHY, HEALTHY + "\n" + HEALTHY))
        self.assertIn("multiple run health", self.cli(path))
        report.write_text(original)
        self.seal(path, binaries=("a" * 64, "a" * 64))
        self.assertIn("identical mounted mod bytes", self.cli(path))

    def test_same_layout_swap_before_filtering(self):
        def advance(name, x, y):
            return self.fixture(name, [[{"wAdvance": x, "other": 0}]], [[{"wAdvance": y, "other": 1}]],
                                bench="bench_advance", scenario="advance_limited")
        first = advance("653b6343", 41.95, 68)
        second = advance("cfcdbefc", 43.15, 51.05)
        self.assertEqual(self.analyse(first)["wAdvance"]["estimate"]["delta"], 26.05)
        shutil.copyfile(second / "rows.csv", first / "rows.csv")
        self.assertIsNone(self.analyse(first, "--metric", "other", "--baseline", B)["other"]["estimate"])
        self.assertIn("bench_advance/advance_limited/wAdvance base", self.output)
        self.assertIn("41.95", self.report)
        self.assertIn("43.15", self.report)

    def test_portable_float_rendering(self):
        # With sequential binary64 addition the base displays as 0.03.
        # Compensated addition gives 0.02. The estimate uses the raw decimal rows.
        values = [0, 0.01, 0.03, 0.06]
        self.assertEqual(comparison_cells(list(map(str, values)), ["1"]), ("0.02", "1.00", "+0.97"))
        for kind in ("legacy", "original-v1", "current-v1"):
            for cell in ("0.02", "0.03"):
                with self.subTest(kind=kind, cell=cell):
                    path = self.fixture(kind + cell, [values], [[1] * 4])
                    report = path / "report.md"
                    report.write_text(report.read_text().replace("| x | 0.02 |", f"| x | {cell} |"))
                    if kind != "legacy":
                        self.seal(path, trials=4, table_sum=None if kind == "original-v1" else "neumaier-v1")
                    estimate = self.analyse(path)["x"]["estimate"]
                    if kind == "current-v1" and cell == "0.03":
                        self.assertIsNone(estimate)
                    else:
                        self.assertEqual(estimate["delta"], 0.975)

    def test_historical_rounding_must_match_one_whole_report(self):
        values = [{"x": v, "y": v} for v in (0, 0.01, 0.03, 0.06)]
        for name in ("legacy", "original-v1"):
            path = self.fixture(name, [values], [[{"x": 1, "y": 1}] * 4])
            report = path / "report.md"
            text = report.read_text()
            self.assertIn("| x | 0.02 |", text)
            report.write_text(text.replace("| x | 0.02 |", "| x | 0.03 |"))
            if name == "original-v1":
                self.seal(path, trials=4, table_sum=None)
            self.assertIsNone(self.analyse(path, "--metric", "y")["y"]["estimate"])
            self.assertIn("report.md", self.output)

    def test_display_precision_and_coverage(self):
        a = [{"x": 1.004, "mode": "Z", "time": "na", "sparse": 3}, {"mode": "na", "time": 0}]
        b = [{"x": 1.006, "mode": "A", "time": "na"}, {"mode": "A", "time": "na"}]
        path = self.fixture("rounding", [a], [b])
        report = path / "report.md"
        original = report.read_text()
        self.assertIn("| x | 1.00 | 1.01 | +0.00 |", original)
        self.assertEqual(self.analyse(path, "--baseline", B)["x"]["estimate"]["delta"], -0.002)
        for old, new in [("1.01", "1.00"), ("+0.00", "-0.01"), ("0.00 (1/2)", "0.00"),
                         ("na (0/2)", "na (0/3)"), ("Z×1, na×1", "Z×2"), ("–", "0.00")]:
            with self.subTest(old=old):
                self.assertIn(old, original)
                report.write_text(original.replace(old, new))
                self.assertIsNone(self.analyse(path)["x"]["estimate"])
                self.assertIn("report.md", self.output)

    def test_working_trees_and_explicit_identities(self):
        for label, tree, dirty in (("dirty", TREE, True), ("clean", "working tree (aaaaaaa)", False)):
            first = self.fixture(label + "1", [[2]], [[3]], ids=(A, tree))
            second = self.fixture(label + "2", [[2]], [[5]], ids=(A, tree))
            self.analyse(first, second)
            self.assertEqual(len(self.data["comparisons"]), 2)
            self.assertIn("Working trees", self.output)
            self.assertEqual("uncommitted changes" in self.output, dirty)
            info = self.data["runs"][0]["builds"]["head"]
            self.assertEqual(info["commit"], A)
            self.assertIs(info["dirty"], dirty)
            self.assertNotEqual(info["identity"], A)
            m = self.analyse(first, second, "--baseline", A, "--candidate", "saved",
                             "--identify", first.name + ":head=saved", "--identify", second.name + ":head=saved")
            self.assertEqual(m["x"]["estimate"]["delta"], 2)
            self.assertIn("saved (explicit)", self.report)
        self.assertIn("must name", self.cli(first, "--baseline", A, "--candidate", B, expected=2))

    def test_unknown_identity_and_ambiguous_noise(self):
        ab = self.fixture("ab", [[1]], [[2]], ids=("work in progress", B))
        aa = self.fixture("aa", [[1]], [[2]], ids=(TREE, TREE))
        self.assertIn("unknown@ab.base", self.cli(ab))
        self.assertIn("must be A/A", self.cli(ab, "--noise", aa, expected=2))
        m = self.analyse(ab, "--noise", aa, "--identify", "ab:base=tree",
                         "--identify", "aa:base=tree", "--identify", "aa:head=tree")
        self.assertEqual(m["x"]["reference"]["run_deltas"], [1])
        self.assertIn("unknown side", self.cli(ab, "--identify", "typo:base=id", expected=2))
        self.assertIn("duplicate", self.cli(ab, "--identify", "ab:base=id", "--identify", "ab:base=id", expected=2))

    def test_incompatible_builds_and_multiple_candidates(self):
        ab = self.fixture("ab", [[1]], [[2]])
        ca = self.fixture("ca", [[9]], [[2]], ids=(C, A))
        cd = self.fixture("cd", [[1]], [[2]], ids=(C, "ddddddd"))
        self.analyse(ab, ca, "--candidate", C, "--candidate", B)
        self.assertEqual([g["candidate"] for g in self.data["comparisons"]], [B, C])
        self.assertEqual(self.data["comparisons"][1]["metrics"][0]["estimate"]["delta"], 7)
        self.assertIn("incompatible", self.cli(ab, cd, expected=2))
        self.assertIn("incompatible", self.cli(ab, "--baseline", C, expected=2))
        self.assertIn("conflicting Git", self.cli(ab, "--identify", "ab:base=" + B, expected=2))

    def test_duplicate_inputs_and_copies(self):
        first = self.fixture("original", [[1]], [[2]])
        alias = self.root / "alias"
        alias.symlink_to(first)
        copy = self.root / "copy"
        shutil.copytree(first, copy)
        for path in (first, alias, copy):
            self.assertIn("duplicate", self.cli(first, path, expected=2))
        changed = self.fixture("changed", [[1]], [[2]], ids=(A, C))
        self.analyse(first, changed)
        self.assertIn("identical rows.csv", self.output)
        original = self.report
        self.analyse(changed, first)
        self.assertEqual(self.report, original)

    def test_selection_keeps_scenarios_separate(self):
        a = self.fixture("a", [[1, 7]], [[2, 11]], bench="bench_one", scenario="same")
        b = self.fixture("b", [[5, 2]], [[1, 1]], bench="bench_two", scenario="same")
        c = self.fixture("c", [[1, 2]], [[2, 3]], bench="bench_one", scenario="other")
        self.analyse(a, b, c)
        self.assertEqual(len(self.data["comparisons"][0]["metrics"]), 3)
        m = self.analyse(a, b, c, "--benchmark", "ONE", "--scenario", "sam", "--metric", "X,Y", "--trial", 1)
        self.assertEqual(m["x"]["estimate"]["delta"], 4)
        self.assertEqual(m["x"]["estimate"]["support"], [1])
        self.assertIn("No matching rows in b, c", self.output)
        self.assertIn("no comparison metrics", self.cli(a, "--metric", "zzz", expected=2))
        self.assertIn("no comparison metrics", self.cli(a, "--trial", 2, expected=2))

    def test_review_priorities_and_related_metrics(self):
        left = {"wCovArr": 1, "wCovMove": 1.5, "wCovLost": 0, "wAdvance": 0, "wLostShare": 0}
        right = {"wCovArr": 0.5, "wCovMove": 1.2, "wCovLost": 0.1, "wAdvance": 90, "wLostShare": "na"}
        path = self.fixture("attack", [[left]], [[right]], bench="bench_attack")
        self.analyse(path, "--top", 1)
        self.assertIn("Availability · bench_attack/lane/wLostShare", self.output)
        self.assertIn("Related Δ", self.output)
        self.assertIn("wCovArr -0.5", self.output)
        self.assertIn("per west soldier", self.output)
        self.assertIn("probability per request", self.output)
        self.assertIn("wAdvance | m/west", self.report)
        self.analyse(path, "--top", 1, "--metric", "wCov")
        self.assertIn("Change · bench_attack/lane/wCovArr", self.output)
        self.assertNotIn("wAdvance |", self.report)

    def test_report_links_resolve_for_each_candidate_and_reference(self):
        ab = self.fixture("ab", [[1]], [[2]])
        ac = self.fixture("ac", [[1]], [[3]], ids=(A, C))
        aa = self.fixture("aa", [[2]], [[2]], ids=(A, A))
        for args in ((ab, ac, "--noise", aa), (aa,)):
            self.analyse(*args)
            links = re.findall(r"\]\(#(case-[\d-]+)\)", self.report)
            anchors = re.findall(r'<a id="(case-[\d-]+)">', self.report)
            self.assertGreater(len(links), 0)
            self.assertEqual(len(anchors), len(set(anchors)))
            self.assertTrue(set(links) <= set(anchors))

    def test_related_changes_require_same_run_coverage(self):
        left, right = {"wCovMove": 1, "wCovArr": 1}, {"wCovMove": 0.75, "wCovArr": 0.5}
        first = self.fixture("a", [[left]], [[right]], bench="bench_attack")
        second = self.fixture("b", [[{"wCovArr": 1}]], [[{"wCovArr": 0.7}]], bench="bench_attack")
        self.analyse(first, second, "--top", 1)
        self.assertIn("Check coverage", self.output)
        self.assertNotIn("Related Δ", self.output)

    def test_multiple_aa_runs_remain_separate_with_signs(self):
        ab = self.fixture("change", [[1]], [[2]])
        aa1 = self.fixture("a1", [[1]], [[2]], ids=(A, A))
        aa2 = self.fixture("a2", [[3], [6]], [[2], [3]], ids=(A, A))
        m = self.analyse(ab, "--noise", aa2, "--noise", aa1)["x"]
        self.assertEqual(m["estimate"]["run_deltas"], [1])
        self.assertEqual(m["reference"]["run_deltas"], [1, -2])
        self.assertEqual(m["reference"]["repeat_deltas"], [1, -1, -3])

    def test_only_jointly_measured_repeats_have_deltas(self):
        ab = self.fixture("disjoint", [[2], ["na"]], [["na"], [5]])
        e = self.analyse(ab)["x"]["estimate"]
        self.assertEqual(e["delta"], 3)
        self.assertEqual(e["repeat_deltas"], [])
        self.assertIn("0/2 paired repeats", self.output)

    def test_determinism_across_input_order_and_no_input_mutation(self):
        first = self.fixture("first", [[{"x": 2, "y": 0}]], [[{"x": 3, "y": 1}]])
        second = self.fixture("second", [[1]], [[2]])
        before = {p: p.read_bytes() for run in (first, second) for p in run.iterdir()}
        self.analyse(first, second, "--baseline", A)
        prior = (self.report, self.output, self.export.read_bytes())
        self.analyse(second, first, "--baseline", A)
        self.assertEqual(prior, (self.report, self.output, self.export.read_bytes()))
        self.assertEqual(before, {p: p.read_bytes() for run in (first, second) for p in run.iterdir()})

    def test_output_paths_cannot_clobber_inputs(self):
        run = self.fixture("run", [[1]], [[2]])
        alias = self.root / "alias"
        alias.symlink_to(run / "rows.csv")
        for path in (run / "report.md", run / "new.json", alias):
            self.assertIn("input directory", self.cli(run, "--report", path, expected=2))
        outside = self.root / "external-report"
        (run / "report.md").rename(outside)
        (run / "report.md").symlink_to(outside)
        self.assertIn("overwrite an input", self.cli(run, "--json", outside, expected=2))
        self.assertIn("different files", self.cli(run, "--report", self.md, "--json", self.md, expected=2))
        self.assertFalse(self.md.exists())

    def test_help_and_bad_inputs(self):
        self.assertIn("--identify", self.cli("--help"))
        self.assertIn("run directory", self.cli(self.root / "not-a-run", expected=2))
        path = self.fixture("bad", [[1]], [[2]])
        self.assertIn("--top", self.cli(path, "--top", 0, expected=2))
        header = "build,bench,scenario,rep,trial,x\n"
        for csv_text in ("no,usable,columns\n", header.replace("x", "x,x"),
                         header + "base,b,s,1,0\n", header + "other,b,s,1,0,1\n",
                         header + "base,b,s,1,0,NaN\n", header + "head,b,s,1,-1,2\n"):
            (path / "rows.csv").write_text(csv_text)
            self.assertIn("rows.csv", self.cli(path, expected=2))


@unittest.skipUnless(sys.platform.startswith("linux"), "the live runner uses Linux file locks")
class RunnerInputs(unittest.TestCase):
    def setUp(self):
        if __package__:
            from . import run_tests as runner
        else:
            import run_tests as runner
        self.runner = runner
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.checkout = dict(revision="a" * 40, dirty=False)

    @unittest.skipUnless(shutil.which("git"), "requires local Git")
    def test_untracked_edit_while_waiting_for_base(self):
        runner = self.runner
        subprocess.run(["git", "init", "-q", str(self.root)], check=True)
        git = runner._git

        def local_git(*args):
            if args == ("rev-parse", "HEAD"):
                return self.checkout["revision"]
            return git("-c", "status.showUntrackedFiles=no", *args, cwd=self.root)

        with (patch.object(runner, "_git", side_effect=local_git),
              patch.object(runner, "TEST_OUT_DIR", self.root / "out"),
              patch.object(runner, "run_hemtt_build") as build):
            checkout = runner.ab_checkout()
            self.assertFalse(checkout["dirty"])
            (self.root / "addons").mkdir()
            (self.root / "addons/new.sqf").write_text("changed while building base")
            self.assertTrue(runner.ab_checkout()["dirty"])
            with self.assertRaisesRegex(RuntimeError, "dirty state changed"):
                runner._prepare_ab_build("head", ".", self.root, checkout, no_build=False)
            build.assert_not_called()

    def test_revision_or_dirty_addon_changes_during_build(self):
        runner = self.runner
        self.checkout["dirty"] = True
        addon = self.root / "addons/main.sqf"
        addon.parent.mkdir()
        addon.write_text("already dirty")
        pbo = self.root / "built/addons/bcombat_main.pbo"
        pbo.parent.mkdir(parents=True)
        pbo.write_bytes(b"build")
        with (patch.multiple(runner, REPO_ROOT=self.root, TEST_OUT_DIR=self.root / "out",
                             HEMTT_BUILD_DIR=pbo.parent.parent),
              patch.object(runner, "ab_checkout", return_value=self.checkout) as sample,
              patch.object(runner, "run_hemtt_build", side_effect=lambda: addon.write_text("edited again"))):
            with self.assertRaisesRegex(RuntimeError, "inputs changed"):
                runner._prepare_ab_build("head", ".", self.root / "first", self.checkout, no_build=False)
            sample.side_effect = [self.checkout, dict(self.checkout, revision="b" * 40)]
            with self.assertRaisesRegex(RuntimeError, "revision"):
                runner._prepare_ab_build("head", ".", self.root / "second", self.checkout, no_build=False)

    def test_ab_workers_get_frozen_server_config(self):
        runner = self.runner
        mission = self.root / "fixture"
        mission.mkdir()
        config = self.root / "source.cfg"
        config.write_text("original")
        hashes = manifest.tree_digest(mission), manifest.file_digest(config)
        with (patch.multiple(runner, MISSION_SRC_DIR=mission, SERVER_CFG_PATH=config),
              patch.object(runner, "ab_checkout", return_value=self.checkout)):
            _, frozen = runner.freeze_ab_fixtures(self.root / "first", self.checkout, *hashes)
            config.write_text("changed")
            self.assertEqual(frozen.read_text(), "original")
            with self.assertRaisesRegex(RuntimeError, "inputs changed"):
                runner.freeze_ab_fixtures(self.root / "second", self.checkout, *hashes)
            config.write_text("original")
            self.assertEqual(manifest.file_digest(frozen), hashes[1])

    def ab(self, *options):
        """One `ab` run of one scene without servers: each mission logs what its own PBO would make a server log."""
        runner = self.runner
        mission = self.root / "fixture"
        if not mission.exists():
            (mission / "bench").mkdir(parents=True)
            (mission / "initServer.sqf").write_text('private _bench = [\n\t["bench_probe", "bench\\bench_probe.sqf"]\n];\n')
            (mission / "bench/bench_probe.sqf").write_text('private _scenarios = [\n\t["lane", 10, 1, 0]\n];\n')
            (mission / runner.SETTINGS_FILE).write_text("force bcombat_suite = 1;")
            (self.root / "source.cfg").write_text("original")
            (self.root / "mod/addons").mkdir(parents=True)
            (self.root / "mod/addons/bcombat_main.pbo").write_bytes(b"mod")

        def dispatch(args, run_id, tasks, **_):
            results = []
            for spec, pbo, label, _mod in tasks:
                data = pbo.read_bytes()
                self.assertNotIn(b"bcombat_suite", data)
                logged = " ".join(f"{name}={value}(false)" for name, value in
                                  re.findall(r"force (\w+) = ([^;]+);", data.decode("latin-1"))) or "none"
                lines = ["[BCOMBAT_TEST] SUITE_START", "[BCOMBAT_TEST] DEFAULTS boot bcombat_dev_body=false bcombat_other=false",
                         f"[BCOMBAT_TEST] SETTINGS boot {logged}", f"[BCOMBAT_TEST] SETTINGS bench_probe/lane {logged}",
                         *(['[BC_ACT] ["DEF",1]'] if b"BCT_actionRecordsAsked = 1;" in data else []),
                         "[BCOMBAT_BENCH] bench=bench_probe scenario=lane trial=0 x=1", "[BCOMBAT_TEST] PASS bench_probe",
                         "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0"]
                results.append(runner.ShardResult(spec, label, 1.0, runner.parse_rpt_log(lines), [s + "\n" for s in lines], {}))
            return results

        build = lambda label, ref, *_, **__: runner.AbBuild(label, ref, f"`Git build` ({'a' * 40})", self.root / "mod", "git", "a" * 40)
        args = runner.build_parser().parse_args(["ab", *options])
        with (patch.multiple(runner, MISSION_SRC_DIR=mission, INIT_SERVER_PATH=mission / "initServer.sqf",
                             SERVER_CFG_PATH=self.root / "source.cfg", TEST_OUT_DIR=self.root / "out", dispatch=dispatch,
                             _prepare_ab_build=build, ab_checkout=lambda: self.checkout, check_docker_available=lambda: None,
                             docker_volume_exists=lambda _: True),
              redirect_stdout(io.StringIO())):
            before = set((self.root / "out/ab").glob("*"))
            self.assertEqual(runner.cmd_ab(args), 0)
            run, = set((self.root / "out/ab").glob("*")) - before
        return run, manifest.read_manifest(run)["metadata"]

    def test_one_side_alone(self):
        plain, meta = self.ab()
        self.assertNotIn("sides", meta)
        self.assertNotIn("settings_overridden", meta)
        self.assertEqual(len(list(plain.glob("*.pbo"))), 1)
        run, own = self.ab("--head-setting", "bcombat_dev_body=true", "--action-records", "head")
        self.assertEqual((own["mission_sha256"], own["server_cfg_sha256"]), (meta["mission_sha256"], meta["server_cfg_sha256"]))
        self.assertEqual(own["sides"]["base"]["mission_sha256"], meta["mission_sha256"])
        self.assertNotEqual(own["sides"]["head"]["mission_sha256"], meta["mission_sha256"])
        self.assertEqual(len(list(run.glob("*.pbo"))), 2)
        self.assertIn(b"force bcombat_dev_body = true;", (run / "bench-2.VR.pbo").read_bytes())
        self.assertNotIn(b"force", (run / "bench-1.VR.pbo").read_bytes())
        report = (run / "report.md").read_text()
        self.assertIn("base: records=off · head: bcombat_dev_body=true, records=on", report)
        self.assertIn("Off the default in head only: bench_probe/lane · bcombat_dev_body=true(false)", report)
        # Two sides that differ in the switch alone share the mission a plain run packs.
        run, own = self.ab("--head-setting", "bcombat_dev_body=true")
        self.assertEqual(own["sides"]["base"]["worker_pbos"], meta["worker_pbos"])
        # On another host: the same mission, and the report says where.
        node = argparse.Namespace(host="second", capacity=self.runner.host_capacity())
        with patch.object(self.runner.remote_node, "wanted", return_value=node):
            run, own = self.ab("--on", "second")
        self.assertEqual((own["host"], own["mission_sha256"], "host" in meta), ("second", meta["mission_sha256"], False))
        self.assertIn("Host · every server ran on second", (run / "report.md").read_text())
        self.assertIsNone(json.loads((plain / "schedule.json").read_text())["launches"][0]["host"])
        # Both forced: one mission for both sides, as ever.
        run, own = self.ab("--force-setting", "bcombat_dev_body=true")
        self.assertNotIn("sides", own)
        self.assertEqual(len(list(run.glob("*.pbo"))), 1)


if __name__ == "__main__":
    unittest.main()
