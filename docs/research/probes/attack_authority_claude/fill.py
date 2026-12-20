#!/usr/bin/env python3
"""Regenerate the report's tables in place.

Usage: fill.py REPORT.md TMPDIR

Replaces everything between `<!-- table:NAME -->` and `<!-- /table -->` with the output of `tables.py TMPDIR NAME`
(without its heading line).
"""
import contextlib
import io
import re
import sys
from pathlib import Path

import tables


def render(tmp, name):
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        tables.main([tmp, name])
    out = buf.getvalue().split("\n", 2)[2] if buf.getvalue().startswith("###") else buf.getvalue()
    return out.strip() + "\n"


def main(argv):
    report, tmp = Path(argv[0]), argv[1]
    text = report.read_text()
    def sub(m):
        return f"<!-- table:{m.group(1)} -->\n{render(tmp, m.group(1))}<!-- /table -->"
    text = re.sub(r"<!-- table:(\w+) -->.*?<!-- /table -->", sub, text, flags=re.S)
    report.write_text(text)


if __name__ == "__main__":
    main(sys.argv[1:])
