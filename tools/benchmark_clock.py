"""Inject and read a server clock in an opt-in benchmark mission copy."""

import json
import math
from pathlib import Path

HERE = Path(__file__).resolve().parent
MISSION = HERE / "test_harness" / "bcombat_test.VR"
CLOCK = HERE / "benchmark_clock"
CHANGES = ("delay", "period", "timeout", "delta")
FIELDS = ("benchmark", "scenario", "mission_s", "real_s", "frames", "median_ms",
          "p95_ms", "max_ms", "lost", "lag_s")


def overlay(scale: int, client: bool, files: dict[str, bytes], *, source: Path = MISSION) -> None:
    """Layer the observer over existing overrides, reading frozen inputs where supplied."""
    def edit(path, marker, replacement):
        data = files[path] if path in files else (source / path).read_bytes()
        if data.count(marker.encode()) != 1:
            raise ValueError(f"clock hook changed in {path}: {marker}")
        files[path] = data.replace(marker.encode(), replacement.encode())

    files["clock.sqf"] = (CLOCK / "clock.sqf").read_bytes()
    if scale > 1:
        files["clock_rewrite.sqf"] = (CLOCK / "rewrite.sqf").read_bytes()
    edit("initServer.sqf", "private _hcConnected =",
         f'[{scale},{json.dumps(client)}] call compile preprocessFileLineNumbers "clock.sqf";\n\t'
         'private _hcConnected =')
    edit("initServer.sqf", "call compile preprocessFileLineNumbers _testPath;",
         '''if (BCClock_ready) then {
            call compile preprocessFileLineNumbers _testPath;
            call BCClock_end;
        } else { ["benchmark clock setup"] call BCT_fail };''')
    edit("initServer.sqf", "} forEach _tests;",
         "} forEach _tests;\n\tif (!isNil 'BCClock_finish') then { call BCClock_finish };")
    edit("bench/helpers.sqf", "BCB_scenario = _name;", "[_name] call BCClock_begin; BCB_scenario = _name;")


def parse(lines: list[str]) -> tuple[dict, list[dict], list[str]]:
    """Read the observed runtime census and complete per-scenario step traces."""
    census, measurements, errors = {}, [], []
    expected = finish = None
    for line in lines:
        _, marker, payload = line.partition("[BC_CLOCK] ")
        if not marker:
            continue
        tag, _, data = payload.strip().partition(" ")
        try:
            if tag == "rewrite":
                name, counts, before, after = json.loads(data)
                if (name in census or not name.startswith("bcombat_") or not before or not after
                        or before == after or not any(counts) or any(type(x) is not int or x < 0 for x in counts)):
                    raise ValueError
                census[name] = dict(zip(CHANGES, counts, strict=True), before=before, after=after)
            elif tag == "census":
                total, changed = json.loads(data)
                if expected is not None or not 0 < changed <= total:
                    raise ValueError
                expected = changed
            elif tag == "scenario":
                values = json.loads(data)
                if (len(values) not in (9, 10) or not all(isinstance(x, str) and x for x in values[:2])
                        or not all(math.isfinite(x) for x in values[2:])
                        or not min(values[2:5]) > 0 or not 0 <= values[5] <= values[6] <= values[7]
                        or not 0 <= values[8] <= values[4]):
                    raise ValueError
                if len(values) == 9:
                    values.append(None)
                measurements.append(dict(zip(FIELDS, values, strict=True)))
            elif tag == "finish":
                if finish is not None:
                    raise ValueError
                finish = json.loads(data)
            else:
                errors.append(payload.strip())
        except (AttributeError, TypeError, ValueError, IndexError):
            errors.append(f"malformed clock record {tag}: {data[:200]}")
    if finish not in ([1, True], [1, False], [2, True], [2, False]):
        errors.append("missing or invalid clock teardown")
    else:
        scale, client = finish
        if (scale == 2) != bool(expected) or (expected or 0) != len(census):
            errors.append("incomplete compensation census")
        if any((row["lag_s"] is not None) != client for row in measurements):
            errors.append("client lag coverage differs from client request")
    if not measurements:
        errors.append("no benchmark clock measurements")
    return census, measurements, errors
