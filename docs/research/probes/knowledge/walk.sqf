// Replace the closing screen and hidden teleport with an ordinary walk behind
// a pre-existing wall. The second leg goes away from the observer, out of sight.
private _all = [];
private _fields = [];
private _bad = 0;
private _sign = [1, -1] select (_case == "mirror");
BCR_shots = 0;
isNil {
	{
		_x params ["_cx", "_cy"];
		private _i = _forEachIndex;
		private _deaf = _i == 2;
		private _addScreen = {
			params ["_xPos", "_yPos"];
			private _wall = createVehicle ["Land_CncWall4_F", [_xPos, _yPos, 0], [], 0, "CAN_COLLIDE"];
			_wall setDir 0;
			_all pushBack _wall;
			_wall
		};
		if (_i != 0) then {
			for "_a" from 8 to 32 step 4 do { [_cx + _a * _sign, _cy + 30] call _addScreen };
		};
		private _screen = [[_cx, _cy + 2] call _addScreen, [_cx, _cy + 4] call _addScreen];
		[_cx + 15 * _sign, _cy + 2] call _addScreen;
		private _observer = [west, [_cx, _cy, 0]] call BCT_spawnUnit;
		_observer setPosATL [_cx, _cy, 0];
		private _separate = [west, [_cx + 15 * _sign, _cy, 0]] call BCT_spawnUnit;
		_separate setPosATL [_cx + 15 * _sign, _cy, 0];
		{
			_x disableAI "MOVE";
			if (_deaf) then { _x disableAI "HEARING" };
			_x setDir (_x getDir [_cx, _cy + 34, 0]);
			_x doWatch [_cx + 8 * _sign, _cy + 34, 1.5];
		} forEach [_observer, _separate];
		private _subject = [east, [_cx, _cy + 34, 0]] call BCT_spawnUnit;
		_subject setPosATL [_cx, _cy + 34, 0];
		_subject disableAI "AUTOCOMBAT";
		(group _subject) setBehaviour "CARELESS";
		_subject setDir (90 * _sign);
		{
			_x disableAI "FIREWEAPON";
			_x setUnitPos "UP";
			(group _x) setCombatMode "BLUE";
			_x addEventHandler ["FiredMan", { BCR_shots = BCR_shots + 1 }];
			_all pushBack _x;
		} forEach [_observer, _separate, _subject];
		_fields pushBack [_i, _observer, _subject, _separate, _screen, _cx, _cy];
	} forEach _places;
};
sleep 1.5;
private _turned = [];
private _acquired = [];
private _reads = 0;
private _sample = {
	params ["_phase"];
	isNil {
		_reads = _reads + 1;
		{
			_x params ["_i", "_u", "_target", "_control", "", "_cx", "_cy"];
			private _pos = getPosASL _target;
			private _aim = aimPos _target;
			private _left = _aim vectorAdd [-0.5, 0, 0];
			private _right = _aim vectorAdd [0.5, 0, 0];
			private _views = {
				private _watcher = _this;
				private _view = [_watcher, "VIEW", _target];
				[eyePos _target, _aim, _left, _right, _pos vectorAdd [0, 0, 0.9]] apply {
					_view checkVisibility [eyePos _watcher, _x]
				}
			};
			private _rays = _u call _views;
			private _independent = _control call _views;
			private _raw = _u targetKnowledge _target;
			_raw set [4, str (_raw select 4)];
			private _ka = _u knowsAbout _target;
			private _other = _control knowsAbout _target;
			private _heard = _u checkAIFeature "HEARING";
			if (_other > 0 || { selectMax _independent > 0.01 } || { _heard == (_i == 2) }
				|| { (_phase == "pre" || { _i == 3 }) && { _ka > 0 || { selectMax _rays > 0.01 } } }
				|| { _phase == "cue" && { _i != 3 } && { selectMin _rays < 0.9 } }
				|| { [_u, _target, _control] findIf { !alive _x || { !local _x } } >= 0 }) then { _bad = _bad + 1 };
			if (_phase == "cue" && { _ka > 0 }) then { _acquired pushBackUnique _i };
			private _wrap = if (_loaded) then { [_u, _target] call bcombat_fnc_get_target_knowledge } else { [] };
			["walk", _i, _phase, time, _pos, _aim, _rays, _raw, _ka, _u getHideFrom _target, _wrap,
				_independent, _other, _heard, getPosASL _u, _i in _turned,
				_loaded && { [_u, _target] call bcombat_fnc_fresh_contact }] call BCR_log;
			if (_phase == "move" && { !(_i in _turned) } && { ((_pos select 0) - _cx) * _sign >= 16 }
				&& { local _target } && { alive _target }) then {
				_target doMove [_cx + _sign * 18, _cy + 51, 0];
				_turned pushBack _i;
			};
		} forEach _fields;
	};
};
["pre"] call _sample;
{ if ((_x select 0) != 3) then { { deleteVehicle _x } forEach (_x select 4) } } forEach _fields;
sleep 0.02;
private _end = time + 10;
while { time < _end } do { ["cue"] call _sample; sleep 0.1 };
{
	_x params ["", "", "_subject", "", "", "_cx", "_cy"];
	if (local _subject && { alive _subject }) then { _subject doMove [_cx + _sign * 25, _cy + 34, 0] };
} forEach _fields;
_end = time + _window;
while { time < _end } do { ["move"] call _sample; sleep 0.05 };
["walkChecks", _reads, _turned, _acquired, _bad, BCR_shots] call BCR_log;
[count _turned, 4, "first leg reached turn"] call BCT_assertEqual;
[count _acquired, 3, "three exposed subjects acquired"] call BCT_assertEqual;
[_bad, 0, "view, quiet control, locality or HEARING drift"] call BCT_assertEqual;
[BCR_shots, 0, "no gunfire"] call BCT_assertEqual;
[_all] call BCT_cleanup;
BCR_shots = nil;
true
