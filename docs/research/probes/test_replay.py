"""Offline regression checks for the versioned research runner."""
import os
import unittest
from unittest.mock import patch

from records import verify_engine
from run import start_read_only


NATIVE = """Arma 3 Console version 2.22.154089 x64 : port 2302
12:00:00 [BCR CONFIG] ["Arma 3","Arma3",222,154089,"Stable",false,"Linux","x64","unknown"] | - | [] |\x20
"""
LOADED = NATIVE.replace("false", "true").replace(
    "- | [] | ", r"x\bcombat\addons\main\fsm\danger.fsm | [3,20,0,261124] | 1.25"
)


class Replay(unittest.TestCase):
    @patch.dict(os.environ, {"BCOMBAT_RESEARCH_ENGINE": "2.22.154089"})
    def test_paired_headers(self):
        verify_engine(NATIVE, loaded=False)
        verify_engine(LOADED, loaded=True)
        verify_engine(NATIVE.splitlines()[0])
        for wrong in (NATIVE, LOADED + LOADED, LOADED.replace("222,", "224,"),
                      LOADED.replace("2.22.", "2.24."), LOADED.replace("Stable", "Other"),
                      LOADED.replace("261124", "261125"), LOADED.replace("1.25", "1.26"),
                      LOADED.replace("danger.fsm", "other.fsm"), LOADED.splitlines()[0]):
            with self.subTest(wrong=wrong), self.assertRaises(ValueError):
                verify_engine(wrong, loaded=True)

    @patch.dict(os.environ, {"BCOMBAT_RESEARCH_ENGINE": "2.98.987654"})
    def test_synthetic_alternate_build(self):
        with self.assertRaises(ValueError):
            verify_engine(NATIVE, loaded=False)
        alternate = NATIVE.replace("2.22.", "2.98.").replace("222,", "298,").replace("154089", "987654")
        verify_engine(alternate, loaded=False)
        with self.assertRaises(ValueError):
            verify_engine(alternate + NATIVE.splitlines()[0], loaded=False)

    @patch("run.subprocess.Popen")
    def test_named_volume(self, launch):
        args = ["docker", "run", "-v", "other:/arma3/server", "image"]
        start_read_only(args, volume="other")
        launch.assert_called_once_with(["docker", "run", "--pull=never", "--network=none",
                                        "-v", "other:/arma3/server:ro", "image"])
        with self.assertRaises(ValueError):
            start_read_only(args, volume="missing")
        launch.assert_called_once()


if __name__ == "__main__":
    unittest.main()
