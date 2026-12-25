// Where a run to cover of any kind leaves the soldier, and what the ground beside the spot would have offered. It changes
// nothing. Goes in front of a scene of run.py (--extra), or into a scratch build whose XEH_postInit.sqf ends with it.
//
//   [LD] L  at the hold: number, soldier, time, trigger, how he came, its note, stance, metres left at the last order, how
//           far he stands past the spot along his last leg and to the right of it, the stride of his run (-1 without a
//           hop), the class and height of the cover, the object, and four answers of the mod's own cover test (1 screened)
//           against the threat the cover was chosen for: at his place 0.6 m up, left, middle and right shoulder and 1 m up
//           in the middle; the same at the spot; 0.6 m up for both shoulders at the spot moved along his last leg by -0.8
//           to 0.8 m in steps of 0.1; then the enemies who know of him, how many of them have a line to 0.6 m above his
//           place, and to 0.6 m above the spot
//   [LD] S  a second later: number, stance, metres from where he held, the answers at his place, enemies as above
//   [LD] E  ten seconds later: number, alive, hits since the hold, rounds since the hold
LD_n = 0;
LD_far = -0.8;
LD_answers = {
	params ["_unit", "_at", "_threat", "_heights", ["_shoulders", [-0.2, 0, 0.2]]];
	private _dir = _at getDir _threat;
	private _across = [cos _dir, -(sin _dir), 0];
	private _text = "";
	{
		private _height = _x;
		{
			_text = _text + str parseNumber (([_at vectorAdd (_across vectorMultiply _x), _height, _threat, _unit, objNull] call bcombat_fnc_close_cover_probe) select 0);
		} forEach ([_shoulders, [0]] select (_height > 0.6));
	} forEach _heights;
	_text
};
LD_foes = {
	params ["_unit", "_places"];
	private _foes = allUnits select { alive _x && { [side group _x, side group _unit] call BIS_fnc_sideIsEnemy } && { _x knowsAbout _unit > 0 } };
	private _seen = { private _at = _x; { ([_x, "FIRE", _unit] checkVisibility [eyePos _x, _at vectorAdd [0, 0, 0.6]]) > 0.5 } count _foes };
	([count _foes] + (_places apply _seen)) joinString "|"
};
LD_land = {
	params ["_unit"];
	private _threat = (_unit getVariable ["bcombat_cover_meta", []]) param [4, []];
	if (_threat isEqualTo [] || { !alive _unit }) exitWith {};
	LD_n = LD_n + 1;
	private _n = LD_n;
	private _meta = _unit getVariable "bcombat_cover_meta";
	private _way = _unit getVariable ["LD_way", ["", "", -1]];
	private _hop = _unit getVariable ["LD_hop", []];
	private _place = getPosASL _unit;
	private _spot = _way param [3, _place];
	private _from = _unit getVariable ["LD_from", _place];
	private _stride = -1;
	if ((_way select 0) == "direct hop" && { _hop isNotEqualTo [] }) then {
		_hop params ["_dest", "_path", "_step"];
		_spot = _dest;
		// The way holds every end of a leg but not where he set out.
		_from = if (count _path < 2) then { _unit getVariable ["LD_hopFrom", _place] } else { _path select -2 };
		_stride = _step;
	};
	private _dir = if (_from distance2D _spot > 0.3) then { _from getDir _spot } else { getDir _unit };
	private _ahead = [sin _dir, cos _dir, 0];
	private _off = _place vectorDiff _spot;
	private _line = "";
	for "_i" from 0 to 16 do {
		private _at = _spot vectorAdd (_ahead vectorMultiply (LD_far + 0.1 * _i));
		_line = _line + (["0", "1"] select (([_unit, _at, _threat, [0.6], [-0.2, 0.2]] call LD_answers) == "11"));
	};
	diag_log text format ["[LD] L %1", ([_n, netId _unit, time toFixed 2, [_unit, "trigger", ""] call bcombat_fnc_cover_field, _way select 0, _way select 1, stance _unit, (_way select 2) toFixed 1,
		((_off select 0) * sin _dir + (_off select 1) * cos _dir) toFixed 2, ((_off select 0) * cos _dir - (_off select 1) * sin _dir) toFixed 2, _stride toFixed 2,
		_meta select 2, _meta select 3, typeOf (_meta select 1), [_unit, _place, _threat, [0.6, 1]] call LD_answers, [_unit, _spot, _threat, [0.6, 1]] call LD_answers, _line,
		[_unit, [_place, _spot]] call LD_foes] joinString "|")];
	if (isNil { _unit getVariable "LD_hits" }) then {
		_unit addEventHandler ["Hit", { params ["_unit"]; _unit setVariable ["LD_hits", (_unit getVariable "LD_hits") + 1]; }];
		_unit addEventHandler ["Fired", { params ["_unit"]; _unit setVariable ["LD_shots", (_unit getVariable "LD_shots") + 1]; }];
		_unit setVariable ["LD_hits", 0];
		_unit setVariable ["LD_shots", 0];
	};
	private _base = [_unit getVariable "LD_hits", _unit getVariable "LD_shots"];
	[{ time >= (_this select 0) }, {
		params ["", "_n", "_unit", "_place", "_threat"];
		if (!alive _unit) exitWith {};
		private _now = getPosASL _unit;
		diag_log text format ["[LD] S %1", ([_n, stance _unit, (_now distance2D _place) toFixed 2, [_unit, _now, _threat, [0.6, 1]] call LD_answers, [_unit, [_now]] call LD_foes] joinString "|")];
	}, [time + 1, _n, _unit, _place, _threat]] call CBA_fnc_waitUntilAndExecute;
	[{ time >= (_this select 0) }, {
		params ["", "_n", "_unit", "_base"];
		if (isNull _unit) exitWith {};
		diag_log text format ["[LD] E %1", [_n, parseNumber alive _unit, (_unit getVariable "LD_hits") - (_base select 0), (_unit getVariable "LD_shots") - (_base select 1)] joinString "|"];
	}, [time + 10, _n, _unit, _base]] call CBA_fnc_waitUntilAndExecute;
};
LD_said = bcombat_fnc_owner_log;
bcombat_fnc_owner_log = {
	params ["_unit", "_activity", "_phase", ["_outcome", ""], ["_reason", ""]];
	private _args = _this;
	if (_activity == "cover") then {
		isNil {
			switch (_phase) do {
				case "requested": {
					_unit setVariable ["LD_from", getPosASL _unit];
					_unit setVariable ["LD_way", nil];
				};
				case "moving": {
					private _target = [_unit] call bcombat_fnc_cover_target;
					_unit setVariable ["LD_way", [_outcome, _reason, if (_target isEqualTo []) then { -1 } else { _unit distance2D _target },
						if (_target isEqualTo []) then { getPosASL _unit } else { AGLToASL _target }]];
				};
				case "holding";
				case "arrived": { [_unit] call LD_land; };
			};
		};
	};
	_args call LD_said
};
LD_started = bcombat_fnc_hop_start;
bcombat_fnc_hop_start = {
	params ["_unit"];
	_unit setVariable ["LD_hopFrom", getPosASL _unit];
	_this call LD_started
};
LD_ended = bcombat_fnc_hop_end;
bcombat_fnc_hop_end = {
	params ["_unit", "_hop"];
	private _args = _this;
	_unit setVariable ["LD_hop", [_hop getOrDefault ["dest", getPosASL _unit], +(_hop getOrDefault ["path", []]), _hop getOrDefault ["stride", -1]]];
	_args call LD_ended
};
