// Shared by the scenes of the moving start: a runner in a lane, and his trace.
MS_log = { diag_log text ("[MS] " + format _this); };

// Each gait: squad's speed mode, stance, speed cap, speed band in m/s, behaviour. A soldier on a waypoint does the rest
// himself. In AWARE a crouched man runs with his rifle lowered ("crouch", "stalk"), in COMBAT with it raised ("crouchup",
// "stalkup"), as every crouched man of the fights does.
MS_gaits = createHashMapFromArray [
	["walk", ["NORMAL", "AUTO", 1.4, 1.2, 1.7]],
	["tactical", ["NORMAL", "AUTO", 3, 2.7, 3.3]],
	["run", ["NORMAL", "AUTO", 4, 3.6, 4.3]],
	["sprint", ["FULL", "AUTO", -1, 4.7, 5.8]],
	["crouch", ["NORMAL", "MIDDLE", -1, 2.7, 3.5]],
	["stalk", ["NORMAL", "MIDDLE", 3, 2.0, 2.65]],
	["crouchup", ["NORMAL", "MIDDLE", -1, 2.7, 3.1, "COMBAT"]],
	["stalkup", ["NORMAL", "MIDDLE", 3, 2.0, 2.65, "COMBAT"]],
	["dive", ["NORMAL", "AUTO", 4, 3.6, 4.3]],
	["still", ["NORMAL", "AUTO", 0, -1, 0.1]]
];

// One soldier, alone in his squad unless _group is given, on a MOVE waypoint north.
MS_runner = {
	params ["_start", "_gait", ["_way", 700]];
	(MS_gaits get _gait) params ["_mode", "_stance", "_cap", "", "", ["_mood", "AWARE"]];
	private _u = [west, _start] call BCT_spawnUnit;
	_u setPosATL _start;
	_u setDir 0;
	private _g = group _u;
	_g setBehaviour _mood;
	_g setCombatMode "YELLOW";
	_g setSpeedMode _mode;
	_u allowFleeing 0;
	_u forceSpeed _cap;
	if (_stance != "AUTO") then { _u setUnitPos _stance; };
	private _w = _g addWaypoint [_start vectorAdd [0, _way, 0], 0];
	_w setWaypointType "MOVE";
	_u
};

// Steady: for a second inside the band of his gait, on one course within 3 degrees and with the body along it, and at
// least 6 m from where he began.
MS_steady = {
	params ["_u", "_gait", "_rec"];
	(MS_gaits get _gait) params ["", "", "", "_lo", "_hi"];
	private _speed = vectorMagnitude velocity _u;
	private _course = [_u] call MS_course;
	if (isNil { _rec get "from" }) then { _rec set ["from", getPosASL _u]; };
	if (
		_speed < _lo || { _speed > _hi } || { abs ([_course, getDir _u] call MS_angle) > 8 }
		|| { abs ([_course, _rec getOrDefault ["course", 999]] call MS_angle) > 3 }
	) exitWith { _rec set ["course", _course]; _rec set ["steady", time]; false };
	time - (_rec get "steady") >= 1 && { _gait == "still" || { _u distance2D (_rec get "from") > 6 } }
};

// The trace of a trial, relative to where he was at its start: a row whenever he has made a step or turned.
MS_names = createHashMap;
MS_traceStart = {
	params ["_u", "_rec"];
	_rec set ["t0", time];
	_rec set ["at", getPosASL _u];
	_rec set ["path", []];
	_rec set ["pos", getPosASL _u];
	_rec set ["dir", getDir _u];
	_rec set ["turns", 0];
	_rec set ["maxTurn", 0];
	_rec set ["frames", 0];
	_rec set ["step", 0];
	_rec set ["jump", 0];
	_rec set ["stepAt", time - 0.2];
	_rec set ["pace", vectorMagnitude velocity _u];
	[_u, _rec, true] call MS_trace;
};
MS_trace = {
	params ["_u", "_rec", ["_always", false], ["_write", true]];
	private _pos = getPosASL _u;
	private _dir = getDir _u;
	private _turn = abs (((_dir - (_rec get "dir") + 540) mod 360) - 180);
	private _moved = _pos distance2D (_rec get "pos");
	_rec set ["frames", (_rec get "frames") + 1];
	// A jump is what a step has beyond his speed before or after it.
	if (_moved > 0.001) then {
		private _pace = vectorMagnitude velocity _u;
		private _jump = _moved - ((_pace max (_rec get "pace")) * ((time - (_rec get "stepAt")) max 0.02));
		if (_moved > (_rec get "step")) then { _rec set ["step", _moved]; };
		if (_jump > (_rec get "jump")) then { _rec set ["jump", _jump]; _rec set ["jumpAt", time - (_rec get "t0")]; };
		_rec set ["stepAt", time];
		_rec set ["pace", _pace];
	};
	if (_turn > 0.05) then {
		_rec set ["turns", (_rec get "turns") + 1];
		if (_turn > (_rec get "maxTurn")) then { _rec set ["maxTurn", _turn]; };
	};
	if (_write && { _always || { _moved > 0.001 } || { _turn > 0.5 } }) then {
		private _anim = toLowerANSI (animationState _u);
		private _n = MS_names getOrDefaultCall [_anim, { count MS_names }, true];
		private _rel = _pos vectorDiff (_rec get "at");
		(_rec get "path") pushBack (format ["%1,%2,%3,%4,%5,%6", (time - (_rec get "t0")) toFixed 2, (_rel select 0) toFixed 2, (_rel select 1) toFixed 2,
			(vectorMagnitude velocity _u) toFixed 1, _dir toFixed 0, _n]);
	};
	_rec set ["pos", _pos];
	_rec set ["dir", _dir];
	_moved
};

// Long records in lines the RPT does not cut.
MS_rows = {
	params ["_head", "_rows"];
	for "_i" from 0 to (count _rows - 1) step 28 do { diag_log text ("[MS] " + _head + " " + ((_rows select [_i, 28]) joinString ";")); };
};
MS_logNames = {
	private _all = [];
	{ _all pushBack (format ["%1=%2", _y, _x]); } forEach MS_names;
	["ANIM", _all] call { params ["_h", "_r"]; for "_i" from 0 to (count _r - 1) step 12 do { diag_log text ("[MS] " + _h + " " + ((_r select [_i, 12]) joinString " ")); }; };
};
