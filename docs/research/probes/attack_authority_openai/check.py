"""Validate raw probe launches and retained fixture inputs before interpretation."""

import json
from pathlib import Path
import sys
from micro import rows
from launch import digest, h, PBO, BASE
from records import verify_engine


def verify(path):
    m, s = rows(path)
    lines = path.read_text().splitlines()
    plan = next(e for e in json.loads((path.parent / "plan.json").read_text()) if e["run"] == path.stem)
    assert all(m[k] == v for k, v in plan.items())
    assert not m["timeout"]
    result = h.parse_rpt_log(lines)
    assert (
        result.is_success()
        and result.suite_started
        and result.passed == ["test_probe"]
        and not result.skipped
    )
    verify_engine("\n".join(lines))
    inputs = {p.name: p.read_bytes() for p in (path.parent / "inputs").iterdir()}
    assert digest(inputs) == m["fixture"]
    inputs["params.sqf"] = json.dumps(m["params"]).encode()
    assert digest(inputs) == m["overlays"]
    mode, case, window, rep, hc = m["params"]
    (cfg,) = [x.split("[BCR CONFIG] ")[1] for x in lines if "[BCR CONFIG] " in x]
    assert json.loads(cfg.split(" | ")[0])[:8] == [
        "Arma 3",
        "Arma3",
        222,
        154089,
        "Stable",
        mode != "native",
        "Linux",
        "x64",
    ]
    if mode == "native":
        assert m["build"] is None and s[0][8:11] == [False] * 3
    else:
        assert m["build"]["pbo_sha256"] == PBO and m["build"]["revision"] == BASE
        assert cfg.strip().endswith("[3,20,0,261124] | 1.28") and s[0][8:11] == [True] * 3
    assert s[0][:7] == ["setup", mode, case, window, rep, 2, hc] and s[1][0] == "roster"
    assert s[-1][:3] == ["end", case, rep]
    if case.startswith(("field_", "trip_")):
        assert s[-1][3] == len(s) - 4 and s[2][0] == "settings"
        assert max(e[1] for e in s if e[0] == "poll") >= window - 0.05
    else:
        if case.startswith("team_"):
            assert len({tuple(e[2:4]) for e in s if e[0] == "team"}) == 88
            assert all(e[15] and not e[16] for e in s if e[0] == "team")
            return m, s
        if case.startswith("screen_"):
            assert len({tuple(e[2:4]) for e in s if e[0] == "screen"}) == 32
            assert all(not e[20] and e[21] for e in s if e[0] == "screen")
            return m, s
        assert len({tuple(e[2:4]) for e in s if e[0] == "sample"}) == 16
        assert all(
            (not e[20] or e[2] == "suppress" and e[4] == "Suppress") and e[21]
            for e in s
            if e[0] == "sample"
        )
    return m, s


if __name__ == "__main__":
    for name in sys.argv[1:]:
        folder = Path(name)
        files = sorted(folder.glob("*.rpt"))
        assert len(files) == len(json.loads((folder / "plan.json").read_text()))
        for f in files:
            verify(f)
        print(folder.name, len(files), "OK")
