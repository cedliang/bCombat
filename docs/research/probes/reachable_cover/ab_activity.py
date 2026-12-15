"""Observe uptake over a single stock scenario. Use a clean 36b9b13 worktree as the first argument."""
import argparse
from collections import Counter
from hashlib import sha256
import json
from pathlib import Path
import subprocess
import sys
from unittest.mock import patch

PIN = "36b9b138b029afb871ebbb580c5497603e789c96"
G = "5a900dbb05c292227be366315ecf7ea16706b2bb6a4ecdc75500b1c93d0e2d69"
OBSERVER = b"""
RC_loggedChoice = bcombat_fnc_cover_choose;
bcombat_fnc_cover_choose = {
    private _rcProbe = [0,0];
    private _result = _this call RC_loggedChoice;
    _result params ["_best","_options","","","_situation"];
    private _added = {
        params ["_o"];
        _o select 0 == "cover" && { (((_o select 2) select 3) getOrDefault ["rcIndex",-100]) >= 0 }
    };
    private _n = { [_x] call _added } count _options;
    diag_log text ("[RCA] " + str [diag_frameNo,time,str (side (_situation get "unit")),
        _situation get "trigger",_situation get "search",_rcProbe,_n,_best select 0,[_best] call _added]);
    _result
};
"""


def measure(folder):
    run, = (folder/"ab").glob("ab1-*")
    records = []
    logs = sorted(run.glob("head-s*.log"))
    for path in logs:
        text = path.read_text()
        if text.count("] SUITE_START")!=1 or text.count("] PASS bench_")!=1:
            raise ValueError("Expected one scenario for attribution")
        sample = text.split("] SUITE_START")[1].split("] PASS bench_")[0]
        probes = [json.loads(s.split("[RCA] ")[1]) for s in sample.splitlines() if "[RCA] " in s]
        if not probes:
            raise ValueError("No observed comparisons")
        for frame,t,side,trigger,status,(expanded,local),offers,kind,win in probes:
            if not (0 <= int(win) <= offers <= local <= expanded <= 1):
                raise ValueError("Invalid comparison counts")
            records.append([path.stem,frame,t,side,trigger,status,expanded,local,offers,kind,int(win)])
    (folder/"activity.json").write_text(json.dumps(records)+"\n")
    print("Uptake",run.name,len(logs),"workers. Counts by side, search, expansion, promotion, offer and selection")
    print(Counter((s[3],s[5],*s[6:9],s[10]) for s in records))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("checkout",type=Path)
    parser.add_argument("out",type=Path)
    parser.add_argument("scenario",choices=["attack_red_damage","advance_normal_damage","positive"])
    parser.add_argument("--repeat",type=int,default=4)
    parser.add_argument("-j",type=int,default=8)
    args = parser.parse_args()
    root = args.checkout.resolve()
    for cmd,expected in ((["rev-parse","HEAD"],PIN),(["status","--porcelain"],"")):
        if subprocess.check_output(["git",*cmd],cwd=root,text=True).strip()!=expected:
            raise ValueError("Use a clean pinned worktree")
    sys.path.insert(0,str(root/"docs/research/probes/reachable_cover"))
    import benchmark
    if benchmark.ROOT!=root:
        raise ValueError("wrong benchmark module")
    before = benchmark.selector(False)
    raw = benchmark.once(before,b'getVariable ["RC_arm","A"]',b'getVariable ["RC_arm","G"]')
    if sha256(raw).hexdigest()!=G:
        raise ValueError("Uninstrumented G differs from the main A/B")
    after = benchmark.once(before,b"_rcState set [1,0];",b"""
        _rcState set [1,0];
        if (!isNil "_rcProbe") then { _rcProbe set [0,1+(_rcProbe select 0)] };
    """)
    after = benchmark.once(after,b"    if (_idx >= 0) then {",b"""
    if (_idx >= 0) then {
        if (!isNil "_rcProbe") then { _rcProbe set [1,1+(_rcProbe select 1)] };
    """)
    out = args.out.resolve()
    if args.scenario=="positive":
        # Reuse exactly the counter-bearing body in one unpooled opt-in course.
        # Each actor's explicit arm here overrides the benchmark default.
        import launch
        body = benchmark.once(after+OBSERVER,b'getVariable ["RC_arm","A"]',b'getVariable ["RC_arm","G"]')
        out.mkdir(parents=True,exist_ok=False)
        (out/"instrumented.sqf").write_bytes(body)
        (out/"activity-command.json").write_text(json.dumps(sys.argv)+"\n")
        cmd = [sys.argv[0],str(out),"course","--light","--arms","A","G","K","I"]
        with patch.object(launch,"selector",return_value=body),patch.object(sys,"argv",cmd):
            launch.main()
        log, = out.glob("*/*.rpt")
        rows = [json.loads(s.split("[RCA] ")[1]) for s in log.read_text().splitlines() if "[RCA] " in s]
        if not any(r[5]==[1,1] and r[6]==1 and r[8] for r in rows):
            raise ValueError("No positive control detected")
        print("Counter control",sha256(body).hexdigest(),Counter((tuple(r[5]),r[6],r[8]) for r in rows))
        return
    cmd = [sys.argv[0],str(out),"--order","forward","--scenario",args.scenario,
           "--repeat",str(args.repeat),"-j",str(args.j)]
    with patch.object(benchmark, "selector",return_value=after+OBSERVER),patch.object(sys,"argv",cmd):
        benchmark.main()
    (out/"activity-command.json").write_text(json.dumps(sys.argv)+"\n")
    measure(out)


if __name__=="__main__":
    main()
