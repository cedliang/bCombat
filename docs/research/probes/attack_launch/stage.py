"""Make one disposable mission checkout. Never run the recovered cleanup script."""
from pathlib import Path
import argparse
import hashlib
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
RUNNER = "80981489783ef70dcf991b51c2dc90b2c79fa459"
RELEASE = "9ad144b48a22e056dc0c54e07a79a71dbecd2601"
CANDIDATE = "23b407c0533b89c8ca6e15c3facfe11c5a8486ce"
MISSION = Path("tools/test_harness/bcombat_test.VR")
PLAIN = "59f7121636955ee1b71c3f810f40da0ac328fb21358cd77d15ae1dfceef16c5d"
FULL = "d92979bd3eb888d15a3c1d28844f876136a1481291d67a38a4e2e1aa159f6587"


def once(text, old, new):
    if text.count(old) != 1:
        raise ValueError(f"Expected exactly one {old!r}")
    return text.replace(old, new)


def original_observer(light):
    """Recover full_attack.sqf without storing a second copy of the same scene."""
    full = once(light, 'private _savedLogSize = bcombat_owner_log_size;\nbcombat_owner_log_size = 150;',
                r'call compile preprocessFileLineNumbers "bench\attack_watch.sqf";')
    full = once(full, '\n\n    {\n        _x params ["_u","_e","","","_i"];\n',
                '\n    call AIX_begin;\n    {\n        _x params ["_u","_e","","","_i"];\n'
                '        if (!_advance) then {[_u,_name + "/" + str _i] call AIX_watch};')
    full = once(full, '_x set [0,_u];\n', '_x set [0,_u];\n'
                '                        if (isNil {_u getVariable "AIX_key"}) then {[_u,_name + "/" + str _i] call AIX_watch};')
    full = once(full, 'time - _start >= _window\n    };\n\n',
                'time - _start >= _window || {(_pending isEqualTo [] || {time - _start > 29}) && '
                '{time - _last >= 1} && {AIX_units findIf {!isNil {_x getVariable "AIX_spot"}} < 0}}\n'
                '    };\n    call AIX_end;\n')
    full = once(full, '        {diag_log format ["[PLAIN] %1",[_id,_x]]} forEach _events;\n', '')
    full = once(full, '\nbcombat_owner_log_size = _savedLogSize;\n', '')
    if hashlib.sha256(full.encode()).hexdigest() != "9ca0eb394e6f5b25d73cbfae1d241fa24ddf2220b701de94d0017da7680ea8e7":
        raise ValueError("full_attack.sqf did not reproduce")
    return full


def buffered(source, bench, kind):
    observer = (HERE / "observe.sqf").read_text()
    if kind == "shallow":
        observer = once(observer, "[-90,90]", "[-30,30]")
        observer = once(observer, '["steady","still"]', '["shallow","still"]')
    (bench / "observe.sqf").write_text(observer)
    source = once(source, "    private _pending = +_cases;",
                  f'    AL_mode = "{kind}";\n'
                  '    call compile preprocessFileLineNumbers "bench\\observe.sqf";\n'
                  '    private _pending = +_cases;')
    source = once(source, "                    private _actors = units group _u select {",
                  "                    { [_x, _i] call AL_history; } forEach units group _u;\n"
                  "                    private _actors = units group _u select {")
    if kind in ("steady", "still", "shallow"):
        start = source.index("                    private _actors = units group _u select {")
        end = source.index("                    if (_actors isEqualTo [])", start)
        source = (source[:start] +
                  "                    private _actors = units group _u select { [_x] call AL_ready };\n" +
                  source[end:])
        source = once(source, "_p = getPosATL _u vectorAdd _delta;",
                      "_p = getPosATL _u vectorAdd ([_u,_i] call AL_offset);")
        source = once(source, 'private _meta = createHashMap', '_trig = "request";\n'
                      '                    private _meta = createHashMap')
    if kind in ("native", "steady", "still", "shallow"):
        source = once(source, "bcombat_allow_direct_hop = true;", "bcombat_allow_direct_hop = false;")
    if kind == "trace":
        from instrument import install
        install(bench, ROOT, RELEASE, CANDIDATE)
        source = once(source, "    private _pending = +_cases;",
                      '    call compile preprocessFileLineNumbers "bench\\trace.sqf";\n'
                      '    private _pending = +_cases;')
    submit = '[_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,[_cover,_e,_trig]] call bcombat_fnc_task_set'
    source = once(source, f"!({submit})", f'''[_u,_i,_p,_start] call AL_offer;
                    private _accepted = {submit};
                    AL_rows pushBack [_i, "admission", time, diag_frameNo, [_accepted, netId _u]];
                    if (_accepted) then {{
                        AL_subjects pushBack [_i,_u,_p,units group _e,time];
                    }} else {{
                        _u setVariable ["AL_site", nil];
                    }};
                    !_accepted''')
    return once(source, "    [_name] call BCB_endIsolationCheck;", "    call AL_finish;\n"
                "    [_name] call BCB_endIsolationCheck;")


def wire(mission, kind):
    if kind == "stock":
        return
    reg = mission / "initServer.sqf"
    bench = mission / "bench"
    attack = bench / "bench_attack.sqf"
    light = (HERE / "light.sqf").read_text()
    source = original_observer(light) if kind == "full" else light
    if kind not in ("plain", "full"):
        source = buffered(source, bench, kind)
    # Reproduce the dormant wiring too. The same checkout can run the live benchmark.
    reg.write_text(once(reg.read_text(), 'private _bench = [',
                        'private _bench = [\n\t["bench_attack_check", "bench\\bench_attack_check.sqf"],'))
    live = once(attack.read_text(), 'call BCB_beginIsolationCheck;', r'''call BCB_beginIsolationCheck;
    call compile preprocessFileLineNumbers "bench\attack_watch.sqf";
    call AIX_begin;''')
    live = once(live, '_w pushBack _u;', '''[_u,format ["%1/%2",_t,_forEachIndex]] call AIX_watch;
            _w pushBack _u;''')
    attack.write_text(once(live, 'BCB_traceStop = true;', 'BCB_traceStop = true;\n    call AIX_end;'))
    (bench / "attack_watch.sqf").write_bytes((HERE / "attack_watch.sqf").read_bytes())
    (bench / "bench_attack_check.sqf").write_text(source)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("kind", choices=["plain", "full", "stock", "buffer", "native",
                                    "steady", "shallow", "still", "trace"])
    ap.add_argument("out", type=Path, help="new directory for the disposable checkout")
    args = ap.parse_args()
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=False)

    def git(*args):
        subprocess.run(["git", *args], cwd=out, check=True)

    # A private repository with no push remote, sharing no checkout or local edits.
    git("init", "-q")
    git("fetch", "-q", "--no-tags", str(ROOT), RUNNER, RELEASE, CANDIDATE)
    git("switch", "-q", "--detach", RUNNER)
    git("restore", "--source", CANDIDATE, "--worktree", "--", str(MISSION))
    wire(out / MISSION, args.kind)
    git("diff", "--exit-code", RUNNER, "--", "addons", "tools/run_tests.py", "tools/test_harness/server.cfg")
    sys.path.insert(0, str(out / "tools"))
    from benchmark_analysis.manifest import tree_digest
    digest = tree_digest(out / MISSION)
    print(args.kind, digest, out)
    expected = {"plain": PLAIN, "full": FULL}.get(args.kind)
    if expected and expected != digest:
        raise ValueError(f"Mission differs from the recovered fixture {expected}")


if __name__ == "__main__":
    main()
