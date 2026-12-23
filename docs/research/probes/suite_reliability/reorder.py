#!/usr/bin/env python3
"""Write a copy of initServer.sqf whose registry lists the given tests first, in the given order.

    python3 reorder.py SRC DST test_a,test_b,...

`-k` runs the selected tests in registration order. A shard with the headless client runs in another order
(HC tests first, `test_hc_locality` last), so replaying it needs the registry reordered for one launch. The
tests are moved to the position of the first of them; everything else stays where it was. Standard library only.
"""

import re
import sys


def main() -> int:
    src, dst, order = sys.argv[1], sys.argv[2], sys.argv[3].split(",")
    lines = open(src, encoding="utf-8").read().split("\n")
    pat = re.compile(r'^\t\["(test_[a-z0-9_]+)",')
    picked: dict[str, str] = {}
    out: list[str | None] = []
    first = None
    for line in lines:
        match = pat.match(line)
        if match and match.group(1) in order:
            picked[match.group(1)] = line
            if first is None:
                first = len(out)
                out.append(None)
            continue
        out.append(line)
    missing = [t for t in order if t not in picked]
    if missing or first is None:
        sys.exit(f"not registered: {missing}")
    block = [picked[t] if picked[t].endswith(",") else picked[t] + "," for t in order]
    out[first:first + 1] = block
    text = "\n".join(out)
    if ",\n];" in text:
        sys.exit("the moved block would end the registry with a comma")
    open(dst, "w", encoding="utf-8").write(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
