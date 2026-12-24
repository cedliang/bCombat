#!/usr/bin/env python3
"""Tests of tools/release_guard.py on copies of this repository's own files: python3 tools/test_release_guard.py"""

from __future__ import annotations

import re
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import release_guard as guard  # noqa: E402

DEV = '''
private _catDev = ["bCombat Dev", "Dev Features"];
[
	"%s",
	"CHECKBOX",
	["Dev: Probe", "Work, in progress. ""Off"" by default."],
	_catDev,
	false,
	1
] call CBA_fnc_addSetting;
'''


class GuardTest(unittest.TestCase):
    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        shutil.copytree(guard.REPO_ROOT / "addons", self.root / "addons")
        for name in ("changelog.txt", "mod.cpp"):
            shutil.copy(guard.REPO_ROOT / name, self.root / name)
        # A known start, whatever this checkout holds: version 9.8, released, no dev feature.
        self.edit("changelog.txt", r"\A.*?(?=^v\d)", "", flags=re.S | re.M)
        self.edit("changelog.txt", r"\Av[\d.]+", "v9.8")
        for name, number in (("MAJOR", 9), ("MINOR", 8), ("PATCH", 0)):
            self.edit("addons/main/script_version.hpp", rf"(?m)^#define {name} \d+", f"#define {name} {number}")
        self.edit("mod.cpp", r'(?m)^(name = ".*v)[\d.]+"', r'\g<1>9.8"')
        for path in (self.root / "addons").rglob("*"):
            if path.suffix in guard.CODE:
                source = path.read_text(encoding="utf-8")
                source = re.sub(r'\[\s*"bcombat_dev_\w+",(?:(?!CBA_fnc_addSetting).)*CBA_fnc_addSetting;', "", source, flags=re.S)
                path.write_text(re.sub(r"\bbcombat_dev_\w+", "false", source), encoding="utf-8")

    def edit(self, name: str, pattern: str, text: str, flags: int = 0) -> None:
        path = self.root / name
        changed, count = re.subn(pattern, text, path.read_text(encoding="utf-8"), count=1, flags=flags)
        self.assertEqual(count, 1, (name, pattern))
        path.write_text(changed, encoding="utf-8")

    def append(self, name: str, text: str) -> None:
        with (self.root / name).open("a", encoding="utf-8") as stream:
            stream.write(text)

    def unreleased(self) -> None:
        self.edit("changelog.txt", r"\A", "Unreleased\n----------\n\n* Something.\n\n")

    def test_this_repository(self) -> None:
        self.assertEqual(guard.problems(), [])
        # The section is read from the settings file: every switch of the name is found in it, and nothing else is.
        # bcombat_dev_mode is the overlay for developers and only has the prefix.
        config = (guard.REPO_ROOT / "addons/main/config.sqf").read_text(encoding="utf-8")
        self.assertEqual(guard.registered_dev_features(), sorted(set(re.findall(r'^\t"(bcombat_dev_\w+)",$', config, re.M)) - {"bcombat_dev_mode"}))

    def test_release_without_dev_features_passes(self) -> None:
        self.assertEqual(guard.release_state(self.root), ["the newest heading of changelog.txt is v9.8"])
        self.assertEqual(guard.problems(self.root), [])

    def test_dev_feature_between_releases_passes_and_in_a_release_fails(self) -> None:
        self.append("addons/main/config.sqf", DEV % "bcombat_dev_probe")
        self.assertEqual(guard.registered_dev_features(self.root), ["bcombat_dev_probe"])
        self.assertIn("the dev feature bcombat_dev_probe is still registered", guard.problems(self.root)[0])
        self.unreleased()
        self.assertEqual(guard.release_state(self.root), [])
        self.assertEqual(guard.problems(self.root), [])

    def test_the_section_counts_and_not_the_name(self) -> None:
        self.append("addons/main/config.sqf", DEV % "bcombat_hidden_probe")
        self.assertEqual(guard.registered_dev_features(self.root), ["bcombat_hidden_probe"])
        self.assertEqual(len(guard.problems(self.root)), 1)

    def test_a_section_written_in_place_or_in_another_file(self) -> None:
        self.append("addons/main/lib/debug.sqf", '\n["bcombat_a", "SLIDER", ["A", "a"], ["bCombat Dev", "x"], [0, 1, 0, 1], 1] call CBA_fnc_addSetting;\n')
        self.assertEqual(guard.registered_dev_features(self.root), ["bcombat_a"])

    def test_a_leftover_read_fails_and_a_comment_does_not(self) -> None:
        self.append("addons/main/lib/hop.sqf", "\n// bcombat_dev_probe is gone.\n/* bcombat_dev_probe */\n")
        self.assertEqual(guard.problems(self.root), [])
        self.append("addons/main/lib/hop.sqf", "\nif (bcombat_dev_probe) then {};\n")
        self.assertIn("addons/main/lib/hop.sqf still names bcombat_dev_probe", guard.problems(self.root)[0])

    def test_half_a_release_is_a_release(self) -> None:
        self.append("addons/main/config.sqf", DEV % "bcombat_dev_probe")
        self.unreleased()
        self.edit("addons/main/script_version.hpp", "MINOR 8", "MINOR 9")
        self.assertEqual(guard.release_state(self.root), ["addons/main/script_version.hpp says 9.9.0 and the newest version in changelog.txt is v9.8"])
        self.assertTrue(guard.problems(self.root))
        self.edit("addons/main/script_version.hpp", "MINOR 9", "MINOR 8")
        self.edit("mod.cpp", r"v9\.8", "v9.9")
        self.assertTrue(guard.problems(self.root))

    def test_an_unreadable_state_is_an_error(self) -> None:
        self.edit("changelog.txt", r"\A", "Next version\n------------\n\n")
        with self.assertRaisesRegex(ValueError, "does not begin with"):
            guard.problems(self.root)

    def test_action_records_stay_off(self) -> None:
        self.unreleased()
        for name, text in (("lib/task.sqf", "\nbcombat_action_record = 1;\n"), ("lib/task.sqf", '\nmissionNamespace setVariable ["bcombat_action_record", 1];\n'),
                           ("XEH_postInit.sqf", '\n["bcombat_actionRecord", [1, "x"]] call CBA_fnc_globalEvent;\n'),
                           ("lib/unit.sqf", '\n[1, "x"] call bcombat_fnc_action_set;\n')):
            path = self.root / "addons/main" / name
            before = path.read_text(encoding="utf-8")
            self.append(f"addons/main/{name}", text)
            self.assertIn(f"addons/main/{name}", " ".join(guard.problems(self.root)), text)
            path.write_text(before, encoding="utf-8")
        self.assertEqual(guard.problems(self.root), [])
        self.edit("addons/main/lib/action.sqf", r"(?m)^bcombat_action_record = 0;", "bcombat_action_record = 1;")
        self.assertEqual(len(guard.problems(self.root)), 2)


if __name__ == "__main__":
    unittest.main()
