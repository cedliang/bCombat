"""Use the participation observer on a fixed release. No registry or addon edits."""
import argparse
from functools import partial
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from types import SimpleNamespace
from unittest.mock import patch
import uuid

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "cover_participation"))
from study import digest, harness, overlays, save, start_read_only
from checks import require, validate_panel
from panels import CONCRETE, HESCO, lane
from overlay import once
from records import expected_engine, verify_engine

BASE = "3eaebabf35f6451e9c6952ce1af2e0ab9770319b"


def layout(rotation, sides=False):
    edge = (2.83, -6.35)
    inner = (1.8, -6.35)
    actors = [
        lane("edge", CONCRETE, edge, mode="free"),
        lane("blind", CONCRETE, inner, mode="free"),
        lane("blue", "Land_Stone_8m_F", (6, -2.65), mode="waitFire"),
        lane("report", CONCRETE, inner, mode="blue"),
        lane("shutter", CONCRETE, edge, action="hidden" if rotation % 4 in (2, 3) else ""),
        lane("turn", CONCRETE, edge, mode="free"),
        lane("opposed", CONCRETE, edge, mode="free"),
        lane("auto", CONCRETE, edge, mode="free", pose="AUTO"),
        lane("rise", HESCO, (0, -6.8), mode="free", pose="AUTO", wall=(0, 0, -.23)),
    ]
    if sides:
        actors = [lane(label+str(cm), CONCRETE, (sign*cm/100,-6.35))
                  for cm in (270,276,283,291) for sign,label in ((-1,"left"),(1,"right"))]
        actors.append(lane("rightAuto", CONCRETE, edge, pose="AUTO"))
    if rotation % 2 == 0:
        actors.reverse()
    k = (rotation - 1) // 2 % len(actors)
    return actors[k:] + actors[:k]


def inputs(sides=False):
    files = overlays("pressure", False)
    files["lateral.sqf"] = b"".join((HERE / name).read_bytes() for name in ("read.sqf", "observer.sqf", "scene.sqf"))
    scene = files["scene.sqf"].decode()
    scene = once(scene, "if (CP_preplaced) then",
                 'if !(_name in ["blind","rise"]) then')
    if sides:
        # Both sides see through the same open interval before the wall appears.
        scene = once(scene, 'if !(_name in ["blind","rise"]) then', 'if (false) then')
    scene = once(scene, "if (!CP_preplaced) then", "if (isNull _wall) then")
    scene = once(scene, "CP_men append", 'if (_name=="report") then { [_u,_forEachIndex,_base] call PV_witness };\n    CP_men append')
    scene = once(scene, "bcombat_fnc_owner_log = CP_originalOwner;", "bcombat_fnc_halt_try = PV_halt; bcombat_fnc_owner_log = CP_originalOwner;")
    scene = once(scene, "[_t] call CP_changes;", "[_t] call CP_changes; [_t] call PV_clock;")
    files["scene.sqf"] = scene.encode()
    changes = files["opportunities.sqf"].decode()
    old = changes[changes.index('case "oppose"'):changes.index('case "away"')]
    files["opportunities.sqf"] = once(changes, old, '''case "oppose";
            case "lull": { [_phase,_plan select 0,_e,_base] call PV_change };
            ''').encode()
    observer = files["observer.sqf"].decode()
    # Alongside, never inside, the ordinary eligibility and proximity decision.
    marker = 'CP_rows pushBack ["here"'
    observer = once(observer, marker, '''CP_rows pushBack ["search",_cpNo,time-CP_zero,[_cpU,_cpE] call PV_read,
                        [_cpU,_cpBase] call CP_state,!isNil "_pvHalt"];
                ''' + marker)
    marker = 'CP_rows pushBack ["shot"'
    observer = once(observer, marker, '''if (!_east && {_whatKind=="primary"}) then {
            CP_rows pushBack ["issue",_id,time-CP_zero,CP_serial,[_who] call PV_read];
        };
        ''' + marker)
    observer = once(observer, "_this call CP_find", "_this call PV_result")
    files["observer.sqf"] = observer.encode()
    return files


def params(arm, rotation, sides=False):
    return ["detail", "pressure" if arm == "on" else "pressureOff", 68, rotation, False, False, layout(rotation, sides)]


def read(path):
    text = path.read_text()
    lines = text.splitlines()
    meta = json.loads(lines[0])
    v = harness.parse_rpt_log(lines)
    require(not meta["timeout"] and v.suite_started and v.is_success() and v.passed == ["test_probe"]
            and (v.reported_total,v.reported_passed,v.reported_failed,v.reported_skipped)==(1,1,0,0),
            f"verdict {v.failed} {v.script_errors[:2]}")
    verify_engine(text)
    header, = (s.split("[BCR CONFIG] ", 1)[1] for s in lines if "[BCR CONFIG] " in s)
    product, fsm, cba, version = header.split(" | ")
    require(json.loads(product)[:8] == ["Arma 3","Arma3",222,154089,"Stable",True,"Linux","x64"]
            and (fsm,cba,version.strip()) == (r"x\bcombat\addons\main\fsm\danger.fsm","[3,20,0,261124]","1.27.1"),header)
    p = meta["params"]
    require(meta["build"]["revision"] == meta["baseline"] == BASE and meta["engine"] == expected_engine()
            and p == params(meta["arm"], p[3], meta.get("sides",False)), "build or assignment mismatch")
    require(text.count("trial isolation test_probe ") == 1 and
            f"trial isolation test_probe {p[1]} hearing=0 assignedTarget=0 suppressed=0 hit=0" in text, "trial isolation")
    rows = [json.loads(s.split("[BCR] ",1)[1]) for s in lines if "[BCR] " in s]
    require(rows[0][:7] == ["setup",*p[:4],2,False] and
            rows[0][8:] == [True,True,True,["true","true","true","-1","[]"]], "incorrect setup")
    require(rows[1][0] == "roster" and rows[2] == ["settings","VR",True,1,[40,25],True,True,
            False,True,True,True,-1,12,8,4,4,True,3,3,1250,True,.5], f"settings {rows[2]}")
    require(rows[-1] == ["end",p[1],p[3],p[5],len(rows)-4], "record count")
    rows = rows[3:-1]
    validate_panel(meta, rows)
    require([s[1:3] for s in rows if s[0]=="poll"] == [s[1:3] for s in rows if s[0]=="sense"],
            "missing perception records")
    ticks = [s[1:3] for s in rows if s[0]=="poll"]
    require(ticks == [s[1:3] for s in rows if s[0]=="physical"], "missing physical readings")
    require([s[4] for s in rows if s[0]=="shot" and not s[3] and s[5]=="primary"]
            == [s[3] for s in rows if s[0]=="issue"], "missing firing observations")
    moves = [s for s in rows if s[0]=="hidden"]
    require([s[1] for s in moves] == [i for i,v in enumerate(p[-1]) if v[10]=="hidden"]
            and all(28 <= s[2] < 28.4 for s in moves), "wrong hidden displacement")
    for e in rows:
        if e[0]=="offer" and e[3]:
            require(abs(sum(e[3][-1])-e[3][3])<.002, "score disagreement")
    return meta, rows


def clean():
    shared = ["addons", ".hemtt", "tools", "docs/research/probes/cover_participation",
              "docs/research/probes/reachable_cover", "docs/research/probes/server.sqf"]
    require(not harness._git("diff", "--name-only", BASE, "--", *shared)
            and not harness._git("ls-files", "--others", "--exclude-standard", "--", *shared), "runtime or fixture drift")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("--arms", choices=["both", "on", "off"], default="both")
    parser.add_argument("--start", type=int, default=1)
    parser.add_argument("--repeat", type=int, default=1)
    parser.add_argument("-j", "--jobs", type=int, choices=range(1, 6), default=1)
    parser.add_argument("--sides",action="store_true",help="Stationary shoulder controls, use with --arms off")
    args = parser.parse_args()
    if args.sides and args.arms!="off":
        parser.error("--sides requires --arms off")
    require(1 <= args.start <= args.start+args.repeat-1 <= 99, "invalid rotations")
    args.image, args.volume = harness.DEFAULT_IMAGE, harness.DEFAULT_VOLUME
    args.timeout, args.verbose = 240, False
    clean()
    harness.check_docker_available()
    require(harness.docker_volume_exists(args.volume), "missing seeded game")
    image = subprocess.check_output(["docker", "image", "inspect", args.image, "--format", "{{.Id}}"], text=True).strip()
    files = inputs(args.sides)
    checkout = harness.ab_checkout()
    token = "pv" + uuid.uuid4().hex[:10]
    folder = args.out / token
    print(folder, flush=True)
    (folder / "inputs").mkdir(parents=True)
    for name, data in files.items():
        (folder / "inputs" / name).write_bytes(data)
    proxy = SimpleNamespace(**vars(subprocess))
    proxy.Popen = partial(start_read_only, volume=args.volume)
    with tempfile.TemporaryDirectory(prefix="position-") as tmp:
        work = Path(tmp)
        build = harness._prepare_ab_build("fixed", BASE, work, checkout, no_build=False)
        identity = build.provenance()
        common = dict(sides=args.sides, baseline=BASE, checkout=checkout, build=identity, image=image, volume=args.volume,
                      engine=expected_engine(), cfg=harness.artifacts.file_digest(harness.SERVER_CFG_PATH),
                      source=harness.artifacts.tree_digest(harness.MISSION_SRC_DIR), fixture=digest(files),
                      command=sys.argv, python=sys.version.split()[0])
        plans, tasks = [], []
        for i in range(args.start,args.start+args.repeat):
            for arm in (["on","off"] if i % 2 else ["off","on"]):
                if args.arms not in (arm, "both"):
                    continue
                p = params(arm, i, args.sides)
                mission = {**files, "params.sqf":json.dumps(p).encode()}
                pbo = work / f"{arm}-{i}.pbo"
                harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=mission)
                tasks.append((harness.ShardSpec(len(tasks)+1,["test_probe"],False,0),pbo,None,build.mod_dir))
                plans.append(dict(common,run=f"{token}-{arm}-{i}",arm=arm,params=p,overlays=digest(mission),
                                  mission=harness.artifacts.file_digest(pbo)))
        clean()
        require(inputs(args.sides) == files and harness.ab_checkout() == checkout, "changed during assembly")
        save(folder / "plan.json", plans)
        index = []
        with patch.object(harness, "subprocess", proxy):
            for offset in range(0, len(tasks), args.jobs):
                results = harness.dispatch(args, f"{token}-{offset}", tasks[offset:offset+args.jobs])
                for planned, r in zip(plans[offset:offset+args.jobs], results, strict=True):
                    meta = dict(planned, elapsed=r.elapsed, boot=r.boot_seconds, timeout=r.report.timed_out,
                                worker=r.container_name)
                    path = folder / (meta["run"] + ".rpt")
                    path.write_text(json.dumps(meta)+"\n"+"".join(r.captured_lines))
                    error = ""
                    try:
                        _, rows = read(path)
                        print(meta["run"], len(rows), "records", flush=True)
                    except Exception as exc:
                        error = repr(exc)[:500]
                        print(meta["run"], error, flush=True)
                    index.append([path.name, harness.artifacts.file_digest(path), error])
                save(folder / "index.json", index)
                if any(e for _, _, e in index):
                    break
        require(build.provenance()==identity and len(index)==len(tasks)
                and not any(e for _, _, e in index), "incomplete or invalid batch, records retained")


if __name__ == "__main__":
    main()
