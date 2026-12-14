"""Run isolated cover movement panels through the existing read-only research runner."""
import argparse
from contextlib import contextmanager, ExitStack
from functools import partial
from hashlib import sha256
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from types import SimpleNamespace
from unittest.mock import patch

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import run
from records import read
import formation

BASE = "5354485a49bb023f5f463afc5d61984abb235bfb"
CANDIDATE = "c4c192626997d7969818e45b014b2ad421cff423"
COMPARABLE = {"freshEarlyOn", "freshEarlyOff", "freshOn", "freshOff", "answerOn", "answerOff", "duel", "close", "suddenOn", "suddenOff", "suddenGroupOn", "suddenGroupOff", "suddenGroupChoice", "suddenGroupTurn"}
FIELD = {"advance": "advance_normal_damage", "attack": "attack_red_damage", "lull": "vanilla_180m_damage"}
FIELD.update({key+"Write": name for key, name in FIELD.items()})
FIRST = {"shortOrder", "farOrder", "farKnown"}
PANELS = {
    "excluded": FIRST,
    "native": set("""
        stimulus free orders window delay bend recover sequence sequenceBend avoid avoidBend avoidLate
        terrain release releaseUp posture navigate ready timing pulseLate induced gaps hold boundary
        boundaryBend isolate notice noticeBend lateNotice site wallQuiet
    """.split()),
    "detail": set("""
        task route obstructed real switch switchBend length corners pressure guards roles rolesBend
        light events override range bearing stalled upright lightRoles gaps injury edge resume duel
        duelDamage rescue walk routeFirst routeLive routeGuard race trace attention attentionLive
        signal signalLive revealOn revealOff answerOn answerOff freshOn freshOff freshEarlyOn freshEarlyOff
        freshSignal freshEarlySignal freshEarlySense freshEarlyOrigin freshEarlyRadar contactBreak taskBreak suddenStop contactStop poke pokeAware
        snapTask suddenSnap duelSnap snapHold suddenHold snapRace suddenSnapOff suddenHoldOff
        finishContact finishTask close modes room handoff settle walls wallModes wallEnds duelEnds wallRank duelRank wallMargin duelMargin wallSpan duelSpan wallTrip duelTrip wallChoice wallCourse wallRay duelRay wallTurn turnCourse concreteAngle stoneAngle concreteTiming stoneTiming concreteDepth stoneDepth concreteSpread stoneSpread duelTurn suddenGroupTurn suddenOn suddenOff suddenGroupOn suddenGroupOff suddenGroupChoice suddenSignal suddenOrigin suddenFixed suddenGate suddenMeter freshEarlyRisk
    """.split())
              | FIELD.keys() | (formation.MATRICES.keys() - FIRST),
}


TIMING = {"concreteTiming", "stoneTiming"}
DEPTH = {"concreteDepth", "stoneDepth"}
SPREAD = {"concreteSpread", "stoneSpread"}
SHAPES = TIMING | DEPTH | SPREAD | {"concreteAngle", "stoneAngle"}
EXTENSIONS = TIMING | {"snapTask", "suddenSnap", "duelSnap", "snapHold", "suddenHold", "snapRace",
              "suddenSnapOff", "suddenHoldOff"}


def launch_variant(*, deadline=False, extend=False):
    """Change one condition in the task, with a separate disposable copy per mission."""
    blob = (HERE.parents[3] / "addons/main/lib/task.sqf").read_bytes()
    if sha256(blob).hexdigest() != "f6a2d50f689246d6c7ceb4440ee26cbee1a9f7bbe6d8fadfd53892bd4f3e7015":
        raise ValueError("Unexpected cover task version")
    body = blob.decode().split("bcombat_fnc_task_move_to_cover = ", 1)[1].split("\n};", 1)[0] + "\n};"
    if extend:
        gate = "// The snap: near the cover"
        check = "if (\n\t\t\t\t\t!_done && { !_snapUsed }"
        if body.count(gate) != 1 or body.count(check) != 1 or body.index(gate) >= body.index(check):
            raise ValueError("Unexpected snap gate")
        extension = (HERE / "snap.sqf").read_text()
        return "BCR_alternate = " + body.replace(check, extension+check) + "\n"
    if deadline:
        # Only change the deadline of the observed task on the normal owner poll.
        old = 'private _done = !([_unit] call bcombat_fnc_is_ai_unit)'
        if body.count(old) != 1:
            raise ValueError("Unexpected task deadline check")
        trial = """if ((_unit getVariable ["BCR_expire",[]]) isEqualTo _pos) then {
            _unit setVariable ["BCR_expire", nil];
            (_unit getVariable "BCR_checks") pushBack [time,"expired",_travelUntil];
            _travelUntil = time;
        };
        """
        return "BCR_alternate = " + body.replace(old, trial+old) + "\n"
    old = '_trigger == "incoming fire"'
    new = '(_trigger == "incoming fire" || { _trigger == "hit" && { _unit getVariable ["BCR_launch", false] } })'
    if body.count(old) != 1:
        raise ValueError("Unexpected launch condition")
    return "BCR_alternate = " + body.replace(old, new) + "\n"


def reveal_variant():
    """Separate writes to engine knowledge from the attention commands in the same helper."""
    blob = (HERE.parents[3] / "addons/main/lib/geometry.sqf").read_bytes()
    if sha256(blob).hexdigest() != "aee888b65a882e87609fc2f178fb55cd0b14f8661222dc14bf15d734c6f90e75":
        raise ValueError("Unexpected reveal helper")
    body = blob.decode().split("bcombat_fnc_reveal = ", 1)[1].split("\n};", 1)[0] + "\n};"
    for step, strength in (
        ("reveal [_enemy, 4]", "4"), ("reveal [_enemy, _rv]", "_rv"),
        ("glanceAt _enemy", "-1"), ("glanceAt _p", "-1"), ("doWatch _p", "-2"),
    ):
        statement = "_unit " + step + ";"
        if body.count(statement) != 1:
            raise ValueError("Unexpected reveal operation")
        guard = f"if ([_unit,_enemy,{strength}] call BCR_accept) then"
        body = body.replace(statement, f"{guard} {{ {statement} }};")
    return "bcombat_fnc_reveal = " + body + "\n"


def destination_variant():
    """Promote an accessible slot per wall. Keep its score for the normal comparison among objects."""
    blob = (HERE.parents[3] / "addons/main/lib/cover.sqf").read_bytes()
    if sha256(blob).hexdigest() != "294846439d0f8fbbab4e76a29df2158b69bf262b57348b3353196238bfb5045a":
        raise ValueError("Unexpected outdoor function")
    body = blob.decode().split("bcombat_fnc_cover_eval_outdoor = ", 1)[1].split("\n};", 1)[0] + "\n};"
    begin = "private _bestScore = 0;"
    select = "if (_score > _bestScore) then {\n\t\t\t_bestScore = _score;"
    if body.count(begin) != 1 or body.count(select) != 1:
        raise ValueError("Unexpected outdoor candidate selection")
    setup = """
    private _trial = _unit getVariable ["BCR_arm",""];
    private _n = count _candidatePoints;
    private _turns = 0;
    private _turnArm = _trial in ["endTurn","clearTurn"];
    private _eligible = _isElongated && { _hasAnchor && { _allowHard && { _maxTravel > 0 } } }
        && { _trial in ["prefer","ends","rank","margin","span","ray","step","endTurn","clearTurn"] } && { _unitASL distance2D (getPosASL _obj) < 12 };
    if (_eligible && { _trial in ["ends","rank","margin","span","ray","step","endTurn","clearTurn"] }) then { call BCR_ends };
    """
    compare = """
        private _rank = _score;
        private _new = _forEachIndex >= _n;
        if (_eligible && { _class == "hard" && { _heightClass == "full" } }) then {
            private _corner = _turnArm && { _forEachIndex >= _n + 4 } && { _turns < 2 };
            if (_corner) then { _turns = _turns + 1 };
            private _stamp = diag_tickTime;
            private _frame = diag_frameNo;
            private _check = [_unit,_candAGL,"",12,_corner] call BCR_originalHop;
            private _why = _check get "why";
            if (_why == "" && { _trial in ["margin","span","ray","step","endTurn","clearTurn"] }) then {
                private _margin = [0.50,0.30] select (_trial == "step");
                private _legs = _check get "path";
                private _back = if (count _legs == 2) then { _legs select 0 } else { _unitASL };
                private _short = _candASL vectorAdd ((vectorNormalized (_back vectorDiff _candASL)) vectorMultiply _margin);
                _short set [2,getTerrainHeightASL _short];
                if !([_short,0.60,_threatASL,_unit,_enemy,true] call bcombat_fnc_cover_destination_protected &&
                    { [_short,1.35,_threatASL,_unit,_enemy,true] call bcombat_fnc_cover_destination_protected }) then {
                    _why = "exposed short";
                };
            };
            if (_turnArm) then {
                private _blocked = false;
                if (!_new && { _approachBonus > 0 } && { _why in ["obstacle","low obstacle"] }) then {
                    private _approach = _candASL vectorAdd (vectorNormalized (_unitASL vectorDiff _candASL));
                    _approach set [2,getTerrainHeightASL _approach];
                    _blocked = !([_unit,_approach,_candASL,0.4] call bcombat_fnc_hop_boxes_clear);
                    if (_blocked && { _trial == "clearTurn" }) then { _rank = _rank - _approachBonus };
                };
                (_unit getVariable "BCR_checks") pushBack [time,"endTest",_candAGL,_why,
                    count (_check getOrDefault ["path",[]]),_blocked,_corner,_turns,_rank - _score,
                    (diag_tickTime - _stamp)*1000,diag_frameNo - _frame];
            };
            if (_why == "") then { _rank = _rank + bcombat_cover_approach_bonus };
            (_unit getVariable "BCR_checks") pushBack [time,"slot",_candAGL,_score,_approachBonus,_why,_new];
        };
        if (_new && { _rank == _score }) then { continue };
        private _credit = 0;
        if (_trial in ["rank","margin","span","ray","step","endTurn","clearTurn"]) then {
            _credit = _rank - _score;
            _score = _rank;
        };
        if (_rank > _bestScore) then {
            _bestScore = _rank;"""
    # The incoming branch can reject a point before the common score filter.
    low_miss = "if (_maxTravel > 0) then { continue; };"
    if body.count(low_miss) != 1:
        raise ValueError("Unexpected incoming protection filter")
    body = body.replace(low_miss, """
                if (_maxTravel > 0) then {
                    if (_trial in ["margin","span","ray","step","endTurn","clearTurn"] && { _forEachIndex >= _n }) then {
                        (_unit getVariable "BCR_checks") pushBack [time,"protection",_candAGL,"","low"];
                    };
                    continue;
                };
    """)
    # Keep the normal protection tests and classification for every proposal.
    classified = 'if (_class == "") then { continue; };'
    if body.count(classified) != 1:
        raise ValueError("Unexpected position classification")
    body = body.replace(classified, """
        if (_trial in ["margin","span","ray","step","endTurn","clearTurn"] && { _forEachIndex >= _n }) then {
            (_unit getVariable "BCR_checks") pushBack [time,"protection",_candAGL,_class,_heightClass];
        };
        """ + classified)
    point = "_bestCandidate = [_candAGL, _obj, 2, _meta, _score];"
    if body.count(point) != 1:
        raise ValueError("Unexpected cover tuple")
    body = body.replace(point, '_meta set ["BCR_access",_credit];' + point)
    return "bcombat_fnc_cover_eval_outdoor = " + body.replace(begin,setup+begin).replace(select,compare) + "\n"


@contextmanager
def mission(altis, launch, panel):
    """Isolate the optional map and launch-trigger overlays in this process and mission."""
    with tempfile.TemporaryDirectory(prefix="cover-study-") as temp, ExitStack() as stack:
        root = Path(temp)
        machine = panel in formation.MATRICES
        signal = panel in {"signal", "signalLive", "freshSignal", "freshEarlySignal",
                           "freshEarlySense", "freshEarlyOrigin", "freshEarlyRadar", "suddenSignal", "suddenOrigin", "suddenFixed",
                           "suddenGate", "suddenMeter", "freshEarlyRisk"}
        ends = panel in SHAPES or panel in {"wallEnds","duelEnds","wallRank","duelRank","wallMargin","duelMargin","wallSpan","duelSpan","wallRay","duelRay","wallTurn","turnCourse","duelTurn","suddenGroupTurn"}
        signal = signal or (panel in FIELD and panel.endswith("Write"))
        if launch or machine or signal or ends:
            directory = root / HERE.name
            directory.mkdir()
            for script in HERE.glob("*.sqf"):
                shutil.copyfile(script, directory / script.name)
            shutil.copyfile(run.HERE / "server.sqf", root / "server.sqf")
            if ends:
                (directory / "outdoor.sqf").write_text(destination_variant())
            if signal:
                (directory / "measured.sqf").write_text(reveal_variant())
            if launch:
                (directory / "alternate.sqf").write_text(launch_variant(
                    deadline=panel in {"finishContact","finishTask"}, extend=panel in EXTENSIONS))
            if machine:
                data = formation.config()
                (directory / "actors.sqf").write_text(formation.manifest(panel, data))
                prepare = run.harness._prepare_ab_build

                def temporary_mod(*args, **kwargs):
                    build = prepare(*args, **kwargs)
                    out = root / "mod"
                    shutil.copytree(build.mod_dir, out)
                    controls = root / "controls"
                    controls.mkdir()
                    (controls / "config.cpp").write_bytes(data)
                    run.harness.pack_pbo(controls, out / "addons/bcr_controls.pbo", prefix="bcr_controls")
                    return SimpleNamespace(mod_dir=out)

                stack.enter_context(patch.object(run.harness, "_prepare_ab_build", temporary_mod))
            stack.enter_context(patch.object(run, "HERE", root))
        if altis:
            cfg = root / "altis.cfg"
            source = run.harness.SERVER_CFG_PATH.read_text()
            name = "bcombat_test.VR"
            if source.count(name) != 1:
                raise ValueError("Unexpected server config")
            cfg.write_text(source.replace(name, "bcombat_test.Altis"))
            original = run.start_read_only

            def start_altis(argv, **kwargs):
                suffix = ":/arma3/server/mpmissions/bcombat_test.VR.pbo:ro"
                args = list(argv)
                index, = (i for i, part in enumerate(args) if part.endswith(suffix))
                args[index] = args[index][:-len(suffix)] + suffix.replace(".VR.", ".Altis.")
                return original(args, **kwargs)

            stack.enter_context(patch.object(run.harness, "SERVER_CFG_PATH", cfg))
            stack.enter_context(patch.object(run, "start_read_only", start_altis))
        yield


def compare_candidate(panel, rotation, duration, log):
    """Keep the pinned harness and scene. Package the other runtime through the harness A/B builder."""
    if panel not in COMPARABLE:
        raise ValueError("No matching encounter")
    harness = run.harness
    harness.check_docker_available()
    if not harness.docker_volume_exists(harness.DEFAULT_VOLUME):
        raise ValueError("Missing seeded volume")
    # Both builds use identical entry points. The other branch retired the CQB setting and
    # moved the cross-lane hearing check to the listener, independent of the reveal helper.
    helpers = "tools/test_harness/bcombat_test.VR"
    if harness._git("diff", "--name-only", BASE, CANDIDATE, "--", "docs/research/probes/server.sqf",
                    *(f"{helpers}/{f}" for f in ("description.ext", "mission.sqm", "tests/helpers.sqf"))):
        raise ValueError("Incompatible mission bootstrap")
    with tempfile.TemporaryDirectory(prefix="cover-comparison-") as temp:
        root = Path(temp)
        directory = root / HERE.name
        directory.mkdir()
        for script in HERE.glob("*.sqf"):
            shutil.copyfile(script, directory / script.name)
        if panel == "suddenGroupTurn":
            if harness._git("diff", "--name-only", BASE, CANDIDATE, "--", "addons/main/lib/cover.sqf", "addons/main/lib/hop.sqf"):
                raise ValueError("Cover and clearance checks must agree")
            (directory / "outdoor.sqf").write_text(destination_variant())
        server = (run.HERE / "server.sqf").read_bytes()
        removed = b'"bcombat_allow_cqb_radar", '
        if server.count(removed) != 1:
            raise ValueError("Unexpected settings snapshot")
        (root / "server.sqf").write_bytes(server.replace(removed, b""))
        (directory / "listeners.sqf").write_bytes(subprocess.check_output(
            ["git", "show", f"{CANDIDATE}:{helpers}/bench/helpers.sqf"], cwd=harness.REPO_ROOT))
        entry = directory / "probe.sqf"
        fixture = entry.read_text()
        for value in ("false", "true"):
            toggle = 'if (_case == "freshEarlyRadar") then { bcombat_allow_cqb_radar = ' + value + ' };'
            if fixture.count(toggle) != 1:
                raise ValueError("Unexpected radar assignment")
            fixture = fixture.replace(toggle, "")
        old = '"bench\\helpers.sqf"'
        if fixture.count(old) != 1 or fixture.count("bcombat_allow_cqb_radar") != 3:
            raise ValueError("Unexpected encounter setup")
        fixture = fixture.replace(old, '"listeners.sqf"').replace("bcombat_allow_cqb_radar",
            '(missionNamespace getVariable ["bcombat_allow_cqb_radar","retired"])')
        entry.write_text('["comparison", isNil "bcombat_allow_cqb_radar", '
                         '!(isNil "bcombat_fnc_observe_focus"), bcombat_allow_reveal] call BCR_log;\n' + fixture)
        args = SimpleNamespace(topic=HERE.name, mode="detail", case=panel, cycles=rotation, window=float(duration),
                               hc=False, log=log, volume=harness.DEFAULT_VOLUME, image=harness.DEFAULT_IMAGE,
                               jobs="1", verbose=False, timeout=180)
        proxy = SimpleNamespace(**vars(subprocess))
        proxy.Popen = partial(run.start_read_only, volume=args.volume)
        with patch.object(run, "HERE", root), patch.object(run, "BASE", CANDIDATE), \
             patch.object(harness, "subprocess", proxy):
            if run.probe(args):
                sys.exit(f"Invalid comparison {log}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("mode", choices=PANELS)
    parser.add_argument("cases", nargs="+")
    parser.add_argument("--repeat", type=int, default=1)
    parser.add_argument("--first", type=int, default=1)
    parser.add_argument("--altis", action="store_true")
    parser.add_argument("--candidate", action="store_true", help="load the pinned perception candidate on VR")
    args = parser.parse_args()
    if args.candidate and (args.altis or args.mode != "detail" or not set(args.cases) <= COMPARABLE):
        parser.error(f"Use detail on VR with {sorted(COMPARABLE)}")
    if not (1 <= args.first <= args.first + args.repeat - 1 <= 50):
        parser.error("Choose positive rotation indices through 50")
    if not set(args.cases) <= PANELS[args.mode] or len(set(args.cases)) != len(args.cases):
        parser.error(f"Choose distinct panels from {sorted(PANELS[args.mode])}")
    if args.altis and any(panel in FIELD for panel in args.cases):
        parser.error("The damage benchmarks require their original VR layout")
    if args.altis and {"handoff", "settle"}.intersection(args.cases):
        parser.error("The ownership transfer uses VR")
    if ("site" in args.cases or "room" in args.cases) and not args.altis:
        parser.error("The recorded destination is on Altis")
    if ("site" in args.cases and args.first + args.repeat > 7) or (
        "room" in args.cases and args.first + args.repeat > 3
    ):
        parser.error("site has six conditions and room has two")
    paths = ["addons", "tools", "docs/research/probes/run.py",
             "docs/research/probes/records.py", "docs/research/probes/server.sqf"]
    if run.harness._git("diff", "--name-only", BASE, "--", *paths) or run.harness._git(
        "ls-files", "--others", "--exclude-standard", "addons", "tools"
    ):
        sys.exit("Runtime, harness or research bootstrap drift")
    world = "Altis" if args.altis else "VR"
    with patch.object(run, "BASE", BASE):
        for rotation in range(args.first, args.first + args.repeat):
            for panel in args.cases:
                log = args.directory / f"{args.mode}-{panel}-{rotation:02d}.rpt"
                if args.candidate:
                    compare_candidate(panel, rotation, 28 if panel.startswith("fresh") else 14, log)
                    meta, rows = read(log)
                    if (meta["baseline"] != CANDIDATE or sum(r[0] == "end" for r in rows) != 9
                            or [r[1:] for r in rows if r[0] == "comparison"] != [[True,True,True]]):
                        sys.exit(f"Wrong build or incomplete panel {log}")
                    continue
                with mission(args.altis, panel in EXTENSIONS or panel in {"length", "events", "resume", "finishContact", "finishTask"}, panel):
                    duration = "14" if panel not in FIELD else ("120" if panel.startswith("lull") else "90")
                    if panel in {"handoff","settle"}:
                        duration = "3"
                    if panel.startswith("fresh"):
                        duration = "28"
                    if panel in {"site", "room"}:
                        duration = "10" if panel == "site" and rotation <= 2 else "32"
                    sys.argv = [str(run.HERE / "run.py"), HERE.name, "--mode", args.mode, "--case", panel,
                                "--window", duration, "--cycles", str(rotation), "--log", str(log)]
                    if panel in {"site", "room"}:
                        sys.argv.extend(("--timeout","400"))
                    if panel in {"handoff","settle"}:
                        sys.argv.append("--hc")
                    if run.main():
                        sys.exit(f"Invalid mission {log}")
                _, rows = read(log)
                complete = (sum(r[0] == "done" for r in rows) == 1 if panel in FIELD or panel in {"site", "room", "handoff", "settle"}
                            else sum(r[0] == "end" for r in rows) == 9)
                if [r[1] for r in rows if r[0] == "world"] != [world] or not complete:
                    sys.exit(f"Wrong world or incomplete panel {log}")


if __name__ == "__main__":
    main()
