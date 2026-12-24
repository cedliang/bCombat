// A soldier on the run who is given a cover beside or behind his motion, for test_moving_start and bench_moving_start.
// He runs north along a waypoint, alone in his squad, until his gait and course are steady.

// gait: [squad's speed mode, stance, speed cap, behaviour, least and highest pace in m/s]
BCT_msGaits = createHashMapFromArray [
	["sprint", ["FULL", "AUTO", -1, "AWARE", 4.7, 5.8]],
	["run", ["NORMAL", "AUTO", 4, "AWARE", 3.6, 4.3]],
	["crouch", ["NORMAL", "MIDDLE", -1, "COMBAT", 2.7, 3.1]],
	["slow", ["NORMAL", "AUTO", 3, "AWARE", 2.7, 3.3]]
];

BCT_msRunner = {
	params ["_pos", "_gait"];
	private _u = [west, _pos] call BCT_spawnUnit;
	_u setPosATL _pos;
	_u setDir 0;
	_u allowFleeing 0;
	(group _u) setCombatMode "YELLOW";
	_u setVariable ["BCT_msGait", _gait];
	_u
};

BCT_msRun = {
	params ["_u"];
	(BCT_msGaits get (_u getVariable "BCT_msGait")) params ["_mode", "_stance", "_cap", "_mood"];
	private _g = group _u;
	_g setBehaviour _mood;
	_g setSpeedMode _mode;
	_u forceSpeed _cap;
	if (_stance != "AUTO") then { _u setUnitPos _stance; };
	(_g addWaypoint [(getPosATL _u) vectorAdd [0, 700, 0], 0]) setWaypointType "MOVE";
	_u setVariable ["BCT_msFrom", getPosATL _u];
	_u setVariable ["BCT_msSteady", [time, 999]];
};

// True once he has run at his gait's pace for a second, 6 m from where he began, with his body along a steady course.
// Arma lets a soldier with a cap of 4 m/s sprint now and then. _anyPace is for a test that does not care.
BCT_msSteady = {
	params ["_u", ["_anyPace", false]];
	(BCT_msGaits get (_u getVariable "BCT_msGait")) params ["", "", "", "", "_lo", "_hi"];
	if (_anyPace) then { _lo = 2.5; _hi = 6; };
	(_u getVariable "BCT_msSteady") params ["_since", "_course"];
	private _speed = vectorMagnitude velocity _u;
	private _now = [0, 0, 0] getDir velocity _u;
	private _off = [3, 10] select _anyPace;
	if (_speed < _lo || { _speed > _hi } || { cos (_now - getDir _u) < cos 8 } || { cos (_now - _course) < cos _off }) exitWith {
		_u setVariable ["BCT_msSteady", [time, _now]];
		false
	};
	time - _since >= 1 && { _u distance2D (_u getVariable "BCT_msFrom") > 6 }
};

// Takes the mission's hand off his pace and stance, as a cover request in a fight finds a soldier.
BCT_msFree = {
	params ["_u"];
	(BCT_msGaits get (_u getVariable "BCT_msGait")) params ["", "_stance"];
	_u forceSpeed -1;
	if (_stance != "AUTO") then { _u setUnitPos "AUTO"; _u setUnitPosWeak _stance; };
	(group _u) setSpeedMode "NORMAL";
};

// Metres from _pos to the nearest of a takeover's checked ways, each with the ground past its end that was checked too.
BCT_msOutside = {
	params ["_pos", "_ways", "_past"];
	private _least = 1e9;
	{
		private _way = +_x;
		private _dir = (_way select -2) getDir (_way select -1);
		_way pushBack ((_way select -1) vectorAdd [_past * sin _dir, _past * cos _dir, 0]);
		for "_i" from 1 to (count _way - 1) do {
			(_way select (_i - 1)) params ["_ax", "_ay"];
			(_way select _i) params ["_bx", "_by"];
			private _dx = _bx - _ax;
			private _dy = _by - _ay;
			private _len2 = _dx * _dx + _dy * _dy;
			private _t = if (_len2 < 0.0001) then { 0 } else { ((((_pos select 0) - _ax) * _dx + ((_pos select 1) - _ay) * _dy) / _len2) max 0 min 1 };
			_least = _least min (_pos distance2D [_ax + _t * _dx, _ay + _t * _dy, 0]);
		};
	} forEach _ways;
	_least
};

// One frame of his record: how far outside the checked ways he has been while the hop ran ("off"), and the most a step
// had beyond his pace before or after it ("jump").
BCT_msSample = {
	params ["_u", "_rec"];
	private _pos = getPosASL _u;
	private _pace = vectorMagnitude velocity _u;
	private _moved = _pos distance2D (_rec getOrDefault ["pos", _pos]);
	if (_moved > 0.001) then {
		private _jump = _moved - ((_pace max (_rec getOrDefault ["pace", _pace])) * ((time - (_rec getOrDefault ["stepAt", time - 0.2])) max 0.02));
		if (_jump > (_rec getOrDefault ["jump", 0])) then { _rec set ["jump", _jump]; };
		_rec set ["stepAt", time];
		_rec set ["pace", _pace];
	};
	_rec set ["pos", _pos];
	private _hop = _u getVariable "bcombat_hop";
	if (!isNil "_hop" && { !("hop" in _rec) }) then { _rec set ["hop", _hop]; };
	_hop = _rec get "hop";
	if (!isNil "_hop" && { "ways" in _hop } && { (_hop get "result") == "" }) then {
		private _off = [_pos, _hop get "ways", [0.8, 1.3] select ("kneel" in _hop || { (_hop get "stance") == "Up" })] call BCT_msOutside;
		if (_off > (_rec getOrDefault ["off", 0])) then { _rec set ["off", _off]; };
	};
};

BCT_msRestored = {
	params ["_u"];
	["MOVE", "PATH", "TARGET", "AUTOTARGET"] findIf { !(_u checkAIFeature _x) } < 0
		&& { getForcedSpeed _u == -1 }
		&& { isNil { _u getVariable "bcombat_hop" } } && { isNil { _u getVariable "bcombat_hop_ai_state" } }
};
