// Eye line probe: how steady are the two sight checks that test_lean ("view") and test_edge_response ("complete") read
// once, three seconds after a wall appears between a kneeling soldier and a standing enemy 75 m north of it?
//
// 25 sites, one after the other in BCT_eyeRounds rounds, on the ground those tests use. Lanes alternate between the
// "view" place, 2.72 m along the wall (his neutral eye should see past its end), and the "complete" place, 1.39 m along it
// (the wall should hide the enemy). From the wall on, every frame for BCT_eyeSpan seconds: the visibility of the perceived
// point from his eye, the age of his sighting and the height of the perceived point. Logged at three seconds, and at
// every change of the answer with what the ray met.
private _saved = [bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_halt_cover];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
private _rounds = missionNamespace getVariable ["BCT_eyeRounds", 3];
private _span = missionNamespace getVariable ["BCT_eyeSpan", 6];
BCT_eyeRead = {
	params ["_u", "_e"];
	private _raw = _u targetKnowledge _e;
	private _point = ([_u, _e] call bcombat_fnc_get_threat_anchor) select 1;
	private _eye = eyePos _u;
	private _vis = if (_point isEqualTo []) then { -1 } else { [_u, "VIEW", _e] checkVisibility [_eye, _point] };
	[_vis, _eye, _point, _raw]
};
for "_round" from 1 to _rounds do {
	private _lanes = [];
	private _all = [];
	for "_i" from 0 to 24 do {
		private _case = ["view", "complete"] select (_i mod 2);
		private _base = [1060 + 1725 * (_i mod 5), 1050 + 1725 * floor (_i / 5), 0];
		private _pos = _base vectorAdd ([[2.72, -1.9, 0], [1.39, -2.45, 0]] select (_i mod 2));
		private _u = [west, _pos] call BCT_spawnUnit;
		private _e = [east, _base vectorAdd [0, 75, 0]] call BCT_spawnUnit;
		{
			_x allowDamage false;
			_x allowFleeing 0;
			_x disableAI "PATH";
			_x disableAI "AUTOCOMBAT";
			(group _x) setBehaviour "COMBAT";
			(group _x) setCombatMode "BLUE";
		} forEach [_u, _e];
		_u setPosATL _pos;
		_u setDir 0;
		_u setUnitPosWeak "Middle";
		_u setVariable ["bcombat_stance", "Middle"];
		_e setUnitPos "UP";
		_e setDir 180;
		doStop _u;
		[group _u] call bcombat_fnc_group_halt_state;
		_lanes pushBack [_i, _case, _u, _e, _base, [-1, ""]];
		_all append [_u, _e];
	};
	{ [_x, 8] call BCT_waitUnitInit; } forEach _all;
	private _ready = [{
		_lanes findIf {
			_x params ["", "", "_u", "_e"];
			currentCommand _u != "STOP" || { animationState _u != "amovpknlmstpsraswrfldnon" }
				|| { ([_u, _u targetKnowledge _e] call bcombat_fnc_opening_age) < 0 }
		} < 0
	}, 14] call BCT_waitUntil;
	private _t0 = time;
	isNil {
		{
			_x params ["", "", "_u", "_e", "_base"];
			private _wall = createVehicle ["Land_CncWall4_F", _base, [], 0, "CAN_COLLIDE"];
			_wall setDir 0;
			_wall setPosATL _base;
			_all pushBack _wall;
			private _epoch = ([group _u] call bcombat_fnc_group_halt_state) select 1;
			private _at = getPosATL _u;
			[_u, _at, "halt", _epoch] call bcombat_fnc_cover_begin;
			[_u, _u, _at, []] call bcombat_fnc_cover_claim_move;
			[_u, "move", ["STOP", _at]] call bcombat_fnc_owner_note_issued;
			[_u] call bcombat_fnc_cover_end_move;
			[_u, time + 4, time + 60, 4, _e] call bcombat_fnc_cover_hold_begin;
		} forEach _lanes;
	};
	diag_log format ["[eye] round %1 ready=%2 t0=%3 fps=%4", _round, _ready, _t0, diag_fps toFixed 0];
	private _late = false;
	while { time < _t0 + _span } do {
		private _at3 = !_late && { time >= _t0 + 3 };
		if (_at3) then { _late = true; };
		isNil {
			{
				_x params ["_i", "_case", "_u", "_e", "_base", "_state"];
				([_u, _e] call BCT_eyeRead) params ["_vis", "_eye", "_point", "_raw"];
				private _sees = parseNumber (_vis > bcombat_visibility_threshold);
				if (_at3 || { _sees != (_state select 0) }) then {
					private _met = if (_point isEqualTo []) then { [] } else {
						(lineIntersectsSurfaces [_eye, _point, _u, objNull, true, 3, "VIEW", "NONE"]) apply { [(_x select 0) distance _eye toFixed 2, typeOf (_x select 2), (_x select 2) == _e] }
					};
					diag_log format ["[eye] %1", [_round, _i, _case, ["change", "at3"] select _at3, (time - _t0) toFixed 3, _vis toFixed 2,
						(_eye vectorDiff (AGLToASL _base)) apply { _x toFixed 2 }, _point apply { _x toFixed 2 }, (time - (_raw select 2)) toFixed 3, (_raw select 6) apply { _x toFixed 2 },
						animationState _u, animationState _e, (getPosASL _e) apply { _x toFixed 2 }, _met]];
					_state set [0, _sees];
				};
			} forEach _lanes;
		};
		sleep 0.001;
	};
	{ deleteVehicle _x; } forEach _all;
	sleep 1;
};
BCT_eyeRead = nil;
_saved params ["_a", "_b", "_c"];
bcombat_degradation_distance = _a;
bcombat_allow_initiative = _b;
bcombat_allow_halt_cover = _c;
[true, "eye line probe ran"] call BCT_assertTrue;
