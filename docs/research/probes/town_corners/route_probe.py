"""Mission-only taps on the current cover observer and the live probes."""
from pathlib import Path

HERE = Path(__file__).resolve().parent


def replace(text, old, new):
    if text.count(old) != 1:
        raise ValueError(f"unexpected probe site {old}")
    return text.replace(old, new)


def instrument(source, diagnostic):
    text = source.decode()
    for marker, extra in [
        ('private _kind = _ret call HW_place;', '[_id,_u,_ret] call WR_open;'),
        ('if (_tag == "CLOSE" && { _id in HW_runs }) exitWith {', '_id call WR_close;'),
        ('HW_frame = {', 'call WR_tick;'),
        ('TC_stop = {', 'call WR_restore;'),
        ('HW_count = 0;', 'call WR_install;'),
    ]:
        text = replace(text, marker, marker + "\n\t" + extra)
    text = replace(text, 'private _blocked = _kind == "wall" &&', 'private _blocked = _ret isNotEqualTo [] &&')
    text += '\nWR_diagnose = ' + str(diagnostic).lower() + ';\n'
    if diagnostic:
        hop = (HERE.parents[3] / "addons/main/lib/hop.sqf").read_text()
        start = hop.index("bcombat_fnc_hop_corner = {")
        corner = hop[start:hop.index("\n};", start) + 3]
        corner = replace(corner, "bcombat_fnc_hop_corner = {", "WR_corner = {")
        # Count mutually exclusive first rejections of bends. Leave the
        # original short circuit and the budget for full probes intact.
        marker = 'if (_l1 >= 0.8'
        corner = replace(corner, marker, '''private _wrIndex = switch (true) do {
                case (_l1 < 0.8 || { _l2 < 0.8 }): { 0 };
                case (_l1 + _l2 > _maxDist): { 1 };
                case (_l1 + _l2 > _maxTotal): { 2 };
                case (_turn > bcombat_hop_corner_turn): { 3 };
                default { 4 };
            };
            _wrBends set [_wrIndex,(_wrBends select _wrIndex) + 1];
            ''' + marker)
        corner = replace(corner, '\n\t_found\n', '\n\t_wrBends set [5,_tried];\n\t_found\n')
        text += corner + '\n'
        # On "blocked" alone, replay only the read-only last sweep. The
        # prefix of hop_check also issues animation commands. Never copy it.
        start = hop.index('private _ahead = (_hop get "slide")', hop.index("bcombat_fnc_hop_check = {"))
        tail = hop[start:hop.index("\n};", start)]
        if tail.count('exitWith { "blocked" }') != 2 or "playMove" in tail:
            raise ValueError("unexpected live lane check")
        tail = tail.replace('exitWith { "blocked" }', 'exitWith { "man" }', 1)
        tail = tail.replace('exitWith { "blocked" }', 'exitWith { "box" }')
        text += 'WR_lane = { params ["_unit","_hop","_dist","_target","_last"]; private _state = animationState _unit;\n'
        text += tail.replace('["", "blocked"]', '["uncertain", "ray"]') + '\n};\n'
    return (text + (HERE / "route_trace.sqf").read_text()).encode()


def stride_observer(steps=False):
    """Tap the three checks in memory. Never feed a replay back into the move."""
    source = (HERE.parents[3] / "addons/main/lib/hop.sqf").read_text()
    passages = (HERE / "passages.sqf").read_text()
    trace = passages[:passages.index("HE_flags = {")]
    trace = replace(trace, '_seen pushBack _key;', '''_seen pushBack _key;
        if (_layer in ["GEOM","plane"]) then {
            [_record,_count,_o,_layer] call SR_contact;
        };''')
    trace = replace(trace, '} forEach _thin;', '''} forEach _thin;
    (_record select 8) set ["prev",_record call SR_motion];''')
    blocks = [trace, (HERE / "released.sqf").read_text()]
    for name, args, tap in [
        ("probe", '_unit, _toASL, _boxes, velocity _unit',
         'SR_probes set [hashValue _unit, [_plan, [{args}] call SR_judge]];'),
        ("start", '_unit, _plan get "dest", _plan get "boxes", velocity _unit',
         'private _srStart = [{args}] call SR_judge;'),
        ("check", '_unit, _hop get "dest", _hop get "boxes", velocity _unit',
         '[_hop, [{args}] call SR_judge] call SR_watch;'),
    ]:
        symbol = f"bcombat_fnc_hop_{name} = {{"
        start = source.index(symbol)
        fn = source[start:source.index("\n};", start) + 3]
        fn = replace(fn, symbol, f"SR_{name} = {{")
        guard = 'if (bcombat_dev_body && {'
        if f'!([{args}] call bcombat_fnc_hop_stride_clear)' not in fn:
            raise ValueError(f"unexpected {name} check")
        fn = replace(fn, guard, tap.format(args=args) + "\n    " + guard)
        if name == "start":
            marker = '_unit setVariable ["bcombat_hop", _hop];'
            fn = replace(fn, marker, marker + '\n    [_unit,_plan,_hop,_srStart] call SR_begin;')
        if name == "check":
            # The existing watch owns braking. Only record the branch
            # it selected, even when the replay would disagree.
            old = 'exitWith { "blocked" };'
            if fn.count(old) != 4:
                raise ValueError("unexpected braking branches")
            for cause in ("takeover", "stride", "man", "box"):
                extra = ",_ahead" if cause == "box" else ""
                fn = fn.replace(old, f'exitWith {{ [_hop,"{cause}"{extra}] call SR_block; "blocked" }};', 1)
            marker = '["", "blocked"] select _blocked'
            fn = replace(fn, marker, 'if (_blocked) then { [_hop,"ray"] call SR_block; };\n    ' + marker)
        blocks.append(fn)
    if steps:
        symbol = "bcombat_fnc_hop_steer = {"
        start = source.index(symbol)
        steer = source[start:source.index("\n};", start)+3]
        steer = replace(steer, symbol, "ST_steer = {")
        call = "_unit setVectorDir [sin _dir, cos _dir, 0];"
        steer = replace(steer, call, "[_unit,_hop,_dir,_bearing] call ST_request; " + call)
        blocks.extend([steer, (HERE / "steps.sqf").read_text()])
    return "\n".join(blocks).encode()
