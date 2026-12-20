"""Shared reader for the attack-authority probe logs. Rejects failed or incomplete missions."""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT / "tools"))
from run_tests import parse_rpt_log  # noqa: E402

ENGINE = "2.22.154089"
ATTACK = {"ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"}

# Field order of AA_state in aa_common.sqf.
STATE = ["cmd", "atk", "asg", "dest", "mode", "pos", "speed", "stance", "beh", "ucm", "shots", "hitsOut",
         "hitsIn", "supp", "know", "fl", "alive", "ustate", "bsupp", "holds"]


class Mission:
    def __init__(self, path):
        self.path = Path(path)
        text = self.path.read_text(errors="replace")
        lines = text.splitlines()
        verdict = parse_rpt_log(lines)
        if not (verdict.suite_started and verdict.is_success() and verdict.passed == ["test_probe"]
                and not verdict.skipped and not verdict.script_errors):
            raise ValueError(f"{path}: invalid mission {verdict}")
        banners = set(re.findall(r"Arma 3 Console version (\S+) x64\b", text))
        if banners != {ENGINE}:
            raise ValueError(f"{path}: engine {banners}")
        self.meta = json.loads(lines[0])
        self.mode, self.case, self.window, self.cycle, self.hc = self.meta["params"]
        self.rows = []
        self.unparsed = []
        for line in lines:
            if "[BCR] " in line:
                raw = line.split("[BCR] ", 1)[1]
                try:
                    self.rows.append(json.loads(raw))
                except json.JSONDecodeError:
                    # The shared bootstrap prints settings with str, which is not always JSON.
                    if not raw.startswith('["setup"'):
                        raise
                    self.unparsed.append(raw)
        cfg = re.findall(r"\[BCR CONFIG\] (.*)", text)
        self.config = cfg[0] if cfg else ""
        loaded = self.loaded = self.mode != "native"
        if loaded != ("bcombat" in self.config.lower()):
            raise ValueError(f"{path}: addon state does not match arm: {self.config}")
        # The lease build's own releases (decision-log "attack released") count as the pulses the mission-side arms
        # log, so one reader covers both: why = the release's reason, the command before = ATTACK, after = surfaced.
        why = {"cover travel": "travel", "hold": "hold"}
        for r in list(self.rows):
            if r[0] == "o" and r[3][0] == "attack" and r[3][1] == "released":
                self.rows.append(["p", r[1], r[2], why.get(r[3][3], r[3][3]), "ATTACK", r[3][2], "build"])
        self.samples = {}
        for r in self.rows:
            if r[0] == "s":
                _, t, site, idx, st = r
                self.samples.setdefault((site, idx), []).append((t, dict(zip(STATE, st))))

    def kind(self, name):
        if not hasattr(self, "_kinds"):
            self._kinds = {}
            for r in self.rows:
                self._kinds.setdefault(r[0], []).append(r)
        return self._kinds.get(name, [])


def load(paths):
    out = []
    for p in paths:
        p = Path(p)
        if p.is_dir():
            out.extend(load(sorted(p.glob("*.rpt"))))
        else:
            out.append(Mission(p))
    return out


def runs(seq):
    """Run-length encode (t, value) pairs into [value, start, end]."""
    out = []
    for t, v in seq:
        if out and out[-1][0] == v:
            out[-1][2] = t
        else:
            out.append([v, t, t])
    return out


def dist(a, b):
    return ((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2) ** 0.5
