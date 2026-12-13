"""Construct only the opt-in mission overlay. All sources are read from the fixed candidate."""
from pathlib import Path
import re


def body(module, name):
    text = Path(f"addons/main/lib/{module}.sqf").read_text()
    start = text.index(f"bcombat_fnc_{name} = {{")
    return text[start:text.index("\n};", start) + 3]


def once(text, old, new):
    if text.count(old) != 1:
        raise ValueError(f"Unexpected observation site {old}")
    return text.replace(old, new)


def alternatives():
    # Local copies avoid warming two caches or rewriting live reservations.
    ranges = body("weapons", "weapon_max_range").replace("bcombat_fnc_weapon_max_range", "BMD_range")
    ranges = re.sub(r"^\s*bcombat_cache_\w+ set .*;", "", ranges, flags=re.M)
    reservations = body("cover", "cover_blacklist_purge").replace("bcombat_fnc_cover_blacklist_purge", "BMD_readList")
    reservations = once(reservations, '_grp setVariable ["bcombat_cover_blacklist", _filtered];', "")
    peek = body("cover", "cover_find_peek_pos").replace("bcombat_fnc_cover_find_peek_pos", "BMD_peek")
    peek = once(peek, "call bcombat_fnc_cover_blacklist_purge", "call BMD_readList")

    # Extract permission and geometry only. Never run the live picker, its writes or a dispatch.
    source = body("initiative", "initiative_try")
    guard = source[source.index("\tparams"):source.index('\t_state = [time,')]
    guard = guard.replace('exitWith { "" }', 'exitWith { ["permission"] }', 1)
    guard = guard.replace('exitWith { "" }', 'exitWith { ["guard"] }', 1)
    guard = once(guard, "private _bold = [_unit] call bcombat_fnc_initiative_disposition;", '''
    if (!isNil { _unit getVariable "bcombat_grenade_evade" }) exitWith { ["unknown grenade"] };
    private _bold = _unit getVariable "bcombat_disposition";
    if (isNil "_bold") exitWith { ["unknown disposition"] };''')
    guard = once(guard, "[_unit] call bcombat_fnc_initiative_lull", "bcombat_initiative_lull * (1.5 - _bold)")
    guard = once(guard, 'private _state = _unit getVariable', 'private _state = +(_unit getVariable')
    guard = once(guard, '[-1e6, 0, ""]];', '[-1e6, 0, ""]]);')
    guard = once(guard, "call bcombat_fnc_weapon_max_range", "call BMD_range")
    for reason in ("pressure", "clock", "target", "anchor", "distance"):
        guard = guard.replace('exitWith { "" }', f'exitWith {{ ["{reason}"] }}', 1)
    check = source[source.index("\tprivate _grp = group _unit;"):source.index("\t\tif (_idx >= 0")]
    weights = source[source.index("\tprivate _canMove"):source.index("\tif (_shiftScore >")]
    copy = "\n".join([ranges, reservations, peek, "BMD_alternatives = {", guard,
                      'private _open = ""; private _direct = false;', check, '''
        if (_idx >= 0) then {
            _open = _stances select _idx;
            private _eye = _baseASL vectorAdd [0,0,(bcombat_stance_heights get _open) select 1];
            _direct = ([_unit,"VIEW",_target] checkVisibility [_eye,aimPos _target]) > bcombat_visibility_threshold;
        };
    };''', weights, '''
    private _spot = [];
    private _expected = "fire";
    if (_open == "") then {
        if (_shiftScore > _burstScore) then {
            _spot = [_unit,_threatASL,_target,6] call BMD_peek;
        };
        _expected = switch (true) do {
            case (_spot isNotEqualTo []): { "shift" };
            case (_burstScore > 0): { "suppress" };
            case (_fails >= 1 && { [_unit,_engineAttack] call bcombat_fnc_initiative_can_handback }): { "handback" };
            default { "" };
        };
    };
    ["attempt",netId _target,_open,_direct,_canBurst,_spot,_expected,_canMove,_fails,_lull,_dist,
        ([_unit,_target] call bcombat_fnc_get_target_knowledge) select 1]
};'''])
    uncommented = re.sub(r"//.*", "", copy)
    if re.search(r"\b(setVariable|random|spawn|doTarget|doMove|doFollow|set)\b|_fnc_\w*try\b|_fnc_task_set", uncommented):
        raise ValueError("Write, live proposal or dispatch in observation code")
    return copy


def generate():
    return (alternatives() + '\n' + Path(__file__).with_name("events.sqf").read_text() +
            '\n' + observe_sweep()).encode()


def observe_sweep():
    tick = body("maintenance", "maintenance_tick")
    tick = once(tick, "maintenance_tick = {", "maintenance_tick = {\nBMD_sweep = BMD_sweep + 1;")
    tick = once(tick, "private _releasedNow = false;", '''
        [_unit,"enter",[[_unit] call BMD_plan,[_unit] call BMD_ownership]] call BMD_record;
        private _releasedNow = false;''')
    tick = once(tick, "if (!_releasedNow) then {", '''
        [_unit,_enemy,_holdingCover,"before",_releasedNow] call BMD_front;
        if (!_releasedNow) then {''')
    tick = once(tick, "if (_free) then {", '''
        [_unit,"recovery",[_free,[_unit] call BMD_plan]] call BMD_record;
        if (_free) then {''')
    tick = once(tick, "[_unit, _enemy, _holdingCover] call bcombat_fnc_halt_try;", '''
        [_unit,_enemy,_holdingCover,"choice",_releasedNow] call BMD_front;
        private _mdHalt = [_unit, _enemy, _holdingCover] call bcombat_fnc_halt_try;
        [_unit,"halt",[_mdHalt,[_unit] call BMD_ownership,_unit getVariable ["bcombat_halt_next",-1]]] call BMD_record;''')
    tick = once(tick, "[_unit, _enemy, _holdingCover] call bcombat_fnc_initiative_try;", '''
        private _mdIni = [_unit, _enemy, _holdingCover] call bcombat_fnc_initiative_try;
        [_unit,"initiative",[_mdIni,[_unit] call BMD_ownership,+(_unit getVariable ["bcombat_initiative",[]])]] call BMD_record;''')

    recover = body("maintenance", "unstuck_unit")
    for instruction, tag in [("doFollow _follow", "regroup"), ("doMove _destPos", "retry"),
                             ("doFollow _fl", "sentinel"), ("doFollow _fl", "near")]:
        site = f"_unit {instruction};"
        recover = recover.replace(site, f'[_unit,"issued",["{tag}",[_unit] call BMD_plan]] call BMD_record; '
                                  f"_unit  {instruction};", 1)
    if recover.count('"issued"') != 4:
        raise ValueError("Recovery changed")

    route = body("movement", "move_team")
    for actor, site, tag in [("_unit", "doMove _pos", "chase"), ("_follower", "doFollow _unit", "follow")]:
        command = f"{actor} {site};"
        route = once(route, command, f'[{actor},"issued",["{tag}",[{actor}] call BMD_plan]] call BMD_record; ' + command)

    # Read only after the real group check, search, and attempt write respectively.
    halt = body("halt", "halt_try")
    halt = once(halt, "if (!_halted ||", '''
    [_unit,"epoch",[_halted,_epoch,+(group _unit getVariable ["bcombat_halt",[]])]] call BMD_record;
    if (!_halted ||''')
    halt = once(halt, "call bcombat_fnc_find_cover_pos;", '''call bcombat_fnc_find_cover_pos;
    [_unit,"searched",[_unit getVariable "bcombat_halt_next",_intent,_gap,_area,
        if (isNil "_cover") then {[]} else {_cover select 0},
        if (isNil "_cover") then {-1} else {_unit distance2D (_cover select 0)}]] call BMD_record;''')
    site = 'if !([_unit, "bcombat_fnc_task_move_to_cover"'
    halt = once(halt, site, '[_unit,_enemy,_holdingCover,"offer",_releasedNow] call BMD_front;\n    ' + site)
    initiative = body("initiative", "initiative_try")
    initiative = once(initiative, '_unit setVariable ["bcombat_initiative", _state];', '''
    _unit setVariable ["bcombat_initiative", _state];
    [_unit,"attempt",[+_state,netId _target,_lull,_bold,_dist,_lastActivity]] call BMD_record;''')
    initiative = once(initiative, "if (_idx >= 0 &&", '''
        [_unit,"opening",[_idx,_canBurst,_stances]] call BMD_record;
        if (_idx >= 0 &&''')
    initiative = once(initiative, "call bcombat_fnc_cover_find_peek_pos;", '''call bcombat_fnc_cover_find_peek_pos;
        [_unit,"peek",[+_spot]] call BMD_record;''')
    return "\n".join([recover, route, halt, initiative, tick])
