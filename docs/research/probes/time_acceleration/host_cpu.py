"""Print host CPU utilization as timestamped tab-separated text. Linux, standard library only."""
import argparse
import datetime
import time


def sample():
    with open("/proc/stat") as source:
        label, *jiffies = source.readline().split()
    if label != "cpu":
        raise ValueError("missing aggregate CPU statistics")
    # guest and guest_nice are already present in user and nice.
    return time.clock_gettime(time.CLOCK_BOOTTIME), time.time(), tuple(map(int, jiffies[:8]))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seconds", type=float, required=True)
    parser.add_argument("--interval", type=float, default=0.1)
    args = parser.parse_args()
    if args.interval <= 0 or args.seconds <= 0:
        parser.error("positive duration and interval required")
    print("utc\tuptime_s\tinterval_s\tbusy_pct\tuser_pct\tsystem_pct\tiowait_pct\tsteal_pct\tbusy_ticks\ttotal_ticks", flush=True)
    start, _, before = sample()
    prev = start
    target = start + args.interval
    while target <= start + args.seconds + 1e-6:
        time.sleep(max(0, target - time.clock_gettime(time.CLOCK_BOOTTIME)))
        now, wall, after = sample()
        u, nice, kernel, idle, wait, irq, soft, steal = (b - a for a, b in zip(before, after))
        user = u + nice
        system = kernel + irq + soft
        busy = user + system
        total = busy + idle + wait + steal
        timestamp = datetime.datetime.fromtimestamp(wall, datetime.timezone.utc).isoformat(timespec="milliseconds")
        if total > 0:
            print(timestamp, f"{now:.6f}", f"{now-prev:.6f}",
                  *(f"{100*x/total:.3f}" for x in (busy, user, system, wait, steal)),
                  busy, total, sep="\t", flush=True)
        prev, before = now, after
        target += args.interval
        while target <= now:
            target += args.interval


if __name__ == "__main__":
    main()
