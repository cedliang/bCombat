#!/usr/bin/env python3
"""Reads the mod's action records and prints the funnel of each action, by scene and by build.

  python3 tools/action_records.py .hemttout/test/ab/<run_id> [more runs]   # an A/B run: base and head side by side
  python3 tools/action_records.py suite.rpt                                # a saved log, one column for each label
  python3 tools/action_records.py <run> --split moving                     # each table once for soldiers standing at
                                                                           # the request and once for those moving

The records are the `[BC_ACT]` lines that `addons/main/lib/action.sqf` writes while `bcombat_action_record` is above 0
(design and record: docs/plans/funnel_logging.md). The fight observer switches them on for a fight and adds what it sees
of each arrival as `[BTF_ACTEFF]`. Every stretch of records begins with a DEF line and names its own fields, so a value
is looked up by name.

The mission is the unit. Each mission gives one count and one median, a build's figure is the mean of its missions'
counts or the median of their medians, and a difference is taken inside a pair of missions and resampled over pairs.
A percentage is a share of the step before it. A median covers only the runs that got that far, and the share that did
stands beside it, so that a build cannot look faster by losing its slow runs. "not recorded" is never printed as 0.

Lines of a kind that this reader does not know, from a build under development, are left out and named in the output,
provided that the log names their fields. No action is counted from them.

A log is refused when an action was opened and never closed, closed twice, or when the stretch has no END: the
records promise that opened equals closed, and a count from a log that breaks the promise means nothing. One gap in the
promise is known and mended here: the mod's flush takes a few frames, and an action a soldier opens during them is
neither closed nor lost. It is counted as "open at end", like every other action the flush cut short.

Standard library only.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from collections import defaultdict
from pathlib import Path
from statistics import mean, median
from typing import Any, Callable, Iterable, Sequence

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

VERSIONS = {1}
RE_ACT = re.compile(r"\[BC_ACT\] (\[.*\])\s*$")
RE_OBSERVED = re.compile(r'\[BTF_ACTEFF\]\s+(\[.*\])(?:"\s*$|\s*$)')
RE_META = re.compile(r'\[BTF_META\]\s+(\[.*\])(?:"\s*$|\s*$)')
# The observer's own view of an arrival counts from this version of it on: before, it counted the soldier's own side.
OBSERVED_SINCE = 4
# Results in the order a table prints them.
RESULTS = ("arrived", "called off", "refused", "replaced", "dead", "changed machine", "open at end")
NOT_ADMITTING = {"taken over"}
# Lines that are no part of an action: of level 2 a look at a holder and a comparison made for him (tools/blind_holds.py), of
# level 1 a voluntary look once it is over (tools/voluntary_looks.py).
LOOKS = ("HOLD", "HTRY", "PEEK")
# The kinds of line this reader counts from or passes over, each with the place of its machine: a field of its own, or
# the first half of the action's id.
MACHINE_LINES = {"DEF", "ACT", "FLD", "WIN", "END", *LOOKS}
ACTION_LINES = {"OPEN", "LEG", "CLOSE", "EFF", "OPT"}
# Seconds of mission time round an END in which the flush was still running. It is scheduled code: 0.08 s was seen, and
# a frame gains at most 0.1 s.
FLUSH_SPAN = 0.5


class RecordError(ValueError):
    """A log whose records cannot be counted."""


def _number(value: Any) -> float | None:
    return float(value) if isinstance(value, (int, float)) and not isinstance(value, bool) else None


class Stretch:
    """What one machine recorded between a DEF and its END."""

    def __init__(self, where: str, line: list) -> None:
        self.where = where
        self.fields: dict[str, list[list[str]]] = {}
        self.version, self.machine, self.level, self.label, self.start = line[1:6]
        self.end: float | None = None
        self.counted: tuple[int, int] | None = None
        self.actions: dict[str, dict[str, Any]] = {}
        self.wins: dict[tuple[str, str, str, str], list] = {}
        self.table: dict[str, list] = {}
        # Level 2: the looks at holds and the comparisons made for holders, read by tools/blind_holds.py.
        self.looks: list[tuple[str, dict[str, Any]]] = []
        self.late: list[str] = []
        self.unread: dict[str, int] = defaultdict(int)
        if self.version not in VERSIONS:
            raise RecordError(f"{where}: record format {self.version}, this reader knows {sorted(VERSIONS)}")

    def named(self, line: list, part: int = 0, values: list | None = None) -> dict[str, Any]:
        names = self.fields.get(line[0])
        if not names or part >= len(names):
            raise RecordError(f"{self.where}: a {line[0]} line before its fields were named")
        values = line[1:] if values is None else values
        return dict(zip(names[part], values))

    def take(self, line: list) -> None:
        kind = line[0]
        if kind == "WIN":
            win = self.named(line)
            for entry in win["entries"]:
                e = self.named(line, 1, entry)
                key = (e["action"], e["trigger"], e["answer"], e["winner"])
                had = self.wins.setdefault(key, [0, 0.0, [0] * len(e["marginBuckets"])])
                had[0] += e["count"]
                had[1] += e["marginSum"]
                had[2] = [a + b for a, b in zip(had[2], e["marginBuckets"])]
            return
        rec = self.named(line)
        if kind in LOOKS:
            nested = 1
            for name, value in rec.items():
                if isinstance(value, list) and nested < len(self.fields[kind]):
                    rec[name] = self.named(line, nested, value)
                    nested += 1
            self.looks.append((kind, rec))
            return
        ident = rec["id"]
        if kind == "OPEN":
            if ident in self.actions:
                raise RecordError(f"{self.where}: action {ident} was opened twice")
            rec["state"] = self.named(line, 1, rec["state"])
            self.actions[ident] = {"open": rec, "legs": [], "close": None, "eff": None, "observed": None}
            return
        action = self.actions.get(ident)
        if action is None:
            raise RecordError(f"{self.where}: a {kind} line for action {ident}, which was never opened")
        if kind == "LEG":
            action["legs"].append(rec)
        elif kind == "CLOSE":
            if action["close"] is not None:
                raise RecordError(f"{self.where}: action {ident} was closed twice")
            rec["body"] = self.named(line, 1, rec["body"])
            action["close"] = rec
        elif kind == "EFF":
            action["eff"] = rec

    def finish(self, line: list) -> None:
        end = self.named(line)
        self.end, self.counted = end["time"], (end["opened"], end["closed"])
        left = [ident for ident, action in self.actions.items() if action["close"] is None]
        # Opened while the flush ran: the machine's own totals must say so too, or a CLOSE line is missing.
        if left and self.counted == (len(self.actions), len(self.actions) - len(left)) and all(
                self.end - self.actions[ident]["open"]["time"] <= FLUSH_SPAN for ident in left):
            for ident in left:
                opened = self.actions[ident]["open"]
                self.actions[ident]["close"] = {
                    "id": ident, "time": self.end, "result": "open at end", "reason": "",
                    "body": dict.fromkeys(self.fields["CLOSE"][1], "na"), "left": opened["state"]["distance"],
                    "replacedBy": "", "hits": 0}
            self.late = left
            return
        if left:
            raise RecordError(f"{self.where}: opened and closed differ, {len(left)} action(s) have no ending: {', '.join(left[:5])}")
        if self.counted != (len(self.actions), len(self.actions)):
            raise RecordError(f"{self.where}: the machine counted {self.counted[0]} opened and {self.counted[1]} closed, "
                              f"the log holds {len(self.actions)}")


def parse_lines(lines: Iterable[str], where: str = "log") -> dict[str, Any]:
    """Every finished stretch of a log, the observer's lines by action id, and what the fights said of their records."""
    live: dict[Any, Stretch] = {}
    done: list[Stretch] = []
    observed: dict[str, list] = {}
    fights: dict[str, int | None] = {}
    observer = 1
    # Actions the flush ran past, which go on after the END, and when each machine wrote its last END.
    late: set[str] = set()
    ended: dict[int, float] = {}
    for number, raw in enumerate(lines, 1):
        if "[BTF_" in raw:
            match = RE_OBSERVED.search(raw.rstrip("\r\n")) or RE_META.search(raw.rstrip("\r\n"))
            if match:
                try:
                    data = json.loads(match[1].replace('""', '"'))
                except json.JSONDecodeError:
                    continue
                if "[BTF_META]" in raw:
                    fights[data[0]] = data[8] if len(data) > 8 else None
                    observer = data[7] if len(data) > 7 else 1
                elif observer >= OBSERVED_SINCE:
                    observed[data[0]] = data
            continue
        if "[BC_ACT]" not in raw:
            continue
        here = f"{where}:{number}"
        match = RE_ACT.search(raw.rstrip("\r\n"))
        if not match:
            raise RecordError(f"{here}: a record line that is cut or not JSON")
        try:
            line = json.loads(match[1])
        except json.JSONDecodeError as error:
            raise RecordError(f"{here}: a record line that is cut or not JSON ({error})") from None
        kind = line[0]
        if kind == "DEF":
            if line[2] in live:
                raise RecordError(f"{here}: machine {line[2]} began a new stretch before the last one ended")
            live[line[2]] = Stretch(here, line)
            continue
        if kind == "OPT":
            continue
        if kind not in MACHINE_LINES | ACTION_LINES:
            # A build under development writes further kinds under the same version. The log names them itself, and no
            # action is counted from them: they are left out and said to be.
            machine = line[1] if line[1] in live else int(str(line[1]).split(":")[0])
            stretch = live.get(machine)
            if stretch is None or kind not in stretch.fields:
                raise RecordError(f"{here}: a line of the kind {kind}, which this reader does not know and the log does not name")
            stretch.unread[kind] += 1
            continue
        machine = line[1] if kind in MACHINE_LINES else int(str(line[1]).split(":")[0])
        if kind in ACTION_LINES:
            # Chosen between the END and the moment the level went to 0: it belongs to no stretch.
            if kind == "OPEN" and machine not in live and machine in ended and 0 <= line[2] - ended[machine] <= FLUSH_SPAN:
                late.add(line[1])
            if line[1] in late:
                continue
        stretch = live.get(machine)
        if stretch is None:
            raise RecordError(f"{here}: a {kind} line of machine {machine} outside any stretch")
        stretch.where = here
        if kind == "ACT":
            stretch.table[line[2]] = line[2:]
        elif kind == "FLD":
            stretch.fields[line[2]] = line[3:]
        else:
            try:
                stretch.finish(line) if kind == "END" else stretch.take(line)
            except KeyError as error:
                raise RecordError(f"{here}: a {kind} line without the field {error}") from None
            if kind == "END":
                late.update(stretch.late)
                ended[machine] = stretch.end
                done.append(live.pop(machine))
    if live:
        raise RecordError(f"{where}: the log ends before the flush of machine {', '.join(str(m) for m in live)} "
                          "(no END line): the mission did not finish, or the log is cut")
    for stretch in done:
        for ident, action in stretch.actions.items():
            action["observed"] = observed.get(ident)
    return {"stretches": done, "fights": fights}


def parse_log(path: Path) -> dict[str, Any]:
    with path.open("r", encoding="utf-8", errors="replace") as handle:
        return parse_lines(handle, path.name)


# ---------------------------------------------------------------- one mission's figures

def _protected(view: Any) -> bool | None:
    """The observer's [enemies who know of him, those of them who see his torso]: true when none of them does."""
    if not isinstance(view, list) or len(view) < 2 or view[0] < 0:
        return None
    return view[1] == 0


def _hidden_share(view: Any) -> float | None:
    """Of the enemies who know of him, the share his torso is hidden from. None when nobody knows of him."""
    if not isinstance(view, list) or len(view) < 2 or view[0] <= 0:
        return None
    return 1 - view[1] / view[0]


def summarise(actions: Sequence[dict[str, Any]], wins: dict[tuple, list], group: tuple[str, str]) -> dict[str, Any]:
    """Counts and medians of one mission for one (action, trigger). A time is None where no run got that far."""
    out: dict[str, Any] = {}
    answers: dict[str, int] = defaultdict(int)
    detail: dict[str, dict[str, float]] = {"not looked": defaultdict(float), "lost to": defaultdict(float),
                                           "withdrawn": defaultdict(float)}
    margins = [0, 0, 0, 0]
    for (action, trigger, answer, winner), (count, _total, buckets) in wins.items():
        if (action, trigger) != group:
            continue
        answers[answer] += count
        if answer in ("not looked", "withdrawn"):
            detail[answer][winner] += count
        elif answer == "lost":
            detail["lost to"][winner] += count
            margins = [a + b for a, b in zip(margins, buckets)]
    out["not looked"] = answers["not looked"]
    out["offered"] = answers["won"] + answers["lost"]
    out["nothing eligible"] = answers["nothing eligible"]
    out["compared"] = bool(wins) and any(key[:2] == group for key in wins)

    chosen = list(actions)
    admitted = [a for a in chosen if any(leg["method"] not in NOT_ADMITTING for leg in a["legs"])]
    started = [a for a in admitted if _number(a["close"]["body"]["near05"]) is not None]
    two = [a for a in admitted if _number(a["close"]["body"]["near2"]) is not None]
    arrived = [a for a in chosen if a["close"]["result"] == "arrived"]
    held = [a for a in arrived if a["close"]["reason"] == "holding"]
    judged = [a for a in arrived if a["eff"] is not None and any(a["eff"][k] != "na" for k in ("protectedLanding", "protectedAfter"))]
    own = [a for a in judged if a["eff"]["protectedLanding"] == 1 or a["eff"]["protectedAfter"] == 1 or a["eff"]["lastRound"] != "na"]
    seen = [a for a in arrived if a["observed"] is not None and _protected(a["observed"][3]) is not None]
    truly = [a for a in seen if _protected(a["observed"][3]) or _protected(a["observed"][4])]
    out.update({"chosen": len(chosen), "admitted": len(admitted), "started": len(started), "two": len(two),
                "arrived": len(arrived), "held": len(held), "judged": len(judged), "effective own": len(own),
                "seen": len(seen), "effective seen": len(truly)})

    def med(values: Iterable[float | None]) -> float | None:
        kept = [v for v in values if v is not None]
        return median(kept) if kept else None

    def first_order(a: dict[str, Any]) -> float | None:
        orders = [leg["time"] for leg in a["legs"] if leg["method"] not in NOT_ADMITTING]
        return orders[0] - a["open"]["time"] if orders else None

    out["t order"] = med(first_order(a) for a in admitted)
    out["t half"] = med(_number(a["close"]["body"]["near05"]) for a in started)
    out["t two"] = med(_number(a["close"]["body"]["near2"]) for a in two)
    out["t arrived"] = med(a["close"]["time"] - a["open"]["time"] for a in arrived)
    out["t hold"] = med(a["close"]["time"] - a["open"]["time"] for a in held)
    out["wait before"] = med(_number(a["close"]["body"]["slowBefore"]) for a in started)
    shares = [s for s in (_hidden_share(a["observed"][3]) for a in seen) if s is not None]
    out["hidden share"] = mean(shares) if shares else None
    for limit in (1, 2):
        out[f"half in {limit}"] = (sum(1 for a in started if a["close"]["body"]["near05"] <= limit) / len(admitted)) if admitted else None
    out["hits"] = sum(a["close"]["hits"] for a in chosen)
    out["runs hit"] = sum(1 for a in chosen if a["close"]["hits"] > 0)
    out["hits to hold"] = sum(a["close"]["hits"] for a in held)
    results: dict[str, int] = defaultdict(int)
    reasons: dict[str, dict[str, float]] = defaultdict(lambda: defaultdict(float))
    for a in chosen:
        results[a["close"]["result"]] += 1
        reasons[a["close"]["result"]][a["close"]["reason"]] += 1
    out["results"] = dict(results)
    out["reasons"] = {k: dict(v) for k, v in reasons.items()}
    out["detail"] = {k: dict(v) for k, v in detail.items()}
    out["margins"] = margins
    out["unregistered"] = False
    return out


SPLITS: dict[str, Callable[[dict[str, Any]], str]] = {
    "none": lambda a: "",
    "moving": lambda a: "moving at the request" if (_number(a["open"]["state"]["speed"]) or 0) >= 0.5 else "standing at the request",
    "stance": lambda a: str(a["open"]["state"]["stance"]).lower(),
    "method": lambda a: next((leg["method"] for leg in a["legs"] if leg["method"] not in NOT_ADMITTING), "no order"),
}


def mission_figures(parsed: dict[str, Any], label: str, split: str = "none") -> dict[tuple[str, str, str], dict[str, Any]]:
    """{(action, trigger, split value): figures} for the stretches of one log that carry `label`, all machines together."""
    actions: list[dict[str, Any]] = []
    wins: dict[tuple, list] = {}
    known: set[str] = set()
    for stretch in parsed["stretches"]:
        if stretch.label != label:
            continue
        actions.extend(stretch.actions.values())
        known.update(stretch.table)
        for key, (count, total, buckets) in stretch.wins.items():
            had = wins.setdefault(key, [0, 0.0, [0] * len(buckets)])
            had[0] += count
            had[1] += total
            had[2] = [a + b for a, b in zip(had[2], buckets)]
    groups = {(a["open"]["action"], a["open"]["trigger"]) for a in actions} | {key[:2] for key in wins}
    out = {}
    for group in sorted(groups):
        mine = [a for a in actions if (a["open"]["action"], a["open"]["trigger"]) == group]
        parts = sorted({SPLITS[split](a) for a in mine}) or [""]
        for part in parts:
            # An offer belongs to a squad's decision, not to a run: a split table has none.
            figures = summarise([a for a in mine if SPLITS[split](a) == part], wins if split == "none" else {}, group)
            figures["unregistered"] = group[0] not in known
            out[(*group, part)] = figures
    return out


# ---------------------------------------------------------------- a run, or loose logs

def _unread(parsed: dict[str, Any], label: str) -> dict[str, int]:
    """Lines of one label in kinds that this reader left out."""
    out: dict[str, int] = defaultdict(int)
    for stretch in parsed["stretches"]:
        if stretch.label == label:
            for kind, count in stretch.unread.items():
                out[kind] += count
    return dict(out)


def load_missions(paths: Sequence[Path], split: str = "none") -> list[dict[str, Any]]:
    """One entry for each mission and scene: {"scene", "build", "pair", "figures" or None, "why"}.
    `figures` is None where nothing was recorded, with the reason in `why`."""
    missions: list[dict[str, Any]] = []
    for path in paths:
        if path.is_dir():
            import teamfight_analysis as tfa
            run = tfa.load_ab_run(path, parse_logs=False)
            for mission in run["missions"]:
                entry = {"scene": mission["scenario"], "build": mission["build"], "pair": (run["run_id"], mission["pair_index"]),
                         "figures": None, "why": ""}
                missions.append(entry)
                log = path / f"{mission['label']}.log"
                if mission["status"] != "ok":
                    entry["why"] = f"mission {mission['status']}"
                elif not log.is_file():
                    entry["why"] = "no log kept"
                else:
                    parsed = parse_log(log)
                    labels = {s.label for s in parsed["stretches"]}
                    # `ab --action-records` switches them on around the whole benchmark and under its name. That is the
                    # scene's own record where the mission held one scene.
                    whole = len(run["plan"][mission["pair_index"] - 1]) == 1 and mission["bench"] in labels
                    if mission["scenario"] in labels or whole:
                        label = mission["scenario"] if mission["scenario"] in labels else mission["bench"]
                        entry["figures"], entry["unread"] = mission_figures(parsed, label, split), _unread(parsed, label)
                    elif parsed["fights"].get(mission["scenario"]) == 0:
                        entry["why"] = "records off in this scene, or a build without them"
                    else:
                        entry["why"] = "no records in the log"
                    entry["old"] = {k: mission["row"].get(k) for k in ("covReq", "covArr", "covHold", "covAband") if mission.get("row")}
        else:
            parsed = parse_log(path)
            for number, label in enumerate(dict.fromkeys(s.label for s in parsed["stretches"]), 1):
                missions.append({"scene": label or "(no label)", "build": path.name, "pair": (path.name, number),
                                 "figures": mission_figures(parsed, label, split), "why": "", "unread": _unread(parsed, label)})
            if not parsed["stretches"]:
                missions.append({"scene": "(no label)", "build": path.name, "pair": (path.name, 0), "figures": None,
                                 "why": "no records in the log"})
    return missions


def _versions(paths: Sequence[Path]) -> None:
    """Two builds of one run must speak the same format."""
    for path in (p for p in paths if p.is_dir()):
        seen: dict[str, set] = defaultdict(set)
        for log in sorted(path.glob("*-s*.log")):
            with log.open("r", encoding="utf-8", errors="replace") as handle:
                for raw in handle:
                    match = RE_ACT.search(raw.rstrip("\r\n")) if '[BC_ACT] ["DEF"' in raw else None
                    if match:
                        seen[log.name.split("-")[0]].add(json.loads(match[1])[1])
        if len({frozenset(v) for v in seen.values()}) > 1:
            raise RecordError(f"{path.name}: the builds wrote different record formats ({dict(seen)}), which cannot be compared")


def _setups(paths: Sequence[Path]) -> list[str]:
    """What each run forced on both sides or on one. The columns are base and head, so runs that differ in it never pool."""
    from benchmark_analysis import manifest
    seen: dict[str, str] = {}
    lines = []
    for path in (p for p in paths if p.is_dir()):
        meta = (manifest.read_manifest(path) or {}).get("metadata", {})
        key = json.dumps([manifest.forced_settings(meta), [manifest.side_setup(meta, side) for side in manifest.SIDES],
                          manifest.run_host(meta)], sort_keys=True)
        seen.setdefault(key, path.name)
        lines += [f"- {path.name} · {line}" for line in manifest.side_lines(meta)]
    if len(seen) > 1:
        raise RecordError(f"{' and '.join(seen.values())} forced different settings, gave their sides different setups or ran on different hosts, "
                          "read them one at a time")
    return lines


# ---------------------------------------------------------------- tables

def _fmt(value: float | None, digits: int = 1) -> str:
    return "–" if value is None else f"{value:.{digits}f}"


def _share(part: float | None, whole: float | None) -> str:
    return "" if not whole or part is None else f"{100 * part / whole:3.0f} %"


def _top(items: dict[str, float], missions: int, limit: int = 5) -> str:
    ranked = sorted(items.items(), key=lambda kv: (-kv[1], kv[0]))
    text = ", ".join(f"{name or '(none)'} {count / missions:.1f}" for name, count in ranked[:limit])
    return text + (f", {len(ranked) - limit} more" if len(ranked) > limit else "")


COUNT_ROWS = (
    # key, label, key of the step before (for the share), unit
    ("not looked", "not looked (events)", None),
    ("nothing eligible", "nothing eligible", None),
    ("offered", "offered", None),
    ("chosen", "chosen", "offered"),
    ("admitted", "admitted (an order went out)", "chosen"),
    ("started", "started (0.5 m nearer)", "admitted"),
    ("two", "2 m nearer", "admitted"),
    ("arrived", "arrived", "admitted"),
    ("held", "of these, holding", "arrived"),
    ("effective own", "effective, his own view, of those judged", "judged"),
    ("effective seen", "effective, observed, of those seen", "seen"),
)
TIME_ROWS = (
    ("t order", "request to first order, median s", None),
    ("t half", "request to 0.5 m nearer, median s", "started"),
    ("t two", "request to 2 m nearer, median s", "two"),
    ("t arrived", "request to arrival, median s", "arrived"),
    ("t hold", "request to the hold, median s", "held"),
    ("wait before", "under 0.5 m/s before the first step, median s", None),
)


def _column(entries: Sequence[dict[str, Any]], key: tuple[str, str, str]) -> dict[str, Any] | None:
    """One build's figures over its missions for one table. None when none of them recorded."""
    recorded = [e["figures"] for e in entries if e["figures"] is not None]
    if not recorded:
        return None
    empty = summarise([], {}, key[:2])
    rows = [f.get(key, empty) for f in recorded]
    col: dict[str, Any] = {"missions": len(rows), "of": len(entries), "rows": rows}
    numeric = [k for k in empty if isinstance(empty[k], (int, float)) and not isinstance(empty[k], bool)]
    for name in numeric:
        col[name] = mean(r[name] for r in rows)
    for name in (k for k in empty if k.startswith("t ") or k.startswith("half in") or k in ("wait before", "hidden share")):
        kept = [r[name] for r in rows if r[name] is not None]
        col[name] = (median(kept) if name.startswith("t ") or name == "wait before" else mean(kept)) if kept else None
    col["compared"] = any(r["compared"] for r in rows)
    col["unregistered"] = any(r["unregistered"] for r in rows)
    for name in ("results",):
        total: dict[str, float] = defaultdict(float)
        for r in rows:
            for k, v in r[name].items():
                total[k] += v
        col[name] = dict(total)
    for name in ("reasons", "detail"):
        nested: dict[str, dict[str, float]] = defaultdict(lambda: defaultdict(float))
        for r in rows:
            for outer, inner in r[name].items():
                for k, v in inner.items():
                    nested[outer][k] += v
        col[name] = {k: dict(v) for k, v in nested.items()}
    col["margins"] = [sum(r["margins"][i] for r in rows) for i in range(4)]
    return col


def _paired(by_build: dict[str, list[dict[str, Any]]], builds: Sequence[str], key: tuple[str, str, str], name: str) -> str:
    """Mean difference inside pairs of missions with its resampled interval, for two builds with common pairs."""
    if len(builds) != 2:
        return ""
    import teamfight_analysis as tfa
    empty = summarise([], {}, key[:2])
    sides = [{e["pair"]: e["figures"].get(key, empty)[name] for e in by_build[b] if e["figures"] is not None} for b in builds]
    pairs = [({"row": {name: sides[0][p]}}, {"row": {name: sides[1][p]}}) for p in sides[0] if p in sides[1]]
    stat = tfa.summarize_paired_metric(pairs, name)
    if stat["paired_n"] < 2:
        return ""
    return f"{stat['delta_mean']:+.2f} [{stat['ci95_lo']:+.2f}, {stat['ci95_hi']:+.2f}] over {stat['paired_n']}"


def render(missions: Sequence[dict[str, Any]]) -> str:
    """The tables of every scene: one block for each action, trigger and split value, one column for each build."""
    lines: list[str] = []
    scenes = list(dict.fromkeys(m["scene"] for m in missions))
    for scene in scenes:
        entries = [m for m in missions if m["scene"] == scene]
        builds = list(dict.fromkeys(m["build"] for m in entries))
        by_build = {b: [m for m in entries if m["build"] == b] for b in builds}
        keys = sorted({k for m in entries if m["figures"] for k in m["figures"]})
        lines += [f"## {scene}", ""]
        for build in builds:
            unrecorded = [m for m in by_build[build] if m["figures"] is None]
            if unrecorded:
                why = ", ".join(sorted({m["why"] for m in unrecorded}))
                old = [m.get("old") for m in unrecorded if m.get("old")]
                counts = ""
                if old:
                    def avg(name: str) -> str:
                        values = [float(o[name]) for o in old if o.get(name) not in (None, "", "na")]
                        return f"{name} {mean(values):.1f}" if values else f"{name} –"
                    counts = "; old counts a mission, from the decision log: " + ", ".join(avg(n) for n in ("covReq", "covArr", "covHold", "covAband"))
                lines.append(f"- {build}: not recorded in {len(unrecorded)} of {len(by_build[build])} mission(s) ({why}){counts}")
            left_out: dict[str, int] = defaultdict(int)
            for m in by_build[build]:
                for kind, count in m.get("unread", {}).items():
                    left_out[kind] += count
            if left_out:
                lines.append(f"- {build}: lines of kinds this reader does not know, left out: "
                             + ", ".join(f"{count} {kind}" for kind, count in sorted(left_out.items())))
        if not keys:
            lines += ["- no action was recorded in this scene", ""]
            continue
        width = max(22, *(len(b) for b in builds)) + 2
        for key in keys:
            cols = {b: _column(by_build[b], key) for b in builds}
            title = f"{key[0]} · {key[1]}" + (f" · {key[2]}" if key[2] else "")
            if any(c and c["unregistered"] for c in cols.values()):
                title += " (unregistered)"
            # A title with a split value is too long for the label column and gets a line of its own.
            long_title = len(title) > 47
            head = f"{'' if long_title else title:<48}" + "".join(f"{b:>{width}}" for b in builds)
            if len(builds) == 2:
                head += "   paired difference, head − base"
            lines += ["```text"] + ([title] if long_title else []) + [head]
            lines.append(f"{'missions recorded':<48}" + "".join(
                f"{(str(c['missions']) + ' of ' + str(c['of'])) if c else 'not recorded':>{width}}" for c in cols.values()))
            for name, label, before in COUNT_ROWS:
                if name in ("not looked", "nothing eligible", "offered") and not any(c and c["compared"] for c in cols.values()):
                    continue
                cells = []
                for c in cols.values():
                    if c is None:
                        cells.append("not recorded")
                    elif name in ("offered", "not looked", "nothing eligible") and not c["compared"]:
                        cells.append("not recorded")
                    elif name == "chosen" and not c["compared"]:
                        cells.append(f"{_fmt(c[name])}")
                    elif name.startswith("effective"):
                        # Judged: he had a threat point to be protected from. Seen: the observer wrote its line.
                        cells.append(f"{_fmt(c[name])} of {_fmt(c[before])}" if c[before] else "none")
                    else:
                        cells.append(f"{_fmt(c[name])} {_share(c[name], c[before]) if before else '':>5}".rstrip())
                lines.append(f"{label:<48}" + "".join(f"{cell:>{width}}" for cell in cells)
                             + ("   " + _paired(by_build, builds, key, name) if all(cols.values()) else ""))
            for name, label, reached in TIME_ROWS:
                cells = []
                for c in cols.values():
                    if c is None:
                        cells.append("not recorded")
                    else:
                        cells.append(f"{_fmt(c[name], 2)} {('(' + _share(c[reached], c['admitted']).strip() + ' got there)') if reached and c['admitted'] else ''}".rstrip())
                lines.append(f"{label:<48}" + "".join(f"{cell:>{width}}" for cell in cells)
                             + ("   " + _paired(by_build, builds, key, name) if all(cols.values()) else ""))
            for limit in (1, 2):
                lines.append(f"{f'0.5 m nearer within {limit} s, of all admitted':<48}" + "".join(
                    f"{('not recorded' if c is None else '–' if c[f'half in {limit}'] is None else format(100 * c[f'half in {limit}'], '.0f') + ' %'):>{width}}"
                    for c in cols.values()))
            lines.append(f"{'at landing, hidden from, of enemies who know':<48}" + "".join(
                f"{('not recorded' if c is None else '–' if c['hidden share'] is None else format(100 * c['hidden share'], '.0f') + ' %'):>{width}}"
                for c in cols.values()) + ("   " + _paired(by_build, builds, key, "hidden share") if all(cols.values()) else ""))
            lines.append(f"{'hits while the action was open, a mission':<48}" + "".join(
                f"{('not recorded' if c is None else _fmt(c['hits'], 2)):>{width}}" for c in cols.values())
                + ("   " + _paired(by_build, builds, key, "hits") if all(cols.values()) else ""))
            lines.append(f"{'runs hit at least once':<48}" + "".join(
                f"{('not recorded' if c is None else (_fmt(c['runs hit'], 2) + ' ' + _share(c['runs hit'], c['chosen'])).rstrip()):>{width}}" for c in cols.values()))
            lines.append(f"{'hits between request and hold, a held run':<48}" + "".join(
                f"{('not recorded' if c is None else _fmt(c['hits to hold'] / c['held'], 3) if c['held'] else '–'):>{width}}" for c in cols.values()))
            for build, c in cols.items():
                if c is None:
                    continue
                n = c["missions"]
                ended = ", ".join(f"{r} {c['results'][r] / n:.1f}" for r in RESULTS if c["results"].get(r))
                lines.append(f"{build}, ended (a mission): {ended or 'nothing'}")
                for result in RESULTS:
                    # "dead", "changed machine" and "open at end" say it all and carry no reason.
                    if result != "arrived" and any(c["reasons"].get(result, {})):
                        lines.append(f"{build}, {result}: {_top(c['reasons'][result], n)}")
                if c["reasons"].get("arrived"):
                    lines.append(f"{build}, arrived: {_top(c['reasons']['arrived'], n)}")
                for what in ("not looked", "lost to", "withdrawn"):
                    if c["detail"].get(what):
                        extra = ""
                        if what == "lost to" and sum(c["margins"]):
                            extra = " (margins under 5 / 5 to 20 / 20 to 50 / above: " + " / ".join(str(m) for m in c["margins"]) + ")"
                        lines.append(f"{build}, {what}: {_top(c['detail'][what], n)}{extra}")
            lines += ["```", ""]
    return "\n".join(line.rstrip() for line in lines).rstrip() + "\n"


def report(paths: Sequence[Path], split: str = "none", *, or_nothing: bool = False) -> str:
    """The tables. With `or_nothing`, an empty string when no mission of these paths recorded anything."""
    _versions(paths)
    setups = _setups(paths)
    missions = load_missions(paths, split)
    if or_nothing and not any(m["figures"] for m in missions):
        return ""
    return ("\n".join(setups) + "\n\n" if setups else "") + render(missions)


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("paths", nargs="+", type=Path, help="A/B run directories, or saved logs.")
    parser.add_argument("--split", choices=sorted(SPLITS), default="none",
                        help="One table for each value: moving or standing at the request (0.5 m/s), stance at the request, "
                             "or the method of the first order.")
    parser.add_argument("--report", type=Path, help="Write the tables to PATH instead of printing them.")
    args = parser.parse_args(argv)
    try:
        text = report(args.paths, args.split)
    except (ValueError, OSError) as error:
        print(f"action_records: REFUSED: {error}", file=sys.stderr)
        return 2
    if args.report:
        args.report.parent.mkdir(parents=True, exist_ok=True)
        args.report.write_text(text, encoding="utf-8")
    else:
        print(text, end="")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
