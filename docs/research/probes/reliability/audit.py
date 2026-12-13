"""Extra readings in a disposable benchmark PBO, always separate from stock A/A."""
from contextlib import contextmanager
from hashlib import sha256
import json
from pathlib import Path
from unittest.mock import patch


def add_readings(src, digest, points):
    original = Path(src).read_bytes()
    if sha256(original).hexdigest() != digest:
        raise ValueError(f"Unexpected source {src}")
    body = original.decode()
    inserts = []
    for anchor, addition in points:
        if body.count(anchor) != 1:
            raise ValueError(f"Missing unique anchor {anchor}")
        inserts.append(addition)
        body = body.replace(anchor, addition + anchor)
    check = body
    for addition in inserts:
        check = check.replace(addition, "")
    if check.encode() != original:
        raise ValueError("not an insertion-only patch")
    return body.encode()


def observed_files(folder):
    report = (Path(__file__).parent / "readings.sqf").read_text()
    header, start, sample, finish, observer = report.split("// ----\n")
    bench = "bench/bench_evasive_cover.sqf"
    helpers = "bench/helpers.sqf"
    return {
        bench: add_readings(folder / bench, "901c45ffada1c7af2d20bf5e02726cb4b70ed7cf9ebca1bf49e97589f68d6981", [
            ("\tif (_live) then { call BCB_beginIsolationCheck; };", header),
            ("\tprivate _stats = _cases apply", start),
            ("\t\t\tprivate _st = _stats select _forEachIndex;", sample),
            ("\t\t[_name, _forEachIndex, _pairs] call BCB_emit;", finish),
        ]),
        helpers: add_readings(folder / helpers, "2d4935448d1b240bfb645b529bf0e9ba1dce1a1b426db0ec57168f50b6645c3f", [
            ('\tif (_trial >= 0 && { _sourceTrial >= 0 }', observer),
        ]),
    }


@contextmanager
def audit(harness, use_defaults):
    pack = harness.pack_pbo

    def observe(src_dir, dst_pbo, *, overrides=None, **kwargs):
        injected = dict(overrides or {})
        if "bench_manifest.sqf" in injected:
            manifest = json.loads(injected["bench_manifest.sqf"])
            valid = {"live_duel_40m", "ordered_move_past_shelter_pass"}
            if not all(b == "bench_evasive_cover" and s in valid for b, s in manifest):
                raise ValueError("Audit requires only the selected evasive-cover scenarios")
            injected.update(observed_files(Path(src_dir)))
            if use_defaults:
                injected["cba_settings.sqf"] = b""
        return pack(src_dir, dst_pbo, overrides=injected, **kwargs)

    with patch.object(harness, "pack_pbo", observe):
        yield


@contextmanager
def leg(harness):
    """Inspect one subject's live classifier inputs, keep every stock assertion."""
    script = (Path(__file__).parent / "leg.sqf").read_text()
    start, finish, flush = script.split("// ----\n")
    pack = harness.pack_pbo

    def observe(src_dir, dst_pbo, *, overrides=None, **kwargs):
        injected = dict(overrides or {})
        if injected.get("test_manifest.sqf") != harness.render_test_manifest(["test_attack_cover"]):
            raise ValueError("The leg observer needs the isolated attack-cover test")
        name = "tests/test_attack_cover.sqf"
        injected[name] = add_readings(Path(src_dir) / name,
            "2bb94488f62520b1984cda673a5dfed98821a376ec48fa22e8cc14b3fee75d53", [
                ('_k1 setVariable ["bcombat_owner_log", []];', start),
                ('if !(_k1Done && { _k1Arrived }) then', finish),
                ('{ [_x] call bcombat_fnc_task_clear; } forEach (units _kGrp + units _hGrp);', flush),
            ])
        return pack(src_dir, dst_pbo, overrides=injected, **kwargs)

    with patch.object(harness, "pack_pbo", observe):
        yield
