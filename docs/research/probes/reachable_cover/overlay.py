"""Compile mission-only variants from a checked v1.26 selector. No task overrides."""
from hashlib import sha256

from design import ROOT, HERE

COVER = "294846439d0f8fbbab4e76a29df2158b69bf262b57348b3353196238bfb5045a"


def once(text, old, new):
    if text.count(old) != 1:
        raise ValueError(f"Expected one {old!r}, found {text.count(old)}")
    return text.replace(old, new)


def definition(blob, name):
    prefix = "bcombat_fnc_" + name + " = "
    if blob.count(prefix) != 1:
        raise ValueError(name)
    return blob.split(prefix)[1].split("\n};", 1)[0] + "\n};\n"


def selector(trace, *, meters=False):
    src = (ROOT / "addons/main/lib/cover.sqf").read_bytes()
    if sha256(src).hexdigest() != COVER:
        raise ValueError("Outdoor baseline changed")
    body = definition(src.decode(), "cover_eval_outdoor")
    begin = "private _bestScore = 0;"
    code = (HERE / "rank.sqf").read_text()
    before, score = code.split("// At each scored point\n")
    body = once(body, begin, before + "\n" + begin)
    chosen = "if (_score > _bestScore) then {"
    body = once(body, chosen, score + "\n" + chosen)
    meta = '_bestCandidate = [_candAGL, _obj, 2, _meta, _score];'
    body = once(body, meta, '_meta set ["rcIndex", _rcIndex];\n\t\t\t' + meta)
    finish = 'if (isNil "_bestCandidate") exitWith { nil };'
    body = once(body, finish, (HERE / "reduce.sqf").read_text() + finish)
    if meters:
        body = once(body, begin, """
        RC_extra set [0,(RC_extra select 0)+_rcOriginal];
        RC_extra set [1,(RC_extra select 1)+(count _candidatePoints - _rcOriginal)];
        RC_extra set [2,(RC_extra select 2)+(diag_tickTime-_rcGenerated)*1000];
        """ + begin)
        for i, marker in enumerate(["private _rcOriginal = count", "private _short = _candASL vectorAdd",
                                    "private _short = _last vectorAdd"], start=3):
            prefix = "private _rcGenerated = diag_tickTime;" if i == 3 else ""
            code = f"{prefix} RC_extra set [{i},1+(RC_extra select {i})];"
            body = body.replace(marker, code + "\n" + marker)
    if trace:
        # Trace early exits *where they occur*, including the incoming low miss.
        a, rest = body.split("private _candASL = _x;")
        guard, b = rest.split("private _parts = [];")
        reasons = ["water", "slope", "outside", "travel", "reserved", "occupied",
                   "space", "exposed", "class"]
        branches = guard.split("continue;")
        if len(branches) != len(reasons) + 1:
            raise ValueError("Unexpected outdoor filters")
        guard = branches[0] + "".join(
            f'_rcRow pushBack "{why}"; continue;' + suffix
            for why, suffix in zip(reasons, branches[1:]))
        body = a + """private _candASL = _x;
        private _rcRow = ["point",_rcId,_rcSerial,_rcObject,_forEachIndex - _rcOriginal,
                          _candASL vectorDiff _unitASL];
        RC_rows pushBack _rcRow;""" + guard + "private _parts = [];" + b
        body = once(body, begin, """
        private _rcObject = _rcState select 0;
        _rcState set [0,_rcObject + 1];
        RC_rows pushBack ["object",_rcId,_rcSerial,_rcObject,typeOf _obj,
            (getPosASL _obj) vectorDiff _unitASL,_dx,_dy,_rcOriginal,count _candidatePoints,_rcEligible];
        """ + begin)
        body = once(body, "// Record score", """
        // Independent diagnostics after the price is fixed. The last metre may meet
        // the contributing object's box, or only another object's envelope.
        private _rcSame = [];
        if (_approachBonus > 0 && { _rcEligible } && { _rcIndex < 0 }) then {
            private _a = _candASL vectorAdd (vectorNormalized (_unitASL vectorDiff _candASL));
            _a set [2,getTerrainHeightASL _a];
            (boundingBoxReal [_obj,"Geometry"]) params ["_mn","_mx"];
            private _single = [[_obj,_mn,_mx,-1e4,1e4]];
            _rcSame = [0,0.4] apply { !([_unit,_a,_candASL,_x,_single,true] call bcombat_fnc_hop_boxes_clear) };
            _rcSame pushBack !([_unit,_a,_candASL,0.4] call bcombat_fnc_hop_boxes_clear);
            private _hit = [_a,0.60,_threatASL,_unit,_enemy] call bcombat_fnc_close_cover_probe;
            _rcSame pushBack ((_hit select 1) == _obj);
        };
        _rcRow append [["route rejected","scored"] select _rcKeep, _heightClass,
            _score, _approachBonus, _rcChange, _rcWhy, _rcCorner, _rcBlocked, _rcLegs,
            _rcShort, _rcPlanMs, _rcBoxMs, _rcMarginMs, _rcSame];
        """)
    else:
        # Remove diagnostic reads from the timing version.
        body = "\n".join(line for line in body.splitlines() if "// timer" not in line)
    terms = definition(src.decode(), "cover_terms")
    terms = once(terms, "\n\t_terms\n", """
    if (count _values > 7) then { _terms set ["access",_values select 7] };
    _terms
""")
    return ("RC_evaluateObject = " + body + "bcombat_fnc_cover_terms = " + terms
            + (HERE / "install.sqf").read_text()).encode()
