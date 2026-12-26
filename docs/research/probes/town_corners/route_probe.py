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
