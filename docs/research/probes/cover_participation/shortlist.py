"""Insert point logging in an isolated copy, leaving every original guard and score in place."""
from hashlib import sha256
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "reachable_cover"))
from overlay import COVER, definition, once


def render():
    source = (HERE.parents[3]/"addons/main/lib/cover.sqf").read_bytes()
    if sha256(source).hexdigest()!=COVER:
        raise ValueError("e98f9f6 outdoor evaluator changed")
    text = source.decode()
    body = definition(text,"cover_eval_outdoor")
    before,rest = body.split("private _candASL = _x;")
    filters,after = rest.split("private _parts = [];")
    reasons = ["water","slope","area","travel","reservation","occupant","space","exposed","class"]
    blocks = filters.split("continue;")
    if len(blocks)!=len(reasons)+1:
        raise ValueError("new point guard")
    filters = blocks[0]+"".join(f'_cpRow pushBack "{k}"; continue;'+s
                                for k,s in zip(reasons,blocks[1:]))
    body = before + """
        private _candASL = _x;
        private _cpRow = ["point",_cpId,_forEachIndex,typeOf _obj,_candASL vectorDiff _cpBase];
        if (!CP_light) then { CP_rows pushBack _cpRow };
    """ + filters + "private _parts = [];" + after
    match = "if (_score > _bestScore) then {"
    body = once(body,match,"""
        _cpRow append ["priced",_score,_class,_heightClass,_parts];
        if (_score>0 && { _obj==_cpObject }) then {
            _cpPoints pushBack [_score,[_candAGL,_obj,2,createHashMapFromArray [
                ["class",_class],["height",_heightClass],["threatASL",_threatASL],
                ["score",_score],["parts",_parts]
            ]]];
        };
        """ + match)
    full = definition(text,"cover_evaluate")
    if full.count("bcombat_cover_path_finalists")!=2:
        raise ValueError("changed route budget")
    full = full.replace("bcombat_cover_path_finalists","_cpRouteQuota")
    full = once(full,"bcombat_cover_fight_finalists","(count _options)")
    full = once(full,"if (_bound < _best) then { break };","")
    return ("CP_outdoor = "+body+"CP_full = "+full+(HERE/"compare.sqf").read_text()).encode()
