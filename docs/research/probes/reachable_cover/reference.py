"""Small exhaustive Evade reference. Only for non-dispatch missions on the fixed inputs."""
from design import ROOT, HERE
from overlay import definition, once, selector


def reference():
    src = (ROOT / "addons/main/lib/cover.sqf").read_text()
    # Expand only the original pool. House slots and the defilade gate retain their contracts.
    collect = definition(src, "cover_collect")
    where = 'private _eval = [_x select 1, true,'
    collect = once(collect, where, 'private _rcLocal = [];\n\t\t\t' + where)
    block = collect.index(where)
    main, remainder = collect[:block], collect[block:]
    push = "_finalists pushBack [_score, _ret];"
    # Only replace the bounded hard-object loop, leaving any terrain fallback as collected.
    if remainder.count(push) != 2:
        raise ValueError("Outdoor reduction drift")
    remainder = remainder.replace(push, """
        if (_rcAllPoints && { _rcLocal isNotEqualTo [] }) then {
            _finalists append _rcLocal;
        } else { _finalists pushBack [_score,_ret] };""", 1)
    collect = main + remainder
    evaluate = definition(src, "cover_evaluate")
    # Force all eligible routes on the same ordered list, including earlier losers.
    if evaluate.count("bcombat_cover_path_finalists") != 2:
        raise ValueError("Unexpected route cap")
    evaluate = evaluate.replace("bcombat_cover_path_finalists","(count _options)")
    evaluate = once(evaluate,'if (_bound < _best) then { break };', '')
    body = selector(False).decode()
    body = once(body,'private _rcState = [0,1];',
                'private _rcState = [0,[1,16] select _rcAllObjects];')
    body = once(body,'_rcState set [1,0];',
                '_rcState set [1,(_rcState select 1)-1]; RC_expanded pushBack ((getPosASL _obj) vectorDiff _unitASL);')
    body = once(body,'if (isNil "_rcArm" || { _rcArm == "A" && { !RC_detail } })',
                'if (isNil "_rcArm")')
    body = once(body,'if (!_rcKeep) then { continue };',"""
        if (!_rcKeep) then { continue };
        if (_rcIndex >= 0 && { _rcVerify }) then {
            RC_auditPlans = RC_auditPlans + 1;
            if !([_unit,_enemy,_candAGL,_threatASL,_unitASL] call RC_reachable) then { continue };
            RC_auditPass = RC_auditPass + 1;
        };
        if (_rcAllPoints) then {
            _rcLocal pushBack [_score, [_candAGL,_obj,2,createHashMapFromArray [
                ["class",_class],["height",_heightClass],["threatASL",_threatASL],
                ["parts",+_parts],["rcIndex",_rcIndex],["adjustment",_rcChange]]]];
        };
    """)
    mark = 'if (isNil "_bestCandidate") exitWith { nil };'
    body = once(body,mark,"""
        if (_rcAllPoints && { !isNil "_bestCandidate" }) then {
            private _promoted = ((_bestCandidate select 3) get "rcIndex") >= 0;
            {
                private _m = (_x select 1) select 3;
                // Conditional correction is active only when an added point leads locally.
                private _delta = if (_promoted || { (_m get "rcIndex") >= 0 }) then { _m get "adjustment" } else { 0 };
                (_m get "parts") pushBack _delta;
                _x set [0,(_x select 0)+_delta];
                _m set ["score",_x select 0];
            } forEach _rcLocal;
            _rcLocal = _rcLocal select { _x select 0 > 0 };
        };
    """+mark)
    return (body + "\nbcombat_fnc_cover_collect = " + collect +
            "RC_budget = bcombat_fnc_cover_evaluate;\nRC_all = " + evaluate).encode()
