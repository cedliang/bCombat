#!/usr/bin/env python3
"""The standard panel in one command: 24 against 24 at 60 and at 30 frames a second, the ambush and steady travel.

  python3 tools/panel.py run --base . --head . --head-setting bcombat_dev_<line>=true --pairs 10
  python3 tools/panel.py run --base master --head . --pairs 20 \\
      --decide fights60/broken_ground_24v24:aSustStp:down:0.03
  python3 tools/panel.py read <panel id>                         # the same tables again, from the runs on disk

Every member of the panel is an ordinary `run_tests.py ab` run and can be read with the usual analyzers. This tool only
starts them side by side, a block at a time, and counts over the blocks.

A pair is one mission of each side. A fight is mirrored: one pair of the panel is two mission pairs, one with the attack
from the west and one from the east. `--pairs 10` is the twenty mission pairs a scene of docs/workpad/shelf_control.md.

--decide MEMBER/SCENE:MEASURE:up|down:EFFECT says before the first server starts what the panel is for: the measure, the
direction that is wanted and the smallest change worth having, in the measure's own unit. The panel then runs in blocks
of five pairs and stops when the rule is
  met      the whole interval lies on the wanted side of zero and the mean change is at least EFFECT
  refuted  the whole interval lies short of EFFECT
  open     anything else. Another block runs while pairs are left
The interval is Student's t over mission pairs. Looking after every block gives chance more tries, so the interval is
widened for the number of looks planned: 95% for one, 98.75% for four. Without --decide all pairs run at once and
nothing is judged.

`close`, 24 against 24 with cover every 10 to 20 m, runs only when --only names it.

The rule covers one measure. The tables show the others with plain 95% intervals, and a few of those will miss zero by
chance. Standard library only.
"""

from __future__ import annotations

import argparse
import json
import math
import os
import re
import signal
import subprocess
import sys
import time
import uuid
from dataclasses import asdict, dataclass
from datetime import datetime, timezone
from pathlib import Path
from statistics import mean, stdev

TOOLS = Path(__file__).resolve().parent
if str(TOOLS) not in sys.path:
    sys.path.insert(0, str(TOOLS))

import run_tests  # noqa: E402
from benchmark_analysis import artifacts, manifest  # noqa: E402
from teamfight_analysis import base_scenario_family, parse_float  # noqa: E402

PANELS = run_tests.TEST_OUT_DIR / "panels"
RUNS = run_tests.TEST_OUT_DIR / "ab"
BLOCK = 5
FIGHTS = ("bench_teamfight", ("broken_ground_24v24_w", "broken_ground_24v24_e", "village_24v24_w", "village_24v24_e"))
FIGHT_MEASURES = ("aSustStp", "aShortMv", "aStrideM", "aFwdM", "aLagFrac", "aAlive", "dAlive", "fpsMean")
# name -> benchmark, scenes, frame cap, measures its table shows. Any other measure of a scene can still be decided on.
MEMBERS = {
    "fights60": (*FIGHTS, 60, FIGHT_MEASURES),
    "fights30": (*FIGHTS, 30, FIGHT_MEASURES),
    "ambush": ("bench_first_contact", ("cover_80_lethal", "cover_200_lethal"), 60, ("kills60", "dead60", "hits60", "taken60", "exposed10")),
    "travel": ("bench_steady_travel", ("travel_open", "travel_wall", "travel_member", "travel_known", "travel_ambush"), 60,
               ("arrived", "took", "still", "exposedFor", "made", "stops")),
    "close": ("bench_close_fight", ("close_free_24v24_w", "close_free_24v24_e", "close_attack_24v24_w", "close_attack_24v24_e"), 60, FIGHT_MEASURES),
}
# What runs without --only. The others are asked for by name.
STANDARD = ("fights60", "fights30", "ambush", "travel")


@dataclass
class Rule:
    member: str
    scene: str
    measure: str
    direction: str
    effect: float

    def __str__(self) -> str:
        return f"{self.member}/{self.scene}: {self.measure} {self.direction} by at least {self.effect:g}"


def scene_names(member: str) -> list[str]:
    return list(dict.fromkeys(base_scenario_family(s) for s in MEMBERS[member][1]))


def parse_rule(text: str, members: list[str]) -> Rule:
    match = re.fullmatch(r"(\w+)/(\w+):(\w+):(up|down):(\d+(?:\.\d+)?)", text)
    if not match or not float(match[5]):
        raise ValueError(f"--decide needs MEMBER/SCENE:MEASURE:up|down:EFFECT with an effect above 0, got {text!r}")
    rule = Rule(match[1], match[2], match[3], match[4], float(match[5]))
    if rule.member not in members:
        raise ValueError(f"--decide names {rule.member!r}, and the panel runs {', '.join(members)}")
    if rule.scene not in scene_names(rule.member):
        raise ValueError(f"--decide names {rule.scene!r}, and {rule.member} has {', '.join(scene_names(rule.member))}")
    # A misspelt measure would only show after the first block.
    sources = (run_tests.MISSION_SRC_DIR / "bench").glob("*.sqf")
    if not any(f'["{rule.measure}"' in path.read_text(encoding="utf-8") for path in sources):
        raise ValueError(f"--decide names the measure {rule.measure!r}, which no benchmark writes")
    return rule


def split_blocks(pairs: int, block: int) -> list[int]:
    return [min(block, pairs - start) for start in range(0, pairs, block)]


# ---------------------------------------------------------------- counting

def t_quantile(p: float, df: int) -> float:
    """Student's t: the value below which a share p > 0.5 lies."""
    scale = math.exp(math.lgamma((df + 1) / 2) - math.lgamma(df / 2)) / math.sqrt(df * math.pi)

    def share(x: float, steps: int = 1000) -> float:
        h = x / steps
        density = [scale * (1 + (i * h) ** 2 / df) ** (-(df + 1) / 2) for i in range(steps + 1)]
        return 0.5 + h / 3 * (density[0] + density[-1] + 4 * sum(density[1:-1:2]) + 2 * sum(density[2:-1:2]))

    low, high = 0.0, 1.0
    while share(high) < p:
        high *= 2
    for _ in range(60):
        middle = (low + high) / 2
        low, high = (middle, high) if share(middle) < p else (low, middle)
    return high


def interval(deltas: list[float], level: float = 0.95) -> tuple[float, float] | None:
    if len(deltas) < 3:
        return None
    half = t_quantile(0.5 + level / 2, len(deltas) - 1) * stdev(deltas) / math.sqrt(len(deltas))
    return mean(deltas) - half, mean(deltas) + half


def judge(rule: Rule, deltas: list[float], looks: int) -> tuple[str, str]:
    """(met, refuted or open, why)."""
    level = 1 - 0.05 / looks
    found = interval(deltas, level)
    if found is None:
        return "open", f"{len(deltas)} pairs measured it, three are the least"
    if not any(deltas):
        return "open", f"no pair of {len(deltas)} moved at all, which has no spread to judge by"
    sign = 1 if rule.direction == "up" else -1
    low, high = sorted(sign * end for end in found)
    change = sign * mean(deltas)
    text = (f"change {mean(deltas):+.3g}, {100 * level:g}% interval {found[0]:+.3g} to {found[1]:+.3g} "
            f"over {len(deltas)} mission pairs")
    if low > 0 and change >= rule.effect:
        return "met", text
    return ("refuted" if high < rule.effect else "open"), text


def unhealthy_pairs(run: artifacts.Run) -> set[int]:
    """The pairs a run problem names. Raises for a problem that is not one mission's own."""
    bad = set()
    for problem in run.problems[:run.fixture_problems]:
        match = re.match(r"(?:base|head)-s(\d+): ", problem)
        if not match:
            raise ValueError(f"{run.name}: {problem}")
        bad.add(int(match[1]))
    # What the reader itself found. Rows missing from a mission that failed are that mission's.
    for problem in run.problems[run.fixture_problems:]:
        if not (bad and re.search(r" missing trials | has no rows for ", problem)):
            raise ValueError(f"{run.name}: {problem}")
    return bad


def collect(run_ids: list[str]) -> tuple[dict[tuple[str, str], list[tuple[float, float]]], list[str], list[artifacts.Run]]:
    """{(scene, measure): [(base, head) of each mission pair]} over the blocks of one member, notes, and the runs.
    A mission's value is the mean of its trials. A pair counts for a measure only where both sides have a number."""
    runs = artifacts.load_inputs([RUNS / name for name in run_ids], [], [])
    if len({run.ids for run in runs}) > 1:
        raise ValueError("the blocks did not run the same two sides: " + ", ".join(f"{r.name} {r.ids[0]} vs {r.ids[1]}" for r in runs))
    values: dict[tuple[str, str], list[tuple[float, float]]] = {}
    notes = []
    for run in runs:
        bad = unhealthy_pairs(run)
        notes.extend(f"{run.name}: {problem}" for problem in run.problems[:run.fixture_problems])
        if bad:
            notes.append(f"{run.name}: left out {len(bad)} of {len(run.plan)} mission pairs, both sides of each")
        for (_bench, scene), case in run.cases.items():
            for rep, pair in sorted(case.workers.items()):
                if pair in bad:
                    continue
                sides = [[row for (side, r, _), row in case.rows.items() if (side, r) == (label, rep)] for label in ("base", "head")]
                for measure in sorted({name for rows in sides for row in rows for name in row}):
                    numbers = [[v for row in rows if (v := parse_float(row.get(measure))) is not None] for rows in sides]
                    if all(numbers):
                        values.setdefault((base_scenario_family(scene), measure), []).append((mean(numbers[0]), mean(numbers[1])))
    return values, notes, runs


def verdict_lines(state: dict) -> tuple[str, list[str]]:
    """The answer to the panel's rule, and the report of everything it has run so far."""
    lines = [f"# Panel {state['id']}", "", f"{len(state['blocks'])} of {len(state['plan'])} blocks, "
             f"{sum(state['plan'][:len(state['blocks'])])} of {sum(state['plan'])} pairs. Differences are head minus base, "
             "with 95% intervals over mission pairs."]
    answer = "none"
    hours = 0.0
    for member in state["members"]:
        run_ids = [block[member] for block in state["blocks"] if member in block]
        if not run_ids:
            continue
        values, notes, runs = collect(run_ids)
        lines += ["", f"## {member}", "", f"Runs {', '.join(run_ids)} · {runs[0].ids[0]} → {runs[0].ids[1]}"]
        lines += [f"- {line}" for line in manifest.side_lines(runs[0].manifest["metadata"])] + [f"- {note}" for note in notes]
        lines += ["", "| Scene | Measure | Base | Head | Difference | 95% interval | Pairs |", "| --- | --- | ---: | ---: | ---: | --- | ---: |"]
        for scene in scene_names(member):
            for measure in MEMBERS[member][3]:
                pairs = values.get((scene, measure))
                if not pairs:
                    continue
                deltas = [head - base for base, head in pairs]
                found = interval(deltas)
                lines.append(f"| {scene} | {measure} | {mean(b for b, _ in pairs):.3g} | {mean(h for _, h in pairs):.3g} | "
                             f"{round(mean(deltas), 9) + 0.0:+.3g} | {f'{found[0]:+.3g} to {found[1]:+.3g}' if found else 'too few pairs'} | {len(pairs)} |")
        for name in run_ids:
            schedule = json.loads((RUNS / name / "schedule.json").read_text(encoding="utf-8"))
            hours += sum(launch["wall_elapsed_s"] or 0 for launch in schedule["launches"]) / 3600
        if state["rule"] and state["rule"]["member"] == member:
            rule = Rule(**state["rule"])
            answer, why = judge(rule, [h - b for b, h in values.get((rule.scene, rule.measure), [])], len(state["plan"]))
            lines[2:2] = [f"**Rule, set {state['started_utc']} before the first server:** {rule}. "
                          f"**After block {len(state['blocks'])}: {answer}.** {why[0].upper()}{why[1:]}.", ""]
    lines += ["", f"Cost: {hours:.1f} server hours."]
    return answer, lines


# ---------------------------------------------------------------- running

def ab_command(member: str, repeat: int, seed: int, options: list[str]) -> list[str]:
    bench, scenes, fps, _ = MEMBERS[member]
    return [sys.executable, str(TOOLS / "run_tests.py"), "ab", "-k", bench, "--scenario", ",".join(f"={s}" for s in scenes),
            "--repeat", str(repeat), "--idle-fps", str(fps), "--randomize-order", "--order-seed", str(seed), *options]


def inputs() -> list[str]:
    """What must stay the same from block to block."""
    return [manifest.tree_digest(run_tests.MISSION_SRC_DIR), manifest.file_digest(run_tests.SERVER_CFG_PATH),
            manifest.tree_digest(run_tests.REPO_ROOT / "addons")]


def run_block(folder: Path, number: int, state: dict) -> dict[str, str]:
    """One `ab` run for each member, side by side. The shared queue decides how many servers are up."""
    running = {}
    try:
        for index, member in enumerate(state["members"]):
            log = (folder / f"block{number}-{member}.txt").open("w", encoding="utf-8")
            command = ab_command(member, state["plan"][number - 1], state["seed"] + 100 * number + index, state["options"])
            env = {"BCOMBAT_ARMA_LABEL": f"panel {state['id']}: {member}, block {number}", **os.environ}
            running[member] = subprocess.Popen(command, stdout=log, stderr=subprocess.STDOUT, env=env)
            log.close()
        for process in running.values():
            process.wait()
    finally:
        left = [process for process in running.values() if process.poll() is None]
        for process in left:
            process.send_signal(signal.SIGINT)  # `ab` stops its own servers.
        for process in left:
            process.wait()
    found = {}
    for member, process in running.items():
        text = (folder / f"block{number}-{member}.txt").read_text(encoding="utf-8")
        match = re.search(r"A/B run (ab1-\w+)", text)
        # 1 means that a mission failed: the run is complete and the reader leaves that pair out.
        if process.returncode not in (0, 1) or not match or not (RUNS / match[1] / manifest.MANIFEST).is_file():
            raise RuntimeError(f"{member} did not finish, see {folder / f'block{number}-{member}.txt'}")
        found[member] = match[1]
    return found


def run_panel(args: argparse.Namespace) -> int:
    members = [m for m in MEMBERS if m in (args.only.split(",") if args.only else STANDARD)]
    if args.only and set(args.only.split(",")) - set(members):
        raise ValueError(f"--only takes {', '.join(MEMBERS)}")
    if args.pairs < 1 or args.block < 1:
        raise ValueError("--pairs and --block must be at least 1")
    rule = parse_rule(args.decide, members) if args.decide else None
    options = ["--base", args.base, "--head", args.head]
    for name in ("force_setting", "base_setting", "head_setting"):
        for item in getattr(args, name) or ():
            options += ["--" + name.replace("_", "-"), item]
    if args.action_records:
        options += ["--action-records", args.action_records] + (["--action-trace"] if args.action_trace else [])
    run_tests.side_setups(args, run_tests.parse_forced_settings(args.force_setting))  # refuse a bad option here, once
    state = {"id": uuid.uuid4().hex[:8], "started_utc": datetime.now(timezone.utc).isoformat(timespec="seconds"), "members": members,
             "plan": split_blocks(args.pairs, args.block) if rule else [args.pairs], "rule": asdict(rule) if rule else None,
             "options": options, "seed": args.seed if args.seed is not None else int(time.time()) % 10**8, "blocks": []}
    folder = PANELS / state["id"]
    folder.mkdir(parents=True)
    path = folder / "panel.json"
    path.write_text(json.dumps(state, indent=1) + "\n", encoding="utf-8")
    print(f"[panel] {state['id']}: {', '.join(members)}, blocks of {state['plan']} pairs. " + (f"Rule: {rule}" if rule else "No rule, nothing is judged."), flush=True)
    frozen = inputs()
    for number in range(1, len(state["plan"]) + 1):
        if inputs() != frozen:
            raise RuntimeError("the addon or the benchmark mission changed since the first block, and blocks of different inputs never pool. "
                               f"The blocks so far: python3 tools/panel.py read {state['id']}")
        state["blocks"].append(run_block(folder, number, state))
        path.write_text(json.dumps(state, indent=1) + "\n", encoding="utf-8")
        answer, lines = verdict_lines(state)
        (folder / "report.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
        print(f"[panel] After block {number} of {len(state['plan'])}: {answer}", flush=True)
        if answer in ("met", "refuted"):
            break
    print("\n".join(lines))
    print(f"\n[panel] {folder / 'report.md'}")
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)
    run = commands.add_parser("run", help="Run the panel.")
    run.add_argument("--base", default="master", help="As for `ab`: a Git ref, or `.` for the working tree (default: master).")
    run.add_argument("--head", default=".", help="As for `ab` (default: `.`).")
    run.add_argument("--pairs", type=int, required=True, metavar="N", help="Pairs a scene, at most. A mirrored fight runs each from both sides.")
    run.add_argument("--decide", metavar="RULE", help="MEMBER/SCENE:MEASURE:up|down:EFFECT. Run in blocks and stop once the rule is met or refuted.")
    run.add_argument("--block", type=int, default=BLOCK, metavar="N", help=f"Pairs a block with --decide (default: {BLOCK}).")
    run.add_argument("--only", metavar="LIST", help=f"Run these members: {', '.join(MEMBERS)} (default: {', '.join(STANDARD)}).")
    run.add_argument("--seed", type=int, help="Seed of the launch order (default: from the clock, recorded).")
    for name in ("--force-setting", "--base-setting", "--head-setting"):
        run.add_argument(name, action="append", metavar="NAME=VALUE", help="As for `ab`.")
    run.add_argument("--action-records", choices=["both", "base", "head", "none"], help="As for `ab`.")
    run.add_argument("--action-trace", action="store_true", help="As for `ab`.")
    read = commands.add_parser("read", help="Print the tables and the state of the rule from the blocks on disk.")
    read.add_argument("panel", help="The panel's id.")
    args = parser.parse_args(argv)
    try:
        if args.command == "run":
            return run_panel(args)
        state = json.loads((PANELS / args.panel / "panel.json").read_text(encoding="utf-8"))
        if not state["blocks"]:
            raise ValueError("no block has finished yet")
        print("\n".join(verdict_lines(state)[1]))
        return 0
    except KeyboardInterrupt:
        return 130
    except (ValueError, RuntimeError, OSError) as error:
        print(f"[panel] ERROR: {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
