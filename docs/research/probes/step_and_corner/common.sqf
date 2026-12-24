// Shared by the scenes of the step-and-corner study: lanes side by side, a soldier in each, and his trace.
SC_log = { diag_log text ("[SC] " + format _this); };

// Long records in lines the RPT does not cut (it cuts at about 1 kB).
SC_rows = {
	params ["_head", "_rows", ["_per", 24]];
	for "_i" from 0 to (count _rows - 1) step _per do { diag_log text ("[SC] " + _head + " " + ((_rows select [_i, _per]) joinString ";")); };
};

SC_angle = { params ["_a", "_b"]; ((_a - _b + 540) mod 360) - 180 };

// The stop a rifleman stands in, by stance, and what setUnitPos calls the stance.
SC_stops = createHashMapFromArray [
	["stand", ["AmovPercMstpSrasWrflDnon", "UP"]],
	["kneel", ["AmovPknlMstpSrasWrflDnon", "MIDDLE"]],
	["prone", ["AmovPpneMstpSrasWrflDnon", "DOWN"]]
];

// One soldier alone in his squad, facing _dir, in COMBAT with his rifle up, told to stop where he stands: the state of a
// soldier who holds his cover. _mode is his squad's combat mode.
SC_soldier = {
	params ["_at", "_dir", "_stance", ["_mode", "BLUE"], ["_class", "B_Soldier_F"], ["_side", west]];
	private _u = [_side, _at, _class] call BCT_spawnUnit;
	_u setPosATL _at;
	_u setDir _dir;
	private _g = group _u;
	_g setBehaviourStrong "COMBAT";
	_g setCombatMode _mode;
	_u allowFleeing 0;
	_u setUnitPos ((SC_stops get _stance) select 1);
	doStop _u;
	_u
};

// A trace in the soldier's own frame at its start: metres to his right and ahead of where he stood, and his turn from
// where he faced. A row is written on every frame in which he has moved, turned or changed his animation.
SC_names = createHashMap;
SC_traceStart = {
	params ["_u", "_rec"];
	private _dir = getDir _u;
	_rec set ["t0", time];
	_rec set ["at", getPosASL _u];
	_rec set ["dir0", _dir];
	_rec set ["right", [cos _dir, -(sin _dir), 0]];
	_rec set ["ahead", [sin _dir, cos _dir, 0]];
	_rec set ["path", []];
	_rec set ["pos", [0, 0, 0]];
	_rec set ["dir", -999];
	_rec set ["anim", ""];
	_rec set ["frames", 0];
	[_u, _rec] call SC_trace;
};
SC_rel = {
	params ["_u", "_rec"];
	private _d = (getPosASL _u) vectorDiff (_rec get "at");
	[_d vectorDotProduct (_rec get "right"), _d vectorDotProduct (_rec get "ahead"), _d select 2]
};
SC_trace = {
	params ["_u", "_rec"];
	private _pos = getPosASL _u;
	private _dir = getDir _u;
	private _anim = toLowerANSI (animationState _u);
	_rec set ["frames", (_rec get "frames") + 1];
	// The longest frame of the trial, in mission seconds: at 0.1 the engine has cut mission time short.
	private _dt = time - (_rec getOrDefault ["last", time]);
	if (_dt > (_rec getOrDefault ["maxStep", 0])) then { _rec set ["maxStep", _dt]; };
	_rec set ["last", time];
	private _moved = _pos distance (_rec get "pos");
	if (_moved > 0.0005 || { abs ([_dir, _rec get "dir"] call SC_angle) > 0.5 } || { _anim != (_rec get "anim") }) then {
		private _n = SC_names getOrDefaultCall [_anim, { count SC_names }, true];
		private _rel = [_u, _rec] call SC_rel;
		(_rec get "path") pushBack (format ["%1,%2,%3,%4,%5", (time - (_rec get "t0")) toFixed 3, (_rel select 0) toFixed 3, (_rel select 1) toFixed 3,
			([_dir, _rec get "dir0"] call SC_angle) toFixed 1, _n]);
		_rec set ["pos", _pos];
		_rec set ["dir", _dir];
		_rec set ["anim", _anim];
	};
	_moved
};
SC_logNames = {
	private _all = [];
	{ _all pushBack (format ["%1=%2", _y, _x]); } forEach SC_names;
	["ANIM", _all, 10] call SC_rows;
};

// Runs _cells in waves of _perWave lanes, _spacing metres apart in rows of _cols. _make gets [cell, origin, number] and
// returns the lane's record, _tick gets the record on every frame until it holds "done", _report gets it when the wave
// is over. A wave ends when every lane is done or after _limit seconds.
SC_units = [];
SC_things = [];
SC_waves = {
	params ["_cells", "_perWave", "_spacing", "_cols", "_make", "_tick", "_report", ["_limit", 40], ["_origin", [1000, 1000, 0]]];
	SC_tickCode = _tick;
	private _waves = ceil ((count _cells) / _perWave);
	for "_w" from 0 to (_waves - 1) do {
		private _part = _cells select [_w * _perWave, _perWave];
		SC_lanes = [];
		isNil {
			{
				private _at = _origin vectorAdd [_spacing * (_forEachIndex mod _cols), _spacing * floor (_forEachIndex / _cols), 0];
				private _rec = [_x, _at, _w * _perWave + _forEachIndex] call _make;
				_rec set ["done", false];
				SC_lanes pushBack _rec;
			} forEach _part;
		};
		private _t = time;
		private _eh = addMissionEventHandler ["EachFrame", { { if !(_x get "done") then { [_x] call SC_tickCode; }; } forEach SC_lanes; }];
		waitUntil { sleep 0.25; time - _t > _limit || { (SC_lanes findIf { !(_x get "done") }) < 0 } };
		removeMissionEventHandler ["EachFrame", _eh];
		{ [_x] call _report; } forEach SC_lanes;
		["WAVE %1 of %2 lanes=%3 unfinished=%4 seconds=%5", _w + 1, _waves, count SC_lanes, { !(_x get "done") } count SC_lanes, (time - _t) toFixed 1] call SC_log;
		[SC_units] call BCT_cleanup;
		{ deleteVehicle _x; } forEach SC_things;
		SC_units = [];
		SC_things = [];
		sleep 1;
	};
};
