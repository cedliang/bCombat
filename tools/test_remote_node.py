#!/usr/bin/env python3
"""Servers on another host, without one: the real helper behind a stand-in for `ssh` that runs a local shell.

The stand-in passes bytes to and fro as ssh does, so killing or stopping it cuts or freezes the connection. The other side
has a home, a queue and a monotonic clock of its own. `docker` is a stand-in on both sides that writes down what it was
asked, and whose missions say what a server's log would say."""
import argparse
import contextlib
import dataclasses
import io
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import tarfile
import tempfile
import threading
import time
import unittest
from unittest.mock import patch
import _thread

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import arma_queue  # noqa: E402
import remote_node  # noqa: E402
import run_tests as harness  # noqa: E402

SKEW = 5000.0  # seconds the other side's monotonic clock is ahead

FAKE_SSH = r'''
import os, pathlib, signal, subprocess, sys, threading
top = pathlib.Path(os.environ["FAKE_TOP"])
words = sys.argv[1:]
host, command = words[words.index("--") + 1:]
if host == "nowhere":
    sys.exit("ssh: Could not resolve hostname nowhere")
(top / "asked").touch()
env = {k: v for k, v in os.environ.items() if not k.startswith("BCOMBAT_")}
env.update(HOME=str(top / "home"), BCOMBAT_ARMA_DIR=str(top / "queue"), FAKE_SIDE="there", PYTHONPATH=str(top / "skew"))
child = subprocess.Popen(["sh", "-c", "echo Welcome; exec " + command], stdin=subprocess.PIPE, stdout=subprocess.PIPE, env=env,
                         start_new_session=True)
if command.endswith(" serve"):
    (top / "ssh.pid").write_text(str(os.getpid()))
    (top / "helper.pid").write_text(str(child.pid))
left = [3000 if host == "cut" and " take " in command else 1 << 60]
def pass_on(source, target, there):
    try:
        while chunk := os.read(source, 1 << 16):
            if there:
                chunk, left[0] = chunk[:left[0]], left[0] - len(chunk)
                if not chunk:
                    break
            while chunk:
                chunk = chunk[os.write(target, chunk):]
    except OSError:
        pass
    if there:
        child.stdin.close()
threading.Thread(target=pass_on, args=(0, child.stdin.fileno(), True), daemon=True).start()
pass_on(child.stdout.fileno(), 1, False)
os._exit(child.wait())
'''

FAKE_DOCKER = r'''
import json, os, pathlib, signal, sys, time
top, side = pathlib.Path(os.environ["FAKE_TOP"]), os.environ.get("FAKE_SIDE", "here")
words = sys.argv[1:]
up = top / "up"
if words[:2] == ["volume", "inspect"]:
    sys.exit("no such volume" if words[2] == "missing" else 0)
elif words[:2] == ["image", "inspect"]:
    print(json.dumps([{"Id": "sha256:" + side, "RepoDigests": ["somewhere/image@sha256:same"]}]))
elif words[0] == "ps":
    print("\n".join(p.name for p in up.iterdir()))
elif words[0] == "rm":
    try:
        os.kill(int((up / words[-1]).read_text()), signal.SIGKILL)
    except (OSError, ValueError):
        pass
    (up / words[-1]).unlink(missing_ok=True)
elif words[0] == "run" and "--pull=never" in words:
    print("\n".join((top / f"installed-{side}").read_text().split()))
elif words[0] == "run":
    name = words[words.index("--name") + 1]
    (up / name).write_text(str(os.getpid()))
    with (top / "launches").open("a") as log:
        log.write(json.dumps([side, words]) + "\n")
    mission = next(pathlib.Path(w.split(":")[0]) for w in words if "/mpmissions/" in w).read_bytes()
    say = lambda text: print(text, flush=True)
    say("starting ä \udcff".encode("utf-8", "replace").decode())
    time.sleep(0.2)
    say('"[BCOMBAT_TEST] SUITE_START"')
    if b"HANG" in mission:
        time.sleep(600)
    say("[BCOMBAT_TEST] PERF test_a t0=0 real=6 sim=6 fps=30 fpsmin=29 ratiomin=1 lag=0 maxms=40 maxat=2 before=1/0/1/2/3/0/1 after=1/0/1/2/3/0/1")
    names = (top / "tests").read_text().split()
    for test in names:
        say(f'"[BCOMBAT_TEST] {"FAIL" if b"BAD" in mission else "PASS"} {test}"')
    bad = len(names) if b"BAD" in mission else 0
    say(f'"[BCOMBAT_TEST] SUITE_DONE total={len(names)} passed={len(names) - bad} failed={bad} skipped=0"')
    (up / name).unlink(missing_ok=True)
'''

SKEWED = f"""
import time
_real = time.monotonic
time.monotonic = lambda: _real() + {SKEW}
"""


def until(what, seconds=20.0):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        if what():
            return True
        time.sleep(0.05)
    return False


class OtherHost(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="bcombat-node-test-")
        self.addCleanup(temp.cleanup)
        self.top = Path(temp.name)
        for name in ("bin", "home", "queue", "up", "here", "skew", "out", "mod/addons", "empty"):
            (self.top / name).mkdir(parents=True)
        for name in ("queue", "here"):
            (self.top / name).chmod(0o700)
            (self.top / name / "records").mkdir(mode=0o700)
            # Nobody waits for the load of the machine that runs these tests.
            (self.top / name / "records/limits.json").write_text('{"cpu_share": 1.0, "pressure": 1.0, "reserve_gib": 0}')
        for name, text in (("ssh", FAKE_SSH), ("docker", FAKE_DOCKER)):
            (self.top / "bin" / name).write_text(f"#!{sys.executable}\n{text}")
            (self.top / "bin" / name).chmod(0o755)
        (self.top / "skew/sitecustomize.py").write_text(SKEWED)
        for side in ("here", "there"):
            (self.top / f"installed-{side}").write_text("123 aaa bbb")
        (self.top / "tests").write_text("test_a")
        (self.top / "mod/addons/bcombat_main.pbo").write_bytes(b"mod" * 1000)
        (self.top / "server.cfg").write_text("cfg")
        env = {k: v for k, v in os.environ.items() if not k.startswith("BCOMBAT_")}
        env.update(PATH=f"{self.top / 'bin'}:{os.environ['PATH']}", FAKE_TOP=str(self.top), BCOMBAT_ARMA_DIR=str(self.top / "here"),
                   BCOMBAT_ARMA_SESSION="mine", BCOMBAT_ARMA_LABEL="a try")
        for one in (patch.dict(os.environ, env, clear=True), patch.object(harness, "TEST_OUT_DIR", self.top / "out"),
                    patch.multiple(remote_node, BEAT=0.2, SILENCE=20.0)):
            one.start()
            self.addCleanup(one.stop)
        remote_node.connect.cache_clear()
        self.addCleanup(remote_node.connect.cache_clear)
        self.out, self.err = io.StringIO(), io.StringIO()

    def args(self, **more):
        return argparse.Namespace(**{"on": "there", "image": "image", "volume": "volume", "verbose": False, "timeout": 90, "jobs": "auto", **more})

    def task(self, index, text="", label=None, hc=False, mod="mod"):
        pbo = self.top / f"mission{index}.pbo"
        pbo.write_text(f"{index} {text}")
        return harness.ShardSpec(index, ["test_a"], hc, 1.0), pbo, label, self.top / mod

    def dispatch(self, tasks, args=None, **more):
        with contextlib.redirect_stdout(self.out), contextlib.redirect_stderr(self.err):
            return harness.dispatch(args or self.args(), "run1", tasks, server_cfg=self.top / "server.cfg", **more)

    def launches(self):
        path = self.top / "launches"
        return [json.loads(line) for line in path.read_text().splitlines()] if path.exists() else []

    def up(self):
        return sorted(p.name for p in (self.top / "up").iterdir())

    def taken(self):
        """Places and requests in the other side's queue whose owner is alive."""
        gate = harness.Admission(self.top / "queue")
        return gate.tickets(tidy=False) + gate.waiting(time.time(), tidy=False)

    def queue_log(self, event):
        return [e for e in map(json.loads, (self.top / "queue/records/log.jsonl").read_text().splitlines()) if e["event"] == event]

    def in_background(self, tasks, **more):
        """dispatch in a thread. Returns a function that waits for it and gives what it raised."""
        raised = []

        def go():
            try:
                self.dispatch(tasks, **more)
            except BaseException as exc:
                raised.append(exc)

        # Redirecting is for the whole process, so the thread writes into the same buffers.
        thread = threading.Thread(target=go, daemon=True)
        thread.start()

        def end(seconds=30):
            thread.join(seconds)
            self.assertFalse(thread.is_alive(), "it goes on")
            return raised[0] if raised else None
        return end

    # What comes back --------------------------------------------------------------------------------------------------

    def test_results_come_back_whole_and_on_this_clock(self):
        begin, wall, seen = time.monotonic(), time.time(), []
        results = self.dispatch([self.task(1), self.task(2, "BAD"), self.task(3, hc=True, mod="empty")],
                                on_result=lambda index, result: seen.append((index, result.container_name)))
        end = time.monotonic()
        self.assertEqual([r.spec.index for r in results], [1, 2, 3])
        self.assertEqual([r.container_name for r in results], ["bcombat-test-run1-s1", "bcombat-test-run1-s2", "bcombat-test-run1-s3"])
        self.assertEqual([len(r.report.passed) for r in results], [1, 0, 1])
        self.assertTrue(results[0].report.is_success())
        self.assertEqual(sorted(seen), [(i, r.container_name) for i, r in enumerate(results)])
        for result in results:
            self.assertEqual(result.environment["host"], "there")
            self.assertEqual(harness.parse_rpt_log(result.captured_lines), result.report)
            self.assertIn("ä", result.captured_lines[0])
            record, = result.tests
            self.assertTrue(begin < record["start_mono"] <= record["end_mono"] < end, (begin, record, end))
            self.assertTrue(wall - 1 < result.started_wall < time.time() + 1)
            self.assertEqual((record["perf"]["fps"], record["perf"]["before"]["units"]), (30, 1))
            self.assertIn(record["admitted"], (1, 2, 3))
        self.assertIn("SUITE_DONE", self.out.getvalue())
        self.assertNotIn("Welcome", self.out.getvalue())
        self.assertEqual({side for side, _ in self.launches()}, {"there"})
        self.assertEqual((self.up(), self.taken(), [*(self.top / "out/remote").glob("*")]), ([], [], []))
        start = self.queue_log("start")[0]
        self.assertTrue(start["session"].endswith("/mine") and start["label"].endswith("a try"), start)
        self.assertFalse((self.top / "here/records/log.jsonl").exists(), "this machine's queue was not asked")

    def test_every_field_of_a_result_is_sent(self):
        """A field added to ShardResult has to be thought of here."""
        fields = {f.name for f in dataclasses.fields(harness.ShardResult)}
        self.assertEqual(fields, {*remote_node.RESULT_FIELDS, "spec", "report", "environment"})

    def test_wall_clocks_are_shifted_too(self):
        result = {"tests": [{"start_mono": 10.0, "end_mono": 12.0, "test": "x"}], "started_wall": 1000.0,
                  "started_utc": "2026-01-01T00:00:59.500000Z", "finished_utc": None}
        moved = remote_node.shifted(result, -4.0, 1.5)
        self.assertEqual(moved["tests"], [{"start_mono": 6.0, "end_mono": 8.0, "test": "x"}])
        self.assertEqual((moved["started_wall"], moved["started_utc"], moved["finished_utc"]), (1001.5, "2026-01-01T00:01:01.000000Z", None))

    def test_containers_there_have_a_limit_and_those_here_are_as_ever(self):
        self.dispatch([self.task(1)])
        self.dispatch([self.task(1)], self.args(on=None))
        (_, there), (side, here) = self.launches()
        self.assertEqual(side, "here")
        self.assertEqual(there[there.index("--entrypoint") + 1], "timeout")
        self.assertEqual(there[there.index("image"):][:5], ["image", "--kill-after=10", str(90 + remote_node.OUTLIVE), "/bin/bash", "-c"])
        self.assertEqual(here[here.index("--entrypoint") + 1], "/bin/bash")
        self.assertEqual(here[here.index("image"):][:2], ["image", "-c"])
        self.assertEqual(here[-1], there[-1])

    def test_a_pair_starts_together_there(self):
        tasks = [self.task(1, "a", "base-s1"), self.task(1, "a", "head-s1")]
        results = self.dispatch(tasks, paired=True, pair_order=[(0, (1, 0))])
        self.assertEqual([r.container_name for r in results], ["bcombat-test-run1-base-s1", "bcombat-test-run1-head-s1"])
        start, = self.queue_log("start")
        self.assertEqual((start["servers"], len(start["tickets"])), (2, 2))

    def test_a_changed_launch_script_goes_along(self):
        with patch.object(harness, "CONTAINER_LAUNCH_SCRIPT", "echo another"):
            self.dispatch([self.task(1)])
        self.assertEqual(self.launches()[0][1][-1], "echo another")
        with patch.object(harness, "_run_single_shard", lambda spec, **_: None), self.assertRaisesRegex(RuntimeError, "replaces parts"):
            self.dispatch([self.task(1)])

    # The command ------------------------------------------------------------------------------------------------------

    def test_a_run_is_recorded_under_the_host_and_teaches_this_one_nothing(self):
        (self.top / "tests").write_text("test_smoke_init")
        history = self.top / "history.jsonl"
        for on, host, learned in ((["--on", "there"], "there", 0), ([], os.uname().nodename, 2)):
            with (patch.object(harness, "HISTORY_PATH", history), patch.object(harness, "save_test_weights") as weights,
                  patch.object(harness, "snapshot_build", return_value=self.top / "mod"),
                  contextlib.redirect_stdout(self.out), contextlib.redirect_stderr(self.err)):
                self.assertEqual(harness.main(["run", "-k", "smoke_init", "--volume", "volume", "--image", "image", *on]), 0, self.err.getvalue())
            self.assertEqual(json.loads(history.read_text().splitlines()[-1])["host"], host)
            # The test's duration and the boot.
            self.assertEqual(sum(bool(call.args[0]) for call in weights.call_args_list), learned)
        self.assertEqual(self.out.getvalue().count("Host:          there"), 1)

    def test_what_cannot_go_along_is_refused(self):
        for more, text in (({"pool": True}, "--pool"), ({"time_scale": 2}, "clock"), ({"server_fps": 60}, "clock"),
                           ({"on": "-oProxyCommand=x"}, "destination"), ({"on": "a b"}, "destination")):
            with self.assertRaisesRegex(RuntimeError, text):
                self.dispatch([self.task(1)], self.args(**more))
        with patch.dict(os.environ, BCOMBAT_ARMA_HOLD="slot-x"), self.assertRaisesRegex(RuntimeError, "holds places"):
            self.dispatch([self.task(1)])
        with contextlib.redirect_stderr(self.err):
            self.assertEqual(harness.main(["ab", "--time-scale", "2", "--on", "there"]), 2)
        self.assertIn("clock", self.err.getvalue())
        self.assertFalse((self.top / "asked").exists(), "refused before the other host was asked")

    def test_the_environment_names_a_host_for_what_calls_dispatch(self):
        args = self.args()
        del args.on
        with patch.dict(os.environ, BCOMBAT_ARMA_ON="there"):
            result, = self.dispatch([self.task(1)], args)
        self.assertEqual((result.environment["host"], self.launches()[0][0]), ("there", "there"))

    def test_quiet_and_background_go_along(self):
        with patch.dict(os.environ, BCOMBAT_ARMA_BACKGROUND="1"):
            self.dispatch([self.task(1)])
        self.assertTrue(self.queue_log("start")[0]["background"])

    def test_the_queue_of_the_other_host(self):
        call = lambda *words: subprocess.run([sys.executable, str(HERE / "arma_queue.py"), *words], capture_output=True, text=True)
        done = call("limits", "--on", "there", "--servers", "0", "--cpu-share", "0.8")
        self.assertEqual(done.returncode, 0, done.stderr)
        limits = lambda side: json.loads((self.top / side / "records/limits.json").read_text())
        self.assertEqual((limits("queue")["servers"], limits("queue")["cpu_share"]), (0, 0.8))
        self.assertNotIn("servers", limits("here"))
        self.assertIn("paused", call("status", "--on", "there").stdout)
        self.assertIn("Nothing logged", call("usage", "--on", "there", "--hours", "0.0001").stdout)
        lost = call("status", "--on", "nowhere")
        self.assertEqual((lost.returncode, "Could not resolve" in lost.stderr), (2, True))

    def test_run_on_names_the_host_and_refuses_an_old_checkout(self):
        def run(*words):
            with patch.object(os, "execvpe", side_effect=SystemExit) as started, contextlib.redirect_stderr(self.err):
                try:
                    return arma_queue.main(["run", *words, "--", "true"])
                except SystemExit:
                    return started.call_args and started.call_args.args[2]["BCOMBAT_ARMA_ON"]

        old = self.top / "old/tools"
        old.mkdir(parents=True)
        (old / "run_tests.py").write_text("")
        (old / "harness_scheduler.py").write_text("QUEUES_ITSELF BCOMBAT_ARMA_BACKGROUND")
        self.addCleanup(os.chdir, os.getcwd())
        os.chdir(HERE)
        self.assertEqual(run("--on", "there"), "there")
        self.assertIsNone(run("--on", "there", "--servers", "2"))
        self.assertIsNone(run("--on", "there", "--alone"))
        self.assertEqual(run("--on", "-x y"), 2)
        os.chdir(old)
        self.assertEqual(run("--on", "there"), 2)
        self.assertIn("does not know --on", self.err.getvalue())

    # Files and installation -------------------------------------------------------------------------------------------

    def test_files_are_sent_once_and_old_ones_go(self):
        cache = self.top / "home/.cache/bcombat-node"
        (cache / "tree-old").mkdir(parents=True)
        os.utime(cache / "tree-old", (1, 1))
        self.dispatch([self.task(1)])
        self.assertFalse((cache / "tree-old").exists())
        kept = sorted(p.name for p in cache.iterdir())
        self.assertEqual([k.partition("-")[0] for k in kept], ["file", "file", "harness", "tree"])
        self.assertEqual((cache / kept[-1] / "addons/bcombat_main.pbo").read_bytes(), b"mod" * 1000)
        stamps = {k: (cache / k).stat().st_ino for k in kept}
        os.utime(cache / kept[-1], (time.time() - 2 * 86400,) * 2)
        self.dispatch([self.task(1)])
        self.assertEqual({p.name: p.stat().st_ino for p in cache.iterdir()}, stamps, "nothing was replaced")
        self.assertLess(time.time() - (cache / kept[-1]).stat().st_mtime, 60, "and what is used stays young")

    def test_an_interrupted_upload_leaves_nothing_behind(self):
        with self.assertRaisesRegex(RuntimeError, "did not arrive"):
            self.dispatch([self.task(1)], self.args(on="cut"))
        cache = self.top / "home/.cache/bcombat-node"
        self.assertEqual([*cache.iterdir()], [])
        # Cut exactly between two files, where a tar stream looks complete.
        data = io.BytesIO()
        with tarfile.open(fileobj=data, mode="w") as tar:
            tar.add(self.top / "mod", "tree-x")
        done = subprocess.run([sys.executable, "-c", remote_node.RECEIVE, "take", "tree-x"], input=data.getvalue(), capture_output=True,
                              env={**os.environ, "HOME": str(self.top / "home")})
        self.assertEqual((done.returncode, b"cut short" in done.stderr, [*cache.iterdir()]), (1, True, []))

    def test_another_installation_is_refused(self):
        (self.top / "installed-there").write_text("124 aaa bbb")
        with self.assertRaisesRegex(RuntimeError, "game build 123 here and 124 there"):
            self.dispatch([self.task(1)])
        with self.assertRaisesRegex(RuntimeError, "no such volume"):
            self.dispatch([self.task(1)], self.args(volume="missing"))
        with self.assertRaisesRegex(RuntimeError, "Could not resolve hostname"):
            self.dispatch([self.task(1)], self.args(on="nowhere"))
        self.assertEqual(self.launches(), [])

    def test_images_are_told_apart_by_the_registrys_digest(self):
        one = {"game build": "1", "server program": "a", "CBA files": "b", "image": ["sha256:x", "sha256:y"]}
        self.assertEqual(remote_node.differences(one, {**one, "image": ["sha256:y"]}), [])
        self.assertEqual(remote_node.differences(one, {**one, "image": ["sha256:z"]}), ["image sha256:x here and sha256:z there"])

    # When things go wrong ---------------------------------------------------------------------------------------------

    def hanging(self, **more):
        """A run of one server that ends and one that never does, once the first has ended."""
        end = self.in_background([self.task(1), self.task(2, "HANG")], **more)
        self.assertTrue(until(lambda: [*(self.top / "out/remote/run1").glob("*.log")] and self.up() == ["bcombat-test-run1-s2"]),
                        (self.up(), self.out.getvalue(), self.err.getvalue()))
        return end

    def assert_let_go(self):
        self.assertTrue(until(lambda: not self.up() and not self.taken()), (self.up(), self.taken()))

    def signal(self, who, number):
        os.kill(int((self.top / f"{who}.pid").read_text()), number)

    def test_a_cut_connection(self):
        end = self.hanging()
        self.signal("ssh", signal.SIGKILL)
        error = end()
        self.assertIsInstance(error, RuntimeError)
        self.assertRegex(str(error), "ended early. No test has failed by this. The logs of the 1 of 2 servers")
        self.assertIn("SUITE_DONE", (self.top / "out/remote/run1/bcombat-test-run1-s1.log").read_text())
        self.assert_let_go()

    def test_silence(self):
        with patch.object(remote_node, "SILENCE", 2.0):
            end = self.hanging()
            self.signal("ssh", signal.SIGSTOP)
            self.assertRegex(str(end()), "Nothing was heard from there for 2 s")
        self.assert_let_go()

    def test_the_helper_alone_notices_silence(self):
        """Its connection still stands, but nobody says anything any more."""
        with patch.object(remote_node, "SILENCE", 2.0), patch.object(remote_node, "BEAT", 1.0):
            end = self.hanging()
            with patch.object(remote_node, "BEAT", 60.0):
                self.assertRegex(str(end()), "there: The run was stopped")
        self.assert_let_go()

    def test_a_killed_helper(self):
        end = self.hanging()
        self.signal("helper", signal.SIGKILL)
        self.assertIn("ended early", str(end()))
        self.assertEqual(self.taken(), [], "its places are free at once")
        self.assertEqual(self.up(), ["bcombat-test-run1-s2"], "its container has a limit of its own")
        subprocess.run(["docker", "rm", "-f", "-v", self.up()[0]], check=True)

    def test_a_helper_that_is_told_to_stop(self):
        end = self.hanging()
        self.signal("helper", signal.SIGTERM)
        self.assertIn("The run was stopped", str(end()))
        self.assertEqual((self.up(), self.taken()), ([], []))

    def test_the_caller_stops_it(self):
        cancel = threading.Event()
        end = self.hanging(cancel=cancel)
        cancel.set()
        self.assertIsInstance(end(), harness.Cancelled)
        self.assertEqual((self.up(), self.taken()), ([], []), "it had stopped when the command ended")

    def test_ctrl_c_while_it_waits_and_while_it_runs(self):
        for limits, ready in (('{"servers": 0}', lambda: self.taken()), ('{"cpu_share": 1.0, "pressure": 1.0, "reserve_gib": 0}', self.up)):
            (self.top / "queue/records/limits.json").write_text(limits)
            threading.Thread(target=lambda: (until(ready), _thread.interrupt_main()), daemon=True).start()
            with self.assertRaises(KeyboardInterrupt):
                self.dispatch([self.task(1, "HANG")])
            self.assertEqual((self.up(), self.taken()), ([], []))
        self.assertIn("Stopping the servers on there", self.err.getvalue())


def main() -> int:
    result = unittest.TextTestRunner(verbosity=0).run(unittest.defaultTestLoader.loadTestsFromModule(sys.modules[__name__]))
    return 0 if result.wasSuccessful() else 1


if __name__ == "__main__":
    sys.exit(main())
