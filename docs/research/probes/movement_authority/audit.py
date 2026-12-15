"""Validate complete missions against the replay source, then optionally challenge the reader."""
import argparse
from collections import Counter, defaultdict
from hashlib import sha256
from itertools import product
import json
from pathlib import Path
import re
from tempfile import TemporaryDirectory

from launch import overlays
from summarize import ANALYZE, Mission, require


def series():
    """One copy of each case in the report, using the recorded cycle numbers."""
    result = Counter()
    def include(scenes, arms, cycles=(1, 2), light=0):
        result.update((*key, light) for key in product(scenes.split(), arms.split(), cycles))

    include("inventory calibrate", "native", (1,))
    include("orders twins prior hidden unwind peers remote", "native base")
    include("boundary", "base guard", range(1, 5))
    include("restore", "native base guard")
    include("lend", "native")
    include("cost", "base")
    include("masked objectives grace unwrapped", "base guard")
    include("veiled", "base guard", (1, 2, 3))
    include("recheck", "guard", range(1, 5))
    include("forward", "guard", (2, 3))
    include("dispatch alignment", "guard")
    include("prior objectives", "base@hc")
    include("objectives grace recheck alignment", "guard@hc")
    for light in (0, 1):
        include("still", "base guard", light=light)
        include("march", "base guard", range(1, 5 if light else 9), light)
    return result


def validate(paths, full=False):
    counts = Counter()
    seen_cases = Counter()
    observers = set()
    pbos = defaultdict(set)
    seen = set()
    for path in paths:
        m = Mission(path)
        require(m.run not in seen, f"{path}: duplicate run")
        seen.add(m.run)
        digest = sha256()
        observers.add(m.formation_task)
        files = overlays(m.meta["params"], formation_task=m.formation_task)
        for name, data in sorted(files.items()):
            digest.update(name.encode() + b"\0" + data)
        require(digest.hexdigest() == m.meta["overlays"], f"{path}: overlay drift")
        if m.arm != "native":
            value = m.meta["pbo"]
            require(re.fullmatch("[0-9a-f]{64}", value), f"{path}: invalid addon digest")
            pbos[m.arm].add(value)
        counts[m.case, m.variant, m.light] += 1
        seen_cases[m.case, m.variant, m.cycle, m.light] += 1
        list(ANALYZE[m.case](m))
    require(all(len(digests) == 1 for digests in pbos.values()), "different PBOs in the same arm")
    require(len(set.union(set(), *pbos.values())) == len(pbos), "identical PBO in different arms")
    require(len(observers)==1, "separate original and quieter captures")
    if full:
        expected = series()
        require(expected == seen_cases, f"missing {expected-seen_cases}, extra {seen_cases-expected}")
        print("full series", len(seen_cases), "missions")
    return counts, pbos


def negative(path):
    original = path.read_text()
    header, text = original.split("\n", 1)
    clean = json.loads(header)
    with TemporaryDirectory(prefix="authority-check-") as tmp:
        dest = Path(tmp) / "challenge.rpt"
        trials = {
            "timeout": (clean | {"timeout": True}, text),
            "baseline": (clean | {"baseline": "wrong"}, text),
            "overlay": (clean | {"overlays": "0"*64}, text),
            "engine": (clean, text.replace("Arma 3 Console version ", "missing ")),
            "row": (clean, text.replace("[BCR] ", "[dropped] ", 1)),
            "truncated": (clean, text.split("SUITE_DONE")[0]),
            "duplicate": (clean, text),
        }
        for name, (meta, body) in trials.items():
            dest.write_text(json.dumps(meta) + "\n" + body)
            try:
                validate([path, dest] if name == "duplicate" else [dest])
            except ValueError:
                continue
            raise ValueError(f"reader accepted {name}")
        print("rejected", ", ".join(trials))


def main():
    opt = argparse.ArgumentParser(description=__doc__)
    opt.add_argument("logs", type=Path, nargs="+")
    opt.add_argument("--challenge", action="store_true")
    opt.add_argument("--series", action="store_true", help="require the exact full set of report panels")
    args = opt.parse_args()
    counts, pbos = validate(args.logs, full=args.series)
    print(len(args.logs), "verified missions", dict(sorted(counts.items())))
    print("observed addon digests", dict(pbos))
    if args.challenge:
        negative(args.logs[0])


if __name__ == "__main__":
    main()
