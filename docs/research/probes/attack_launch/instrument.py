"""Insert observations into copies of the two frozen SQF paths in a test mission."""
from pathlib import Path
import subprocess


def install(bench, checkout, release, candidate):
    # Preserve each arm's exact order of operations. Both sources travel in one PBO.
    for name, sha in (("release", release), ("candidate", candidate)):
        def source(module, start, stop):
            data = subprocess.check_output(
                ["git", "show", f"{sha}:addons/main/lib/{module}.sqf"], cwd=checkout, text=True)
            return data[data.index(start):data.index(stop, data.index(start))]

        task = source("task", "bcombat_fnc_cover_travel = {", "// Throws a frag or smoke")
        hop = source("hop", "bcombat_fnc_hop_start = {", "bcombat_fnc_hop_tick = {")
        lines = (task + hop).splitlines(keepends=True)
        points = {
            "call bcombat_fnc_cover_claim_move;": ("claim", "[]"),
            '["TARGET", "AUTOTARGET"], _speedCap < 0, 20] call bcombat_fnc_save_ai_state;': ("overrides", "[]"),
            "_unit doWatch objNull;": ("clearWatch", "[]"),
            "_unit doWatch (_pos vectorAdd [0, 0, 1.5]);": ("watch", "[]"),
            "_unit moveTo _pos;": ("issue", "[_observation select 0]"),
            "_unit doMove _pos;": ("doMove", "[]"),
            '[_unit, "move", ["MOVE", _pos]] call bcombat_fnc_owner_note_issued;': ("noted", "[]"),
            "_unit forceSpeed 20;": ("speed", "[]"),
            "private _plan = [_unit, _pos] call bcombat_fnc_hop_probe;": ("probe", '[_plan get "why"]'),
            "private _plan = [_unit, _pos] call bcombat_fnc_hop_launch_probe;": ("opening", '[_plan get "why"]'),
            "call bcombat_fnc_hop_start;": ("hopReturn", '[_kind, _hop get "result"]'),
            "call bcombat_fnc_hop_steer;": ("stride", '[_hop get "dist"]'),
            'call bcombat_fnc_cover_field, _moveReason] call bcombat_fnc_owner_log;': ("moveLog", "[]"),
            "_travelUntil = time +": ("deadline", "[_travelUntil]"),
            "_leg = [time, time,": ("clock", "[+_leg, _travelUntil]"),
            "private _progT = time;": ("progress", "[_progT, _issuedAt, _travelUntil]"),
        }
        output = []
        hits = set()
        for line in lines:
            witnesses = [(s, *v) for s, v in points.items() if s in line and not line.lstrip().startswith("//")]
            if not witnesses:
                output.append(line)
                continue
            (token, tag, extra), = witnesses
            hits.add(token)
            if tag == "issue" and line.startswith("\t\t\t"):
                tag, extra = "reissue", "[_reasserts, _action, _progT]"
            stmt = f' [_unit,"{tag}",{extra}] call AL_mark;'
            if tag == "speed":
                output.append(line.replace(token, token + stmt))
            else:
                output.append(line.rstrip("\n") + stmt + "\n")
        if set(points) != hits:
            raise ValueError(set(points) - hits)
        (bench / f"trace_{name}.sqf").write_text("".join(output))
    (bench / "trace.sqf").write_bytes(Path(__file__).with_name("trace.sqf").read_bytes())
