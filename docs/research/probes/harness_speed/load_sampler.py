"""Sample every running bcombat-test container and the host once a second, from cgroup v2 and /proc.

usage: python3 -I load_sampler.py SECONDS > out.tsv
One row per container and second: utc, uptime_s, name, CPUs used over the last second, share of that second in which some
task of the container waited for a CPU (cpu.pressure), anonymous and total memory in MiB; then the host's
busy CPUs, share of the second in which some task waited for a CPU, available memory in MiB, swap used in MiB,
and the number of test containers. A second without a container writes one row with name "-".
"""
import datetime
import subprocess
import sys
import time
from pathlib import Path


def containers():
    out = subprocess.run(["docker", "ps", "--no-trunc", "--filter", "name=bcombat-test-",
                          "--format", "{{.ID}} {{.Names}}"], capture_output=True, text=True).stdout
    return dict(line.split(" ", 1) for line in out.splitlines() if " " in line)


def group(cid):
    for path in (Path(f"/sys/fs/cgroup/system.slice/docker-{cid}.scope"), Path(f"/sys/fs/cgroup/docker/{cid}")):
        if path.is_dir():
            return path
    return None


def keyed(path, key):
    for line in path.read_text().splitlines():
        parts = line.split()
        if parts and parts[0] == key:
            return int(parts[1])
    return 0


def some_total(path):
    return int(path.read_text().split("total=", 1)[1].split()[0])


def reading(cid):
    g = group(cid)
    if g is None:
        return None
    try:
        return (keyed(g / "cpu.stat", "usage_usec"), some_total(g / "cpu.pressure"),
                keyed(g / "memory.stat", "anon") / 2**20, int((g / "memory.current").read_text()) / 2**20)
    except (OSError, IndexError, ValueError):
        return None


def host():
    j = list(map(int, open("/proc/stat").readline().split()[1:9]))
    return sum(j[:3]) + sum(j[5:7]), sum(j), some_total(Path("/proc/pressure/cpu"))


def memory():
    m = {l.split(":")[0]: int(l.split()[1]) / 1024 for l in open("/proc/meminfo") if l.split(":")[0] in
         ("MemAvailable", "SwapTotal", "SwapFree")}
    return m["MemAvailable"], m["SwapTotal"] - m["SwapFree"]


def main():
    end = time.monotonic() + float(sys.argv[1])
    print("utc\tuptime_s\tname\tcpus\tcpu_wait\tanon_mb\tmem_mb\thost_busy_cpus\thost_cpu_wait\tmem_avail_mb\tswap_mb\tn", flush=True)
    ncpu = sum(l.startswith("processor") for l in open("/proc/cpuinfo"))
    prev, prev_t, prev_h, names, tick = {}, time.monotonic(), host(), {}, 0
    while time.monotonic() < end:
        time.sleep(1.0)
        if tick % 3 == 0:
            names = containers()
        tick += 1
        now, h = time.monotonic(), host()
        dt = now - prev_t
        avail, swap = memory()
        tail = (f"{(h[0] - prev_h[0]) / max(1, h[1] - prev_h[1]) * ncpu:.2f}", f"{(h[2] - prev_h[2]) / 1e6 / dt:.3f}",
                f"{avail:.0f}", f"{swap:.0f}")
        stamp = datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds")
        up = open("/proc/uptime").read().split()[0]
        cur = {c: r for c in names if (r := reading(c)) is not None}
        rows = [(names[c], f"{(r[0] - prev[c][0]) / 1e6 / dt:.3f}", f"{(r[1] - prev[c][1]) / 1e6 / dt:.3f}", f"{r[2]:.0f}", f"{r[3]:.0f}")
                for c, r in cur.items() if c in prev]
        for row in rows or [("-", "0", "0", "0", "0")]:
            print(stamp, up, *row, *tail, len(cur), sep="\t", flush=True)
        prev, prev_t, prev_h = cur, now, h


if __name__ == "__main__":
    main()
