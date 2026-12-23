#!/usr/bin/env python3
"""Show how far each scene of bench_first_contact slowed the server, from the trace sampler's own timing.

    python3 docs/research/probes/first_contact/cadence.py .hemttout/test/ab/<run_id> [more run dirs]

The sampler sleeps 0.25 s and resumes on the next frame the script scheduler gives it, so its interval in the first 12 s
of a trial is about 0.25 s plus half a frame on an idle server (0.267 at 30 frames a second, 0.258 at 60) and grows when
frames or scheduled scripts slow. The mission-wide PERF line cannot separate scenes; this can. Standard library only.
"""
import collections
import glob
import os
import re
import statistics
import sys

SAMPLE = re.compile(r'"\[BCB_FC\] \[""([a-z0-9_]+)"",(\d+),(\d+),""([0-9.]+)""')


def main(runs):
    for run in runs:
        intervals = collections.defaultdict(list)  # (log, scene) -> sampler intervals in the first 12 s
        for log in sorted(glob.glob(os.path.join(run, "*-s*.log"))):
            last = {}
            with open(log, errors="replace") as handle:
                for line in handle:
                    match = SAMPLE.search(line)
                    if not match:
                        continue
                    scene, trial, soldier, time = match.group(1), match.group(2), match.group(3), float(match.group(4))
                    if time > 12:
                        continue
                    key = (scene, trial, soldier)
                    if key in last and time > last[key]:
                        intervals[(os.path.basename(log), scene)].append(time - last[key])
                    last[key] = time
        scenes = collections.defaultdict(list)
        for (_, scene), values in intervals.items():
            scenes[scene].append((statistics.mean(values), max(values), len(values)))
        print(f"== {os.path.basename(os.path.normpath(run))}")
        print("| Scene | Mean interval, s | Range over missions | Longest | Samples |")
        print("| --- | ---: | --- | ---: | ---: |")
        for scene in sorted(scenes):
            rows = scenes[scene]
            means = [mean for mean, _, _ in rows]
            print(f"| `{scene}` | {statistics.mean(means):.3f} | {min(means):.3f}–{max(means):.3f} "
                  f"| {max(longest for _, longest, _ in rows):.2f} | {sum(count for *_, count in rows)} |")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
