"""Keep the original cue, wall and actor code, but observe both complete paths at policy cadence."""


def instrument(original, field, watch):
    def change(old, new):
        nonlocal original
        if original.count(old) != 1:
            raise ValueError("pressure fixture drift: " + old)
        original = original.replace(old, new)

    marker = "private _saved = "
    change(marker, 'call compile preprocessFileLineNumbers "bench\\policy_watch.sqf";\n' +
           'private _inherit = false;\n' + marker)
    # Remove just the unused scenarios. The original code dispatches
    # the same cues and gives each team the original timing and inventory.
    for name in ("paired", "private", "window", "alternatives"):
        line, = [s for s in original.splitlines(True) if s.startswith('\t["' + name + '", ')]
        change(line, "")
    change("[_x,_team,_v] call CR_init", "[_x,_team,_v,0] call CP_setup")
    change('[_u,"start",[_name,_role,_start,_north,_turn,_goal,_keep,[_team] call CR_roster]]',
           '[_u,"start",[_role,_north,_turn,_goal,_keep,false,[_team] call CR_roster]]')
    change('(_x getVariable "CR_record") set ["focus",_start];',
           '(_x getVariable "CR_record") set ["clock",_start]; (_x getVariable "CR_record") set ["focus",_start];')
    change('[_u,"sample",', '[_u,"roster",')
    # Reuse all the existing observer fields and the end-of-mission
    # measurement, including one atomic snapshot before any output.
    suffix = original[original.index("} forEach _scenarios;"):]
    original = original[:original.index("			if (_t < _stop) then {")] + '''
			if (_t >= _stop && { !("lull" in _st) }) then {
				_st set ["lull",true];
				{ [_x,"lull"] call CP_mark; } forEach _team;
				if (!isNull _v) then { deleteVehicle _v; };
			};
			{ [_x,_v,_now,_t < _stop] call CP_sample; } forEach _team;
			if (_t >= 6 && { !("snapshot" in _st) }) then {
				_st set ["snapshot",true];
				[_u,"snapshot"] call CP_mark;
			};
			if (_t >= _edit && { !("from" in _st) }) then {
				isNil {
					_st set ["from",_team apply {getPosATL _x}];
					_st set ["personal",false];
					_st set ["keep",_keep];
					{ [_x,"edit"] call CP_mark; } forEach _team;
					private _g = group _u;
					[_g,currentWaypoint _g] setWaypointPosition [_turn,0];
					_st set ["final",waypointPosition [_g,currentWaypoint _g]];
					[_u,"turn",[_turn,_st get "final"]] call CR_event;
				};
			};
		} forEach _teams;
		_t >= _edit + 20
	};
	call CR_restore;
''' + field[field.index("// Take positions, gains"): ] + suffix
    change('_x params ["_team","","_role","_north","_turn","_goal","_st"];',
           '_x params ["_team","","_role","_north","_turn","_goal","","_st"];')
    change('[_name,_id,_metrics] call BCB_emit;', '''private _r = _u getVariable "CR_record";
		private _cue = _r getOrDefault ["cue",[]];
		_metrics pushBack ["focus",_r get "focus"];
		{ _metrics pushBack [_x,if (_cue isEqualTo []) then {"na"} else {parseNumber (_cue select _forEachIndex)}]; }
			forEach ["open","alone","aligned","opener","fresh","cover","admitted","throttled"];
		[_name,_id,_metrics] call BCB_emit;''')
    # A second actual start must qualify from scratch, even if it
    # happens to be close enough to the first destination.
    point = 'if (_issue isNotEqualTo []) then {'
    if watch.count(point) != 1:
        raise ValueError("unclear issue attribution")
    watch = watch.replace(point, '''if (count _issues != (_r getOrDefault ["lastIssue",0])) then {
			_r set ["lastIssue",count _issues];
			_r deleteAt "nearSince";
		};
		''' + point)
    return original, watch
