"""Offline observer tests. Add --live for the five-build proof, which starts Arma and queues itself."""

import sys
import tempfile
import unittest
import uuid
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

if __package__:
    from . import benchmark_clock as clock, run_tests as harness
else:
    import benchmark_clock as clock
    import run_tests as harness


class ClockTests(unittest.TestCase):
    def test_overlay_and_changed_hook(self):
        for scale in (1, 2):
            files = {"initServer.sqf": b"// pre-existing override\n" + harness.INIT_SERVER_PATH.read_bytes()}
            clock.overlay(scale, False, files)
            self.assertTrue(files["initServer.sqf"].startswith(b"// pre-existing override"))
            self.assertEqual("clock_rewrite.sqf" in files, scale == 2)
            self.assertIn(b"call BCClock_begin", files["bench/helpers.sqf"])
            self.assertNotIn("tests/helpers.sqf", files)
            with self.assertRaisesRegex(ValueError, "clock hook changed"):
                clock.overlay(scale, False, {"initServer.sqf": b""})

    def test_completeness(self):
        lines = [
            '12:00:01 [BC_CLOCK] rewrite ["bcombat_fnc_x",[0,0,1,0],"before","after"]',
            '12:00:01 [BC_CLOCK] census [20,1]',
            '12:00:11 [BC_CLOCK] scenario ["bench_x","scene",20,10,1250,16,17,100,1,10.05]',
            '12:00:11 [BC_CLOCK] finish [2,true]',
        ]
        census, observations, errors = clock.parse(lines)
        self.assertFalse(errors)
        self.assertEqual(census["bcombat_fnc_x"]["timeout"], 1)
        self.assertEqual(observations[0]["lag_s"], 10.05)
        self.assertEqual(observations[0]["lost"], 1)
        for i in range(len(lines)):
            self.assertTrue(clock.parse(lines[:i] + lines[i+1:])[2])
        self.assertTrue(clock.parse(lines + [lines[0]])[2])
        self.assertTrue(clock.parse(lines + ["[BC_CLOCK] refused bad clock"])[2])
        self.assertTrue(clock.parse(lines + ["[BC_CLOCK] scenario truncated"])[2])
        self.assertTrue(clock.parse(lines[:-1] + ["[BC_CLOCK] finish [2,false]"])[2])
        self.assertFalse(clock.parse([lines[2], "[BC_CLOCK] finish [1,true]"])[2])


def live_test():
    """Exercise two scenario boundaries, unsupported inputs, real CBA and built functions."""
    refs = ["527e4d9", "72629aa", "6eb6de8", "v1.29", "ee20d0a"]
    censuses = {}
    with tempfile.TemporaryDirectory() as folder:
        root = Path(folder)
        cfg = harness.frame_server_config(harness.SERVER_CFG_PATH, 60, root)
        builds = {ref: harness._prepare_ab_build(f"ref{i}", ref, root, {}, no_build=False)
                  for i, ref in enumerate(refs)}
        for client, selected in ((False, refs), (True, refs[-1:])):
            init = harness.INIT_SERVER_PATH.read_bytes().replace(
                b"private _bench = [", b'private _bench = [\n ["bench_clock", "clock_test.sqf"],')
            files = {"initServer.sqf": init, "test_manifest.sqf": harness.render_test_manifest(["bench_clock"]),
                     "clock_test.sqf": (clock.CLOCK / "test.sqf").read_bytes(),
                     harness.SETTINGS_FILE: harness.render_settings_file({})}
            clock.overlay(2, client, files)
            pbo = root / "clock.VR.pbo"
            harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
            args = SimpleNamespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME, verbose=False,
                                   timeout=90, time_scale=2, server_fps=120 if client else 60,
                                   limit_fps=120 if client else None)
            harness.ab_defaults(args)
            tasks = [(harness.ShardSpec(i+1, ["bench_clock"], client, 3), pbo, f"r{i}", builds[ref].mod_dir)
                     for i, ref in enumerate(selected)]
            with patch.object(harness, "save_test_weights"):
                results = harness.dispatch(args, uuid.uuid4().hex[:12], tasks, server_cfg=cfg, max_live=2)
            for ref, result in zip(selected, results, strict=True):
                census, rows, errors = clock.parse(result.captured_lines)
                print(ref, "client", client, census.get("bcombat_fnc_hop_steer"), rows, flush=True)
                assert result.report.is_success() and result.report.passed == ["bench_clock"], result.report
                assert not errors, errors
                assert [row["scenario"] for row in rows] == ["timer", "refusals"]
                assert all(abs(row["mission_s"] / row["real_s"] - 2) < 0.1 and not row["lost"] for row in rows)
                assert all((row["lag_s"] is not None) == client for row in rows)
                counts = [sum(fn[key] for fn in census.values()) for key in clock.CHANGES]
                assert counts == ([2, 3, 0, 2] if ref == refs[0] else [6 if ref == refs[-1] else 7, 3, 1, 2]), counts
                if client:
                    assert census == censuses[ref]
                censuses[ref] = census
    # The steering implementation really changed in this merge. Reading one checkout's
    # source for both builds would make their compiled results identical.
    old, new = (censuses[ref]["bcombat_fnc_hop_steer"] for ref in refs[1:3])
    assert old["before"] != new["before"] and old["after"] != new["after"]
    print("Clock rewrite passed on all five builds and preserved the steering difference.")


if __name__ == "__main__":
    if sys.argv[1:] == ["--live"]:
        live_test()
    else:
        unittest.main()
