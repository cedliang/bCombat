#!/usr/bin/env python3
"""bCombat headless Arma 3 automated test runner (Docker + pure-Python PBO packer).

Subcommands:
  run (default)  Build bCombat with HEMTT, pack the VR test mission PBO, launch
                 `./arma3server_x64` (plus optional Headless Client) inside an
                 ephemeral BrettMayson/Arma3Server container, and verify both
                 SQF assertions and zero Arma 3 runtime script errors.
  seed           One-time interactive seeding of the persistent named Docker volume
                 via native `/steamcmd/steamcmd.sh` for Arma 3 Dedicated Server
                 (233780) and CBA_A3 Workshop (450814997).
  self-test      Offline deterministic validation of PBO packing (round-tripped
                 through `hemtt utils pbo inspect` & `unpack`) and RPT log parsing.
"""

from __future__ import annotations

import argparse
import dataclasses
import getpass
import hashlib
import os
import queue
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import threading
import time
import uuid
from pathlib import Path
from typing import Iterable, Sequence

REPO_ROOT = Path(__file__).resolve().parent.parent
HARNESS_DIR = REPO_ROOT / "tools" / "test_harness"
MISSION_SRC_DIR = HARNESS_DIR / "bcombat_test.VR"
SERVER_CFG_PATH = HARNESS_DIR / "server.cfg"
CBA_PRESET_PATH = HARNESS_DIR / "cba_preset.html"
HEMTT_BUILD_DIR = REPO_ROOT / ".hemttout" / "build"
TEST_OUT_DIR = REPO_ROOT / ".hemttout" / "test"
MISSION_PBO_PATH = TEST_OUT_DIR / "bcombat_test.VR.pbo"

DEFAULT_IMAGE = "ghcr.io/brettmayson/arma3server/arma3server:latest"
DEFAULT_VOLUME = "bcombat_arma3_test"
DEFAULT_TIMEOUT = 120
SUBCOMMANDS = {"run", "seed", "self-test"}

# Structured test log markers emitted by initServer.sqf.
# Arma 3 `diag_log` wraps logged strings in double quotes; strip optional trailing quote.
RE_SUITE_START = re.compile(r"\[BCOMBAT_TEST\]\s+SUITE_START\b")
RE_PASS = re.compile(r'\[BCOMBAT_TEST\]\s+PASS\s+(.+?)"?\s*$')
RE_FAIL = re.compile(r'\[BCOMBAT_TEST\]\s+FAIL\s+(.+?)"?\s*$')
RE_SKIP = re.compile(r'\[BCOMBAT_TEST\]\s+SKIP\s+(.+?)"?\s*$')
RE_SUITE_DONE = re.compile(
    r"\[BCOMBAT_TEST\]\s+SUITE_DONE\s+total=(\d+)\s+passed=(\d+)\s+failed=(\d+)\s+skipped=(\d+)"
)

# Arma 3 runtime script error / warning patterns.
SCRIPT_ERROR_PATTERNS: tuple[re.Pattern[str], ...] = (
    re.compile(r"Error in expression\b"),
    re.compile(r"Error Undefined variable\b"),
    re.compile(r"Error Type "),
    re.compile(r"Error Zero divisor\b"),
    re.compile(r"Error Generic error\b"),
    re.compile(r"Error Foreign error\b"),
    re.compile(r"Script .+ not found\b"),
    re.compile(r"Warning Message:"),
)

# Narrow allowlist for known benign Arma 3 2.22 Linux Dedicated Server engine boot warnings
# emitted during pre-init before any mission is loaded. All other `Warning Message:` lines fail.
BENIGN_ENGINE_WARNINGS: tuple[re.Pattern[str], ...] = (
    re.compile(
        r"Warning Message: You cannot play/edit this mission; it is dependent on downloadable content that has been deleted\.\\na3_characters_f\s*$"
    ),
)

RE_WORKSHOP_ID = re.compile(r"steamcommunity\.com/sharedfiles/filedetails/\?id=(\d+)")


@dataclasses.dataclass
class TestReport:
    suite_started: bool = False
    suite_done: bool = False
    passed: list[str] = dataclasses.field(default_factory=list)
    failed: list[str] = dataclasses.field(default_factory=list)
    skipped: list[str] = dataclasses.field(default_factory=list)
    script_errors: list[str] = dataclasses.field(default_factory=list)
    reported_total: int | None = None
    reported_passed: int | None = None
    reported_failed: int | None = None
    reported_skipped: int | None = None
    timed_out: bool = False

    def is_success(self, *, require_hc: bool = False) -> bool:
        if self.timed_out or not self.suite_done:
            return False
        if self.failed or self.script_errors:
            return False
        if len(self.passed) <= 0:
            return False
        if self.reported_failed is not None and self.reported_failed != 0:
            return False
        if self.reported_passed is not None and self.reported_passed <= 0:
            return False
        if require_hc and "test_hc_locality" not in self.passed:
            return False
        return True


def pack_pbo(src_dir: Path, dst_pbo: Path) -> None:
    """Pack a directory into an uncompressed Arma 3 PBO with SHA-1 footer.

    Layout:
      1. Version header entry: b"\\0" + b"sreV" + 16 zero bytes + b"\\0" (end of extensions)
      2. Sorted file header entries using Windows backslash separators
      3. 21 zero bytes terminating the header table
      4. Raw file payloads in header order
      5. b"\\0" + 20-byte SHA-1 digest of all bytes preceding this trailing b"\\0"
    """
    src_dir = Path(src_dir).resolve()
    dst_pbo = Path(dst_pbo)
    if not src_dir.is_dir():
        raise FileNotFoundError(f"PBO source directory does not exist: {src_dir}")

    entries: list[tuple[str, int, bytes]] = []
    for path in sorted(src_dir.rglob("*")):
        if not path.is_file():
            continue
        rel_posix = path.relative_to(src_dir).as_posix()
        rel_arma = rel_posix.replace("/", "\\")
        data = path.read_bytes()
        mtime = int(path.stat().st_mtime) & 0xFFFFFFFF
        entries.append((rel_arma, mtime, data))

    if not entries:
        raise ValueError(f"Refusing to pack empty PBO directory: {src_dir}")

    # Preserve deterministic Arma ordering by lowercase relative path.
    entries.sort(key=lambda item: item[0].lower())

    buf = bytearray()

    # 1. Version / product-info header entry (no extension key-value pairs, terminated by \0).
    buf.append(0)
    buf.extend(struct.pack("<4sIIII", b"sreV", 0, 0, 0, 0))
    buf.append(0)

    # 2. File entries.
    for rel_arma, mtime, data in entries:
        buf.extend(rel_arma.encode("utf-8"))
        buf.append(0)
        size = len(data)
        buf.extend(struct.pack("<IIIII", 0, size, 0, mtime, size))

    # 3. End-of-header sentinel entry.
    buf.append(0)
    buf.extend(struct.pack("<IIIII", 0, 0, 0, 0, 0))

    # 4. File payloads.
    for _, _, data in entries:
        buf.extend(data)

    # 5. Trailing null byte + 20-byte SHA-1 checksum over all preceding bytes.
    digest = hashlib.sha1(buf).digest()
    buf.append(0)
    buf.extend(digest)

    dst_pbo.parent.mkdir(parents=True, exist_ok=True)
    dst_pbo.write_bytes(buf)


def parse_preset_workshop_ids(preset_path: Path) -> list[str]:
    """Extract unique Steam Workshop item IDs from an Arma 3 Launcher HTML preset."""
    html = preset_path.read_text(encoding="utf-8")
    seen: list[str] = []
    for match in RE_WORKSHOP_ID.finditer(html):
        item_id = match.group(1)
        if item_id not in seen:
            seen.append(item_id)
    return seen


def _is_script_error(line: str) -> bool:
    return any(p.search(line) for p in SCRIPT_ERROR_PATTERNS) and not any(
        b.search(line) for b in BENIGN_ENGINE_WARNINGS
    )


def parse_rpt_log(lines: Iterable[str], *, timed_out: bool = False) -> TestReport:
    """Parse Arma 3 RPT/console lines for test outcomes and runtime script errors."""
    report = TestReport(timed_out=timed_out)
    for raw_line in lines:
        line = raw_line.rstrip("\r\n")

        if RE_SUITE_START.search(line):
            report.suite_started = True

        m_pass = RE_PASS.search(line)
        if m_pass:
            report.passed.append(m_pass.group(1))

        m_fail = RE_FAIL.search(line)
        if m_fail:
            report.failed.append(m_fail.group(1))

        m_skip = RE_SKIP.search(line)
        if m_skip:
            report.skipped.append(m_skip.group(1))

        m_done = RE_SUITE_DONE.search(line)
        if m_done:
            report.suite_done = True
            report.reported_total = int(m_done.group(1))
            report.reported_passed = int(m_done.group(2))
            report.reported_failed = int(m_done.group(3))
            report.reported_skipped = int(m_done.group(4))

        if _is_script_error(line):
            report.script_errors.append(line)

    return report


def _hemtt_env() -> dict[str, str]:
    """Return environment for HEMTT, falling back to /tmp if XDG_DATA_HOME is read-only."""
    env = os.environ.copy()
    data_home = Path(env.get("XDG_DATA_HOME", Path.home() / ".local" / "share"))
    try:
        data_home.mkdir(parents=True, exist_ok=True)
        probe = data_home / f".hemtt_write_probe_{os.getpid()}"
        probe.touch()
        probe.unlink()
    except OSError:
        fallback = Path(tempfile.gettempdir()) / "bcombat-hemtt-data"
        fallback.mkdir(parents=True, exist_ok=True)
        env["XDG_DATA_HOME"] = str(fallback)
    return env


def run_hemtt_build() -> None:
    print("[run_tests] Building mod with `hemtt build --no-bin`...")
    proc = subprocess.run(
        ["hemtt", "build", "--no-bin"],
        cwd=REPO_ROOT,
        env=_hemtt_env(),
        check=False,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"`hemtt build --no-bin` failed with exit code {proc.returncode}")


def check_docker_available() -> None:
    if shutil.which("docker") is None:
        raise RuntimeError("`docker` executable not found in PATH.")
    proc = subprocess.run(
        ["docker", "info"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.PIPE,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"Docker daemon is not reachable: {proc.stderr.strip()}")


def docker_volume_exists(volume: str) -> bool:
    proc = subprocess.run(
        ["docker", "volume", "inspect", volume],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )
    return proc.returncode == 0


def cmd_seed(args: argparse.Namespace) -> int:
    """One-time interactive seeding of Arma 3 Dedicated Server + CBA_A3 via native SteamCMD."""
    try:
        check_docker_available()
    except RuntimeError as exc:
        print(f"[run_tests] ERROR: {exc}", file=sys.stderr)
        return 2

    workshop_ids = parse_preset_workshop_ids(CBA_PRESET_PATH)
    if "450814997" not in workshop_ids:
        print(
            f"[run_tests] ERROR: CBA_A3 (450814997) not found in {CBA_PRESET_PATH}",
            file=sys.stderr,
        )
        return 2

    steam_user = os.environ.get("STEAM_USER") or input("Steam username (owns Arma 3): ").strip()
    if not steam_user:
        print("[run_tests] ERROR: Steam username cannot be empty.", file=sys.stderr)
        return 2
    steam_password = os.environ.get("STEAM_PASSWORD") or getpass.getpass("Steam password: ")
    if not steam_password:
        print("[run_tests] ERROR: Steam password cannot be empty.", file=sys.stderr)
        return 2

    print(f"[run_tests] Ensuring Docker volume `{args.volume}` exists...")
    subprocess.run(["docker", "volume", "create", args.volume], check=True)

    # Invoke native `/steamcmd/steamcmd.sh` via Python subprocess argv list (no shell
    # interpolation, safe for passwords containing $, !, quotes, or spaces, with TTY passthrough).
    seed_script = """
import os
import shutil
import subprocess
import sys
from pathlib import Path

steamcmd = Path("/steamcmd/steamcmd.sh")
if not steamcmd.is_file():
    sys.exit(f"[seed] ERROR: Native SteamCMD not found at {steamcmd}.")

for sub in ("mods", "configs", "mpmissions", "workshop"):
    Path("/arma3/server", sub).mkdir(parents=True, exist_ok=True)

workshop_ids = [w.strip() for w in os.environ["WORKSHOP_IDS"].split(",") if w.strip()]
workshop_args = []
for wid in workshop_ids:
    workshop_args.extend(["+workshop_download_item", "107410", wid, "validate"])

cmd = [
    str(steamcmd),
    "+force_install_dir",
    "/arma3/server",
    "+login",
    os.environ["STEAM_USER"],
    os.environ["STEAM_PASSWORD"],
    "+app_update",
    "233780",
    "validate",
    *workshop_args,
    "+quit",
]

print("[seed] Running native SteamCMD (Arma 3 Dedicated Server 233780 + Workshop)...", flush=True)
proc = subprocess.run(cmd, check=False)
if proc.returncode != 0:
    sys.exit(f"[seed] ERROR: SteamCMD exited with code {proc.returncode}.")

for wid in workshop_ids:
    candidates = [
        Path("/arma3/server/steamapps/workshop/content/107410") / wid,
        Path("/root/Steam/steamapps/workshop/content/107410") / wid,
        Path("/root/.local/share/Steam/steamapps/workshop/content/107410") / wid,
        Path.home() / "Steam" / "steamapps" / "workshop" / "content" / "107410" / wid,
        Path.home() / ".local" / "share" / "Steam" / "steamapps" / "workshop" / "content" / "107410" / wid,
    ]
    src = next((p for p in candidates if p.is_dir()), None)
    if src is None:
        sys.exit(f"[seed] ERROR: Downloaded Workshop item {wid} not found in any SteamCMD content path.")

    dst = Path("/arma3/server/workshop") / wid
    print(f"[seed] Mirroring {src} -> {dst} (lowercase)...", flush=True)
    if dst.exists():
        shutil.rmtree(dst)
    for root, _dirs, files in os.walk(src):
        rel = os.path.relpath(root, src)
        target_dir = dst if rel == "." else dst / rel.lower()
        target_dir.mkdir(parents=True, exist_ok=True)
        for fname in files:
            shutil.copy2(Path(root) / fname, target_dir / fname.lower())

server_bin = Path("/arma3/server/arma3server_x64")
cba_dir = Path("/arma3/server/workshop/450814997")
if not (server_bin.is_file() and os.access(server_bin, os.X_OK)):
    sys.exit(f"[seed] ERROR: Executable {server_bin} missing after SteamCMD install.")
if not cba_dir.is_dir():
    sys.exit(f"[seed] ERROR: Missing {cba_dir} after workshop mirror.")

print("[seed] Seeding complete! Volume is ready for offline test runs.", flush=True)
"""

    docker_cmd = [
        "docker",
        "run",
        "--rm",
        *(["-i", "-t"] if sys.stdin.isatty() else ["-i"]),
        "--entrypoint",
        "python3",
        "-w",
        "/arma3",
        "-e",
        "PYTHONUNBUFFERED=1",
        "-e",
        "STEAM_USER",
        "-e",
        "STEAM_PASSWORD",
        "-e",
        f"WORKSHOP_IDS={','.join(workshop_ids)}",
        "-v",
        f"{args.volume}:/arma3/server",
        args.image,
        "-c",
        seed_script,
    ]

    env = os.environ.copy()
    env["STEAM_USER"] = steam_user
    env["STEAM_PASSWORD"] = steam_password

    print(f"[run_tests] Seeding volume `{args.volume}` using image `{args.image}`...")
    proc = subprocess.run(docker_cmd, env=env, check=False)
    if proc.returncode != 0:
        print(f"[run_tests] ERROR: Seeding failed (exit code {proc.returncode}).", file=sys.stderr)
        return proc.returncode

    print("[run_tests] Seed succeeded. Run `python3 tools/run_tests.py` to execute the test suite.")
    return 0


def _stop_container(container_name: str) -> None:
    subprocess.run(
        ["docker", "rm", "-f", container_name],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )


def _print_summary(report: TestReport, elapsed: float, *, require_hc: bool = False) -> None:
    print("\n================ bCombat Test Summary ================")
    print(f"Elapsed:       {elapsed:.1f}s")
    print(f"Suite Done:    {report.suite_done} (timed_out={report.timed_out})")
    print(f"Passed:        {len(report.passed)}")
    print(f"Failed:        {len(report.failed)}")
    print(f"Skipped:       {len(report.skipped)}")
    print(f"Script Errors: {len(report.script_errors)}")
    if require_hc:
        hc_passed = "test_hc_locality" in report.passed
        print(f"HC Required:   True (test_hc_locality passed={hc_passed})")

    if report.failed:
        print("\nFailed tests:")
        for item in report.failed:
            print(f"  - {item}")

    if require_hc and "test_hc_locality" not in report.passed:
        print("\nHeadless Client requirement failed:")
        print("  - --hc was requested, but `test_hc_locality` did not pass (check HC1 connection).")

    if report.script_errors:
        print("\nDetected Arma 3 script errors / warnings:")
        for err in report.script_errors[:25]:
            print(f"  ! {err}")
        if len(report.script_errors) > 25:
            print(f"  ... ({len(report.script_errors) - 25} more)")

    verdict = "PASS" if report.is_success(require_hc=require_hc) else "FAIL"
    print(f"\nVerdict:       {verdict}")
    print("======================================================")


def cmd_run(args: argparse.Namespace) -> int:
    """Build mod, pack VR mission PBO, run Docker Arma 3 server, and evaluate logs."""
    try:
        if not args.no_build:
            run_hemtt_build()

        built_pbo = HEMTT_BUILD_DIR / "addons" / "bcombat_main.pbo"
        if not built_pbo.is_file():
            raise RuntimeError(
                f"Built mod PBO not found at {built_pbo}. Run without `--no-build` first."
            )

        print(f"[run_tests] Packing mission PBO -> {MISSION_PBO_PATH}")
        pack_pbo(MISSION_SRC_DIR, MISSION_PBO_PATH)

        check_docker_available()
        if not docker_volume_exists(args.volume):
            raise RuntimeError(
                f"Docker volume `{args.volume}` does not exist. "
                f"Run `python3 tools/run_tests.py seed --volume {args.volume}` first."
            )
    except RuntimeError as exc:
        print(f"[run_tests] ERROR: {exc}", file=sys.stderr)
        return 2

    container_name = f"bcombat-test-{uuid.uuid4().hex[:10]}"
    hc_count = "1" if args.hc else "0"

    # Bypass upstream `/launch.py` (which has mod-path and HC-cwd bugs) and invoke
    # `./arma3server_x64` directly in `/arma3/server` with ephemeral `/tmp/arma3_profiles`.
    launch_script = r"""
set -euo pipefail

if [ ! -x ./arma3server_x64 ] || [ ! -d workshop/450814997 ]; then
    echo "[run] ERROR: Volume is not seeded (missing ./arma3server_x64 or workshop/450814997)." >&2
    echo "[run] Run: python3 tools/run_tests.py seed" >&2
    exit 2
fi

mkdir -p /tmp/arma3_profiles
MODS="workshop/450814997;mods/@bcombat"

if [ "${HEADLESS_CLIENTS:-0}" -gt 0 ]; then
    SERVER_PID=""
    HC_PID=""
    cleanup() {
        [ -n "$HC_PID" ] && kill "$HC_PID" 2>/dev/null || true
        [ -n "$SERVER_PID" ] && kill "$SERVER_PID" 2>/dev/null || true
        wait 2>/dev/null || true
    }
    trap cleanup TERM INT EXIT

    ./arma3server_x64 \
        -limitFPS=1000 \
        -world=empty \
        -autoInit \
        -port=2302 \
        -name=main \
        -profiles=/tmp/arma3_profiles \
        -config=/arma3/server/configs/test.cfg \
        "-mod=${MODS}" &
    SERVER_PID=$!

    sleep 4

    ./arma3server_x64 \
        -client \
        -connect=127.0.0.1 \
        -port=2302 \
        -name=hc1 \
        -profiles=/tmp/arma3_profiles \
        "-mod=${MODS}" &
    HC_PID=$!

    wait "$SERVER_PID"
else
    exec ./arma3server_x64 \
        -limitFPS=1000 \
        -world=empty \
        -autoInit \
        -port=2302 \
        -name=main \
        -profiles=/tmp/arma3_profiles \
        -config=/arma3/server/configs/test.cfg \
        "-mod=${MODS}"
fi
"""

    docker_cmd = [
        "docker",
        "run",
        "--rm",
        "--name",
        container_name,
        "--entrypoint",
        "/bin/bash",
        "-w",
        "/arma3/server",
        "-e",
        f"HEADLESS_CLIENTS={hc_count}",
        "-v",
        f"{args.volume}:/arma3/server",
        "-v",
        f"{HEMTT_BUILD_DIR}:/arma3/server/mods/@bcombat:ro",
        "-v",
        f"{SERVER_CFG_PATH}:/arma3/server/configs/test.cfg:ro",
        "-v",
        f"{MISSION_PBO_PATH}:/arma3/server/mpmissions/bcombat_test.VR.pbo:ro",
        args.image,
        "-c",
        launch_script,
    ]

    print(
        f"[run_tests] Starting container `{container_name}` "
        f"(image={args.image}, volume={args.volume}, hc={hc_count}, timeout={args.timeout}s)..."
    )

    start_time = time.monotonic()
    captured_lines: list[str] = []
    line_queue: queue.Queue[str | None] = queue.Queue()

    proc = subprocess.Popen(
        docker_cmd,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        encoding="utf-8",
        errors="replace",
        bufsize=1,
    )

    def _reader() -> None:
        assert proc.stdout is not None
        try:
            for line in proc.stdout:
                line_queue.put(line)
        finally:
            line_queue.put(None)

    reader_thread = threading.Thread(target=_reader, daemon=True)
    reader_thread.start()

    suite_done_at: float | None = None
    timed_out = False
    deadline = start_time + args.timeout

    try:
        while True:
            now = time.monotonic()
            if suite_done_at is not None and now - suite_done_at >= 1.5:
                break
            if suite_done_at is None and now >= deadline:
                timed_out = True
                print(f"[run_tests] TIMEOUT reached after {args.timeout}s.", file=sys.stderr)
                break

            wait_s = 0.25
            if suite_done_at is not None:
                wait_s = min(wait_s, max(0.05, 1.5 - (now - suite_done_at)))
            else:
                wait_s = min(wait_s, max(0.05, deadline - now))

            try:
                item = line_queue.get(timeout=wait_s)
            except queue.Empty:
                if proc.poll() is not None and not reader_thread.is_alive():
                    break
                continue

            if item is None:
                break

            captured_lines.append(item)
            stripped = item.rstrip("\r\n")
            if (
                args.verbose
                or "[BCOMBAT_TEST]" in stripped
                or stripped.startswith("[run]")
                or _is_script_error(stripped)
            ):
                print(stripped, flush=True)

            if suite_done_at is None and RE_SUITE_DONE.search(stripped):
                suite_done_at = time.monotonic()
    except KeyboardInterrupt:
        print("\n[run_tests] Interrupted by user; stopping container...", file=sys.stderr)
        _stop_container(container_name)
        return 130
    finally:
        _stop_container(container_name)
        try:
            proc.wait(timeout=10)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
        reader_thread.join(timeout=2)

    elapsed = time.monotonic() - start_time

    if args.save_log:
        log_path = Path(args.save_log)
        log_path.parent.mkdir(parents=True, exist_ok=True)
        log_path.write_text("".join(captured_lines), encoding="utf-8")
        print(f"[run_tests] Saved captured log to {log_path}")

    report = parse_rpt_log(captured_lines, timed_out=timed_out)
    _print_summary(report, elapsed, require_hc=args.hc)

    if report.is_success(require_hc=args.hc):
        return 0
    return 2 if report.timed_out else 1


def _run_parser_unit_tests() -> None:
    """Verify RPT log parsing & verdict logic against synthetic logs."""
    # 1. Clean pass with skip (diag_log quoted format) -> PASS without --hc, FAIL with --hc
    clean_log = [
        "20:00:01 [bcombat] config=packed defaults enable=true detector=native",
        '20:00:02 "[BCOMBAT_TEST] SUITE_START"',
        '20:00:03 "[BCOMBAT_TEST] PASS test_smoke_init"',
        '20:00:04 "[BCOMBAT_TEST] PASS test_degradation"',
        '20:00:05 "[BCOMBAT_TEST] SKIP test_hc_locality (HC1 not connected)"',
        '20:00:05 "[BCOMBAT_TEST] SUITE_DONE total=3 passed=2 failed=0 skipped=1"',
    ]
    r = parse_rpt_log(clean_log)
    assert r.is_success(), f"Expected clean log to pass: {r}"
    assert not r.is_success(require_hc=True), "Expected require_hc=True to fail when test_hc_locality is skipped"
    assert r.passed == ["test_smoke_init", "test_degradation"], f"Unexpected passed names: {r.passed}"
    assert r.skipped == ["test_hc_locality (HC1 not connected)"], f"Unexpected skipped entries: {r.skipped}"
    assert r.failed == []

    # 1b. Clean pass with HC -> PASS with require_hc=True
    hc_pass_log = [
        '20:00:02 "[BCOMBAT_TEST] SUITE_START"',
        '20:00:03 "[BCOMBAT_TEST] PASS test_smoke_init"',
        '20:00:04 "[BCOMBAT_TEST] PASS test_hc_locality"',
        '20:00:05 "[BCOMBAT_TEST] SUITE_DONE total=2 passed=2 failed=0 skipped=0"',
    ]
    r_hc = parse_rpt_log(hc_pass_log)
    assert r_hc.is_success(require_hc=True), f"Expected require_hc=True to pass when test_hc_locality passes: {r_hc}"
    assert r_hc.passed == ["test_smoke_init", "test_hc_locality"]

    # 2. Test assertion failure (quoted diag_log) -> FAIL with quote-free entry
    fail_log = [
        '20:00:01 "[BCOMBAT_TEST] SUITE_START"',
        '20:00:02 "[BCOMBAT_TEST] PASS test_smoke_init"',
        '20:00:03 "[BCOMBAT_TEST] FAIL test_degradation: expected false (got true)"',
        '20:00:04 "[BCOMBAT_TEST] SUITE_DONE total=2 passed=1 failed=1 skipped=0"',
    ]
    r = parse_rpt_log(fail_log)
    assert not r.is_success(), "Expected FAIL log to fail verdict"
    assert r.failed == ["test_degradation: expected false (got true)"], f"Unexpected failed entries: {r.failed}"

    # 3. Every Arma 3 runtime script error pattern must fail even when all SQF tests pass
    error_samples = [
        "Error in expression <1 / 0>",
        "Error Undefined variable in expression: _foo",
        "Error Type Number, expected Bool",
        "Error Zero divisor",
        "Error Generic error in expression",
        "Error Foreign error: Unknown enum value",
        "Script x\\bcombat\\addons\\main\\missing.sqf not found",
        "Warning Message: Script x\\bcombat\\addons\\main\\missing.sqf not found",
        r"12:02:54 Warning Message: You cannot play/edit this mission; it is dependent on downloadable content that has been deleted.\nsome_other_addon",
    ]
    for sample in error_samples:
        err_log = [
            "[BCOMBAT_TEST] SUITE_START",
            "[BCOMBAT_TEST] PASS test_smoke_init",
            sample,
            "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0",
        ]
        r = parse_rpt_log(err_log)
        assert len(r.script_errors) == 1, f"Failed to detect error pattern: {sample}"
        assert not r.is_success(), f"Expected script error to fail verdict: {sample}"

    # 3b. Narrow benign Linux dedicated-server pre-init boot warning must NOT fail a passing run
    benign_boot_log = [
        r"12:02:54 Warning Message: You cannot play/edit this mission; it is dependent on downloadable content that has been deleted.\na3_characters_f",
        '12:03:00 "[BCOMBAT_TEST] SUITE_START"',
        '12:03:05 "[BCOMBAT_TEST] PASS test_smoke_init"',
        '12:03:06 "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0"',
    ]
    r_benign = parse_rpt_log(benign_boot_log)
    assert r_benign.script_errors == [], f"Benign boot warning should be ignored: {r_benign.script_errors}"
    assert r_benign.is_success(), f"Expected benign boot warning log to pass: {r_benign}"

    # 4. Timeout / missing SUITE_DONE -> FAIL
    timeout_log = [
        "[BCOMBAT_TEST] SUITE_START",
        "[BCOMBAT_TEST] PASS test_smoke_init",
    ]
    r = parse_rpt_log(timeout_log, timed_out=True)
    assert not r.is_success(), "Expected timeout log to fail verdict"

    # 5. Missing SUITE_DONE without explicit timeout -> FAIL
    r = parse_rpt_log(timeout_log, timed_out=False)
    assert not r.is_success(), "Expected missing SUITE_DONE to fail verdict"

    # 6. Zero passed tests (e.g. only skips) -> FAIL
    zero_pass_log = [
        "[BCOMBAT_TEST] SUITE_START",
        "[BCOMBAT_TEST] SKIP test_hc_locality (HC1 not connected)",
        "[BCOMBAT_TEST] SUITE_DONE total=1 passed=0 failed=0 skipped=1",
    ]
    r = parse_rpt_log(zero_pass_log)
    assert not r.is_success(), "Expected 0 passed tests to fail verdict"


def cmd_self_test(_args: argparse.Namespace) -> int:
    """Offline self-test: PBO pack + HEMTT inspect/unpack round-trip + RPT parser unit tests."""
    print("[self-test] 1/3 Checking CBA preset parsing...")
    workshop_ids = parse_preset_workshop_ids(CBA_PRESET_PATH)
    if workshop_ids != ["450814997"]:
        print(
            f"[self-test] FAIL: Expected ['450814997'] from {CBA_PRESET_PATH}, got {workshop_ids}",
            file=sys.stderr,
        )
        return 1
    print("[self-test]     OK: cba_preset.html -> ['450814997']")

    print("[self-test] 2/3 Packing mission PBO & verifying via HEMTT inspect + unpack...")
    hemtt_env = _hemtt_env()
    with tempfile.TemporaryDirectory(prefix="bcombat_pbo_selftest_") as tmp:
        tmp_path = Path(tmp)
        pbo_path = tmp_path / "bcombat_test.VR.pbo"
        unpack_dir = tmp_path / "unpacked"

        pack_pbo(MISSION_SRC_DIR, pbo_path)
        # Also refresh the canonical output artifact under .hemttout/test/.
        pack_pbo(MISSION_SRC_DIR, MISSION_PBO_PATH)

        inspect_proc = subprocess.run(
            ["hemtt", "utils", "pbo", "inspect", str(pbo_path)],
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            env=hemtt_env,
            check=False,
        )
        if inspect_proc.returncode != 0:
            print(
                f"[self-test] FAIL: `hemtt utils pbo inspect` failed:\n{inspect_proc.stdout}",
                file=sys.stderr,
            )
            return 1

        unpack_proc = subprocess.run(
            ["hemtt", "utils", "pbo", "unpack", str(pbo_path), str(unpack_dir)],
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            env=hemtt_env,
            check=False,
        )
        if unpack_proc.returncode != 0:
            print(
                f"[self-test] FAIL: `hemtt utils pbo unpack` failed:\n{unpack_proc.stdout}",
                file=sys.stderr,
            )
            return 1

        src_files = {
            p.relative_to(MISSION_SRC_DIR).as_posix(): p.read_bytes()
            for p in MISSION_SRC_DIR.rglob("*")
            if p.is_file()
        }
        unpacked_files = {
            p.relative_to(unpack_dir).as_posix(): p.read_bytes()
            for p in unpack_dir.rglob("*")
            if p.is_file()
        }

        if set(src_files.keys()) != set(unpacked_files.keys()):
            print(
                f"[self-test] FAIL: Unpacked file set mismatch.\n"
                f"  expected: {sorted(src_files.keys())}\n"
                f"  actual:   {sorted(unpacked_files.keys())}",
                file=sys.stderr,
            )
            return 1

        for rel_path, expected_bytes in sorted(src_files.items()):
            actual_bytes = unpacked_files[rel_path]
            if actual_bytes != expected_bytes:
                print(
                    f"[self-test] FAIL: Byte mismatch in unpacked file `{rel_path}` "
                    f"(expected {len(expected_bytes)} bytes, got {len(actual_bytes)} bytes)",
                    file=sys.stderr,
                )
                return 1

        print(
            f"[self-test]     OK: {len(src_files)} files packed, inspected, and unpacked "
            f"with byte-for-byte equality."
        )

    print("[self-test] 3/3 Running RPT parser & verdict unit tests...")
    try:
        _run_parser_unit_tests()
    except AssertionError as exc:
        print(f"[self-test] FAIL: RPT parser assertion failed: {exc}", file=sys.stderr)
        return 1
    print("[self-test]     OK: All synthetic pass/fail/script-error/timeout cases passed.")

    print("[self-test] PASS")
    return 0


def build_parser() -> argparse.ArgumentParser:
    default_image = os.environ.get("BCOMBAT_ARMA3_IMAGE", DEFAULT_IMAGE)
    default_volume = os.environ.get("BCOMBAT_ARMA3_VOLUME", DEFAULT_VOLUME)

    parser = argparse.ArgumentParser(
        prog="run_tests.py",
        description="bCombat headless Arma 3 test harness (Docker + pure-Python PBO packer).",
    )
    subparsers = parser.add_subparsers(dest="command")

    # run
    p_run = subparsers.add_parser(
        "run",
        help="Build mod, pack test mission PBO, run headless Arma 3 test suite (default).",
    )
    p_run.add_argument("--hc", action="store_true", help="Launch 1 Headless Client (HC1).")
    p_run.add_argument(
        "--no-build",
        action="store_true",
        help="Skip `hemtt build --no-bin` and reuse existing `.hemttout/build`.",
    )
    p_run.add_argument(
        "--timeout",
        type=int,
        default=DEFAULT_TIMEOUT,
        help=f"Maximum wall-clock seconds to wait for SUITE_DONE (default: {DEFAULT_TIMEOUT}).",
    )
    p_run.add_argument(
        "--verbose",
        action="store_true",
        help="Stream all Arma 3 container stdout/stderr lines live.",
    )
    p_run.add_argument(
        "--save-log",
        metavar="PATH",
        help="Write the full captured container RPT/stdout log to PATH.",
    )
    p_run.add_argument(
        "--image",
        default=default_image,
        help=f"Docker image (default: {default_image} or $BCOMBAT_ARMA3_IMAGE).",
    )
    p_run.add_argument(
        "--volume",
        default=default_volume,
        help=f"Named Docker volume mounted at /arma3/server (default: {default_volume} or $BCOMBAT_ARMA3_VOLUME).",
    )
    p_run.set_defaults(func=cmd_run)

    # seed
    p_seed = subparsers.add_parser(
        "seed",
        help="One-time interactive SteamCMD seeding of Arma 3 Dedicated Server + CBA_A3 into the Docker volume.",
    )
    p_seed.add_argument(
        "--image",
        default=default_image,
        help=f"Docker image (default: {default_image} or $BCOMBAT_ARMA3_IMAGE).",
    )
    p_seed.add_argument(
        "--volume",
        default=default_volume,
        help=f"Named Docker volume mounted at /arma3/server (default: {default_volume} or $BCOMBAT_ARMA3_VOLUME).",
    )
    p_seed.set_defaults(func=cmd_seed)

    # self-test
    p_self = subparsers.add_parser(
        "self-test",
        help="Offline deterministic check of PBO packer (via HEMTT) and RPT log parser.",
    )
    p_self.set_defaults(func=cmd_self_test)

    return parser


def main(argv: Sequence[str] | None = None) -> int:
    raw_argv = list(sys.argv[1:] if argv is None else argv)
    # Default to `run` when invoked with no subcommand or directly with `run` flags (e.g. `--hc`).
    if not raw_argv:
        raw_argv = ["run"]
    elif raw_argv[0] not in SUBCOMMANDS and raw_argv[0] not in ("-h", "--help"):
        raw_argv = ["run", *raw_argv]

    parser = build_parser()
    args = parser.parse_args(raw_argv)
    if not hasattr(args, "func"):
        parser.print_help()
        return 2
    return int(args.func(args))


if __name__ == "__main__":
    sys.exit(main())
