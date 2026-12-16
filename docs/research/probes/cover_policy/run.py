"""Run pinned gameplay through stock benchmarks or an isolated research mission."""
import argparse
import functools
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from types import SimpleNamespace

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
sys.path.insert(0, str(ROOT / "tools"))
import run_tests as runner

BASE = "cfe279992dcd8304f523191efba15fa5abc588da"
STUDY = "071b799f2e088afce23f58eb31532bb439a78ee7"
RETURN = "47dc5ca0d531519e2a53c45742d8b145a5151d2b80a8ebd4d11e62873bab3f55"
PINS = {
    "A": "9ad144b48a22e056dc0c54e07a79a71dbecd2601",
    "B": BASE,
    "C": "9706c7f28e2acefd0b2967949b7cf57dc0d4f056",
    "D": "5b0e2b62c7c2eeb7b718d1a5371d31f15f8d9c73",
    "D4": "d62cf5447dbfc1a62ffbfcb14ae81bb5fba6e951",
    "D3": "7f814b42f458dc16857e815d6851141f2933aabf",
    "D2": "a29be1b6c830ec857252339c4f9c82b819d5ca27",
    "H": "aae1349daa97f423d728b252fe33cd8953c28bc5",
    "G": "35692fb88122ad06fffc8d32193ba17cfc0bf6da",
    "G4": "feb66bd5adf1df8a2523b197df8e5eb1c401b8fa",
    "G3": "c858b1a3730b3e4d9b7cb232e7672fe53df7ba5d",
    "G2": "c095cd53ee2eb6b53c65d8ba5882d97d69af1eab",
    "E": "0f8765f3c8c1c90030f9781bdcaecf59165c81f8",
    "CE": "0abc75910693cbb3f39f2fe5b0f8adf96631b11e",
    "W": "aa1beea9cdcc11cea4a9714157a387cdacac1f53",
    "DH": "b57290aa76eea18f58109ff7ccef1560486b6f28",
    "DE": "0d9559eca2b27928ba84262a869a5f625169246d",
    "CEH": "209dfd3bfe9d1f8b78813582534acc1fdce1a94a",
    "DEH": "26ed56a2515414b962de871733664c77b85f03a1",
    "D4EH": "9d7805614426b43e04e1e90f1d20dfb4cc81fa89",
    "G5": "51faf9a35f28f3f7133986258a5f13a233ab91c0",
    "G6": "0ba5f8fa0762030e2a1b5084ec2924cd60fdb37f",
    "G7": "1ad24e768aaf327cd1850de76423855d33eac9cf",
    "F": "ad2395d5c88c9f2af56fe9270e48fffb3bea076c",
    "FG": "ff00344598db50afdaaafc9422bdd91d3eb6a163",
    "FG8": "701317893cc459d93b9571fb610262ea84384029",
    "FP": "cd585c3fec64b2ed07b1c425af59189b0ad94db3",
    "L": "5bc57eef902e05671097ed53a76cbd3b41f6f701",
    "Pair": "cc3d578649ac0de6348f307d7b2933c110004966",
    "Turn": "d4a7cb1e234286097ec8541ea62b4a5158f7dc66",
    "L2": "9f400c4650ec6189202afbf380469a62615ddf91",
    "Turn2": "ddf69b6d6d2b8b64258b83345b0dd0e7096ed4b3",
    "NoWait": "fcee07423d11838d6fb5173c0187d32b0ec30185",
    "OrdinaryHop": "6b3029eb4863066b761f9192d8def257ecd14f33",
    "Link": "506f5713c6daabee4929a70baaf34a8e8e210576",
    "Linked": "58118df331e2a1ccefaf7f7e8856fae1c2974757",
    "Bound": "fa229cc29378d1bca206b93dd356372e754c02d9",
    "Notice": "b757e465a7d50346ae25fab427b16bdf6c706dd9",
    "Self": "d17d696c23ba5cd8c8cf965e88c48b4d519e312a",
    "Refresh": "f184e4a8c57d96ce8b81794a1335f1d9ab721d2b",
    "Home": "108ed22aecd5fcb01d9b4844b07429d36f4405a0",
    "OrderControl": "cc3d9c4b70c1eabae2384656ff93a30718cf40c4",
    "Guarded": "ad45c2f7bd8fb0c9e8cc84030fc6ae0140ef93b3",
    "Collision": "c6b1553176bf5de837ebfba12e590c325e6c0f99",
    "Combined": "b7abe7b305f01961e9d0cda9136abc8e910dc96f",
    "ResumeControl": "407e07f6cc28db3f4f4c873d4941b3e49b8fb9d2",
    "Resume": "cc0d11daf553287d8e5279447ca9ca3cf10912f8",
    "Siblings": "6596f46a8baa9a57319ecb3a5e663352d5b07829",
    "Stride": "0f06df7f359a54210465bd8f2d946f9ad0cee732",
    "Roster": "453ec2b9306a44db5e2aa5b0b1cf690dffc6b742",
    "Relay": "07e243182af5458f8f6cf80391e34aa14c2852ab",
    "Retain": "b9e5db20611dfab0bcebf57debe4295bcab4a9e8",
    "Through": "35a1d832254bb47a61b7746cf987c282b63b4e82",
    "Rally": "065495e5d0785b6869057b15a4205f174575c443",
    "Witness": "3f8bb91072657184338acc8b37dd840df933db8a",
    "Observed": "44fbc65e3f14e6ddee6b6791478bc933c1c4058c",
    "AnchorControl": "bf7eede7e42e98c829d6a4719a62b0fec92df5aa",
    "Convention": "2879ce2713f084abcdae35e3522e6c1d6b2bf221",
    "RecoveryInitial": "612c46e65711d69638e197774066f82fd5b740dd",
    "ListenerTrace": "6878d75bd016a6c6e90657a8937a0dc9c7a05346",
    "ReturnTrace": "e9c01dc3172d0621550011bf07b150a6ac1bc588",
    "ReturnClear": "a35ef1d04eeac6a0eb7cfc4e5c1e6c6f66788843",
    "Recovery": "8776677880c47627d0381a84decc698d3257a0f8",
}
PANELS = {"stock", "return", "policy", "streets", "borrow", "edges", "separation", "cycle", "returning", "later", "regroup", "rejoined", "exchange", "pending", "anchor", "refresh", "closing", "field", "town", "march", "settled", "handoff", "pressure", "signals", "light", "multiple", "distance", "runtime", "updates", "basis", "departing", "stride", "promotion", "running", "holdover", "progress", "motion", "stack"}


def historical(name):
    src = f"{STUDY}:docs/research/probes/cover_return/{name}"
    return subprocess.check_output(["git", "show", src], cwd=ROOT)


def wire(panel, mission):
    """Never write to the registered tests or use the old launcher on a new runtime."""
    shutil.copytree(runner.MISSION_SRC_DIR, mission)
    if panel == "stock":
        return
    init = mission / "initServer.sqf"
    marker = "private _bench = [\n"
    source = init.read_text()
    if source.count(marker) != 1:
        raise ValueError("unexpected benchmark registry")
    name = "bench_" + panel
    init.write_text(source.replace(marker, marker + f'\t["{name}", "bench\\{name}.sqf"],\n'))
    dest = mission / "bench"
    if panel == "return":
        for file in ("bench_return.sqf", "return_watch.sqf"):
            (dest / file).write_bytes(historical(file))
        if runner.artifacts.tree_digest(mission) != RETURN:
            raise ValueError("return fixture differs from the historical mission")
    elif panel == "stack":
        # Same earlier hold and withdrawal. Keep the original probe byte-exact.
        text = (HERE / "bench_holdover.sqf").read_text()
        for old, new in (
            ('"earlyLull", 61, 9, 0.65', '"obscured", 66, 9, 4, 4'),
            ('"laterLull", 66, 9, 4', '"afterwards", 66, 9, 4, 16'),
            ('"_lull"];', '"_lull","_intervene"];'),
            ('"repeat","repeat","repeat","original","fresh","quiet","stop","point","lock"',
             ','.join(['"repeat","stop","point"']*3)),
            ('_role=="fresh"', '_forEachIndex < 3'),
            ('_role!="original"', '_forEachIndex >= 6'),
            ('_lull+4 &&', '_lull+_intervene &&'),
            ('_lull+5 &&', '_lull+_intervene+1 &&'),
            ('call BCB_launchRestore;', 'call BCB_launchRestore; isNil {'),
            ('[_name] call BCB_endIsolationCheck;', '}; [_name] call BCB_endIsolationCheck;'),
            ('private _lane = _forEachIndex;',  (HERE / 'stack.sqf').read_text())
        ):
            if text.count(old)!=1:
                raise ValueError(old)
            text = text.replace(old,new)
        (dest / f"{name}.sqf").write_text(text)
    elif panel in {"borrow", "runtime", "holdover"}:
        shutil.copyfile(HERE / f"{name}.sqf", dest / f"{name}.sqf")
    elif panel in PANELS:
        (dest / "return_watch.sqf").write_bytes(historical("return_watch.sqf"))
        for file in ("bench_policy.sqf", "policy_watch.sqf", "policy_field.sqf"):
            shutil.copyfile(HERE / file, dest / file)
        if panel in {"streets", "field", "town", "march", "pressure", "updates", "basis", "departing", "stride", "promotion", "running", "progress", "motion", "distance"}:
            watch = dest / "policy_watch.sqf"
            text = watch.read_text()
            line = '{ diag_log format ["[POLICY] %1",[_name,_id,_index,_forEachIndex,_x]]; } forEach _events;'
            if text.count(line) != 1:
                raise ValueError("unexpected journal format")
            watch.write_text(text.replace(line, (HERE / "field_log.sqf").read_text()))
        source = (dest / "bench_policy.sqf").read_text()
        start = source.index("private _scenarios = [")
        stop = source.index("private _saved", start)
        script = dest / f"bench_{panel}.sqf"
        field = dest / "policy_field.sqf"
        text = field.read_text()
        if panel == "progress":
            roles = ",".join(['"edit"'] * 9)
            cases = f'private _scenarios = [\n    ["following",99,9,[{roles}]]\n];\n'
            source = source.replace("bcombat_debug_enable = true;","bcombat_debug_enable = false;")
            trial = source[:start] + cases + source[stop:]
            trial = trial.replace("private _stop = if (_live) then {35} else { [16,49] select _second };",
                                  "private _stop = 12;")
            trial = trial.replace("private _edit = if (_live) then {58} else { [36,70] select _second };",
                                  "private _edit = 26;")
            script.write_text(trial)
            watch, opportunity = (HERE / "progress.sqf").read_text().split("// Opportunity\n")
            left = text.index("private _size = switch")
            right = text.index("private _opponent =",left)
            text = text[:left] + """private _size = [2,6,12] select (_id mod 3);
    private _base = [910+3100*(_id mod 3),880+3060*floor (_id/3),0];
    private _offsets = [[0,0,0]];
    for "_k" from 1 to (_size-1) do {
        private _d = 5 * ceil (_k/2);
        _offsets pushBack [[-_d,_d] select (_k mod 2),-_d,0];
    };
    """ + text[right:]
            left = text.index("} forEach ([[0,0,0]")
            right = text.index("_g setBehaviour",left)
            text = text[:left] + "} forEach _offsets;\n    " + text[right:]
            left = text.index("private _leaderWall =")
            right = text.index("\n\t} forEach _teams;",left)
            text = text[:left] + opportunity.strip() + text[right:]
            before = text.index('if (_elapsed >= _edit && { !("from" in _st) })')
            text = text[:before] + CHECKPOINT + text[before:]
            for old, new in (('[0,510,0]', '[0,460,0]'),('[-400,110,0]','[-430,120,0]'),
                             ('_base vectorAdd [-200,160,0]','_north vectorAdd [-190,-225,0]'),
                             ('sleep 4;', 'sleep 3;'),('_man setUnitPos "UP";',''),
                             ("call CR_watch;", "call CR_watch;\n"+watch),
                             ("call CR_restore;","bcombat_fnc_cover_launch = CP_changeGate;\ncall CR_restore;"),
                             ("_elapsed >= _edit + 20\n","_elapsed >= _edit + 62\n")):
                if text.count(old) != 1:
                    raise ValueError(old)
                text = text.replace(old,new)
            field.write_text(text)
        if panel in ("stride","running","motion"):
            roles = '"steady","personal","personal","offset","team","refresh","matePrivate","mateOffset","edited"'
            cases = ("wholeLeg","openingLeg","nativeLeg")
            trials = ",\n".join(f'    ["{case}", 62, 9, [{roles}]]' for case in cases)
            hops = '(_saved select 1) && { _name != "walking" }'
            if source.count(hops) != 1:
                raise ValueError("hop setting changed")
            trial = source[:start] + "private _scenarios = [\n" + trials + "\n];\n" + source[stop:]
            script.write_text(trial.replace(hops,'(_saved select 1) && { _name != "nativeLeg" }'))
            watch, rest = (HERE / (panel+".sqf")).read_text().split("// Cues\n")
            cues, clocks = rest.split("// Clocks\n")
            left = text.index("private _leaderWall =")
            right = text.index("\n\t} forEach _teams;",left)
            text = text[:left] + cues.strip() + text[right:]
            left = text.index("if (_revise && { _elapsed >= 0.45")
            right = text.index('if (_elapsed >= 6 &&',left)
            text = text[:left] + clocks + text[right:]
            for before, after in (
                ("parseNumber _inherit", 'parseNumber (_role in ["matePrivate","mateOffset"])'),
                ("call CR_watch;", "call CR_watch;\n" + watch),
                ("call CR_restore;", "bcombat_fnc_owner_on_command_changed = CP_strideOwner;\ncall CR_restore;")
            ):
                if text.count(before) != 1:
                    raise ValueError(before)
                text = text.replace(before, after)
            if panel in ("running","motion"):
                wait = """private _since = time;
    [{
        time - _since > 3 && { _teams findIf {
            private _actor = _x select 0 select 0;
            !([_actor,_x select 3] call BCT_routePlan) || { vectorMagnitude velocity _actor < 1 }
        } < 0 }
    },10,0.1] call BCT_waitUntil;"""
                for before, after in (('if (!_live) then { _u reveal [_v,4]; };',''),('sleep 4;',wait)):
                    if text.count(before) != 1:
                        raise ValueError(before)
                    text = text.replace(before,after)
            field.write_text(text)
        if panel == "promotion":
            roles = '"steady","paused","paused","react","react","matePrivate","matePrivate","mateOffset","leaveBack"'
            trials = ",\n".join(f'    ["{case}", 71, 9, [{roles}]]' for case in ("inherit","untouched"))
            hops = '(_saved select 1) && { _name != "walking" }'
            if source.count(hops) != 1:
                raise ValueError("hop setting changed")
            trial = source[:start] + "private _scenarios = [\n" + trials + "\n];\n" + source[stop:]
            script.write_text(trial.replace(hops,"false"))
            left = text.index("private _size = switch")
            right = text.index("private _base =", left)
            text = text[:left] + 'private _size = 3;\n\t' + text[right:]
            left = text.index("if (_revise && { _elapsed >= 0.45")
            right = text.index('if (_elapsed >= 6 &&',left)
            text = text[:left] + (HERE / "promotion.sqf").read_text() + text[right:]
            field.write_text(text.replace('private _personal = _role in [','private _personal = _role in ["leaveBack",'))
        if panel == "departing":
            roles = '"steady","steady","steady","personal","personal","offset","team","refresh","untreated"'
            cases = ("trio","squad","spaced","race","respond")
            trials = ",\n".join(f'    ["{case}", 62, 9, [{roles}]]' for case in cases)
            hops = '(_saved select 1) && { _name != "walking" }'
            if source.count(hops) != 1:
                raise ValueError("hop setting changed")
            trial = source[:start] + "private _scenarios = [\n" + trials + "\n];\n" + source[stop:]
            script.write_text(trial.replace(hops,'(_saved select 1) && { _name == "respond" }'))
            watch, rest = (HERE / "departing.sqf").read_text().split("// Cues\n")
            cues, clocks = rest.split("// Clocks\n")
            left = text.index("private _size = switch")
            right = text.index("private _base =", left)
            text = text[:left] + 'private _size = [3,6] select (_name == "squad");\n\t' + text[right:]
            left = text.index("private _leaderWall =")
            right = text.index("\n\t} forEach _teams;",left)
            text = text[:left] + cues.strip() + text[right:]
            left = text.index("if (_revise && { _elapsed >= 0.45")
            right = text.index('if (_elapsed >= 6 &&',left)
            text = text[:left] + clocks + text[right:]
            for before, after in (
                ('private _personal = _role in [','private _personal = _role in ["untreated",'),
                ("call CR_watch;", "call CR_watch;\n" + watch),
                ("call CR_restore;", """bcombat_fnc_cover_travel = CP_departNative;
bcombat_fnc_owner_on_command_changed = CP_departCommand;
call CR_restore;""")
            ):
                if text.count(before) != 1:
                    raise ValueError(before)
                text = text.replace(before, after)
            field.write_text(text)
        if panel in ("multiple","distance"):
            roles = ",".join(f'"{n}{order}"' for n in ("three", "four", "six") for order in ("First", "Last", "Pair"))
            trials = ",\n".join(f'\t["{case}", 62, 9, [{roles}]]' for case in ("synchronous", "walking"))
            script.write_text(source[:start] + "private _scenarios = [\n" + trials + "\n];\n" + source[stop:])
            first = text.index("private _size = switch")
            last = text.index("private _base =", first)
            text = text[:first] + ('private _size = [3,4,6] select floor (_id / 3);\n\t') + text[last:]
            first = text.index("private _leaderWall =")
            last = text.index("\n\t} forEach _teams;", first)
            text = text[:first] + (HERE / "multiple.sqf").read_text().strip() + text[last:]
            if panel == "distance":
                # Keep the ordinary choices and turn, sample the original
                # endpoint and continue following the complete roster.
                script.write_text(script.read_text().replace(", 62, 9,",", 107, 9,"))
                before = text.index('if (_elapsed >= _edit && { !("from" in _st) })')
                text = text[:before] + CHECKPOINT + text[before:]
                text = text.replace("_elapsed >= _edit + 20\n", "_elapsed >= _edit + 62\n")
            field.write_text(text)
        if panel in {"signals", "light"}:
            choices = LIGHT if panel == "light" else SIGNALS
            allowed = '(_saved select 1) && { _name != "walking" }'
            script.write_text((source[:start] + choices + source[stop:]).replace(allowed, "false"))
            observe = 'call CR_watch;'
            signal = (HERE / "signals.sqf").read_text()
            text = text.replace(observe, observe + "\n" + signal)
            cue = '[_u,"cue"] call CP_mark;'
            field.write_text(text.replace(cue, '{ [_x,"offer"] call CP_signal; } forEach (units group _u); ' + cue))
        if panel in ("pressure","basis"):
            from pressure import instrument
            edited, observer = instrument(historical("bench_return.sqf").decode(), text, watch.read_text())
            script.write_text(edited)
            watch.write_text(observer)
            if panel == "basis":
                watch = dest / "return_watch.sqf"
                body = watch.read_text()
                mark = '[_actor,"claim",'
                if body.count(mark) != 1:
                    raise ValueError("claim observation changed")
                watch.write_text(body.replace(mark,(HERE / "basis.sqf").read_text() + mark))
        if panel in {"pending", "anchor", "refresh"}:
            extra = (HERE / "edges.sqf").read_text() + (HERE / "pending.sqf").read_text()
            catalog, present = PENDING, source[stop:]
            if panel == "anchor":
                catalog = ANCHOR
                present = present.replace('_name != "walking"', '!(_name in ["out","late"])')
                goal = '[_u,"afterOrder"'
                if extra.count(goal) != 1:
                    raise ValueError(goal)
                extra = extra.replace(goal, (HERE / "anchor.sqf").read_text() + goal)
            if panel == "refresh":
                catalog = REFRESH
                a = extra.index("switch (_role) do {")
                b = extra.index('[_u,"afterOrder"', a)
                extra = extra[:a] + (HERE / "refresh.sqf").read_text() + extra[b:]
            script.write_text(source[:start] + catalog + present)
            for old, new in (
                ('call CR_watch;', 'call CR_watch;\n' + extra),
                ('if (_name == "delayed") then {', '''private _actor = [_u,_p] select (_name in ["pending","partnerOnly"]);
            _actor setVariable ["CP_timing",_name];
            _actor setVariable ["BCT_launchCase",["ordinary",_role,CP_orderProbe]];
            if (_name == "delayed") then {'''),
                ('} else { [_u,_v] call _pass; };', '} else { if (_name != "partnerOnly") then { [_u,_v] call _pass; }; };'),
                ('private _g = group _u;\n\t\tif (_revise', '''private _g = group _u;
        if (_elapsed >= 0.7 && { !(_u getVariable ["CP_intervened",false]) }) then {
            [_u,_role] call CP_replacePending;
        };
        if (_revise'''),
            ):
                if text.count(old) != 1:
                    raise ValueError(old)
                text = text.replace(old, new)
            if panel == "anchor":
                for old, new in (
                    ('_actor setVariable ["BCT_launchCase",["ordinary",_role,CP_orderProbe]];',
                     'if (_name in ["pending","settle"]) then { _actor setVariable ["BCT_launchCase",["ordinary",_role,CP_orderProbe]]; };'),
                    ('_name != "partnerOnly"', '!(_name in ["out","late"])'),
                    ('_elapsed >= 0.7', '_elapsed >= (switch (_name) do { case "out": {1.3}; case "late": {4.5}; default {0.7} })'),
                ):
                    if text.count(old) != 1:
                        raise ValueError(old)
                    text = text.replace(old, new)
            if panel == "refresh":
                for old, new in (
                    ('private _personal = _role in [', 'private _personal = _role in ["pointNow","pointNext",'),
                    ('_personal || _role in [', '_personal || _role in ["teamBefore","teamAfter","teamIndex","teamNext",'),
                    ('if (_first && { _role == "partner" })', 'if (_name == "idle") then { continue };\n\t\tif (_first && { _role == "partner" })'),
                    ('_first && { !isNull _p } && { _role != "partner" }',
                     '_first && { _name != "leader" } && { !isNull _p } && { _role != "partner" }'),
                    ('_elapsed >= 0.7', '_elapsed >= ([0.7,0.1] select (_name == "idle"))'),
                ):
                    if text.count(old) != 1:
                        raise ValueError(old)
                    text = text.replace(old, new)
            field.write_text(text)
        if panel == "exchange":
            extra = (HERE / "edges.sqf").read_text() + (HERE / "exchange.sqf").read_text()
            script.write_text(source[:start] + EXCHANGE + source[stop:])
            before = text.index('if (_revise && { _elapsed >= 0.45 }')
            after = text.index('if (_inherit) then {', before)
            text = text[:before] + (HERE / "exchange_clock.sqf").read_text() + text[after:]
            for old, new in (
                ('call CR_watch;', 'call CR_watch;\n' + extra),
                ('private _personal = _role in [',
                 'private _personal = _role in ["assignAway","assignOffset","assignBack","partnerPoint",'),
                ('_personal || _role in [','_personal || _role in ["teamBack",'),
                ('["privateNow","teamNow","earlyTeam","earlyPersonal"]',
                 '["assignAway","partnerPoint","assignBack","teamBack","privateNow","teamNow","earlyTeam","earlyPersonal"]'),
                ('["cross","lateMove"]','["assignOffset","cross","lateMove"]'),
            ):
                if text.count(old) != 1:
                    raise ValueError(old)
                text = text.replace(old, new)
            field.write_text(text)
        if panel == "closing":
            extra = (HERE / "closing.sqf").read_text()
            script.write_text(source[:start] + extra + CLOSING + source[stop:])
            before = text.index('if (_revise && { _elapsed >= 0.45 }')
            after = text.index('if (_inherit) then {', before)
            field.write_text(text[:before] + LATE + text[after:])
        if panel == "settled":
            script.write_text(source[:start] + SETTLED + source[stop:])
            before = text.index('if (_kind == "earlyTeam")')
            after = text.index("};\n};", before) + 3
            text = text[:before] + (HERE / "settle.sqf").read_text() + text[after:]
            prepare = '_u setVariable ["CP_afterEdit",_name == "recheck"]; '
            field.write_text(text.replace('_u setVariable ["CP_goal"', prepare + '_u setVariable ["CP_goal"'))
        if panel == "handoff":
            extra = (HERE / "edges.sqf").read_text() + (HERE / "handoff.sqf").read_text()
            restore = "\nbcombat_fnc_cover_launch = CP_originalLaunch;\nCP_originalLaunch = nil;\n"
            script.write_text(source[:start] + extra + HANDOFF + source[stop:] + restore)
            before = text.index('if (_kind == "earlyTeam")')
            after = text.index("};\n};", before) + 3
            text = text[:before] + text[after:]
            when = '_u setVariable ["CP_when",[_role,_name == "recheck"]]; '
            # Only this panel gets an isolated personal replacement at the updated goal.
            text = text.replace('case "alone":', 'case "alone"; case "soloPoint":')
            text = text.replace(',"earlyPersonal"', ',"earlyPersonal","soloPoint"')
            text = text.replace('_u setVariable ["CP_goal"', when + '_u setVariable ["CP_goal"')
            # Avoid repeating the cross, lock and stop interventions at the later clock check.
            before = text.index('switch (_role) do {', text.index('if (_revise && { _elapsed >= 0.45 }'))
            after = text.index('[_u,"spot"', before)
            field.write_text(text[:before] + text[after:])
        if panel in {"returning", "later", "regroup", "rejoined"}:
            allowed = '(_saved select 1) && { _name != "walking" }'
            catalog = REGROUP if panel in {"regroup", "rejoined"} else RETURNING
            script.write_text((source[:start] + catalog + source[stop:]).replace(allowed, "false"))
            watch = dest / "policy_watch.sqf"
            watch.write_text(watch.read_text().replace('_now + 0.5', '_now + ([0.5, 0] select (_now - (_r get "clock") >= 10))'))
            gap = (HERE / "returning_field.sqf").read_text()
            if panel != "returning":
                if gap.count("_since >= 1.65") != 1:
                    raise ValueError("second opportunity changed")
                gap = gap.replace("_since >= 1.65", "_since >= 1.75" if panel == "rejoined" else "_since >= 5.25")
            if panel in {"regroup", "rejoined"}:
                earliest = "if (_elapsed >= ([14.5,43]"
                check_at = gap.index(earliest)
                gap = gap[:check_at] + (HERE / "regroup.sqf").read_text() + gap[check_at:]
                text = text.replace('private _personal = _role in [',
                                    'private _personal = _role in ["pointBack","offsetBack","samePoint","otherPoint",')
                text = text.replace('["offset","mateOffset"]','["offset","mateOffset","offsetBack","otherPoint"]')
            cut = text.index("if (_second) then {")
            end = text.index("if (_elapsed >= 6 &&", cut)
            text = text[:cut] + gap + text[end:]
            setup = '{ [_x,_team,_v,_start] call CP_setup; } forEach _team;'
            for old, new in (
                ('call CR_watch;', 'call CR_watch;\n' + (HERE / "edges.sqf").read_text() + (HERE / "returning.sqf").read_text()),
                (setup, setup + '\n\t\t_u setVariable ["CP_observe",[_st,_role,_north,_goal]];'),
                ('private _personal = _role in [', 'private _personal = _role in ["instant","next",'),
                ('call CR_restore;', 'bcombat_fnc_task_rejoin = CP_originalRejoin;\ncall CR_restore;'),
            ):
                if text.count(old) != 1:
                    raise ValueError(old)
                text = text.replace(old, new)
            field.write_text(text)
        if panel in {"separation", "cycle"}:
            hops = '(_saved select 1) && { _name != "walking" }'
            if source.count(hops) != 1:
                raise ValueError("hop setting changed")
            catalog = SEPARATION if panel == "separation" else CYCLE
            script.write_text((source[:start] + catalog + source[stop:]).replace(hops, "false"))
            if panel == "cycle":
                for old, new in (
                    ("_elapsed >= 28", "_elapsed >= 27"),
                    ("[30,44]", "[27.65,44]"),
                    ('{ [_x,"between"] call CP_mark; }', '[_u,_p,_north,"beforeOrder"] call _observePair; { [_x,"between"] call CP_mark; }'),
                    ('_st set ["second",true];', '_st set ["second",true]; [_u,_p,_north,"beforeChoice"] call _observePair;'),
                ):
                    if text.count(old) != 1:
                        raise ValueError(old)
                    text = text.replace(old, new)
                field.write_text((HERE / "cycle.sqf").read_text() + text)
            # Keep every sample in the later window to score the second
            # detour independently from the first at the full cadence.
            watch = dest / "policy_watch.sqf"
            watch.write_text(watch.read_text().replace('_now + 0.5', '_now + ([0.5, 0] select (_now - (_r get "clock") >= 26))'))
        if panel == "edges":
            script.write_text(source[:start] + (HERE / "edges.sqf").read_text() + source[start:])
        if panel in {"streets", "town", "field", "march", "updates"}:
            catalog = STREETS if panel in ALTIS else FIELD
            if panel == "updates":
                actors = ",".join(['"live"']*9)
                lines = [f'    ["{case}", 87, 9, [{actors}]]'
                         for case in ("unchanged","refreshing","drifting")]
                catalog = "private _scenarios = [\n" + ",\n".join(lines) + "\n];\n"
                source = source.replace('_name in ["battle","column"]', '_name in ["unchanged","refreshing","drifting"]')
                slot = "if (_revise && { _elapsed >= 0.45"
                if text.count(slot) != 1:
                    raise ValueError("mission clock changed")
                text = text.replace(slot,(HERE / "updates.sqf").read_text() + slot)
            if panel in {"town", "march", "updates"}:
                catalog = catalog.replace(", 87,", ", 130,")
                before = text.index('if (_elapsed >= _edit && { !("from" in _st) })')
                text = text[:before] + CHECKPOINT + text[before:]
                field.write_text(text.replace("_elapsed >= _edit + 20\n", "_elapsed >= _edit + 62\n"))
            script.write_text(source[:start] + catalog + source[stop:])
            if panel in ALTIS:
                sites = f"{BASE}:docs/research/probes/reachable_cover/sites_town.sqf"
                (dest / "sites_town.sqf").write_bytes(subprocess.check_output(["git", "show", sites], cwd=ROOT))
    else:
        raise ValueError(panel)


ALTIS = {"streets", "town"}
ONE_SCENARIO = {"anchor", "pending", "refresh", "exchange", "returning", "later", "regroup", "rejoined", "signals", "light", "multiple", "distance", "runtime", "departing", "stride", "promotion", "running", "holdover", "progress", "motion", "stack"}


def independent_servers(scenarios, repeat, jobs, boot_width=None, boot_seconds=0):
    """Give each setup observer a fresh mission. The pool still enforces -j."""
    return [{scenario: rep} for scenario in sorted(scenarios, key=lambda s: -s.seconds)
            for rep in range(1, repeat + 1)]

SIGNALS = '''private _scenarios = [
    ["second", 96, 9, ["away","away","away","personal","personal","personal","offset","offset","offset"]],
    ["inherit", 71, 9, ["acting","acting","acting","matePrivate","matePrivate","matePrivate","mateOffset","mateOffset","mateOffset"]],
    ["walking", 62, 9, ["leader","partner","leader","partner","leader","partner","leader","partner","leader"]]
];
'''

LIGHT = '''private _scenarios = [
    ["second", 96, 1, ["away"]],
    ["inherit", 71, 1, ["acting"]],
    ["walking", 62, 1, ["leader"]]
];
'''

HANDOFF = '''private _scenarios = [
    ["revision", 62, 9, ["edit","alone","earlyTeam","earlyPersonal","soloPoint","personal","cross","stop","lock"]],
    ["recheck", 62, 9, ["edit","alone","earlyTeam","earlyPersonal","soloPoint","personal","cross","stop","lock"]]
];
'''

SETTLED = '''private _scenarios = [
    ["revision", 62, 9, ["edit","advance","alone","earlyTeam","earlyPersonal","personal","private","team","gain"]],
    ["recheck", 62, 9, ["edit","advance","alone","earlyTeam","earlyPersonal","personal","private","team","gain"]]
];
'''

CHECKPOINT = '''if (_elapsed >= _edit + 20 && { !("twenty" in _st) }) then {
            isNil {
                _st set ["twenty",true];
                { [_x,"twenty"] call CP_mark; } forEach _team;
            };
        };
        '''

FIELD = '''private _scenarios = [
    ["battle", 87, 9, ["live","live","live","live","live","live","live","live","live"]],
    ["column", 87, 4, ["patrol","patrol","patrol","patrol"]]
];
'''

REFRESH = '''private _scenarios = [
    ["pending", 62, 9, ["refresh","index","team","teamAfter","teamBefore","teamNext","teamIndex","pointNow","pointNext"]],
    ["settle", 62, 9, ["refresh","index","team","teamAfter","teamBefore","teamNext","teamIndex","pointNow","pointNext"]],
    ["leader", 62, 9, ["refresh","index","team","teamAfter","teamBefore","teamNext","teamIndex","pointNow","pointNext"]],
    ["idle", 62, 9, ["refresh","index","team","teamAfter","teamBefore","teamNext","teamIndex","pointNow","pointNext"]]
];
'''
ANCHOR = '''private _scenarios = [
    ["pending", 62, 9, ["steady","refresh","route","advance","replace","index","personal","offset","team"]],
    ["settle", 62, 9, ["steady","refresh","route","advance","replace","index","personal","offset","team"]],
    ["out", 62, 9, ["steady","refresh","route","advance","replace","index","personal","offset","team"]],
    ["late", 62, 9, ["steady","refresh","route","advance","replace","index","personal","offset","team"]]
];
'''
PENDING = '''private _scenarios = [
    ["pending", 62, 9, ["steady","personal","personal","team","offset","steady","personal","team","offset"]],
    ["immediate", 62, 9, ["steady","personal","personal","team","offset","steady","personal","team","offset"]],
    ["settle", 62, 9, ["steady","personal","personal","team","offset","steady","personal","team","offset"]],
    ["partnerOnly", 62, 9, ["steady","personal","personal","team","offset","steady","personal","team","offset"]]
];
'''
EXCHANGE = '''private _scenarios = [
    ["revision", 62, 9, ["edit","partner","leader","assignAway","assignOffset","assignBack","partnerPoint","teamBack","appoint"]],
    ["recheck", 62, 9, ["edit","partner","leader","assignAway","assignOffset","assignBack","partnerPoint","teamBack","appoint"]]
];
'''

CLOSING = '''private _scenarios = [
    ["recheck", 62, 9, ["teamNow","privateNow","cross","stop","lock","hold","switch","clear","another"]],
    ["rivals", 62, 9, ["smoke","vanish","smoke","vanish","smoke","vanish","smoke","vanish","smoke"]]
];
'''

LATE = '''if (_elapsed >= 0.45 && { !("challenge" in _st) }) then {
            _st set ["challenge",true];
            if (_name == "recheck") then {
                _u setVariable ["BCT_launchCase",["ordinary",_role,{
                    params ["_u","_role"];
                    [_u,_role,true] call CP_supersede;
                }]];
            } else {
                deleteVehicle (_st get "wall");
                private _before = [_u,"smoke"] call bcombat_fnc_find_throwable;
                if (_role == "vanish") then {
                    {
                        if (([_x select 0] call bcombat_fnc_throwable_class) == "smoke") then {
                            _u removeMagazines (_x select 0);
                        };
                    } forEach throwables _u;
                };
                [_u,"smokeOptions",[_before,[_u,"smoke"] call bcombat_fnc_find_throwable]] call CR_event;
            };
        };
        if (_name == "recheck" && { _elapsed >= 1.6 } && { !(_u getVariable ["CP_intervened",false]) }) then {
            [_u,_role] call CP_supersede;
        };
        '''

REGROUP = '''private _scenarios = [
    ["second", 96, 9, ["away","back","back","pointBack","pointBack","offsetBack","offsetBack","samePoint","otherPoint"]],
    ["control", 96, 9, ["away","back","back","pointBack","pointBack","offsetBack","offsetBack","samePoint","otherPoint"]]
];
'''

RETURNING = '''private _scenarios = [
    ["second", 96, 9, ["away","away","instant","next","personal","offset","team","apart","again"]],
    ["control", 96, 9, ["away","away","instant","next","personal","offset","team","apart","again"]]
];
'''

CYCLE = '''private _scenarios = [
    ["second", 96, 9, ["away","away","away","personal","personal","personal","offset","apart","again"]],
    ["control", 96, 9, ["away","away","away","personal","personal","personal","offset","apart","again"]]
];
'''

SEPARATION = '''private _scenarios = [
    ["second", 96, 9, ["away","away","away","personal","personal","offset","apart","again","team"]],
    ["control", 96, 9, ["away","away","away","personal","personal","offset","apart","again","team"]],
    ["inherit", 71, 9, ["acting","acting","acting","matePrivate","matePrivate","mateOffset","later","oldStop","oldPoint"]],
    ["untouched", 71, 9, ["acting","acting","acting","matePrivate","matePrivate","mateOffset","later","oldStop","oldPoint"]]
];
'''

STREETS = '''[worldName, "Altis", "town world"] call BCT_assertEqual;
private _scenarios = [
    ["streetsA", 87, 4, ["patrol","patrol","patrol","patrol"]],
    ["streetsB", 87, 4, ["patrol","patrol","patrol","patrol"]]
];
'''


def altis_worker(argv, **opts):
    """Only the mounted mission suffix changes. The configured template must match."""
    args = list(argv)
    tail = ":/arma3/server/mpmissions/bcombat_test.VR.pbo:ro"
    idx, = (i for i, value in enumerate(args) if str(value).endswith(tail))
    args[idx] = args[idx][:-len(tail)] + tail.replace(".VR.", ".Altis.")
    return subprocess.Popen(args, **opts)


def altis_config():
    cfg = runner.SERVER_CFG_PATH.read_bytes()
    if cfg.count(b"bcombat_test.VR") != 1:
        raise ValueError("server template changed")
    return cfg.replace(b"bcombat_test.VR", b"bcombat_test.Altis")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("panel", choices=sorted(PANELS))
    parser.add_argument("base", choices=PINS)
    parser.add_argument("head", choices=PINS)
    parser.add_argument("scenarios", help="scenario filter or all")
    parser.add_argument("-k", help="benchmark filter for stock runs")
    parser.add_argument("--repeat", type=int, default=1)
    parser.add_argument("-j", type=int, default=1)
    parser.add_argument("--prepare", action="store_true", help="check the mission without launching servers")
    args = parser.parse_args()
    os.chdir(ROOT)
    paths = ("tools", "addons", ".hemtt")
    if runner._git("diff", "--name-only", BASE, "--", *paths) or runner._git(
            "status", "--porcelain", "-uall", "--", *paths):
        parser.error("runtime or harness drift from cfe2799")
    with tempfile.TemporaryDirectory() as tmp:
        mission = Path(tmp) / "mission"
        wire(args.panel, mission)
        print("Mission", runner.artifacts.tree_digest(mission), flush=True)
        if args.panel in ALTIS:
            cfg = Path(tmp) / "server.cfg"
            cfg.write_bytes(altis_config())
            runner.SERVER_CFG_PATH = cfg
            runner.subprocess = SimpleNamespace(**vars(subprocess))
            runner.subprocess.Popen = altis_worker
            print("Altis configuration", runner.artifacts.file_digest(cfg))
        if args.prepare:
            return 0
        runner.MISSION_SRC_DIR = mission
        runner.INIT_SERVER_PATH = mission / "initServer.sqf"
        if args.panel in ONE_SCENARIO:
            runner.plan_bench_repeats = independent_servers
        runner.load_bench_scenarios = functools.partial(runner.load_bench_scenarios, mission_dir=mission)
        opts = []
        if args.panel != "stock":
            opts += ["-k", "bench_" + args.panel]
        elif args.k:
            opts += ["-k", args.k]
        if args.scenarios != "all":
            opts += ["--scenario", args.scenarios]
        return runner.main(["ab", "--base", PINS[args.base], "--head", PINS[args.head],
                            "--repeat", str(args.repeat), "-j", str(args.j), *opts])


if __name__ == "__main__":
    sys.exit(main())
