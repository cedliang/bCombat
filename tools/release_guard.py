#!/usr/bin/env python3
"""No release ships a dev feature, and the mod never switches its own action records on.

  python3 tools/release_guard.py        # also part of `python3 tools/run_tests.py self-test`

The repository is in a release state when its newest changelog heading is a version. Between releases that heading is
`Unreleased`, and the version files keep the last release's number. A release changes both in one commit, so a number in
the version files that is not the newest version of the changelog is a release state too: half of one.

In a release state nothing in the mod may register a setting in the section `bCombat Dev`, or register or read a
variable of the name `bcombat_dev_...`. What the mod registers is read from its own files. There is no list to keep.

In any state, the level of the action records (bcombat_action_record) is 0 at load, only the function behind the CBA event
writes it, and the mod never raises that event or calls that function.

Standard library only.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
DEV_SECTION = "bCombat Dev"
RE_HEADING = re.compile(r"^(Unreleased|v\d+(?:\.\d+)*)[ \t]*\n-{3,}[ \t]*$", re.M)
CODE = (".sqf", ".hpp", ".cpp", ".fsm")


def _version(text: str) -> tuple[int, ...]:
    parts = tuple(int(n) for n in text.lstrip("v").split("."))
    return parts + (0,) * (3 - len(parts))


def without_comments(source: str) -> str:
    """SQF or config source without its comments. Strings stay, whatever they contain."""
    return re.sub(r'"(?:[^"]|"")*"|\'(?:[^\']|\'\')*\'|//[^\n]*|/\*.*?\*/',
                  lambda m: m[0] if m[0][0] in "\"'" else " ", source, flags=re.S)


def release_state(root: Path = REPO_ROOT) -> list[str]:
    """Why this is a release state. Empty between releases."""
    headings = RE_HEADING.findall((root / "changelog.txt").read_text(encoding="utf-8"))
    released = [h for h in headings if h != "Unreleased"]
    if not released or not (root / "changelog.txt").read_text(encoding="utf-8").lstrip().startswith(headings[0]):
        raise ValueError("changelog.txt does not begin with `Unreleased` or a version, underlined")
    reasons = [f"the newest heading of changelog.txt is {headings[0]}"] if headings[0] != "Unreleased" else []
    macros = dict(re.findall(r"^#define (MAJOR|MINOR|PATCH) (\d+)\s*$", (root / "addons/main/script_version.hpp").read_text(encoding="utf-8"), re.M))
    named = re.search(r'^name = "[^"]*\bv(\d+(?:\.\d+)*)"', (root / "mod.cpp").read_text(encoding="utf-8"), re.M)
    if set(macros) != {"MAJOR", "MINOR", "PATCH"} or not named:
        raise ValueError("no version in addons/main/script_version.hpp or mod.cpp")
    for where, version in (("addons/main/script_version.hpp", ".".join(macros[k] for k in ("MAJOR", "MINOR", "PATCH"))), ("mod.cpp", named[1])):
        if _version(version) != _version(released[0]):
            reasons.append(f"{where} says {version} and the newest version in changelog.txt is {released[0]}")
    return reasons


def mod_sources(root: Path) -> dict[str, str]:
    return {path.relative_to(root).as_posix(): without_comments(path.read_text(encoding="utf-8"))
            for path in sorted((root / "addons").rglob("*")) if path.suffix in CODE}


def registered_dev_features(root: Path = REPO_ROOT) -> list[str]:
    """The settings the mod registers in the dev section, by name."""
    found = []
    for source in mod_sources(root).values():
        sections = set(re.findall(rf'(\w+)\s*=\s*\[\s*"{DEV_SECTION}"', source))
        for block in source.split("CBA_fnc_addSetting")[:-1]:
            # One registration: its array begins with the name and the kind of control, and the category stands behind the
            # label. The last such beginning before the call is this setting's.
            names = list(re.finditer(r'\[\s*"(\w+)"\s*,\s*"(?:CHECKBOX|LIST|SLIDER|COLOR|EDITBOX|TIME)"', block))
            if not names:
                raise ValueError("a call of CBA_fnc_addSetting whose setting cannot be read")
            rest = block[names[-1].end():]
            words = set(re.findall(r"\b_\w+\b", re.sub(r'"(?:[^"]|"")*"', '""', rest)))
            if words & sections or f'"{DEV_SECTION}"' in rest:
                found.append(names[-1][1])
    return sorted(found)


def dev_feature_problems(root: Path = REPO_ROOT) -> list[str]:
    """What is left of dev features in a release state. Nothing between releases."""
    if not release_state(root):
        return []
    problems = [f"the dev feature {name} is still registered" for name in registered_dev_features(root)]
    for path, source in mod_sources(root).items():
        for name in sorted(set(re.findall(r"\bbcombat_dev_\w+", source))):
            problems.append(f"{path} still names {name}")
    return problems


def action_record_problems(root: Path = REPO_ROOT) -> list[str]:
    """The records are a benchmark's to switch on: 0 at load, one writer behind one event, and no caller in the mod."""
    home = "addons/main/lib/action.sqf"
    allowed = {  # pattern of every use that could raise the level -> the uses there are, as (file, text)
        r"\bbcombat_action_record\s*=(?!=)\s*[^;]*;": [(home, "bcombat_action_record=0;"), (home, "bcombat_action_record=_level;")],
        r"""["']bcombat_action_record["']""": [],
        r"\bbcombat_fnc_action_set\b(?:\s*=\s*\{)?": [("addons/main/XEH_postInit.sqf", "bcombat_fnc_action_set"), (home, "bcombat_fnc_action_set={")],
        r"""["']bcombat_actionRecord["'][^;]*;""": [("addons/main/XEH_postInit.sqf",
                                                    '"bcombat_actionRecord",{_thiscallbcombat_fnc_action_set}]callCBA_fnc_addEventHandler;')],
    }
    sources = mod_sources(root)
    problems = []
    for pattern, expected in allowed.items():
        found = [(path, re.sub(r"\s", "", text)) for path, source in sources.items() for text in re.findall(pattern, source, re.I)]
        for use in sorted(set(found + expected)):
            if found.count(use) != expected.count(use):
                problems.append(f"action records: {use[0]} has `{use[1]}` {found.count(use)} times, expected {expected.count(use)}. The level is 0 at "
                                "load and only a benchmark raises it")
    return problems


def problems(root: Path = REPO_ROOT) -> list[str]:
    return dev_feature_problems(root) + action_record_problems(root)


def main() -> int:
    found, reasons = problems(), release_state()
    state = f"release state ({'; '.join(reasons)})" if reasons else "between releases"
    for problem in found:
        print(f"[release-guard] FAIL: {problem}", file=sys.stderr)
    if reasons and found:
        print(f"[release-guard] This is a {state}. Before a release every dev feature becomes the mod's behaviour, a normal setting or an experimental one, or goes. "
              "After a release changelog.txt begins with `Unreleased` again.", file=sys.stderr)
    if not found:
        features = ", ".join(registered_dev_features()) or "none"
        print(f"[release-guard] OK: {state}. Dev features: {features}.")
    return 1 if found else 0


if __name__ == "__main__":
    raise SystemExit(main())
