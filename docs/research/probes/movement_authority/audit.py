"""Validate complete missions against the replay source, then optionally challenge the reader."""
import argparse
from collections import Counter, defaultdict
from hashlib import sha256
import json
from pathlib import Path
import re
from tempfile import TemporaryDirectory

from launch import overlays
from summarize import ANALYZE, Mission, require


def validate(paths):
    counts = Counter()
    pbos = defaultdict(set)
    seen = set()
    for path in paths:
        m = Mission(path)
        require(m.run not in seen, f"{path}: duplicate run")
        seen.add(m.run)
        digest = sha256()
        for name, data in sorted(overlays(m.meta["params"]).items()):
            digest.update(name.encode() + b"\0" + data)
        require(digest.hexdigest() == m.meta["overlays"], f"{path}: overlay drift")
        if m.arm != "native":
            value = m.meta["pbo"]
            require(re.fullmatch("[0-9a-f]{64}", value), f"{path}: invalid addon digest")
            pbos[m.arm].add(value)
        counts[m.case, m.variant, m.light] += 1
        list(ANALYZE[m.case](m))
    require(all(len(digests) == 1 for digests in pbos.values()), "different PBOs in the same arm")
    require(len(set.union(set(), *pbos.values())) == len(pbos), "identical PBO in different arms")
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
    args = opt.parse_args()
    counts, pbos = validate(args.logs)
    print(len(args.logs), "verified missions", dict(sorted(counts.items())))
    print("observed addon digests", dict(pbos))
    if args.challenge:
        negative(args.logs[0])


if __name__ == "__main__":
    main()
