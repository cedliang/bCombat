#!/usr/bin/env python3
"""Reads the voluntary looks over cover from action records: what each rested on and what came of it, the two sides of a run beside
each other.

  python3 tools/run_tests.py ab --base <rev> --head . -k bench_teamfight --scenario broken_ground_24v24 --action-records both ...
  python3 tools/voluntary_looks.py .hemttout/test/ab/<run_id> [more runs]   # or saved logs, read as one side

The lines are PEEK of addons/main/lib/action.sqf. A look rests on a report when a squad mate had seen the enemy and the soldier
had not lately. "Up" is the moment he is in the pose. Times are medians in seconds. Standard library only.
"""

from __future__ import annotations

import argparse
import sys
from collections import Counter, defaultdict
from pathlib import Path
from statistics import median
from typing import Any, Iterable, Sequence

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import action_records  # noqa: E402

NEAR = 50


def number(value: Any) -> bool:
    return isinstance(value, (int, float))


def load(paths: Sequence[Path]) -> tuple[dict[str, list[dict[str, Any]]], dict[str, int]]:
    """The looks of each side, and how many logs held records."""
    looks: dict[str, list[dict[str, Any]]] = defaultdict(list)
    logs: Counter = Counter()
    for path in paths:
        for log in sorted(path.glob("*-s*.log")) if path.is_dir() else [path]:
            side = next((name for name in ("base", "head") if path.is_dir() and log.name.startswith(name)), "all")
            stretches = action_records.parse_log(log)["stretches"]
            logs[side] += bool(stretches)
            for stretch in stretches:
                looks[side] += [line for kind, line in stretch.looks if kind == "PEEK"]
    return looks, logs


def after(look: dict[str, Any], what: str) -> float | None:
    """Seconds from being up to that moment."""
    steps = look["steps"]
    return steps[what] - steps["reached"] if number(steps[what]) and number(steps["reached"]) else None


def middle(values: Iterable[float | None], digits: int = 1) -> str:
    known = [value for value in values if number(value)]
    return f"{median(known):.{digits}f} ({len(known)})" if known else "none"


def rows(looks: list[dict[str, Any]], missions: int) -> list[tuple[str, str]]:
    total = len(looks)
    up = [look for look in looks if number(look["steps"]["reached"])]
    ordered = [look for look in looks if number(look["steps"]["order"])]
    without = [look for look in up if not number(look["steps"]["order"])]

    def share(some: list) -> str:
        return f"{len(some)} ({100 * len(some) / total:.0f}%)" if total else "0"

    def mean(values: list[float]) -> str:
        return f"{sum(values) / len(values):.2f}" if values else "none"

    return [
        ("looks", f"{total}, {total / missions:.1f} a mission" if missions else str(total)),
        ("he came up", share(up)),
        ("clear line to the enemy near the place", share([look for look in looks if number(look["steps"]["line"])])),
        ("a sight time of his own", share([look for look in looks if number(look["steps"]["seen"])])),
        ("target order", share(ordered)),
        ("up and no target order", share(without)),
        ("he fired", share([look for look in looks if number(look["steps"]["round"])])),
        ("rounds a look", mean([look["rounds"] for look in looks])),
        ("up to clear line, s", middle(after(look, "line") for look in looks)),
        ("up to own sight, s", middle(after(look, "seen") for look in looks)),
        ("up to target order, s", middle(after(look, "order") for look in looks)),
        ("up to first round, s", middle(after(look, "round") for look in looks)),
        ("the look lasts, s", middle(look["seconds"] for look in looks)),
        ("no order, the 10 s after: alive", mean([look["after"]["alive"] for look in without])),
        ("no order, after: still holds the place", mean([look["after"]["holds"] for look in without])),
        ("no order, after: metres moved", middle(look["after"]["moved"] for look in without)),
        ("no order, after: rounds", mean([look["after"]["rounds"] for look in without])),
        ("no order, after: hits taken", mean([look["after"]["hits"] for look in without])),
        ("no order, why it ended", ", ".join(f"{why} {count}" for why, count in Counter(look["why"] for look in without).most_common(5)) or "none"),
    ]


def report(looks: dict[str, list[dict[str, Any]]], logs: dict[str, int]) -> str:
    sides = [side for side in ("base", "head", "all") if logs.get(side)]
    if not any(looks.get(side) for side in sides):
        return "no voluntary looks in these logs: they need action records of level 1 or 2\n"
    out = ["# Voluntary looks", ""]
    for title, wanted in (
        (f"On a report, enemy within {NEAR} m", lambda look: look["report"] >= 0 and look["distance"] <= NEAR),
        (f"On a report, enemy beyond {NEAR} m", lambda look: look["report"] >= 0 and look["distance"] > NEAR),
        ("On a sight of his own", lambda look: look["report"] < 0),
    ):
        columns = [rows([look for look in looks.get(side, []) if wanted(look)], logs[side]) for side in sides]
        out += [f"## {title}", "", "| | " + " | ".join(sides) + " |", "| --- |" + " --- |" * len(sides)]
        out += ["| " + " | ".join([row[0][0], *(cell[1] for cell in row)]) + " |" for row in zip(*columns)] + [""]
    return "\n".join(out)


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("paths", nargs="+", type=Path)
    args = parser.parse_args(argv)
    try:
        print(report(*load(args.paths)), end="")
    except (ValueError, OSError) as error:
        print(f"voluntary_looks: REFUSED: {error}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
