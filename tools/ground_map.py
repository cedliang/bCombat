#!/usr/bin/env python3
"""Which ground the suite's tests use, which of them are too close, and where there is room for another.

  python3 tools/ground_map.py                                  # every test's cells, nearest neighbour and breaches
  python3 tools/ground_map.py --free 5 --radius 60             # places for a new test (add --attack if it needs 750 m)
  python3 tools/ground_map.py --check 1500,600 1500,690 --radius 40   # may a new test stand here? Exit 1 if not
  python3 tools/ground_map.py --log suite.rpt ...              # from a saved suite log instead of the run history

The rule (tools/AGENTS.md, "Writing tests"): no other test's soldiers within 250 m, and 750 m from a test that needs
Arma's own attack order or a walked route. Those tests are listed in tools/test_harness/ground_rules.json.

The map is known only in cells, so a distance between two tests is a range. It is "broken" when even the greatest
distance is too small and "may be broken" when only the least one is. --check and --free are cautious: they pass
ground only when the least possible distance is enough. A test without a GROUND line, such as a new or skipped one,
is not on the map. Standard library only.
"""
from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path

import run_conditions as conditions
import suite_history

ROOT = Path(__file__).resolve().parent
RULES = ROOT / "test_harness" / "ground_rules.json"
PLAN = ROOT / "test_harness" / "shard_plan.json"
MISSION = ROOT / "test_harness" / "bcombat_test.VR" / "initServer.sqf"
MAP_MIN, MAP_MAX = 300, 7900
CLEAR, WIDE = 250, 750
STEP = 25  # spacing of the places --free looks at
CAP = 1000.0  # margins are not told apart beyond this

# A test's ground is a set of squares (x0, y0, size), each holding at least one of its soldiers' positions.
Square = tuple[int, int, int]
Ground = dict[str, set[Square]]


def squares(cells, size: int) -> set[Square]:
    out = set()
    for cell in cells:
        x, y = cell.split(":")
        out.add((int(x) * size, int(y) * size, size))
    return out


def read_log(path: Path) -> tuple[Ground, list[str]]:
    """Ground from a suite log, and warnings. Lines of one test are joined, whatever the shard or repeat."""
    ground: Ground = {}
    warnings = []
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        found = conditions.parse_ground_line(line)
        if not found:
            continue
        name, cells = found
        size = conditions.ground_cell_of(line)
        # The mission cuts a 250 m line at 900 characters, which can leave half a cell at the end.
        payload = line.rstrip().rstrip('"').split(f"GROUND {name} ", 1)[-1]
        if size == conditions.GROUND_CELL and len(payload) >= 900:
            cells = cells[:-1]
            warnings.append(f"{name}: its GROUND line was clipped, so some of its cells are missing")
        ground.setdefault(name, set()).update(squares(cells, size))
    return ground, warnings


def read_history(path: Path, run: str | None = None) -> tuple[Ground, str]:
    """Ground of the newest full run in the run history (or of run `run`), on any host."""
    rows = suite_history.load(path, argparse.Namespace(since=None, host=None, rev=None, run=run))
    newest, recs = suite_history.ground_run(rows, any_filter=bool(run))
    ground: Ground = {}
    for rec in recs:
        ground.setdefault(rec["test"], set()).update(squares(rec["ground"], rec.get("ground_cell", conditions.GROUND_CELL)))
    return ground, newest


def load_wide(path: Path = RULES) -> dict[str, str]:
    return json.loads(path.read_text(encoding="utf-8"))["wide_ground"]


def least(a: Square, b: Square) -> float:
    dx = max(0, a[0] - b[0] - b[2], b[0] - a[0] - a[2])
    dy = max(0, a[1] - b[1] - b[2], b[1] - a[1] - a[2])
    return math.hypot(dx, dy)


def greatest(a: Square, b: Square) -> float:
    dx = max(a[0] + a[2] - b[0], b[0] + b[2] - a[0])
    dy = max(a[1] + a[2] - b[1], b[1] + b[2] - a[1])
    return math.hypot(dx, dy)


def bounds(cells: set[Square]) -> Square:
    """A square that covers all of `cells`."""
    x0, y0 = min(c[0] for c in cells), min(c[1] for c in cells)
    return x0, y0, max(max(c[0] + c[2] for c in cells) - x0, max(c[1] + c[2] for c in cells) - y0)


def between(a: set[Square], b: set[Square], beyond: float = math.inf) -> tuple[float, float, tuple] | None:
    """Least and greatest possible distance between two tests' grounds, and the two closest squares. None when the
    grounds are certainly more than `beyond` apart."""
    box_a, box_b = bounds(a), bounds(b)
    if least(box_a, box_b) > beyond:
        return None
    low, high, pair = math.inf, math.inf, None
    for p in a:
        if least(p, box_b) > high:
            continue
        for q in b:
            d, far = least(p, q), greatest(p, q)
            high = min(high, far)
            if d < low or (d == low and far < greatest(*pair)):
                low, pair = d, (p, q)
    return low, high, pair


def nearest(ground: Ground, name: str) -> tuple[str, float, float] | None:
    best = None
    box = bounds(ground[name])
    for other in sorted((o for o in ground if o != name), key=lambda o: least(box, bounds(ground[o]))):
        found = between(ground[name], ground[other], beyond=best[2] if best else math.inf)
        if found and (best is None or found[:2] < (best[1], best[2])):
            best = (other, found[0], found[1])
    return best


def breaches(ground: Ground, wide: dict[str, str], limit: float, only_wide: bool) -> list[tuple]:
    """Pairs that are or may be nearer than `limit`: (a, b, least, greatest, squares), worst first."""
    out = []
    names = sorted(ground)
    for i, a in enumerate(names):
        for b in names[i + 1:]:
            if only_wide and a not in wide and b not in wide:
                continue
            found = between(ground[a], ground[b], beyond=limit)
            if found and found[0] < limit:
                out.append((a, b, *found))
    return sorted(out, key=lambda r: (r[3], r[2], r[0], r[1]))


def label(square: Square) -> str:
    x, y, size = square
    return f"{x // size}:{y // size}"


def describe_cells(cells: set[Square]) -> str:
    size = next(iter(cells))[2]
    if len(cells) <= 12:
        return " ".join(label(c) for c in sorted(cells))
    x0, y0, _ = bounds(cells)
    return (f"{len(cells)} cells of {size} m, x {x0}-{max(c[0] + c[2] for c in cells)}, "
            f"y {y0}-{max(c[1] + c[2] for c in cells)}")


def missions(path: Path = PLAN) -> dict[str, tuple[int, int]]:
    """test -> (shard, position) in the written plan."""
    try:
        plan = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    return {t: (s, i) for s, shard in enumerate(plan["shards"], 1) for i, t in enumerate(shard["tests"])}


def mission_note(plan: dict, a: str, b: str) -> str:
    if a not in plan or b not in plan:
        return ""
    if plan[a][0] != plan[b][0]:
        return "different planned missions"
    return f"same planned mission, {a if plan[a][1] < plan[b][1] else b} first"


def report(ground: Ground, wide: dict[str, str]) -> list[str]:
    out = [f"{len(ground)} tests. Cells are x:y in units of the cell size (250 m unless the log says otherwise).", ""]
    for name in sorted(ground):
        out.append(f"{name}{' [750 m]' if name in wide else ''}: {describe_cells(ground[name])}")
        close = nearest(ground, name)
        if close:
            out.append(f"    nearest {close[0]}: {close[1]:.0f} to {close[2]:.0f} m")
    plan = missions()
    for title, limit, only_wide in (("250 m rule", CLEAR, False), ("750 m rule (tests marked [750 m])", WIDE, True)):
        found = breaches(ground, wide, limit, only_wide)
        broken = [r for r in found if r[3] < limit]
        maybe = [r for r in found if r[3] >= limit]
        for kind, rows in (("broken", broken), ("may be broken (the cells are too coarse to tell)", maybe)):
            shared = [r for r in rows if least(*r[4]) == 0 and r[4][0] == r[4][1]]
            together = [r for r in shared if mission_note(plan, r[0], r[1]).startswith("same")]
            out += ["", f"{title}, {kind}: {len(rows)} pairs; {len(shared)} share a cell, "
                        f"{len(together)} of those in one planned mission"]
            for a, b, low, high, (p, q) in rows:
                note = mission_note(plan, a, b)
                out.append(f"  {a} - {b}: {low:.0f} to {high:.0f} m, cells {label(p)} and {label(q)}"
                           + (f" ({note})" if note else ""))
    return out


def margins(ground: Ground, need: dict[str, float], radius: float) -> list[list[float]]:
    """For each lattice point [row y][column x]: how much more room than required a circle of `radius` there has from
    the nearest ground (negative: too near), at most CAP."""
    n = (MAP_MAX - MAP_MIN) // STEP + 1
    grid = [[CAP] * n for _ in range(n)]
    for name, cells in ground.items():
        required = need.get(name)
        if required is None:
            continue
        reach = required + radius + CAP
        for x0, y0, size in cells:
            x1, y1 = x0 + size, y0 + size
            for j in range(max(0, math.ceil((y0 - reach - MAP_MIN) / STEP)),
                           min(n - 1, math.floor((y1 + reach - MAP_MIN) / STEP)) + 1):
                y = MAP_MIN + j * STEP
                dy = max(0, y0 - y, y - y1)
                row = grid[j]
                for i in range(max(0, math.ceil((x0 - reach - MAP_MIN) / STEP)),
                               min(n - 1, math.floor((x1 + reach - MAP_MIN) / STEP)) + 1):
                    x = MAP_MIN + i * STEP
                    margin = math.hypot(max(0, x0 - x, x - x1), dy) - radius - required
                    if margin < row[i]:
                        row[i] = margin
    return grid


def candidates(grid: list[list[float]], radius: float) -> list[tuple[float, int, int]]:
    """(margin, x, y) of every lattice point whose circle lies inside the usable map."""
    out = []
    for j, row in enumerate(grid):
        y = MAP_MIN + j * STEP
        if not MAP_MIN + radius <= y <= MAP_MAX - radius:
            continue
        for i, margin in enumerate(row):
            x = MAP_MIN + i * STEP
            if MAP_MIN + radius <= x <= MAP_MAX - radius:
                out.append((margin, x, y))
    return out


def pick(found: list[tuple[float, int, int]], count: int, apart: float) -> list[tuple[float, int, int]]:
    """Up to `count` places with room, at least `apart` between centres. Those with the most room come first; when that
    order gives fewer than asked for, a packing in map order is tried as well."""
    def greedy(order):
        chosen = []
        for place in order:
            if len(chosen) == count:
                break
            if all(math.hypot(place[1] - c[1], place[2] - c[2]) >= apart for c in chosen):
                chosen.append(place)
        return chosen
    free = [p for p in found if p[0] >= 0]
    best = greedy(sorted(free, key=lambda p: (-p[0], p[2], p[1])))
    if len(best) < count:
        best = max(best, greedy(sorted(free, key=lambda p: (p[2], p[1]))), key=len)
    return best


def free_report(ground: Ground, wide: dict[str, str], count: int, radius: float, clear: float,
                wide_clear: float, attack: bool) -> list[str]:
    everywhere = {name: max(clear, wide_clear) for name in ground}
    standard = {name: max(clear, wide_clear) if name in wide else clear for name in ground}
    out = [f"Free map (share of places where a circle of radius {radius:.0f} m inside {MAP_MIN}-{MAP_MAX} has room):"]
    grids = {}
    for key, title, need in (
            ("clear", f"{clear:.0f} m from every test", {name: clear for name in ground}),
            ("standard", f"and {wide_clear:.0f} m from the tests that need it", standard),
            ("wide", f"{max(clear, wide_clear):.0f} m from every test (room for a test that needs it)", everywhere)):
        grids[key] = margins(ground, need, radius)
        places = candidates(grids[key], radius)
        share = sum(p[0] >= 0 for p in places) / len(places) if places else 0
        out.append(f"  {title}: {100 * share:.1f} %")
    need_of = everywhere if attack else standard
    apart_clear = max(clear, wide_clear) if attack else clear
    found = candidates(grids["wide" if attack else "standard"], radius)
    chosen = pick(found, count, 2 * radius + apart_clear)
    rule = (f"{apart_clear:.0f} m from every test" if attack
            else f"{clear:.0f} m from every test and {wide_clear:.0f} m from the marked ones")
    out += ["", f"{len(chosen)} of {count} places found: {rule}, {apart_clear:.0f} m from each other."]
    if not chosen and found:
        margin, x, y = max(found, key=lambda p: p[0])
        out.append(f"  none has room; the best is {x},{y}, {-margin:.0f} m short")
    for margin, x, y in chosen:
        close = min(ground, key=lambda name: (min(least((x, y, 0), c) for c in ground[name]) - need_of[name])) \
            if ground else None
        note = ""
        if close:
            note = f" (tightest: {close}, at least {min(least((x, y, 0), c) for c in ground[close]) - radius:.0f} m away)"
        spare = f"more than {CAP:.0f}" if margin >= CAP else f"{margin:.0f}"
        out.append(f"  {x},{y}: {spare} m to spare{note}")
    return out


def check(ground: Ground, wide: dict[str, str], points: list[tuple[float, float]], radius: float,
          attack: bool) -> list[str]:
    """Why ground made of circles of `radius` round `points` breaks the rules; empty when it keeps them."""
    out = []
    for x, y in points:
        if x - radius < MAP_MIN or x + radius > MAP_MAX or y - radius < MAP_MIN or y + radius > MAP_MAX:
            out.append(f"{x:g},{y:g} reaches outside the usable map ({MAP_MIN}-{MAP_MAX})")
    for name in sorted(ground):
        need = WIDE if attack or name in wide else CLEAR
        low, high, where = math.inf, math.inf, None
        for x, y in points:
            for cell in ground[name]:
                d = max(0.0, least((x, y, 0), cell) - radius)
                high = min(high, max(0.0, greatest((x, y, 0), cell) - radius))
                if d < low:
                    low, where = d, (x, y, cell)
        if low < need:
            x, y, cell = where
            out.append(f"{name}: {low:.0f} to {high:.0f} m from {x:g},{y:g} (cell {label(cell)}), needs {need} m"
                       + ("" if high < need else ": cannot be ruled out on these cells"))
    return out


def registered(path: Path = MISSION) -> list[str]:
    import run_tests
    return run_tests.parse_registered_tests(path)


def point(text: str) -> tuple[float, float]:
    try:
        x, y = (float(v) for v in text.split(","))
    except ValueError:
        raise argparse.ArgumentTypeError(f"not a point x,y: {text!r}") from None
    return x, y


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    source = parser.add_mutually_exclusive_group()
    source.add_argument("--log", type=Path, help="a saved suite log (--save-log, or a run's RPT)")
    source.add_argument("--history", type=Path, default=suite_history.DEFAULT, help="run history (default: this checkout's)")
    parser.add_argument("--run", help="take this run of the history instead of the newest full one")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--free", type=int, metavar="N", help="find up to N places with room")
    mode.add_argument("--check", type=point, nargs="+", metavar="X,Y", help="does ground at these points keep the rules?")
    parser.add_argument("--radius", type=float, default=50,
                        help="how far the new test's soldiers get from the place or points (default 50)")
    parser.add_argument("--clear", type=float, default=CLEAR, help=f"--free: room from every test (default {CLEAR})")
    parser.add_argument("--wide-clear", type=float, default=WIDE,
                        help=f"--free: room from the tests that need it (default {WIDE}; 0 to ignore them)")
    parser.add_argument("--attack", action="store_true",
                        help="the new test needs Arma's attack order or a walked route: 750 m from every test")
    parser.add_argument("--test", help="--check: the name of the test being placed; its old ground is ignored")
    args = parser.parse_args(argv)

    try:
        wide = load_wide()
        if args.log:
            ground, warnings = read_log(args.log)
            origin = args.log.name
        else:
            ground, run = read_history(args.history, args.run)
            warnings, origin = [], f"run {run}"
    except OSError as exc:
        print(f"cannot read the map: {exc}", file=sys.stderr)
        return 2
    if not ground:
        print(f"no ground in {origin}: give a full run's log with --log, or run the suite", file=sys.stderr)
        return 2
    print(f"map: {origin}")
    for warning in warnings:
        print(f"WARNING: {warning}")
    unmapped = sorted(set(registered()) - set(ground))
    if unmapped:
        print(f"WARNING: {len(unmapped)} registered test(s) have no ground on this map (new, skipped, or no soldier seen) and are not checked: {', '.join(unmapped)}")

    if args.check:
        attack = args.attack or args.test in wide
        ground.pop(args.test, None)
        problems = check(ground, wide, args.check, args.radius, attack)
        for problem in problems:
            print(f"  {problem}")
        print(f"BREACH: {len(problems)} problem(s)" if problems else
              f"OK: {len(args.check)} point(s), radius {args.radius:g} m, keep the rules against {len(ground)} tests")
        return 1 if problems else 0
    if args.free is not None:
        print("\n".join(free_report(ground, wide, args.free, args.radius, args.clear, args.wide_clear, args.attack)))
        return 0
    print("\n".join(report(ground, wide)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
